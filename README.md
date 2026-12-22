# Omarchy Pad

Omarchy on a tablet, made to feel like an iPad: the OnePlus Pad 4 first,
anything with a touch screen in principle.

![Two apps side by side under the tablet bar](site/shots/desktop.webp)

## What it looks like

| | |
|---|---|
| ![A window making room for the app launcher](site/shots/split.webp)<br>**Drag in from the right edge** and the window makes room. Tap an app to open it there. | ![A window carried to the left half of the screen](site/shots/carry.webp)<br>**Hold two fingers on a window** to carry it beside another, or to another workspace. |
| ![The full-size on-screen keyboard](site/shots/keyboard.webp)<br>**A full keyboard** comes up when you tap a text field. | ![The small floating keyboard over a terminal](site/shots/floating.webp)<br>**Pinch it** and it becomes a small one you can put anywhere. |
| ![Quick settings pulled down from the right of the bar](site/shots/quick-settings.webp)<br>**Pull down on the right** of the bar for quick settings. | ![Notifications pulled down from the left of the bar](site/shots/notifications.webp)<br>**Pull down on the left** for notifications. |
| ![A terminal coming down over the screen](site/shots/console.webp)<br>**Two fingers down from the bar** bring the scratchpad console. | ![The theme picker](site/shots/themes.webp)<br>**Swipe through Omarchy's themes** and tap one to use it. |
| ![The lock screen with its keyboard](site/shots/lock.webp)<br>**Unlock by touch**, with the keyboard on the lock screen. | ![Choosing a username at first boot](site/shots/setup.webp)<br>**Set it up by touch** too, from the first boot. |

The white discs show where the fingers are. There is more on the [project's page](https://samyn92.github.io/omarchy-pad/).
Everything in the pictures is made up; `site/bin/screenshots` takes them ([site](site/)).

## The projects

| Project | What it does |
|---|---|
| [floatkey](floatkey/) | The on-screen keyboard: docked, floating, or in a corner; comes up when a text field takes focus and stays away while a hardware keyboard is attached |
| [stage](stage/) | All the touch gestures: drag in from the right or bottom edge to make room beside a window and pick an app for it, pull the scratchpad console down from the top, pull a window down with two fingers to close it, or hold two fingers on it to carry it beside another window or to another workspace, three fingers sideways for workspaces |
| [lock](lock/) | Omarchy's lock screen with floatkey's keyboard, for unlocking with no keyboard attached (prototype) |
| [tablet](tablet/) | The tablet session that ties it together: auto-rotation, starting floatkey and stage, pairing Bluetooth devices |
| [shell](shell/) | Omarchy shell plugins for touch: the tablet bar, pull-down drawers, a picker you can swipe |
| [camera](camera/) | The camera app: photos with the back and front cameras, tap to focus |

Omarchy Pad is meant for any touch tablet. What one tablet's hardware needs
(its kernel, firmware, sound, charging, the panel's scale) comes from that
tablet's device package, such as the OnePlus Pad 4's `iceland-device`.

## Installing

Everything comes as packages, and the `omarchy-pad` package pulls in all of
them. Each one sets itself up for every user at their next login, so there is
nothing to run after installing. To build them all into a folder (for an
install image or a package repository):

```bash
bin/packages OUTDIR
```

While working on one project, each builds, tests and installs on its own
(`bin/build`, `bin/test`, `bin/install` in its folder), or floatkey and stage
at once from here:

```bash
bin/test      # both test suites
bin/install   # both packages (asks for your password once per package)
```

Logging in by touch comes with the `omarchy-pad-lock` package
(`lock/pkgbuild/`): SDDM logs the owner in by itself, into a session that
starts locked, and the password is typed on the lock screen's keyboard instead
of in SDDM's greeter, which has none. See [lock](lock/README.md) for how it is
set up and how to go back.

## Updates

Omarchy Pad's packages come from its own signed pacman repository, as Omarchy's come from pkgs.omarchy.org, so
`omarchy update` (or `pacman -Syu`) brings them:

```ini
[omarchy-pad]
SigLevel = Required DatabaseRequired
Server = https://samyn92.github.io/omarchy-pad/$repo/stable/$arch
```

The key comes in `omarchy-pad-keyring` ([keyring/](keyring/)). A tablet's device packages have a repository of their
own, on a site of their own, so the core stays device-neutral: the OnePlus Pad 4's `[iceland]` is
[omarchy-pad-iceland](https://github.com/samyn92/omarchy-pad-iceland). `bin/publish REPO CHANNEL [PKGDIR]` signs and
stages a repository, `--push` publishes it (the site's `gh-pages` branch). The project's page lives on the same site:
`bin/publish --push page` publishes it alone ([site/](site/)).

Each repository is a file in `/etc/pacman.d/omarchy-pad/`, from the package it serves (`omarchy-pad`, the device
package), and `pacman.conf` includes the folder above `[omarchy]`:

```ini
Include = /etc/pacman.d/omarchy-pad/*.conf
```

`omarchy refresh pacman`, which an Omarchy channel switch runs too, writes `pacman.conf` from Omarchy's templates;
Omarchy Pad's hook (linked into `~/.config/omarchy/hooks/pre-refresh-pacman.d/` at each login) puts the line back
before the update runs. `omarchy-pad-repos` does it by hand ([repos/](repos/), test: `repos/tests/repos`).

Some Omarchy migrations don't fit a tablet. Omarchy's cleanup of its old Direct Boot entry (migration 1795081508)
deletes every EFI boot entry labelled "Omarchy". On the OnePlus Pad 4, the entry with that label is Limine's, and the
firmware's EFI variables are read-only, so the migration stopped `omarchy update`. `omarchy-pad-tablet` ships a pacman
hook that marks such migrations done before the update runs them ([tablet/](tablet/), test:
`tablet/tests/skip-migrations`).

## Licence

MIT ([LICENSE](LICENSE)). floatkey and stage carry their own MIT licence files; buffybox, built from its upstream
source for the first-boot fallback keyboard, is GPL-3.0-or-later and MIT.
