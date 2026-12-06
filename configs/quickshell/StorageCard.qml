// StorageCard.qml — every mounted drive with a usage bar. Click a drive to expand its
// details (device, type, free space) with Open and Copy path buttons.
// Drives show their filesystem label (e.g. "Games"). Polls while the drawer is open.
import Quickshell
import Quickshell.Io
import QtQuick

Rectangle {
  id: root

  property bool active: false
  property bool embedded: false   // inside StatsCard: no background, no title
  property var drives: []        // [{ name, mount, device, fstype, used, total, free, frac }]
  signal closeDrawer()

  height: col.height + (embedded ? 0 : 28)
  radius: Theme.radiusMd
  color: embedded ? "transparent" : Theme.tile
  border.width: embedded ? 0 : 1
  border.color: Theme.edgeSoft

  function fmt(b) {
    if (b >= 1e12) return (b / 1e12).toFixed(2) + " TB"
    if (b >= 1e9)  return (b / 1e9).toFixed(0) + " GB"
    return (b / 1e6).toFixed(0) + " MB"
  }

  function parse(text) {
    const labels = {}
    const rows = []
    let section = 0
    for (const l of text.split("\n")) {
      if (l === "---") { section = 1; continue }
      if (section === 1) {
        const i = l.indexOf(" ")
        if (i > 0) labels[l.substring(0, i)] = l.substring(i + 1).replace(/\\x20/g, " ").trim()
      } else {
        rows.push(l)
      }
    }

    const seen = {}
    const out = []
    for (const l of rows.slice(1)) {                // drop the df header
      const f = l.trim().split(/\s+/)
      if (f.length < 6) continue
      const source = f[0], fstype = f[1]
      const total = parseFloat(f[2]), used = parseFloat(f[3]), free = parseFloat(f[4])
      const mount = f.slice(5).join(" ")
      if (!(total > 0)) continue
      if (mount.startsWith("/boot") || mount.startsWith("/run/user") || mount.startsWith("/var/lib")
          || mount.startsWith("/snap") || mount.startsWith("/sys") || mount.startsWith("/proc")) continue
      if (seen[source]) continue                     // btrfs subvolumes share one device
      seen[source] = true
      const name = mount === "/" ? "System" : (labels[source] || mount.split("/").pop() || mount)
      out.push({ name: name, mount: mount, device: source, fstype: fstype,
                 used: used, total: total, free: free, frac: used / total })
    }
    root.drives = out
  }

  Process {
    id: dfProc
    command: ["sh", "-c",
      "df -B1 --output=source,fstype,size,used,avail,target -x tmpfs -x devtmpfs -x efivarfs " +
      "-x squashfs -x overlay -x ramfs; echo '---'; lsblk -rno PATH,LABEL"]
    stdout: StdioCollector { onStreamFinished: root.parse(text) }
  }

  function refresh() { if (!dfProc.running) dfProc.running = true }
  onActiveChanged: if (active) refresh()

  Timer {
    interval: 15000
    running: root.active
    repeat: true
    onTriggered: root.refresh()
  }

  Column {
    id: col
    x: root.embedded ? 0 : 14
    y: root.embedded ? 0 : 14
    width: parent.width - (root.embedded ? 0 : 28)
    spacing: 12

    Row {
      visible: !root.embedded
      spacing: 8
      Text {
        text: "󰋊"
        color: Colors.accent
        font.family: Theme.font
        font.pixelSize: 16
        anchors.verticalCenter: parent.verticalCenter
      }
      Text {
        text: "Storage"
        color: Colors.text
        font.family: Theme.font
        font.pixelSize: 13
        font.bold: true
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    Repeater {
      model: root.drives

      Column {
        id: d
        required property var modelData
        property bool exp: false
        width: col.width
        spacing: 6

        // clickable summary: name, usage, bar
        Item {
          width: parent.width
          height: 34

          Text {
            text: (d.exp ? "▾  " : "▸  ") + d.modelData.name
            color: Colors.text
            font.family: Theme.font
            font.pixelSize: 12
            elide: Text.ElideRight
            width: parent.width - usage.width - 8
          }
          Text {
            id: usage
            anchors.right: parent.right
            text: root.fmt(d.modelData.used) + " / " + root.fmt(d.modelData.total)
            color: Colors.subtext
            font.family: Theme.font
            font.pixelSize: 11
          }
          Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 6
            radius: 3
            color: Colors.card
            Rectangle {
              width: parent.width * Math.min(1, d.modelData.frac)
              height: parent.height
              radius: 3
              color: d.modelData.frac > 0.9 ? Theme.danger : Colors.accent
              Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            }
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: d.exp = !d.exp
          }
        }

        // details, slide open
        Item {
          width: parent.width
          height: d.exp ? more.implicitHeight + 4 : 0
          clip: true
          visible: height > 0.5
          Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

          Column {
            id: more
            width: parent.width
            spacing: 4

            Repeater {
              model: [
                ["Mount",  d.modelData.mount],
                ["Device", d.modelData.device],
                ["Type",   d.modelData.fstype],
                ["Free",   root.fmt(d.modelData.free) + "  ·  " + Math.round(d.modelData.frac * 100) + "% used"]
              ]
              Row {
                required property var modelData
                spacing: 8
                Text {
                  width: 46
                  text: modelData[0]
                  color: Colors.subtext
                  font.family: Theme.font
                  font.pixelSize: 10
                }
                Text {
                  width: more.width - 54
                  text: modelData[1]
                  color: Colors.text
                  font.family: Theme.font
                  font.pixelSize: 10
                  elide: Text.ElideMiddle
                }
              }
            }

            Row {
              spacing: 8
              topPadding: 2
              Repeater {
                model: ["Open", "Copy path"]
                Rectangle {
                  id: btn
                  required property string modelData
                  width: lbl.implicitWidth + 24
                  height: 24
                  radius: 12
                  color: bm.containsMouse ? Colors.accent : "transparent"
                  border.width: 1
                  border.color: bm.containsMouse ? "transparent" : Theme.edgeSoft
                  Text {
                    id: lbl
                    anchors.centerIn: parent
                    text: btn.modelData
                    color: bm.containsMouse ? Theme.onAccent : Colors.text
                    font.family: Theme.font
                    font.pixelSize: 11
                  }
                  MouseArea {
                    id: bm
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                      if (btn.modelData === "Open") {
                        root.closeDrawer()
                        Quickshell.execDetached(["thunar", d.modelData.mount])
                      } else {
                        Quickshell.execDetached(["wl-copy", d.modelData.mount])
                      }
                    }
                  }
                }
              }
            }
          }
        }
      }
    }

    Text {
      visible: root.drives.length === 0
      text: "No drives found"
      color: Colors.subtext
      font.family: Theme.font
      font.pixelSize: 11
    }
  }
}
