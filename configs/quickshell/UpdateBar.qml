import Quickshell
import QtQuick

Rectangle {
  id: root

  signal closeDrawer()

  height: 36
  radius: Theme.radiusMd
  color: Theme.tile
  border.width: 1
  border.color: Updates.total > 0 ? Colors.accent : Theme.edgeSoft

  Row {
    anchors.fill: parent
    anchors.leftMargin: 12
    anchors.rightMargin: 12
    spacing: 8

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: "󰚰"
      color: Updates.total > 0 ? Colors.accent : Colors.subtext
      font.family: Theme.font
      font.pixelSize: 15
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - 104
      text: Updates.checking
            ? "Checking for updates…"
            : (Updates.total > 0
               ? Updates.total + (Updates.total === 1 ? " update available" : " updates available")
               : "No updates")
      color: Updates.total > 0 ? Colors.text : Colors.subtext
      font.family: Theme.font
      font.pixelSize: 11
      font.bold: Updates.total > 0
      elide: Text.ElideRight
    }

    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      height: 24
      width: pillText.implicitWidth + 16
      radius: 12
      color: Updates.total > 0 ? Colors.accent : (ma.containsMouse ? Theme.tileHover : "transparent")
      border.width: Updates.total > 0 ? 0 : 1
      border.color: Theme.edgeSoft

      Text {
        id: pillText
        anchors.centerIn: parent
        text: Updates.checking ? "Checking" : (Updates.total > 0 ? "Upgrade" : "Check")
        color: Updates.total > 0 ? Theme.onAccent : Colors.text
        font.family: Theme.font
        font.pixelSize: 10
        font.bold: Updates.total > 0
      }

      MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        enabled: !Updates.checking
        onClicked: {
          if (Updates.total > 0) {
            root.closeDrawer()
            Updates.upgrade()
          } else {
            Updates.refresh()
          }
        }
      }
    }
  }
}
