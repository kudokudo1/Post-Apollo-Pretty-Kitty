# Pretty Kitty // explicit session checkpoint owner

## Why

Kitty 0.51.1 supports logout restore from a desktop Inhibit version 3
monitor. The Fedora Sway portal configuration explicitly disables that
interface. A disposable native test showed Kitty can restore names, CWDs,
layout and scrollback when the monitor reports Query End and Ending; actual
Sway exit without it produces Wayland Broken pipe before Kitty's quit
watcher saves. Changing only a configuration flag is not a repair.

This owner does not replace the old Kitty launcher, register a desktop
portal, install a service, restart Sway, or launch itself. It is an
opt-in isolated path for the qualified Kitty 0.51.1 binary.

## Use after deployment is separately approved

Install all three owner scripts together in one trusted directory, e.g.
`~/.local/bin`. The launcher uses an explicit Kitty executable, the existing
configuration and existing `kitty-zellij` shell. For the first managed
window:

```sh
pretty-kitty-checkpoint launch --kitty /absolute/kitty-0.51.1/bin/kitty \
  --config "$HOME/.config/kitty/kitty.conf" \
  --shell "$HOME/.local/bin/kitty-zellij"
```

Use the actual approved binary path, not the illustrative path. The
first launch is ordinary without a known saved checkpoint. The first
managed launch in a later login automatically consumes the **last
validated saved layout** as its startup session; `--fresh` bypasses it
and `--resume` explicitly requires one. One managed native process is
admitted per runtime; this is not a migration of all existing Kitty
windows. If the runtime already exists the launcher refuses rather than
overwriting a possibly active owner. Existing unmanaged Kitty stays
available. A stale private runtime requires deliberate administrative
review, never blind deletion or termination.

Before logout or on an explicit owner Save:

```sh
pretty-kitty-checkpoint save
```

The positive receipt is `KITTY CHECKPOINT SAVED // N WINDOWS`. The
Power/Time Machine owner should only accept a verified successful
process result before continuing an authorized exit. An unavailable or
invalid result is not a successful checkpoint; the old checkpoint stays
intact. Actual integration into Power and versioned Time Machine Mark
is separate, and must not invoke arbitrary Kitty remote actions.

## Privacy and bounds

The managed instance uses a 0700 runtime directory, random 0600
password/config and per-instance public encryption key. Kitty is started
with `allow_remote_control password`, not `yes`. Effective config is
checked for competing password declarations. The exact authorization
policy admits only the fixed `save_as_session --save-only
--os-window-geometry` request from the private socket, denies inventory,
terminal text, other actions, and any altered path or foreground-process
option. This is containment of a local same-UID capability, not a
security claim against a compromised same-user account.

The checkpoint is written only on deliberate Save. The session file
contains private Kitty tab labels, layout and CWD information; it is
local 0600 state, not encrypted on Linux, not broadcast or logged, not a
NAS replica, and not part of Time Machine JSON. The owner checks a
bounded native session artifact and refuses explicit launch commands,
foreground-process restart, unknown directives or foreign Kitty
windows. It only reopens default-shell windows. The previously accepted
state is atomically replaced only after new native output validates.

This explicit native action does **not** preserve Kitty scrollback,
and Wayland does not permit application-set window positions. Zellij
remains a separate owner: the existing shell attaches to `main`. The
tested path reattached to a live private Zellij main session after
reopening two Kitty tabs. Full logout/reboot Zellij resurrection, pane
viewport/scrollback and command restart depend on Zellij's own settings
and permissions and are not claimed by this checkpoint. Do not silently
enable command replay.

## Evidence

Run solely in a private headless Sway environment with supplied binaries:

```sh
python3 -B DEV/tests/test_kitty_checkpoint.py
DEV/tests/verify_kitty_checkpoint_native.sh /absolute/kitty /absolute/zellij
```

The native witness has two synthetic tabs, checks original names return
despite replacing the startup fixture, rejects authenticated text,
inventory and arbitrary action, checks file mode 0600, re-saves two
restored native windows and verifies the private Zellij main session.
No live user terminal state is examined.
