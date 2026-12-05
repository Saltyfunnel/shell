// CaptureCard.qml — one Screenshot button and one Notes button for the drawer.
// Each slides a panel down: screenshot options, or a box to type a note.
import Quickshell
import QtQuick

Item {
  id: root

  signal closeDrawer()

  property string open: ""        // "", "shot" or "notes"
  property string shown: ""       // kept while the panel slides away
  onOpenChanged: if (open !== "") shown = open

  readonly property int rowH: 44

  height: rowH + (wrap.height > 0.5 ? Theme.gap + wrap.height : 0)
  implicitHeight: height

  // ---------- actions ----------
  function shoot(mode) {
    closeDrawer()
    open = ""
    const pre = `sleep 0.7; d="$HOME/Pictures/Screenshots"; mkdir -p "$d"; f="$d/$(date +%Y-%m-%d_%H-%M-%S).png"; `
    const grab = {
      region: `g=$(slurp) || exit 0; grim -g "$g" "$f"`,
      full: `grim "$f"`,
      window: `ws=$(hyprctl -j activeworkspace | jq .id); ` +
              `g=$(hyprctl -j clients | jq -r --argjson ws "$ws" '.[] | select(.workspace.id == $ws and .mapped) | (.at[0]|tostring) + "," + (.at[1]|tostring) + " " + (.size[0]|tostring) + "x" + (.size[1]|tostring)' | slurp -r) || exit 0; ` +
              `grim -g "$g" "$f"`
    }
    const post = `; wl-copy -t image/png < "$f"; notify-send -i "$f" "Screenshot" "Saved to Pictures/Screenshots and copied"`
    Quickshell.execDetached(["sh", "-c", pre + grab[mode] + post])
  }

  function addNote(text) {
    const t = text.trim()
    if (t === "") return
    Quickshell.execDetached(["sh", "-c",
      `printf '[%s] %s\\n' "$(date '+%F %H:%M')" "$1" >> "$HOME/notes.txt"`, "sh", t])
    open = ""
  }

  // ---------- pieces ----------
  component Tile: Rectangle {
    id: t
    property string icon: ""
    property string label: ""
    property bool on: false
    signal clicked()
    width: (root.width - Theme.gap) / 2
    height: root.rowH
    radius: Theme.radiusMd
    color: on ? Colors.accent : (m.containsMouse ? Theme.tileHover : Theme.tile)
    border.width: 1
    border.color: on ? "transparent" : Theme.edgeSoft
    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    Row {
      anchors.centerIn: parent
      spacing: 8
      Text {
        text: t.icon
        color: t.on ? Theme.onAccent : Colors.text
        font.family: Theme.font
        font.pixelSize: 18
        anchors.verticalCenter: parent.verticalCenter
      }
      Text {
        text: t.label
        color: t.on ? Theme.onAccent : Colors.text
        font.family: Theme.font
        font.pixelSize: 12
        font.bold: true
        anchors.verticalCenter: parent.verticalCenter
      }
    }
    MouseArea {
      id: m
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: t.clicked()
    }
  }

  component Opt: Rectangle {
    id: o
    property string label: ""
    signal clicked()
    height: 32
    radius: 8
    color: om.containsMouse ? Theme.tileHover : "transparent"
    Text {
      anchors.verticalCenter: parent.verticalCenter
      x: 10
      text: o.label
      color: Colors.text
      font.family: Theme.font
      font.pixelSize: 13
    }
    MouseArea {
      id: om
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: o.clicked()
    }
  }

  Row {
    spacing: Theme.gap
    Tile {
      icon: "󰄀"
      label: "Screenshot"
      on: root.open === "shot"
      onClicked: root.open = (root.open === "shot" ? "" : "shot")
    }
    Tile {
      icon: "󰎚"
      label: "Notes"
      on: root.open === "notes"
      onClicked: root.open = (root.open === "notes" ? "" : "notes")
    }
  }

  // sliding panel
  Item {
    id: wrap
    y: root.rowH + Theme.gap
    width: parent.width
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
        sourceComponent: root.shown === "notes" ? notesC : shotC
      }
    }
  }

  Component {
    id: shotC
    Column {
      spacing: 2
      Opt { width: parent.width; label: "Region";      onClicked: root.shoot("region") }
      Opt { width: parent.width; label: "Window";      onClicked: root.shoot("window") }
      Opt { width: parent.width; label: "Full screen"; onClicked: root.shoot("full") }
      Opt {
        width: parent.width
        label: Capture.recording ? "Stop recording" : "Record screen"
        onClicked: { root.closeDrawer(); root.open = ""; Capture.toggleRecord() }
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
}
