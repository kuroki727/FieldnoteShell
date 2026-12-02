#!/usr/bin/env python3
"""Exercise the Fieldnote bridge with isolated XDG paths and a fixture engine."""
import json
import os
from pathlib import Path
import runpy
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
BRIDGE = ROOT / "scripts/chroma-theme"
TOKENS = runpy.run_path(str(BRIDGE))["TOKENS"]


class BridgeTest(unittest.TestCase):
    def setUp(self):
        fixture = tempfile.TemporaryDirectory()
        self.addCleanup(fixture.cleanup)
        self.root = Path(fixture.name)
        self.state = self.root / "state/fieldnote/theme"
        self.generated = self.root / "data/fieldnote/generated"
        engine = self.root / "fixture-engine"
        palettes = [self.palette("Field Notes", "#112233"), self.palette("Fog", "#445566")]
        engine.write_text(
            "#!/usr/bin/env python3\nimport json, sys\n"
            f"palettes = {palettes!r}\n"
            "args = sys.argv[1:]\n"
            "if 'catalog' in args: print(json.dumps({'field-notes': palettes[0], 'foggy-morning': palettes[1]}))\n"
            "elif 'render' in args:\n"
            "    if any('missing' in arg for arg in args): sys.exit('fixture: image missing')\n"
            "    print(json.dumps(palettes[int('foggy-morning' in args)]))\n"
        )
        engine.chmod(0o700)
        self.env = os.environ | {
            "FIELDNOTE_CHROMA": str(engine),
            "XDG_STATE_HOME": str(self.root / "state"),
            "XDG_DATA_HOME": str(self.root / "data"),
        }
        self.env.pop("HYPRLAND_INSTANCE_SIGNATURE", None)

    @staticmethod
    def palette(name, shade):
        return {"version": 1, "name": name, "colors": dict.fromkeys(TOKENS, shade), "ansi": [shade] * 16}

    def call(self, operation, argument=None, ok=True):
        args = [str(BRIDGE), operation]
        if argument is not None:
            args.extend(["--", argument if isinstance(argument, str) else json.dumps(argument)])
        output = subprocess.run(args, text=True, capture_output=True, env=self.env)
        self.assertEqual(output.returncode == 0, ok, output.stderr)
        return json.loads(output.stdout) if output.stdout else None

    def apply(self, preset="field-notes", **prefs):
        return self.call("apply", {"settings": {"preset": preset, **prefs},
                                   "wallpaper": "/tmp/Обои с пробелами.png"})["document"]

    def test_preview_and_recovery(self):
        self.assertIn("field-notes", self.call("catalog"))
        self.call("render", {"settings": {"mode": "dynamic"}, "wallpaper": "/tmp/Обои.png"})
        self.assertFalse(self.state.exists())
        initial = self.apply()
        current = self.apply("foggy-morning", mode="hybrid")
        self.assertNotEqual(initial, current)
        self.call("apply", {"settings": {"mode": "dynamic"}, "wallpaper": "/tmp/missing.png"}, ok=False)
        self.assertEqual(json.loads((self.state / "active.json").read_text()), current)
        self.assertEqual(self.call("rollback")["document"], initial)
        (self.state / "active.json").write_text("{broken")
        self.assertEqual(self.call("rollback")["document"], current)
        tampered = current | {"palette": {"version": 1}}
        self.call("commit", tampered, ok=False)
        self.assertEqual(json.loads((self.state / "active.json").read_text()), current)

    def test_optional_adapter_failure_and_export(self):
        self.apply(terminal=True, lock=True)
        self.assertIn("color15 #112233", (self.generated / "kitty.conf").read_text())
        config = self.root / "lock.conf"
        config.write_text("    color = rgb(ded6c4)\n    other = rgb(ded6c4)\n")
        self.call("lock-config", str(config))
        self.assertEqual(config.read_text(), "    color = rgb(112233)\n    other = rgb(ded6c4)\n")
        (self.generated / "gtk.css").mkdir()
        result = self.call("apply", {"settings": {"preset": "foggy-morning", "gtk": True, "terminal": False, "lock": False}})
        self.assertEqual(len(result["warnings"]), 1)
        self.assertEqual(result["document"]["palette"]["name"], "Fog")
        self.assertEqual((self.generated / "kitty.conf").read_text(), "")
        export = str(self.root / "Экспорт темы.json")
        self.call("export", export)
        self.call("export", export, ok=False)
        self.apply(gtk=False)
        imported = self.call("import", export)
        self.assertEqual(imported["document"]["palette"]["name"], "Fog")
        self.assertFalse(imported["document"]["settings"]["gtk"])


if __name__ == "__main__":
    unittest.main()
