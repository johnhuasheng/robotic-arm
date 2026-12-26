# Photoreal Cycles render of the SolidWorks assembly exported as GLB (run_cad.ps1 -Mode glb).
# Geometry and part colours come from SolidWorks unchanged; this script only replaces the flat colours by physical
# materials (classified by the exported colour), and adds floor, lights and camera. Nothing is modelled here.
# usage: blender --background --factory-startup --python blender_render.py -- <in.glb> <out.png> <dark|light> <w> <h> <samples> [view]
import bpy, sys, math
from mathutils import Vector

a = sys.argv[sys.argv.index('--') + 1:]
glb, out, style, W, H, S = a[0], a[1], a[2], int(a[3]), int(a[4]), int(a[5])
view = a[6] if len(a) > 6 else 'front_left'

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
scene = bpy.context.scene
for o in list(scene.objects):
    if o.type == 'CAMERA': bpy.data.objects.remove(o, do_unlink=True)
meshes = [o for o in scene.objects if o.type == 'MESH']

# ---- materials: classify the SolidWorks colours (8-bit sRGB in cad\Robot6.cs) by nearest linear colour ----
def lin(c): c = c / 255.0; return ((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92
palette = {'silver': (166, 172, 180), 'black': (30, 31, 34), 'gunmetal': (58, 62, 68), 'green': (122, 214, 30),
           'blue': (30, 90, 200), 'orange': (235, 110, 20), 'pcb': (20, 105, 55), 'rubber': (15, 15, 15)}
palette = {k: tuple(lin(x) for x in v) for k, v in palette.items()}

def bevel_normal(nt, bsdf, radius):
    bev = nt.nodes.new('ShaderNodeBevel'); bev.inputs['Radius'].default_value = radius; bev.samples = 8
    nt.links.new(bev.outputs['Normal'], bsdf.inputs['Normal'])

def make(name, base, metal, rough, aniso=0.0, emit=0.0, coat=0.0, bevel=0.0006):
    m = bpy.data.materials.new('R_' + name); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*base, 1); b.inputs['Metallic'].default_value = metal
    b.inputs['Roughness'].default_value = rough
    if aniso: b.inputs['Anisotropic'].default_value = aniso
    if coat: b.inputs['Coat Weight'].default_value = coat; b.inputs['Coat Roughness'].default_value = 0.08
    if emit:
        b.inputs['Emission Color'].default_value = (*base, 1); b.inputs['Emission Strength'].default_value = emit
    if bevel: bevel_normal(nt, b, bevel)
    return m

mats = {
    'silver':   make('silver', (0.86, 0.88, 0.90), 1.0, 0.30, aniso=0.6),
    'black':    make('black', (0.012, 0.012, 0.014), 0.55, 0.30, coat=0.4),
    'gunmetal': make('gunmetal', (0.055, 0.060, 0.068), 0.9, 0.34),
    'green':    make('green', (0.30, 0.95, 0.02), 0.0, 0.25, emit=2.5, bevel=0.0),
    'blue':     make('blue', (0.02, 0.13, 0.65), 0.0, 0.38, coat=0.6, bevel=0.0),
    'orange':   make('orange', (0.90, 0.22, 0.01), 0.0, 0.38, coat=0.6, bevel=0.0),
    'pcb':      make('pcb', (0.008, 0.16, 0.045), 0.1, 0.45, coat=0.8, bevel=0.0),
    'rubber':   make('rubber', (0.01, 0.01, 0.01), 0.0, 0.8, bevel=0.0),
}
count = {}
for o in meshes:
    for slot in o.material_slots:
        m = slot.material
        b = m.node_tree.nodes.get('Principled BSDF') if m and m.use_nodes else None
        c = tuple(b.inputs['Base Color'].default_value[:3]) if b else (0.4, 0.4, 0.4)
        k = min(palette, key=lambda n: sum((c[i] - palette[n][i]) ** 2 for i in range(3)))
        slot.material = mats[k]; count[k] = count.get(k, 0) + 1
print('material classes:', count)

# ---- exploded view (presentation only, zero-pose GLB): move each SolidWorks component along its joint axis ----
# Blender axes: X = SW X, Y = -SW Z, Z = SW Y
if view == 'explode':
    off = {'base': (0, 0, -0.05), 'turret': (0, 0, 0.03), 'm1': (0, 0, 0.03), 'm2': (0, -0.11, 0.06), 'upper_arm': (0, 0, 0.09),
           'm3': (0.04, 0.12, 0.09), 'elbow': (0.08, 0, 0.13), 'm4': (-0.03, 0, 0.13), 'forearm': (0.16, 0, 0.13),
           'm5': (0.16, -0.10, 0.13), 'wrist': (0.24, 0, 0.13), 'm6': (0.24, 0.0, 0.13), 'flange': (0.31, 0, 0.13), 'gripper': (0.37, 0, 0.13)}
    for o in meshes:
        key = o.name.rsplit('-', 1)[0]
        if key in off: o.location = o.location + Vector(off[key])
        else: print('no explode offset for', o.name)
    bpy.context.view_layer.update()

# ---- framing from the robot bounding box ----
focus = {'closeup_shoulder': ('base', 'turret', 'm2', 'upper_arm'), 'closeup_wrist': ('forearm', 'm5', 'wrist', 'm6', 'flange', 'gripper')}
fmesh = [o for o in meshes if o.name.rsplit('-', 1)[0] in focus[view]] if view in focus else meshes
lo = Vector((1e9,) * 3); hi = Vector((-1e9,) * 3)
for o in fmesh:
    for c in o.bound_box:
        w = o.matrix_world @ Vector(c); lo = Vector(map(min, lo, w)); hi = Vector(map(max, hi, w))
centre = (lo + hi) / 2; radius = (hi - lo).length / 2
print('bbox', tuple(round(x, 3) for x in lo), tuple(round(x, 3) for x in hi))

# ---- floor, world ----
bpy.ops.mesh.primitive_plane_add(size=12, location=(0, 0, lo.z - 0.0005))
floor = bpy.context.object; fm = bpy.data.materials.new('R_floor'); fm.use_nodes = True
fb = fm.node_tree.nodes['Principled BSDF']
if style == 'dark':
    fb.inputs['Base Color'].default_value = (0.006, 0.0065, 0.0075, 1); fb.inputs['Roughness'].default_value = 0.42
else:
    fb.inputs['Base Color'].default_value = (0.75, 0.76, 0.78, 1); fb.inputs['Roughness'].default_value = 0.22
floor.data.materials.append(fm)
world = bpy.data.worlds.new('W'); scene.world = world; world.use_nodes = True
bg = world.node_tree.nodes['Background']
bg.inputs['Color'].default_value = (0.004, 0.0045, 0.006, 1) if style == 'dark' else (0.55, 0.57, 0.6, 1)
bg.inputs['Strength'].default_value = 1.0

# ---- lights: soft key, cool rim, fill, plus a top strip (dark style) ----
def area(name, loc, energy, size, colour=(1, 1, 1)):
    bpy.ops.object.light_add(type='AREA', location=loc); L = bpy.context.object; L.name = name
    L.data.energy = energy; L.data.size = size; L.data.color = colour
    d = centre - Vector(loc); L.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    return L
k = 1.0 if style == 'dark' else 0.8
area('key', centre + Vector((1.3, -1.4, 1.3)), 520 * k, 1.0, (1.0, 0.97, 0.93))
area('rim', centre + Vector((-1.2, 1.3, 1.0)), 650 * k, 1.0, (0.80, 0.90, 1.0))
area('fill', centre + Vector((-1.3, -1.2, 0.5)), 120 * k, 1.6)
if style == 'dark': area('top', centre + Vector((0.0, 0.0, 1.6)), 90, 1.2, (0.95, 1.0, 0.95))

# ---- camera ----
dirs = {'closeup_shoulder': (0.9, -1.2, 0.55), 'closeup_wrist': (1.0, -1.1, 0.30), 'explode': (0.55, -1.0, 0.40), 'front_left': (1.0, -1.15, 0.42), 'front_right': (1.15, 0.95, 0.40), 'side': (0.15, -1.0, 0.25), 'low': (1.0, -0.9, 0.12)}
d = Vector(dirs[view]).normalized()
bpy.ops.object.camera_add(); cam = bpy.context.object; scene.camera = cam
cam.data.lens = 85; fov = 2 * math.atan(cam.data.sensor_width / 2 / cam.data.lens) * min(1.0, H / W)
dist = radius / math.tan(fov / 2) * {'explode': 0.62, 'closeup_shoulder': 1.0, 'closeup_wrist': 1.0}.get(view, 0.80)   # the bbox diagonal over-estimates the silhouette
cam.location = centre + d * dist
cam.rotation_euler = (centre - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.dof.use_dof = True; cam.data.dof.focus_distance = dist; cam.data.dof.aperture_fstop = 4.0

# ---- render ----
r = scene.render; r.engine = 'CYCLES'; r.resolution_x = W; r.resolution_y = H; r.resolution_percentage = 100
r.filepath = out; r.image_settings.file_format = 'PNG'
cy = scene.cycles; cy.samples = S; cy.use_denoising = True; cy.use_adaptive_sampling = True
dev = 'CPU'
try:
    prefs = bpy.context.preferences.addons['cycles'].preferences
    for t in ('OPTIX', 'CUDA', 'HIP', 'ONEAPI'):
        try:
            prefs.compute_device_type = t; prefs.get_devices()
            gpus = [x for x in prefs.devices if x.type == t]
            if gpus:
                for x in prefs.devices: x.use = (x.type == t)
                cy.device = 'GPU'; dev = t; break
        except Exception:
            pass
except Exception as e:
    print('GPU setup skipped:', e)
print('cycles device:', dev)
scene.view_settings.view_transform = 'AgX'
if style == 'light': scene.view_settings.exposure = -0.8
if view.startswith('closeup'): scene.view_settings.exposure = -0.6   # close-ups see more of the lit floor
try: scene.view_settings.look = 'AgX - Medium High Contrast'
except Exception: pass
bpy.ops.render.render(write_still=True)
print('RENDERED', out)
