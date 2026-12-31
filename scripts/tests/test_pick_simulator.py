"""The simulator that CI tests on is a normal iPhone on a released iOS."""
import importlib.util
import pathlib
import unittest

path = pathlib.Path(__file__).parents[2] / ".github/scripts/pick-simulator.py"
spec = importlib.util.spec_from_file_location("pick_simulator", path)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

BASE = "com.apple.CoreSimulator.SimRuntime."


def device(name, available=True):
    return {"udid": name, "name": name, "isAvailable": available}


class Pick(unittest.TestCase):
    def test_newest_plain_runtime(self):
        self.assertEqual(module.pick({
            BASE + "iOS-9-3": [device("iPhone old")],
            BASE + "iOS-27-1": [device("iPhone 27.1")],
            BASE + "iOS-27-2": [device("iPad"), device("iPhone gone", False), device("iPhone 27.2")],
            BASE + "iOS-27-2-iPhone19-4": [device("iPhone Duo")],
            BASE + "watchOS-28-0": [device("iPhone on a watch")],
        }), ("iPhone 27.2", "iPhone 27.2", BASE + "iOS-27-2"))

    def test_nothing_to_pick(self):
        self.assertIsNone(module.pick({BASE + "iOS-27-2-iPhone19-4": [device("iPhone Duo")]}))


if __name__ == "__main__":
    unittest.main()
