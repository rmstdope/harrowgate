"""Gives a generated mesh's colour the brightness of the picture it was made from.

The mesh model paints some subjects many times too dark, with the detail kept. Here each level
of brightness in the mesh's colour picture is moved to the brightness the same share of the
concept picture's subject has. A texel keeps its own hue: its three colours are scaled alike.

Usage: uv run --with numpy --with pillow --with pygltflib python match_colour.py
           <mesh.glb> <cutout.png> <out.glb>
"""

import io
import sys

LEVELS = 256
# How bright a colour is to the eye, by its red, green and blue.
WEIGHTS = (0.2126, 0.7152, 0.0722)


def brightness_table(texture: list[int], picture: list[int]) -> list[float]:
    """For each brightness level of the texture, the brightness it is given.

    Both arguments say how many points there are of each level. A level is given the brightness
    found at the same place in the picture's order as the level's middle has in the texture's.
    """
    if sum(texture) == 0 or sum(picture) == 0:
        sys.exit("There is no colour to match: the picture or the mesh's texture is empty.")
    total = sum(picture)
    # The picture's levels in order, as (share of the points below or at the level, level).
    below = 0
    shares: list[tuple[float, int]] = []
    for level, count in enumerate(picture):
        if count:
            below += count
            shares.append((below / total, level))

    def at(share: float) -> float:
        for reached, level in shares:
            if share <= reached:
                return float(level)
        return float(shares[-1][1])

    table: list[float] = []
    total = sum(texture)
    below = 0
    last = at(0.0)
    for count in texture:
        if count:
            last = at((below + count / 2) / total)
            below += count
        table.append(last)
    # Levels below the first one used take that one's brightness.
    first = next(level for level, count in enumerate(texture) if count)
    return [table[first]] * first + table[first:]


def match(mesh: str, picture: str, target: str) -> None:
    import numpy as np
    from PIL import Image
    from pygltflib import GLTF2

    scene = GLTF2().load(mesh)
    data = bytearray(scene.binary_blob())
    colour = scene.materials[0].pbrMetallicRoughness.baseColorTexture
    image = scene.images[scene.textures[colour.index].source]
    view = scene.bufferViews[image.bufferView]
    stored = bytes(data[view.byteOffset : view.byteOffset + view.byteLength])
    texture = np.asarray(Image.open(io.BytesIO(stored)).convert("RGB")).astype(np.float64)
    seen = np.asarray(Image.open(picture).convert("RGBA")).astype(np.float64)
    subject = seen[seen[..., 3] > 0][:, :3]
    # Texels no face uses are black and are left out and left alone.
    used = texture.sum(axis=2) > 0
    weights = np.array(WEIGHTS)
    brightness = texture[used] @ weights
    levels = np.clip(np.rint(brightness), 0, LEVELS - 1).astype(int)
    table = np.array(
        brightness_table(
            np.bincount(levels, minlength=LEVELS).tolist(),
            np.bincount(np.rint(subject @ weights).astype(int), minlength=LEVELS).tolist(),
        )
    )
    scale = table[levels] / np.maximum(brightness, 1.0)
    changed = texture.copy()
    changed[used] = np.clip(texture[used] * scale[:, None], 0, 255)
    written = io.BytesIO()
    Image.fromarray(np.rint(changed).astype(np.uint8)).save(written, "PNG")
    # The new picture goes at the end of the file's data; the old one is left unused.
    data += b"\0" * (-len(data) % 4)
    view.byteOffset = len(data)
    view.byteLength = len(written.getvalue())
    data += written.getvalue()
    data += b"\0" * (-len(data) % 4)
    scene.buffers[0].byteLength = len(data)
    scene.set_binary_blob(bytes(data))
    image.mimeType = "image/png"
    scene.save(target)
    print(
        "COLOUR median before %s after %s picture %s"
        % tuple(np.median(part, axis=0).round().tolist() for part in (texture[used], changed[used], subject))
    )


if __name__ == "__main__":
    match(sys.argv[1], sys.argv[2], sys.argv[3])
