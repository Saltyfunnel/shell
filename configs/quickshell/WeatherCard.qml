// WeatherCard.qml — current conditions, details and a 3-day forecast from Weather.qml.
// Tap the top of the card to slide open the next few hours.
import QtQuick

Rectangle {
  id: root

  property bool exp: false
  property bool embedded: false      // inside the calendar popup: no background, no padding

  height: body.height + (embedded ? 0 : 28)
  radius: Theme.radiusMd
  color: embedded ? "transparent" : Theme.tile
  border.width: embedded ? 0 : 1
  border.color: Theme.edgeSoft

  Column {
    id: body
    x: root.embedded ? 0 : 14
    y: root.embedded ? 0 : 14
    width: parent.width - (root.embedded ? 0 : 28)
    spacing: 10

    Text {
      visible: !Weather.loaded
      text: Weather.failed ? "Weather unavailable" : "Loading weather…"
      color: Colors.subtext
      font.family: Theme.font
      font.pixelSize: 12
    }

    // resolved location (what wttr.in actually matched)
    Text {
      visible: Weather.loaded && Weather.location !== ""
      width: parent.width
      text: "\udb80\udf4e " + Weather.location
      color: Colors.subtext
      font.family: Theme.font
      font.pixelSize: 10
      elide: Text.ElideRight
    }

    // now
    Item {
      visible: Weather.loaded
      width: parent.width
      height: 52

      Text {
        id: bigIcon
        anchors.verticalCenter: parent.verticalCenter
        text: Weather.icon
        color: Colors.accent
        font.family: Theme.font
        font.pixelSize: 38
      }
      Column {
        x: 56
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        Text {
          text: Weather.tempC + "°C"
          color: Colors.text
          font.family: Theme.font
          font.pixelSize: 24
          font.bold: true
        }
        Text {
          text: Weather.desc
          color: Colors.subtext
          font.family: Theme.font
          font.pixelSize: 11
        }
      }
      Column {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        Text {
          anchors.right: parent.right
          text: "Feels " + Weather.feelsC + "°"
          color: Colors.text
          font.family: Theme.font
          font.pixelSize: 11
        }
        Text {
          anchors.right: parent.right
          text: root.exp ? "Hide hours ▴" : "Next hours ▾"
          color: Colors.accent
          font.family: Theme.font
          font.pixelSize: 10
        }
      }
      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.exp = !root.exp
      }
    }

    // next hours, slide open
    Item {
      visible: Weather.loaded && height > 0.5
      width: parent.width
      height: root.exp ? hoursRow.height + 4 : 0
      clip: true
      Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

      Row {
        id: hoursRow
        width: parent.width
        Repeater {
          model: Weather.hourly
          Column {
            required property var modelData
            width: body.width / 6
            spacing: 2
            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              text: modelData.label
              color: Colors.subtext
              font.family: Theme.font
              font.pixelSize: 10
            }
            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              text: Weather.iconFor(modelData.code, modelData.night)
              color: Colors.accent
              font.family: Theme.font
              font.pixelSize: 18
            }
            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              text: modelData.tempC + "°"
              color: Colors.text
              font.family: Theme.font
              font.pixelSize: 12
              font.bold: true
            }
            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              text: modelData.rain + "%"
              color: Colors.subtext
              font.family: Theme.font
              font.pixelSize: 9
            }
          }
        }
      }
    }

    Rectangle { visible: Weather.loaded; width: parent.width; height: 1; color: Theme.edgeSoft }

    // details
    Row {
      visible: Weather.loaded
      width: parent.width
      Repeater {
        model: [
          { v: Weather.humidity + "%", l: "Humidity" },
          { v: Weather.windMph + " mph " + Weather.windDir, l: "Wind" },
          { v: String(Weather.uv), l: "UV" },
          { v: Weather.precipMm.toFixed(1) + " mm", l: "Rain" }
        ]
        Column {
          required property var modelData
          width: body.width / 4
          spacing: 1
          Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: modelData.v
            color: Colors.text
            font.family: Theme.font
            font.pixelSize: 11
            font.bold: true
            elide: Text.ElideRight
          }
          Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: modelData.l
            color: Colors.subtext
            font.family: Theme.font
            font.pixelSize: 9
          }
        }
      }
    }

    Rectangle { visible: Weather.loaded; width: parent.width; height: 1; color: Theme.edgeSoft }

    // 3-day forecast
    Row {
      visible: Weather.loaded
      width: parent.width
      Repeater {
        model: Weather.forecast
        Column {
          required property var modelData
          width: body.width / 3
          spacing: 2
          Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: modelData.label === "Today" ? "Today" : modelData.label.substring(0, 3)
            color: Colors.subtext
            font.family: Theme.font
            font.pixelSize: 10
          }
          Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: Weather.iconFor(modelData.code, false)
            color: Colors.accent
            font.family: Theme.font
            font.pixelSize: 20
          }
          Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: modelData.maxC + "° / " + modelData.minC + "°"
            color: Colors.text
            font.family: Theme.font
            font.pixelSize: 11
          }
        }
      }
    }
  }
}
