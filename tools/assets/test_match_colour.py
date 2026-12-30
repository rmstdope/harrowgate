"""Tests of the brightness table. Run with: python3 -m unittest discover -s tools/assets"""

import unittest

import match_colour


def counts(levels: dict[int, int]) -> list[int]:
    return [levels.get(level, 0) for level in range(256)]


class BrightnessTable(unittest.TestCase):
    def test_a_texture_as_bright_as_its_picture_is_left_as_it_is(self) -> None:
        same = counts({40: 10, 120: 30, 200: 10})
        table = match_colour.brightness_table(same, same)
        for level in (40, 120, 200):
            self.assertAlmostEqual(table[level], level, delta=1.0)

    def test_a_dark_texture_is_given_the_brightness_of_the_picture(self) -> None:
        texture = counts({5: 50, 10: 50})
        picture = counts({80: 500, 160: 500})
        table = match_colour.brightness_table(texture, picture)
        self.assertAlmostEqual(table[5], 80, delta=1.0)
        self.assertAlmostEqual(table[10], 160, delta=1.0)

    def test_the_order_of_brightness_is_kept(self) -> None:
        texture = counts({level: 1 + level % 7 for level in range(0, 256, 3)})
        picture = counts({level: 1 + level % 5 for level in range(30, 220)})
        table = match_colour.brightness_table(texture, picture)
        used = [table[level] for level in range(0, 256, 3)]
        self.assertEqual(used, sorted(used))

    def test_a_level_the_texture_does_not_use_takes_its_neighbours_brightness(self) -> None:
        table = match_colour.brightness_table(counts({10: 5, 20: 5}), counts({100: 1, 200: 1}))
        self.assertEqual(len(table), 256)
        self.assertLessEqual(table[10], table[15])
        self.assertLessEqual(table[15], table[20])

    def test_an_empty_picture_or_texture_is_refused(self) -> None:
        with self.assertRaises(SystemExit):
            match_colour.brightness_table(counts({}), counts({5: 1}))
        with self.assertRaises(SystemExit):
            match_colour.brightness_table(counts({5: 1}), counts({}))


if __name__ == "__main__":
    unittest.main()
