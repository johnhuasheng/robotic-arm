# Kinematic playback of the 3e pick-and-place reference trajectory (traj_3e_24fps.csv, from export_traj.m) with the
# SolidWorks geometry (zero-pose GLB). Parts are parented to six joint empties placed at the SPEC_3a joint origins and
# rotated about the SPEC joint axes; before animating, the rig is checked against the SolidWorks-posed hero.glb.
# This is a rendering of planned joint angles, not a dynamics or Simscape result.
# usage: blender --background --factory-startup --python blender_animate.py -- <zero.glb> <hero.glb> <traj.csv> <out.mp4> <w> <h> <samples> [frames]
import bpy, sys, os, math, csv
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector, Matrix

a = sys.argv[sys.argv.index('--') + 1:]
zero_glb, hero_glb, traj, out, W, H, S = a[0], a[1], a[2], a[3], int(a[4]), int(a[5]), int(a[6])
max_frames = int(a[7]) if len(a) > 7 else 0
HERO = (-30, 70, -80, 0, -60, 0)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def import_glb(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.type == 'CAMERA': bpy.data.objects.remove(o, do_unlink=True)
    return [o for o in bpy.data.objects if o not in before and o.type == 'MESH']

meshes = import_glb(zero_glb)
for o in meshes:                                   # detach from the glTF root, keep world placement
    mw = o.matrix_world.copy(); o.parent = None; o.matrix_world = mw

# ---- rig: SW (x, y, z) -> Blender (x, -z, y); joint origins and axes from SPEC_3a section 3 ----
B = lambda x, y, z: Vector((x / 1000, -z / 1000, y / 1000))
origins = [B(0, 0, 0), B(60, 200, 0), B(310, 200, 0), B(310, 240, 0), B(530, 240, 0), B(530, 240, 0)]
axes = ['Z', '-Y', '-Y', 'X', '-Y', 'X']          # SW +Y, +Z, +Z, +X, +Z, +X in Blender axes
bodies = [('turret', 'm1', 'm2'), ('upper_arm', 'm3'), ('elbow', 'm4'), ('forearm', 'm5'), ('wrist', 'm6'), ('flange', 'gripper')]
E = []
for i in range(6):
    e = bpy.data.objects.new('J%d' % (i + 1), None); scene.collection.objects.link(e)
    e.location = origins[i] - (origins[i - 1] if i else Vector()); e.rotation_mode = 'XYZ'
    if i: e.parent = E[i - 1]
    E.append(e)
bpy.context.view_layer.update()
for o in meshes:
    key = o.name.rsplit('-', 1)[0]
    for i, names in enumerate(bodies):
        if key in names:
            mw = o.matrix_world.copy(); o.parent = E[i]; o.matrix_world = mw
def pose(q):
    for i, e in enumerate(E):
        r = math.radians(q[i]); ax = axes[i]
        e.rotation_euler = (0, 0, 0)
        if ax == 'Z': e.rotation_euler.z = r
        elif ax == 'X': e.rotation_euler.x = r
        else: e.rotation_euler.y = -r
    bpy.context.view_layer.update()

# ---- check the rig against the SolidWorks-posed hero.glb (all bounding-box corners of every part) ----
pose(HERO)
ref = {o.name.rsplit('-', 1)[0].split('.')[0]: o for o in import_glb(hero_glb)}
for o in ref.values():
    mw = o.matrix_world.copy(); o.parent = None; o.matrix_world = mw
dev = 0.0
for o in meshes:
    key = o.name.rsplit('-', 1)[0]; r = ref[key]
    for c in o.bound_box:
        dev = max(dev, ((o.matrix_world @ Vector(c)) - (r.matrix_world @ Vector(c))).length)
print('RIG CHECK vs SolidWorks hero pose: max corner deviation %.3e m over %d parts' % (dev, len(meshes)))
for o in list(ref.values()): bpy.data.objects.remove(o, do_unlink=True)
if dev > 1e-6: raise SystemExit('rig does not match the SolidWorks pose')

# ---- materials, floor, lights (same look as blender_render.py, dark studio) ----
import robot_look
robot_look.apply_materials(meshes)
robot_look.studio(scene, 'dark', Vector((0.25, 0.0, 0.27)), 0.0)

# ---- animation: joint keys from the trajectory CSV, camera orbiting 60 degrees around the robot ----
rows = list(csv.DictReader(open(traj, encoding='utf-8')))
if max_frames: rows = rows[:max_frames]
for f, row in enumerate(rows, start=1):
    q = [float(row['q%d_deg' % (i + 1)]) for i in range(6)]
    pose(q)
    for e in E: e.keyframe_insert('rotation_euler', frame=f)
scene.frame_start, scene.frame_end = 1, len(rows); scene.render.fps = 24
target = Vector((0.13, 0.0, 0.24))
bpy.ops.object.camera_add(); cam = bpy.context.object; scene.camera = cam; cam.data.lens = 50
for f in (1, len(rows)):
    ang = math.radians(-55 + 60 * (f - 1) / max(1, len(rows) - 1)); rad = 1.35
    cam.location = target + Vector((rad * math.cos(ang), rad * math.sin(ang), 0.45))
    cam.rotation_euler = (target - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.keyframe_insert('location', frame=f); cam.keyframe_insert('rotation_euler', frame=f)
robot_look.cycles(scene, W, H, S)
r = scene.render
if len(a) > 8 and a[8] == 'stills':             # preview: first, middle and last frame as PNG
    r.image_settings.file_format = 'PNG'
    for f in (1, (len(rows) + 1) // 2, len(rows)):
        scene.frame_set(f); r.filepath = out.replace('.mp4', '_f%03d.png' % f); bpy.ops.render.render(write_still=True)
    print('STILLS WRITTEN'); raise SystemExit(0)
r.filepath = out
if hasattr(r.image_settings, 'media_type'): r.image_settings.media_type = 'VIDEO'   # Blender 5: video output is a media type
r.image_settings.file_format = 'FFMPEG'; r.ffmpeg.format = 'MPEG4'; r.ffmpeg.codec = 'H264'; r.ffmpeg.constant_rate_factor = 'HIGH'
bpy.ops.render.render(animation=True)
print('ANIMATION WRITTEN', out, len(rows), 'frames')
