"""Pure deny/default-session contract for the opt-in owner."""
import importlib.machinery
import importlib.util
import os
from pathlib import Path
import unittest
from unittest.mock import patch

ROOT=Path(__file__).resolve().parents[2]
def load(name,path):
    loader=importlib.machinery.SourceFileLoader(name,str(path))
    spec=importlib.util.spec_from_loader(name,loader)
    mod=importlib.util.module_from_spec(spec);loader.exec_module(mod);return mod
checkpoint=load("checkpoint",ROOT/"bin/pretty-kitty-checkpoint")
policy=load("policy",ROOT/"bin/kitty-checkpoint-authorize.py")

class Contract(unittest.TestCase):
    def test_only_exact_action(self):
        action="save_as_session --save-only --os-window-geometry /private/pending.kitty-session"
        with patch.dict(os.environ,{"PA_KITTY_CHECKPOINT_ACTION":action}):
            good={"cmd":"action","payload":{"action":action}}
            self.assertTrue(policy.is_cmd_allowed(good,None,True,{}))
            for bad in (
                {"cmd":"get-text","payload":{}},
                {"cmd":"ls","payload":{}},
                {"cmd":"action","payload":{"action":"new_tab"}},
                {"cmd":"action","payload":{"action":action,"match_window":"all"}},
                {"cmd":"action","payload":{"action":action.replace("private","other")}},
                {"cmd":"action","payload":{"action":action+" --use-foreground-process"}},
            ):
                self.assertFalse(policy.is_cmd_allowed(bad,None,True,{}))
            self.assertFalse(policy.is_cmd_allowed(good,None,False,{}))
            self.assertFalse(policy.is_cmd_allowed(good,object(),True,{}))

    def test_only_default_shell_metadata(self):
        prefix=(f"os_window_class {checkpoint.CLASS}\n"
                f"os_window_name {checkpoint.CLASS}\n"
                "new_tab Example\ncd /fixture\n").encode()
        self.assertEqual(checkpoint.validate(prefix+b"launch 'kitty-unserialize-data={\"id\": 1}'\n"),1)
        for line in (b"launch /usr/bin/false\n",b"launch 'kitty-unserialize-data={\"id\":1}' /usr/bin/false\n",
                     b"launch --env TOKEN=fixture\n",b"unknown command\n",
                     b"os_window_class foreign\n",b"launch 'kitty-unserialize-data=[1]'\n"):
            with self.assertRaises((checkpoint.Refused,ValueError)):
                checkpoint.validate(prefix+line)
if __name__=="__main__":unittest.main()
