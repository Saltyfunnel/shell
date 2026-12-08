// Ring.qml — a compact ring gauge: value in the middle, small label underneath.
// Turns red above 85%.
import QtQuick

Item {
  id: root

  property real fraction: 0          // 0..1
  property string valueText: ""
  property string label: ""
  property color ringColor: Colors.accent
  property int ringSize: 62

  implicitHeight: ringSize + 22

  property real shown: Math.max(0, Math.min(1, fraction))
  Behavior on shown { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
  onShownChanged: canvas.requestPaint()
  onRingColorChanged: canvas.requestPaint()

  Canvas {
    id: canvas
    width: root.ringSize
    height: root.ringSize
    anchors.horizontalCenter: parent.horizontalCenter

    onPaint: {
      const ctx = getContext("2d")
      ctx.reset()
      const cx = width / 2, cy = height / 2
      const r = width / 2 - 6
      ctx.lineWidth = 7
      ctx.lineCap = "round"

      ctx.strokeStyle = Colors.track
      ctx.beginPath()
      ctx.arc(cx, cy, r, 0, 2 * Math.PI)
      ctx.stroke()

      if (root.shown > 0.01) {
        ctx.strokeStyle = root.shown > 0.85 ? "#ff5f6d" : root.ringColor
        ctx.beginPath()
        ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + root.shown * 2 * Math.PI)
        ctx.stroke()
      }
    }
    Component.onCompleted: requestPaint()
  }

  Text {
    anchors.centerIn: canvas
    text: root.valueText
    color: Colors.text
    font.family: Theme.font
    font.pixelSize: 14
    font.bold: true
  }

  Text {
    anchors.top: canvas.bottom
    anchors.topMargin: 4
    anchors.horizontalCenter: parent.horizontalCenter
    text: root.label
    color: Colors.subtext
    font.family: Theme.font
    font.pixelSize: 11
  }
}
