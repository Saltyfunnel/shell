import QtQuick
import QtQuick.Layouts

Item {
    id: card

    // Map these to your Colors singleton
    property color fg: "#e6e1e9"
    property color dim: "#938f99"
    property color accent: "#8ab4f8"
    property color hover: "#36343b"

    implicitWidth: 320
    implicitHeight: col.implicitHeight

    Component.onCompleted: Connectivity.users++
    Component.onDestruction: Connectivity.users--

    ColumnLayout {
        id: col
        width: parent.width
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                text: "Bluetooth"
                color: card.fg
                font.pixelSize: 15
                font.bold: true
                Layout.fillWidth: true
            }
            Text {
                text: Connectivity.btScanning ? "Scanning…" : "Scan"
                color: card.accent
                font.pixelSize: 12
                visible: Connectivity.btPowered
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Connectivity.scanBt()
                }
            }
            Toggle {
                visible: Connectivity.btAvailable
                checked: Connectivity.btPowered
                onColor: card.accent
                onToggled: (v) => Connectivity.setBt(v)
            }
        }

        Text {
            visible: !Connectivity.btAvailable
            text: "No Bluetooth adapter found"
            color: card.dim
            font.pixelSize: 12
        }

        Text {
            visible: Connectivity.btAvailable && !Connectivity.btPowered
            text: "Bluetooth is off"
            color: card.dim
            font.pixelSize: 12
        }

        Text {
            visible: Connectivity.btPowered && Connectivity.btDevices.length === 0
            text: "No devices. Hit Scan with the device in pairing mode."
            color: card.dim
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 260)
            visible: Connectivity.btPowered
            clip: true
            spacing: 2
            model: Connectivity.btDevices
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                id: del
                required property var modelData
                width: list.width
                height: 38
                radius: 8
                color: ma.containsMouse ? card.hover : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 10

                    Rectangle {
                        width: 8; height: 8; radius: 4
                        color: del.modelData.connected ? card.accent : card.dim
                        opacity: del.modelData.connected ? 1 : 0.5
                    }
                    Text {
                        text: del.modelData.name
                        color: del.modelData.connected ? card.accent : card.fg
                        font.pixelSize: 13
                        font.bold: del.modelData.connected
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: Connectivity.btBusy === del.modelData.mac ? "Working…"
                            : del.modelData.connected ? "Connected"
                            : del.modelData.paired ? "Paired" : "New"
                        color: card.dim
                        font.pixelSize: 11
                    }
                }

                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton) {
                            if (del.modelData.paired) Connectivity.forgetBt(del.modelData.mac)
                            return
                        }
                        Connectivity.toggleBt(del.modelData)
                    }
                }
            }
        }

        Text {
            visible: Connectivity.btPowered && Connectivity.btDevices.length > 0
            text: "Click to connect/disconnect · right-click to forget"
            color: card.dim
            font.pixelSize: 10
        }
    }
}
