import bpy, math, os, sys
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
OUT = os.path.join(os.path.dirname(__file__), 'renders')
os.makedirs(OUT, exist_ok=True)
FONT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'fonts', 'NotoSansTC-VF.ttf'))

STYLES = [
    {'id':'01_storybook','title':'A｜夜燈故事書','bg':'#15182a','floor':'#31334c','tile':'#54526b','tile2':'#48475f','wall':'#26253a','crate':'#9c6848','gold':'#ffcf70','cape':'#8e4162','coat':'#e6c782','skin':'#f0c29b','accent':'#d58a56','panel':'#211f34','hero':'storybook'},
    {'id':'02_paper','title':'B｜摺紙冒險','bg':'#e9f0ec','floor':'#b8cec3','tile':'#e6dcae','tile2':'#d2c691','wall':'#536c62','crate':'#bc7942','gold':'#df9b22','cape':'#d65a45','coat':'#f1dfb1','skin':'#ba7252','accent':'#3e786c','panel':'#35594e','hero':'paper'},
    {'id':'03_toy_diorama','title':'C｜玩具盒微縮景','bg':'#a8c4d1','floor':'#d6c6aa','tile':'#eadcc0','tile2':'#decdae','wall':'#667b88','crate':'#a86b42','gold':'#f0b94e','cape':'#385b84','coat':'#f5cf74','skin':'#edbd8f','accent':'#d27d55','panel':'#3d5063','hero':'toy'},
]

def hexcol(s):
    s=s.lstrip('#'); return tuple(int(s[i:i+2],16)/255 for i in (0,2,4))

def mat(name, color, rough=0.75, metallic=0):
    m=bpy.data.materials.new(name); m.diffuse_color=(*hexcol(color),1); m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF'); bs.inputs['Base Color'].default_value=(*hexcol(color),1); bs.inputs['Roughness'].default_value=rough; bs.inputs['Metallic'].default_value=metallic
    return m

def cube(name, loc, scale, material, bevel=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc); o=bpy.context.object; o.name=name; o.dimensions=scale; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); o.data.materials.append(material)
    if bevel:
        mod=o.modifiers.new('Soft crafted edges','BEVEL'); mod.width=bevel; mod.segments=2
        o.modifiers.new('Corner normals','WEIGHTED_NORMAL')
    return o

def uv(name, loc, scale, material, ico=False, sub=2):
    if ico: bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1, location=loc)
    else: bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, radius=1, location=loc)
    o=bpy.context.object; o.name=name; o.scale=scale; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); o.data.materials.append(material); return o

def cone(name, loc, r1, r2, depth, material, vertices=7):
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=r1, radius2=r2, depth=depth, location=loc); o=bpy.context.object; o.name=name; o.data.materials.append(material); return o

def cam_obj(name, cam, xyz, material, sx, sy):
    bpy.ops.mesh.primitive_plane_add(size=1); o=bpy.context.object; o.name=name; o.dimensions=(sx,sy,1); bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); o.rotation_euler=cam.rotation_euler; o.location=cam.matrix_world @ Vector((xyz[0],xyz[1],xyz[2])); o.data.materials.append(material); return o

def cam_text(name, text, cam, xyz, size, material, font):
    d=bpy.data.curves.new(name,'FONT'); d.body=text; d.size=size; d.extrude=0.001; d.align_x='LEFT'; d.align_y='CENTER'
    if font: d.font=font
    o=bpy.data.objects.new(name,d); bpy.context.collection.objects.link(o); o.rotation_euler=cam.rotation_euler; o.location=cam.matrix_world @ Vector(xyz); o.data.materials.append(material); return o

def cape_mesh(material, style, origin):
    # A separate low-poly, editable mesh cape. Shape varies by visual direction.
    if style=='storybook':
        verts=[(-.42,.10,1.5),(.42,.10,1.5),(-.85,-.60,.38),(-.58,-.82,.18),(0,-.66,.34),(.58,-.82,.18),(.85,-.60,.38)]
        faces=[(0,1,4,2),(1,6,5,4),(2,4,3),(4,5,3)]
    elif style=='paper':
        verts=[(-.36,.08,1.47),(.36,.08,1.47),(-.78,-.68,.25),(0,-.50,.57),(.78,-.68,.25)]
        faces=[(0,1,3),(0,3,2),(1,4,3)]
    else:
        verts=[(-.4,.08,1.48),(.4,.08,1.48),(-.72,-.65,.25),(0,-.8,.22),(.72,-.65,.25),(0,-.52,.57)]
        faces=[(0,1,5),(0,5,2),(1,4,5),(2,5,3),(5,4,3)]
    mesh=bpy.data.meshes.new('Prince cape mesh'); mesh.from_pydata(verts,[],faces); mesh.materials.append(material); obj=bpy.data.objects.new('Prince | editable cape',mesh); bpy.context.collection.objects.link(obj); obj.location=(origin[0]+.07,origin[1]-.42,.36); return obj

