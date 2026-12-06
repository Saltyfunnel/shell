import QtQuick
import QtQuick.Layouts

Item {
    id: card

    // Map these to your Colors singleton
    property color fg: "#e6e1e9"
    property color dim: "#938f99"
    property color accent: "#8ab4f8"
    property color hover: "#36343b"
    property color errorColor: "#f2b8b5"

    property string pendingSsid: ""

    implicitWidth: 320
    implicitHeight: col.implicitHeight

    Component.onCompleted: { Connectivity.users++; Connectivity.scanWifi() }
    Component.onDestruction: Connectivity.users--

    ColumnLayout {
        id: col
        width: parent.width
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                text: "Wi-Fi"
                color: card.fg
                font.pixelSize: 15
                font.bold: true
                Layout.fillWidth: true
            }
            Text {
                text: Connectivity.wifiScanning ? "Scanning…" : "Scan"
                color: card.accent
                font.pixelSize: 12
                visible: Connectivity.wifiEnabled
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Connectivity.scanWifi()
                }
            }
            Toggle {
                checked: Connectivity.wifiEnabled
                onColor: card.accent
                onToggled: (v) => Connectivity.setWifi(v)
            }
        }

        Text {
            visible: Connectivity.ethConnected
            text: "Ethernet connected"
            color: card.dim
            font.pixelSize: 12
        }

        Text {
            visible: !Connectivity.wifiEnabled
            text: "Wi-Fi is off"
            color: card.dim
            font.pixelSize: 12
        }

        Text {
            visible: Connectivity.wifiEnabled && Connectivity.networks.length === 0
            text: "No networks found"
            color: card.dim
            font.pixelSize: 12
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 260)
            visible: Connectivity.wifiEnabled
            clip: true
            spacing: 2
            model: Connectivity.networks
            boundsBehavior: Flickable.StopAtBounds

            delegate: Column {
                id: del
                required property var modelData
                readonly property bool secured: modelData.security !== "" && modelData.security !== "--"
                readonly property bool known: Connectivity.isKnown(modelData.ssid)
                width: list.width
                spacing: 4

                Rectangle {
                    width: parent.width
                    height: 38
                    radius: 8
                    color: ma.containsMouse ? card.hover : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        SignalBars {
                            signal: del.modelData.signal
                            onColor: del.modelData.active ? card.accent : card.fg
                            offColor: card.dim
                            opacity: 0.9
                        }
                        Text {
                            text: del.modelData.ssid
                            color: del.modelData.active ? card.accent : card.fg
                            font.pixelSize: 13
                            font.bold: del.modelData.active
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            text: Connectivity.connecting === del.modelData.ssid ? "Connecting…"
                                : del.modelData.active ? "Connected"
                                : del.known ? "Saved"
                                : del.secured ? "Secured" : "Open"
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
                            var n = del.modelData
                            if (mouse.button === Qt.RightButton) {
                                if (del.known) Connectivity.forgetWifi(n.ssid)
                                return
                            }
                            if (n.active) { Connectivity.disconnectWifi(n.ssid); return }
                            if (!del.secured || del.known) {
                                card.pendingSsid = ""
                                Connectivity.connectWifi(n.ssid, "")
                            } else {
                                card.pendingSsid = n.ssid
                                pw.text = ""
                                pw.forceActiveFocus()
                            }
                        }
                    }
                }

                Rectangle {
                    visible: card.pendingSsid === del.modelData.ssid
                    width: parent.width
                    height: 36
                    radius: 8
                    color: card.hover
                    border.color: card.accent
                    border.width: 1

                    TextInput {
                        id: pw
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        color: card.fg
                        font.pixelSize: 13
                        clip: true
                        onAccepted: {
                            Connectivity.connectWifi(del.modelData.ssid, text)
                            card.pendingSsid = ""
                            text = ""
                        }
                        Text {
                            visible: pw.text === ""
                            text: "Password, then Enter"
                            color: card.dim
                            font.pixelSize: 13
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Keys.onEscapePressed: { card.pendingSsid = ""; text = "" }
                    }
                }
            }
        }

        Text {
            visible: Connectivity.wifiError !== ""
            text: Connectivity.wifiError
            color: card.errorColor
            font.pixelSize: 11
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Text {
            visible: Connectivity.wifiEnabled && Connectivity.networks.length > 0
            text: "Click to connect · right-click to forget"
            color: card.dim
            font.pixelSize: 10
        }
    }
}
