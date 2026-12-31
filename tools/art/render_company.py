"""Original modeled character placeholders and refuge scene. No AI-image model.
Blender 4.3+: blender -b -t 6 --python tools/art/render_company.py
"""
import bpy, math, random, sys
from mathutils import Vector
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/"assets/company"
OUT.mkdir(parents=True,exist_ok=True)
R=random.Random(902)
scene=bpy.context.scene
scene.render.engine="CYCLES"
scene.cycles.samples=36
scene.cycles.use_denoising=False
scene.render.image_settings.file_format="PNG"
scene.render.image_settings.color_mode="RGBA"
scene.render.image_settings.compression=75
scene.render.resolution_percentage=100
scene.view_settings.view_transform="AgX"
scene.view_settings.exposure=.1

def wipe():
    for o in list(bpy.data.objects):bpy.data.objects.remove(o,do_unlink=True)
    scene.world=bpy.data.worlds.new("Night ambient")
    scene.world.use_nodes=True
    n=scene.world.node_tree.nodes.get("Background")
    n.inputs[0].default_value=(.13,.16,.21,1)
    n.inputs[1].default_value=.16

def mat(name,col,metal=0,rough=.75,grain=0):
    m=bpy.data.materials.get(name)
    if m:return m
    m=bpy.data.materials.new(name);m.use_nodes=True
    ns=m.node_tree.nodes; links=m.node_tree.links
    p=ns.get("Principled BSDF");p.inputs["Base Color"].default_value=(*col,1);p.inputs["Metallic"].default_value=metal;p.inputs["Roughness"].default_value=rough
    if grain:
        tex=ns.new("ShaderNodeTexNoise");tex.inputs["Scale"].default_value=30;tex.inputs["Detail"].default_value=3
        ramp=ns.new("ShaderNodeValToRGB");ramp.color_ramp.elements[0].color=tuple(v*.60 for v in col)+(1,);ramp.color_ramp.elements[1].color=tuple(v*1.25 for v in col)+(1,)
        links.new(tex.outputs["Fac"],ramp.inputs[0]);links.new(ramp.outputs[0],p.inputs["Base Color"])
        b=ns.new("ShaderNodeBump");b.inputs["Strength"].default_value=.35;b.inputs["Distance"].default_value=grain*.12;links.new(tex.outputs["Fac"],b.inputs["Height"]);links.new(b.outputs["Normal"],p.inputs["Normal"])
    return m
steel=mat("Battered iron",(.13,.16,.18),.82,.46,.035)
edge=mat("Steel edges",(.29,.31,.32),.82,.36,.014)
gold=mat("Tarnished brass",(.39,.23,.08),.68,.45,.024)
chain=mat("Dark mail",(.087,.091,.094),.5,.67,.075)
cloth=mat("Charcoal wool",(.048,.057,.064),0,.95,.05)
red=mat("Oxblood wool",(.19,.037,.028),0,.92,.07)
blue=mat("Aged indigo fabric",(.055,.10,.16),0,.89,.05)
leather=mat("Worn hide",(.15,.083,.047),0,.9,.055)
dark=mat("Blackened leather",(.06,.041,.028),0,.9,.04)
skin=mat("Weathered skin",(.34,.20,.13),0,.81,.025)
wood=mat("Dark oak",(.15,.073,.032),0,.84,.09)
stone=[mat("Stone %d"%i,(v,v*.94,v*.81),0,.90,.12) for i,v in enumerate((.10,.145,.19,.23))]
mortar=mat("Mortar",(.035,.032,.029))
black=mat("Unlit slit",(.006,.007,.008))
parch=mat("Parchment",(.56,.42,.25),0,.9,.04)
wax=mat("Old wax",(.62,.53,.33))
crystal=mat("Quartz",(.12,.28,.36),.36,.25)
em=bpy.data.materials.new("Flame");em.use_nodes=True;p=em.node_tree.nodes.get("Principled BSDF");p.inputs["Base Color"].default_value=(1,.44,.1,1);p.inputs["Emission Color"].default_value=(1,.32,.07,1);p.inputs["Emission Strength"].default_value=6

def mesh(name,verts,faces,material):
    me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
    o=bpy.data.objects.new(name,me);scene.collection.objects.link(o);o.data.materials.append(material);return o
def bevel(o,w=.012):
    b=o.modifiers.new("Worn edge","BEVEL");b.width=w;b.segments=2
    o.modifiers.new("Face normals","WEIGHTED_NORMAL");return o
