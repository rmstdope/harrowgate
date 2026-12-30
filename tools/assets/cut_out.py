"""Makes the plain background of a concept image transparent, without a model.

The background is whatever near-white area touches the edge of the picture, together with the
pale grey that runs on from it: the image model often lays a soft shadow on the ground, and the
mesh model would build a slab from it. White or grey inside the subject is kept.
Usage: cut_out.py <in.png> <out.png>
"""

import sys

NEAR_WHITE = 236
# A ground shadow is pale and has no colour of its own: its darkest part of red, green and blue
# is at least PALE, and the three lie within COLOURLESS of each other.
PALE = 180
COLOURLESS = 14


def background_of(image):
    """Which points of a picture, given as rows of red, green and blue, are its background."""
    import numpy as np
    from scipy import ndimage

    darkest = image.min(axis=2).astype(int)
    lightest = image.max(axis=2).astype(int)
    plain = (darkest >= NEAR_WHITE) | ((darkest >= PALE) & (lightest - darkest <= COLOURLESS))
    labels, _count = ndimage.label(plain)
    # Only what a near-white point of the edge belongs to: a pale subject that touches the
    # edge is not background.
    white_edge = np.zeros(plain.shape, bool)
    white_edge[0], white_edge[-1], white_edge[:, 0], white_edge[:, -1] = True, True, True, True
    white_edge &= darkest >= NEAR_WHITE
    background = np.isin(labels, np.unique(labels[white_edge]))
    # One pixel more, to take the pale fringe around the subject with it.
    return ndimage.binary_dilation(background, iterations=1)


def cut_out(source: str, target: str) -> None:
    import numpy as np
    from PIL import Image

    image = np.array(Image.open(source).convert("RGB"))
    alpha = np.where(background_of(image), 0, 255).astype(np.uint8)
    Image.fromarray(np.dstack([image, alpha]), "RGBA").save(target)


if __name__ == "__main__":
    cut_out(sys.argv[1], sys.argv[2])
