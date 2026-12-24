import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Popup card interior for io.github.chivopic.omablu.
// Shared cleanly between BarWidget's PopupCard and offscreen preview rendering.
Column {
  id: cardContent

  property bool adapterPresent: true
  property bool adapterEnabled: true
  property bool showAllDevices: false
  property var keyboardData: ({ rows: [], totalCount: 0, hiddenCount: 0 })
  property var visibleData: ({ rows: [], totalCount: 0, hiddenCount: 0 })
  required property var strings

  signal toggleShowAll()
  signal powerOnRequested()
  signal deviceActionRequested(var row)
  signal rescueRequested()

  spacing: Style.space(10)

  function toneColor(tone) {
    if (tone === "error") return Commons.Color.urgent
    if (tone === "warning") return Commons.Color.warning
    if (tone === "ok") return Commons.Color.accent
    if (tone === "accent") return Commons.Color.accent
    return Commons.Color.muted
  }

  function actionLabel(action) {
    if (action === "powerOn") return strings.t("action.powerOn")
    if (action === "connect") return strings.t("action.connect")
    if (action === "disconnect") return strings.t("action.disconnect")
    return strings.t("action.rescue")
  }

  // Header row: wordmark, adapter health pill, and device filter toggle.
  Row {
    width: parent.width
    spacing: Style.space(8)

    PlainText {
      id: headerTitle
      text: "omablu"
      font.pixelSize: Style.font.subtitle
      font.bold: true
      anchors.verticalCenter: parent.verticalCenter
    }

    BorderSurface {
      id: adapterPill
      height: Style.space(22)
      width: adapterPillText.implicitWidth + Style.space(14)
      radius: Style.space(4)
      anchors.verticalCenter: parent.verticalCenter
      color: Style.normalFillFor(Commons.Color.popups.text, cardContent.adapterEnabled ? Commons.Color.accent : Commons.Color.warning)
      borderSpec: Border.controlSpec("normal", Commons.Color.popups.text, cardContent.adapterEnabled ? Commons.Color.accent : Commons.Color.warning)

      PlainText {
        id: adapterPillText
        anchors.centerIn: parent
        font.pixelSize: Style.font.caption
        color: cardContent.adapterPresent ? (cardContent.adapterEnabled ? Commons.Color.popups.text : Commons.Color.warning) : Commons.Color.urgent
        text: !cardContent.adapterPresent
          ? cardContent.strings.t("adapter.missing")
          : (cardContent.adapterEnabled ? cardContent.strings.t("adapter.on") : cardContent.strings.t("adapter.off"))
      }
    }

    Item {
      width: Math.max(0, parent.width - headerTitle.implicitWidth - adapterPill.width - (filterPill.visible ? filterPill.width + Style.space(24) : Style.space(16)))
      height: 1
    }

    BorderSurface {
      id: filterPill
      visible: cardContent.keyboardData.hiddenCount > 0 || cardContent.showAllDevices
      height: Style.space(22)
      width: filterText.implicitWidth + Style.space(12)
      radius: Style.space(4)
      anchors.verticalCenter: parent.verticalCenter
      color: filterHover.hovered
        ? Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent)
        : Style.normalFillFor(Commons.Color.popups.text, Commons.Color.accent)
      borderSpec: Border.controlSpec(filterHover.hovered ? "hover" : "normal", Commons.Color.popups.text, Commons.Color.accent)

      PlainText {
        id: filterText
        anchors.centerIn: parent
        font.pixelSize: Style.font.caption
        text: cardContent.showAllDevices
          ? cardContent.strings.t("filter.keyboardsOnly")
          : cardContent.strings.t("filter.showAll").arg(Commons.I18n.formatNumber(cardContent.keyboardData.hiddenCount))
      }

      HoverHandler { id: filterHover; cursorShape: Qt.PointingHandCursor }
      TapHandler { onTapped: cardContent.toggleShowAll() }
    }
  }

  // Adapter-off or missing-adapter callout (BT-001 / BT-002).
  BorderSurface {
    visible: !cardContent.adapterPresent || !cardContent.adapterEnabled
    width: parent.width
    height: adapterBannerCol.implicitHeight + Style.space(18)
    radius: Style.spacing.labelGap
    color: Style.normalFillFor(Commons.Color.popups.text, cardContent.adapterPresent ? Commons.Color.warning : Commons.Color.urgent)
    borderSpec: Border.controlSpec("normal", Commons.Color.popups.text, cardContent.adapterPresent ? Commons.Color.warning : Commons.Color.urgent)

    Column {
      id: adapterBannerCol
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.margins: Style.space(10)
      spacing: Style.space(6)

      PlainText {
        width: parent.width
        wrapMode: Text.Wrap
        font.bold: true
        color: cardContent.adapterPresent ? Commons.Color.warning : Commons.Color.urgent
        text: cardContent.adapterPresent ? cardContent.strings.t("rule.bt002Title") : cardContent.strings.t("rule.bt001Title")
      }

      PlainText {
        width: parent.width
        wrapMode: Text.Wrap
        font.pixelSize: Style.font.caption
        opacity: 0.85
        text: cardContent.adapterPresent ? cardContent.strings.t("rule.bt002") : cardContent.strings.t("rule.bt001")
      }

      BorderSurface {
        visible: cardContent.adapterPresent && !cardContent.adapterEnabled
        height: Style.space(26)
        width: powerOnLabel.implicitWidth + Style.space(16)
        radius: Style.space(4)
        color: powerHover.hovered
          ? Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent)
          : Style.normalFillFor(Commons.Color.popups.text, Commons.Color.accent)
        borderSpec: Border.controlSpec(powerHover.hovered ? "hover" : "normal", Commons.Color.popups.text, Commons.Color.accent)

        PlainText {
          id: powerOnLabel
          anchors.centerIn: parent
          font.pixelSize: Style.font.caption
          font.bold: true
          text: cardContent.strings.t("action.powerOn")
        }

        HoverHandler { id: powerHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: cardContent.powerOnRequested() }
      }
    }
  }

  // Keyboard diagnostics list.
  Column {
    visible: cardContent.adapterPresent && cardContent.adapterEnabled && cardContent.visibleData.rows.length > 0
    width: parent.width
    spacing: Style.space(8)

    Repeater {
      model: cardContent.visibleData.rows
      delegate: BorderSurface {
        id: devCard
        required property var modelData
        width: parent.width
        height: devCol.implicitHeight + Style.space(18)
        radius: Style.spacing.labelGap
        clip: true
        color: Style.normalFillFor(Commons.Color.popups.text, cardContent.toneColor(modelData.tone))
        borderSpec: Border.controlSpec("normal", Commons.Color.popups.text, cardContent.toneColor(modelData.tone))

        Rectangle {
          anchors.top: parent.top
          anchors.bottom: parent.bottom
          anchors.left: parent.left
          width: Style.space(3)
          color: cardContent.toneColor(devCard.modelData.tone)
        }

        Column {
          id: devCol
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.leftMargin: Style.space(12)
          anchors.rightMargin: Style.space(10)
          spacing: Style.space(5)

          Row {
            width: parent.width
            spacing: Style.space(6)

            PlainText {
              width: Math.max(Style.space(80), parent.width - suffixText.implicitWidth - (batteryText.visible ? batteryText.implicitWidth + Style.space(12) : Style.space(6)))
              elide: Text.ElideRight
              font.bold: true
              text: devCard.modelData.name
            }

            PlainText {
              id: suffixText
              font.pixelSize: Style.font.caption
              opacity: 0.65
              text: "··" + devCard.modelData.suffix
            }

            PlainText {
              id: batteryText
              visible: devCard.modelData.batteryPercent >= 0
              font.pixelSize: Style.font.caption
              opacity: 0.72
              text: Commons.I18n.formatNumber(devCard.modelData.batteryPercent) + "%"
            }
          }

          Row {
            width: parent.width
            spacing: Style.space(6)

            PlainText {
              id: ruleBadge
              visible: devCard.modelData.ruleCode !== ""
              font.pixelSize: Style.font.caption
              font.bold: true
              color: cardContent.toneColor(devCard.modelData.tone)
              text: devCard.modelData.ruleCode
            }

            PlainText {
              width: Math.max(Style.space(80), parent.width - (ruleBadge.visible ? ruleBadge.implicitWidth + Style.space(6) : 0))
              wrapMode: Text.Wrap
              font.pixelSize: Style.font.caption
              opacity: 0.85
              text: cardContent.strings.t(devCard.modelData.reasonKey)
            }
          }

          Row {
            width: parent.width
            spacing: Style.space(8)

            PlainText {
              width: Math.max(Style.space(80), parent.width - actionBtn.width - Style.space(8))
              elide: Text.ElideRight
              anchors.verticalCenter: parent.verticalCenter
              font.pixelSize: Style.font.caption
              opacity: 0.62
              text: (devCard.modelData.paired ? cardContent.strings.t("state.paired") : cardContent.strings.t("state.unpaired"))
                + " · "
                + (devCard.modelData.trusted ? cardContent.strings.t("state.trusted") : cardContent.strings.t("state.untrusted"))
                + " · "
                + (devCard.modelData.connected ? cardContent.strings.t("state.connected") : cardContent.strings.t("state.disconnected"))
            }

            BorderSurface {
              id: actionBtn
              height: Style.space(24)
              width: actionBtnText.implicitWidth + Style.space(14)
              radius: Style.space(4)
              color: actHover.hovered
                ? Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent)
                : Style.normalFillFor(Commons.Color.popups.text, Commons.Color.accent)
              borderSpec: Border.controlSpec(actHover.hovered ? "hover" : "normal", Commons.Color.popups.text, Commons.Color.accent)

              PlainText {
                id: actionBtnText
                anchors.centerIn: parent
                font.pixelSize: Style.font.caption
                font.bold: devCard.modelData.action === "rescue" || devCard.modelData.action === "connect"
                text: cardContent.actionLabel(devCard.modelData.action)
              }

              HoverHandler { id: actHover; cursorShape: Qt.PointingHandCursor }
              TapHandler { onTapped: cardContent.deviceActionRequested(devCard.modelData) }
            }
          }
        }
      }
    }
  }

  // Empty state when adapter is on but no keyboards are listed.
  BorderSurface {
    visible: cardContent.adapterPresent && cardContent.adapterEnabled && cardContent.visibleData.rows.length === 0
    width: parent.width
    height: emptyCol.implicitHeight + Style.space(20)
    radius: Style.spacing.labelGap
    color: Style.normalFillFor(Commons.Color.popups.text, Commons.Color.muted)
    borderSpec: Border.controlSpec("normal", Commons.Color.popups.text, Commons.Color.muted)

    Column {
      id: emptyCol
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.margins: Style.space(10)
      spacing: Style.space(4)

      PlainText {
        width: parent.width
        wrapMode: Text.Wrap
        font.bold: true
        text: cardContent.strings.t("empty.title")
      }

      PlainText {
        width: parent.width
        wrapMode: Text.Wrap
        font.pixelSize: Style.font.caption
        opacity: 0.78
        text: cardContent.strings.t("empty.hint")
      }
    }
  }

  // Footer: one-click omablu desktop rescue launcher.
  BorderSurface {
    width: parent.width
    height: Style.space(34)
    radius: Style.spacing.labelGap
    color: footerHover.hovered
      ? Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent)
      : Style.normalFillFor(Commons.Color.popups.text, Commons.Color.accent)
    borderSpec: Border.controlSpec(footerHover.hovered ? "hover" : "normal", Commons.Color.popups.text, Commons.Color.accent)

    PlainText {
      anchors.centerIn: parent
      font.bold: true
      color: Commons.Color.accent
      text: cardContent.strings.t("footer.openRescue")
    }

    HoverHandler { id: footerHover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: cardContent.rescueRequested() }
  }

  PlainText {
    width: parent.width
    horizontalAlignment: Text.AlignHCenter
    font.pixelSize: Style.font.caption
    opacity: 0.55
    text: cardContent.strings.t("footer.readOnlyNote")
  }
}