def block(name,loc,dims,material,b=.015):
    x,y,z=(d/2 for d in dims)
    o=mesh(name,[(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],material);o.location=loc
    return bevel(o,b) if b else o
def ball(name,loc,scale,material,seg=20):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=12,location=loc)
    o=bpy.context.object;o.name=name;o.scale=scale;o.data.materials.append(material)
    for p in o.data.polygons:p.use_smooth=True
    return o
def rod(name,a,b,r1,material,r2=None,n=12):
    a,b=Vector(a),Vector(b);d=b-a
    bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r1,radius2=r1 if r2 is None else r2,depth=d.length,location=(a+b)*.5)
    o=bpy.context.object;o.name=name;o.rotation_euler=d.to_track_quat("Z","Y").to_euler();o.data.materials.append(material);return o
def rings(name,levels,material,n=16,fold=0,closed=True):
    # (z, center x, center y, radius x, radius y). Rings provide fabric folds.
    v=[]
    for j,(z,cx,cy,rx,ry) in enumerate(levels):
        for i in range(n):
            a=2*math.pi*i/n;k=1+fold*math.sin(i*2.9+j*.47)
            v.append((cx+rx*math.cos(a)*k,cy+ry*math.sin(a)*k,z))
    f=[]
    for j in range(len(levels)-1):
        for i in range(n):f.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    if closed:f.extend([tuple(range(n-1,-1,-1)),tuple((len(levels)-1)*n+i for i in range(n))])
    return mesh(name,v,f,material)
def cape(z0,z1,width,material,depth=.18):
    v=[];n=19
    for j in range(7):
        t=j/6
        for i in range(n):
            a=(i/(n-1)-.5)*math.pi
            w=width*(.65+.35*t)
            v.append((math.sin(a)*w,depth+.16*math.cos(a)+.025*math.sin(i*2.4+t*3),z1-(z1-z0)*t-.025*math.cos(i*2.1)*t))
    f=[(j*n+i,j*n+i+1,(j+1)*n+i+1,(j+1)*n+i) for j in range(6) for i in range(n-1)]
    o=mesh("Folded cloak",v,f,material);solid=o.modifiers.new("Cloth thickness","SOLIDIFY");solid.thickness=.024
    return o
def light(name,loc,col,power,size=1):
    d=bpy.data.lights.new(name,"AREA");d.color=col;d.energy=power;d.shape="DISK";d.size=size
    o=bpy.data.objects.new(name,d);scene.collection.objects.link(o);o.location=loc;o.rotation_euler=(Vector((0,0,1.1))-o.location).to_track_quat("-Z","Y").to_euler()
    return o
def point(loc,power,col=(1,.44,.13)):
    d=bpy.data.lights.new("Candle glow","POINT");d.energy=power;d.color=col;d.shadow_soft_size=.12
    o=bpy.data.objects.new("Candle glow",d);scene.collection.objects.link(o);o.location=loc
def camera(loc,target,scale):
    d=bpy.data.cameras.new("Portrait camera");o=bpy.data.objects.new("Portrait camera",d);scene.collection.objects.link(o)
    o.location=loc;o.rotation_euler=(Vector(target)-o.location).to_track_quat("-Z","Y").to_euler();d.type="ORTHO";d.ortho_scale=scale;scene.camera=o
def render(name,w,h,transparent=False):
    scene.render.resolution_x=w;scene.render.resolution_y=h
    scene.render.film_transparent=transparent;scene.render.image_settings.color_mode="RGBA" if transparent else "RGB"
    scene.render.filepath=str(OUT/(name+".png"));bpy.ops.render.render(write_still=True)