def make_prince(s, mats):
    style=s['hero']; toy=style=='toy'; paper=style=='paper'
    scale=1.0
    ox,oy=-3.0,-2.0
    cape_mesh(mats['cape'],style,(ox,oy))
    if toy:
        uv('Prince | rounded coat',(ox,oy-.28,1.02),(.43,.36,.58),mats['coat'])
        uv('Prince | round head',(ox,oy-.23,1.86),(.39,.36,.43),mats['skin'])
        cone('Prince | soft crown',(ox,oy-.23,2.24),.34,.08,.37,mats['gold'],8)
        uv('Prince | crown jewel',(ox,oy-.23,2.34),(.1,.1,.09),mats['accent'])
    elif paper:
        uv('Prince | faceted coat',(ox,oy-.28,1.0),(.39,.32,.56),mats['coat'],True,1)
        uv('Prince | faceted head',(ox,oy-.23,1.81),(.36,.32,.39),mats['skin'],True,1)
        cone('Prince | folded crown',(ox,oy-.23,2.17),.31,.035,.37,mats['gold'],5)
        cone('Prince | crown point left',(ox-.19,oy-.23,2.34),.11,0,.29,mats['gold'],4)
        cone('Prince | crown point right',(ox+.19,oy-.23,2.34),.11,0,.29,mats['gold'],4)
    else:
        uv('Prince | velvet coat',(ox,oy-.28,1.02),(.38,.35,.56),mats['coat'])
        uv('Prince | face',(ox,oy-.23,1.83),(.34,.32,.39),mats['skin'])
        cone('Prince | three-point crown',(ox,oy-.23,2.19),.29,.04,.34,mats['gold'],7)
        uv('Prince | crown gem',(ox,oy-.23,2.28),(.08,.08,.08),mats['accent'],True,1)
    # Face direction and tiny eyes, visible from the elevated camera.
    uv('Prince | left eye',(ox-.12,oy-.52,1.88),(.045,.025,.045),mats['dark'])
    uv('Prince | right eye',(ox+.12,oy-.52,1.88),(.045,.025,.045),mats['dark'])
    for side in [-1,1]:
        uv('Prince | sleeve',(ox+side*.43,oy-.28,1.13),(.19,.23,.22),mats['cape'])
        uv('Prince | hand',(ox+side*.53,oy-.40,1.02),(.11,.12,.11),mats['skin'])
    for x in [-.23,.23]:
        uv('Prince | boot',(ox+x,oy-.32,.31),(.16,.27,.16),mats['boot'])

