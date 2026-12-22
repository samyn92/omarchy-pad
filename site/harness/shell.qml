import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import "plugins/bar"
import "plugins/drawers"
import "plugins/picker"
import "plugins/power"

// Omarchy Pad's shell plugins together, for site/bin/screenshots: the bar with
// Omarchy's own widgets, the drawers, the picker and the power screen over the
// theme's wallpaper. Omarchy's full shell is never run here, for the reasons in
// shell/CLAUDE.md, so this hands the plugins what it would.
ShellRoot {
  id: harness

  // The widgets' entry points in Omarchy's own plugins, loaded from there: through
  // a symlink here, a widget doesn't find the types beside it.
  readonly property var widgetFiles: ({
    "omarchy.clock": "panels/clock/BarWidget.qml",
    "omarchy.workspaces": "bar/widgets/Workspaces.qml",
    "omarchy.indicators": "bar/widgets/Indicators.qml",
    "omarchy.network": "panels/network/Panel.qml",
    "omarchy.bluetooth": "panels/bluetooth/Panel.qml",
    "omarchy.audio": "panels/audio/Panel.qml",
    "omarchy.monitor": "panels/monitor/Panel.qml",
    "omarchy.power": "panels/power/Panel.qml"
  })
  property var widgets: ({})

  QtObject {
    id: registry
    property var widgets: harness.widgets
    property int revision: 0
    function metadataFor(id) { return widgets[id] ? widgets[id].metadata : null }
  }

  QtObject {
    id: host
    property var bar: bar
    function mutateShellConfig(mutator) {}
    function updateEntryInline(id, settings) {}
    function summon(id, payload) { return false }
    function hide(id) { return true }
    function toggle(id, payload) { return false }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      color: "black"
      WlrLayershell.layer: WlrLayer.Background
      WlrLayershell.namespace: "omarchy-background"

      Image {
        anchors.fill: parent
        source: "file://" + Quickshell.env("SHOTS_WALLPAPER")
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
      }
    }
  }

  Bar {
    id: bar
    omarchyPath: Quickshell.env("OMARCHY_PATH")
    barWidgetRegistry: registry
    barConfig: ({ position: "top", background: "opaque", layout: {} })
    shell: host
  }

  Drawers {
    id: drawers
    omarchyPath: Quickshell.env("OMARCHY_PATH")
    manifest: ({ id: "omarchy-pad.drawers" })
    shell: host
    // Made-up notifications, in the form of Omarchy's own files.
    Component.onCompleted: {
      notifications.hiddenFile = Quickshell.env("DRAWERS_TRY_STATE") + "/hidden-notifications.json"
      notifications.stateDir = Quickshell.env("SHOTS_NOTIFICATIONS")
    }
  }

  ImagePicker { id: picker }

  PowerScreen {
    id: power
    omarchyPath: Quickshell.env("SHOTS_FAKE_OMARCHY")
  }

  Component.onCompleted: {
    var loaded = {}
    for (var id in widgetFiles) {
      var component = Qt.createComponent("file://" + Quickshell.env("OMARCHY_PATH") + "/shell/plugins/" + widgetFiles[id])
      if (component.status === Component.Error) console.warn("harness: " + id + ": " + component.errorString())
      else loaded[id] = { component: component, metadata: { firstParty: true } }
    }
    widgets = loaded
  }

  IpcHandler {
    target: "harness"

    function ready(): bool {
      return bar.widgetHosts.filter(h => h.activeItem && h.visible).length > 4
    }
    function openThemes(): void { picker.open('{"source":"themes"}') }
    function pickerSettled(): bool { return picker.opened && picker.layoutSettled }
    function openPower(): void { power.open("{}") }
  }
}
