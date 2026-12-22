# site

The project's page, <https://samyn92.github.io/omarchy-pad/>, and the pictures
it shares with the README.

| File | What |
|---|---|
| `index.html` | The page: one file, no scripts, nothing loaded from elsewhere |
| `shots/` | The pictures |
| `bin/screenshots` | Takes the pictures |
| `harness/` | The shell and the D-Bus settings `bin/screenshots` runs them in |

## Taking the pictures again

After building floatkey, stage and the first-boot form (their `bin/build`):

```bash
site/bin/screenshots                  # all of them
site/bin/screenshots split keyboard   # only these
```

They come from this checkout, running in a nested Hyprland that shows no
window. It has a home folder and a session of its own with made-up notes,
notifications and network names, so nothing of yours is in the pictures. Look
them over before committing them all the same: they are public. The Wi-Fi switch
there is the real one, so leave it alone.

The camera app has no picture, since it would show whatever is in front of the
tablet.

## Publishing the page

```bash
bin/publish page          # stage it in a temporary folder, to look at
bin/publish --push page   # publish it
```

The page is on the same site as the packages (the `gh-pages` branch), and
publishing packages publishes the page with them.
