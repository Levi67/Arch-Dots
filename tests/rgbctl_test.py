"""Unit tests for the pure parts of rgb/.config/rgb/rgbctl (no OpenRGB server needed).
Run through tests/rgbctl.test.sh, which sets XDG_CONFIG_HOME / XDG_RUNTIME_DIR to a temp dir."""
import importlib.machinery
import importlib.util
import json
import os
import sys
import unittest

REPO = os.environ["REPO"]
CFG = os.environ["XDG_CONFIG_HOME"]
_loader = importlib.machinery.SourceFileLoader("rgbctl", os.path.join(REPO, "rgb/.config/rgb/rgbctl"))
_spec = importlib.util.spec_from_loader("rgbctl", _loader)
rgbctl = importlib.util.module_from_spec(_spec)
_loader.exec_module(rgbctl)


def write(rel, text):
    p = os.path.join(CFG, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w") as f:
        f.write(text)


class Dev:
    def __init__(self, name):
        self.name = name


class Client:
    def __init__(self, *names):
        self.devices = [Dev(n) for n in names]


class Pure(unittest.TestCase):
    def test_merge_is_deep_and_none_keeps_default(self):
        a = {"x": 1, "d": {"p": 1, "q": 2}}
        self.assertEqual(rgbctl.merge(a, {"d": {"q": 3}, "y": 2}), {"x": 1, "y": 2, "d": {"p": 1, "q": 3}})
        self.assertEqual(rgbctl.merge(5, None), 5)
        self.assertEqual(rgbctl.merge({"a": 1}, [1]), [1])

    def test_hex_rgb(self):
        self.assertEqual(rgbctl.hex_rgb("#A0D7FF"), (160, 215, 255))
        self.assertEqual(rgbctl.hex_rgb(" #ff102030 "), (16, 32, 48))   # Qt #AARRGGBB

    def test_full_value_keeps_hue_maxes_value(self):
        self.assertEqual(rgbctl.full_value((64, 32, 0)), (255, 128, 0))
        self.assertEqual(rgbctl.full_value((0, 0, 0)), (255, 255, 255))   # black: s=0 -> white

    def test_sample_and_dim(self):
        g = [(0, 0, 0), (100, 200, 50)]
        self.assertEqual(rgbctl.sample(g, 0), (0, 0, 0))
        self.assertEqual(rgbctl.sample(g, 0.5), (50, 100, 25))
        self.assertEqual(rgbctl.sample(g, 2), (100, 200, 50))   # clamped
        self.assertEqual(rgbctl.sample([(1, 2, 3)], 0.7), (1, 2, 3))
        self.assertEqual(rgbctl.dim((100, 200, 51), 0.5), (50, 100, 26))

    def test_devices_numbers_repeated_names(self):
        keys = [(k, s) for k, s, _ in rgbctl.devices({
            "openlinkhub": Client("Hub"),
            "openrgb": Client("RAM", "Board", "RAM")})]
        self.assertEqual(keys, [("RAM #1", "openrgb"), ("Board", "openrgb"), ("RAM #2", "openrgb"), ("Hub", "openlinkhub")])

    def test_palette_wallust_and_winter(self):
        write("kitty/wallust-colors.conf", "color1 #400000\ncolor4 #000040\nforeground #ffffff\n")
        write("quickshell/defaults/winter.json", '{"enabled": false}')
        grad, accent = rgbctl.palette({})
        self.assertEqual(grad, [(255, 0, 0), (0, 0, 255)])
        self.assertEqual(accent, (0, 0, 255))
        write("desktop/winter.json", '{"enabled": true}')
        grad, accent = rgbctl.palette({"winter": {"palette": ["#010203"], "accent": "#0a0b0c"}})
        self.assertEqual((grad, accent), ([(1, 2, 3)], (10, 11, 12)))
        grad, accent = rgbctl.palette({})
        self.assertEqual((grad, accent), ([(160, 215, 255), (255, 255, 255)], (160, 215, 255)))
        os.remove(os.path.join(CFG, "desktop/winter.json"))

    def test_state_roundtrip_and_status(self):
        self.assertFalse(rgbctl.read_state())
        rgbctl.write_state(True)
        self.assertTrue(rgbctl.read_state())
        with open(rgbctl.STATE) as f:
            self.assertEqual(json.load(f), {"on": True})
        rgbctl.write_state(False)
        self.assertFalse(rgbctl.read_state())


if __name__ == "__main__":
    unittest.main(argv=[sys.argv[0], "-q"])