def build(s):
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
    for data in bpy.data.materials: bpy.data.materials.remove(data)
    world=bpy.data.worlds.new(s['id']+' world'); bpy.context.scene.world=world; world.use_nodes=True; world.node_tree.nodes['Background'].inputs[0].default_value=(*hexcol(s['bg']),1); world.node_tree.nodes['Background'].inputs[1].default_value=.45
    mats={k:mat(k,v, .43 if k=='gold' else .8, .12 if k=='gold' else 0) for k,v in s.items() if k in ['floor','tile','tile2','wall','crate','gold','cape','coat','skin','accent','panel']}
    mats['dark']=mat('Prince | ink', '#332c32'); mats['boot']=mat('Prince | boots','#443c49')
    floor=cube('Stage floor',(0,0,-.22),(10,9,.35),mats['floor'],.18)
    # Identical 7 x 6 level-one board for all three directions.
    for y in range(-3,3):
        for x in range(-3,4):
            tile=cube(f'Board tile {x},{y}',(x,y,0),(.92,.92,.22),mats['tile'] if (x+y)%2==0 else mats['tile2'],.045)
    for x in range(-4,5):
        for y in [-4,3]: cube('Perimeter wall',(x,y,.42),(.96,.96,.8),mats['wall'],.075)
    for y in range(-3,3):
        for x in [-4,4]: cube('Perimeter wall',(x,y,.42),(.96,.96,.8),mats['wall'],.075)
    for x,y in [(-2,1),(0,1),(2,-2)]:
        bpy.ops.mesh.primitive_torus_add(major_radius=.27,minor_radius=.055,major_segments=16,minor_segments=6,location=(x,y,.15)); o=bpy.context.object; o.name='Goal | gold target'; o.data.materials.append(mats['gold'])
    for i,(x,y) in enumerate([(-2,1),(0,1),(2,-2)],1):
        b=cube(f'Wooden box {i}',(x,y,.55),(.7,.7,.7),mats['crate'],.055)
        # Raised cross slats and inset force arrow mark
        cube(f'Box {i} | front slat',(x,y-.355,.55),(.53,.045,.08),mats['gold'],.012)
        # A small force cue on the back edge communicates push-only rule without changing state.
    make_prince(s,mats)
    # Camera and studio lights
    bpy.ops.object.camera_add(location=(0,-7.2,13.8)); cam=bpy.context.object; cam.name='Mockup camera'; cam.data.type='ORTHO'; cam.data.ortho_scale=16.0; target=Vector((0,-.1,.2)); cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.camera=cam
    bpy.ops.object.light_add(type='AREA',location=(-3,-4,9)); key=bpy.context.object; key.name='Large softbox'; key.data.energy=1700; key.data.shape='DISK'; key.data.size=8; key.rotation_euler=(Vector((0,0,0))-key.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.light_add(type='AREA',location=(5,4,7)); fill=bpy.context.object; fill.name='Warm rim'; fill.data.energy=950; fill.data.color=(1.0,.76,.45); fill.data.size=6; fill.rotation_euler=(Vector((0,0,0))-fill.location).to_track_quat('-Z','Y').to_euler()
    # Camera-facing UI planes/text: same wording and game state across styles.
    cam.data.lens=50; bpy.context.view_layer.update()
    ui_bg=mat('UI background',s['panel']); ui_ac=mat('UI accent',s['accent']); ui_gold=mat('UI score',s['gold']); ui_text=mat('UI ink', '#fff3d4' if s['hero']=='storybook' else '#25362f'); ui_white=mat('UI pale','#fffaf0')
    try: font=bpy.data.fonts.load(FONT)
    except: font=None
    # Banners live just in front of the board, in screen space.
    cam_obj('HUD | title card',cam,(-4.85,3.82,-8),ui_bg,6.65,.90)
    cam_text('HUD | game title','小王子・力學倉庫',cam,(-4.53,3.84,-7.98),.64,ui_white,font)
    cam_obj('HUD | score card',cam,(4.4,3.82,-8),ui_bg,4.7,.90)
    cam_text('HUD | level','第 1 關｜力的種類',cam,(2.25,4.01,-7.98),.48,ui_white,font)
    cam_text('HUD | score','本關得分  240',cam,(2.25,3.63,-7.98),.46,ui_gold,font)
    cam_obj('HUD | rule badge',cam,(-3.9,-3.92,-8),ui_bg,6.0,.84)
    cam_text('HUD | rule','推箱只能推，不能拉',cam,(-5.55,-3.94,-7.98),.58,ui_white,font)
    cam_obj('HUD | task badge',cam,(4.15,-3.92,-8),ui_ac,5.2,.84)
    cam_text('HUD | task','任務卡  3 / 3   ✓',cam,(2.05,-3.94,-7.98),.53,ui_text,font)
    # Identical force arrows float on three tiles: push direction and contact cause.
    for i,(x,y) in enumerate([(-2,0),(0,-1),(2,0)],1):
        cube(f'Force arrow {i} | shaft',(x,y-.12,.145),(.09,.36,.035),mats['gold'],.01)
        cone(f'Force arrow {i} | head',(x,y+.1,.17),.17,0,.25,mats['gold'],4).rotation_euler.x=-math.pi/2
    scene=bpy.context.scene; scene.render.engine='BLENDER_WORKBENCH'; scene.render.resolution_x=1440; scene.render.resolution_y=810; scene.render.resolution_percentage=100
    scene.render.image_settings.file_format='PNG'; scene.view_settings.view_transform='AgX'; scene.render.filepath=os.path.join(OUT,s['id']+'.png')
    scene.render.resolution_percentage=100
    scene.display.shading.light='FLAT'; scene.display.shading.color_type='MATERIAL'; scene.display.shading.background_type='WORLD'; scene.display.shading.show_shadows=True; scene.display.shading.show_cavity=True; scene.display.shading.cavity_type='WORLD'; scene.display.shading.show_specular_highlight=True
    scene.camera.data.lens=50
    # Configure a clean material preview look.
    scene.render.film_transparent=False
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(__file__),s['id']+'.blend'))
    bpy.ops.render.render(write_still=True)

for st in STYLES: build(st)
