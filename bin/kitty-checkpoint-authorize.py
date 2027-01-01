"""Kitty remote-control policy for one expressly managed instance.

No inventory, arbitrary action, command execution, scrollback, or quit.
The only additional action opens a normal default-shell OS window.
The remote socket password is a local same-UID capability, not proof
against a compromised same-user process.
"""
import os

def is_cmd_allowed(pcmd, window, from_socket, extra_data):
    expected = os.environ.get("PA_KITTY_CHECKPOINT_ACTION")
    if not expected or not from_socket or window is not None:
        return False
    if pcmd.get("cmd") != "action":
        return False
    # Kitty 0.51.1 omits default self/match fields on the wire.
    # Anything extra is intentionally refused.
    return pcmd.get("payload") in ({"action": expected}, {"action": "new_os_window"})
