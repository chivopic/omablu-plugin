import QtQuick
import Quickshell.Bluetooth
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// omablu bar widget: read-only Bluetooth keyboard health indicator and quick
// BT-001..BT-009 diagnostic popup card with one-click rescue launch.
BarWidget {
  id: root
  moduleName: "io.github.chivopic.omablu"

  property bool popupOpen: false
  property bool showAllDevices: false
  // Optional synthetic state for `omarchy agent look plugin --set demoMode=bt004`.
  property string demoMode: ""

  readonly property bool isDemo: demoMode !== ""
  readonly property var demoData: isDemo ? Model.demoSnapshot(demoMode) : null

  readonly property var liveAdapter: Bluetooth.defaultAdapter
  readonly property var liveDevices: Bluetooth.devices ? Bluetooth.devices.values : []

  readonly property bool adapterPresent: (isDemo && demoData) ? !!demoData.adapterPresent : liveAdapter !== null
  readonly property bool adapterEnabled: (isDemo && demoData) ? !!demoData.adapterEnabled : (liveAdapter !== null && !!liveAdapter.enabled)
  readonly property var rawDevices: (isDemo && demoData) ? demoData.devices : liveDevices

  readonly property var keyboardData: Model.buildRows(adapterPresent, adapterEnabled, rawDevices, false)
  readonly property var visibleData: showAllDevices
    ? Model.buildRows(adapterPresent, adapterEnabled, rawDevices, true)
    : keyboardData
  readonly property var summary: Model.summarizeBar(adapterPresent, adapterEnabled, keyboardData.rows)

  function close() {
    popupOpen = false
  }

  function findLiveDevice(addressKey) {
    if (isDemo || !addressKey) return null
    var list = Model.toArray(liveDevices)
    for (var i = 0; i < list.length; i++) {
      if (list[i] && Model.normalizedAddress(list[i].address) === addressKey)
        return list[i]
    }
    return null
  }

  function runDeviceAction(row) {
    if (!row) return
    if (row.action === "powerOn") {
      if (!isDemo && liveAdapter) liveAdapter.enabled = true
      return
    }
    if (row.action === "connect") {
      var dev = findLiveDevice(row.addressKey)
      if (dev && typeof dev.connect === "function") dev.connect()
      return
    }
    if (row.action === "disconnect") {
      var connDev = findLiveDevice(row.addressKey)
      if (connDev && typeof connDev.disconnect === "function") connDev.disconnect()
      return
    }
    launchRescue()
  }

  function launchRescue() {
    popupOpen = false
    if (root.bar && typeof root.bar.run === "function")
      root.bar.run("omablu")
  }

  function tooltipSummary() {
    var base = strings.t(summary.statusKey)
    if (summary.statusKey === "bar.attention")
      base = strings.tn("bar.attentionCount", summary.warningCount)
        .arg(Commons.I18n.formatNumber(summary.warningCount))
    else if (summary.statusKey === "bar.connected")
      base = strings.tn("bar.connectedCount", summary.connectedCount)
        .arg(Commons.I18n.formatNumber(summary.connectedCount))
    return Model.plainText("omablu · " + base, 96)
  }

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.summary.glyph
    centerFigures: false
    active: root.summary.urgent
    dimmed: root.summary.dimmed
    tooltipText: root.tooltipSummary()
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton)
        root.launchRescue()
      else
        root.popupOpen = !root.popupOpen
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(340))
    contentHeight: popup.fittedContentHeight(cardContent.implicitHeight, Style.space(460))

    CardContent {
      id: cardContent
      width: parent.width
      adapterPresent: root.adapterPresent
      adapterEnabled: root.adapterEnabled
      showAllDevices: root.showAllDevices
      keyboardData: root.keyboardData
      visibleData: root.visibleData
      strings: strings
      onToggleShowAll: root.showAllDevices = !root.showAllDevices
      onPowerOnRequested: if (!root.isDemo && root.liveAdapter) root.liveAdapter.enabled = true
      onDeviceActionRequested: function(row) { root.runDeviceAction(row) }
      onRescueRequested: root.launchRescue()
    }
  }
}
