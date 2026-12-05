// ActionRow.qml — two rows of quick actions.
//   row 1: screenshot (slide-down options), record, notes (slide-down entry), wallpapers (slide-down thumbnails)
//   row 2 apps also slides down a searchable app list
//   row 2: apps, files, terminal, updates
import Quickshell
import Quickshell.Io
import QtQuick

Item {
  id: root

  readonly property int rowH: 66
  property string open: ""        // "", "shot", "notes", "walls" or "apps"
  property string shown: ""       // kept while the panel slides away
  onOpenChanged: {
    if (open !== "") shown = open
    if (open !== "apps") appQuery = ""
  }

  height: col.height

  signal closeDrawer()
  signal openPopup(string name)

  component Btn: Rectangle {
    id: b
    property string icon: ""
    property string label: ""
    property bool hot: false          // recording
    property bool on: false           // its panel is open
    property int badge: 0
    signal clicked()

    width: (root.width - 3 * 8) / 4
    height: root.rowH
    radius: Theme.radiusMd
    color: hot ? Theme.danger : (on ? Colors.accent : (m.containsMouse ? Theme.tileHover : Theme.tile))
    border.width: 1
    border.color: (hot || on) ? "transparent" : Theme.edgeSoft
    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    Column {
      anchors.centerIn: parent
      spacing: 3
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: b.icon
        color: b.hot ? "#1a0a0c" : (b.on ? Theme.onAccent : Colors.text)
        font.family: Theme.font
        font.pixelSize: 20
      }
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: b.label
        color: b.hot ? "#1a0a0c" : (b.on ? Theme.onAccent : Colors.subtext)
        font.family: Theme.font
        font.pixelSize: 10
      }
    }

    // count badge (updates)
    Rectangle {
      visible: b.badge > 0
      anchors.top: parent.top
      anchors.right: parent.right
      anchors.margins: 5
      height: 16
      width: Math.max(16, badgeText.implicitWidth + 8)
      radius: 8
      color: Colors.accent
      Text {
        id: badgeText
        anchors.centerIn: parent
        text: b.badge > 99 ? "99+" : b.badge
        color: Theme.onAccent
        font.family: Theme.font
        font.pixelSize: 9
        font.bold: true
      }
    }

    MouseArea {
      id: m
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: b.clicked()
    }
  }

  Column {
    id: col
    width: root.width
    spacing: 8

    // row 1: capture + notes + wallpapers
    Row {
      spacing: 8
      Btn {
        icon: "󰹑"
        label: "Shot"
        on: root.open === "shot"
        onClicked: root.open = (root.open === "shot" ? "" : "shot")
      }
      Btn {
        icon: "󰑊"
        label: Capture.recording ? Capture.elapsedText : "Record"
        hot: Capture.recording
        onClicked: { root.closeDrawer(); Capture.toggleRecord() }
      }
      Btn {
        icon: "󰎚"
        label: "Notes"
        on: root.open === "notes"
        onClicked: root.open = (root.open === "notes" ? "" : "notes")
      }
      Btn {
        icon: "󰋩"
        label: "Walls"
        on: root.open === "walls"
        onClicked: root.open = (root.open === "walls" ? "" : "walls")
      }
    }

    // sliding panel (shot options / note entry) between the two rows
    Item {
      id: wrap
      width: col.width
      height: root.open !== "" ? card.height : 0
      clip: true
      visible: height > 0.5
      Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

      Rectangle {
        id: card
        width: parent.width
        height: ld.height + 24
        radius: Theme.radiusMd
        color: Theme.tile
        border.width: 1
        border.color: Theme.edgeSoft

        Loader {
          id: ld
          x: 12; y: 12
          width: parent.width - 24
          height: item ? item.implicitHeight : 0
          sourceComponent: root.shown === "notes" ? notesC
                       : root.shown === "walls" ? wallsC
                       : root.shown === "apps" ? appsC : shotC
        }
      }
    }

    // row 2: launch + maintenance
    Row {
      spacing: 8
      Btn {
        icon: "󰀻"
        label: "Apps"
        on: root.open === "apps"
        onClicked: root.open = (root.open === "apps" ? "" : "apps")
      }
      Btn {
        icon: "󰉋"
        label: "Files"
        onClicked: { root.closeDrawer(); Quickshell.execDetached(["thunar"]) }
      }
      Btn {
        icon: "󰆍"
        label: "Terminal"
        onClicked: { root.closeDrawer(); Quickshell.execDetached(["kitty"]) }
      }
      Btn {
        icon: "󰚰"
        label: Updates.checking ? "Checking" : (Updates.total > 0 ? "Update" : "Up to date")
        badge: Updates.total
        onClicked: { if (Updates.total > 0) { root.closeDrawer(); Updates.upgrade() } else Updates.refresh() }
      }
    }
  }

  // ---------- window screenshot + notes (own scripts) ----------
  function shootWindow() {
    closeDrawer()
    open = ""
    Quickshell.execDetached(["sh", "-c",
      `sleep 0.7; d="$HOME/Pictures/Screenshots"; mkdir -p "$d"; f="$d/$(date +%Y-%m-%d_%H-%M-%S).png"; ` +
      `ws=$(hyprctl -j activeworkspace | jq .id); ` +
      `g=$(hyprctl -j clients | jq -r --argjson ws "$ws" '.[] | select(.workspace.id == $ws and .mapped) | (.at[0]|tostring) + "," + (.at[1]|tostring) + " " + (.size[0]|tostring) + "x" + (.size[1]|tostring)' | slurp -r) || exit 0; ` +
      `grim -g "$g" "$f"; wl-copy -t image/png < "$f"; notify-send -i "$f" "Screenshot" "Saved to Pictures/Screenshots and copied"`])
  }

  function shootTimer(sec) {
    closeDrawer()
    open = ""
    Quickshell.execDetached(["sh", "-c",
      `notify-send -t 1500 "Screenshot" "Taking it in ${sec}s"; sleep ${sec}; ` +
      `d="$HOME/Pictures/Screenshots"; mkdir -p "$d"; f="$d/$(date +%Y-%m-%d_%H-%M-%S).png"; ` +
      `grim "$f"; wl-copy -t image/png < "$f"; notify-send -i "$f" "Screenshot" "Saved to Pictures/Screenshots and copied"`])
  }

  function addNote(text) {
    const t = text.trim()
    if (t === "") return
    Quickshell.execDetached(["sh", "-c",
      `printf '[%s] %s\\n' "$(date '+%F %H:%M')" "$1" >> "$HOME/notes.txt"`, "sh", t])
    open = ""
  }

  Component {
    id: shotC
    Column {
      spacing: 2

      Repeater {
        model: [
          { icon: "󰹑", label: "Region", mode: "area" },
          { icon: "󰖲", label: "Window", mode: "window" },
          { icon: "󰍹", label: "Screen", mode: "screen" }
        ]
        Rectangle {
          id: o
          required property var modelData
          width: parent.width
          height: 34
          radius: 8
          color: om.containsMouse ? Theme.tileHover : "transparent"
          Text {
            x: 10
            width: 20
            anchors.verticalCenter: parent.verticalCenter
            text: o.modelData.icon
            color: Colors.accent
            font.family: Theme.font
            font.pixelSize: 16
          }
          Text {
            x: 40
            anchors.verticalCenter: parent.verticalCenter
            text: o.modelData.label
            color: Colors.text
            font.family: Theme.font
            font.pixelSize: 13
          }
          MouseArea {
            id: om
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              if (o.modelData.mode === "window") { root.shootWindow(); return }
              root.closeDrawer()
              root.open = ""
              Capture.shot(o.modelData.mode)
            }
          }
        }
      }

      // timer: full-screen shot after a delay
      Item {
        width: parent.width
        height: 34
        Text {
          x: 10
          width: 20
          anchors.verticalCenter: parent.verticalCenter
          text: "󰔛"
          color: Colors.accent
          font.family: Theme.font
          font.pixelSize: 16
        }
        Text {
          x: 40
          anchors.verticalCenter: parent.verticalCenter
          text: "Timer"
          color: Colors.text
          font.family: Theme.font
          font.pixelSize: 13
        }
        Row {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          spacing: 6
          Repeater {
            model: [3, 5, 10]
            Rectangle {
              id: chip
              required property int modelData
              width: 38
              height: 24
              radius: 12
              color: cm.containsMouse ? Colors.accent : "transparent"
              border.width: 1
              border.color: cm.containsMouse ? "transparent" : Theme.edgeSoft
              Text {
                anchors.centerIn: parent
                text: chip.modelData + "s"
                color: cm.containsMouse ? Theme.onAccent : Colors.text
                font.family: Theme.font
                font.pixelSize: 11
              }
              MouseArea {
                id: cm
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.shootTimer(chip.modelData)
              }
            }
          }
        }
      }
    }
  }

  Component {
    id: notesC
    Column {
      spacing: 8

      Connections {
        target: root
        function onOpenChanged() { if (root.open === "notes") ed.forceActiveFocus() }
      }

      Rectangle {
        width: parent.width
        height: 96
        radius: 8
        color: Theme.glass
        border.width: 1
        border.color: ed.activeFocus ? Colors.accent : Theme.edgeSoft

        TextEdit {
          id: ed
          anchors.fill: parent
          anchors.margins: 8
          wrapMode: TextEdit.Wrap
          color: Colors.text
          selectionColor: Colors.accent
          font.family: Theme.font
          font.pixelSize: 13
          clip: true
          Component.onCompleted: forceActiveFocus()
          Keys.onEscapePressed: root.open = ""
          Keys.onPressed: (e) => {
            if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && (e.modifiers & Qt.ControlModifier)) {
              root.addNote(ed.text)
              ed.text = ""
              e.accepted = true
            }
          }
          Text {
            visible: ed.text === ""
            text: "Write a note…"
            color: Colors.subtext
            font: ed.font
          }
        }
      }

      Item {
        width: parent.width
        height: 26
        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "Ctrl+Enter to add · saved to ~/notes.txt"
          color: Colors.subtext
          font.family: Theme.font
          font.pixelSize: 10
        }
        Rectangle {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          width: 56; height: 24; radius: 12
          color: Colors.accent
          Text {
            anchors.centerIn: parent
            text: "Add"
            color: Theme.onAccent
            font.family: Theme.font
            font.pixelSize: 12
            font.bold: true
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: { root.addNote(ed.text); ed.text = "" }
          }
        }
      }
    }
  }

  // ---------- wallpapers: scan the folder while the panel is open ----------
  property var walls: []

  function applyWall(path) {
    // same hand-off as the full picker: setwall.sh recolours everything
    Quickshell.execDetached(["sh", "-c",
      'export PATH="$PATH:$HOME/.cargo/bin"; export HYPRLAND_INSTANCE_SIGNATURE="$1"; ' +
      '"$HOME/.config/scripts/setwall.sh" "$2"',
      "sh", Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "", path])
  }

  Process {
    id: wallScan
    command: ["sh", "-c",
      'find "$HOME/Pictures/Wallpapers" -maxdepth 1 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) | sort']
    running: root.open === "walls"
    stdout: StdioCollector {
      onStreamFinished: root.walls = text.split("\n").filter(p => p !== "")
                          .map(p => ({ path: p, name: p.split("/").pop() }))
    }
  }

  Component {
    id: wallsC
    Column {
      spacing: 8

      Text {
        visible: root.walls.length === 0
        text: "No wallpapers found in ~/Pictures/Wallpapers"
        color: Colors.subtext
        font.family: Theme.font
        font.pixelSize: 12
      }

      GridView {
        id: grid
        visible: root.walls.length > 0
        width: parent.width
        height: 204                       // three rows; scroll for the rest
        cellWidth: Math.floor(width / 3)
        cellHeight: 68
        clip: true
        model: root.walls
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 200

        delegate: Item {
          id: w
          required property var modelData
          width: grid.cellWidth
          height: grid.cellHeight

          Rectangle {
            anchors.fill: parent
            anchors.margins: 3
            radius: 8
            color: Colors.card

            RoundedImage {
              anchors.fill: parent
              radius: 8
              decodeWidth: 240
              source: "file://" + w.modelData.path
            }
            Rectangle {
              anchors.fill: parent
              radius: 8
              color: "transparent"
              border.width: wm.containsMouse ? 2 : 0
              border.color: Colors.accent
            }
            MouseArea {
              id: wm
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.applyWall(w.modelData.path)
            }
          }
        }
      }

      Item {
        width: parent.width
        height: 18
        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "Click a wallpaper to apply it"
          color: Colors.subtext
          font.family: Theme.font
          font.pixelSize: 10
        }
        Text {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          text: "Full picker ›"
          color: Colors.accent
          font.family: Theme.font
          font.pixelSize: 11
          MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: { root.open = ""; root.openPopup("wallpaper") }
          }
        }
      }
    }
  }

  // ---------- apps: searchable list, same filtering as the full launcher ----------
  property string appQuery: ""
  property var hiddenApps: []        // read from the file the full launcher writes

  Process {
    id: hiddenRead
    command: ["sh", "-c", 'cat "$HOME/.cache/quickshell_hidden_apps.json" 2>/dev/null || echo "[]"']
    running: root.open === "apps"
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const p = JSON.parse(text.trim())
          root.hiddenApps = Array.isArray(p) ? p : []
        } catch (e) { root.hiddenApps = [] }
      }
    }
  }

  property var appList: {
    const q = root.appQuery
    const hidden = root.hiddenApps.map(h => h.toLowerCase())
    const src = DesktopEntries.applications.values
    const out = []
    for (let i = 0; i < src.length; i++) {
      const e = src[i]
      if (e.noDisplay) continue
      const name = (e.name ?? "").toLowerCase()
      const file = (e.id ?? e.desktopFilePath ?? "").toLowerCase()
      let isHidden = false
      for (let h = 0; h < hidden.length; h++) {
        if (file.includes(hidden[h]) || name === hidden[h]) { isHidden = true; break }
      }
      if (isHidden) continue
      const generic = (e.genericName ?? "").toLowerCase()
      if (q === "" || name.includes(q) || generic.includes(q)) out.push(e)
    }
    out.sort((a, b) => {
      const as = q !== "" && a.name.toLowerCase().startsWith(q)
      const bs = q !== "" && b.name.toLowerCase().startsWith(q)
      if (as !== bs) return as ? -1 : 1
      return a.name.localeCompare(b.name)
    })
    return out
  }

  function runApp(entry) {
    closeDrawer()
    open = ""
    entry.execute()
  }

  Component {
    id: appsC
    Column {
      spacing: 8

      Connections {
        target: root
        function onOpenChanged() { if (root.open === "apps") search.forceActiveFocus() }
      }

      Rectangle {
        width: parent.width
        height: 32
        radius: 16
        color: Theme.glass
        border.width: 1
        border.color: search.activeFocus ? Colors.accent : Theme.edgeSoft

        TextInput {
          id: search
          anchors.fill: parent
          anchors.leftMargin: 14
          anchors.rightMargin: 14
          verticalAlignment: TextInput.AlignVCenter
          color: Colors.text
          font.family: Theme.font
          font.pixelSize: 13
          clip: true
          Component.onCompleted: forceActiveFocus()
          onTextChanged: root.appQuery = text.trim().toLowerCase()
          Keys.onEscapePressed: root.open = ""
          Keys.onReturnPressed: if (root.appList.length > 0) root.runApp(root.appList[0])
          Keys.onEnterPressed: if (root.appList.length > 0) root.runApp(root.appList[0])
          Text {
            visible: search.text === ""
            text: "Search apps…"
            color: Colors.subtext
            font: search.font
            anchors.verticalCenter: parent.verticalCenter
          }
        }
      }

      ListView {
        id: lv
        width: parent.width
        height: 204                      // about five rows; scroll for the rest
        clip: true
        spacing: 2
        model: root.appList
        boundsBehavior: Flickable.StopAtBounds

        delegate: Rectangle {
          id: a
          required property var modelData
          width: lv.width
          height: 38
          radius: 8
          color: am.containsMouse ? Theme.tileHover : "transparent"

          Row {
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Image {
              width: 24; height: 24
              sourceSize.width: 48
              sourceSize.height: 48
              fillMode: Image.PreserveAspectFit
              asynchronous: true
              source: Quickshell.iconPath(a.modelData.icon, "application-x-executable")
            }
            Text {
              anchors.verticalCenter: parent.verticalCenter
              width: a.width - 60
              text: a.modelData.name
              color: Colors.text
              font.family: Theme.font
              font.pixelSize: 13
              elide: Text.ElideRight
            }
          }
          MouseArea {
            id: am
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.runApp(a.modelData)
          }
        }

        Text {
          anchors.centerIn: parent
          visible: root.appList.length === 0
          text: "No matches"
          color: Colors.subtext
          font.family: Theme.font
          font.pixelSize: 12
        }
      }

      Item {
        width: parent.width
        height: 18
        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "Enter launches the first result"
          color: Colors.subtext
          font.family: Theme.font
          font.pixelSize: 10
        }
        Text {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          text: "Full launcher ›"
          color: Colors.accent
          font.family: Theme.font
          font.pixelSize: 11
          MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: { root.open = ""; root.openPopup("launcher") }
          }
        }
      }
    }
  }
}