def character(kind,seated=False):
    # Human-sized, stylized silhouette. All poses are modeled, not rig animations.
    start=set(bpy.data.objects)
    dy=.27 if seated else 0
    hip=.86 if seated else 1.02
    shoulder=hip+.60; head=shoulder+.26
    body=steel if kind=="knight" else (blue if kind=="mage" else leather)
    under=chain if kind=="knight" else cloth
    # Silhouette, tapering breastplate/coat.
    rings("Chest and waist",[(hip-.07,0,dy,.245,.16),(hip+.13,0,dy,.225,.15),(shoulder-.13,0,dy,.35,.208),(shoulder,0,dy,.30,.17)],body,18,0 if kind=="knight" else .07)
    rings("Waist belt",[(hip+.035,0,dy,.26,.195),(hip+.105,0,dy,.26,.195)],dark,16)
    block("Belt clasp",(0,dy-.195,hip+.07),(.105,.055,.07),gold)
    if kind=="knight":
        for i in range(3):
            z=hip-.15+i*.09
            rings("Segmented fauld",[(z,0,dy,.30-i*.02,.20),(z+.1,0,dy,.285-i*.02,.19)],steel,16)
        # Angular breastplate spine and edged collar.
        rod("Breastplate ridge",(0,dy-.215,hip+.19),(0,dy-.19,shoulder-.03),.026,edge,.008,4)
        rings("Gorget",[(shoulder-.025,0,dy,.185,.145),(shoulder+.13,0,dy,.14,.12)],steel,18)
    else:
        cape((hip-.36 if seated else .12),shoulder,.40,blue if kind=="mage" else cloth,dy+.16)
        rings("Coat skirt",[(hip-.28,0,dy-.04,.37,.23),(hip+.08,0,dy,.26,.17)],blue if kind=="mage" else cloth,20,.12)
    for side in (-1,1):
        x=side*.15
        knee=(x,dy-.47,.55) if seated else (x,dy-.035,.57)
        ankle=(x,dy-.49,.14) if seated else (x,dy-.045,.13)
        rod("Thigh",(x,dy,hip),knee,.105,under,.086)
        rod("Calf",knee,ankle,.092,steel if kind=="knight" else dark,.07)
        if kind!="mage":ball("Knee guard",knee,(.106,.105,.09),steel if kind=="knight" else leather,12)
        block("Boot",(x,ankle[1]-.08,.10),(.19,.29,.17),dark,.060)
        if kind=="knight":rod("Greave front",(x,ankle[1]-.093,.18),(x,knee[1]-.08,.50),.041,edge,.045,6)
        shoulder_pt=(side*.30,dy,shoulder-.075)
        elbow=(side*.39,dy-.17,shoulder-.31)
        hand=(side*.34,dy-.65,hip+.40) if seated else (side*.39,dy-.20,hip+.00)
        rod("Upper sleeve",shoulder_pt,elbow,.115,under,.095)
        ball("Pauldron" if kind=="knight" else "Gathered sleeve",shoulder_pt,
            (.175,.18,.105) if kind=="knight" else (.116,.128,.107),steel if kind=="knight" else body,12)
        if kind=="knight":
            ball("Shoulder lame",(side*.34,dy,shoulder-.15),(.145,.150,.074),edge,12)
        rod("Bracer",elbow,hand,.086,steel if kind=="knight" else leather,.069)
        ball("Gloved hand",hand,(.08,.07,.089),dark)
    rod("Neck",(0,dy,shoulder),(0,dy,head-.1),.092,chain if kind=="knight" else dark)
    if kind=="knight":
        rings("Closed helm",[(head-.14,0,dy,.145,.145),(head-.08,0,dy-.025,.183,.18),(head+.08,0,dy,.178,.167),(head+.17,0,dy,.095,.105),(head+.20,0,dy,.018,.021)],steel,20)
        block("Dark visor",(0,dy-.181,head+.024),(.265,.028,.036),black,.004)
        rod("Visor brow",(-.14,dy-.171,head+.072),(.14,dy-.171,head+.072),.022,edge,.022,6)
        for x in (-.085,-.043,0,.043,.085):block("Vent",(x,dy-.177,head-.064),(.016,.015,.044),black,.002)
        rod("Helmet crest",(0,dy-.13,head+.16),(0,dy-.12,head+.21),.014,gold)
        cape(hip-.27 if seated else .20,shoulder,.36,red,dy+.17)
    else:
        # Hollow shadowed cowl with face kept in shade.
        hood_mat=blue if kind=="mage" else cloth
        rings("Draped cowl",[(head-.16,0,dy,.125,.13),(head-.07,0,dy+.012,.20,.17),
            (head+.075,0,dy+.012,.19,.16),(head+.18,0,dy+.045,.125,.12),
            (head+.26,0,dy+.07,.022,.03)],hood_mat,18,.06)
        # Recessed, angular shadowed mask (instead of an exposed toy-like face).
        verts=[(-.127,dy-.154,head+.045),(0,dy-.177,head+.123),(.127,dy-.154,head+.045),
            (.103,dy-.163,head-.09),(0,dy-.176,head-.14),(-.103,dy-.163,head-.09)]
        mask=mesh("Shadowed face opening",verts,[tuple(range(6))],black)
        so=mask.modifiers.new("Recess", "SOLIDIFY");so.thickness=.012
        for x in (-.052,.052):
            block("Shadowed eye",(x,dy-.172,head+.005),(.033,.009,.009),dark,.002)
        if kind=="mage":
            goldband=rings("Embroidered neck",[(shoulder,0,dy,.192,.154),(shoulder+.035,0,dy,.192,.154)],gold,20)
            # Robe front panels and medallion.
            for x in (-.13,.13):
                block("Robe trim",(x,dy-.173,hip+.26),(.029,.023,.40),gold,.003)
            ball("Amulet",(0,dy-.212,shoulder-.20),(.052,.022,.055),crystal)
            if not seated:rings("Long robe",[(.12,0,dy,.405,.285),(.64,0,dy,.34,.25),(hip+.1,0,dy,.225,.16)],blue,24,.12)
        else:
            strap=block("Diagonal leather strap",(0,dy-.215,hip+.34),(.08,.035,.55),dark);strap.rotation_euler.y=.53
            for side in (-1,1):
                ball("Utility pouch",(side*.24,dy-.09,hip-.06),(.087,.069,.11),leather)
    if not seated:
        if kind=="knight":
            # Grounded longsword held beside the body.
            x=.42;y=-.26
            rod("Longsword grip",(x,y,.96),(x,y,1.10),.028,dark)
            rod("Crossguard",(x-.14,y,.96),(x+.14,y,.96),.027,gold,.027,8)
            rod("Longsword blade",(x,y,.94),(x+.075,y,.075),.060,edge,.006,4)
            # Tall shield, rim and dark red inset.
            verts=[(-.29,-.30,1.40),(-.62,-.30,1.34),(-.66,-.30,.99),(-.47,-.30,.70),(-.25,-.30,.99),(-.22,-.30,1.34)]
            shield=mesh("Heater shield",verts,[tuple(range(6))],steel);so=shield.modifiers.new("Shield thickness","SOLIDIFY");so.thickness=.05
            center=Vector((-.43,-.335,1.09))
            inset=[tuple(center+(Vector(v)-Vector((-.43,-.30,1.09)))*.83) for v in verts]
            mesh("Shield face",inset,[tuple(range(6))],red)
            ball("Shield boss",(-.43,-.36,1.09),(.075,.04,.079),gold)
        elif kind=="rogue":
            for side in (-1,1):
                x=side*.39
                rod("Dagger grip",(x,-.21,.94),(x,-.21,1.03),.024,dark)
                rod("Dagger",(x,-.21,.94),(x+side*.12,-.28,.68),.046,edge,.003,4)
                rod("Dagger guard",(x-.067,-.21,.94),(x+.067,-.21,.94),.015,gold)
        else:
            x=.43
            rod("Staff",(x,-.19,.05),(x,-.19,2.12),.038,wood,.03,9)
            rod("Staff collar",(x,-.19,1.94),(x,-.19,2.08),.055,gold,.067,8)
            ball("Staff stone",(x,-.19,2.15),(.105,.085,.16),crystal,8)
    return [o for o in bpy.data.objects if o not in start]

