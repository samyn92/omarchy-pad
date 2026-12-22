import QtQuick
import Quickshell
import Quickshell.Io

Item {
  id: root
  property var shell: null
  readonly property var library: shell ? shell.appLibrary : null
  // Asking the library for its apps can start its first scans, which changes
  // what the asking reads: in a binding that is a loop, so the timer asks.
  property var rows: []
  // Bound to what the rows show: the library doesn't signal a new icon, from
  // its scan or a theme switch.
  readonly property string payload: serializeApps(rows)
  visible: false

  function serializeApps(rows) {
    if (!library || rows.length === 0) return ""
    // An app removed a moment ago has no entry until the timer asks again.
    const entries = rows.filter(row => row.entry).map(row => {
      const entry = row.entry
      // Without the field codes, which stand for files a shelf never passes.
      const command = Array.from(entry.command || []).filter(word => !/^%[a-zA-Z]$/.test(word))
      return {
        id: entry.id,
        name: library.entryName(entry),
        icon: (Array.isArray(entry.icon) ? entry.icon[0] : entry.icon) || "",
        iconSource: library.iconSource(entry.icon),
        categories: Array.from(entry.categories || []),
        webApp: command[0] === "omarchy-launch-webapp",
        command: command,
        terminal: !!entry.runInTerminal
      }
    })
    // Stage uses the catalog only while the shell that wrote it runs: a shell
    // that crashes can't take its file away.
    return JSON.stringify({ pid: Quickshell.processId, apps: entries })
  }

  onPayloadChanged: save.restart()
  onLibraryChanged: refresh.restart()
  Component.onCompleted: refresh.restart()
  // Turned off while the shell goes on running: Stage goes back to its own list.
  Component.onDestruction: {
    if (catalog.path) Quickshell.execDetached(["rm", "-f", "--", catalog.path])
  }

  Connections {
    target: root.library
    function onAppsChanged() { refresh.restart() }
  }

  Timer {
    id: refresh
    interval: 200
    onTriggered: root.rows = root.library ? root.library.sortedEntries("") : []
  }

  // A theme switch can change the icons twice in a row.
  Timer {
    id: save
    interval: 50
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
