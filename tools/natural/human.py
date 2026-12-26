"""Bake R01 level walking. See human.md for inputs and calibration."""
from pathlib import Path
import argparse, sys
import bpy
from mathutils import Vector, Matrix
from math import pi, sin, cos, sqrt
parser = argparse.ArgumentParser(description='Bake a four-second level walk for an R01 rig')
parser.add_argument('source', type=Path)
parser.add_argument('output', type=Path)
args = parser.parse_args(sys.argv[sys.argv.index('--') + 1:])
source, output = (args.source.resolve(), args.output.resolve())
if not source.is_file() or source == output or any((p.suffix.lower() != '.glb' for p in [source, output])):
    parser.error('Expected an existing source GLB and a distinct destination GLB')
output.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 24
bpy.ops.import_scene.gltf(filepath=str(source), bone_heuristic='BLENDER')
rig = next((o for o in scene.objects if o.type == 'ARMATURE'))
rig.animation_data_clear()
for pb in rig.pose.bones:
    pb.matrix_basis = Matrix.Identity(4)
bones = rig.data.bones
X = lambda a: Matrix.Rotation(a, 3, 'X')
Y = lambda a: Matrix.Rotation(a, 3, 'Y')
Z = lambda a: Matrix.Rotation(a, 3, 'Z')

def H(n):
    return bones[n].head_local

# R01 sole profile in metres, heel and toe bevels included.
profile = [(-0.188, 0.019), (-0.181, 0.012), (-0.17, 0.005), (-0.158, 0), (0.05, 0), (0.062, 0.004), (0.068, 0.011)]
for name, expected in [('thigh.L', (0.091, 0, 0.925)), ('shin.L', (0.091, -0.025, 0.505)), ('foot.L', (0.091, 0, 0.085))]:
    if name not in bones or (H(name) - Vector(expected)).length > 0.002:
        raise ValueError('Expected R01 rest pose in metres')
step = 0.66

def curve(t, knots):
    for (a, x, m), (b, y, n) in zip(knots, knots[1:]):
        if a <= t <= b:
            u = (t - a) / (b - a)
            return x + (y - x) * u * u * (3 - 2 * u) + (b - a) * u * (1 - u) * ((1 - u) * m - u * n)
    raise ValueError(t)

def foot(p, s, distance):
    angle = curve(p, [(0, -0.235, 0), (0.096, 0, 0), (0.378, 0, 0), (0.5, 0.175, 3.1), (0.605, 0.625, 3.3), (0.655, 0.714, 0), (0.81, 0.065, -2.8), (0.94, -0.193, -0.94), (1, -0.235, 0)])
    # Hold the support point in world space until toe release.
    support = 0.6
    q = max(0, (p - support) / (1 - support))
    arc = 16 * q * q * (1 - q) ** 2
    lift = arc * (0.063 - 0.048 * q)
    pivot = 0.05 if angle < 0 else -0.158
    roll = pivot * (1 - cos(angle)) - 0.085 * sin(angle)
    z = max(((0.085 - h) * cos(angle) - y * sin(angle) for y, h in profile))
    travel = distance + step * (0.47 - 2 * p + 2 * q * q * (3 - 2 * q))
    return (Vector((s * (0.055 + 0.016 * arc), -travel + roll, z + lift)), X(angle))

def pose(i):
    t = i / 24
    phase = 2 * pi * t
    dist = t * step * 2
    sway = 0.032 * sin(phase - 0.14)
    swing = cos(phase - 0.15)
    turn = cos(phase + 0.12)
    pelvis = Z(-0.116 * turn) @ Y(-0.054 * sin(phase))
    base = Vector((sway, -dist, 0.899 - 0.023 * cos(2 * phase - 0.56)))
    feet = {s: foot((t + (0 if s == 1 else 0.5)) % 1, s, dist) for s in [1, -1]}
    # Soften the pelvis height limit at maximum leg extension.
    for s in feet:
        delta = feet[s][0] - base - pelvis @ Vector((0.091 * s, 0, 0))
        roof = feet[s][0].z + sqrt(0.839 ** 2 - delta.x ** 2 - delta.y ** 2)
        base.z = 0.5 * (base.z + roof - sqrt((base.z - roof) ** 2 + 0.004 ** 2))
    mats = {}

    def place(n, r, loc=None):
        b = bones[n]
        ref = b.matrix_local
        if b.parent:
            ref = mats[b.parent.name] @ b.parent.matrix_local.inverted() @ ref
        m = (r @ b.matrix_local.to_3x3()).to_4x4()
        m.translation = ref.translation if loc is None else loc
        mats[n] = m
        local = ref.inverted() @ m
        pb = rig.pose.bones[n]
        quat = local.to_quaternion()
        if quat.dot(pb.rotation_quaternion) < 0:
            quat.negate()
        pb.rotation_mode = 'QUATERNION'
        pb.rotation_quaternion = quat
        pb.keyframe_insert('rotation_quaternion', frame=i, group=n)
        if n in ('root', 'pelvis'):
            pb.location = local.translation
            pb.keyframe_insert('location', frame=i, group=n)
    place('root', X(0), Vector((0, -dist, 0)))
    place('pelvis', pelvis, base)
    place('spine', Y(0.28 * sway) @ X(0.073 + 0.008 * sin(phase * 2)))
    place('chest', Z(0.1 * swing) @ Y(0.89 * sway) @ X(0.047 + 0.009 * sin(phase * 2 - 0.15)))
    place('neck', Z(0.026 * swing) @ X(0.028))
    place('head', Z(-0.025 * turn) @ X(0.023 + 0.012 * sin(phase * 2 - 0.7)))
    for s, d in [(1, '.L'), (-1, '.R')]:
        hip = base + pelvis @ Vector((0.091 * s, 0, 0))
        ankle, rotation = feet[s]
        line = ankle - hip
        axis = line.normalized()
        pole = Vector((0.105 * s, -1, 0))
        knee = hip + line * 0.5 + (pole - axis * pole.dot(axis)).normalized() * sqrt(max(0, (H('shin' + d) - H('thigh' + d)).length_squared - line.length_squared * 0.25))
        for b, tip, vec in [('thigh', 'shin', knee - hip), ('shin', 'foot', ankle - knee)]:
            place(b + d, (H(tip + d) - H(b + d)).rotation_difference(vec).to_matrix())
        place('foot' + d, rotation)
        arm = 0.275 * s * swing - 0.04
        lower = 0.346 * s * cos(phase - 0.36) - 0.11
        place('upper_arm' + d, X(arm) @ Y(0.048 * s))
        place('forearm' + d, X(lower) @ Y(0.026 * s))
        place('hand' + d, X(0.31 * s * cos(phase - 0.48) - 0.089) @ Z(-0.044 * s))

for i in range(97):
    pose(i)
scene.frame_start = 0
scene.frame_end = 96
scene.frame_set(0)
rig.animation_data.action.name = 'StreetWalk'
for fc in rig.animation_data.action.fcurves:
    for key in fc.keyframe_points:
        key.interpolation = 'LINEAR'
bpy.ops.export_scene.gltf(filepath=str(output), export_format='GLB', export_animation_mode='SCENE', export_frame_range=True, export_force_sampling=True, export_skins=True)
