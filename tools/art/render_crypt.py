"""Render original dungeon set in Blender (no generative-image model).
Run: blender -b -t 6 --python tools/art/render_crypt.py -- /path/to/brick.png
Optional texture: original user-supplied SBS Brick 2 center tile.
"""
import bpy, math, random, sys
from pathlib import Path
from mathutils import Vector

rng = random.Random(48)
root = Path(__file__).resolve().parents[2]
out = root / "assets/dungeon"
out.mkdir(parents=True, exist_ok=True)
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 48
scene.cycles.use_denoising = False
scene.render.resolution_x = 576
scene.render.resolution_y = 640
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGB"
scene.render.image_settings.compression = 85
scene.world.use_nodes = True
bg = scene.world.node_tree.nodes.get("Background")
bg.inputs[0].default_value = (.12,.15,.19,1)
bg.inputs[1].default_value = .09
scene.view_settings.view_transform = "AgX" if bpy.app.version >= (4,0,0) else "Filmic"
scene.view_settings.exposure = .55

def material(name, base, rough=.84, stone=False):
    m = bpy.data.materials.new(name); m.use_nodes = True
    n=m.node_tree.nodes; l=m.node_tree.links
    p=n.get("Principled BSDF"); p.inputs["Base Color"].default_value=(*base,1);p.inputs["Roughness"].default_value=rough
    if stone:
        coord=n.new("ShaderNodeTexCoord")
        noise=n.new("ShaderNodeTexNoise");noise.inputs["Scale"].default_value=9;noise.inputs["Detail"].default_value=5;noise.inputs["Roughness"].default_value=.8
        l.new(coord.outputs["Object"],noise.inputs["Vector"])
        ramp=n.new("ShaderNodeValToRGB");ramp.color_ramp.elements[0].position=.18;ramp.color_ramp.elements[0].color=tuple(v*.24 for v in base)+(1,);ramp.color_ramp.elements[1].position=.82;ramp.color_ramp.elements[1].color=tuple(v*1.65 for v in base)+(1,)
        l.new(noise.outputs["Fac"],ramp.inputs[0])
        l.new(ramp.outputs[0],p.inputs["Base Color"])
        fine=n.new("ShaderNodeTexNoise");fine.inputs["Scale"].default_value=65;fine.inputs["Detail"].default_value=3;l.new(coord.outputs["Object"],fine.inputs["Vector"])
        bump=n.new("ShaderNodeBump");bump.inputs["Strength"].default_value=.58;bump.inputs["Distance"].default_value=.075;l.new(fine.outputs["Fac"],bump.inputs["Height"]);l.new(bump.outputs["Normal"],p.inputs["Normal"])
        if args and Path(args[0]).is_file() and name.startswith("Masonry"):
            image=n.new("ShaderNodeTexImage");image.image=bpy.data.images.load(args[0],check_existing=True);image.projection="BOX";image.projection_blend=.25
            l.new(coord.outputs["Object"],image.inputs["Vector"])
            mix=n.new("ShaderNodeMixRGB");mix.blend_type="MULTIPLY";mix.inputs[0].default_value=.55
            l.new(ramp.outputs[0],mix.inputs[1]);l.new(image.outputs["Color"],mix.inputs[2]);l.new(mix.outputs[0],p.inputs["Base Color"])
    return m

masonry=[material("Masonry %d"%i,(v,v*.91,v*.78),stone=True) for i,v in enumerate((.22,.26,.30,.34,.39))]
floor=[material("Flagstone %d"%i,(v,v*.98,v*.87),stone=True) for i,v in enumerate((.16,.21,.26,.31))]
mortar=material("Dark mortar",(.045,.043,.037),stone=True)
iron=material("Oxidised iron",(.055,.055,.046),.64)
wood=material("Old timber",(.16,.083,.038),stone=True)
bone=material("Old ivory",(.52,.43,.28),stone=True)
cloth=material("Worn black cloak",(.055,.063,.067),stone=True)
leather=material("Brown leather",(.13,.075,.041),stone=True)
flame=bpy.data.materials.new("Ember");flame.use_nodes=True
p=flame.node_tree.nodes.get("Principled BSDF")
p.inputs["Base Color"].default_value=(1,.42,.06,1)
p.inputs["Emission Color" if bpy.app.version >= (4,0,0) else "Emission"].default_value=(1,.33,.055,1)
p.inputs["Emission Strength"].default_value=5

