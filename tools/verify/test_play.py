import unittest

import play


class Steps(unittest.TestCase):
    def test_a_key_held_for_a_time_goes_down_waits_and_comes_up(self):
        self.assertEqual(
            play.parse_step("key w 1.5"),
            [("key", "w", True), ("wait", 1.5), ("key", "w", False)],
        )

    def test_a_key_goes_down_and_comes_up_on_its_own(self):
        self.assertEqual(play.parse_step("key d down"), [("key", "d", True)])
        self.assertEqual(play.parse_step("key d up"), [("key", "d", False)])

    def test_the_mouse_and_gamepad_go_to_the_game(self):
        cases = {
            "mouse 440 190": {"do": "mouse_move", "x": 440.0, "y": 190.0},
            "click left down": {"do": "mouse_button", "name": "left", "down": True},
            "stick right 0 -1": {"do": "stick", "side": "right", "x": 0.0, "y": -1.0},
            "trigger right 1": {"do": "trigger", "side": "right", "value": 1.0},
            "button x up": {"do": "button", "name": "x", "down": False},
            "size 800 600": {"do": "size", "w": 800.0, "h": 600.0},
        }
        for step, command in cases.items():
            self.assertEqual(play.parse_step(step), [("send", command)], step)

    def test_a_click_held_for_a_time_is_let_go(self):
        down = {"do": "mouse_button", "name": "left", "down": True}
        self.assertEqual(
            play.parse_step("click left 2"),
            [("send", down), ("wait", 2.0), ("send", dict(down, down=False))],
        )

    def test_pictures_are_named_into_the_evidence_folder(self):
        self.assertEqual(play.parse_step("shot near"), [("shot", "near", {"do": "shot"})])
        self.assertEqual(
            play.parse_step("burst swing 5 0.05"),
            [("shot", "swing", {"do": "burst", "count": 5.0, "every": 0.05})],
        )

    def test_handover_also_lets_go_of_the_keys(self):
        self.assertEqual(play.parse_step("handover"), [("handover",)])

    def test_a_modifier_is_refused_since_it_could_not_be_pressed(self):
        for name in ["shift", "alt", "ctrl"]:
            with self.assertRaises(ValueError, msg=name):
                play.parse_step("key %s down" % name)

    def test_a_long_burst_is_waited_for(self):
        self.assertEqual(play.patience({"do": "shot"}), play.PATIENCE)
        burst = {"do": "burst", "count": 40.0, "every": 1.0}
        self.assertGreaterEqual(play.patience(burst), play.PATIENCE + 40)

    def test_a_step_it_cannot_read_is_refused(self):
        for step in ["", "dance", "key f13 down", "key w", "mouse 1", "shot a/b", "shot ..",
                     "wait soon", "click left sideways"]:
            with self.assertRaises(ValueError, msg=step):
                play.parse_step(step)


# What lsappinfo wrote for the app in front, on 2026-12-30.
FRONT = """[ NULL ] ASN:0x0-0x775775: (in front)
    bundleID=[ NULL ]
    bundle path="/Applications/Google Chrome.app"
    executable path=[ NULL ]
    pid = 66766 !cgsConnection !signalled type=[ NULL ]
"""


class FrontApp(unittest.TestCase):
    def test_its_pid_and_bundle_are_read(self):
        self.assertEqual(play.front_app(FRONT), (66766, "/Applications/Google Chrome.app"))

    def test_an_app_without_them_is_no_app(self):
        self.assertEqual(play.front_app("    bundle path=[ NULL ]\n"), (None, None))


if __name__ == "__main__":
    unittest.main()
