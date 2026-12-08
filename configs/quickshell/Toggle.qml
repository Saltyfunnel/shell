import QtQuick

Rectangle {
    id: t
    property bool checked: false
    property color onColor: "#8ab4f8"
    property color offColor: "#3a3a40"
    signal toggled(bool value)

    implicitWidth: 40
    implicitHeight: 22
    radius: height / 2
    color: checked ? onColor : offColor
    Behavior on color { ColorAnimation { duration: 120 } }

    Rectangle {
        width: 16; height: 16; radius: 8; y: 3
        x: t.checked ? t.width - width - 3 : 3
        color: "#ffffff"
        Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: t.toggled(!t.checked)
    }
}
