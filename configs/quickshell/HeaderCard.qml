// HeaderCard.qml — big clock, date, weather, and the power button (which opens PowerRow).
import Quickshell
import QtQuick

Card {
  id: root

  property bool powerOpen: false
  signal powerClicked()

  height: 92

  SystemClock { id: clock; precision: SystemClock.Minutes }

  Column {
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    spacing: 0

    Text {
      text: Qt.formatDateTime(clock.date, "HH:mm")
      color: Colors.text
      font.family: Theme.font
      font.pixelSize: 40
      font.bold: true
    }
    Text {
      text: Qt.formatDateTime(clock.date, "dddd d MMMM")
      color: Colors.subtext
      font.family: Theme.font
      font.pixelSize: 12
    }
  }

  Row {
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    spacing: 14

    // weather
    Row {
      visible: Weather.loaded
      anchors.verticalCenter: parent.verticalCenter
      spacing: 8

      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Weather.icon
        color: Colors.accent
        font.family: Theme.font
        font.pixelSize: 30
      }
      Column {
        anchors.verticalCenter: parent.verticalCenter
        Text {
          text: Weather.tempC + "°C"
          color: Colors.text
          font.family: Theme.font
          font.pixelSize: 16
          font.bold: true
        }
        Text {
          width: 80
          text: Weather.desc
          color: Colors.subtext
          font.family: Theme.font
          font.pixelSize: 10
          elide: Text.ElideRight
        }
      }
    }

    // power button
    Rectangle {
      width: 38; height: 38; radius: 19
      anchors.verticalCenter: parent.verticalCenter
      color: root.powerOpen ? Colors.accent : (powerMouse.containsMouse ? Theme.tileHover : Colors.track)
      Behavior on color { ColorAnimation { duration: Theme.animFast } }

      Text {
        anchors.centerIn: parent
        text: "󰐥"
        color: root.powerOpen ? Theme.onAccent : Colors.text
        font.family: Theme.font
        font.pixelSize: 17
      }
      MouseArea {
        id: powerMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.powerClicked()
      }
    }
  }
}
