// StatsCard.qml — four rings (CPU, memory, disk and battery / GPU / temperature) and a CPU history line.
// Tap the Disk ring to slide open the list of drives.
import QtQuick

Card {
  id: root

  property bool storageOpen: false
  signal closeDrawer()

  height: 168 + (wrap.height > 0.5 ? 10 + wrap.height : 0)

  readonly property bool hasGpu: SystemStats.gpuLoad >= 0

  Row {
    id: rings
    width: parent.width
    height: 86

    Ring {
      width: rings.width / 4
      height: rings.height
      fraction: SystemStats.cpu / 100
      valueText: Math.round(SystemStats.cpu) + "%"
      label: "CPU"
    }
    Ring {
      width: rings.width / 4
      height: rings.height
      fraction: SystemStats.ram / 100
      valueText: Math.round(SystemStats.ram) + "%"
      label: "RAM"
    }
    Ring {
      width: rings.width / 4
      height: rings.height
      fraction: SystemStats.diskTotalGb > 0 ? SystemStats.diskUsedGb / SystemStats.diskTotalGb : 0
      valueText: SystemStats.diskTotalGb > 0 ? Math.round(100 * SystemStats.diskUsedGb / SystemStats.diskTotalGb) + "%" : "–"
      label: root.storageOpen ? "Disk ▴" : "Disk ▾"
    }
    // laptop: battery. desktop: GPU load, or CPU temperature if there is no GPU reading
    Ring {
      width: rings.width / 4
      height: rings.height
      fraction: SystemStats.hasBattery ? SystemStats.batteryPct / 100
              : root.hasGpu ? SystemStats.gpuLoad / 100
              : Math.max(0, SystemStats.cpuTemp) / 100
      valueText: SystemStats.hasBattery ? Math.round(SystemStats.batteryPct) + "%"
               : root.hasGpu ? SystemStats.gpuLoad + "%"
               : (SystemStats.cpuTemp >= 0 ? SystemStats.cpuTemp + "°" : "–")
      label: SystemStats.hasBattery ? (SystemStats.charging ? "Charging" : "Battery") : (root.hasGpu ? "GPU" : "Temp")
    }
  }

  MouseArea {
    x: rings.width / 2
    width: rings.width / 4
    height: rings.height
    cursorShape: Qt.PointingHandCursor
    onClicked: root.storageOpen = !root.storageOpen
  }

  Sparkline {
    id: spark
    anchors.top: rings.bottom
    anchors.topMargin: 8
    width: parent.width
    height: 38
    values: SystemStats.cpuHistory
    points: SystemStats.historyLength
  }

  Row {
    id: info
    anchors.top: spark.bottom
    anchors.topMargin: 6
    width: parent.width
    spacing: 12

    Text {
      text: SystemStats.ramUsedGb.toFixed(1) + " / " + SystemStats.ramTotalGb.toFixed(1) + " GB"
      color: Colors.subtext
      font.family: Theme.font
      font.pixelSize: 10
    }
    Text {
      visible: SystemStats.cpuTemp >= 0
      text: "CPU " + SystemStats.cpuTemp + "°"
      color: Colors.subtext
      font.family: Theme.font
      font.pixelSize: 10
    }
    Text {
      visible: SystemStats.gpuTemp >= 0
      text: "GPU " + SystemStats.gpuTemp + "°"
      color: Colors.subtext
      font.family: Theme.font
      font.pixelSize: 10
    }
  }

  // drive list, slides open under the stats
  Item {
    id: wrap
    anchors.top: info.bottom
    anchors.topMargin: 10
    width: parent.width
    height: root.storageOpen ? drives.height : 0
    clip: true
    visible: height > 0.5
    Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    StorageCard {
      id: drives
      width: parent.width
      embedded: true
      active: root.storageOpen
      onCloseDrawer: root.closeDrawer()
    }
  }
}
