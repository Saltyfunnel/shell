// PowerBar.qml — power controls pinned to the bottom of the drawer.
// Log out, restart and shut down need a second tap (they arm for 3 seconds).
import Quickshell
import QtQuick

Rectangle {
  id: root

  signal closeDrawer()
  property string armed: ""

  height: 48
  radius: 24
  color: Theme.tile
  border.width: 1
  border.color: Theme.edgeSoft

  Timer { id: disarm; interval: 3000; onTriggered: root.armed = "" }

  function run(item) {
    if (item.confirm && root.armed !== item.id) {
      root.armed = item.id
      disarm.restart()
      return
    }
    root.armed = ""
    root.closeDrawer()
    Quickshell.execDetached(["sh", "-c", item.cmd])
  }

  Row {
    anchors.centerIn: parent
    spacing: Math.max(6, (root.width - 28 - 5 * 36) / 4)

    Repeater {
      model: [
        { id: "lock",    icon: "󰌾",    label: "Lock",      cmd: "hyprlock",         confirm: false },
        { id: "sleep",   icon: "󰒲",   label: "Sleep",     cmd: "systemctl suspend", confirm: false },
        { id: "logout",  icon: "󰍃",  label: "Log out",   cmd: "hyprctl dispatch 'hl.dsp.exit()' || hyprctl dispatch exit", confirm: true },
        { id: "restart", icon: "󰜉", label: "Restart",   cmd: "systemctl reboot",   confirm: true },
        { id: "off",     icon: "󰐥",   label: "Shut down", cmd: "systemctl poweroff", confirm: true }
      ]

      Rectangle {
        id: b
        required property var modelData
        readonly property bool isArmed: root.armed === modelData.id

        width: 36
        height: 36
        radius: 18
        color: isArmed ? Theme.danger : (m.containsMouse ? Theme.tileHover : "transparent")
        scale: m.containsMouse ? 1.1 : 1
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        Text {
          anchors.centerIn: parent
          text: b.modelData.icon
          color: b.isArmed ? "#1a0a0c" : Colors.text
          font.family: Theme.font
          font.pixelSize: 18
        }

        // caption above the icon, kept inside the bar
        Rectangle {
          visible: m.containsMouse || b.isArmed
          z: 50
          y: -height - 8
          x: {
            const hovered = m.containsMouse
            const gx = b.mapToItem(root, 0, 0).x
            return Math.max(2 - gx, Math.min(root.width - width - 2 - gx, (b.width - width) / 2))
          }
          height: 20
          width: tipText.implicitWidth + 16
          radius: 10
          color: b.isArmed ? Theme.danger : Colors.accent
          Text {
            id: tipText
            anchors.centerIn: parent
            text: b.isArmed ? "Tap again: " + b.modelData.label : b.modelData.label
            color: b.isArmed ? "#1a0a0c" : Theme.onAccent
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
          onClicked: root.run(b.modelData)
        }
      }
    }
  }
}
