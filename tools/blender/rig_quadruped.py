# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Henrik Kurelid. See LICENSE in this folder.
"""Rigs a cleaned four-legged mesh: finds the joints from the mesh's shape, builds a skeleton,
skins the mesh with automatic weights, renders stress poses, and keys one scripted walk cycle.

An experiment of the pipeline proving (docs/prototypes/asset-pipeline-proving.md, step 7), made
in the manner of the humanoid rig, which is in Content Studio. The studio does not run this.

The mesh must be cleaned as Content Studio cleans one: one closed surface, facing -Y, standing on the ground on
four separate legs. The creature's left is +X, its head is at -Y and its tail at +Y.

Usage: blender --background --python-exit-code 1 --python rig_quadruped.py --
           <clean.glb> <rigged.glb> <poses.png> [<walk.png>]
"""

import math
import os
import random
import statistics
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sheet  # noqa: E402

# Horizontal slices from the ground to the top of the back.
SLICES = 80
# Surface points are this far apart, and two points this far apart are of one limb, both as
# shares of the creature's larger measure.
SAMPLE_SHARE = 0.004
CELL_SHARE = 0.011
# The slice the paws are found in, as a share of the height.
PAW_HEIGHT = 0.04
# A leg has become the body when its slice is longer than this share of the body's length.
LEG_LENGTH_LIMIT = 0.3
# Where the joints sit on a leg, as shares of the height at which it joins the body.
KNEE = 0.9
ANKLE = 0.4
# How far up the body, above where the leg joins it, the hip or shoulder joint sits.
HIP_RISE = 0.45
# The tail begins where the rump is narrower than this share of its width at the hips.
TAIL_WIDTH = 0.4
ENDS = ["Front", "Back"]
SIDES = [("Left", 1.0), ("Right", -1.0)]
WALK = "Walk_Loop"
WALK_FRAMES = 24
# When each leg starts its swing in the walk, as a share of the cycle: hind, then the front of
# the same side, then the other side.
WALK_PHASE = {"BackLeft": 0.0, "FrontLeft": 0.25, "BackRight": 0.5, "FrontRight": 0.75}


def all_legs(part: str, axis: str, front: float, back: float) -> list[tuple[str, str, float]]:
    return [
        (end + side + part, axis, front if end == "Front" else back)
        for end in ENDS
        for side, _sign in SIDES
    ]


# The stress poses: bone, world axis and degrees. About X, a negative turn swings a leg forward.
POSES = [
    ("rest", []),
    ("one leg", [("FrontLeftUpperLeg", "X", -45.0), ("FrontLeftLowerLeg", "X", 50.0)]),
    (
        "trot",
        [
            ("FrontLeftUpperLeg", "X", -35.0),
            ("BackRightUpperLeg", "X", -35.0),
            ("FrontRightUpperLeg", "X", 30.0),
            ("BackLeftUpperLeg", "X", 30.0),
        ],
    ),
    ("gather", all_legs("UpperLeg", "X", 35.0, -35.0)),
    ("stretch", all_legs("UpperLeg", "X", -45.0, 45.0)),
    ("knees", all_legs("LowerLeg", "X", 60.0, 60.0) + all_legs("Foot", "X", -40.0, -40.0)),
    (
        "spread",
        [
            ("FrontLeftUpperLeg", "Y", -30.0),
            ("FrontRightUpperLeg", "Y", 30.0),
            ("BackLeftUpperLeg", "Y", -30.0),
            ("BackRightUpperLeg", "Y", 30.0),
        ],
    ),
    (
        "bend, look and wag",
        [
            ("Spine", "Z", 20.0),
            ("Chest", "Z", 20.0),
            ("Neck", "X", 25.0),
            ("Head", "Z", 35.0),
            ("Tail1", "Z", -40.0),
            ("Tail2", "X", -40.0),
        ],
    ),
]


def centre_of(points: list[Vector]) -> Vector:
    low = Vector([min(point[axis] for point in points) for axis in range(3)])
    high = Vector([max(point[axis] for point in points) for axis in range(3)])
    return (low + high) / 2.0


