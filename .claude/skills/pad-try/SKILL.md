---
name: pad-try
description: Run a fresh build of floatkey, stage or the camera app in place on the tablet (no install), with logging, then go back to the installed one; or try Hyprland config and lock changes in a nested Hyprland. Use when checking a change in the real desktop before installing.
---

# Trying a build without installing

`$SCRATCH` below is your session scratchpad directory.

## floatkey or stage, in place

The live session runs one copy of each. Replace it with the build, and log to
the scratchpad. For floatkey:

```sh
cd <repo>/floatkey && bin/build 2>&1 | grep -E 'error|Built'
floatkey quit; for i in $(seq 20); do pgrep -x floatkey >/dev/null || break; sleep 0.2; done
systemctl --user stop 'omarchy-pad-floatkey-*.service'
systemd-run --user --collect --no-block --slice=app-graphical.slice \
  --unit=omarchy-pad-floatkey-try \
  --setenv=QT_IM_MODULE=fcitx --setenv=WAYLAND_DISPLAY --setenv=HYPRLAND_INSTANCE_SIGNATURE \
  --setenv=XDG_CURRENT_DESKTOP --setenv=XDG_SESSION_TYPE \
  --setenv=QT_FORCE_STDERR_LOGGING=1 --setenv=QT_LOGGING_RULES='floatkey.focus.debug=true' \
  --property=StandardOutput="truncate:$SCRATCH/floatkey.log" \
  --property=StandardError="truncate:$SCRATCH/floatkey.log" \
  "$PWD/build/floatkey" --hidden
sleep 1; ./build/floatkey status
```

For stage, the same with `stage` in place of `floatkey` throughout, no
`--hidden`, and `QT_LOGGING_RULES='stage.debug=true'`.

- **Why `systemd-run --user` and not `setsid -f`:** T3 Code runs each agent in
  a systemd scope of its own (`t3code-*.scope`) and ends everything in it about
  two minutes after the turn. `setsid` leaves the session but not the scope, so
  the user lost their gestures or keyboard while trying the build. A unit of
  its own outlives the turn, under any harness.
- `--setenv=NAME` with no value passes on this shell's. The program's path has
  to be absolute.
- Keep `QT_IM_MODULE=fcitx`: this project's settings set it to `none` for the
  tests, and the build would have no input method.
- `systemctl --user stop` clears what an earlier try left behind, which would
  keep the unit's name taken. It does nothing when there is none.
- Ask the user to try the change, then read the log once. Don't keep polling.
- When done, go back to the installed one, even if the user didn't ask: an
  in-place build left running looks like the installed version.

```sh
app=floatkey args=--hidden   # or: app=stage args=
$app quit; for i in $(seq 20); do pgrep -x $app >/dev/null || break; sleep 0.2; done
systemctl --user stop "omarchy-pad-$app-*.service"
systemd-run --user --collect --no-block --slice=app-graphical.slice \
  --unit=omarchy-pad-$app-live \
  --setenv=QT_IM_MODULE=fcitx --setenv=WAYLAND_DISPLAY --setenv=HYPRLAND_INSTANCE_SIGNATURE \
  --setenv=XDG_CURRENT_DESKTOP --setenv=XDG_SESSION_TYPE \
  /usr/bin/$app $args
sleep 1; $app --version; $app status
```

## The camera app, in place

There is nothing installed to stop first:

```sh
cd <repo>/camera && bin/build 2>&1 | grep -E 'error|Built'
systemd-run --user --collect --no-block --slice=app-graphical.slice \
  --unit=omarchy-pad-camera-try \
  --setenv=QT_IM_MODULE=fcitx --setenv=WAYLAND_DISPLAY --setenv=HYPRLAND_INSTANCE_SIGNATURE \
  --setenv=XDG_CURRENT_DESKTOP --setenv=XDG_SESSION_TYPE \
  --setenv=QT_FORCE_STDERR_LOGGING=1 --setenv=QT_LOGGING_RULES='camera.debug=true' \
  --property=StandardOutput="truncate:$SCRATCH/camera.log" \
  --property=StandardError="truncate:$SCRATCH/camera.log" \
  "$PWD/build/omarchy-pad-camera"
```

It holds the camera until closed: close it with
`systemctl --user stop omarchy-pad-camera-try` when done. Photos the user takes
go to the real `~/Pictures/Camera`.

## Hyprland config, layer rules, the lock: nested

Never change the live config (a hook blocks `hyprctl keyword/repl/eval`).

- **Lock:** `lock/tests/try` (password `test`), and `lock/tests/plug` for a
  keyboard coming and going.
- **Config experiments:** start a nested Hyprland in a window with its own
  config, as `lock/tests/try` does, and drive it with `hyprctl -i <instance>`
  or with its own `HYPRLAND_INSTANCE_SIGNATURE`. The hook lets those through.
  Instance 0 is the live session.

## Screenshots

`grim "$SCRATCH/shot.png"` captures the real screen. Read the image to check
it.
