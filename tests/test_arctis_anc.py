"""Unit tests for the arctis-anc helper. Run: python3 -m unittest discover tests"""
import importlib.machinery
import importlib.util
import pathlib
import unittest

HELPER = pathlib.Path(__file__).resolve().parent.parent / "arctis-anc"
loader = importlib.machinery.SourceFileLoader("arctis_anc", str(HELPER))
spec = importlib.util.spec_from_loader("arctis_anc", loader)
anc = importlib.util.module_from_spec(spec)
loader.exec_module(anc)


def reply(battery=8, level=8, mode=2, power=8):
    buf = bytearray(64)
    buf[0], buf[1] = 0x06, 0xB0
    buf[6], buf[8], buf[10], buf[15] = battery, level, mode, power
    return bytes(buf)


class ParseStatus(unittest.TestCase):
    def test_on_with_anc(self):
        self.assertEqual(anc.parse_status(reply()),
                         {"present": True, "on": True, "mode": "anc", "level": 8, "battery": 100})

    def test_transparency_half_battery(self):
        st = anc.parse_status(reply(battery=4, level=3, mode=1))
        self.assertEqual((st["mode"], st["level"], st["battery"]), ("transparency", 3, 50))

    def test_headset_off(self):
        self.assertFalse(anc.parse_status(reply(power=1))["on"])

    def test_on_cable_counts_as_on(self):
        self.assertTrue(anc.parse_status(reply(power=2))["on"])

    def test_no_reply(self):
        self.assertEqual(anc.parse_status(None), {"present": True, "on": False})

    def test_wrong_report(self):
        self.assertFalse(anc.parse_status(b"\x07\xbd\x02" + bytes(61))["on"])

    def test_out_of_range_values(self):
        st = anc.parse_status(reply(battery=200, level=0, mode=9))
        self.assertEqual((st["mode"], st["level"], st["battery"]), ("unknown", None, None))


class Helpers(unittest.TestCase):
    def test_cycle_order(self):
        self.assertEqual(anc.next_mode("off"), "transparency")
        self.assertEqual(anc.next_mode("transparency"), "anc")
        self.assertEqual(anc.next_mode("anc"), "off")
        self.assertEqual(anc.next_mode("unknown"), "transparency")

    def test_levels_clamp(self):
        self.assertEqual(anc.target_level(10, "up"), 10)
        self.assertEqual(anc.target_level(1, "down"), 1)
        self.assertEqual(anc.target_level(5, "7"), 7)
        self.assertEqual(anc.target_level(5, "42"), 10)
        self.assertEqual(anc.target_level(None, "up"), 6)
        with self.assertRaises(ValueError):
            anc.target_level(5, "loud")

    def test_hid_ids(self):
        self.assertEqual(anc.hid_ids("0003:1038:12E0.001C"), ("1038", "12e0"))
        self.assertIsNone(anc.hid_ids("garbage"))


if __name__ == "__main__":
    unittest.main()
