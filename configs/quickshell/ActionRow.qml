// ActionRow.qml — one dock of round icon buttons (captions on hover).
//   top row: apps, wallpapers, files, terminal, updates | bottom row: screenshot, record, notes, clipboard
//   screenshot, notes, wallpapers, clipboard and apps slide a panel down under the dock.
import Quickshell
import Quickshell.Io
import QtQuick

Item {
  id: root

  readonly property int rowH: 66
  property string open: ""        // "", "shot", "notes", "walls", "apps" or "clip"
  property string shown: ""       // kept while the panel slides away
  onOpenChanged: {
    if (open !== "") shown = open
    if (open !== "apps") appQuery = ""
  }

  height: col.height

  signal closeDrawer()
  signal openPopup(string name)

  // round icon-only button; the caption shows on hover
  component Btn: Rectangle {
    id: b
    property string icon: ""
    property string label: ""
    property bool hot: false          // recording
    property bool on: false           // its panel is open
    property bool pinned: false       // keep the caption visible (recording timer)
    property int badge: 0
    signal clicked()

    width: 44
    height: 44
    radius: 22
    color: hot ? Theme.danger : (on ? Colors.accent : (m.containsMouse ? Theme.tileHover : "transparent"))
    scale: m.containsMouse ? 1.12 : 1
    Behavior on color { ColorAnimation { duration: Theme.animFast } }
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    Text {
      anchors.centerIn: parent
      text: b.icon
      color: b.hot ? "#1a0a0c" : (b.on ? Theme.onAccent : Colors.text)
      font.family: Theme.font
      font.pixelSize: 21
    }

    // update count badge
    Rectangle {
      visible: b.badge > 0
      anchors.top: parent.top
      anchors.right: parent.right
      anchors.topMargin: -3
      anchors.rightMargin: -3
      height: 14
      width: Math.max(14, badgeText.implicitWidth + 6)
      radius: 7
      color: Colors.accent
      Text {
        id: badgeText
        anchors.centerIn: parent
        text: b.badge > 99 ? "99+" : b.badge
        color: Theme.onAccent
        font.family: Theme.font
        font.pixelSize: 8
        font.bold: true
      }
    }

    // caption bubble above the icon, kept inside the drawer's edges
    Rectangle {
      id: tip
      visible: m.containsMouse || b.pinned
      z: 50
      y: -height - 6
      x: {
        const hovered = m.containsMouse
        const gx = b.mapToItem(root, 0, 0).x
        return Math.max(2 - gx, Math.min(root.width - width - 2 - gx, (b.width - width) / 2))
      }
      height: 20
      width: tipText.implicitWidth + 16
      radius: 10
      color: b.hot ? Theme.danger : Colors.accent
      Text {
        id: tipText
        anchors.centerIn: parent
        text: b.label
        color: b.hot ? "#1a0a0c" : Theme.onAccent
        font.family: Theme.font
        font.pixelSize: 10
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

    // one slim dock instead of rows of square buttons: launch | capture | tools
    // two rows of round icons: open things on top, capture below (captions on hover)
    Rectangle {
      id: dock
      readonly property real gap: Math.max(6, (width - 28 - 5 * 44) / 4)
      width: parent.width
      height: 2 * 44 + 8 + 24
      radius: 26
      color: Theme.tile
      border.width: 1
      border.color: Theme.edgeSoft

      Column {
        anchors.centerIn: parent
        spacing: 8

        // open: apps, wallpapers, files, terminal, updates
        Row {
          spacing: dock.gap
          Btn {
            icon: "󰀻"
            label: "Apps"
            on: root.open === "apps"
            onClicked: root.open = (root.open === "apps" ? "" : "apps")
          }
          Btn {
            icon: "󰋩"
            label: "Wallpapers"
            on: root.open === "walls"
            onClicked: root.open = (root.open === "walls" ? "" : "walls")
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
            label: Updates.checking ? "Checking…" : (Updates.total > 0 ? "Update" : "Up to date")
            badge: Updates.total
            onClicked: { if (Updates.total > 0) { root.closeDrawer(); Updates.upgrade() } else Updates.refresh() }
          }
        }

        // capture: screenshot, record, notes, clipboard
        Row {
          anchors.horizontalCenter: parent.horizontalCenter
          spacing: dock.gap
          Btn {
            icon: "󰹑"
            label: "Screenshot"
            on: root.open === "shot"
            onClicked: root.open = (root.open === "shot" ? "" : "shot")
          }
          Btn {
            icon: "󰑊"
            label: Capture.recording ? Capture.elapsedText : "Record"
            hot: Capture.recording
            pinned: Capture.recording
            onClicked: { root.closeDrawer(); Capture.toggleRecord() }
          }
          Btn {
            icon: "󰎚"
            label: "Notes"
            on: root.open === "notes"
            onClicked: root.open = (root.open === "notes" ? "" : "notes")
          }
          Btn {
            icon: "󰅌"
            label: "Clipboard"
            on: root.open === "clip"
            onClicked: root.open = (root.open === "clip" ? "" : "clip")
          }
        }
      }
    }

    // sliding panel under the dock (screenshot options, notes, wallpapers, apps, clipboard)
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
        height: ld.height + 46
        radius: Theme.radiusMd
        color: Theme.tile
        border.width: 1
        border.color: Theme.edgeSoft

        Text {
          x: 14; y: 11
          text: ({ shot: "SCREENSHOT", notes: "NOTES", walls: "WALLPAPERS", apps: "APPS", clip: "CLIPBOARD" })[root.shown] ?? ""
          color: Colors.accent
          font.family: Theme.font
          font.pixelSize: 9
          font.bold: true
          font.letterSpacing: 1.4
        }
        Rectangle { x: 12; y: 28; width: parent.width - 24; height: 1; color: Theme.edgeSoft }

        Loader {
          id: ld
          x: 12; y: 36
          width: parent.width - 24
          height: item ? item.implicitHeight : 0
          opacity: root.open !== "" ? 1 : 0
          Behavior on opacity { NumberAnimation { duration: 180 } }
          sourceComponent: root.shown === "notes" ? notesC
                       : root.shown === "walls" ? wallsC
                       : root.shown === "apps" ? appsC
                       : root.shown === "clip" ? clipC : shotC
        }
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
      `notify-send -e -t 1500 "Screenshot" "Taking it in ${sec}s"; sleep ${sec}; ` +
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
      spacing: 10

      Row {
        width: parent.width
        spacing: 8
        Repeater {
          model: [
            { icon: "󰹑", label: "Region", mode: "area" },
            { icon: "󰖲", label: "Window", mode: "window" },
            { icon: "󰍹", label: "Screen", mode: "screen" }
          ]
          Rectangle {
            id: o
            required property var modelData
            width: (parent.width - 16) / 3
            height: 70
            radius: 14
            color: om.containsMouse ? Colors.accent : Colors.card
            scale: om.containsMouse ? 1.04 : 1
            Behavior on color { ColorAnimation { duration: 120 } }
            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            Column {
              anchors.centerIn: parent
              spacing: 6
              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: o.modelData.icon
                color: om.containsMouse ? Theme.onAccent : Colors.accent
                font.family: Theme.font
                font.pixelSize: 22
              }
              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: o.modelData.label
                color: om.containsMouse ? Theme.onAccent : Colors.text
                font.family: Theme.font
                font.pixelSize: 11
                font.bold: true
              }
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
      }

      // timer: full-screen shot after a delay
      Item {
        width: parent.width
        height: 30
        Row {
          anchors.verticalCenter: parent.verticalCenter
          spacing: 8
          Text {
            text: "󰔛"
            color: Colors.accent
            font.family: Theme.font
            font.pixelSize: 16
            anchors.verticalCenter: parent.verticalCenter
          }
          Text {
            text: "Timer"
            color: Colors.text
            font.family: Theme.font
            font.pixelSize: 12
            anchors.verticalCenter: parent.verticalCenter
          }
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
              width: 42
              height: 26
              radius: 13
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
          onTextChanged: { root.appQuery = text.trim().toLowerCase(); lv.currentIndex = 0 }
          Keys.onEscapePressed: root.open = ""
          Keys.onDownPressed: lv.moveCurrentIndexDown()
          Keys.onUpPressed: lv.moveCurrentIndexUp()
          Keys.onTabPressed: lv.moveCurrentIndexRight()
          Keys.onBacktabPressed: lv.moveCurrentIndexLeft()
          Keys.onReturnPressed: if (root.appList.length > 0) root.runApp(root.appList[Math.max(0, lv.currentIndex)])
          Keys.onEnterPressed: if (root.appList.length > 0) root.runApp(root.appList[Math.max(0, lv.currentIndex)])
          Text {
            visible: search.text === ""
            text: "Search apps…"
            color: Colors.subtext
            font: search.font
            anchors.verticalCenter: parent.verticalCenter
          }
        }
      }

      GridView {
        id: lv
        width: parent.width
        height: 252                      // three rows; scroll for the rest
        cellWidth: Math.floor(width / 4)
        cellHeight: 88
        currentIndex: 0
        keyNavigationEnabled: false
        clip: true
        model: root.appList
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 200

        delegate: Item {
          id: a
          required property var modelData
          required property int index
          readonly property bool cur: GridView.isCurrentItem
          width: lv.cellWidth
          height: lv.cellHeight

          Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            radius: 14
            color: a.cur ? Theme.tileHover : "transparent"
            border.width: a.cur ? 1 : 0
            border.color: Colors.accent

            Column {
              anchors.centerIn: parent
              width: parent.width - 6
              spacing: 6

              // icon sits on its own rounded tile
              Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 46; height: 46; radius: 13
                color: Colors.card
                scale: a.cur ? 1.08 : 1
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                Image {
                  anchors.centerIn: parent
                  width: 30; height: 30
                  sourceSize.width: 60
                  sourceSize.height: 60
                  fillMode: Image.PreserveAspectFit
                  asynchronous: true
                  source: Quickshell.iconPath(a.modelData.icon, "application-x-executable")
                }
              }
              Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: a.modelData.name
                color: a.cur ? Colors.accent : Colors.text
                font.family: Theme.font
                font.pixelSize: 10
                elide: Text.ElideRight
              }
            }
            MouseArea {
              id: am
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onEntered: lv.currentIndex = a.index
              onClicked: root.runApp(a.modelData)
            }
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
          text: "↑↓ Tab to move · Enter launches"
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

  // ---------- clipboard history (cliphist) ----------
  property var clips: []

  Process {
    id: clipRead
    command: ["sh", "-c", "cliphist list | head -n 15"]
    running: root.open === "clip"
    stdout: StdioCollector {
      onStreamFinished: root.clips = text.split("\n").filter(l => l !== "").map(l => {
        const i = l.indexOf("\t")
        const id = i > 0 ? l.substring(0, i) : l
        const t = i > 0 ? l.substring(i + 1) : ""
        const binary = t.startsWith("[[ binary data")
        return { id: id, binary: binary, text: binary ? "Image / binary data" : t.replace(/\s+/g, " ").trim() }
      })
    }
  }

  function copyClip(id) {
    Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", id])
    open = ""
  }

  Component {
    id: clipC
    Column {
      spacing: 8

      Text {
        visible: root.clips.length === 0
        text: "Nothing copied yet (is cliphist running?)"
        color: Colors.subtext
        font.family: Theme.font
        font.pixelSize: 12
      }

      ListView {
        id: clv
        visible: root.clips.length > 0
        width: parent.width
        height: Math.min(contentHeight, 204)
        clip: true
        spacing: 2
        model: root.clips
        boundsBehavior: Flickable.StopAtBounds

        delegate: Rectangle {
          id: c
          required property var modelData
          width: clv.width
          height: 30
          radius: 8
          color: cm.containsMouse ? Theme.tileHover : "transparent"
          Text {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 20
            text: c.modelData.text
            color: c.modelData.binary ? Colors.subtext : Colors.text
            font.family: Theme.font
            font.pixelSize: 12
            font.italic: c.modelData.binary
            elide: Text.ElideRight
          }
          MouseArea {
            id: cm
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.copyClip(c.modelData.id)
          }
        }
      }

      Item {
        width: parent.width
        height: 18
        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "Click an entry to copy it again"
          color: Colors.subtext
          font.family: Theme.font
          font.pixelSize: 10
        }
        Text {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          text: "Clear"
          color: Colors.accent
          font.family: Theme.font
          font.pixelSize: 11
          MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: { Quickshell.execDetached(["cliphist", "wipe"]); root.clips = [] }
          }
        }
      }
    }
  }
}
