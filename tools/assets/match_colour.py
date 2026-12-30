"""Gives a generated mesh's colour the brightness of the picture it was made from.

The mesh model paints some subjects many times too dark, with the detail kept. Here the
brightness of the mesh's surface is moved, in order, onto the brightness of the concept
picture's subject: the darkest tenth of the surface gets the brightness of the darkest tenth of
the picture, and so on. A point keeps its hue: its three colours are scaled alike, unless that
would take one past full, and then it is paled just enough.

Only the part of the colour picture that the mesh's faces use is read and changed.

Usage: uv run --with numpy --with pillow --with pygltflib python match_colour.py
           <mesh.glb> <cutout.png> <out.glb>
"""

import io
import sys

LEVELS = 256
# How bright a colour is to the eye, by its red, green and blue.
WEIGHTS = (0.2126, 0.7152, 0.0722)
# glTF's numbers for the kinds of whole numbers a list of corners can be stored as.
WHOLE_NUMBERS = {5121: "u1", 5123: "<u2", 5125: "<u4"}
FLOAT = 5126


def brightness_table(texture: list[int], picture: list[int]) -> list[float]:
    """For each brightness level of the texture, the brightness it is given.

    Both arguments say how many points there are of each level. A level the texture uses is
    given the brightness found at the same place in the picture's order as the level's middle
    has in the texture's. A level it does not use lies evenly between its neighbours that are
    used, so that brightness between two levels can be read off the table.
    """
    if sum(texture) == 0 or sum(picture) == 0:
        sys.exit("There is no colour to match: the picture or the mesh's surface is empty.")
    # The picture's order: the share of its points that lie below the middle of each level.
    total = sum(picture)
    below = 0
    order: list[tuple[float, float]] = []
    for level, count in enumerate(picture):
        if count:
            order.append(((below + count / 2) / total, float(level)))
            below += count

    def at(share: float) -> float:
        if share <= order[0][0]:
            return order[0][1]
        for (low, dark), (high, light) in zip(order, order[1:]):
            if share <= high:
                return dark + (light - dark) * (share - low) / (high - low)
        return order[-1][1]

    total = sum(texture)
    below = 0
    given: dict[int, float] = {}
    for level, count in enumerate(texture):
        if count:
            given[level] = at((below + count / 2) / total)
            below += count
    used = sorted(given)
    table: list[float] = []
    for level in range(LEVELS):
        if level <= used[0]:
            table.append(given[used[0]])
        elif level >= used[-1]:
            table.append(given[used[-1]])
        else:
            low = max(one for one in used if one <= level)
            high = min(one for one in used if one >= level)
            part = 0.0 if high == low else (level - low) / (high - low)
            table.append(given[low] + (given[high] - given[low]) * part)
    return table


def numbers(scene, data: bytes, index: int):
    """The numbers of one of the file's lists, as rows."""
    import numpy as np

    accessor = scene.accessors[index]
    view = scene.bufferViews[accessor.bufferView]
    width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[accessor.type]
    if accessor.componentType == FLOAT:
        kind = np.dtype("<f4")
    elif accessor.componentType in WHOLE_NUMBERS:
        kind = np.dtype(WHOLE_NUMBERS[accessor.componentType])
    else:
        sys.exit("The mesh stores its numbers in a way this does not read.")
    start = (view.byteOffset or 0) + (accessor.byteOffset or 0)
    step = view.byteStride or kind.itemsize * width
    rows = np.ndarray((accessor.count, width), kind, data, start, (step, kind.itemsize))
    return np.array(rows)


