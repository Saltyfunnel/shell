// NotifCard.qml — notification history (newest first). Click one to remove it.
import QtQuick

Card {
  id: root

  padding: 12
  readonly property int count: Notifs.history.length
  readonly property int listH: Math.min(count * 54, 162)

  height: 2 * padding + 24 + 8 + (count > 0 ? listH : 26)
  Behavior on height { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }

  // header row
  Item {
    id: head
    width: parent.width
    height: 24

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: "Notifications" + (root.count > 0 ? "  " + root.count : "")
      color: Colors.text
      font.family: Theme.font
      font.pixelSize: 13
      font.bold: true
    }
    Text {
      visible: root.count > 0
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      text: "Clear all"
      color: m.containsMouse ? Colors.text : Colors.subtext
      font.family: Theme.font
      font.pixelSize: 11
      MouseArea {
        id: m
        anchors.fill: parent
        anchors.margins: -6
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Notifs.clearAll()
      }
    }
  }

  Text {
    visible: root.count === 0
    anchors.top: head.bottom
    anchors.topMargin: 8
    text: "All quiet."
    color: Colors.subtext
    font.family: Theme.font
    font.pixelSize: 12
  }

  ListView {
    visible: root.count > 0
    anchors.top: head.bottom
    anchors.topMargin: 8
    width: parent.width
    height: root.listH
    clip: true
    spacing: 4
    boundsBehavior: Flickable.StopAtBounds
    model: Notifs.history

    delegate: Rectangle {
      id: row
      required property var modelData
      width: ListView.view.width
      height: 50
      radius: Theme.radiusSm + 2
      color: rm.containsMouse ? Theme.tileHover : Colors.track

      Row {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 10

        Item {
          width: 32; height: 32
          anchors.verticalCenter: parent.verticalCenter
          Image {
            anchors.fill: parent
            source: row.modelData.icon
            fillMode: Image.PreserveAspectFit
            sourceSize: Qt.size(64, 64)
            visible: status === Image.Ready
          }
          Text {
            anchors.centerIn: parent
            visible: row.modelData.icon === ""
            text: "󰂚"
            color: Colors.accent
            font.family: Theme.font
            font.pixelSize: 18
          }
        }
        Column {
          width: parent.width - 32 - 10 - 34
          anchors.verticalCenter: parent.verticalCenter
          Text {
            width: parent.width
            text: row.modelData.summary
            color: Colors.text
            font.family: Theme.font
            font.pixelSize: 12
            font.bold: true
            elide: Text.ElideRight
          }
          Text {
            width: parent.width
            text: row.modelData.body !== "" ? row.modelData.body : row.modelData.app
            color: Colors.subtext
            font.family: Theme.font
            font.pixelSize: 11
            elide: Text.ElideRight
            textFormat: Text.PlainText
          }
        }
        Text {
          width: 34
          anchors.verticalCenter: parent.verticalCenter
          horizontalAlignment: Text.AlignRight
          text: Notifs.ago(row.modelData.time)
          color: Colors.subtext
          font.family: Theme.font
          font.pixelSize: 10
        }
      }
      MouseArea {
        id: rm
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Notifs.remove(row.modelData.id)
      }
    }
  }
}
