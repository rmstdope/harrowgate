"""Tests of the colour matching. Run with: python3 -m unittest discover -s tools/assets

The tests of the whole tool need numpy, pillow and pygltflib and are skipped without them;
tools/check.sh runs them with those libraries.
"""

import io
import pathlib
import tempfile
import unittest

import match_colour

try:
    import numpy as np
    import pygltflib
    from PIL import Image
except ImportError:
    np = None


def counts(levels: dict[int, int]) -> list[int]:
    return [levels.get(level, 0) for level in range(256)]


class BrightnessTable(unittest.TestCase):
    def test_a_texture_as_bright_as_its_picture_is_left_as_it_is(self) -> None:
        same = counts({40: 10, 120: 30, 200: 10})
        table = match_colour.brightness_table(same, same)
        for level in (40, 120, 200):
            self.assertAlmostEqual(table[level], level, places=6)

    def test_a_dark_texture_is_given_the_brightness_of_the_picture(self) -> None:
        texture = counts({5: 50, 10: 50})
        picture = counts({80: 500, 160: 500})
        table = match_colour.brightness_table(texture, picture)
        self.assertAlmostEqual(table[5], 80, places=6)
        self.assertAlmostEqual(table[10], 160, places=6)

    def test_a_level_between_two_used_ones_lies_evenly_between_them(self) -> None:
        table = match_colour.brightness_table(counts({10: 5, 20: 5}), counts({100: 1, 200: 1}))
        self.assertAlmostEqual(table[15], 150, places=6)
        self.assertAlmostEqual(table[12], 120, places=6)

    def test_levels_beyond_the_used_ones_take_the_nearest_used_ones_brightness(self) -> None:
        table = match_colour.brightness_table(counts({10: 5, 20: 5}), counts({100: 1, 200: 1}))
        self.assertEqual(len(table), 256)
        self.assertEqual(table[0], table[10])
        self.assertEqual(table[255], table[20])

    def test_a_level_takes_the_brightness_between_the_pictures_levels(self) -> None:
        # The middle of the texture's order falls midway between the picture's two levels.
        table = match_colour.brightness_table(counts({1: 1, 2: 2, 3: 1}), counts({100: 1, 200: 1}))
        self.assertAlmostEqual(table[2], 150, places=6)

    def test_a_texture_of_one_level_is_given_the_pictures_middle(self) -> None:
        table = match_colour.brightness_table(counts({7: 9}), counts({50: 1, 100: 1, 150: 1}))
        self.assertAlmostEqual(table[7], 100, places=6)

    def test_the_order_of_brightness_is_kept(self) -> None:
        texture = counts({level: 1 + level % 7 for level in range(0, 256, 3)})
        picture = counts({level: 1 + level % 5 for level in range(30, 220)})
        table = match_colour.brightness_table(texture, picture)
        self.assertEqual(table, sorted(table))

    def test_an_empty_picture_or_texture_is_refused(self) -> None:
        with self.assertRaises(SystemExit):
            match_colour.brightness_table(counts({}), counts({5: 1}))
        with self.assertRaises(SystemExit):
            match_colour.brightness_table(counts({5: 1}), counts({}))


def glb_of_a_square(texture: "np.ndarray", path: pathlib.Path) -> None:
    """A mesh of two triangles whose faces use the left half of the given colour picture."""
    places = np.array([[0, 0], [0.5, 0], [0.5, 1], [0, 1]], dtype="<f4")
    points = np.array([[0, 0, 0], [1, 0, 0], [1, 1, 0], [0, 1, 0]], dtype="<f4")
    corners = np.array([0, 1, 2, 0, 2, 3], dtype="<u2")
    picture = io.BytesIO()
    Image.fromarray(texture, "RGBA").save(picture, "PNG")
    parts = [points.tobytes(), places.tobytes(), corners.tobytes(), picture.getvalue()]
    views, data = [], b""
    for part in parts:
        data += b"\0" * (-len(data) % 4)
        views.append(pygltflib.BufferView(buffer=0, byteOffset=len(data), byteLength=len(part)))
        data += part
    scene = pygltflib.GLTF2(
        scene=0,
        scenes=[pygltflib.Scene(nodes=[0])],
        nodes=[pygltflib.Node(mesh=0)],
        meshes=[
            pygltflib.Mesh(
                primitives=[
                    pygltflib.Primitive(
                        attributes=pygltflib.Attributes(POSITION=0, TEXCOORD_0=1), indices=2, material=0
                    )
                ]
            )
        ],
        materials=[
            pygltflib.Material(
                pbrMetallicRoughness=pygltflib.PbrMetallicRoughness(
                    baseColorTexture=pygltflib.TextureInfo(index=0)
                )
            )
        ],
        textures=[pygltflib.Texture(source=0)],
        images=[pygltflib.Image(bufferView=3, mimeType="image/png")],
        accessors=[
            pygltflib.Accessor(bufferView=0, componentType=5126, count=4, type="VEC3", min=[0, 0, 0], max=[1, 1, 0]),
            pygltflib.Accessor(bufferView=1, componentType=5126, count=4, type="VEC2"),
            pygltflib.Accessor(bufferView=2, componentType=5123, count=6, type="SCALAR"),
        ],
        bufferViews=views,
        buffers=[pygltflib.Buffer(byteLength=len(data))],
    )
    scene.set_binary_blob(data)
    scene.save(str(path))