def block(name, loc, dims, mat, bevel=.035, angle=0):
    dx,dy,dz=(v/2 for v in dims)
    verts=[(-dx,-dy,-dz),(dx,-dy,-dz),(dx,dy,-dz),(-dx,dy,-dz),
           (-dx,-dy,dz),(dx,-dy,dz),(dx,dy,dz),(-dx,dy,dz)]
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)])
    mesh.update()
    o=bpy.data.objects.new(name,mesh);scene.collection.objects.link(o);o.location=loc
    o.rotation_euler.y=angle
    o.data.materials.append(mat)
    if bevel:
        b=o.modifiers.new("Worn edges","BEVEL");b.width=bevel;b.segments=2
        o.modifiers.new("Normals","WEIGHTED_NORMAL")
    return o

def sphere(name,loc,scale,mat,segments=12):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments,ring_count=8,location=loc)
    o=bpy.context.object;o.name=name;o.scale=scale;o.data.materials.append(mat)
    for p in o.data.polygons:p.use_smooth=True
    return o

def rod(name,a,b,r,mat,r2=None,verts=12):
    a,b=Vector(a),Vector(b); d=b-a
    bpy.ops.mesh.primitive_cone_add(vertices=verts,radius1=r,radius2=r if r2 is None else r2,depth=d.length,location=(a+b)/2)
    o=bpy.context.object;o.name=name;o.rotation_euler=d.to_track_quat("Z","Y").to_euler();o.data.materials.append(mat)
    return o

def point(name,loc,power,color,r=.18):
    d=bpy.data.lights.new(name,"POINT");d.energy=power;d.color=color;d.shadow_soft_size=r
    o=bpy.data.objects.new(name,d);scene.collection.objects.link(o);o.location=loc;return o

# Straight stone passage with a low semicircular ceiling and individually modeled masonry.
block("Floor base",(0,9,-.17),(5,24,.3),mortar)
for y in range(-2,22):
    for i in range(4):
        x=-1.5+i
        block("Flagstone",(x+rng.uniform(-.02,.02),y+.5,rng.uniform(-.02,.01)),(.96,.96,.15),rng.choice(floor),.035)
for sign in (-1,1):
    block("Wall backing",(sign*2.18,9,1.25),(.45,24,2.7),mortar,0)
    for row in range(5):
        for k in range(-2,21):
            y=k+(.5 if row%2 else 0)
            block("Stone course",(sign*2.01,y, .245+row*.46),(.40,.96,.43),rng.choice(masonry),.055)
# Barrel vault, segmented masonry follows the curve.
for y in range(-2,21):
    for j in range(12):
        a=(j+.5)*math.pi/12
        r=2.07
        block("Vault stone",(r*math.cos(a),y+.5,2.33+r*math.sin(a)),(.38,.96,.55),rng.choice(masonry),.025,angle=math.pi/2-a)
for y in (2.8,7.9,13.0,18.1):
    for s in (-1,1):
        for z in (.25,.75,1.25,1.75,2.25):
            block("Arch pier",(s*1.84,y,z),(.50,.65,.48),rng.choice(masonry),.04)
    for j in range(13):
        a=(j+.5)*math.pi/13
        block("Arch voussoir",(1.86*math.cos(a),y,2.30+1.86*math.sin(a)),(.49,.66,.48),rng.choice(masonry),.035,angle=math.pi/2-a)
# Far gate/door and rubble.
block("End wall",(0,20.4,2.05),(4.3,.55,4.25),mortar)
for i in range(9):
    x=(i-4)*.35
    block("Gate plank",(x,20.02,1.65),(.33,.16,3.1),wood,.023)
for z in (.62,2.42):block("Gate band",(0,19.9,z),(3.2,.18,.15),iron,.012)
for y,s in [(1.6,-1),(5.8,1),(10.9,-1),(16.4,1)]:
    x=s*1.70
    block("Sconce plate",(s*1.91,y,1.90),(.17,.24,.46),iron)
    rod("Sconce arm",(s*1.88,y,1.75),(x,y,2.00),.045,iron)
    rod("Torch bracket",(x,y,1.92),(x,y,2.17),.115,iron,.18)
    sphere("Ember core",(x,y,2.25),(.09,.09,.22),flame)
    point("Firelight",(x-s*.18,y,2.37),135,(1,.50,.19),.23)
