# Shared look for the Blender renders: physical materials chosen from the SolidWorks part/face colours, studio
# floor/world/lights, Cycles settings. Geometry is never changed here.
import bpy, math
from mathutils import Vector

def _lin(c):
    c = c / 255.0
    return ((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92

# 8-bit sRGB colours used in cad\Robot6.cs
PALETTE = {'silver': (166, 172, 180), 'black': (30, 31, 34), 'gunmetal': (58, 62, 68), 'green': (122, 214, 30),
           'blue': (30, 90, 200), 'orange': (235, 110, 20), 'pcb': (20, 105, 55), 'rubber': (15, 15, 15)}
PALETTE = {k: tuple(_lin(x) for x in v) for k, v in PALETTE.items()}

def _make(name, base, metal, rough, aniso=0.0, emit=0.0, coat=0.0, bevel=0.0006):
    m = bpy.data.materials.new('R_' + name); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*base, 1); b.inputs['Metallic'].default_value = metal
    b.inputs['Roughness'].default_value = rough
    if aniso: b.inputs['Anisotropic'].default_value = aniso
    if coat: b.inputs['Coat Weight'].default_value = coat; b.inputs['Coat Roughness'].default_value = 0.08
    if emit: b.inputs['Emission Color'].default_value = (*base, 1); b.inputs['Emission Strength'].default_value = emit
    if bevel:                                       # rounded-edge highlights of machined parts
        bev = nt.nodes.new('ShaderNodeBevel'); bev.inputs['Radius'].default_value = bevel; bev.samples = 8
        nt.links.new(bev.outputs['Normal'], b.inputs['Normal'])
    return m

def apply_materials(meshes):
    mats = {
        'silver':   _make('silver', (0.86, 0.88, 0.90), 1.0, 0.30, aniso=0.6),
        'black':    _make('black', (0.012, 0.012, 0.014), 0.55, 0.30, coat=0.4),
        'gunmetal': _make('gunmetal', (0.055, 0.060, 0.068), 0.9, 0.34),
        'green':    _make('green', (0.30, 0.95, 0.02), 0.0, 0.25, emit=2.5, bevel=0.0),
        'blue':     _make('blue', (0.02, 0.13, 0.65), 0.0, 0.38, coat=0.6, bevel=0.0),
        'orange':   _make('orange', (0.90, 0.22, 0.01), 0.0, 0.38, coat=0.6, bevel=0.0),
        'pcb':      _make('pcb', (0.008, 0.16, 0.045), 0.1, 0.45, coat=0.8, bevel=0.0),
        'rubber':   _make('rubber', (0.01, 0.01, 0.01), 0.0, 0.8, bevel=0.0),
    }
    count = {}
    for o in meshes:
        for slot in o.material_slots:
            m = slot.material
            b = m.node_tree.nodes.get('Principled BSDF') if m and m.use_nodes else None
            c = tuple(b.inputs['Base Color'].default_value[:3]) if b else (0.4, 0.4, 0.4)
            k = min(PALETTE, key=lambda n: sum((c[i] - PALETTE[n][i]) ** 2 for i in range(3)))
            slot.material = mats[k]; count[k] = count.get(k, 0) + 1
    print('material classes:', count)

def studio(scene, style, centre, floor_z, exposure=None):
    bpy.ops.mesh.primitive_plane_add(size=12, location=(0, 0, floor_z - 0.0005))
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
    def area(name, loc, energy, size, colour=(1, 1, 1)):
        bpy.ops.object.light_add(type='AREA', location=loc); L = bpy.context.object; L.name = name
        L.data.energy = energy; L.data.size = size; L.data.color = colour
        L.rotation_euler = (centre - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    k = 1.0 if style == 'dark' else 0.8
    area('key', centre + Vector((1.3, -1.4, 1.3)), 520 * k, 1.0, (1.0, 0.97, 0.93))
    area('rim', centre + Vector((-1.2, 1.3, 1.0)), 650 * k, 1.0, (0.80, 0.90, 1.0))
    area('fill', centre + Vector((-1.3, -1.2, 0.5)), 120 * k, 1.6)
    if style == 'dark': area('top', centre + Vector((0.0, 0.0, 1.6)), 90, 1.2, (0.95, 1.0, 0.95))
    scene.view_settings.view_transform = 'AgX'
    try: scene.view_settings.look = 'AgX - Medium High Contrast'
    except Exception: pass
    if exposure is not None: scene.view_settings.exposure = exposure
    elif style == 'light': scene.view_settings.exposure = -0.8

def cycles(scene, W, H, S):
    r = scene.render; r.engine = 'CYCLES'; r.resolution_x = W; r.resolution_y = H; r.resolution_percentage = 100
    cy = scene.cycles; cy.samples = S; cy.use_denoising = True; cy.use_adaptive_sampling = True
    dev = 'CPU'
    try:
        prefs = bpy.context.preferences.addons['cycles'].preferences
        for t in ('OPTIX', 'CUDA', 'HIP', 'ONEAPI'):
            try:
                prefs.compute_device_type = t; prefs.get_devices()
                if any(x.type == t for x in prefs.devices):
                    for x in prefs.devices: x.use = (x.type == t)
                    cy.device = 'GPU'; dev = t; break
            except Exception:
                pass
    except Exception as e:
        print('GPU setup skipped:', e)
    print('cycles device:', dev)
