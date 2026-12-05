pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "../../Common"

// App launcher page (Super+D): a grid of app tiles (4 columns) that scrolls vertically.
// The selected tile lifts, gets an accent ring and a soft glow (same spring as the pill),
// and a detail line below the grid shows its name, description and what Enter does.
//   Type                      filter apps (the best match is selected)
//   Arrow keys                move in the grid (Tab / Shift+Tab: next / previous)
//   Page Up / Down            jump a page (one screen of rows)
//   Enter or left click       launch (or install a package)
//   Right click or Delete     hide / unhide the app
//   Esc                       clears the search, then leaves the "hidden" view, then closes the island
// With an empty search the most used apps come first, then everything else A-Z.
// With 2+ letters typed, matching packages from the official repos that are not installed
// yet follow the apps; Enter on one installs it in a kitty window.
// Keys arrive through the pill's Keys.forwardTo (see Island.qml).
Item {
    id: root
    signal done()
    readonly property int rows: 4            // visible rows of tiles; the grid scrolls for more
    readonly property int cellH: 100
    readonly property int minCellW: 88
    // Same hairline as the card border.
    readonly property color hairline: Qt.rgba(Theme.textPrimary.r, Theme.textPrimary.g, Theme.textPrimary.b, 0.20)
    implicitHeight: col.implicitHeight

    property string query: ""
    property int selected: 0
    // When true, hidden apps are listed too (dimmed) so they can be unhidden.
    property bool showHidden: false

    // Packages from the official repos that match the search (not installed yet).
    PkgSearch { id: pk; query: root.query; limit: 8 }

    // Flat list of { e: DesktopEntry } or { pkg: package }.
    readonly property var results: {
        const q = root.query.trim()
        if (q !== "") {
            // With package results after the apps, only the best matching apps are kept.
            const apps = Apps.search(q, pk.clean.length >= 2 ? 40 : 120, root.showHidden).map(e => ({ e: e }))
            const extra = root.showHidden ? [] : pk.results.map(p => ({ pkg: p }))
            return apps.concat(extra)
        }
        // Most used first, then everything else alphabetical.
        const top = root.showHidden ? [] : Apps.top(1000)
        const ids = top.map(e => e.id)
        const rest = Apps.list(1000, root.showHidden).filter(e => ids.indexOf(e.id) < 0)
        return top.concat(rest).map(e => ({ e: e }))
    }
    readonly property var current: root.results[root.selected]
    // Tiles per row, from the width the page was given.
    readonly property int cols: Math.max(1, Math.floor(grid.width / root.minCellW))
    onResultsChanged: if (selected >= results.length) selected = Math.max(0, results.length - 1)

    function reset() { pk.reset(); query = ""; selected = 0; showHidden = false; grid.positionViewAtBeginning() }
    function move(d) { if (results.length > 0) selected = Math.max(0, Math.min(results.length - 1, selected + d)) }
    // Terminal apps (Terminal=true in the .desktop file, e.g. btop) need a terminal around them.
    function run(entry) {
        if (entry.runInTerminal)
            Quickshell.execDetached(["kitty", "-e"].concat(entry.command.filter(a => !/^%[a-zA-Z]$/.test(a))))
        else
            entry.execute()
    }
    function launch(entry) { if (!entry) return; Apps.recordLaunch(entry); run(entry); done() }
    function install(p) { if (!p) return; pk.install(p); done() }
    // Enter / click on a result: launch the app or install the package.
    function activate(item) { if (!item) return; if (item.pkg) install(item.pkg); else launch(item.e) }
    function toggleHide(entry) { if (entry) Apps.toggleHidden(entry) }
    // Keep the text field in sync when the query changes from the forwarded-keys path.
    onQueryChanged: { selected = 0; if (field.text !== query) field.text = query }
    onShowHiddenChanged: selected = 0

    // Navigation keys. `inField` is true when the text field itself has focus: it then handles
    // typing, Backspace and Delete on its own. Otherwise the keys arrive forwarded from the pill
    // (see Island.qml) and the typed text is collected here.
    function handleKey(e, inField) {
        if (e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return
        if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab) { root.move(-1); e.accepted = true }
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) { root.move(1); e.accepted = true }
        else if (e.key === Qt.Key_Up) { root.move(-root.cols); e.accepted = true }
        else if (e.key === Qt.Key_Down) { root.move(root.cols); e.accepted = true }
        else if (e.key === Qt.Key_PageUp) { root.move(-root.cols * root.rows); e.accepted = true }
        else if (e.key === Qt.Key_PageDown) { root.move(root.cols * root.rows); e.accepted = true }
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { root.activate(root.current); e.accepted = true }
        else if (e.key === Qt.Key_Escape) {
            if (root.query !== "") root.query = ""
            else if (root.showHidden) root.showHidden = false
            else root.done()
            e.accepted = true
        }
        else if (inField) return
        else if (e.key === Qt.Key_Delete) { root.toggleHide(root.current?.e); e.accepted = true }
        else if (e.key === Qt.Key_Backspace) { if (root.query.length > 0) root.query = root.query.slice(0, -1); e.accepted = true }
        else if (e.text.length === 1 && e.text >= " " && e.text !== "\x7f") { root.query += e.text; e.accepted = true }
    }
    Keys.onPressed: e => root.handleKey(e, false)

    // When the page appears, focus the field (after the island's own focus reset on open).
    onVisibleChanged: if (visible) focusTimer.restart()
    Timer { id: focusTimer; interval: 200; onTriggered: if (root.visible && root.enabled) field.forceActiveFocus() }

    Column {
        id: col
        width: parent.width
        spacing: 10

        // Search pill.
        Item {
            width: parent.width; height: 44
            Rectangle {
                anchors.fill: parent; radius: 22
                color: Theme.field
                border.width: 1; border.color: field.activeFocus ? Theme.fill : root.hairline
                Behavior on border.color { ColorAnimation { duration: Theme.durMicro } }
                Rectangle {
                    x: 7; anchors.verticalCenter: parent.verticalCenter
                    width: 30; height: 30; radius: 15
                    color: Theme.fill
                    Icon { anchors.centerIn: parent; name: "search"; size: 16; tone: "white" }
                }
                TextInput {
                    id: field
                    x: 50; width: parent.width - 50 - 68; anchors.verticalCenter: parent.verticalCenter
                    clip: true
                    color: Theme.textPrimary
                    selectionColor: Theme.fill; selectedTextColor: Theme.onAccent
                    font.family: Theme.font; font.pixelSize: Theme.fontBody
                    onTextEdited: root.query = text
                    Keys.onPressed: e => root.handleKey(e, true)
                    Text {
                        visible: field.text === ""
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Search apps & packages"
                        color: Theme.textSecondary
                        font.family: Theme.font; font.pixelSize: Theme.fontBody
                    }
                }
                // "esc" closes the island; "clear" empties the search.
                Rectangle {
                    anchors.right: parent.right; anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: chipLabel.implicitWidth + 16; height: 22; radius: 11
                    color: chipMouse.containsMouse ? Theme.hover : Theme.subtle
                    Behavior on color { ColorAnimation { duration: Theme.durMicro } }
                    Text {
                        id: chipLabel
                        anchors.centerIn: parent
                        text: root.query !== "" ? "clear" : "esc"
                        color: Theme.textSecondary
                        font.family: Theme.font; font.pixelSize: Theme.fontTiny
                    }
                    MouseArea {
                        id: chipMouse
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { if (root.query !== "") root.query = ""; else root.done() }
                    }
                }
                MouseArea { anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.rightMargin: 70; z: -1; cursorShape: Qt.IBeamCursor; onClicked: field.forceActiveFocus() }
            }
        }

        // The grid: scrolls with the wheel or with the arrow keys that follow the selection.
        // No visible scrollbar. Fixed height, so the pill does not jump while you type.
        Item {
            width: parent.width; height: root.rows * root.cellH
            GridView {
                id: grid
                anchors.fill: parent
                clip: true
                model: root.results
                cellWidth: width / root.cols
                cellHeight: root.cellH
                boundsBehavior: Flickable.StopAtBounds

                // Keep the keyboard selection in view.
                Connections {
                    target: root
                    function onSelectedChanged() { grid.positionViewAtIndex(root.selected, GridView.Contain) }
                    function onResultsChanged() {
                        if (root.selected === 0) grid.positionViewAtBeginning()
                        else grid.positionViewAtIndex(root.selected, GridView.Contain)
                    }
                }

                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property bool sel: root.selected === cell.index
                    readonly property bool isPkg: cell.modelData.pkg !== undefined
                    readonly property bool isHiddenApp: !cell.isPkg && Apps.isHidden(cell.modelData.e)
                    width: grid.cellWidth; height: grid.cellHeight

                    Rectangle {
                        id: tile
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 8
                        width: 60; height: 60; radius: 20
                        color: cell.sel ? Theme.raised : Theme.field
                        border.width: cell.sel ? 2 : 0
                        border.color: Theme.fill
                        opacity: cell.isHiddenApp ? 0.45 : 1
                        // The selected tile lifts with a little overshoot, like the pill itself.
                        scale: tileMouse.pressed ? 0.94 : (cell.sel ? 1.1 : 1)
                        Behavior on scale { NumberAnimation { duration: Theme.durNormal; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
                        Behavior on color { ColorAnimation { duration: Theme.durFast } }

                        // Soft accent glow behind the selected tile.
                        Rectangle {
                            z: -1
                            anchors.fill: parent; anchors.margins: -7
                            radius: tile.radius + 7
                            color: Qt.rgba(Theme.fill.r, Theme.fill.g, Theme.fill.b, 0.18)
                            opacity: cell.sel ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                        }
                        Image {
                            visible: !cell.isPkg || cell.modelData.pkg.icon !== ""
                            anchors.centerIn: parent
                            width: 38; height: 38; sourceSize: Qt.size(76, 76)
                            source: cell.isPkg ? cell.modelData.pkg.icon : Apps.iconFor(cell.modelData.e); smooth: true; asynchronous: true
                        }
                        // Packages without an icon in the icon theme get a plus.
                        Icon {
                            visible: cell.isPkg && cell.modelData.pkg.icon === ""
                            anchors.centerIn: parent; name: "plus"; size: 24; tone: "accent"
                        }
                        // Small corner badge for packages that are not installed yet.
                        Rectangle {
                            visible: cell.isPkg
                            anchors.right: parent.right; anchors.top: parent.top
                            anchors.rightMargin: -3; anchors.topMargin: -3
                            width: 18; height: 18; radius: 9
                            color: Theme.fill
                            Icon { anchors.centerIn: parent; name: "plus"; size: 11; tone: "white" }
                        }
                    }
                    Text {
                        anchors.top: tile.bottom; anchors.topMargin: 10
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width - 8
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight; textFormat: Text.PlainText
                        text: cell.isPkg ? cell.modelData.pkg.name : cell.modelData.e.name
                        color: cell.sel ? Theme.textPrimary : Theme.textSecondary
                        opacity: cell.isHiddenApp ? 0.45 : 1
                        Behavior on color { ColorAnimation { duration: Theme.durFast } }
                        font.family: Theme.font; font.pixelSize: Theme.fontTiny; font.weight: cell.sel ? Font.DemiBold : Font.Normal
                    }
                    MouseArea {
                        id: tileMouse
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        // Real pointer movement only: scrolling under a still pointer must not steal the selection.
                        onPositionChanged: root.selected = cell.index
                        onClicked: m => {
                            if (m.button === Qt.RightButton) { if (!cell.isPkg) root.toggleHide(cell.modelData.e) }
                            else root.activate(cell.modelData)
                        }
                    }
                }
            }
            Text {
                visible: root.results.length === 0
                anchors.centerIn: parent
                text: "No apps found"
                color: Theme.textSecondary; font.family: Theme.font; font.pixelSize: Theme.fontLabel
            }
        }

        // Detail line for the selected tile: name and description on the left, what Enter does on the right.
        Item {
            id: info
            width: parent.width; height: 28
            visible: root.current !== undefined
            Rectangle {
                anchors.fill: parent; radius: 14
                color: Theme.subtle
            }
            Row {
                id: chips
                anchors.right: parent.right; anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                // What Enter does.
                Rectangle {
                    width: enterText.implicitWidth + 16; height: 20; radius: 10
                    color: Theme.fill
                    Text {
                        id: enterText
                        anchors.centerIn: parent
                        text: root.current?.pkg ? "↵ install" : "↵ open"
                        color: Theme.onAccent
                        font.family: Theme.font; font.pixelSize: Theme.fontTiny; font.weight: Font.DemiBold
                    }
                }
            }
            Text {
                id: infoName
                x: 14; anchors.verticalCenter: parent.verticalCenter
                text: root.current ? (root.current.pkg ? root.current.pkg.name : root.current.e.name) : ""
                elide: Text.ElideRight; textFormat: Text.PlainText
                width: Math.min(implicitWidth, info.width * 0.4)
                color: Theme.textPrimary
                font.family: Theme.font; font.pixelSize: Theme.fontCaption; font.weight: Font.DemiBold
            }
            Text {
                anchors.left: infoName.right; anchors.leftMargin: 10
                anchors.right: chips.left; anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight; textFormat: Text.PlainText
                text: !root.current ? "" : root.current.pkg
                    ? (root.current.pkg.repo + "  ·  " + root.current.pkg.ver + "  ·  " + root.current.pkg.desc)
                    : (root.current.e.comment || root.current.e.genericName || "")
                color: Theme.textSecondary
                font.family: Theme.font; font.pixelSize: Theme.fontCaption
            }
        }

        // Footer: position counter on the left (or the unhide hint), hidden-apps toggle on the right.
        Item {
            width: parent.width; height: 22
            Text {
                anchors.left: parent.left; anchors.leftMargin: 12
                anchors.right: toggleChip.visible ? toggleChip.left : parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: root.showHidden ? "Right-click to unhide" : (root.results.length > 0 ? (root.selected + 1) + " / " + root.results.length : "")
                color: Theme.textSecondary; font.family: Theme.font; font.pixelSize: Theme.fontCaption
            }
            Rectangle {
                id: toggleChip
                visible: root.showHidden || Apps.hidden.length > 0
                anchors.right: parent.right; anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                width: toggleLabel.implicitWidth + 18; height: 22; radius: 11
                color: toggleMouse.containsMouse ? Theme.hover : Theme.subtle
                Behavior on color { ColorAnimation { duration: Theme.durMicro } }
                Text {
                    id: toggleLabel
                    anchors.centerIn: parent
                    text: root.showHidden ? "Done" : "Hidden (" + Apps.hidden.length + ")"
                    color: toggleMouse.containsMouse ? Theme.textPrimary : Theme.textSecondary
                    font.family: Theme.font; font.pixelSize: Theme.fontCaption
                }
                MouseArea {
                    id: toggleMouse
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: root.showHidden = !root.showHidden
                }
            }
        }
    }
}
