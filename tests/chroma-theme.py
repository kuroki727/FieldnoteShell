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
        self.log = self.root / "btop-applied"
        self.obsidian_log = self.root / "obsidian-applied"
        self.obsidian_ready = self.root / "obsidian-ready"
        self.neovim_log = self.root / "neovim-applied"
        self.neovim_ready = self.root / "neovim-ready"
        self.telegram_log = self.root / "telegram-applied"
        self.telegram_ready = self.root / "telegram-ready"
        self.fake_btop = self.root / "btop"
        self.fake_btop.touch(mode=0o700)
        engine.write_text(
            "#!/usr/bin/env python3\nimport json, os, sys\n"
            f"palettes = {palettes!r}\n"
            "args = sys.argv[1:]\n"
            "if args == ['btop', 'apply']:\n"
            f"    with open({str(self.log)!r}, 'a') as log: print(json.load(sys.stdin)['name'], file=log)\n"
            "elif args[0] == 'obsidian':\n"
            f"    if args[1] == 'status' and not os.path.exists({str(self.obsidian_ready)!r}): sys.exit('vault unavailable')\n"
            "    if args[1] in ('apply', 'disable'):\n"
            f"        with open({str(self.obsidian_log)!r}, 'a') as log:\n"
            "            print(json.load(sys.stdin)['name'] if args[1] == 'apply' else 'disabled', file=log)\n"
            "elif args[0] == 'neovim':\n"
            f"    if args[1] != 'disable' and not os.path.exists({str(self.neovim_ready)!r}): sys.exit('Neovim unavailable')\n"
            "    if args[1] == 'status': print(json.dumps({'path': '/tmp/nvim-palette.json'}))\n"
            "    if args[1] in ('apply', 'disable'):\n"
            f"        with open({str(self.neovim_log)!r}, 'a') as log:\n"
            "            print(json.load(sys.stdin)['name'] if args[1] == 'apply' else 'disabled', file=log)\n"
            "elif args[0] == 'telegram':\n"
            f"    if not os.path.exists({str(self.telegram_ready)!r}): sys.exit('Telegram unavailable')\n"
            "    if args[1] == 'status': print(json.dumps({'path': '/tmp/chroma.tdesktop-theme'}))\n"
            "    if args[1] == 'apply':\n"
            f"        with open({str(self.telegram_log)!r}, 'a') as log:\n"
            "            print(json.dumps([json.load(sys.stdin)['name'], *args[2:]]), file=log)\n"
            "elif 'catalog' in args: print(json.dumps({'field-notes': palettes[0], 'foggy-morning': palettes[1]}))\n"
            "elif 'render' in args:\n"
            "    if any('missing' in arg for arg in args): sys.exit('fixture: image missing')\n"
            "    print(json.dumps(palettes[int('foggy-morning' in args)]))\n"
        )
        engine.chmod(0o700)
        self.env = os.environ | {
            "FIELDNOTE_CHROMA": str(engine),
            "PATH": str(self.root) + os.pathsep + os.environ["PATH"],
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

    def test_btop_sync_persists_and_follows_committed_palettes(self):
        original = self.apply(terminal=True)
        self.assertTrue(self.call("btop-available"))
        enabled = self.call("btop-sync", True)["document"]
        self.assertTrue(enabled["settings"]["btop"])
        self.assertEqual(enabled["palette"], original["palette"])
        self.assertEqual(self.log.read_text().splitlines(), ["Field Notes"])
        # A wallpaper job may have captured settings before the button was pressed.
        updated = self.call("commit", original | {
            "palette": self.palette("Wallpaper", "#445566"),
            "wallpaper": "/tmp/new-wallpaper.png",
        })["document"]
        self.assertTrue(updated["settings"]["btop"])
        self.assertEqual(self.log.read_text().splitlines(), ["Field Notes", "Wallpaper"])
        disabled = self.call("btop-sync", False)["document"]
        self.assertFalse(disabled["settings"]["btop"])
        self.assertTrue(disabled["settings"]["terminal"])
        self.assertFalse(self.call("rollback")["document"]["settings"]["btop"])
        self.assertEqual(self.log.read_text().splitlines(), ["Field Notes", "Wallpaper"])

    def test_btop_unavailable_does_not_enable_sync(self):
        self.apply()
        self.env["PATH"] = str(self.root)
        (self.root / "python3").symlink_to(os.path.realpath(os.sys.executable))
        self.fake_btop.unlink()
        self.assertFalse(self.call("btop-available"))
        self.call("btop-sync", True, ok=False)
        self.assertFalse(json.loads((self.state / "active.json").read_text())["settings"]["btop"])

    def test_obsidian_sync_is_local_and_tracks_wallpaper_and_palette_rollback(self):
        original = self.apply()
        self.assertFalse(self.call("obsidian-available")["available"])
        self.obsidian_ready.touch()
        self.assertTrue(self.call("obsidian-available")["available"])
        enabled = self.call("obsidian-sync", True)["document"]
        self.assertTrue(enabled["settings"]["obsidian"])
        self.assertEqual(enabled["palette"], original["palette"])

        self.call("commit", original | {
            "palette": self.palette("Wallpaper", "#445566"),
            "wallpaper": "/tmp/new-wallpaper.png",
        })
        restored = self.call("rollback")["document"]
        self.assertTrue(restored["settings"]["obsidian"])
        self.assertEqual(restored["palette"], original["palette"])
        output = self.root / "appearance-export.json"
        self.call("export", str(output))
        self.assertNotIn("obsidian", json.loads(output.read_text())["settings"])
        self.assertFalse(self.call("obsidian-sync", False)["document"]["settings"]["obsidian"])
        self.apply("foggy-morning")
        self.assertEqual(self.obsidian_log.read_text().splitlines(),
                         ["Field Notes", "Wallpaper", "Field Notes", "disabled"])

    def test_neovim_sync_tracks_palette_and_restores_on_disable(self):
        initial = self.apply()
        self.assertFalse(self.call("neovim-available")["available"])
        self.call("neovim-sync", True, ok=False)
        self.assertFalse(json.loads((self.state / "active.json").read_text())["settings"]["neovim"])
        self.neovim_ready.touch()
        self.assertTrue(self.call("neovim-available")["available"])
        self.assertTrue(self.call("neovim-sync", True)["document"]["settings"]["neovim"])
        changed = self.apply("foggy-morning")
        self.assertTrue(changed["settings"]["neovim"])
        restored = self.call("rollback")["document"]
        self.assertTrue(restored["settings"]["neovim"])
        export = self.root / "export.json"
        self.call("export", str(export))
        self.assertNotIn("neovim", json.loads(export.read_text())["settings"])
        self.neovim_ready.unlink()
        self.assertFalse(self.call("neovim-sync", False)["document"]["settings"]["neovim"])
        self.assertEqual(self.neovim_log.read_text().splitlines(), [
            initial["palette"]["name"], changed["palette"]["name"], restored["palette"]["name"], "disabled",
        ])

    def test_telegram_sync_is_local_and_tracks_commits(self):
        original = self.apply()
        self.assertIn("reason", self.call("telegram-available"))
        self.call("telegram-sync", True, ok=False)
        self.assertFalse(json.loads((self.state / "active.json").read_text())["settings"]["telegram"])
        self.telegram_ready.touch()
        self.assertIn("path", self.call("telegram-available"))
        enabled = self.call("telegram-sync", {"enabled": True, "wallpaper": original["wallpaper"]})["document"]
        self.assertTrue(enabled["settings"]["telegram"])
        self.assertTrue(enabled["settings"]["telegramWallpaper"])
        self.assertEqual(enabled["palette"], original["palette"])

        for shade in ("#445566", "#778899"):
            updated = self.call("commit", original | {
                "palette": self.palette(shade, shade),
                "wallpaper": f"/tmp/{shade}.png",
            })["document"]
            self.assertTrue(updated["settings"]["telegram"])
        restored = self.call("rollback")["document"]
        self.assertTrue(restored["settings"]["telegram"])
        output = self.root / "appearance-export.json"
        self.call("export", str(output))
        exported = json.loads(output.read_text())["settings"]
        self.assertNotIn("telegram", exported)
        self.assertNotIn("telegramWallpaper", exported)

        disabled_wallpaper = self.call("telegram-wallpaper-sync", False)["document"]
        self.assertTrue(disabled_wallpaper["settings"]["telegram"])
        self.assertFalse(disabled_wallpaper["settings"]["telegramWallpaper"])
        self.assertFalse(self.apply("foggy-morning")["settings"]["telegramWallpaper"])
        self.assertFalse(self.call("telegram-sync", False)["document"]["settings"]["telegram"])
        self.apply()
        reenabled = self.call("telegram-sync", True)["document"]
        self.assertTrue(reenabled["settings"]["telegram"])
        self.assertFalse(reenabled["settings"]["telegramWallpaper"])
        self.assertTrue(self.call("telegram-wallpaper-sync", True)["document"]["settings"]["telegramWallpaper"])
        self.assertFalse(self.call("telegram-sync", False)["document"]["settings"]["telegram"])
        self.apply("foggy-morning")
        reenabled = self.call("telegram-sync", True)["document"]
        self.assertTrue(reenabled["settings"]["telegram"])
        self.assertTrue(reenabled["settings"]["telegramWallpaper"])
        self.assertEqual([json.loads(line) for line in self.telegram_log.read_text().splitlines()], [
            ["Field Notes", "--wallpaper=" + original["wallpaper"]],
            ["#445566", "--wallpaper=/tmp/#445566.png"],
            ["#778899", "--wallpaper=/tmp/#778899.png"],
            ["#445566", "--wallpaper=/tmp/#445566.png"],
            ["#445566"],
            ["Fog"],
            ["Field Notes"],
            ["Field Notes", "--wallpaper=" + original["wallpaper"]],
            ["Fog", "--wallpaper=" + original["wallpaper"]],
        ])

    def test_gtk_fragment_follows_apply_rollback_and_toggle(self):
        stylesheet = self.generated / "gtk.css"
        self.apply(gtk=True)
        dark = stylesheet.read_text()
        self.assertIn("@define-color window_bg_color #112233;", dark)
        self.apply("foggy-morning")
        self.assertIn("@define-color sidebar_bg_color #445566;", stylesheet.read_text())
        self.call("rollback")
        self.assertEqual(stylesheet.read_text(), dark)
        self.apply(gtk=False)
        self.assertEqual(stylesheet.read_text(), "")

    def test_hyprland_and_fuzzel_follow_commits_and_disable(self):
        hyprland = self.generated / "hyprland.colors"
        fuzzel = self.generated / "fuzzel.ini"
        self.apply(hyprland=True, fuzzel=True)
        self.assertEqual(hyprland.read_text(), "112233\n112233\n")
        self.assertIn("background=112233ff", fuzzel.read_text())

        self.apply("foggy-morning")
        self.assertEqual(hyprland.read_text(), "445566\n445566\n")
        self.assertIn("background=445566ff", fuzzel.read_text())
        self.call("rollback")
        self.assertEqual(hyprland.read_text(), "112233\n112233\n")
        self.assertIn("background=112233ff", fuzzel.read_text())

        document = self.apply(hyprland=False, fuzzel=False)
        self.assertFalse(document["settings"]["hyprland"])
        self.assertFalse(document["settings"]["fuzzel"])
        self.assertEqual(hyprland.read_text(), "929b7c\n41433a\n")
        self.assertEqual(fuzzel.read_text(), "")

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
