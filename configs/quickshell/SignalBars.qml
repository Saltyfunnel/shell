import QtQuick

Item {
    id: s
    property int signal: 0          // 0-100
    property color onColor: "#e6e1e9"
    property color offColor: "#555"
    readonly property int level: signal > 75 ? 4 : signal > 50 ? 3 : signal > 25 ? 2 : signal > 0 ? 1 : 0

    implicitWidth: 18
    implicitHeight: 14

    Repeater {
        model: 4
        Rectangle {
            required property int index
            x: index * 5
            width: 3
            height: 4 + index * 3
            y: s.height - height
            radius: 1
            color: index < s.level ? s.onColor : s.offColor
        }
    }
}