def colour_picture_in(path: pathlib.Path) -> "np.ndarray":
    scene = pygltflib.GLTF2().load(str(path))
    view = scene.bufferViews[scene.images[0].bufferView]
    stored = scene.binary_blob()[view.byteOffset : view.byteOffset + view.byteLength]
    return np.asarray(Image.open(io.BytesIO(stored)).convert("RGBA")).astype(float)


@unittest.skipIf(np is None, "needs numpy, pillow and pygltflib")
class Matching(unittest.TestCase):
    def setUp(self) -> None:
        self.temporary = tempfile.TemporaryDirectory()
        self.folder = pathlib.Path(self.temporary.name)
        # A dark colour picture: reddish, darker to the left, with one black point on the
        # surface. Its right half is used by no face and is brighter filler.
        texture = np.zeros((16, 16, 4), dtype=np.uint8)
        texture[..., 3] = 255
        for column in range(8):
            texture[:, column, :3] = (4 + 2 * column, 2 + column, 2 + column)
        texture[5, 3, :3] = 0
        texture[:, 8:, :3] = (90, 90, 90)
        self.before = texture.astype(float)
        glb_of_a_square(texture, self.folder / "mesh.glb")
        # The concept picture: a subject of two brightnesses on a see-through ground.
        picture = np.zeros((10, 10, 4), dtype=np.uint8)
        picture[:5, :, :] = (100, 100, 100, 255)
        picture[5:8, :, :] = (200, 200, 200, 255)
        Image.fromarray(picture, "RGBA").save(self.folder / "cutout.png")
        match_colour.match(*(str(self.folder / name) for name in ("mesh.glb", "cutout.png", "out.glb")))
        self.after = colour_picture_in(self.folder / "out.glb")
        self.weights = np.array(match_colour.WEIGHTS)

    def tearDown(self) -> None:
        self.temporary.cleanup()

    def test_the_surface_is_given_the_pictures_brightness(self) -> None:
        brightness = self.after[:, :7, :3] @ self.weights
        self.assertGreaterEqual(brightness.min(), 99)
        self.assertLessEqual(brightness.max(), 201)
        self.assertGreater(brightness.max() - brightness.min(), 60, "from dark to light, as pictured")

    def test_the_order_of_brightness_on_the_surface_is_kept(self) -> None:
        row = self.after[0, :7, :3] @ self.weights
        self.assertTrue((np.diff(row) >= 0).all(), row)

    def test_a_point_keeps_its_hue(self) -> None:
        red, green, blue = self.after[0, 1, :3]
        self.assertAlmostEqual(red / green, 6 / 3, delta=0.1)
        self.assertAlmostEqual(green, blue, delta=1)

    def test_a_black_point_on_the_surface_is_lit_too(self) -> None:
        self.assertGreaterEqual(self.after[5, 3, :3].min(), 99)

    def test_what_no_face_uses_is_left_alone_and_not_counted(self) -> None:
        self.assertTrue((self.after[:, 10:] == self.before[:, 10:]).all())

    def test_the_shape_of_the_mesh_is_not_touched(self) -> None:
        first = pygltflib.GLTF2().load(str(self.folder / "mesh.glb"))
        second = pygltflib.GLTF2().load(str(self.folder / "out.glb"))
        for index in range(3):
            one, two = first.bufferViews[index], second.bufferViews[index]
            self.assertEqual(
                first.binary_blob()[one.byteOffset : one.byteOffset + one.byteLength],
                second.binary_blob()[two.byteOffset : two.byteOffset + two.byteLength],
            )

    def test_a_colour_pushed_past_full_is_paled_and_not_cut_off(self) -> None:
        texture = np.zeros((4, 4, 4))
        texture[..., :3] = (20, 2, 2)
        texture[0, 0, :3] = (2, 2, 2)
        used = np.ones((4, 4), dtype=bool)
        subject = np.array([[200.0, 200.0, 200.0]] * 4)
        changed = match_colour.matched(texture, used, subject)
        red, green, blue = changed[1, 1, :3]
        self.assertLessEqual(red, 255)
        self.assertGreater(green, 20, "paled towards grey, so the brightness holds")
        self.assertAlmostEqual(changed[1, 1, :3] @ self.weights, 200, delta=1)

    def test_a_mesh_without_a_colour_picture_is_refused(self) -> None:
        scene = pygltflib.GLTF2().load(str(self.folder / "mesh.glb"))
        scene.materials[0].pbrMetallicRoughness.baseColorTexture = None
        scene.save(str(self.folder / "plain.glb"))
        with self.assertRaises(SystemExit):
            match_colour.match(*(str(self.folder / name) for name in ("plain.glb", "cutout.png", "out2.glb")))


if __name__ == "__main__":
    unittest.main()
