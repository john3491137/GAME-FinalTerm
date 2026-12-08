import bpy, math, os
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
BLEND_OUT = os.path.join(os.path.dirname(__file__), 'force_motion_scene.blend')
MODEL_DIR = os.path.join(ROOT, 'assets', 'models')
os.makedirs(MODEL_DIR, exist_ok=True)

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
for collection in list(bpy.data.collections):
    if collection.name != 'Collection':
        bpy.data.collections.remove(collection)
scene = bpy.context.scene
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_shadows = True
scene.display.shading.show_cavity = True
scene.render.resolution_x = 1440
scene.render.resolution_y = 900
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = os.path.join(ROOT, 'assets', 'blender', 'force_motion_scene.png')

world = bpy.data.worlds.new('Toy box sky')
scene.world = world
world.color = (0.38, 0.58, 0.66)

def material(name, color, roughness=0.72, metallic=0.0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = (*color, 1.0)
    bsdf.inputs['Roughness'].default_value = roughness
    bsdf.inputs['Metallic'].default_value = metallic
    return mat

sky_blue = material('Paint | sky blue', (0.22, 0.42, 0.53))
wood = material('Wood | warm maple', (0.43, 0.23, 0.12))
wood_light = material('Wood | edge grain', (0.72, 0.47, 0.24))
cream = material('Tile | cream', (0.76, 0.67, 0.49))
cream_light = material('Tile | light', (0.88, 0.79, 0.63))
stone = material('Wall | blue slate', (0.29, 0.43, 0.50))
gold = material('Metal | honey gold', (0.92, 0.61, 0.19), 0.3, 0.42)
blue_cloth = material('Cloth | prince blue', (0.10, 0.25, 0.44))
blue_light = material('Cloth | coat trim', (0.31, 0.55, 0.65))
skin = material('Skin | warm peach', (0.78, 0.48, 0.31))
hair = material('Hair | walnut', (0.19, 0.12, 0.10))
dark = material('Eyes | deep ink', (0.025, 0.035, 0.045), 0.3)
green = material('Force meter | mint', (0.24, 0.57, 0.49))

def move_to_collection(obj, collection):
    for col in list(obj.users_collection):
        col.objects.unlink(obj)
    collection.objects.link(obj)

def cube(name, loc, scale, mat, bevel=0.0, collection=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    if bevel:
        mod = obj.modifiers.new('Rounded hand-crafted edges', 'BEVEL')
        mod.width = bevel
        mod.segments = 3
        obj.modifiers.new('Weighted soft normals', 'WEIGHTED_NORMAL')
    if collection:
        move_to_collection(obj, collection)
    return obj

def sphere(name, loc, scale, mat, collection=None, ico=False):
    if ico:
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1, location=loc)
    else:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=1, location=loc)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    if collection:
        move_to_collection(obj, collection)
    return obj

def cylinder(name, loc, radius, depth, mat, vertices=16, collection=None):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=loc)
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(mat)
    if collection:
        move_to_collection(obj, collection)
    return obj

def create_collection(name):
    col = bpy.data.collections.new(name)
    scene.collection.children.link(col)
    return col

stage = create_collection('Scene | Toy box force lab')
prince_col = create_collection('Character | Blue cape prince')
props_col = create_collection('Props | force meter crate and goal')

# Editable diorama base and board props, matching selected option C.
cube('Diorama plinth', (0, -0.42, 0), (8.5, 0.55, 8.5), wood, .18, stage)
for z in range(-3, 4):
    for x in range(-3, 4):
        cube('Board tile | %d,%d' % (x, z), (x, -0.03, z), (.94, .22, .94), cream if (x+z)%2 else cream_light, .045, stage)
for i in range(-4, 5):
    for x, z in [(i, -4), (i, 4), (-4, i), (4, i)]:
        cube('Perimeter blue wall', (x, .42, z), (.96, .9, .96), stone, .09, stage)
for x, z in [(-1, 1), (1, 1), (0, -1)]:
    bpy.ops.mesh.primitive_torus_add(major_radius=.31, minor_radius=.065, major_segments=24, minor_segments=8, location=(x, .12, z), rotation=(math.pi/2, 0, 0))
    goal = bpy.context.object
    goal.name = 'Target | brass ring'
    goal.data.materials.append(gold)
    move_to_collection(goal, props_col)

crate = cube('Prop | pushable maple crate', (1.8, .48, 1.0), (.76, .76, .76), wood, .06, props_col)
for y in [-.2, .2]:
    slat = cube('Prop | crate inlay', (1.8, .48+y, .6), (.59, .055, .045), wood_light, .01, props_col)

# Force meter with transparent-reading-window frame, scale marks and hanging loop.
meter_x, meter_z = 3.25, -2.0
cube('Prop | force meter base', (meter_x, .18, meter_z), (.72, .24, .5), wood, .08, props_col)
cube('Prop | force meter mint body', (meter_x, .79, meter_z), (.38, 1.0, .24), green, .1, props_col)
cube('Prop | force meter scale face', (meter_x, .79, meter_z-.13), (.2, .68, .025), cream_light, .025, props_col)
for tick in range(5):
    cube('Prop | Newton tick %d' % tick, (meter_x+.045, .52+tick*.135, meter_z-.155), (.11, .018, .025), dark, .004, props_col)
cube('Prop | force meter hanging hook', (meter_x, .17, meter_z), (.08, .25, .08), gold, .025, props_col)

