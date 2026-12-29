"""Renders a contact sheet of a GLB from four sides, for review without opening Blender.

Usage: blender --background --python render_views.py -- <in.glb> <out.png>
"""

import math
import sys

import bpy
from mathutils import Vector

VIEWS = [("front", 0.0), ("left", 90.0), ("back", 180.0), ("three-quarter", 35.0)]
TILE = 512


def main() -> None:
    source, target = sys.argv[sys.argv.index("--") + 1 :][:2]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=source)
    meshes = [item for item in bpy.context.scene.objects if item.type == "MESH"]
    corners = [item.matrix_world @ Vector(corner) for item in meshes for corner in item.bound_box]
    low = Vector([min(corner[axis] for corner in corners) for axis in range(3)])
    high = Vector([max(corner[axis] for corner in corners) for axis in range(3)])
    centre = (low + high) / 2.0
    size = max(high - low)
    print("BOUNDS", [round(value, 3) for value in (high - low)])
    print("COUNTS", sum(len(item.data.vertices) for item in meshes),
          sum(len(item.data.polygons) for item in meshes))

    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "TEXTURE"
    scene.render.resolution_x = TILE
    scene.render.resolution_y = TILE
    scene.render.film_transparent = False
    scene.world = bpy.data.worlds.new("world")
    scene.world.color = (0.8, 0.8, 0.8)

    camera_data = bpy.data.cameras.new("camera")
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = size * 1.15
    camera = bpy.data.objects.new("camera", camera_data)
    scene.collection.objects.link(camera)
    scene.camera = camera

    tiles = []
    for name, degrees in VIEWS:
        angle = math.radians(degrees)
        # The GLB's front faces -Y once imported, so the front view looks along +Y.
        offset = Vector((math.sin(angle), -math.cos(angle), 0.0)) * size * 3.0
        camera.location = centre + offset
        direction = centre - camera.location
        camera.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = "%s.%s.png" % (target, name)
        bpy.ops.render.render(write_still=True)
        tiles.append(bpy.data.images.load(scene.render.filepath))

    sheet = bpy.data.images.new("sheet", TILE * len(tiles), TILE)
    pixels = [0.0] * (TILE * len(tiles) * TILE * 4)
    for index, tile in enumerate(tiles):
        source_pixels = list(tile.pixels)
        for row in range(TILE):
            start = (row * TILE * len(tiles) + index * TILE) * 4
            pixels[start : start + TILE * 4] = source_pixels[row * TILE * 4 : (row + 1) * TILE * 4]
    sheet.pixels = pixels
    sheet.filepath_raw = target
    sheet.file_format = "PNG"
    sheet.save()


if __name__ == "__main__":
    main()
