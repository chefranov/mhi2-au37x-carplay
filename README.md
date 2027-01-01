# MHI2 AU37x CarPlay patches

[![Latest release](https://img.shields.io/github/v/release/chefranov/mhi2-au37x-carplay?sort=semver&label=release)](https://github.com/chefranov/mhi2-au37x-carplay/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/chefranov/mhi2-au37x-carplay/total)](https://github.com/chefranov/mhi2-au37x-carplay/releases)
[![Audi A3 8V | Q2](https://img.shields.io/badge/Audi-A3%208V%20%7C%20Q2-BB0A30?logo=audi&logoColor=white)](#compatibility)
[![MHI2 AU37x](https://img.shields.io/badge/head%20unit-MHI2%20AU37x-blue)](#compatibility)
[![Apple CarPlay](https://img.shields.io/badge/Apple-CarPlay-black?logo=apple&logoColor=white)](#compatibility)
[![Support on Ko-fi](https://img.shields.io/badge/Ko--fi-support-FF5E5B?logo=ko-fi&logoColor=white)](https://ko-fi.com/chefranov)
[![Donate via monobank](https://img.shields.io/badge/monobank-donate-black)](https://send.monobank.ua/jar/HdecLxjBN)

CarPlay additions for Audi MHI2 head units on the **`MHI2_ER_AU37x`** train:

- **CarPlay map in the Virtual Cockpit** — the phone's own navigation map (Apple Maps,
  Google Maps, Waze) in the cluster in place of the stock one, 30 fps, decoded by the
  head unit's video hardware. Follows the cluster's large, Sport and Classic views.
- **Route guidance** — CarPlay turn-by-turn maneuvers in the cluster's maneuver tile:
  the arrow, the distance, the street and lane guidance, drawn live in 3D.
- **Cover art** — CarPlay album artwork on the cluster's now-playing widget.
- **Touchpad → D-pad** — the MMI touchpad navigates CarPlay menus.
- **Maneuver arrow** fills blue as the turn gets closer; the CarPlay settings switch to a
  plain arrow.
- **Analogue cluster** — the maneuvers work there too, with the time left and a bar for the
  last 200 m. The CarPlay map needs the Virtual Cockpit.
- **Phone tab in the cluster** — CarPlay calls in the cluster's phone tab as with a
  Bluetooth phone: caller, call state and timer, accept, end, hold, mute, recents and
  favourites, signal and carrier. The **Tel** key and the phone menu go straight to
  CarPlay, and a **short press of the voice key** starts Siri.
- **Console keys** — NAV, MEDIA, TEL, MENU and RADIO can each open a CarPlay screen of their
  own: home, Maps, Now Playing or Phone.
- **Wireless CarPlay** (beta, opt-in; on the [firmware listed below](#wireless-carplay)) — the iPhone connects over the MMI's
  own Wi-Fi hotspot, no cable and no adapter. The cluster map, route guidance, cover art,
  the phone tab and Siri work over it too.
- **Parking sensors over CarPlay** — the side sensors open their small popup beside
  CarPlay instead of taking the whole screen. Off by default; switched on in the CarPlay
  settings, on the firmware it was checked against.
- **Touchpad cursor** — a pointer on the CarPlay screen driven by the touchpad, with
  two-finger drag and pinch, scrolling at the screen's edge, and a click by tapping the pad
  if you like. Off by default;
  switched on in the CarPlay settings.

Prebuilt binaries, installed from an M.I.B. SD card or over a network cable.

> **Use at your own risk.** Everything is reversible, but read
> [Recovery](https://github.com/chefranov/mhi2-au37x-carplay/wiki/Troubleshooting#recovery)
> before you start.

<p align="center"><img src="docs/altscreen.jpg" width="80%" /></p>
<p align="center"><img src="docs/rgi-demo.gif" width="80%" /></p>
<p align="center"><img src="docs/rgi.jpg" width="80%" /></p>
<p align="center"><img src="docs/coverart.jpg" width="80%" /></p>

## Compatibility

Tested on `MHI2_ER_AU37x_P5089`, `MU1326`, part `8V1035036A` — Audi A3 8V with the
Virtual Cockpit and the HARMAN iAP2 stack. Other `MHI2_ER_AU37x_*` builds are expected
to work but are not verified: **[read Compatibility before installing](https://github.com/chefranov/mhi2-au37x-carplay/wiki/Compatibility)**.

Audi Q2 (`MHI2_*_AU276_*`) runs the same HMI classes, and the release is confirmed
working on a Q2. The installer checks the firmware train first and stops, changing
nothing, on anything that is not `MHI2_*_AU37x_*` or `MHI2_*_AU276_*`. Other trains
carry other versions of the HMI classes these patches replace, and installing there
can leave the main screen black.
If another CarPlay mod is installed on the unit, remove it first.

- **CarPlay map in the cluster** needs the iPhone **by cable**; most wireless CarPlay
  adapters do not pass the cluster stream. Confirmed to carry it: the Carlinkit 2Air
  with *Map for wireless adapters* ticked in the CarPlay settings (#25) and the Smart Box `lylink` 2921 with its test firmware
  26060215. Zooming with the roller works by cable only.
- **Cover art** needs module **17**, adaptation `Picture_Upload_Download` = **active**.
- **Route guidance** works with Apple Maps and Google Maps. Waze sends no turn-by-turn
  data over CarPlay; its map still shows in the cluster.
- **D-pad** is self-contained: `bin/dpad_hook.jar` alone in `/mnt/app/eso/hmi/lsd/jars/`.

## Install

Download the `…-sd.zip` of the latest release from
**[Releases](https://github.com/chefranov/mhi2-au37x-carplay/releases)**. What changed in
each release is listed there and in the [CHANGELOG](CHANGELOG.md).

**From an SD card (M.I.B.):**

1. Unpack the archive. It contains a single folder, `mod`.
2. Copy that `mod` folder to the root of an empty FAT32 card. Eject the card safely.
   Don't drag it over an existing `mod` folder on a Mac: Finder replaces the folder, it
   doesn't merge them.
3. Insert the card, then in M.I.B. run `Advanced Settings → Run Custom Script`. On
   M.I.B. V3.6 and later the item is `Advanced Settings → Run individual script`.
4. Read the log on screen, then **reboot the unit** (see below).

**Over a network cable:** unpack the archive, then from the folder that contains `mod`:

```sh
ssh root@172.16.250.248 'mount -uw /mnt/app; mkdir -p /mnt/app/root/carplay'
scp -O -r mod/carplay/* root@172.16.250.248:/mnt/app/root/carplay/
ssh root@172.16.250.248 'sh /mnt/app/root/carplay/install.sh'
```

**Reboot.** The patches load only after a reboot. Hold the button combination for your
MMI until the screen goes dark. On the A3/S3 8V that is **NAV/MAP + RADIO + the big
rotary knob**. Over SSH: `on -f rcc /usr/apps/mib2_ioc_flash reboot`.

Running the installer again upgrades in place.

**Before installing, the installer checks:**

- **The firmware train.** On anything other than `MHI2_*_AU37x_*` or `MHI2_*_AU276_*` it
  stops without changing anything.
- **Other mods.** It stops if MIBSI, another CarPlay mod, or jars it does not know are on
  the unit. Remove the other mod first. M.I.B.'s NavActiveIgnore is switched off, and
  uninstalling switches it back on.

The features are switched on and off on the unit, in
*Connection manager → Options → CarPlay settings* (see [Using it](#using-it)), and
installing again keeps those choices. What could keep the MMI from starting or upset
a wireless adapter is installed switched off: the parking popup, the cluster map
offered to wireless adapters and the touchpad cursor.

The installer itself has only these options:

| Option | Cable | SD card (empty file in `mod/carplay/`) |
|---|---|---|
| let unknown jars through | `IGNORE_CONFLICTS=1 sh install.sh` | `IGNORE_CONFLICTS` |
| leave out route guidance, the cluster map and the CarPlay settings (another route-guidance mod on the unit) | `RGI=0 sh install.sh` | `NO_RGI` |
| install wireless CarPlay (firmware listed below; beta) | `WIRELESS_CARPLAY=1 sh install.sh` | `WIRELESS_CARPLAY` |
| remove wireless CarPlay again | `WIRELESS_CARPLAY=0 sh install.sh` | `NO_WIRELESS_CARPLAY` |

`WIRELESS_CARPLAY` stays installed across later installs until it is removed.
The files `SPORT`, `NO_ALTSCREEN`, `WIRELESS_MAP`, `ETA_DEFAULT`, `MAP_ONLY` and `PDC`
of earlier releases are ignored now.

Step by step, and what gets changed on the unit:
**[Installation](https://github.com/chefranov/mhi2-au37x-carplay/wiki/Installation)**.

## Using it

**CarPlay settings** — *Connection manager → Options → CarPlay settings* in the MMI:

| Row | Default | Takes effect |
|---|---|---|
| ***Instrument cluster*** | | |
| Maneuvers in the cluster (off: the cluster map without route guidance) | on | after reconnecting the iPhone |
| Fill the turn arrow (it turns blue as the turn gets closer) | on | at once |
| Arrival time first (the line under the maneuver) | off | at the next maneuver |
| CarPlay map in the cluster | on | at once |
| Maneuver card — its place on the large cluster map | left | at once |
| Hide the street name (on the CarPlay map when there is no route) | off | at once |
| Reverse the map zoom (roller forward zooms the CarPlay map in) | off | at once |
| Map for wireless adapters (for an adapter that does not ask for the cluster map) | off | after reconnecting |
| CarPlay calls in the cluster | on | after reconnecting the iPhone |
| ***Keys and touchpad*** | | |
| Touchpad cursor | off | after an MMI restart |
| Tap to click — a double or single tap on the touchpad clicks at the pointer | off | at once |
| NAV, MEDIA, TEL, MENU, RADIO — what a short press opens: the home screen, Maps, Now Playing, Phone, or CarPlay where you left it | off | at once |
| ***Wireless CarPlay*** (when installed) | | |
| Wireless CarPlay | on | after an MMI restart |
| Car's mobile internet (the iPhone uses the MMI's SIM card) | off | after an MMI restart |
| ***Other*** | | |
| Parking aid over CarPlay (on firmware it was checked against) | off | after an MMI restart |
| Copy logs to SD card (for a bug report; they can contain phone numbers and contact names); grey while no card is inserted | — | at once, into `carplay_logs/` on the card |

- **Cluster map**: comes up with the phone, after a short intro. A **long press of the
  left steering-wheel roller** swaps between the CarPlay map and the stock one; the
  choice survives the ignition.
- **Route guidance**: start a route on the phone. A **short press of the left roller**
  swaps the line under the maneuver between the next street and the arrival time with
  the time left. Off without uninstalling: `touch /mnt/app/rgd_disable` and reboot;
  delete the file to turn it back on.
- **Console keys**: a key set to CarPlay also raises the folded screen. Hold it for about a
  second for its usual function. TEL opens CarPlay either way while the iPhone is in CarPlay.
- **Touchpad cursor**: push the pointer past the top or bottom edge to scroll. After turning
  the knob, a tap selects the highlighted item (with *Tap to click* on).
- **Phone tab in the cluster**: with CarPlay it shows the iPhone's calls, recents and
  favourites.
- **Siri**: a short press of the voice key on the steering wheel; a long press works as
  before.
- **Sport layout** is detected by itself.
- **Parking aid**: if the MMI does not come up after switching it on, run the installer
  again with an empty `UNINSTALL` file, or see
  [Recovery](https://github.com/chefranov/mhi2-au37x-carplay/wiki/Troubleshooting#recovery).

### Wireless CarPlay

Beta, installed on request (`WIRELESS_CARPLAY`), on:

- A3: `MHI2_ER_AU37x_P5089` (and `P5153`/`P5169`, the same software under a later
  label), `MHI2_ER_AU37x_P4203`, `MHI2_ER_AU37x_P3620`, `MHI2_US_AU37x_K5512`,
  `MHI2_US_AU37x_P5107`, `MHI2_US_AU37x_P4163`, `MHI2_US_AU37x_P4219`,
  `MHI2_CN_AU37x_P0727`, `MHI2_CN_AU37x_P0817`, `MHI2_CN_AU37x_P0916`,
  `MHI2_CN_AU37x_P1003`;
- Q2: `MHI2_ER_AU276_P5088` (and `P5154`, the same software under a later label),
  `MHI2_ER_AU276_P5600`, `MHI2_ER_AU276_P5515`, `MHI2_ER_AU276_P5510`,
  `MHI2_ER_AU276_P4206`, `MHI2_CN_AU276_P1215`, `MHI2_CN_AU276_P1603`,
  `MHI2_TW_AU276_P0901`.

Tried on a car so far: A3 P5089, P5153, P4203, P3620, US K5512, P4163 and P4219, CN P0727,
P0817 and P1003, Q2 P4206, P5515, CN P1215 and P1603, TW P0901. Other firmware needs its
own patch: see [#99](https://github.com/chefranov/mhi2-au37x-carplay/issues/99) if you can help.

- **A CarPlay-capable USB module has to stay connected to the MMI.** The MMI reaches
  Apple's authentication chip through that module's USB hub, and wireless CarPlay needs
  the chip too. A car with only a charge-only USB port needs such a module retrofitted;
  it can stay hidden, and no phone has to be plugged into it
  ([#127](https://github.com/chefranov/mhi2-au37x-carplay/issues/127)). The installer
  warns if the chip does not answer.
- **Without the chip**, wireless CarPlay can use an authentication certificate and key of
  your own. The mod comes with none, and we can't supply them. Before installing, put both
  on the card: `mod/carplay/mfi/certificate.p7b` (the certificate, X.509 or PKCS#7) and
  `mod/carplay/mfi/identity.pk8` (its private key, PKCS#8), both in DER. The installer
  checks that they are a pair and uses them only if the chip does not answer.
- **Switch the MMI's Wi-Fi hotspot on** and leave it on its 2.4 GHz band. The iPhone
  joins it by itself; the hotspot's name and password are in the MMI's Wi-Fi menu.
- **Pair the iPhone with the MMI over Bluetooth** as usual. The phone then offers
  wireless CarPlay; accept it. Next time it connects by itself a few seconds after the
  MMI starts. The cable keeps working as before. **An iPhone paired before installing
  has to be paired again once:** delete the pairing on both the MMI and the iPhone
  (and forget the hotspot on the iPhone), then pair again.
- *Connection manager → Options → CarPlay settings* has a switch to turn it off
  without uninstalling.
- What it changes on the unit: the stock `btstack` and `smartphone_integrator` are
  patched (the release carries only the changed bytes and applies them to the stock
  files, after checking their size), the firewall profiles get rules for the hotspot
  (the factory profiles as well as those M.I.B. has changed; it never opens SSH), and
  `boot.sh` one start line. Each stock file is kept beside it as
  `*.carplay-stock`; `NO_WIRELESS_CARPLAY` or the uninstall puts them back.

Something not right: **[Troubleshooting](https://github.com/chefranov/mhi2-au37x-carplay/wiki/Troubleshooting)**.

## Uninstall

```sh
ssh root@172.16.250.248 'sh /mnt/app/root/carplay/uninstall.sh'
```

or from the card: the release's `…-uninstall-sd.zip`, copied the same way as for the
install, and the same M.I.B. menu item. Reboot.

## Support

This project is free and stays free. Donations are optional and don't change what you get:
[Ko-fi](https://ko-fi.com/chefranov) or [monobank](https://send.monobank.ua/jar/HdecLxjBN).

## Credits

- [luka-dev/mib2q-carplay-rgi](https://github.com/luka-dev/mib2q-carplay-rgi) — the HMI
  patch pattern, the cover-art pipeline, the route-guidance BAP work, the maneuver
  renderer and lane guidance, the cluster phone tab and Siri, and the parking popup,
  here ported to the HARMAN iAP2 stack.
- [luka-dev/mib2q-carplay-rgi](https://github.com/luka-dev/mib2q-carplay-rgi) again —
  the wireless CarPlay daemon, the Bluetooth graft and the smartphone_integrator adapter
  (GPL-3.0; the daemon here is built from his source).
- [emotional-lau](https://github.com/emotional-lau/Audi-MHI2-Wireless-CarPlay) — the
  idea behind steady wireless audio: a short stock buffer fed by its play position.
- [hsravat-4590](https://github.com/hsravat-4590) — tap to click on the touchpad (#114).
- [EasyRecoil](https://github.com/EasyRecoil) — wireless CarPlay in a car without Apple's
  authentication chip (#134).
- [Mich795](https://github.com/Mich795) — cover-art fixes from a version of their own.
- [aberbic](https://github.com/aberbic/Audi-MHI2-Virtual-Cockpit-Altscreen-CarPlay-AndroidAuto)
  — the hardware-decoder layer setup that lit the cluster map.
