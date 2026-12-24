// Pure primitives-only model for io.github.chivopic.omablu.
// Neutralizes untrusted Bluetooth metadata and evaluates BT-001..BT-009 rules
// deterministically without holding live BlueZ QObjects across delegate churn.

function plainText(value, maxLen) {
  var limit = maxLen && maxLen > 0 ? maxLen : 80
  var text = String(value === undefined || value === null ? "" : value)
  // Strip ASCII control characters and collapse whitespace.
  text = text.replace(/[\x00-\x1F\x7F]+/g, " ").replace(/\s+/g, " ").trim()
  // Neutralize markup-shaped input so Omarchy-owned tooltip sinks never treat
  // untrusted Bluetooth device names as HTML/rich text.
  text = text.replace(/&/g, " ").replace(/[<>]/g, "")
  text = text.replace(/\s+/g, " ").trim()
  if (text.length > limit)
    text = text.slice(0, limit - 1).trim() + "…"
  return text
}

function toArray(values) {
  if (!values) return []
  if (Array.isArray(values)) return values.slice()
  var len = Number(values.length || 0)
  if (!isFinite(len) || len <= 0) return []
  var out = []
  for (var i = 0; i < len; i++) out.push(values[i])
  return out
}

function addressSuffix(address) {
  var cleaned = String(address || "").toUpperCase().replace(/[^0-9A-F]/g, "")
  if (cleaned.length < 4) return cleaned
  var tail = cleaned.slice(-4)
  return tail.slice(0, 2) + ":" + tail.slice(2)
}

function normalizedAddress(address) {
  return String(address || "").trim().toLowerCase()
}

function isAddressLike(value) {
  return /^([0-9a-f]{2}[:-]){5}[0-9a-f]{2}$/i.test(String(value || "").trim())
}

function deviceName(device) {
  if (!device) return ""
  var raw = String(device.deviceName || device.name || "").trim()
  var safe = plainText(raw, 48)
  if (safe === "" || isAddressLike(safe))
    return "Bluetooth Device"
  return safe
}

function isKeyboardDevice(device) {
  if (!device) return false
  var icon = String(device.icon || "").toLowerCase()
  if (icon.indexOf("keyboard") !== -1) return true
  if (icon.indexOf("audio") !== -1 || icon.indexOf("head") !== -1 || icon.indexOf("mouse") !== -1)
    return false
  var label = (String(device.deviceName || "") + " " + String(device.name || "")).toLowerCase()
  var hints = ["keyboard", "mx keys", "hhkb", "keychron", "nuphy", "kbd", "k380", "k780", "pop keys"]
  for (var i = 0; i < hints.length; i++) {
    if (label.indexOf(hints[i]) !== -1) return true
  }
  return false
}

function triBool(val) {
  if (val === true) return "true"
  if (val === false) return "false"
  return "unknown"
}

function projectDevice(d) {
  if (!d) return null
  var bondedState = (d.bonded === true || d.bonded === false) ? triBool(d.bonded) : "unknown"
  var batteryPct = -1
  if (d.batteryAvailable && isFinite(Number(d.battery))) {
    var b = Number(d.battery)
    batteryPct = b <= 1 ? Math.round(b * 100) : Math.round(b)
    if (batteryPct < 0) batteryPct = 0
    if (batteryPct > 100) batteryPct = 100
  }
  return {
    address: String(d.address || ""),
    addressKey: normalizedAddress(d.address),
    suffix: addressSuffix(d.address),
    name: deviceName(d),
    icon: plainText(d.icon || "", 32),
    isKeyboard: isKeyboardDevice(d),
    paired: !!d.paired,
    bonded: bondedState,
    trusted: !!d.trusted,
    connected: !!d.connected,
    pairing: !!d.pairing,
    batteryPercent: batteryPct
  }
}

// Evaluates PRD rules BT-001 through BT-009 for a single keyboard row.
function evaluateKeyboard(adapterPresent, adapterEnabled, row) {
  if (!adapterPresent) {
    return { code: "BT-001", tone: "error", action: "rescue", reasonKey: "rule.bt001" }
  }
  if (!adapterEnabled) {
    return { code: "BT-002", tone: "warning", action: "powerOn", reasonKey: "rule.bt002" }
  }
  if (!row) {
    return { code: "", tone: "muted", action: "rescue", reasonKey: "empty.hint" }
  }
  if (row.pairing || (row.bonded === "true" && !row.paired)) {
    return { code: "BT-009", tone: "warning", action: "rescue", reasonKey: "rule.bt009" }
  }
  if (row.connected && row.paired && row.bonded === "true") {
    return { code: "BT-006", tone: "ok", action: "disconnect", reasonKey: "rule.bt006" }
  }
  if (row.paired && row.bonded === "true" && !row.connected) {
    return { code: "BT-005", tone: "accent", action: "connect", reasonKey: "rule.bt005" }
  }
  if (row.bonded === "unknown") {
    // Older BlueZ or unexposed Bonded property: fall back cleanly without deleting records.
    if (row.connected && row.paired)
      return { code: "BT-006", tone: "ok", action: "disconnect", reasonKey: "rule.bt006" }
    if (row.trusted && !row.paired)
      return { code: "BT-004", tone: "warning", action: "rescue", reasonKey: "rule.bt004" }
    if (row.paired && !row.connected)
      return { code: "BT-005", tone: "accent", action: "connect", reasonKey: "rule.bt005" }
    return { code: "BT-009", tone: "warning", action: "rescue", reasonKey: "rule.bt009" }
  }
  if (row.trusted && !row.paired && row.bonded === "false") {
    return { code: "BT-004", tone: "warning", action: "rescue", reasonKey: "rule.bt004" }
  }
  if (row.paired && row.bonded === "false") {
    return { code: "UNBONDED", tone: "warning", action: "rescue", reasonKey: "rule.unbonded" }
  }
  return { code: "BT-003", tone: "muted", action: "rescue", reasonKey: "rule.bt003" }
}