for i in range(34):
    x=rng.choice((-1,1))*rng.uniform(1.37,1.83);y=rng.uniform(0,18)
    block("Fallen chips",(x,y,.07),(rng.uniform(.12,.30),rng.uniform(.1,.35),rng.uniform(.11,.23)),rng.choice(masonry),.025)
point("Soft reflected light",(0,0,2.3),80,(.55,.65,.83),.7)
point("Depth light",(0,17,2.7),35,(.37,.48,.62),.5)
bpy.ops.object.camera_add(location=(0,0,1.58))
cam=bpy.context.object;scene.camera=cam;cam.data.lens=25
def camera(loc,target,lens=25):
    cam.location=loc;cam.rotation_euler=(Vector(target)-cam.location).to_track_quat("-Z","Y").to_euler();cam.data.lens=lens
def render(name):
    scene.render.filepath=str(out/(name+".png"));bpy.ops.render.render(write_still=True)
if "--combat-only" not in args:
    camera((0,-.45,1.60),(0,12,1.78));render("crypt_corridor_01")
    camera((.13,3.35,1.57),(-.07,14,1.8));render("crypt_corridor_02")
# Original rough silhouette combat mockup: a cloaked adventurer from behind
# and an armored guardian, not a representation of any named character/class.
def hooded(x,y):
    for s in (-1,1):
        rod("Traveler boot",(x+s*.18,y,.09),(x+s*.18,y,.46),.11,leather,.09)
        block("Traveler sole",(x+s*.18,y+.025,.075),(.21,.33,.13),leather,.035)
    rod("Cloak hem",(x,y,.40),(x,y,1.36),.43,cloth,.32,10)
    sphere("Shoulders",(x,y,1.38),(.46,.24,.28),cloth)
    sphere("Hood",(x,y,1.70),(.25,.22,.32),cloth)
    rod("Left arm",(x-.35,y,1.38),(x-.48,y+.06,.91),.13,leather,.09)
    rod("Right arm",(x+.35,y,1.37),(x+.48,y+.20,1.07),.13,leather,.09)
    rod("Weapon hilt",(x+.48,y+.2,.94),(x+.48,y+.2,1.21),.045,wood)
    rod("Blade",(x+.48,y+.2,1.21),(x+.7,y+.28,2.16),.055,iron,.005,4)
    block("Cloak strap",(x,y-.24,1.34),(.48,.04,.075),leather)
def guardian(x,y):
    for s in (-1,1):
        rod("Greave",(x+s*.18,y,.12),(x+s*.16,y,.63),.083,iron)
        rod("Thigh",(x+s*.16,y,.63),(x+s*.14,y,1.02),.102,bone)
        block("Foot",(x+s*.18,y-.08,.10),(.16,.29,.16),iron)
        rod("Upper arm",(x+s*.32,y,1.47),(x+s*.47,y-.04,1.15),.08,bone)
        rod("Forearm",(x+s*.47,y-.04,1.15),(x+s*.43,y-.24,.89),.075,iron)
        sphere("Shoulder guard",(x+s*.29,y,1.45),(.19,.17,.14),iron)
    rod("Armored torso",(x,y,1.02),(x,y,1.5),.26,iron,.34,10)
    sphere("Helmet",(x,y,1.72),(.23,.19,.26),iron)
    block("Visor",(x,y-.183,1.74),(.24,.06,.055),mortar,.012)
    for s in (-1,1):sphere("Eye",(x+s*.065,y-.22,1.74),(.025,.02,.02),flame)
    rod("Neck",(x,y,1.44),(x,y,1.65),.09,bone)
    rod("Polearm shaft",(x+.46,y-.24,.12),(x+.46,y-.24,2.32),.035,wood)
    rod("Polearm point",(x+.46,y-.24,2.32),(x+.46,y-.24,2.73),.09,iron,0,4)
hooded(-.65,1.35);guardian(.40,5.20)
point("Warm combat rim",(-.05,2.4,2.1),110,(1,.58,.27),.35)
point("Guardian fill",(.5,4.1,2.6),85,(.65,.76,1),.4)
camera((-.05,-1.78,1.75),(.0,5.7,1.08),24);render("crypt_combat")
