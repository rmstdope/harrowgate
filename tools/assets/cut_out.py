"""Makes the plain background of a concept image transparent, without a model.

The background is whatever near-white area touches the edge of the picture. White inside the
subject is kept. Usage: cut_out.py <in.png> <out.png>
"""

import sys

import numpy as np
from PIL import Image
from scipy import ndimage

NEAR_WHITE = 236


def cut_out(source: str, target: str) -> None:
    image = np.array(Image.open(source).convert("RGB"))
    near_white = (image >= NEAR_WHITE).all(axis=2)
    labels, _count = ndimage.label(near_white)
    edge = np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]])
    background = np.isin(labels, np.unique(edge[edge > 0]))
    # One pixel more, to take the pale fringe around the subject with it.
    background = ndimage.binary_dilation(background, iterations=1)
    alpha = np.where(background, 0, 255).astype(np.uint8)
    Image.fromarray(np.dstack([image, alpha]), "RGBA").save(target)


if __name__ == "__main__":
    cut_out(sys.argv[1], sys.argv[2])