def standing(kind):
    wipe();character(kind)
    light("Warm key",(-2.3,-3.8,3.2),(1,.69,.42),260,1.9)
    light("Moon rim",(1.7,2.5,2.8),(.44,.59,1),300,1.6)
    light("Face fill",(1.4,-3,1.5),(.73,.82,1),55,2.1)
    camera((1.58,-6,1.32),(0,0,1.16),2.52)
    render("hero_"+kind,560,900,True)

def hall():
    block("Stone ground",(0,1,-.13),(8,9,.26),mortar)
    for i in range(-4,5):
        for j in range(-4,5):block("Floor stone",(i*.92,j*.87,0),(.88,.83,.12),R.choice(stone),.035)
    block("Back wall",(0,2.5,1.8),(8,.35,4),mortar)
    for row in range(8):
        for i in range(-5,6):block("Wall block",(i*.90+(row%2)*.45,2.25,row*.44+.19),(.87,.25,.42),R.choice(stone),.035)
    for x in (-2.45,2.45):
        block("Oak post",(x,1.98,1.75),(.25,.27,3.5),wood,.032)
        block("Upper beam",(0,2.03,3.05),(5.3,.30,.27),wood,.025)
    # Iron barred arched recess and shelves in shadow.
    block("Fireplace shadow",(0,2.02,.93),(1.46,.13,1.77),black)
    for x in (-.84,.84):block("Mantel support",(x,1.91,.95),(.28,.31,1.90),stone[2],.045)
    block("Mantel shelf",(0,1.88,1.88),(2,.55,.20),stone[3],.03)
    for i in range(8):
        x=R.uniform(-.55,.55)
        log=block("Firewood",(x,1.88,.17),(.50,.18,.13),wood,.03);log.rotation_euler.z=R.uniform(-1,1)
        ball("Flame",(x,1.85,R.uniform(.23,.37)),(.055,.05,.12),em,10)
    point((0,1.58,.57),120)
    for x in (-1.78,1.78):
        for z in (.88,1.58):
            block("Wall shelf",(x,1.84,z),(1.08,.51,.11),wood)
            for i in range(4):
                bottle_x=x-.37+i*.24
                ball("Earthenware",(bottle_x,1.82,z+.18),(.085,.085,.14),dark if i%2 else leather)
                rod("Bottle neck",(bottle_x,1.82,z+.27),(bottle_x,1.82,z+.39),.045,wood)
    # Table, bench, books, mug, candle.
    for x in (-.91,.91):
        for y in (-1.06,-.22):block("Table leg",(x,y,.53),(.15,.15,1.06),wood,.025)
    for y in (-1.12,-.88,-.64,-.40,-.16):
        block("Oak plank",(0,y,1.12),(2.30,.225,.115),wood,.025)
    for x in (-.45,.45):block("Chair leg",(x,.36,.42),(.10,.10,.84),wood)
    block("Chair seat",(0,.25,.83),(1.05,.63,.13),wood)
    block("Chair back",(0,.58,1.24),(1.08,.13,.88),wood,.025)
    for x,y in ((-.79,-.65),(.77,-.54)):
        rod("Candle holder",(x,y,1.19),(x,y,1.25),.12,gold,.08)
        rod("Candle",(x,y,1.25),(x,y,1.48),.05,wax)
        ball("Flame",(x,y,1.54),(.022,.022,.072),em,10);point((x,y,1.57),24)
    block("Closed ledger",(-.40,-.90,1.20),(.43,.30,.075),leather)
    block("Ledger paper",(-.40,-.92,1.23),(.40,.25,.029),parch)
    rod("Pewter mug",(.40,-.81,1.18),(.40,-.81,1.39),.105,steel,.13)
    ball("Mug dark interior",(.40,-.81,1.39),(.109,.109,.008),black)
    for i in range(7):rod("Coin",(.15+i*.045,-1.04,1.18),(.15+i*.045,-1.04,1.192),.038,gold)

