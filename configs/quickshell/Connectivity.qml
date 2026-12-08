pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Wi-Fi (nmcli) and Bluetooth (bluetoothctl) state + actions.
// Cards bump `users` while visible so polling is fast only when needed.
Singleton {
    id: root

    property int users: 0
    readonly property bool active: users > 0 || scanning

    // Wi-Fi
    property bool wifiEnabled: false
    property bool ethConnected: false
    property string wifiSsid: ""
    property int wifiSignal: 0
    property var networks: []
    property var knownSsids: []
    property bool scanning: false          // set by Drawer.qml while it is open
    readonly property bool wifiScanning: wifiScan.running
    property string connecting: ""
    property string wifiError: ""

    property bool hasWifi: false

    // Compatibility names used by the existing ToggleRow / Bar
    readonly property bool connected: wifiSsid !== "" || ethConnected
    readonly property bool isWifi: wifiSsid !== ""
    readonly property string connName: wifiSsid !== "" ? wifiSsid : (ethConnected ? "Ethernet" : "")
    readonly property bool powered: btPowered
    readonly property bool hasAdapter: btAvailable
    readonly property var devices: btDevices

    function runBt(cmd) {
        Quickshell.execDetached(cmd)
        soon.restart()
    }

    // Bluetooth
    property bool btAvailable: false
    property bool btPowered: false
    property bool btScanning: btScan.running
    property var btDevices: []
    property string btBusy: ""
    property string btConnectedName: ""

    // ---------- polling ----------
    function refresh() {
        if (!wifiStatus.running) wifiStatus.running = true
        if (!btStatus.running) btStatus.running = true
    }

    Timer {
        interval: root.active ? 3000 : 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Timer {
        id: soon
        interval: 1200
        onTriggered: root.refresh()
    }

    // ---------- Wi-Fi ----------
    Process {
        id: wifiStatus
        command: ["sh", "-c",
            "nmcli radio wifi; nmcli -t --escape no -f TYPE,STATE dev; echo '---'; " +
            "nmcli -t --escape no -f ACTIVE,SIGNAL,SECURITY,SSID dev wifi list --rescan no; echo '---'; " +
            "nmcli -t --escape no -f NAME,TYPE connection show"]
        stdout: StdioCollector { onStreamFinished: root.parseWifi(text) }
    }

    function parseWifi(text) {
        var sec = 0, enabled = false, eth = false, wifiDev = false
        var nets = {}, known = [], active = "", sig = 0
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var l = lines[i]
            if (l === "---") { sec++; continue }
            if (l === "") continue
            if (sec === 0) {
                if (i === 0) enabled = (l.trim() === "enabled")
                else if (l.indexOf("ethernet:connected") === 0) eth = true
                if (i > 0 && l.indexOf("wifi:") === 0) wifiDev = true
            } else if (sec === 1) {
                var a = l.split(":")
                if (a.length < 4) continue
                var ssid = a.slice(3).join(":")
                if (ssid === "") continue
                var s = parseInt(a[1]) || 0
                var isActive = (a[0] === "yes")
                if (isActive) { active = ssid; sig = s }
                var old = nets[ssid]
                if (!old || (!old.active && (isActive || old.signal < s)))
                    nets[ssid] = { ssid: ssid, signal: s, security: a[2], active: isActive }
            } else {
                var k = l.lastIndexOf(":")
                if (l.substring(k + 1) === "802-11-wireless") known.push(l.substring(0, k))
            }
        }
        var list = []
        for (var key in nets) list.push(nets[key])
        list.sort(function (x, y) {
            if (x.active !== y.active) return x.active ? -1 : 1
            return y.signal - x.signal
        })
        wifiEnabled = enabled
        hasWifi = wifiDev
        ethConnected = eth
        wifiSsid = active
        wifiSignal = sig
        knownSsids = known
        networks = list
    }

    function isKnown(ssid) { return knownSsids.indexOf(ssid) !== -1 }

    function setWifi(on) {
        wifiEnabled = on
        Quickshell.execDetached(["nmcli", "radio", "wifi", on ? "on" : "off"])
        soon.restart()
    }

    Process {
        id: wifiScan
        command: ["nmcli", "dev", "wifi", "rescan"]
        onExited: soon.restart()
    }

    function scanWifi() {
        if (wifiEnabled && !wifiScan.running) wifiScan.running = true
    }

    Process {
        id: connectProc
        property string ssid: ""
        property string pw: ""
        command: ["sh", "-c",
            "if [ -n \"$2\" ]; then nmcli --wait 20 dev wifi connect \"$1\" password \"$2\"; " +
            "else nmcli --wait 20 dev wifi connect \"$1\"; fi 2>&1",
            "sh", ssid, pw]
        stdout: StdioCollector { id: connectOut }
        onExited: (code) => {
            root.connecting = ""
            root.wifiError = (code === 0) ? "" : connectOut.text.trim().split("\n")[0]
            root.refresh()
        }
    }

    function connectWifi(ssid, password) {
        if (connectProc.running) return
        wifiError = ""
        connecting = ssid
        connectProc.ssid = ssid
        connectProc.pw = password || ""
        connectProc.running = true
    }

    function disconnectWifi(ssid) {
        Quickshell.execDetached(["nmcli", "connection", "down", "id", ssid])
        soon.restart()
    }

    function forgetWifi(ssid) {
        Quickshell.execDetached(["nmcli", "connection", "delete", "id", ssid])
        soon.restart()
    }

    // ---------- Bluetooth ----------
    Process {
        id: btStatus
        command: ["sh", "-c",
            "bluetoothctl show 2>/dev/null | grep 'Powered:'; echo '---'; " +
            "bluetoothctl devices 2>/dev/null; echo '---'; " +
            "bluetoothctl devices Paired 2>/dev/null; echo '---'; " +
            "bluetoothctl devices Connected 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: root.parseBt(text) }
    }

    function parseBt(text) {
        var sec = 0, powered = false, avail = false
        var all = {}, paired = {}, conn = {}
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var l = lines[i].trim()
            if (l === "---") { sec++; continue }
            if (!l) continue
            if (sec === 0) {
                if (l.indexOf("Powered:") === 0) { avail = true; powered = l.indexOf("yes") > 0 }
            } else {
                var m = l.match(/^Device\s+([0-9A-Fa-f:]{17})\s*(.*)$/)
                if (!m) continue
                if (sec === 1) all[m[1]] = m[2] || m[1]
                else if (sec === 2) paired[m[1]] = true
                else conn[m[1]] = true
            }
        }
        var list = [], cname = ""
        for (var mac in all) {
            var p = !!paired[mac], c = !!conn[mac], name = all[mac]
            // skip unnamed nearby junk (name is just the MAC)
            if (!p && name.replace(/-/g, ":").toUpperCase() === mac.toUpperCase()) continue
            list.push({ mac: mac, name: name, paired: p, connected: c })
            if (c && !cname) cname = name
        }
        list.sort(function (x, y) {
            if (x.connected !== y.connected) return x.connected ? -1 : 1
            if (x.paired !== y.paired) return x.paired ? -1 : 1
            return x.name.localeCompare(y.name)
        })
        btAvailable = avail
        btPowered = powered
        btDevices = list
        btConnectedName = cname
    }

    function setBt(on) {
        btPowered = on
        Quickshell.execDetached(["sh", "-c",
            on ? "rfkill unblock bluetooth; bluetoothctl power on" : "bluetoothctl power off"])
        soon.restart()
    }

    Process {
        id: btScan
        command: ["bluetoothctl", "--timeout", "10", "scan", "on"]
        onExited: soon.restart()
    }

    function scanBt() {
        if (btPowered && !btScan.running) btScan.running = true
    }

    Process {
        id: btAction
        property string mac: ""
        property string script: ""
        command: ["sh", "-c", script, "sh", mac]
        onExited: { root.btBusy = ""; root.refresh() }
    }

    function toggleBt(dev) {
        if (btAction.running) return
        btBusy = dev.mac
        btAction.mac = dev.mac
        if (dev.connected)
            btAction.script = "bluetoothctl disconnect \"$1\""
        else if (dev.paired)
            btAction.script = "timeout 25 bluetoothctl connect \"$1\""
        else
            btAction.script = "timeout 40 bluetoothctl pair \"$1\" && bluetoothctl trust \"$1\" && timeout 25 bluetoothctl connect \"$1\""
        btAction.running = true
    }

    function forgetBt(mac) {
        Quickshell.execDetached(["bluetoothctl", "remove", mac])
        soon.restart()
    }
}
