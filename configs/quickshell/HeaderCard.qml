// HeaderCard.qml — big clock, date and weather. (Power controls live in PowerBar at the bottom.)
import Quickshell
import QtQuick

Card {
  id: root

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
        Text {
          // town wttr.in actually matched (first part of Weather.location)
          visible: Weather.location !== ""
          width: 80
          text: "\udb80\udf4e " + Weather.location.split(",")[0]
          color: Colors.subtext
          font.family: Theme.font
          font.pixelSize: 10
          elide: Text.ElideRight
        }
      }
    }
  }
}