def refuge(kind):
    wipe();hall()
    if kind!="empty":character(kind,True)
    light("Soft candle fill",(-2.1,-3.1,3.1),(1,.65,.34),105,2.0)
    light("Cold window spill",(2.4,-1.4,3.3),(.42,.58,.78),90,2.3)
    camera((.50,-5.6,2.10),(0,.12,1.2),3.35)
    render("refuge_"+kind,640,680)

def alcove():
    wipe()
    block("Backdrop floor",(0,0,-.11),(6,6,.2),mortar)
    for i in range(-3,4):
        for j in range(-3,4):block("Flagstone",(i*.78,j*.85,.01),(.74,.81,.10),R.choice(stone),.024)
    block("Masonry background",(0,1.45,2.0),(5,.35,4.0),mortar)
    for row in range(9):
        for i in range(-3,4):block("Wall courses",(i*.78+(row%2)*.39,1.20,.20+row*.43),(.74,.23,.40),R.choice(stone),.026)
    for s in (-1,1):
        for i in range(6):block("Pilaster",(s*1.00,.98,.28+i*.40),(.32,.45,.38),stone[1],.035)
    light("Cold ambient",(0,-3,2.6),(.46,.56,.72),70,2.4)
    light("Ember spill",(-2,-1,2.5),(1,.55,.24),85,1.3)
    camera((0,-6,1.4),(0,0,1.27),2.9);render("selector_alcove",560,900)
args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
names=set(args)
def wanted(name):return not names or name in names
if wanted("alcove"):alcove()
for cls in ("knight","rogue","mage"):
    if wanted(cls):standing(cls)
for cls in ("empty","knight","rogue","mage"):
    if wanted("refuge_"+cls):refuge(cls)