def surfaces(scene, data: bytes, sizes: dict[int, tuple[int, int]]) -> dict:
    """For each colour picture in the file, which of its points the mesh's faces use."""
    import numpy as np
    from PIL import Image, ImageDraw

    masks: dict = {}
    for mesh in scene.meshes:
        for part in mesh.primitives:
            material = None if part.material is None else scene.materials[part.material]
            colour = material and material.pbrMetallicRoughness.baseColorTexture
            if colour is None or part.attributes.TEXCOORD_0 is None:
                continue
            image = scene.textures[colour.index].source
            if image not in sizes:
                continue
            width, height = sizes[image]
            places = numbers(scene, data, part.attributes.TEXCOORD_0) * (width, height)
            corners = (
                np.arange(len(places)) if part.indices is None else numbers(scene, data, part.indices).ravel()
            )
            mask = masks.setdefault(image, Image.new("L", (width, height), 0))
            draw = ImageDraw.Draw(mask)
            for face in places[corners[: len(corners) // 3 * 3]].reshape(-1, 6):
                draw.polygon(face.tolist(), fill=255, outline=255)
    return {image: np.asarray(mask) > 0 for image, mask in masks.items()}


def matched(texture, used, subject):
    """The texture with the brightness of its used points moved onto the subject's."""
    import numpy as np

    weights = np.array(WEIGHTS)
    colours = texture[used][:, :3]
    brightness = colours @ weights
    table = brightness_table(
        np.bincount(np.rint(brightness).astype(int), minlength=LEVELS).tolist(),
        np.bincount(np.rint(subject @ weights).astype(int), minlength=LEVELS).tolist(),
    )
    # Brightness between two levels is read between them, so points keep their order.
    wanted = np.interp(brightness, np.arange(LEVELS), table)
    # A point with no colour of its own becomes grey; the others are scaled.
    grey = np.repeat(wanted[:, None], 3, axis=1)
    scaled = np.where(brightness[:, None] >= 0.5, colours * (wanted / np.maximum(brightness, 0.5))[:, None], grey)
    # A colour pushed past full is paled towards grey of the same brightness until it fits.
    top = scaled.max(axis=1)
    keep = np.where(top > 255, (255 - wanted) / np.maximum(top - wanted, 1e-9), 1.0)
    changed = texture.copy()
    changed[used, :3] = np.clip(grey + (scaled - grey) * keep[:, None], 0, 255)
    return changed


def match(mesh: str, picture: str, target: str) -> None:
    import numpy as np
    from PIL import Image
    from pygltflib import GLTF2

    scene = GLTF2().load(mesh)
    data = bytearray(scene.binary_blob())
    seen = np.asarray(Image.open(picture).convert("RGBA")).astype(np.float64)
    subject = seen[seen[..., 3] > 0][:, :3]
    textures: dict = {}
    for index, image in enumerate(scene.images):
        if image.bufferView is not None:
            view = scene.bufferViews[image.bufferView]
            start = view.byteOffset or 0
            stored = Image.open(io.BytesIO(bytes(data[start : start + view.byteLength])))
            textures[index] = np.asarray(stored.convert("RGBA")).astype(np.float64)
    sizes = {index: (texture.shape[1], texture.shape[0]) for index, texture in textures.items()}
    masks = surfaces(scene, bytes(data), sizes)
    if not masks:
        sys.exit("The mesh has no colour picture inside it that its faces use.")
    for index, used in masks.items():
        changed = matched(textures[index], used, subject)
        written = io.BytesIO()
        Image.fromarray(np.rint(changed).astype(np.uint8), "RGBA").save(written, "PNG")
        # The new picture is added to the file's data; the library drops the old one on saving.
        view = scene.bufferViews[scene.images[index].bufferView]
        data += b"\0" * (-len(data) % 4)
        view.byteOffset = len(data)
        view.byteLength = len(written.getvalue())
        data += written.getvalue()
        scene.images[index].mimeType = "image/png"
        middle = [np.median(part[:, :3], axis=0).round().tolist() for part in (textures[index][used], changed[used])]
        print("COLOUR surface %.0f%% of the picture, median before %s after %s" % (used.mean() * 100, *middle))
    print("COLOUR the concept picture's median %s" % np.median(subject, axis=0).round().tolist())
    data += b"\0" * (-len(data) % 4)
    scene.buffers[0].byteLength = len(data)
    scene.set_binary_blob(bytes(data))
    scene.save(target)


if __name__ == "__main__":
    match(sys.argv[1], sys.argv[2], sys.argv[3])
