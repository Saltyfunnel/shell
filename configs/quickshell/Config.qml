// Config.qml — personal settings, saved outside the QML so they can be changed from the shell.
// Weather town lives in ~/.config/edge/weather-town (plain text). Empty or missing = auto-detect from IP.
pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  readonly property string townFile: Quickshell.env("HOME") + "/.config/edge/weather-town"

  // Anything wttr.in understands: "Lhanbryde", "Elgin,Scotland", "57.63,-3.23". Empty = auto.
  property string weatherTown: ""
  property bool ready: false          // true once the file has been read (or found missing)

  // called from the weather card; saves the town and lets Weather.qml refetch
  function setWeatherTown(t) {
    const town = (t || "").trim()
    root.weatherTown = town
    save.command = ["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf "%s" "$2" > "$1"',
                    "sh", root.townFile, town]
    save.running = true
  }

  FileView {
    path: root.townFile
    watchChanges: true                 // editing the file by hand also works
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      root.weatherTown = text().trim()
      root.ready = true
    }
    onLoadFailed: root.ready = true    // no file yet: auto-detect
  }

  Process { id: save }
}
