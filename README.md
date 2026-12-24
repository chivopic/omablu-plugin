# omablu — Omarchy Bar Plugin

<p align="center">
  <img src="preview.png" alt="omablu Omarchy bar widget and Bluetooth keyboard diagnostics popup" width="760" />
</p>

A read-only Bluetooth keyboard health monitor, `BT-001` – `BT-009` diagnostic popup card, and one-click rescue launcher for the **Omarchy** status bar (`io.github.chivopic.omablu`).

- **Live keyboard health on the bar**: highlights stuck trusted-but-unpaired keyboards (`BT-004`) or powered-off adapters directly in the Omarchy bar using native `Quickshell.Bluetooth` signals — zero polling and zero background processes when idle.
- **Multi-channel clarity**: displays the last four Bluetooth address characters (`··18:B4`), battery level when reported, and compact `Paired · Trusted · Connected` states for each keyboard without confusing same-named slots.
- **Mouse-first quick actions**: power on an off adapter (`BT-002`), connect a sleeping bonded keyboard (`BT-005`), or launch the optional companion [omablu](https://omablu.vercel.app) desktop app for in-window 6-digit passkey pairing.
- **Native Omarchy integration**: follows Omarchy dark & light themes, transparent bars, horizontal and vertical bar layouts, reduced-motion animations, and live language switching (`en`, `zh-CN`, `da`, `ar` with RTL mirroring).
- **Safe plain-text rendering**: neutralizes untrusted Bluetooth device names and enforces `Text.PlainText` everywhere. No elevated privileges are required.

---

## Installation

```bash
omarchy plugin add https://github.com/chivopic/omablu-plugin --enable
omarchy bar put io.github.chivopic.omablu --section right
```

## Usage

- **Left-click** the bar icon to open the Bluetooth keyboard diagnostics card (`PopupCard`).
- **Right-click** the bar icon to directly launch the companion `omablu` desktop rescue app (if installed).
- Click **All (+N)** in the card header to include non-keyboard Bluetooth devices temporarily.
- Click **Connect** on a bonded sleeping keyboard (`BT-005`), **Turn On** if the controller is off (`BT-002`), or **Rescue** / **Open omablu Rescue** for interactive 6-digit passkey pairing.

## Dependencies

- **Required**: Omarchy 4.5 / 4.6+ shell (`omarchy-shell` with `Quickshell.Bluetooth`, included with Omarchy) and BlueZ. No extra packages, background daemons, or elevated privileges are required.
- **Optional companion app**: [omablu](https://github.com/chivopic/omablu) ([website](https://omablu.vercel.app)) provides full mouse-only 6-digit passkey display, guarded record cleanup, `/sys/class/input` verification, and sanitized diagnostic report export when clicked from the card.

## Removal

```bash
omarchy plugin remove io.github.chivopic.omablu
```

## Testing & Validation

```bash
node tests/test_model.mjs
omarchy plugin validate .
omarchy agent look plugin . --set demoMode=bt004 --set popupOpen=true
```

## License

MIT — see [LICENSE](LICENSE).
