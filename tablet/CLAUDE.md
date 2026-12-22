# tablet

The tablet session for Omarchy's Hyprland, packaged as `omarchy-pad-tablet`
(`pkgbuild/`, installed with `bin/install`).

**Version:** `pkgver` and `pkgrel` in `pkgbuild/PKGBUILD`. Changes so far have
bumped `pkgrel` (0.2-7, 0.2-8).

`bin/omarchy-pad-tablet-setup` puts it in a user's Hyprland config:
- writes `~/.config/hypr/omarchy_pad_tablet.lua` from `hypr/omarchy_pad_tablet.lua`
  with the panel and scale, and writes it again when the template changes;
- adds a `require` to `hyprland.lua`, the first time only (a user who takes it
  out keeps it out), and turns the old `iceland_tablet` line into this one;
- adds `--disable-features=OzoneBubblesUsePlatformWidgets` to every
  Chromium-family `*-flags.conf` the user has (Chromium, Brave, Chrome,
  Vivaldi, Edge, Helium...), at every login, and makes the flags file for an
  installed browser that has none (Helium: Omarchy only writes them for the
  browsers its menu installs). Without it these browsers draw extension
  popups (Bitwarden) as subsurfaces and never enable text input for their
  fields, so floatkey never hears of them; a page's fields were never affected.
  Every login, because Omarchy migrations rewrite these files (`cp -f`).
  `tests/browser-flags` checks it.
- adds the flags in `CHROMIUM_FLAGS` (tablet settings) to the same files and
  to Electron's (`electron*-flags.conf`), one per line, and takes out again
  the ones it added that are no longer asked for (kept in
  `~/.local/state/omarchy-pad/chromium-flags/`). It is empty unless the device
  layer or the user sets it. `--disable-gpu` is what it is for: a GPU fault in
  Helium's or an Electron app's GPU process makes the kernel reset the GPU,
  Hyprland 0.57 aborts on any GPU reset it is told of, and the tablet often
  reset itself after it (Dec 2026). The OnePlus Pad 4's device layer works on
  the faults themselves and doesn't set it (iceland-device 0.12-1). AppImages
  (T3 Code) read no flags file: they need the flag on their command line.
`omarchy-pad-tablet-setup.service` runs it with `--first-login` at every login,
before the session starts, so no one has to run anything after installing.

`bin/omarchy-pad-tablet-session` (one per Hyprland instance, behind a flock):
- follows the accelerometer and rotates the panel, the touch screen and the
  pen together; while the session is locked, each turn writes the panel's mode
  the other way (`preferred`, or the mode spelled out), because Hyprland 0.57
  resizes the lock screen only on a mode change, and a turn alone left it in
  its old shape (`tests/rotation` checks it against a fake hyprctl);
- starts `floatkey --hidden` (falling back to wvkbd) and `stage`.
- holds a `handle-power-key` inhibitor for the session: the session handles the
  power button, so a device layer that watches the key leaves it alone.
- waits (up to 30 s) until the touch screen is readable before starting
  floatkey and stage: the session can start before logind gives the user its
  access, and both gave up on touch for the whole session.
- ends when its Hyprland does (its pid, from `hyprland.lock`): when Hyprland
  crashes, start-hyprland starts another in the same login, and the old
  session's lock had kept the new one from starting floatkey and stage.

`bin/omarchy-pad-power`, bound to the power button and Volume Down in
`hypr/omarchy_pad_tablet.lua` (also on the lock screen) in place of Omarchy's
power menu. The button is the only thing that decides what its press does:
the tablet session turns off Hyprland's `key_press_enables_dpms`, and the
script acts on the screen state as it was at the press.
- a short press with the screen on: backlight to 0 at once, the lock up behind
  it, then the screen off and the brightness put back (Hyprland lights the
  screen when a lock appears, so DPMS alone showed a glow); the tablet sleeps
  after 30 s of dark screen, so a press within that time lights it at once
  (the Pad 4 takes 1.3 s to wake from sleep, nearly all of it its Wi-Fi);
