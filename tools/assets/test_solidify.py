"""Tests of the solid step. Run with: python3 -m unittest discover -s tools/assets

They need numpy, scipy, trimesh and scikit-image and are skipped without them; tools/check.sh
runs them with those libraries.
"""

import unittest

try:
    import numpy as np
    from scipy import ndimage

    import solidify
except ImportError:
    solidify = None

PADDING = 6


def empty() -> "np.ndarray":
    return np.zeros((40, 40, 40), dtype=bool)


def box_open_underneath() -> "np.ndarray":
    """The shell of a box that stands on the ground and has no underside. Y is up."""
    grid = empty()
    grid[10:30, PADDING:20, 10:30] = True
    grid[11:29, PADDING:19, 11:29] = False
    return grid


def table() -> "np.ndarray":
    """A filled top on four filled legs that stand apart."""
    grid = empty()
    for x in (8, 28):
        for z in (8, 28):
            grid[x : x + 4, PADDING:20, z : z + 4] = True
    grid[8:32, 20:23, 8:32] = True
    return grid


@unittest.skipIf(solidify is None, "needs numpy, scipy, trimesh and scikit-image")
class Enclosed(unittest.TestCase):
    def test_a_box_with_no_underside_is_filled(self) -> None:
        open_box = box_open_underneath()
        self.assertEqual(ndimage.binary_fill_holes(open_box).sum(), open_box.sum())

        solid = solidify.enclosed(open_box, PADDING, 1)

        self.assertEqual(solid.sum(), 20 * 14 * 20)

    def test_nothing_is_left_below_the_ground(self) -> None:
        solid = solidify.enclosed(box_open_underneath(), PADDING, 2)

        self.assertFalse(solid[:, :PADDING, :].any())

    def test_the_space_under_a_table_stays_open(self) -> None:
        solid = solidify.enclosed(table(), PADDING, 2)

        # Where a leg meets the top the closing rounds the corner; the legs' feet are untouched.
        self.assertTrue(np.array_equal(solid[:, PADDING:16, :], table()[:, PADDING:16, :]))


if __name__ == "__main__":
    unittest.main()
