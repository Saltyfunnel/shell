// Card.qml — a rounded glass tile. Put children inside it; they sit inside `padding`.
import QtQuick

Rectangle {
  id: root

  default property alias content: inner.data
  property int padding: Theme.pad

  radius: Theme.radiusMd
  color: Theme.tile
  border.width: 1
  border.color: Theme.edgeSoft

  Item {
    id: inner
    anchors.fill: parent
    anchors.margins: root.padding
  }
}
