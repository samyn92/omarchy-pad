---
name: pad-install
description: Install an Omarchy Pad project (floatkey, stage, tablet, shell, camera, lock, or all) on the tablet and restart what changed. Use when the user says to install, ship to the tablet, or try the installed build. Most need sudo, which the user types themselves.
---

# Installing on the tablet

Only install when the user asked for it in this conversation. Every install
needs a fresh yes.

## 1. Check first

- Run the project's tests and make sure they pass (`<project>/bin/test`, or
  what the root CLAUDE.md lists for a project without one).
- Check that the version was bumped if behaviour changed (see the project's
  CLAUDE.md).

## 2. Open a terminal tab for the user

`makepkg -fsi` asks for a sudo password, which the user types. Never ask for
it in chat.

Open a Terminal panel tab (the `mcp__terminal__run_in_terminal` tool) in the
repo root and run one of these:

| What | Command |
|---|---|
| floatkey | `floatkey/bin/install` |
| stage | `stage/bin/install` |
| floatkey and stage | `bin/install` |
| tablet (also runs its setup for this user) | `tablet/bin/install` |
| camera | `camera/bin/install` |
| shell plugins (no sudo; switches the real shell to them and restarts it) | `shell/bin/install`, or `shell/bin/install bar` for one |
| lock plugin (no sudo; switches the real shell to it) | `lock/bin/install` |

Link the tab, tell the user it is waiting for their password, then end the
turn. Don't wait or poll: the user says when it's done.

**Without the `mcp__terminal__*` tools** (T3 Code, for one), give the user the
command, with the repo's full path, to run in a terminal of their own, and end
the turn the same way. The two with no sudo you can run yourself, once they
said yes to the install.

If the user would rather not open a terminal, and only then, T3 Code's
`request_secret` can ask for the password in a private card
(`delivery: "file"`). Build first, then use the file for the install alone:

```sh
<project>/bin/build   # floatkey, stage and camera only
cd <project>/pkgbuild && makepkg -f
sudo -S -p '' pacman -U --noconfirm $(makepkg --packagelist | grep -v -- -debug-) < "$file"
```

This skips `tablet/bin/install`'s last step: run `omarchy-pad-tablet-setup`
after it. Never put the password itself in a command.

## 3. Restart what changed

Once the user says it finished, check the tab for errors
(`mcp__terminal__read_terminal`), or without one check the version with
`pacman -Q <package>`. Then restart:

- **floatkey and stage:**
  ```sh
  app=floatkey args=--hidden   # or: app=stage args=
  $app quit; for i in $(seq 20); do pgrep -x $app >/dev/null || break; sleep 0.2; done
  systemctl --user stop "omarchy-pad-$app-*.service"
  systemd-run --user --collect --no-block --slice=app-graphical.slice \
    --unit=omarchy-pad-$app-live \
    --setenv=QT_IM_MODULE=fcitx --setenv=WAYLAND_DISPLAY --setenv=HYPRLAND_INSTANCE_SIGNATURE \
    --setenv=XDG_CURRENT_DESKTOP --setenv=XDG_SESSION_TYPE \
    /usr/bin/$app $args
  sleep 1.5; $app --version; $app status
  ```
  If floatkey's `fcitx5/` changed, also run
  `systemctl --user restart omarchy-fcitx5.service`.
- **tablet:** the session script takes effect at the next login. Tell the user
  so, and don't restart the session yourself. For changed user units, run
  `systemctl --user daemon-reload` and start the one that changed (such as
  `omarchy-pad-crash-keep.path`).
- **shell:** nothing more to do: `bin/install` restarted the shell. Check that
  the bar came back with its widgets.
- **camera:** nothing to restart; it is an app. If one is open, it runs the
  old build until closed. `omarchy-pad-camera --version`.
- **lock:** nothing to restart. It takes effect the next time the screen
  locks. Don't lock to check it.

Why `systemd-run --user` and not `setsid -f`: T3 Code runs each agent in a
systemd scope of its own and ends everything in it about two minutes after the
turn, `setsid` or not. That took the keyboard or the gestures with it. A unit
of its own outlives the turn.

Why `QT_IM_MODULE=fcitx`: this project's Claude settings set
`QT_IM_MODULE=none` for the tests. A desktop process started from here would
inherit it, and have no input method and no dictation.

Report the version now running, and say what the user should try.