# New collection: editable toy-box prince with separate mesh pieces for posing.
root = bpy.data.objects.new('Prince_Root', None)
prince_col.objects.link(root)
root.empty_display_type = 'PLAIN_AXES'
root.empty_display_size = .5
parts = []
parts.append(sphere('Prince | soft blue coat', (0, .72, 0), (.39, .53, .33), blue_light, prince_col))
parts.append(sphere('Prince | peach face', (0, 1.53, -.08), (.36, .38, .34), skin, prince_col))
parts.append(sphere('Prince | walnut hair', (0, 1.77, .02), (.34, .18, .33), hair, prince_col))
parts.append(sphere('Prince | left eye', (-.13, 1.55, -.377), (.045, .06, .025), dark, prince_col))
parts.append(sphere('Prince | right eye', (.13, 1.55, -.377), (.045, .06, .025), dark, prince_col))
crown = cylinder('Prince | rounded gold crown', (0, 1.93, -.03), .31, .23, gold, 8, prince_col)
parts.append(crown)
parts.append(sphere('Prince | crown jewel', (0, 2.07, -.03), (.1, .09, .1), green, prince_col, True))
for side in [-1, 1]:
    arm = sphere('Prince | poseable blue sleeve', (side*.44, .93, -.01), (.2, .25, .23), blue_cloth, prince_col)
    parts.append(arm)
    parts.append(sphere('Prince | mitten hand', (side*.54, .72, -.09), (.13, .15, .14), skin, prince_col))
    parts.append(sphere('Prince | maple shoe', (side*.21, .2, -.04), (.17, .2, .24), wood, prince_col))

# A curved, thickened mesh cape; separate object for animated idle and reach clips.
cape_mesh = bpy.data.meshes.new('Cape | tailored panels mesh')
cape_mesh.from_pydata([(-.40,1.34,.18),(.40,1.34,.18),(-.67,.2,.48),(0,.14,.72),(.67,.2,.48)], [], [(0,1,3),(0,3,2),(1,4,3)])
cape_mesh.materials.append(blue_cloth)
cape = bpy.data.objects.new('Prince | flowing blue cape', cape_mesh)
prince_col.objects.link(cape)
parts.append(cape)
solid = cape.modifiers.new('Cape fabric thickness', 'SOLIDIFY')
solid.thickness = .06
bevel = cape.modifiers.new('Cape softened hem', 'BEVEL')
bevel.width = .025
bevel.segments = 2

for obj in parts:
    obj.parent = root
    obj.matrix_parent_inverse = root.matrix_world.inverted()
root.location = (-2.0, 0.0, 2.0)
root.rotation_euler.y = math.pi

# Two named key-framed actions: gentle idle movement and a small push reach.
def add_action(obj, name, data_path, key_values):
    obj.animation_data_create()
    action = bpy.data.actions.new(name)
    obj.animation_data.action = action
    for frame, value in key_values:
        if data_path == 'rotation_euler':
            obj.rotation_euler = value
        elif data_path == 'location':
            obj.location = value
        obj.keyframe_insert(data_path=data_path, frame=frame, group=name)
    track = obj.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, int(action.frame_range[0]), action)
    obj.animation_data.action = None

add_action(cape, 'Idle_Breathe', 'rotation_euler', [(1,(0,0,-.025)),(16,(0,0,.035)),(32,(0,0,-.025))])
add_action(parts[7], 'Push_Reach', 'rotation_euler', [(33,(0,0,0)),(37,(.25,0,-.22)),(42,(0,0,0))])
scene.frame_start = 1
scene.frame_end = 42
scene.render.fps = 24

# Add camera and soft lighting for an editable scene preview.
camera_data = bpy.data.cameras.new('Diorama camera')
camera = bpy.data.objects.new('Diorama camera', camera_data)
stage.objects.link(camera)
camera.location = (10, 10, 11)
camera.rotation_euler = (Vector((0, 0, 0)) - camera.location).to_track_quat('-Z', 'Y').to_euler()
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 12.5
scene.camera = camera
for name, loc, energy, color in [('Key light', (1,8,4), 1300, (1.0,.85,.67)), ('Fill light',(-7,5,-3),750,(.65,.82,1.0))]:
    data = bpy.data.lights.new(name, 'AREA')
    lamp = bpy.data.objects.new(name, data)
    stage.objects.link(lamp)
    lamp.location = loc
    lamp.data.energy = energy
    lamp.data.shape = 'DISK'
    lamp.data.size = 7
    lamp.data.color = color

bpy.ops.wm.save_as_mainfile(filepath=BLEND_OUT)

def select_export(objects, filepath, animations=False):
    bpy.ops.object.select_all(action='DESELECT')
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(filepath=filepath, export_format='GLB', use_selection=True, export_animations=animations, export_nla_strips=animations)

character_objects = [root] + parts
saved_root_location = root.location.copy()
root.location = (0, 0, 0)
bpy.context.view_layer.update()
select_export(character_objects, os.path.join(MODEL_DIR, 'prince_force.glb'), True)
root.location = saved_root_location
bpy.context.view_layer.update()
prop_objects = [obj for obj in props_col.objects]
select_export(prop_objects, os.path.join(MODEL_DIR, 'force_props.glb'), False)

# The preview PNG was rendered from this editable scene. Keeping rendering out
# of the asset build avoids relying on Vulkan display drivers in headless mode.
