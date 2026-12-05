// PowerRow.qml — lock / suspend / log out / reboot / shut down.
// Log out, reboot and shut down need a second click to confirm (they reset after 3 s).
import Quickshell
import QtQuick

Card {
  id: root

  property bool shown: false
  signal closeDrawer()

  property string armed: ""
  Timer { id: disarm; interval: 3000; onTriggered: root.armed = "" }
  onShownChanged: if (!shown) armed = ""

  // collapses to nothing when hidden
  height: shown ? 76 : 0
  opacity: shown ? 1 : 0
  visible: height > 0.5
  clip: true
  Behavior on height { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
  Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }

  readonly property var items: [
    { key: "lock",    icon: "󰌾",    label: "Lock",     cmd: "pidof hyprlock || hyprlock", sure: false },
    { key: "suspend", icon: "󰤄",   label: "Suspend",  cmd: "systemctl suspend",          sure: false },
    { key: "logout",  icon: "󰍃",  label: "Log out",  cmd: "hyprctl dispatch 'hl.dsp.exit()'", sure: true },
    { key: "reboot",  icon: "󰜉",  label: "Reboot",   cmd: "systemctl reboot",           sure: true },
    { key: "off",     icon: "󰐥",   label: "Shut down", cmd: "systemctl poweroff",        sure: true }
  ]

  Row {
    anchors.fill: parent
    spacing: 8

    Repeater {
      model: root.items

      Rectangle {
        id: btn
        required property var modelData
        readonly property bool isArmed: root.armed === modelData.key

        width: (parent.width - 4 * 8) / 5
        height: parent.height
        radius: Theme.radiusSm + 2
        color: isArmed ? Theme.danger : (m.containsMouse ? Theme.tileHover : Colors.track)
        Behavior on color { ColorAnimation { duration: Theme.animFast } }

        Column {
          anchors.centerIn: parent
          spacing: 3
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: btn.modelData.icon
            color: btn.isArmed ? "#1a0a0c" : Colors.text
            font.family: Theme.font
            font.pixelSize: 18
          }
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: btn.isArmed ? "Sure?" : btn.modelData.label
            color: btn.isArmed ? "#1a0a0c" : Colors.subtext
            font.family: Theme.font
            font.pixelSize: 10
            font.bold: btn.isArmed
          }
        }

        MouseArea {
          id: m
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            if (btn.modelData.sure && !btn.isArmed) {
              root.armed = btn.modelData.key
              disarm.restart()
              return
            }
            root.armed = ""
            if (btn.modelData.key === "lock" || btn.modelData.key === "suspend") root.closeDrawer()
            Quickshell.execDetached(["sh", "-c", btn.modelData.cmd])
          }
        }
      }
    }
  }
}
