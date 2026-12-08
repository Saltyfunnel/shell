// HSlider.qml — icon + horizontal slider + percentage. Click or drag the track, scroll to nudge,
// click the icon to mute.
import QtQuick

Item {
  id: root

  property real value: 0
  property string icon: ""
  property bool dim: false          // muted: draw the fill in the quiet colour
  property bool showPercent: true
  signal moved(real v)
  signal iconClicked()

  height: 30

  function clamp(v) { return Math.max(0, Math.min(1, v)) }

  Text {
    id: ico
    width: 26
    anchors.verticalCenter: parent.verticalCenter
    text: root.icon
    color: root.dim ? Colors.subtext : Colors.text
    font.family: Theme.font
    font.pixelSize: 18
    horizontalAlignment: Text.AlignHCenter
    MouseArea {
      anchors.fill: parent
      anchors.margins: -4
      cursorShape: Qt.PointingHandCursor
      onClicked: root.iconClicked()
    }
  }

  Rectangle {
    id: track
    anchors.left: ico.right
    anchors.leftMargin: 10
    anchors.right: pct.left
    anchors.rightMargin: 10
    anchors.verticalCenter: parent.verticalCenter
    height: 8
    radius: 4
    color: Colors.track

    Rectangle {
      width: Math.max(8, track.width * root.clamp(root.value))
      height: parent.height
      radius: 4
      color: root.dim ? Colors.subtext : Colors.accent
      Behavior on width { NumberAnimation { duration: 80 } }
      Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }

    MouseArea {
      anchors.fill: parent
      anchors.topMargin: -10
      anchors.bottomMargin: -10
      cursorShape: Qt.PointingHandCursor
      onPressed: mouse => root.moved(root.clamp(mouse.x / width))
      onPositionChanged: mouse => { if (pressed) root.moved(root.clamp(mouse.x / width)) }
      onWheel: wheel => root.moved(root.clamp(root.value + (wheel.angleDelta.y > 0 ? 0.03 : -0.03)))
    }
  }

  Text {
    id: pct
    width: root.showPercent ? 38 : 0
    visible: root.showPercent
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    text: Math.round(root.clamp(root.value) * 100) + "%"
    color: Colors.subtext
    font.family: Theme.font
    font.pixelSize: 12
    horizontalAlignment: Text.AlignRight
  }
}
