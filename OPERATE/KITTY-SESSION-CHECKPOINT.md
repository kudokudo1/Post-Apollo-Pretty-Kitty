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
and `--resume` explicitly requires one. One managed native process is admitted per actual Wayland display and
private runtime. Repeated ordinary launches using the exact same binary,
base config and default shell open one additional native OS window in
that process; they do not replay the checkpoint. Explicit --fresh/--resume
while that process is active are refused rather than replacing it.
After normal closure, the supervised child is reaped and its exact private
runtime retired. The next same-login ordinary open is fresh; a changed
Wayland session resumes the previous verified layout, even if systemd
keeps the user runtime directory alive. Explicit --resume and selected
Marks retain their exact precedence. A stale receipt can be retired only
after the recorded native PID/start time no longer identifies the child,
with unchanged directory/socket identity and no unexpected files or
unresolved checkpoint attempt. An older runtime without this receipt,
failed startup, or foreign state still requires deliberate review.
Existing unmanaged Kitty stays available; none of its windows migrate.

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
--os-window-geometry` request and argument-free `new_os_window` action
from the exact private socket, denies inventory,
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

## Time Machine's exact Mark selection

The same owner also supports opaque UUID-bound native artifacts:

```sh
pretty-kitty-checkpoint save --mark CHECKPOINT_UUID
pretty-kitty-checkpoint select --mark CHECKPOINT_UUID
```

The first is for Time Machine's confirmed full SAVE/MARK after its desktop
checkpoint has a verified committed UUID. The immutable private artifact
lives under the Kitty owner's `marks/` directory; repeated IDs cannot
overwrite it, and ordinary Power Save does not replace it. Time Machine
receives status and its own UUID only, not terminal names or files.

Selecting a valid Mark queues its exact validated session for the next
normal managed launch; a running Kitty is never closed or overwritten.
The owner consumes that selection only after a genuine managed shell
starts, keeping the Mark itself. Selecting a newer desktop checkpoint
without a Kitty Mark clears any older pending selection, not the saved
artifacts. A later ordinary save can still become a different latest
logout checkpoint without replacing the older Mark. Current design
retains these explicit user-created records; no automatic deletion or
remote replication.

The native witness creates a two-tab Alpha/Beta Mark, rejects duplicate
Mark save, creates a different one-tab latest desktop session, then
selects the old Mark. Ordinary no-command managed launch reopens the
exact Alpha/Beta artifact, checks it remains byte-identical, and consumes
only the pending selector. This is not an immediate forced tab restore
into a running Kitty instance.

## Lifetime verification

The real private native witness opens an additional OS window within the
same PID/socket receipt, verifies that explicit fresh and foreign session
requests refuse, closes actual private windows via Sway, and relaunches
one fresh window in the same login. It also kills only the disposable
supervisor, proves the native child is still responsive to a normal
open, closes it, then safely retires the exact stale receipt and relaunches.
The existing old launcher remains a separate fallback; changing the live
default and installation are separately authorized operations.
