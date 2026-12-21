import QtQuick
import Quickshell
import Quickshell.Io

Item {
  id: root
  property var shell: null
  readonly property var library: shell ? shell.appLibrary : null
  property int appsRevision: 0
  readonly property string payload: serializeApps(appsRevision)
  visible: false

  function serializeApps(revision) {
    if (!library) return ""
    const entries = library.sortedEntries("").map(row => {
      const entry = row.entry
      const command = Array.from(entry.command || [])
      return {
        id: entry.id,
        name: library.entryName(entry),
        icon: (Array.isArray(entry.icon) ? entry.icon[0] : entry.icon) || "",
        iconSource: library.iconSource(entry.icon),
        categories: Array.from(entry.categories || []),
        webApp: command[0] === "omarchy-launch-webapp",
        terminal: entry.runInTerminal ? command.filter(word => !/^%[a-zA-Z]$/.test(word)) : []
      }
    })
    return JSON.stringify(entries)
  }

  onPayloadChanged: refresh.restart()
  Component.onCompleted: refresh.restart()

  Connections {
    target: root.library
    function onAppsChanged() { root.appsRevision++ }
  }

  Timer {
    id: refresh
    interval: 200
    onTriggered: {
      if (catalog.path && root.payload) catalog.setText(root.payload)
    }
  }

  FileView {
    id: catalog
    path: {
      const runtime = Quickshell.env("XDG_RUNTIME_DIR")
      return runtime ? runtime + "/omarchy-pad-stage-apps.json" : ""
    }
    atomicWrites: true
    printErrors: false
    onSaveFailed: error => console.warn("Stage app catalog could not be saved", error)
  }
}