function buildRows(adapterPresent, adapterEnabled, rawDevices, showAll) {
  var list = toArray(rawDevices)
  var seen = {}
  var rows = []
  var hiddenCount = 0

  for (var i = 0; i < list.length; i++) {
    var p = projectDevice(list[i])
    if (!p || !p.addressKey) continue
    if (seen[p.addressKey]) continue
    seen[p.addressKey] = true
    if (!showAll && !p.isKeyboard) {
      hiddenCount++
      continue
    }
    var diag = evaluateKeyboard(adapterPresent, adapterEnabled, p)
    p.ruleCode = diag.code
    p.tone = diag.tone
    p.action = diag.action
    p.reasonKey = diag.reasonKey
    rows.push(p)
  }

  // Sort: warnings (BT-004 / BT-009) first so stuck keyboards stand out immediately,
  // then connected keyboards, then sleeping bonded keyboards, then others.
  function rank(r) {
    if (r.ruleCode === "BT-004" || r.ruleCode === "BT-009" || r.ruleCode === "UNBONDED") return 0
    if (r.connected) return 1
    if (r.ruleCode === "BT-005") return 2
    return 3
  }

  rows.sort(function (a, b) {
    var ra = rank(a), rb = rank(b)
    if (ra !== rb) return ra - rb
    if (a.isKeyboard !== b.isKeyboard) return a.isKeyboard ? -1 : 1
    return a.name.localeCompare(b.name)
  })

  // Bound display collection size per Omarchy plugin safety guidelines.
  var capped = rows.slice(0, 12)
  return {
    rows: capped,
    totalCount: rows.length,
    hiddenCount: hiddenCount
  }
}

function summarizeBar(adapterPresent, adapterEnabled, keyboardRows) {
  var rows = keyboardRows || []
  var connectedCount = 0
  var warningCount = 0
  for (var i = 0; i < rows.length; i++) {
    if (rows[i].connected) connectedCount++
    if (rows[i].tone === "warning" || rows[i].tone === "error") warningCount++
  }

  if (!adapterPresent) {
    return {
      glyph: "\u{F00B2}", // md-bluetooth_off
      urgent: true,
      dimmed: true,
      statusKey: "bar.noAdapter",
      connectedCount: 0,
      warningCount: 1
    }
  }
  if (!adapterEnabled) {
    return {
      glyph: "\u{F00B2}", // md-bluetooth_off
      urgent: false,
      dimmed: true,
      statusKey: "bar.off",
      connectedCount: 0,
      warningCount: 0
    }
  }
  if (warningCount > 0) {
    return {
      glyph: "\u{F030C}", // md-keyboard
      urgent: true,
      dimmed: false,
      statusKey: "bar.attention",
      connectedCount: connectedCount,
      warningCount: warningCount
    }
  }
  return {
    glyph: "\u{F030C}", // md-keyboard
    urgent: false,
    dimmed: connectedCount === 0,
    statusKey: connectedCount > 0 ? "bar.connected" : "bar.idle",
    connectedCount: connectedCount,
    warningCount: 0
  }
}

// Synthetic states used only when demoMode is explicitly set for visual checks.
function demoSnapshot(mode) {
  if (mode === "off") {
    return {
      adapterPresent: true,
      adapterEnabled: false,
      devices: []
    }
  }
  if (mode === "healthy") {
    return {
      adapterPresent: true,
      adapterEnabled: true,
      devices: [
        {
          address: "D9:FB:6B:91:18:B4",
          name: "MX Keys Mini",
          icon: "input-keyboard",
          paired: true,
          bonded: true,
          trusted: true,
          connected: true,
          batteryAvailable: true,
          battery: 0.85
        }
      ]
    }
  }
  // Default demo ("bt004"): realistic dual-keyboard scenario for preview.png.
  return {
    adapterPresent: true,
    adapterEnabled: true,
    devices: [
      {
        address: "D9:FB:6B:91:18:B4",
        name: "MX Keys Mini",
        icon: "input-keyboard",
        paired: false,
        bonded: false,
        trusted: true,
        connected: false,
        batteryAvailable: false
      },
      {
        address: "A4:7C:19:42:0E:91",
        name: "HHKB Hybrid",
        icon: "input-keyboard",
        paired: true,
        bonded: true,
        trusted: true,
        connected: true,
        batteryAvailable: true,
        battery: 0.92
      },
      {
        address: "5C:C6:E9:82:C2:7B",
        name: "Studio Headphones",
        icon: "audio-headset",
        paired: true,
        bonded: true,
        trusted: true,
        connected: true,
        batteryAvailable: true,
        battery: 0.78
      }
    ]
  }
}
