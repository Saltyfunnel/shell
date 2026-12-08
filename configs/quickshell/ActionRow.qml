import Quickshell
import Quickshell.Io
import QtQuick

Item {
  id: root

  readonly property int rowH: 66
  property string open: ""        // "", "shot", "notes", "walls", "apps", "clip" or "convert"
  property string shown: ""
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
    property int btnSize: 34
    property int glyphSize: 17
    property bool hot: false
    property bool on: false
    property bool pinned: false
    signal clicked()

    width: btnSize
    height: btnSize
    radius: btnSize / 2
    color: hot ? Theme.danger : (on ? Colors.accent : (m.containsMouse ? Theme.tileHover : "transparent"))
    scale: m.containsMouse ? 1.12 : 1
    Behavior on color { ColorAnimation { duration: Theme.animFast } }
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    Text {
      anchors.centerIn: parent
      text: b.icon
      color: b.hot ? "#1a0a0c" : (b.on ? Theme.onAccent : Colors.text)
      font.family: Theme.font
      font.pixelSize: b.glyphSize
    }

    Rectangle {
      id: tip
      visible: m.containsMouse || b.pinned
      z: 50
      y: -height - 6
      x: {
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

    Rectangle {
      id: dock
      readonly property int btnSz: 34
      readonly property int count: 9
      readonly property real gap: Math.max(2, Math.floor((width - 20 - count * btnSz) / (count - 1)))
      width: parent.width
      height: btnSz + 18
      radius: height / 2
      color: Theme.tile
      border.width: 1
      border.color: Theme.edgeSoft

      Row {
        anchors.centerIn: parent
        spacing: dock.gap

        Btn {
          btnSize: dock.btnSz
          glyphSize: 17
          icon: "󰀻"
          label: "Apps"
          on: root.open === "apps"
          onClicked: root.open = (root.open === "apps" ? "" : "apps")
        }
        Btn {
          btnSize: dock.btnSz
          glyphSize: 17
          icon: "󰋩"
          label: "Wallpapers"
          on: root.open === "walls"
          onClicked: root.open = (root.open === "walls" ? "" : "walls")
        }
        Btn {
          btnSize: dock.btnSz
          glyphSize: 17
          icon: "󰉋"
          label: "Files"
          onClicked: { root.closeDrawer(); Quickshell.execDetached(["thunar"]) }
        }
        Btn {
          btnSize: dock.btnSz
          glyphSize: 17
          icon: "󰆍"
          label: "Terminal"
          onClicked: { root.closeDrawer(); Quickshell.execDetached(["kitty"]) }
        }
        Btn {
          btnSize: dock.btnSz
          glyphSize: 17
          icon: "󰹑"
          label: "Screenshot"
          on: root.open === "shot"
          onClicked: root.open = (root.open === "shot" ? "" : "shot")
        }
        Btn {
          btnSize: dock.btnSz
          glyphSize: 17
          icon: "󰑊"
          label: Capture.recording ? Capture.elapsedText : "Record"
          hot: Capture.recording
          pinned: Capture.recording
          onClicked: { root.closeDrawer(); Capture.toggleRecord() }
        }
        Btn {
          btnSize: dock.btnSz
          glyphSize: 17
          icon: "󰎚"
          label: "Notes"
          on: root.open === "notes"
          onClicked: root.open = (root.open === "notes" ? "" : "notes")
        }
        Btn {
          btnSize: dock.btnSz
          glyphSize: 17
          icon: "󰅌"
          label: "Clipboard"
          on: root.open === "clip"
          onClicked: root.open = (root.open === "clip" ? "" : "clip")
        }
        Btn {
          btnSize: dock.btnSz
          glyphSize: 17
          icon: "󰃬"
          label: "Convert"
          on: root.open === "convert"
          onClicked: root.open = (root.open === "convert" ? "" : "convert")
        }
      }
    }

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
          text: ({ shot: "SCREENSHOT", notes: "NOTES", walls: "WALLPAPERS", apps: "APPS", clip: "CLIPBOARD", convert: "CONVERT" })[root.shown] ?? ""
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
                       : root.shown === "clip" ? clipC
                       : root.shown === "convert" ? convertC : shotC
        }
      }
    }
  }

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

  property var walls: []

  function applyWall(path) {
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
        height: 204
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

  property string appQuery: ""
  property var hiddenApps: []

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
        height: 252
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

  property string convResult: ""

  readonly property var convUnits: {
    const t = {}
    const add = (dim, factor, names) => { for (const n of names.split(" ")) t[n] = [dim, factor] }
    add("length", 1,            "m meter meters metre metres")
    add("length", 1000,         "km kilometer kilometers kilometre kilometres")
    add("length", 0.01,         "cm")
    add("length", 0.001,        "mm")
    add("length", 1609.344,     "mi mile miles")
    add("length", 0.9144,       "yd yard yards")
    add("length", 0.3048,       "ft foot feet")
    add("length", 0.0254,       "in inch inches")
    add("mass", 1,              "kg kilogram kilograms")
    add("mass", 0.001,          "g gram grams")
    add("mass", 0.000001,       "mg")
    add("mass", 0.45359237,     "lb lbs pound pounds")
    add("mass", 0.028349523125, "oz ounce ounces")
    add("mass", 6.35029318,     "st stone")
    add("volume", 1,            "l liter liters litre litres")
    add("volume", 0.001,        "ml")
    add("volume", 4.54609,      "gal gallon gallons")
    add("volume", 3.785411784,  "usgal")
    add("volume", 0.56826125,   "pt pint pints")
    add("volume", 0.0284130625, "floz")
    add("speed", 1,             "mps m/s")
    add("speed", 0.2777777778,  "kph kmh km/h")
    add("speed", 0.44704,       "mph")
    add("speed", 0.5144444444,  "kn kt knot knots")
    add("data", 1,              "b byte bytes")
    add("data", 1e3,            "kb")
    add("data", 1e6,            "mb")
    add("data", 1e9,            "gb")
    add("data", 1e12,           "tb")
    add("data", 1024,           "kib")
    add("data", 1048576,        "mib")
    add("data", 1073741824,     "gib")
    add("time", 1,              "s sec secs second seconds")
    add("time", 60,             "min mins minute minutes")
    add("time", 3600,           "h hr hrs hour hours")
    add("time", 86400,          "d day days")
    add("time", 604800,         "wk week weeks")
    add("temp", 0,              "c celsius")
    add("temp", 0,              "f fahrenheit")
    add("temp", 0,              "k kelvin")
    return t
  }

  function convFmt(r) { return String(Number(r.toPrecision(7))) }
  function convToC(v, u) { return (u === "f" || u === "fahrenheit") ? (v - 32) * 5 / 9
                                : (u === "k" || u === "kelvin") ? v - 273.15 : v }
  function convFromC(c, u) { return (u === "f" || u === "fahrenheit") ? c * 9 / 5 + 32
                                  : (u === "k" || u === "kelvin") ? c + 273.15 : c }

  function evalConvert(text) {
    const t = text.toLowerCase().replace(/\u00b0/g, "").replace(/,/g, "").trim()
    if (t === "") return ""

    const m = t.match(/^([-+]?(?:\d+\.?\d*|\.\d+))\s*([a-z\/]+)\s+(?:in|to|as|->)\s+([a-z\/]+)$/)
    if (m) {
      const v = parseFloat(m[1]), a = convUnits[m[2]], b = convUnits[m[3]]
      if (!a || !b) return "Unknown unit"
      if (a[0] !== b[0]) return "Can\u2019t convert " + a[0] + " to " + b[0]
      const r = a[0] === "temp" ? convFromC(convToC(v, m[2]), m[3]) : v * a[1] / b[1]
      return convFmt(r) + " " + m[3]
    }

    if (/^[0-9+\-*\/().%\s^]+$/.test(t) && /\d/.test(t)) {
      try {
        const r = eval(t.replace(/\^/g, "**"))
        if (typeof r === "number" && isFinite(r)) return convFmt(r)
      } catch (e) {}
    }
    return ""
  }

  function copyConvert() {
    if (convResult !== "" && convResult !== "Unknown unit" && !convResult.startsWith("Can"))
      Quickshell.execDetached(["wl-copy", convResult])
  }

  Component {
    id: convertC
    Column {
      spacing: 8

      Connections {
        target: root
        function onOpenChanged() { if (root.open === "convert") cInput.forceActiveFocus() }
      }

      Rectangle {
        width: parent.width
        height: 32
        radius: 16
        color: Theme.glass
        border.width: 1
        border.color: cInput.activeFocus ? Colors.accent : Theme.edgeSoft

        TextInput {
          id: cInput
          anchors.fill: parent
          anchors.leftMargin: 14
          anchors.rightMargin: 14
          verticalAlignment: TextInput.AlignVCenter
          color: Colors.text
          font.family: Theme.font
          font.pixelSize: 13
          clip: true
          selectByMouse: true
          Component.onCompleted: forceActiveFocus()
          onTextChanged: root.convResult = root.evalConvert(text)
          Keys.onEscapePressed: root.open = ""
          Keys.onReturnPressed: root.copyConvert()
          Keys.onEnterPressed: root.copyConvert()
          Text {
            visible: cInput.text === ""
            text: "5 mi in km  \u00b7  72 f to c  \u00b7  12*7"
            color: Colors.subtext
            font: cInput.font
            anchors.verticalCenter: parent.verticalCenter
          }
        }
      }

      Item {
        width: parent.width
        height: 24
        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: root.convResult !== "" ? "= " + root.convResult : "Type a sum or a conversion"
          color: root.convResult !== "" ? Colors.accent : Colors.subtext
          font.family: Theme.font
          font.pixelSize: root.convResult !== "" ? 15 : 11
          font.bold: root.convResult !== ""
          elide: Text.ElideRight
          width: parent.width - 60
        }
        Text {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          visible: root.convResult !== ""
          text: "copy"
          color: Colors.subtext
          font.family: Theme.font
          font.pixelSize: 10
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.copyConvert()
        }
      }
    }
  }
}
