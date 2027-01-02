# Changelog

Each release is on the [Releases](https://github.com/chefranov/mhi2-au37x-carplay/releases)
page, with a ready-made SD card archive.

## Unreleased

- **A3 from Japan, `MHI2_JP_AU37x_P0902`** (#126): the installer knows the stock
  `de.awtce.jpstr.jar` of Japanese firmware and no longer stops on it. v1.2.16 needs an empty
  `IGNORE_CONFLICTS` file there. The cluster map, route guidance and cover art are confirmed on
  a car with v1.2.16; wireless CarPlay, the touchpad cursor and the parking popup are not
  available on this firmware yet.
- **A3 `P4203` with MU 0918** (#143): this build has the software of CN `P1003`. The installer
  recognises it and uses the matching files for wireless CarPlay and the parking popup.
  Wireless CarPlay is confirmed on a car. Nothing changes for `P4203` with MU 1168.

## v1.2.16 — 2027-01-01

**Firmware**

- **Wireless CarPlay on more cars** (beta, `WIRELESS_CARPLAY`, #99). Works on a car with A3
  `P3620`, US S3 `P4163`, US RS3 `P4219`, US A3 `P5107`, Q2 `P4206`, Q2 `P5510` and Q2
  `P5515`. Not tried on a car yet: Q2 `P5154`.
- **The same firmware** also gets the touchpad cursor, two-finger gestures and the parking
  popup. These are not confirmed on all of it yet.
- **Q2 CN P1603:** the parking popup beside CarPlay. Confirmed on a car.
- **A charge-only USB port, or no answer from Apple's authentication chip** (#127):
  wireless CarPlay can use a certificate and key of your own from the SD card. None come
  with the mod; the README says how they have to be named. Confirmed on a car by
  [EasyRecoil](https://github.com/EasyRecoil), who also found what was missing (#134).

**Analogue cluster** (#122)

- **Maneuvers work on the analogue cluster too.** The line under the arrow shows the time
  now and the time left, and a bar counts down the last 200 m before a turn. The 200 m are
  not tried on a car yet; 150 m worked.

**Route guidance and cluster map**

- **A CarPlay route stops the MMI's own route guidance** (#122). Both could run at once, and
  folding the screen then ended the CarPlay route.
- **Hide the street name** and **Reverse the map zoom** (#130): two new rows in the CarPlay
  settings. The zoom is confirmed on a car, the last fix of the street name is not.
- **Fill the turn arrow** is a row in the settings now. Not tried on a car yet.
- **iOS 16 and older:** the car stands in the right place beside the card, in the large and
  in the Sport view. Confirmed on CN P0817.

**Keys and touchpad**

- **Each console key can open a CarPlay screen of its own** (#133): NAV, MEDIA, TEL, MENU and
  RADIO, each set to the home screen, Maps, Now Playing, Phone, or CarPlay where you left it.
  The key also raises the folded screen. Held for about a second, it does what it did before;
  TEL opens CarPlay either way while the iPhone is in CarPlay. Confirmed on cars.
- **Scrolling with one finger:** push the pointer past the top or bottom edge and the list
  scrolls. Confirmed on a car.
- **Two-finger gestures** are missed less often (#114): fast swipes, a finger the pad loses
  for a moment, and the first ones after opening a map or a list. Confirmed on cars.
- **After turning the knob, a tap selects the highlighted item** (with *Tap to click* on).
  Confirmed on a car.

**Wireless CarPlay**

- **Car's mobile internet** (#120): a new row, off by default. The iPhone uses the MMI's SIM
  card without switching its Wi-Fi off and on. Confirmed on a car. The first connection
  after a cold start then waits until the MMI is online, up to about two minutes.
- **A changed hotspot name or password** reaches the iPhone at once, not one MMI start later
  (#99). Confirmed on a car.
- **Music in the cluster:** the progress bar, artist and album stay when only the title
  changes. Confirmed on CN P0817.
- **A lost Bluetooth link is restored** while CarPlay runs. On iOS 16 the track, calls and
  maneuvers in the cluster froze without it. Not tried on a car yet.
- **Two iPhones** (#139): choosing the other iPhone in the Connection manager works, and
  switching one off there lets the other one in first. Not tried on a car yet.
- **The car is called "AUDI MMI"** on the iPhone, not by the name of a manufacturer. Not
  tried on a car yet.

**Settings and installer**

- **The CarPlay settings are in four groups,** and their entry is the last one in the Options
  of the Connection manager. Your choices stay. Confirmed on a car.
- **A Wi-Fi or USB sign** before each phone in the Connection manager. Not tried on a car yet.
- **An interrupted install or removal of wireless CarPlay** is finished by the next run.
  Before, a removal cut short could leave changed files behind. Found by
  [kru5e](https://github.com/kru5e) (#99).
- **The log says more** about the cluster map, the track and the route: sizes, distances and
  times, no titles, streets or destinations.

The Wi-Fi and USB signs, opening a CarPlay screen by key and parts of the wireless code are
based on the work of [LuKa](https://github.com/luka-dev/mib2q-carplay-rgi) (GPL-3.0).

## v1.2.15 — 2026-12-25

**Firmware**

- **A3 CN P0727 and A3 US K5512:** wireless CarPlay (beta, `WIRELESS_CARPLAY`), the
  touchpad cursor, two-finger gestures and the parking popup now install on both (#99).
  Wireless CarPlay works on a car with each. There are two versions of P0727; on the
  second one (`smartphone_integrator` of 793145 bytes) it has not been tried on a car yet.
  The parking popup has not been tried on K5512.
- **P0727:** CarPlay comes back after reverse gear. The factory software kept the screen
  for itself. Confirmed on a car.
- **A3 P5089 with port 6031 opened by another mod:** the installer no longer skips
  wireless CarPlay (#121). Confirmed on a car.

**Calls over wireless CarPlay**

- **The phone key on the steering wheel answers a call again.** Over Wi-Fi one press was
  sent to the iPhone twice, so a ringing call was answered and ended at once. The cable was
  not affected. Not yet tried on a car.
- **Sound in both directions, and volume control.** Bluetooth calling could stay connected
  beside CarPlay and compete for the call. The car now drops it once CarPlay runs, and a
  call that is already going on moves to CarPlay. Confirmed on CN P0817 with iOS 16.3.

**Cluster map**

- **Maneuver card on the left** is now asked for explicitly, and the car on the map follows
  the place of the card.
- **iOS 16 and older:** the maneuver card and the car have positions of their own. With the
  card in the center it no longer disappears when you switch between the large and the
  Sport view, and the car stands just above the street name. This is confirmed on a car;
  the last small corrections, and the new positions for a card on the left or right, are
  not. On the left or right the iPhone still hides the card after a switch, until the next
  maneuver.

**Touchpad cursor**

- **Tap to click** (#114): a new row in the CarPlay settings, *Off*, *Double tap* or *Single
  tap*, so the knob does not have to be pressed. Off by default. Based on a patch by
  [hsravat-4590](https://github.com/hsravat-4590). Confirmed on CN P1003.
- **Two-finger drag near an edge** starts from the middle of the screen instead of stopping
  early. Not yet tried on a car. Very fast two-finger swipes can still be missed.

**Settings and installer**

- **Wireless CarPlay switched off** in the CarPlay settings now switches off its Bluetooth
  part too, after an MMI restart (#120). Before, the iPhone was still offered wireless
  CarPlay. Not yet tried on a car.
- **Copy logs to SD card** is grey while no card is inserted. Not yet tried on a car.
- **Deleted devices** stay deleted when the MMI is restarted with the button combination.
  Confirmed on CN P0817.
- **The "Switch to Apple CarPlay" message** is confirmed three times in a row at most. It
  could repeat endlessly while the iPhone refused.
- **The installer checks Apple's authentication chip** when it installs wireless CarPlay,
  and warns if the chip does not answer (#127). Wireless CarPlay cannot connect without it.

## v1.2.14 — 2026-12-22

**CarPlay by cable, with wireless CarPlay installed**

- **The cable no longer only charges an iPhone that was once deleted.** Since v1.2.9 the
  mod kept a phone deleted in Connection manager hidden from the MMI, so CarPlay never
  started on the cable, even with wireless CarPlay switched off. Only removing wireless
  CarPlay helped. Wired phones and USB adapters are never hidden now. The other side of
  this: a deleted one can show up in the list again, as on the factory firmware. A deleted
  wireless phone still stays hidden until it connects.
- **Cable while wireless CarPlay is running:** the cable now takes over when the phone
  reports itself just as "iPhone" and it is the only phone known to wireless CarPlay.
  Before, it was taken for somebody else's phone and only charged. With one known phone, a
  passenger's iPhone on the cable takes over too.

Neither change has been tried on a car yet.

## v1.2.13 — 2026-12-22

**Wireless CarPlay**

- **CarPlay comes back after a dropped connection on A3 P4203, Q2 TW P0901 and CN P0817.**
  On these three builds the head unit never finished closing a wireless session, so it
  went on treating CarPlay as busy. Neither Wi-Fi nor the cable could start it again until
  an MMI restart (#119, #106). Other builds were not affected. Checked against the
  firmware code of every supported build, not yet tried on a car.

## v1.2.12 — 2026-12-21

**Wireless CarPlay**

- **No more lost connection after a drop.** When the Wi-Fi connection dropped, the head
  unit closed the CarPlay session twice in a row, and on some firmware the second close
  crashed the CarPlay service. It then did not come back until an MMI restart (#106,
  #115). Now a session is closed only once. Not yet tried on a car.
- **Deleted devices:** a deleted phone or adapter no longer reappears just because the
  head unit failed to reach it at startup. It comes back only when it really connects.
  Not yet tried on a car.

## v1.2.11 — 2026-12-20

**Firmware**

- **Q2 CN P1603 (`MHI2_CN_AU276_P1603`):** wireless CarPlay (beta, `WIRELESS_CARPLAY`),
  the touchpad cursor and two-finger gestures now install on it too. The parking popup
  over CarPlay is not available there yet. Not yet tried on a car (#99).

## v1.2.10 — 2026-12-20

**Wireless CarPlay**

- **No more disconnect after about an hour of driving with navigation.** Every navigation
  voice prompt opens a new audio stream, and the head unit refused any stream after the
  32nd of a session. The phone then ended the session, and CarPlay did not come back until
  an MMI restart (#106). Now the head unit accepts any number of streams. Not yet tried on
  a car.

## v1.2.9 — 2026-12-20

**Wireless CarPlay**

- **Calls show on the cluster over wireless CarPlay.** With "phone in the cluster" on in
  the CarPlay settings, an incoming or active call over Wi-Fi showed nothing on the
  cluster; through a USB wireless adapter it did. Now the cluster gets the caller and
  the call state over Wi-Fi too. Cable CarPlay is unchanged. Not yet tried on a car.
- **Deleted devices stay deleted.** A phone deleted in Connection manager was back, grey,
  after every restart: the car's smartphone service remembers every device it has ever
  seen and lists them all again at each start. This affected wireless iPhones, phones
  on the cable and USB wireless adapters alike. Now a deleted device stays hidden, and
  it comes back only when you connect it again. Installed with wireless CarPlay. Not yet
  tried on a car.

## v1.2.8 — 2026-12-20

**Wireless CarPlay**

- **No more disconnects when you go back to the MMI.** In v1.2.7 wireless CarPlay
  dropped and reconnected every time the MMI took the screen: the main menu, the reverse
  camera, any MMI overlay
  ([#107](https://github.com/chefranov/mhi2-au37x-carplay/issues/107),
  [#109](https://github.com/chefranov/mhi2-au37x-carplay/issues/109)). The phone stops
  the video whenever CarPlay is off screen, and the v1.2.7 black-screen fix took that for
  a lost connection. Now only a video stream that really stalls ends the session.
  Cable CarPlay was not affected.

## v1.2.7 — 2026-12-19

**Wireless CarPlay**

- **No more black screens at the edge of Wi-Fi range.** When the iPhone was far enough
  away that the video stalled but the link was not quite gone, the main screen and the
  cluster stayed black until an MMI restart
  ([#106](https://github.com/chefranov/mhi2-au37x-carplay/issues/106)). Now the session
  ends as if the phone had left, the MMI comes back, and CarPlay reconnects once the
  signal is good again. Not yet tried on a car.

**Firmware**

- **A3 `P5153` and `P5169` get everything `P5089` gets**: the parking popup, the
  touchpad cursor, two-finger scrolling and wireless CarPlay. They are later labels of
  the same software (a `P5153` backup matched `P5089` file for file); the installer
  checks that the unit's HMI image is `P5089`'s before it treats them so.

**Settings**

- **The CarPlay key setting shows TEL instead of "Off"**: TEL opens CarPlay anyway, and
  that is the choice when no other key is picked.

## v1.2.6 — 2026-12-19

**New** (tried on A3 `P5089`)

- **A console key opens CarPlay.** In the CarPlay settings, pick NAV, MEDIA, RADIO or
  MENU: that key then brings up CarPlay while an iPhone is connected
  ([#94](https://github.com/chefranov/mhi2-au37x-carplay/issues/94)).
- **Copy logs to the SD card** from the CarPlay settings, for a bug report without SSH.
  The box stays ticked while it copies; the logs go into `carplay_logs/` on the card.
  They can contain phone numbers and contact names, so look through them before
  posting.

**Wireless CarPlay** (tried on A3 `P5089`; on other firmware not yet)

- **No "Use Apple CarPlay?" popup** for a phone that has connected wirelessly before.
- **No Bluetooth username/password prompt** while pairing a CarPlay phone: it is
  cancelled automatically (not yet seen on a car)
  ([#102](https://github.com/chefranov/mhi2-au37x-carplay/issues/102)).
- **No "insert a SIM card" message** while wireless CarPlay runs without internet over
  Wi-Fi (not yet seen on a car).
- **A cable or a USB adapter plugged in while wireless CarPlay runs:** the same iPhone
  moves to the cable; another phone or an adapter only charges, and the wireless session
  keeps the sound. A wireless adapter left plugged in can still draw the iPhone to
  itself for a few seconds: it is a wireless CarPlay receiver too.
- **Reconnecting after a short drop** no longer leaves the phone stuck until an MMI
  restart, and **an idle wireless iPhone can be deleted** in Connection manager.
- **Call audio:** the encoder runs with Apple's settings, and short gaps on the Wi-Fi
  are filled in instead of going silent.
- **Wireless CarPlay starts with the reversing camera on** and comes to the main screen
  when the camera closes.
- **The car's own phone calls** hold a wireless start until the call ends; standby and
  wake reach the wireless part (not yet tried on a car).
- Most of these wireless fixes are ported from Luka's
  [mib2q-carplay-rgi](https://github.com/luka-dev/mib2q-carplay-rgi). Thanks!

**Changes**

- **The installer has three options left:** `IGNORE_CONFLICTS`, `NO_RGI` and
  `WIRELESS_CARPLAY`. Everything else is switched on the unit, in *Connection manager →
  Options → CarPlay settings*, and installing again keeps those choices. The files
  `SPORT`, `NO_ALTSCREEN`, `WIRELESS_MAP`, `ETA_DEFAULT`, `MAP_ONLY` and `PDC` are
  ignored now. The sport layout is always detected from the cluster.
- **Parking popup beside CarPlay is a row of the CarPlay settings**, off by default. It
  takes effect after an MMI restart. Where it was installed with `PDC` before, it stays on.
- **Map for wireless adapters** (the former `WIRELESS_MAP`) is off by default and is
  switched in the CarPlay settings only.

**New** (not yet tried on a car)

- **Parking popup on A3 `P4203`, CN `P0817`/`P0916`/`P1003`, Q2 CN `P1215` and TW
  `P0901`**, each built from that firmware's own classes.
- **Touchpad cursor on A3 `P4203`**, and **two-finger drag and pinch on A3 `P4203`, CN
  `P0817`/`P0916`/`P1003`, Q2 CN `P1215` and TW `P0901`**.

## v1.2.5 — 2026-12-18

**New** (beta, not yet tried on a car)

- **Wireless CarPlay on Q2 `MHI2_ER_AU276_P5600`**, with patches of its own for that
  build. Thanks to aliyigittas for the files
  ([#99](https://github.com/chefranov/mhi2-au37x-carplay/issues/99))!
- **Touchpad cursor and two-finger drag and pinch on Q2 `P5088` and `P5600`.** Their
  touchpad classes are the same as P5089's.
- **Parking popup beside CarPlay on Q2 `P5600`** (`PDC` option), built from that
  firmware's own classes.

## v1.2.4 — 2026-12-18

**Fixes**

- **Wireless CarPlay starts on Taiwanese Q2 `P0901`**
  ([#104](https://github.com/chefranov/mhi2-au37x-carplay/issues/104)). Its MMI writes the
  hotspot channel as `Channel=11,4`, and the wireless setup only accepted a plain number, so
  it kept waiting for the hotspot settings. Found and confirmed on a car by Lyan0421, thanks!

**Changes**

- **Installer:** if wireless CarPlay was switched off in the CarPlay settings, it now says so.
  That switch survives a reinstall.
- **README:** an iPhone paired before installing has to be paired again once for wireless
  CarPlay.

## v1.2.3 — 2026-12-18

**Fixes**

- **Calls over wireless CarPlay no longer sound high-pitched to the other person**
  ([#98](https://github.com/chefranov/mhi2-au37x-carplay/issues/98)). The head unit records
  the microphone at 16 kHz only, but the iPhone was also offered faster voice formats.
- **Wireless CarPlay on Q2 P5088 can start.** v1.2.2 installed it there, but the receiver
  did not recognise that build and stayed off.

**New** (beta, not yet tried on a car)

- **Wireless CarPlay on more firmware:** A3 `MHI2_ER_AU37x_P4203`, Chinese A3
  `P0817`/`P0916`/`P1003`, Chinese Q2 `MHI2_CN_AU276_P1215` and Taiwanese Q2
  `MHI2_TW_AU276_P0901`, each with patches of its own. Thanks to everyone who sent
  files in [#99](https://github.com/chefranov/mhi2-au37x-carplay/issues/99).
- **Touchpad cursor on Q2 `P1215` and `P0901`.**

## v1.2.2 — 2026-12-18

**Fixes**

- **Wireless CarPlay installs with factory firewall profiles.** v1.2.0 and v1.2.1 only
  knew the profiles that M.I.B. had already changed, and on other units left wireless
  out with "pf.conf is not the stock firewall profile". It adds only its own rules,
  and never opens SSH.

**New**

- **Wireless CarPlay on Q2 `MHI2_ER_AU276_P5088`** (beta, not yet tried on a car), with
  a patch of its own for that build's `smartphone_integrator`.

**Changes**

- **CarPlay settings:** every hint fits on one line and says when the setting takes
  effect.

## v1.2.1 — 2026-12-18

**Fixes**

- **CarPlay over the cable and through wireless adapters works again.** In v1.2.0 the
  route guidance hook could not load into `mm-ipod`, the process that talks to the
  iPhone over USB, so `mm-ipod` did not start: the phone showed up in the Connection
  manager, but CarPlay never came up. It affected every unit, with or without wireless
  CarPlay. Built-in wireless CarPlay does not use `mm-ipod` and was not affected.
  Install v1.2.1 over v1.2.0 the usual way, with the same option files, and reboot.

## v1.2.0 — 2026-12-17

**New**

- **Wireless CarPlay** (beta, A3 on P5089). The iPhone connects over the MMI's own
  Wi-Fi hotspot, with no cable and no adapter, after a Bluetooth pairing. The cluster
  map, route guidance, cover art and track title, the phone tab and Siri work over it.
  Opt-in: an empty `WIRELESS_CARPLAY` file on the card (`WIRELESS_CARPLAY=1` by cable);
  `NO_WIRELESS_CARPLAY` removes it again. It patches the stock `btstack` and
  `smartphone_integrator`, adds hotspot rules to the firewall profiles and a start line
  to `boot.sh`, keeping every stock file as `*.carplay-stock`. See the README,
  *Wireless CarPlay*.
- **Two fingers on the touchpad** (A3 on P5089, with the touchpad cursor on): drag to
  move the CarPlay map, pinch to zoom.
- **Maneuver card position on the cluster map**: left, centre or right, in the CarPlay
  settings.
- **Touchpad cursor on CN P0817, P0916 and P1003**, with a jar of their own.

**Changes**

- **CarPlay settings** are grouped by topic, the card position is a drop-down, and the
  screen is green like the other CarPlay screens.
- **Siri on a short press** listens until you finish speaking; before, it could close
  halfway through the question.

## v1.1.17 — 2026-12-13

**Fixes**

- **CarPlay settings in Chinese and Japanese.** The settings screen was shown in English
  when the MMI was set to Chinese or Japanese. It now follows the MMI language: simplified
  Chinese, traditional Chinese (MMI set to Taiwan or Hong Kong Chinese) and Japanese.
  Only `rgd_hook.jar` changed.

## v1.1.16 — 2026-12-12

**New**

- **CarPlay settings in the MMI.** A new entry, *Connection manager → Options → CarPlay
  settings*, just above the stock *About CarPlay*, which stays as it was. It lists the patch's options as tick boxes,
  in the language the MMI is set to: maneuvers in the cluster, the CarPlay map in the
  cluster, arrival time first, CarPlay calls in the cluster, and the map for wireless
  adapters. The two map rows appear only when the map was installed (`ALTSCREEN`). The
  same screen has an *About the patch* block with the installed version. Most options
  apply after the iPhone reconnects; the screen says so for each.
- **Touchpad cursor** (A3 on P5089). A pointer on the CarPlay screen, moved with the
  MMI touchpad: slide a finger to move it, press the control knob to tap under it
  (hold to drag). Turning the knob or pressing any key hides it. It is installed
  switched off: tick *Touchpad cursor* in the CarPlay settings, then restart the MMI
  and reconnect the iPhone.

**Fixes**

- **The phone key on the steering wheel acts once.** On some cars one press of the
  phone key reached a CarPlay call twice, so pressing it to answer an incoming call
  could reject the call instead. Now one press acts once. (#24)
- **Off the road, no empty tile.** When a route starts while the car is off the mapped
  road, the cluster no longer shows an empty maneuver tile for about 20 seconds. The
  tile opens with the first maneuver it can draw.
- **Contact names with emoji** reach the cluster: the emoji are taken out of the name.
- **U-turn lane arrows** are wider, with a longer leg. (#24)

**Changes**

- **Head-up display.** The maneuver arrow now reaches a head-up display without any
  option: the `HUD` installer option is gone, and an old `HUD` or `NO_HUD` file on the
  card is ignored. On the car the cluster no longer draws a second arrow over the
  CarPlay one. (#85)

## v1.1.15 — 2026-12-06

**New**

- **Head-up display.** While the CarPlay maneuver tile is on the cluster, the head-up
  display used to show the turn arrow for about three seconds and then drop it. A new
  installer option keeps it: an empty `HUD` file on the card, or `HUD=1 sh install.sh`.
  It stays set across later installs; `NO_HUD` or `HUD=0` switches it off. Without it
  nothing changes. If the cluster then shows a second arrow over the CarPlay one, switch
  it off and tell us in #85. (#85, found and fixed by top11r)

**Fixes**

- **The approach bar empties after a turn.** On a long stretch after a turn, the bar on
  the maneuver tile could stay full until the next maneuver came close. The update that
  moves on to the next maneuver often carries no distance yet, and the passed turn's last
  few metres were taken for the new one. Not yet confirmed on our car. (#84, found and
  fixed by top11r)
- **Cover art keeps updating after the head unit restarts its phone service.** The new
  cluster media screen got no covers, because they kept going to the old one. (#88, found
  and fixed by emotional-lau)

## v1.1.14 — 2026-12-06

**Fixes**

- **Fault 01556 / B200087 "software incompatible" in the MMI (address 5F).** The
  fault text names `IplMmx2`, and it comes back right after every clear. The cluster
  map opened the `/mnt/app` partition for writing as the CarPlay session started.
  When the phone connected straight after power-on, that collided with the head
  unit's own software check: the check could not read the partition, took its
  version as 0 and stored the fault. Nothing is opened for writing at start-up any
  more. The steering-wheel switch for the cluster map opens the partition only when
  you press it. **After updating, clear the fault once in address 5F.** It should
  not come back.
- **The OK button on the steering wheel answers a CarPlay call on the first press.**
  Commands to the iPhone could wait for the phone's next message, and a ringing
  iPhone sends few. They now go out at once, from a sender of their own. The same
  change fixes CarPlay hanging after several replugs (#79).

**New**

- **A second call during a CarPlay call can be taken from the cluster:** hold the
  current call and answer, or end it and answer. Switching between two calls is
  offered too. This could not be tried with a real second call yet; please report
  in an issue if it misbehaves.

## v1.1.13 — 2026-11-16

A robustness release: no new features. The fixes below come from a review of the
code, not from reported faults, so most of them you should never notice.

**Patches**

- **A dropped connection inside the head unit can no longer take CarPlay down.** The
  route-guidance hook wrote to a socket that the HMI could have closed already, which
  would have ended the iPhone process.
- **The cluster keeps following you after an internal error.** The task that decides
  what the cluster shows (phone map, maneuver, stock map) used to stop for good on its
  first unexpected error, until the next reboot. It now logs it and carries on.
- **Timers no longer depend on the head unit's clock,** which jumps when the time is
  synchronised. A jump could hold back or cut short the waits around route start,
  route end and reconnecting.
- **The cluster map stream ends cleanly with its CarPlay session,** instead of leaving
  its threads waiting on a connection that is gone, and the hook announces itself
  again if the first attempt was lost.
- **After a route the stock navigation gets its own state back** in one more case
  where the restore could be skipped.
- **Lane guidance and the progress bar take fewer drawing calls** per frame.
- **Cover art:** oversized pictures are refused instead of decoded.
- **Street names** cut at the length limit no longer end in half a character.

**Installer and uninstaller**

- **A stopped install no longer tells you to reboot.** The SD card script now says
  plainly when the installer stopped, and leaves a copy of the log on the card
  (`mod/carplay/last_run.log`) to attach to an issue.
- **Nothing is written before every check has passed.** An unexpected
  `smartphone_integrator.json` or a missing `mm-ipod` used to stop the install after
  the jars were already copied.
- **Files are replaced in one step.** The jars and the config are written beside the
  old file and renamed over it, so an interrupted write cannot leave half a jar on the
  HMI's classpath or a cut-off config.
- **The config backup follows the firmware.** It is taken again on every install from a
  config without the hook, so uninstalling after a firmware update no longer puts the
  old firmware's file back. Uninstall also removes the hook from a backup that already
  carried it.
- **After a firmware update that replaced `mm-ipod`**, the installer saves the new
  binary instead of starting the old one.
- **`NO_RGI` installs also remove the old maneuver pictures** (about 90 MB) left by
  releases before 2026-09-19.
- **`NO_SPORT`, `NO_ETA_DEFAULT`, `NO_MAP_ONLY`** on the card switch those options back
  off; until now that took a cable.
- The route-guidance hook is no longer loaded into the renderers and their supervisor,
  only into `mm-ipod`.

## v1.1.12 — 2026-11-14

- **The maneuver arrow fills as you approach the turn.** It rests white and fills
  blue from its tail along with the progress bar, then flashes with the bar at the
  turn. Idea and colours from luka-dev's mib2q-carplay-rgi. To keep the plain arrow:
  `touch /mnt/app/rgd_no_arrow_fill` and reboot.
- **Lane guidance no longer stays up after the turn** when the next maneuver has no
  lanes. The cluster kept the passed turn's lanes until the route ended; they now go
  as soon as the phone stops showing them. Reported upstream by luka-dev.
- **The first maneuver shows up straight away** when CarPlay connects to a route that
  is already running, after switching navigation apps, and after a reroute. Apple
  Maps sends a route's maneuvers before the route itself, and those used to be
  dropped, so the tile stayed empty until the next turn.
- **A running route no longer ends by itself** when it resumes right after a short
  stop of guidance, and the distance of a turn you have just passed is no longer
  shown for the next one.
- **Roundabouts and ramps are drawn for left-hand traffic in right-hand-drive cars**
  (UK, Cyprus, …) when the navigation app doesn't say which side the traffic drives
  on. The app's own value still wins.
- **Sport layout:** the progress bar beside the maneuver starts lower, clear of the
  line the cluster draws across the top of the well.

## v1.1.11 — 2026-11-09

- **The installer refuses European AU37x builds up to `MHI2_ER_AU37x_P3242`** (#70).
  Their HMI is older than the classes the mod replaces: on P3242 the D-pad and route
  guidance don't match it, and installing would most likely keep the MMI from starting.
  The installer now stops before changing anything and asks for a firmware update.
  P3620 and newer, and CN and US builds, are not affected. No other changes.

## v1.1.10 — 2026-11-07

- **Black square in the cluster after switching back to the stock map is fixed**
  (#59, #64). Going back to the stock map, the mod restored the layout with the stock
  maneuver box even without a stock route; it now uses the plain map layout the unit
  itself would. Confirmed on `MHI2_CN_AU37x_P1003` and `MHI2_ER_AU37x_P3620`; the VIEW
  workaround is no longer needed.
- **Smoother maneuver animations** in the cluster tile: the renderer redraws less
  per frame (about 10 % faster frames, the heaviest ones most).
- **The maneuver comes back after a replug** when the phone resumes a route without
  resending its maneuver list; the tile used to stay dark for the rest of the session.

## v1.1.9 — 2026-11-02

- **Black square in the cluster after switching back to the stock map** (#13, #59,
  Chinese firmware): the maneuver tile's backing plates are now put in place before
  they are shown and are no longer raised by a switch to the stock map, and an unused
  overlay layer is down to one pixel. Not confirmed fixed yet; if it still shows, the
  VIEW button clears it.
- **The maneuver arrow appears at the start of every route**, also through a
  wireless adapter. The cluster can raise its tile without telling the head unit,
  and the arrow used to wait for the VIEW button. The stock map no longer flashes for
  a moment as a CarPlay route starts.
- **Off the road** (a route started in a car park) the empty tile keeps its plate
  instead of showing a hole with the map in it.
- **No black bar under the lane arrows in the Sport layout's small view**: the lanes sit
  on the cluster's own background there, and the maneuver ends above them.
- **The trip line drops its "ETA" prefix** (#51): `17:42 | 23 min | 18 km`.
- **`MAP_ONLY`**: the CarPlay map in the cluster without route guidance (#22, #38).
- **Parking sensors over CarPlay** (with `PDC`, #42): after the reverse camera,
  CarPlay comes back when the sensors stay on, without the "Look! Safe to move?"
  screen and without the head unit's menu bar; the sensor background is redrawn
  trimmed in that case too.
- **Uninstall** no longer reports "could not restore mm-ipod".

## v1.1.8 — 2026-10-23

- **The arrival-time line under the maneuver now shows the distance left too**
  (#45): `ETA 17:42 | 23 min | 18 km`, in miles where the head unit is set to miles.
  In the small/Sport layout the line is narrow and keeps one field.
- **The AUG22 test build is gone.** The project covers the A3 8V (AU37x) and the Q2
  (AU276) only; on AUG22 firmware the installer now stops like on any other
  unsupported train.

## v1.1.7 — 2026-10-22

- **The parking-sensors popup over CarPlay no longer has a crooked black strip
  under its frame** (with `PDC`). The stock background ends in a black band that
  normally merges with the head unit's bottom bar; over CarPlay that bar is hidden,
  so the band hung below the frame. A trimmed copy of the background is used only
  while the popup sits on CarPlay; without CarPlay the popup is unchanged.
- **The parking camera no longer switches the head unit to its main menu** behind
  it while CarPlay is on (part of #42). Getting back to CarPlay after reverse while
  the sensors stay on is still being worked on.

## v1.1.6 — 2026-10-22

- **The TEL key on the MMI console now opens CarPlay on every press** (#13). Before,
  a press while CarPlay was already on screen brought up the head unit's "Switch to
  Apple CarPlay" screen, and only the press after that went to CarPlay, so it worked
  every other time. The steering-wheel phone key and Phone in the main menu were not
  affected. A fast double press may flash that screen for a moment, then returns to
  CarPlay by itself.

## v1.1.5 — 2026-10-22

- **New install option `ETA_DEFAULT`**: the line under the maneuver starts on the
  arrival time with the time left instead of the next street (#39). An empty
  `ETA_DEFAULT` file on the card, or `ETA_DEFAULT=1 sh install.sh`. A short press of
  the left roller still swaps the two. A reinstall without it keeps the setting;
  uninstalling clears it.

## v1.1.4 — 2026-10-21

- **The maneuver in the cluster follows the cluster's own tile.** The head unit now
  listens to the cluster saying when it raises and drops the maneuver tile, and on
  which stage, instead of guessing with timers. The maneuver appears and goes together
  with the tile, with no window hanging in the air and no empty plate, and moves at
  once when View switches between the wide tile and the speedometer well.
- **Google Maps' maneuver card is back in the small stages** of the CarPlay map in
  the cluster, Sport and Classic. The area reserved for it was 20 px too short, and
  Google Maps drew the card empty.
- **A route in the head unit's own navigation while the CarPlay map is in the
  cluster** now switches the cluster to the stock map with its own maneuver tile, and
  back to the CarPlay map when that route ends. Before, the stock tile showed as a
  hole in the CarPlay map.
- **The CarPlay map in the cluster recovers by itself** from a lost or late frame: the
  head unit asks the phone for a fresh key frame instead of showing the stock map, and
  the cluster video is decoded at a higher priority. Behind a wireless adapter that does
  not take the cluster layout, the Sport well no longer shows the left edge of the
  large map (#38).
- **Day and night for the cluster map** are now sent to the cluster display as well
  as to the main screen, and a stale day/night value is no longer offered to the phone
  after a restart (#28). Still to be confirmed in daylight.
- **The head unit no longer treats CarPlay navigation as taking its own over**, the
  way M.I.B.'s NavActiveIgnore does, but for navigation only: calls and Siri are left
  alone. While a CarPlay route runs, a route set in the head unit's navigation waits
  until the CarPlay route ends. `touch /mnt/app/rgd_no_navignore` turns this off.
- **The parking popup beside CarPlay is now off by default** and installed only on
  request, `PDC=1` or an empty `PDC` file on the card, and still only on P5089 and Q2
  P5088. `PDC=1` no longer forces it onto other firmware: there it kept the HMI on the
  start logo. Reinstalling without `PDC=1` removes a copy an earlier release put there.

## v1.1.3 — 2026-10-18

- **CarPlay no longer drops over a wireless adapter.** After a minute of silence from the
  phone, for example after a route was cancelled, the hook asked for route guidance
  again. A wireless adapter never acknowledges that second request; the request was
  resent until the USB link gave out, and CarPlay went down a few minutes later. The
  repeat request came with v1.1.0 and is now off.
- **Calling a favourite from the cluster works** (#29). The iPhone sends favourites with
  the number as the contact spells it, `+48 600 123 456` or `(600) 123-456`, and iOS
  ignored that as a phone number. The number is now cleaned before dialling.
- **A short press of the left roller** swaps the line under the maneuver between the
  next street and the arrival time with the time left. `touch /mnt/app/rgd_eta_default`
  starts each route on the arrival time (#25).
- **The phone's cluster URL in `altscreen_url` stays** when the phone suggests another
  one (#25).
- No straight arrow off the road with Google Maps when the route starts with its
  "start" step and no distance.
- The finish flag goes away 30 s after the phone falls silent next to the destination,
  for when the phone's closing message is lost.
- `touch /mnt/app/rgd_no_tel` now turns the whole cluster phone tab back to stock, not
  only the iPhone lists.
- Under test for #28 (night map in the cluster in daylight), off by default:
  `touch /mnt/app/altscreen_night_resend` sends the day/night state to the phone again
  once the cluster map is up.

## v1.1.2 — 2026-10-17

- **The parking popup beside CarPlay is installed only on firmware it was checked
  against** (P5089, Q2 P5088). It replaces stock HMI classes, and on other firmware they
  differ: on CN P0916 v1.1.0 left the unit on the start logo (#27). Elsewhere the
  installer leaves it out and removes a copy an earlier release put there; `PDC=1`, or an
  empty `PDC` file on the card, installs it anyway.
- The cluster-map worker no longer spins while the cluster's display manager is still
  starting. It used about 10 % CPU for the first minute after every start (#26).

## v1.1.1 — 2026-10-17

- **The missed-call indicator in the cluster clears.** The Tel key on the steering wheel
  or opening the phone on the head unit clears it, as with a Bluetooth phone. Before, it
  stayed lit until the next answered or outgoing call. Calls missed before the phone was
  connected no longer light it: the iPhone already shows them.

## v1.1.0 — 2026-10-17

- **The cluster's phone tab works with CarPlay.** Instead of "Your iPhone is in Apple
  CarPlay mode" it shows calls as with a Bluetooth phone: caller and number, calling,
  ringing, in call with a timer, on hold. Accept, end, hold, swap, mute and dialling from
  recents and favourites work from the cluster, and it shows the phone's signal and
  carrier.
- **The Tel key goes straight to CarPlay**, with no "Switch to Apple CarPlay" popup, and
  so does Phone in the main menu.
- **Siri on a short press of the voice key.** A long press works as before; without
  CarPlay the short press starts the car's own voice control.
- **Parking sensors keep CarPlay on screen.** The side sensors open their popup beside
  CarPlay instead of the full parking screen. Reverse gear is unchanged.
- **No empty maneuver tile off the road.** With a route on the phone but the car off it,
  the cluster closes its maneuver tile instead of showing a straight arrow that pointed
  nowhere; it comes back with the first turn.
- **Lane guidance along the whole route**, not only at its start, with lane arrows drawn
  like the stock head-up display's.
- An empty `WIRELESS_MAP` file on the card offers the cluster map to wireless adapters
  that do not ask for it, such as the Carlinkit 2Air (#25). Off by default.
- The installer checks for another mod's `LD_PRELOAD` in `dio_manager` before changing
  anything. Before, it found it only after the jars were already copied.

## v1.0.0 — 2026-10-15

The first numbered release. It contains everything below, plus:

- **The installer checks for other mods before changing anything.** It stops if MIBSI,
  mib2q-carplay-rgi or another wrapper around `mm-ipod` is installed, if `lsd.sh` puts other
  code on the HMI classpath, or if there are jars it does not recognise in
  `/mnt/app/eso/hmi/lsd/jars/`. Two mods that replace the same HMI classes can leave the
  main screen black. If you know the unknown jars are harmless, install with
  `IGNORE_CONFLICTS=1`, or put an empty `IGNORE_CONFLICTS` file on the card.
- **M.I.B.'s NavActiveIgnore is switched off.** It makes every CarPlay app state read 0,
  so the HMI loses track of what CarPlay owns. The installer renames the jar to
  `*.carplay-off`, and uninstalling renames it back.
- **SD card archives.** Copy the `mod` folder from the archive to the root of the card and
  run the M.I.B. script; there are no folders to create by hand. The `…-uninstall-sd.zip`
  archive removes everything the same way.
- The install log shows the release version.

## Before numbered releases

- **2026-10-13** — The installer also accepts `MHI2_*_AU276_*` (Audi Q2).
- **2026-10-12** — The installer stops on any firmware train other than `MHI2_*_AU37x_*`.
- **2026-10-11** — M.I.B. V3.6+: `/mod/command.sh` is now included, because that version's
  *Run individual script* runs it.
- **2026-10-10** — The CarPlay map in the cluster pauses while the stock map is shown and
  recovers after a reconnect. The cluster plate images are found on the 1024-px HMI too.
- **2026-10-07** — CarPlay map in the Virtual Cockpit, hardware-decoded. Installing with a
  part left out removes that part from a unit that had it.
- **2026-10-03** — The instruction text is cleared at the end of a route.
- **2026-10-01** — Maneuvers are drawn live on the head unit instead of played back from
  ~90 MB of pre-drawn pictures.
- **2026-09-19** — Route guidance on the Sport cluster layout. A track without artwork
  shows the default picture instead of the previous album.
- **2026-09-07** — Fixed route guidance showing only the straight-ahead arrow.
- **2026-09-06** — Route guidance: CarPlay maneuvers in the Virtual Cockpit.
- **2026-09-03** — Fixed the missing first cover of a session and stale artwork.
- **2026-08-31** — First publication: CarPlay cover art in the cluster and the touchpad
  as a D-pad.
