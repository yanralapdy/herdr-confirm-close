# herdr-confirm-close

A [herdr](https://herdr.dev) plugin that replaces `prefix+x` (close pane) with a
confirmation popup whose keys you can configure. By default `enter` or `y`
accepts and `esc` or `n` cancels.

I built this because I kept pressing `y` on herdr's close confirmation out of
habit. herdr only accepts `Enter` there and has no setting to change the key.
The plugin keeps herdr's behavior otherwise: it only asks when the pane is the
workspace's last one, because closing it closes the workspace.

## Install

```bash
herdr plugin install yanralapdy/herdr-confirm-close --yes
# or pin a release
herdr plugin install yanralapdy/herdr-confirm-close --ref v0.1.0 --yes
```

Add this to `~/.config/herdr/config.toml`:

```toml
[keys]
close_pane = ""   # free prefix+x from the built-in action

[[keys.command]]
key = "prefix+x"
type = "plugin_action"
command = "confirm-close.close-pane"
description = "close pane (enter/y confirm)"
```

Then reload with `herdr server reload-config`.

Requires `bash` and `jq`. Tested on macOS (bash 3.2) with herdr 0.9.5.

## Configure keys

```bash
cp config.example "$(herdr plugin config-dir confirm-close)/config"
```

```sh
# Space-separated key names: enter, esc, space, tab, or a single character.
ACCEPT_KEYS="enter y"
CANCEL_KEYS="esc n"
```

Any key that is in neither list is ignored. Arrow keys send an escape
sequence, so they count as `esc` (cancel) when `esc` is a cancel key.

## How it works

- `close-pane.sh` runs on `prefix+x`. If the focused pane's workspace has more
  than one pane, it closes the pane right away. Otherwise it opens the
  `confirm` popup.
- `confirm.sh` runs in that popup, reads one key at a time, and calls
  `herdr pane close` on accept.

## Tests

```bash
bash tests/run.sh
```

The tests run against your live herdr server. They create and remove their own
`cc-test-*` workspaces and never touch other workspaces.

## License

MIT
