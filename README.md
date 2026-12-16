# Arctis ANC for Omarchy

A bar widget for [Omarchy](https://omarchy.org/) that controls noise
cancelling on the **SteelSeries Arctis Nova Pro Wireless** headset, without
SteelSeries GG.

The icon appears in the bar only while the headset is switched on.

| Icon | Mode |
|------|------|
| 󰋋 headphones | Active noise cancelling (ANC) |
| 󰟅 ear | Transparency (hear your surroundings) |
| 󰟎 crossed-out headphones | Off |

- **Left-click**: a card with ANC / Transparency / Off, a 1–10 transparency
  strength slider, and the headset battery level.
- **Right-click**: cycle off → transparency → ANC.
- **Scroll**: change transparency strength (in transparency mode).
- Pressing the ANC button on the headset is picked up within a few seconds.

The headset has no strength setting for ANC itself (SteelSeries GG doesn't
offer one either); only transparency has a 1–10 level.

## Supported hardware

| USB ID | Device |
|--------|--------|
| `1038:12e0` | Arctis Nova Pro Wireless (tested) |
| `1038:12e5` | Arctis Nova Pro Wireless X (untested) |
| `1038:225d` | Arctis Nova Pro Wireless X, white (untested) |

Check yours with `lsusb | grep 1038`. Reports for the X variants are welcome.

## Install

```bash
git clone https://github.com/romills/omarchy-arctis-anc
cd omarchy-arctis-anc
./install.sh
```

Or with Omarchy's plugin manager, then grant device access:

```bash
omarchy plugin add https://github.com/romills/omarchy-arctis-anc
~/.config/omarchy/plugins/io.github.romills.arctis-anc/install.sh --udev-only
```

### Why sudo?

Linux only lets root talk to a USB device's raw HID interface. The installer
adds one udev rule, `/etc/udev/rules.d/70-arctis-nova-pro-wireless.rules`,
that gives the logged-in user (`uaccess`) access to this base station, and
nothing else. Until it is installed, the widget shows a highlighted icon with
a tooltip pointing here.

## Audio panel section (prototype)

The `audio-device-section` branch also adds these controls to Omarchy's audio
panel, below *Output*, while the Arctis is the active output. Stock Omarchy has
no slot for that yet, so it needs a patched clone of the audio panel; see
[`prototype/`](prototype/README.md).

## Command line

The widget is a thin front end over `arctis-anc`, a dependency-free Python
script you can also use directly or bind to keys:

```bash
./arctis-anc status          # {"present": true, "on": true, "mode": "anc", "level": 8, "battery": 100}
./arctis-anc set anc         # anc | transparency | off
./arctis-anc cycle
./arctis-anc level 6         # 1-10, or up / down
```

## How it works

The base station takes 64-byte HID output reports on USB interface 4:

| Bytes | Meaning |
|-------|---------|
| `06 b0` | Query state. Reply `06 b0 …`: byte 6 battery (0–8), byte 8 transparency level, byte 10 mode, byte 15 headset power (1 off, 2 on cable, 8 on) |
| `06 bd <m>` | Set mode: 0 off, 1 transparency, 2 ANC |
| `06 b9 <n>` | Set transparency level 1–10 |

All bar icons (one per monitor) share one state through `Store.js`, and only
one of them runs the helper, polling every 3 seconds and only while the base
station is plugged in, the same pattern Omarchy's own Shure MV7+ plugin uses.

Protocol details come from the open-source
[Linux-Arctis-Manager](https://github.com/elegos/Linux-Arctis-Manager) and
[Arctis-Sound-Manager](https://github.com/loteran/Arctis-Sound-Manager)
device definitions, which agree with each other.

## Development

```bash
python3 -m unittest discover tests
omarchy plugin validate .
omarchy agent look plugin .
```

## Uninstall

```bash
./install.sh --uninstall
```

## License

MIT