def extent(points: list[Vector], axis: int) -> float:
    return max(point[axis] for point in points) - min(point[axis] for point in points)


def flat_distance(a: Vector, b: Vector) -> float:
    return math.hypot(a.x - b.x, a.y - b.y)


def islands(points: list[Vector], cell: float) -> list[list[Vector]]:
    """The points of one slice as groups that do not touch each other, seen from above."""
    cells: dict[tuple[int, int], list[Vector]] = {}
    for point in points:
        cells.setdefault((math.floor(point.x / cell), math.floor(point.y / cell)), []).append(point)
    seen: set[tuple[int, int]] = set()
    groups: list[list[Vector]] = []
    for start in cells:
        if start in seen:
            continue
        seen.add(start)
        stack = [start]
        group: list[Vector] = []
        while stack:
            column, row = stack.pop()
            group += cells[(column, row)]
            for beside in [(column + i, row + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]:
                if beside in cells and beside not in seen:
                    seen.add(beside)
                    stack.append(beside)
        groups.append(group)
    return groups


class Shape:
    """The mesh as horizontal slices, each a list of islands."""

    def __init__(self, points: list[Vector]) -> None:
        self.points = points
        self.height = max(point.z for point in points)
        self.front = min(point.y for point in points)
        self.back = max(point.y for point in points)
        self.length = self.back - self.front
        self.size = max(self.height, self.length)
        self.step = self.height / SLICES
        rows: list[list[Vector]] = [[] for _ in range(SLICES + 1)]
        for point in points:
            rows[max(0, min(int(point.z / self.step), SLICES))].append(point)
        self.slices = [islands(row, self.size * CELL_SHARE) for row in rows]

    def across(self, y: float, above: float) -> list[Vector]:
        """The points of the body's cross-section at y, higher than [param above]."""
        near = self.length * 0.02
        return [point for point in self.points if abs(point.y - y) < near and point.z > above]


class Leg:
    """One leg followed up from its paw: the middle of each slice until it joins the body."""

    def __init__(self, shape: Shape, paw: list[Vector], index: int, side: float) -> None:
        self.paw = paw
        self.middles: list[Vector] = [centre_of(paw)]
        self.back = max(point.y for point in paw)
        self.depth = extent(paw, 1)
        counts = [len(paw)]
        for row in shape.slices[index + 1 :]:
            if not row:
                break
            island = min(row, key=lambda group: flat_distance(centre_of(group), self.middles[-1]))
            middle = centre_of(island)
            joined = (
                flat_distance(middle, self.middles[-1]) > shape.size * 0.08
                or extent(island, 1) > shape.length * LEG_LENGTH_LIMIT
                or min(point.x * side for point in island) < -shape.size * 0.02
                or len(island) > 3.0 * statistics.median(counts)
            )
            if joined:
                break
            self.middles.append(middle)
            counts.append(len(island))
            self.back = max(self.back, max(point.y for point in island))
            self.depth = extent(island, 1)
        self.top = self.middles[-1]

    def at(self, share: float) -> Vector:
        """The middle of the leg at a share of the height at which it joins the body."""
        z = self.top.z * share
        return min(self.middles, key=lambda middle: abs(middle.z - z)).copy()


def sample_surface(body: bpy.types.Object) -> list[Vector]:
    """Points spread evenly over the surface, close enough together to slice it."""
    chooser = random.Random(1)
    vertices = body.data.vertices
    body.data.calc_loop_triangles()
    points = [vertex.co.copy() for vertex in vertices]
    size = max(
        max(point.z for point in points),
        max(point.y for point in points) - min(point.y for point in points),
    )
    spacing = size * SAMPLE_SHARE
    for triangle in body.data.loop_triangles:
        a, b, c = [vertices[index].co for index in triangle.vertices]
        for _ in range(int(triangle.area / (spacing * spacing)) + 1):
            u = chooser.random()
            v = chooser.random()
            if u + v > 1.0:
                u, v = 1.0 - u, 1.0 - v
            points.append(a + (b - a) * u + (c - a) * v)
    return points


def find_legs(shape: Shape) -> dict[str, Leg]:
    index = max(int(PAW_HEIGHT * SLICES), 1)
    paws = sorted(shape.slices[index], key=len, reverse=True)
    paws = [paw for paw in paws if len(paw) > len(paws[0]) * 0.2]
    print("PAWS %d islands at %.3f m" % (len(paws), index * shape.step))
    if len(paws) != 4:
        raise SystemExit("Not a quadruped this script can rig: %d separate paws found." % len(paws))
    paws = sorted(paws, key=lambda paw: centre_of(paw).y)
    found: dict[str, Leg] = {}
    for end, pair in [("Front", paws[:2]), ("Back", paws[2:])]:
        pair.sort(key=lambda paw: -centre_of(paw).x)
        for (side_name, side), paw in zip(SIDES, pair):
            if centre_of(paw).x * side <= 0.0:
                raise SystemExit("The %s paws are not one on each side." % end.lower())
            found[end + side_name] = Leg(shape, paw, index, side)
    return found


def find_tail(shape: Shape, hips: Vector, belly: float, rump_width: float) -> list[Vector]:
    """The joints of the tail from its root to its tip, or nothing if no tail stands clear."""
    step = shape.length / 100.0
    start = math.inf
    y = hips.y
    while y < shape.back:
        slice_ = shape.across(y, belly)
        if slice_ and extent(slice_, 0) < rump_width * TAIL_WIDTH:
            start = y
            break
        y += step
    if shape.back - start < shape.length * 0.05:
        return []
    root_slice = shape.across(start, belly)
    half = max(extent(root_slice, 0), rump_width * 0.25)
    root = centre_of(root_slice)
    tail = [point for point in shape.points if point.y > start and abs(point.x - root.x) < half]
    root.y -= shape.length * 0.02
    tip = max(tail, key=lambda point: (point - root).length)
    tip = centre_of([point for point in tail if (point - tip).length < shape.size * 0.03])
    halfway = (root + tip) / 2.0
    near = [point for point in tail if (point - halfway).length < shape.size * 0.06]
    middle = centre_of(near) if near else halfway
    return [root, middle, tip]


def find_joints(points: list[Vector]) -> dict[str, Vector]:
    shape = Shape(points)
    found = find_legs(shape)
    belly = min(leg.top.z for leg in found.values())
    joints: dict[str, Vector] = {}

    for name, leg in found.items():
        top = leg.top
        roof = max(point.z for point in shape.across(top.y, top.z))
        joints[name + "UpperLeg"] = Vector((top.x * 0.85, top.y, top.z + (roof - top.z) * HIP_RISE))
        joints[name + "LowerLeg"] = leg.at(KNEE)
        joints[name + "Foot"] = leg.at(ANKLE)
        paw_front = min(point.y for point in leg.paw)
        paw_back = max(point.y for point in leg.paw)
        paw = centre_of(leg.paw)
        joints[name + "Toes"] = Vector(
            (paw.x, paw_back + (paw_front - paw_back) * 0.7, shape.height * 0.015)
        )

    def middle_at(y: float) -> Vector:
        # A generated creature is not always the same on both sides, so the middle is measured.
        middle = centre_of(shape.across(y, belly))
        return Vector((middle.x, y, middle.z))

    hips_y = (joints["BackLeftUpperLeg"].y + joints["BackRightUpperLeg"].y) / 2.0
    chest_y = (joints["FrontLeftUpperLeg"].y + joints["FrontRightUpperLeg"].y) / 2.0
    for name, share in [("Hips", 0.0), ("Spine", 1.0 / 3.0), ("Chest", 2.0 / 3.0)]:
        joints[name] = middle_at(hips_y + (chest_y - hips_y) * share)

    # The neck starts a little ahead of the front legs; the head ends at the nose.
    ahead = chest_y - shape.front
    depth = max(found["FrontLeft"].depth, found["FrontRight"].depth)
    joints["Neck"] = middle_at(chest_y - min(depth * 0.75, ahead * 0.35))
    nose = min(points, key=lambda point: point.y)
    nose = centre_of([point for point in points if (point - nose).length < shape.size * 0.06])
    halfway = joints["Neck"] + (nose - joints["Neck"]) * 0.55
    head = centre_of([point for point in points if (point - halfway).length < shape.size * 0.09])
    joints["Head"] = head
    joints["HeadTip"] = nose

    rump = shape.across(hips_y, belly)
    hind_back = max(found["BackLeft"].back, found["BackRight"].back)
    tail = find_tail(shape, joints["Hips"], belly, extent(rump, 0))
    for name, joint in zip(["Tail1", "Tail2", "TailTip"], tail):
        joints[name] = joint

    for name, at in joints.items():
        print("JOINT %-20s %6.3f %6.3f %6.3f" % (name, at.x, at.y, at.z))
    print(
        "JOINTS height %.3f length %.3f width %.3f belly %.3f hind legs end at y %.3f, tail %s"
        % (
            shape.height,
            shape.length,
            extent(points, 0),
            belly,
            hind_back,
            "found" if tail else "not found",
        )
    )
    for name, leg in found.items():
        print("LEG %-10s joins the body at %.3f m, %d slices" % (name, leg.top.z, len(leg.middles)))
    return joints


def bone_table(joints: dict[str, Vector]) -> list[tuple[str, str, str, str]]:
    """Each bone as (name, parent, joint at its head, joint at its tail)."""
    table = [
        ("Hips", "", "Hips", "Spine"),
        ("Spine", "Hips", "Spine", "Chest"),
        ("Chest", "Spine", "Chest", "Neck"),
        ("Neck", "Chest", "Neck", "Head"),
        ("Head", "Neck", "Head", "HeadTip"),
    ]
    if "Tail1" in joints:
        table += [("Tail1", "Hips", "Tail1", "Tail2"), ("Tail2", "Tail1", "Tail2", "TailTip")]
    for end, parent in [("Front", "Chest"), ("Back", "Hips")]:
        for side, _sign in SIDES:
            leg = end + side
            table += [
                (leg + "UpperLeg", parent, leg + "UpperLeg", leg + "LowerLeg"),
                (leg + "LowerLeg", leg + "UpperLeg", leg + "LowerLeg", leg + "Foot"),
                (leg + "Foot", leg + "LowerLeg", leg + "Foot", leg + "Toes"),
            ]
    return table


def build_skeleton(joints: dict[str, Vector]) -> bpy.types.Object:
    data = bpy.data.armatures.new("Skeleton")
    skeleton = bpy.data.objects.new("Skeleton", data)
    bpy.context.scene.collection.objects.link(skeleton)
    bpy.context.view_layer.objects.active = skeleton
    bpy.ops.object.mode_set(mode="EDIT")
    for name, parent, head, tail in bone_table(joints):
        bone = data.edit_bones.new(name)
        bone.head = joints[head]
        bone.tail = joints[tail]
        if parent:
            bone.parent = data.edit_bones[parent]
            bone.use_connect = (bone.head - bone.parent.tail).length < 1e-4
    bpy.ops.object.mode_set(mode="OBJECT")
    # Blender drops a bone of no length without a word, as when a short leg's joints coincide.
    lost = [name for name, _, _, _ in bone_table(joints) if name not in data.bones]
    if lost:
        raise SystemExit("The skeleton lost bones of no length: %s." % ", ".join(lost))
    return skeleton


def skin(body: bpy.types.Object, skeleton: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    skeleton.select_set(True)
    bpy.context.view_layer.objects.active = skeleton
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
    bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
    # Automatic weights that fail leave the surface unbound and still report success.
    unbound = sum(1 for vertex in body.data.vertices if not vertex.groups)
    if unbound:
        raise SystemExit("Automatic weights left %d vertices bound to no bone." % unbound)


def count_parts(body: bpy.types.Object) -> int:
    mesh = bmesh.new()
    mesh.from_mesh(body.data)
    seen: set[int] = set()
    parts = 0
    for start in mesh.verts:
        if start.index in seen:
            continue
        parts += 1
        stack = [start]
        seen.add(start.index)
        while stack:
            vertex = stack.pop()
            for edge in vertex.link_edges:
                other = edge.other_vert(vertex)
                if other.index not in seen:
                    seen.add(other.index)
                    stack.append(other)
    mesh.free()
    return parts


def near_segment(point: Vector, start: Vector, end: Vector, within: float) -> bool:
    along = end - start
    share = min(max((point - start).dot(along) / max(along.length_squared, 1e-12), 0.0), 1.0)
    return (point - (start + along * share)).length < within


def report_weights(body: bpy.types.Object, joints: dict[str, Vector], size: float) -> None:
    """How much of the legs' weight lies across the body's middle or at the body's other end,
    and how much of the tail's far half is held by the legs."""
    names = {group.index: group.name for group in body.vertex_groups}
    waist = (joints["Hips"].y + joints["Chest"].y) / 2.0
    margin = size * 0.02
    unweighted = 0
    total = 0.0
    of_legs = 0.0
    wrong_side = 0.0
    wrong_end = 0.0
    of_tail = 0.0
    tail_on_legs = 0.0
    for vertex in body.data.vertices:
        in_tail = "Tail2" in joints and near_segment(
            vertex.co, joints["Tail2"], joints["TailTip"], size * 0.05
        )
        if not vertex.groups:
            unweighted += 1
        for element in vertex.groups:
            name = names[element.group]
            total += element.weight
            if in_tail:
                of_tail += element.weight
            if "Leg" not in name and "Foot" not in name:
                continue
            of_legs += element.weight
            if in_tail:
                tail_on_legs += element.weight
            middle = joints["Chest" if name.startswith("Front") else "Hips"].x
            side = 1.0 if "Left" in name else -1.0
            if (vertex.co.x - middle) * side < -margin:
                wrong_side += element.weight
            end = -1.0 if name.startswith("Front") else 1.0
            if (vertex.co.y - waist) * end < -margin:
                wrong_end += element.weight
    print(
        "WEIGHTS vertices %d, unweighted %d, leg weight %.1f%% of all; of the leg weight "
        "%.2f%% is on the wrong side and %.2f%% at the wrong end; of the weight of the tail's far "
        "half %.2f%% is held by leg bones"
        % (
            len(body.data.vertices),
            unweighted,
            100.0 * of_legs / max(total, 1e-9),
            100.0 * wrong_side / max(of_legs, 1e-9),
            100.0 * wrong_end / max(of_legs, 1e-9),
            100.0 * tail_on_legs / max(of_tail, 1e-9),
        )
    )


def turn(skeleton: bpy.types.Object, bone_name: str, axis: str, degrees: float) -> None:
    """Turns a bone about a world axis through its own head. A creature may have no tail."""
    if bone_name.startswith("Tail") and bone_name not in skeleton.pose.bones:
        return
    bone = skeleton.pose.bones[bone_name]
    pivot = skeleton.matrix_world @ bone.head
    spin = (
        Matrix.Translation(pivot)
        @ Matrix.Rotation(math.radians(degrees), 4, axis)
        @ Matrix.Translation(-pivot)
    )
    bone.matrix = skeleton.matrix_world.inverted() @ spin @ skeleton.matrix_world @ bone.matrix
    bpy.context.view_layer.update()


def rest(skeleton: bpy.types.Object) -> None:
    for bone in skeleton.pose.bones:
        bone.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()


def set_up_camera(shape_size: float, height: float) -> tuple[bpy.types.Object, Vector]:
    camera = bpy.context.scene.camera or sheet.set_up_render(bpy.context.scene, shape_size * 1.45)
    return camera, Vector((0.0, 0.0, height * 0.5))


def render_poses(skeleton: bpy.types.Object, size: float, height: float, target: str) -> None:
    """Each pose from the left side and from the front right."""
    camera, centre = set_up_camera(size, height)
    tiles = []
    for name, turns in POSES:
        rest(skeleton)
        for bone_name, axis, degrees in turns:
            turn(skeleton, bone_name, axis, degrees)
        for degrees in (90.0, 325.0):
            path = "%s.%s.%d.png" % (target, name.replace(" ", "_").replace(",", ""), int(degrees))
            tiles.append(sheet.render_tile(camera, centre, degrees, path))
    rest(skeleton)
    sheet.save_sheet(tiles, 8, target)


def walk_turns(share: float) -> list[tuple[str, str, float]]:
    """The turns of every bone at a share of the walk cycle."""
    turns: list[tuple[str, str, float]] = []
    for leg, phase in WALK_PHASE.items():
        at = (share - phase) % 1.0
        # The first third of a leg's cycle is its swing forward, the rest its push back.
        if at < 1.0 / 3.0:
            swing = at * 3.0
            reach = math.cos(math.pi * swing)
            lift = math.sin(math.pi * swing)
        else:
            reach = -math.cos(math.pi * (at - 1.0 / 3.0) * 1.5)
            lift = 0.0
        turns += [
            (leg + "UpperLeg", "X", 22.0 * reach - 12.0 * lift),
            (leg + "LowerLeg", "X", 45.0 * lift),
            (leg + "Foot", "X", -20.0 * lift),
        ]
    wave = math.sin(2.0 * math.pi * share)
    turns += [
        ("Spine", "Z", 3.0 * wave),
        ("Neck", "X", 3.0 * math.sin(4.0 * math.pi * share)),
        ("Tail1", "Z", 10.0 * wave),
        ("Tail2", "Z", 10.0 * math.sin(2.0 * math.pi * (share - 0.15))),
    ]
    return turns


def key_walk(skeleton: bpy.types.Object) -> None:
    """Keys one walk cycle in place on every bone. Its last frame is its first."""
    scene = bpy.context.scene
    scene.render.fps = WALK_FRAMES
    scene.frame_start = 0
    scene.frame_end = WALK_FRAMES
    for frame in range(WALK_FRAMES + 1):
        rest(skeleton)
        for bone_name, axis, degrees in walk_turns(frame / WALK_FRAMES):
            turn(skeleton, bone_name, axis, degrees)
        for bone in skeleton.pose.bones:
            bone.keyframe_insert(data_path="rotation_quaternion", frame=frame)
    skeleton.animation_data.action.name = WALK
    rest(skeleton)


def render_walk(size: float, height: float, target: str) -> None:
    """Eight moments of the walk from the left side."""
    camera, centre = set_up_camera(size, height)
    tiles = []
    for index in range(8):
        bpy.context.scene.frame_set(index * WALK_FRAMES // 8)
        tiles.append(sheet.render_tile(camera, centre, 90.0, "%s.%d.png" % (target, index)))
    bpy.context.scene.frame_set(0)
    sheet.save_sheet(tiles, 8, target)


def main() -> None:
    given = sys.argv[sys.argv.index("--") + 1 :]
    if len(given) < 3:
        raise SystemExit("Usage: ... -- <clean.glb> <rigged.glb> <poses.png> [<walk.png>]")
    source, target, poses_path = given[:3]
    walk_path = given[3] if len(given) > 3 else ""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    # A GLB stores the surface cut along every texture seam. It is welded on import, because
    # automatic weights need one connected surface.
    bpy.ops.import_scene.gltf(filepath=source, merge_vertices=True)
    body = next(item for item in bpy.context.scene.objects if item.type == "MESH")
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    world = body.matrix_world.copy()
    body.parent = None
    body.matrix_world = world
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for item in list(bpy.context.scene.objects):
        if item != body:
            bpy.data.objects.remove(item)

    print("SURFACE vertices %d in %d connected parts" % (len(body.data.vertices), count_parts(body)))
    points = sample_surface(body)
    height = max(point.z for point in points)
    size = max(height, extent(points, 1))
    joints = find_joints(points)
    skeleton = build_skeleton(joints)
    skin(body, skeleton)
    report_weights(body, joints, size)
    render_poses(skeleton, size, height, poses_path)
    key_walk(skeleton)
    if walk_path:
        render_walk(size, height, walk_path)

    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    skeleton.select_set(True)
    bpy.ops.export_scene.gltf(filepath=target, export_format="GLB", use_selection=True)


if __name__ == "__main__":
    main()