- a short press with the screen off lights it and tells the lock screen to
  wake as a touch does (a file `lock/LockView.qml` watches), so its countdown
  to blank starts again;
- the press that woke the tablet only lights the screen: the kernel's suspend
  count went up since the script sent it to sleep (never the journal, which
  lagged and sent the tablet straight back to sleep);
- held 0.6 s it opens the power screen (`omarchy-pad.power` in `shell/`, else
  Omarchy's power menu); a press while it is open closes it;
- with Volume Down, a full-screen screenshot; Volume Down alone, the volume.
`tests/power-button` runs it against fake commands.

`bt-agent.service.d/omarchy-pad.conf`, a drop-in for Omarchy's Bluetooth
pairing agent (`bt-agent.service`, from omarchy-settings): Omarchy's unit
skips itself for the whole login unless `bluetooth.service` is already active
when the session starts, and on the Pad 4 bluetoothd comes up a few seconds
later (it waits for the device layer's `iceland-bdaddr.service`). With no
agent, a device that asks to pair (a Logitech Lift) connected but never
paired. The drop-in only asks that Bluetooth is enabled, and waits (up to
60 s) for `org.bluez` on the system bus before the agent registers.

`bin/omarchy-pad-skip-migrations`, run by pacman (`omarchy-pad-migrations.hook`
in `pkgbuild/files/usr/share/libalpm/hooks/`) when Omarchy brings new
migrations or this package is installed: it marks done, in each user's
`~/.local/state/omarchy/migrations/`, the Omarchy migrations that must not run
on this tablet, before `omarchy update` runs them (Omarchy has no hook there).
Each one is a `skip_<migration>` function that decides from the machine, not
from the tablet's name:
- 1795081508 deletes every EFI boot entry labelled exactly "Omarchy" (from the
  retired Direct Boot). It is skipped when efivarfs is mounted read-only (the
  Pad 4's U-Boot firmware: the delete failed and stopped the update) or when
  that entry loads Limine (the Pad's installer labelled Limine's entry
  "Omarchy", and deleting it leaves nothing to boot).
Users without migration state are left alone: a fresh install marks every
shipped migration done itself. `tests/skip-migrations` checks it against fake
firmware.

`bin/omarchy-pad-crash-keep`, started by `omarchy-pad-crash-keep.path` (a
user unit the package enables) when Hyprland writes a crash report in
`~/.cache/hyprland/`: it writes the report to disk at once, and copies the
end of the dead Hyprland's log (`$XDG_RUNTIME_DIR/hypr/<instance>/hyprland.log`,
gone after a reboot) beside it as `hyprland-<pid>.log`. A tablet that reset
itself seconds after the crash had left every report empty, and the reason
for an assertion is only in that log.

After a crash, start-hyprland starts Hyprland in safe mode: it logs "No
config file found; attempting to generate" because safe mode writes its own
`recoverycfg.lua` and loads none of the user's config, so no tablet session,
keyboard or gestures until "Load config" is tapped in its dialog. That is
Hyprland's design, not a wrong config path.

Settings (`lib/tablet-conf`): PANEL, SCALE, ROTATE_FLIP, CHROMIUM_FLAGS, from the device
layer's `/usr/share/omarchy-pad/tablet.conf.d/*.conf`, then
`/etc/omarchy-pad/tablet.conf`, then `~/.config/omarchy-pad/tablet.conf`. With
no PANEL set it takes the first connected DSI or eDP connector.

- Nothing here knows a particular tablet. A device package says what its panel
  needs (iceland-device ships the OnePlus Pad 4's `50-oneplus-pad4.conf`).
  Panel quirks, audio and charging belong to the device layer, not here.
- The touch screen is opened by stage and floatkey through
  `70-omarchy-pad-touch.rules` (uaccess, for the user at the screen), not the
  `input` group.
- The setup edits the user's Hyprland config. Run by hand it reloads Hyprland:
  treat that like an install and ask first. Try changes to
  `omarchy_pad_tablet.lua` in a nested Hyprland before they reach the real
  config.
