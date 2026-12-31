"""Original dark-fantasy town diorama and location backgrounds (Blender 4.3+).
No generative-image model or third-party art. Run from repo root:
blender -b -t 6 --python tools/art/render_town.py [-- map|sanitarium|...]
The map build writes systems/town_layout.lua from projected scene coordinates.
"""
import bpy, math, random, sys
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/"assets/town"
OUT.mkdir(parents=True,exist_ok=True)
scene=bpy.context.scene
scene.render.engine="CYCLES"
scene.cycles.samples=28
scene.cycles.use_denoising=False
scene.render.image_settings.file_format="PNG"
scene.render.image_settings.color_mode="RGB"
scene.render.image_settings.compression=80
scene.render.resolution_percentage=100
scene.view_settings.view_transform="AgX"
scene.view_settings.exposure=.10
R=random.Random(416)

def wipe():
    for o in list(bpy.data.objects):bpy.data.objects.remove(o,do_unlink=True)
    scene.world=bpy.data.worlds.new("Night")
    scene.world.use_nodes=True
    p=scene.world.node_tree.nodes.get("Background")
    p.inputs[0].default_value=(.20,.24,.32,1)
    p.inputs[1].default_value=.18

def mat(name,c,metal=0,rough=.83,texture=.0):
    m=bpy.data.materials.get(name)
    if m:return m
    m=bpy.data.materials.new(name);m.use_nodes=True
    ns=m.node_tree.nodes;l=m.node_tree.links;p=ns.get("Principled BSDF")
    p.inputs["Base Color"].default_value=(*c,1);p.inputs["Metallic"].default_value=metal;p.inputs["Roughness"].default_value=rough
    if texture:
        n=ns.new("ShaderNodeTexNoise");n.inputs["Scale"].default_value=6;n.inputs["Detail"].default_value=4
        ramp=ns.new("ShaderNodeValToRGB");ramp.color_ramp.elements[0].color=tuple(v*.55 for v in c)+(1,);ramp.color_ramp.elements[1].color=tuple(v*1.25 for v in c)+(1,)
        l.new(n.outputs["Fac"],ramp.inputs[0]);l.new(ramp.outputs[0],p.inputs["Base Color"])
        b=ns.new("ShaderNodeBump");b.inputs["Strength"].default_value=.25;b.inputs["Distance"].default_value=texture
        l.new(n.outputs["Fac"],b.inputs["Height"]);l.new(b.outputs["Normal"],p.inputs["Normal"])
    return m
ground=mat("Muddy grass",(.09,.095,.065),texture=.02)
path=mat("Worn path",(.18,.155,.12),texture=.018)
mortar=mat("Dark mortar",(.048,.048,.043))
stones=[mat("Ashlar "+str(i),(v,v*.96,v*.88),texture=.015) for i,v in enumerate((.12,.16,.21,.26))]
plaster=mat("Aged plaster",(.35,.30,.22),texture=.018)
pale=mat("Pale stone",(.32,.34,.30),texture=.012)
wood=mat("Oak",(.14,.078,.039),texture=.016)
darkwood=mat("Pitch wood",(.077,.050,.030),texture=.012)
iron=mat("Rough iron",(.14,.16,.17),.75,.48,.01)
brass=mat("Brass",(.39,.24,.09),.60,.45)
linen=mat("Linen",(.40,.36,.28),texture=.013)
red=mat("Oxblood",(.22,.065,.042),texture=.009)
blue=mat("Slate blue",(.065,.115,.17),texture=.009)
green=mat("Dull green",(.095,.16,.12),texture=.012)
violet=mat("Faded violet",(.13,.075,.15),texture=.01)
roofs=[mat(n,c,texture=.013) for n,c in [("Slate",(.10,.135,.16)),("Clay",(.23,.105,.065)),("Moss shingles",(.12,.155,.10)),("Brown shingles",(.14,.095,.075))]]
leaf=mat("Pine needles",(.045,.085,.065),texture=.01)
paper=mat("Old vellum",(.52,.43,.29),texture=.01)
black=mat("Shadow",(.018,.019,.019))
glass=mat("Dark blue bottle",(.055,.14,.16),.1,.32)
def emitting(name,color,power):
    m=bpy.data.materials.new(name);m.use_nodes=True;p=m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value=(*color,1);p.inputs["Emission Color"].default_value=(*color,1);p.inputs["Emission Strength"].default_value=power;return m
amber=emitting("Amber windows",(1,.48,.13),2.1)
coal=emitting("Glowing coals",(1,.18,.028),4.5)

def mesh(name,verts,faces,material):
    me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
    o=bpy.data.objects.new(name,me);scene.collection.objects.link(o);o.data.materials.append(material);return o
def box(name,loc,dims,material,b=.0):
    x,y,z=(d*.5 for d in dims)
    o=mesh(name,[(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],material);o.location=loc
    if b:
        mod=o.modifiers.new("Edge wear","BEVEL");mod.width=b;mod.segments=1
        o.modifiers.new("Weighted normals","WEIGHTED_NORMAL")
    return o
def rod(name,a,b,r1,material,r2=None,n=10):
    a,b=Vector(a),Vector(b);d=b-a;length=d.length
    r2=r1 if r2 is None else max(r2,.0005)
    verts=[(r*math.cos(i*2*math.pi/n),r*math.sin(i*2*math.pi/n),z)
        for r,z in ((r1,-length/2),(r2,length/2)) for i in range(n)]
    faces=[tuple(range(n-1,-1,-1)),tuple(n+i for i in range(n))]
    faces.extend((i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n))
    o=mesh(name,verts,faces,material);o.location=(a+b)*.5;o.rotation_euler=d.to_track_quat("Z","Y").to_euler()
    return o
def sphere(name,loc,scale,material,n=12):
    rows=7
    verts=[(math.sin(j*math.pi/rows)*math.cos(i*2*math.pi/n),math.sin(j*math.pi/rows)*math.sin(i*2*math.pi/n),math.cos(j*math.pi/rows))
        for j in range(1,rows) for i in range(n)]
    top=len(verts);verts.append((0,0,1));bottom=len(verts);verts.append((0,0,-1))
    faces=[(top,i,(i+1)%n) for i in range(n)]
    faces.extend((j*n+i,(j+1)*n+i,(j+1)*n+(i+1)%n,j*n+(i+1)%n) for j in range(rows-2) for i in range(n))
    faces.extend((bottom,(rows-2)*n+(i+1)%n,(rows-2)*n+i) for i in range(n))
    o=mesh(name,verts,faces,material);o.location=loc;o.scale=scale
    return o
def point(loc,power=16,color=(1,.48,.17),radius=.12):
    d=bpy.data.lights.new("Lantern","POINT");d.energy=power;d.color=color;d.shadow_soft_size=radius
    o=bpy.data.objects.new("Lantern",d);scene.collection.objects.link(o);o.location=loc
def area(loc,target,power,color,size):
    d=bpy.data.lights.new("Soft light","AREA");d.energy=power;d.color=color;d.shape="DISK";d.size=size
    o=bpy.data.objects.new("Soft light",d);scene.collection.objects.link(o);o.location=loc;o.rotation_euler=(Vector(target)-o.location).to_track_quat("-Z","Y").to_euler()
def sun():
    d=bpy.data.lights.new("Clouded moon","SUN");d.energy=.95;d.color=(.63,.74,1);d.angle=.18
    o=bpy.data.objects.new("Clouded moon",d);scene.collection.objects.link(o);o.rotation_euler=(.50,-.38,-.30)
def camera(loc,target,scale):
    d=bpy.data.cameras.new("Camera");o=bpy.data.objects.new("Camera",d);scene.collection.objects.link(o)
    o.location=loc;o.rotation_euler=(Vector(target)-o.location).to_track_quat("-Z","Y").to_euler();d.type="ORTHO";d.ortho_scale=scale;scene.camera=o
    return o
def render(name,w,h):
    scene.render.resolution_x=w;scene.render.resolution_y=h
    scene.render.filepath=str(OUT/(name+".png"));bpy.ops.render.render(write_still=True)

def window(x,y,z,w=.38,h=.47):
    box("Window recess",(x,y,z),(w+.075,.10,h+.08),darkwood,.018)
    box("Amber pane",(x,y-.057,z),(w,.018,h),amber)
    box("Window mullion",(x,y-.077,z),(.045,.028,h),darkwood)
    box("Window transom",(x,y-.077,z),(w,.027,.045),darkwood)
def lantern(x,y,z):
    box("Lantern body",(x,y,z),(.19,.16,.26),iron,.015)
    box("Lantern glow",(x,y-.09,z),(.123,.035,.17),amber)
    point((x,y-.21,z),9)
def roof(x,y,w,d,eave,rise,material):
    # Sloped roof sides, gable ends and raised shingle courses.
    w+=.27;d+=.28
    verts=[(x-w/2,y-d/2,eave),(x+w/2,y-d/2,eave),(x+w/2,y+d/2,eave),(x-w/2,y+d/2,eave),(x,y-d/2,eave+rise),(x,y+d/2,eave+rise)]
    mesh("Gabled roof",verts,[(0,4,5,3),(4,1,2,5),(0,1,4),(3,5,2)],material)
    rod("Ridge cap",(x,y-d/2-.02,eave+rise+.06),(x,y+d/2+.02,eave+rise+.06),.055,wood, .055,8)
    for side in (-1,1):
        for i in range(1,5):
            t=i/5;xx=x+side*w*.5*t;zz=eave+rise*(1-t)+.035
            rod("Roof shingle course",(xx,y-d/2,zz),(xx,y+d/2,zz),.025,material,n=6)
def house(x,y,w,d,h,wall,roofmat,rise=.85,timber=True,windows=2,chimney=False):
    box("Stone foundation",(x,y,.16),(w+.18,d+.18,.32),stones[1],.05)
    box("Building walls",(x,y,.3+h/2),(w,d,h),wall,.04)
    eave=.30+h
    if timber:
        for dx in (-w*.47,w*.47):
            box("Corner beam",(x+dx,y-d*.5-.028,.30+h/2),(.105,.13,h+.04),darkwood)
        for dz in (.30,eave-.12):
            box("Facade beam",(x,y-d*.5-.055,dz),(w,.14,.12),darkwood)
        if h>1.55:box("Floor beam",(x,y-d*.5-.055,.30+h*.54),(w,.12,.105),darkwood)
    for i in range(windows):
        k=(i-(windows-1)/2)
        window(x+k*w*.47,y-d*.5-.065,.30+h*.66,.36,.38)
    box("Entrance",(x,y-d*.5-.065,.62),(.48,.12,.70),darkwood,.018)
    box("Threshold",(x,y-d*.5-.15,.18),(.62,.31,.22),stones[2],.025)
    roof(x,y,w,d,eave,rise,roofmat)
    if chimney:
        box("Chimney",(x-w*.29,y+d*.13,eave+rise*.63),(.37,.40,1.45),stones[1],.025)
        box("Chimney cap",(x-w*.29,y+d*.13,eave+rise*.63+.73),(.47,.49,.12),stones[2])
    lantern(x+w*.37,y-d*.5-.13,.95)
def banner(x,y,z,color):
    rod("Banner rail",(x-.38,y,z+.30),(x+.38,y,z+.30),.045,wood)
    box("Banner",(x,y,z),(.53,.055,.59),color,.008)
    box("Banner clasp",(x,y-.038,z),(.08,.025,.31),brass)
def pine(x,y,h=2.0):
    rod("Trunk",(x,y,0),(x,y,h*.70),.085,darkwood)
    for f in (.28,.52,.73):
        rod("Pine crown",(x,y,h*f),(x,y,h*(f+.38)),h*(.25-.10*f),leaf,.02,7)
def barrel(x,y,z=0,scale=1):
    rod("Barrel",(x,y,z),(x,y,z+.62*scale),.23*scale,wood,.23*scale,12)
    for f in (.14,.50):rod("Iron hoop",(x,y,z+f*scale),(x,y,z+(f+.045)*scale),.245*scale,iron,.245*scale,12)
def crate(x,y,z=0,s=.48):
    box("Crate",(x,y,z+s/2),(s,s,s),wood,.02)
    for side in (-1,1):box("Crate slat",(x+side*s*.34,y-s*.51,z+s*.5),(.065,.035,s*.92),darkwood)
def wheel(x,y,z,r):
    # Axle along x, low-poly dark iron rim with wood spokes.
    rod("Wheel",(x-.05,y,z),(x+.05,y,z),r,darkwood,r,16)
    rod("Wheel rim",(x-.065,y,z),(x+.065,y,z),r*.93,wood,r*.93,16)
    for a in range(8):
        t=a*math.pi/4
        rod("Spoke",(x-.08,y,z),(x-.08,y+r*.88*math.cos(t),z+r*.88*math.sin(t)),.025,brass,n=6)
    rod("Hub",(x-.10,y,z),(x+.10,y,z),.09,iron)
def wagon(x,y,cover=linen):
    box("Wagon bed",(x,y,.61),(1.22,1.9,.30),wood,.035)
    box("Wagon body",(x,y,.98),(1.19,1.72,.58),darkwood,.03)
    # Curved canopy, recognizable silhouette.
    v=[]
    for cy in (y-.94,y+.94):
        for j in range(9):
            a=math.pi*j/8
            v.append((x+.74*math.cos(a),cy,1.22+.71*math.sin(a)))
    mesh("Canvas cover",v,[(i,i+1,9+i+1,9+i) for i in range(8)],cover)
    for side in (-1,1):
        for off in (-.63,.63):wheel(x+side*.71,y+off,.42,.40)
    rod("Tow shaft",(x-.36,y-.88,.56),(x-.36,y-1.77,.53),.045,wood)
    rod("Tow shaft",(x+.36,y-.88,.56),(x+.36,y-1.77,.53),.045,wood)
def grave(x,y):
    box("Grave plinth",(x,y,.09),(.51,.70,.18),stones[0],.025)
    box("Grave headstone",(x,y+.22,.38),(.37,.16,.65),stones[2],.05)
    box("Carved line",(x,y+.126,.43),(.21,.026,.043),mortar)
def stall(x,y,color):
    for dx in (-.62,.62):
        for dy in (-.45,.45):rod("Stall post",(x+dx,y+dy,.08),(x+dx,y+dy,1.27),.052,wood)
    box("Stall counter",(x,y,.62),(1.36,1.03,.12),wood,.02)
    for i in range(6):
        box("Awning stripe",(x-.56+i*.225,y,1.34),(.227,1.20,.11),color if i%2==0 else linen,.015)
    for i in range(3):sphere("Market goods",(x-.36+i*.36,y-.08,.78),(.14,.12,.12),red if i%2 else green)

# Map layout in world coordinates. Fourth row has a non-interactive fountain.
LOTS=[
    ("Chapel","chapel",-4.4,7.8),("Town Hall","town_hall",0,7.8),("Sanitarium","sanitarium",4.4,7.8),
    ("Guild","guild",-4.4,2.6),("Market","market",0,2.6),("Blacksmith","blacksmith",4.4,2.6),
    ("Tavern","tavern",-4.4,-2.6),("Inn","inn",0,-2.6),("Nomad Wagon","nomad_wagon",4.4,-2.6),
    ("Graveyard","graveyard",-4.4,-7.8),("Stagecoach","stagecoach",0,-7.8)]
def make_lot(key,x,y):
    if key=="chapel":
        house(x,y,2.15,2.2,1.65,stones[2],roofs[0],.95,False,1)
        box("Bell tower",(x,y+.42,2.66),(.91,.90,2.2),stones[2],.025)
        roof(x,y+.42,.98,1.0,3.77,.52,roofs[0])
        rod("Spire finial",(x,y+.42,4.25),(x,y+.42,4.62),.035,iron)
        rod("Spire cross",(x-.17,y+.42,4.46),(x+.17,y+.42,4.46),.035,iron)
        window(x,y-1.16,1.48,.43,.55)
    elif key=="town_hall":
        house(x,y,2.9,2.30,2.02,stones[2],roofs[1],.68,False,2)
        box("Council tower",(x,y+.35,2.98),(1.34,1.34,1.66),stones[2],.02)
        for side in (-1,1):
            for dy in (-.52,.52):box("Crenellation",(x+side*.55,y+.35+dy,3.89),(.29,.29,.40),stones[3])
        banner(x,y-1.25,1.96,red)
    elif key=="sanitarium":
        house(x,y,2.78,2.20,1.64,pale,roofs[2],.80,True,2)
        box("Sign panel",(x,y-1.18,1.52),(.68,.10,.58),wood,.03)
        box("Herbalist cross",(x,y-1.24,1.52),(.14,.035,.42),linen)
        box("Herbalist cross",(x,y-1.24,1.52),(.42,.035,.14),linen)
    elif key=="guild":
        house(x,y,2.72,2.28,1.95,plaster,roofs[0],.81,True,2)
        banner(x,y-1.22,1.73,blue)
        rod("Training post",(x+.99,y-1.54,.1),(x+.99,y-1.54,1.03),.085,wood)
        rod("Training cross",(x+.63,y-1.54,.77),(x+1.35,y-1.54,.77),.06,wood)
    elif key=="market":
        stall(x-.75,y+.24,red);stall(x+.75,y+.24,green)
        crate(x-.77,y-.78,0,.46);crate(x+.70,y-.76,0,.51);barrel(x,y+.88,0,.75)
    elif key=="blacksmith":
        house(x,y,2.50,2.30,1.49,stones[0],roofs[3],.64,False,1,True)
        box("Forge canopy",(x,y-1.42,1.32),(1.9,.87,.12),darkwood,.04)
        for dx in (-.86,.86):rod("Forge post",(x+dx,y-1.8,.12),(x+dx,y-1.8,1.3),.07,wood)
        box("Anvil base",(x+.45,y-1.53,.31),(.43,.43,.58),wood)
        box("Anvil",(x+.45,y-1.53,.66),(.53,.24,.21),iron,.025)
        box("Forge embers",(x-.5,y-1.51,.58),(.47,.40,.09),coal);point((x-.5,y-1.51,.76),32)
    elif key=="tavern":
        house(x,y,2.92,2.28,1.70,plaster,roofs[1],.87,True,2,True)
        rod("Hanging sign mount",(x+1.06,y-1.15,1.55),(x+1.06,y-1.75,1.55),.045,wood)
        box("Hanging tavern sign",(x+1.06,y-1.73,1.23),(.50,.13,.43),red,.025)
        barrel(x-1.05,y-1.50,0,.83)
    elif key=="inn":
        house(x,y,2.70,2.32,1.85,plaster,roofs[2],.80,True,2,True)
        box("Inn sign",(x,y-1.24,1.42),(.65,.11,.36),blue,.025)
        box("Bed sign",(x,y-1.31,1.38),(.46,.035,.10),linen)
        box("Bed sign head",(x-.20,y-1.31,1.49),(.065,.035,.28),linen)
    elif key=="nomad_wagon":
        wagon(x,y,violet);barrel(x+.9,y+.40,0,.74);crate(x-.91,y+.35,0,.48)
        lantern(x,y-.98,.98)
    elif key=="graveyard":
        for dx in (-.80,0,.80):
            for dy in (-.49,.49):grave(x+dx,y+dy)
        box("Cemetery wall",(x,y+1.12,.40),(2.78,.18,.80),stones[0],.025)
        for side in (-1,1):box("Cemetery post",(x+side*1.39,y-.9,.60),(.27,.26,1.18),stones[1],.035)
        rod("Cemetery lintel",(x-1.39,y-.9,1.2),(x+1.39,y-.9,1.2),.07,iron)
        pine(x-1.1,y+.85,1.7)
    elif key=="stagecoach":
        house(x-.60,y+.40,1.72,1.65,1.27,wood,roofs[3],.61,True,1)
        wagon(x+.62,y-.34,linen)
def fountain(x,y):
    rod("Well base",(x,y,.06),(x,y,.34),.76,stones[1],.76,18)
    rod("Dark water",(x,y,.34),(x,y,.36),.57,glass,.57,18)
    rod("Well column",(x,y,.36),(x,y,1.0),.14,stones[2],.17,10)
    sphere("Well ornament",(x,y,1.10),(.23,.23,.22),stones[3])
    for dx,dy in ((-1,-.65),(1,-.65),(-1,.65),(1,.65)):
        box("Bench",(x+dx,y+dy,.28),(.77,.25,.13),wood)
def map_scene():
    wipe();R.seed(416)
    box("Town ground",(0,0,-.28),(18.4,25,.56),ground)
    # Cobblestone routes between the lots, and connected plazas.
    for x in (-6.65,-2.20,2.20,6.65):
        box("North-south lane",(x,0,.03),(.80,22.0,.08),path)
        for j in range(-22,23):
            for i in (-.20,.20):
                box("Paving",(x+i,j*.48,.085),(.37,.44,.055),R.choice(stones),.025)
    for y in (-10.25,-5.20,0,5.20,10.25):
        box("East-west lane",(0,y,.035),(14.0,.85,.09),path)
        for j in range(-14,15):
            box("Paving",(j*.48,y,.08),(.45,.75,.05),R.choice(stones),.022)
    for name,key,x,y in LOTS:
        box("Worn lot",(x,y,.015),(3.25,3.45,.08),path,.03)
        make_lot(key,x,y)
        for side in (-1,1):
            if R.random()<.65:crate(x+side*1.43,y+1.52,0,.33)
        # Light at the approach to each estate.
        rod("Street lantern post",(x+1.55,y-1.75,.09),(x+1.55,y-1.75,1.02),.045,iron,n=8)
        lantern(x+1.55,y-1.75,1.03)
    fountain(4.4,-7.8)
    for side in (-1,1):
        x=side*7.1
        box("Town wall",(x,0,.45),(.35,22.8,.90),stones[0],.03)
        for y in range(-11,12,2):
            box("Wall pier",(x,y,.63),(.56,.56,1.26),stones[1],.04)
            box("Wall cap",(x,y,1.30),(.68,.68,.16),stones[2],.025)
        for j in range(11):
            y=-11+j*2.15+R.uniform(-.25,.25)
            pine(side*(7.8+R.uniform(.05,.55)),y,R.uniform(1.35,2.6))
    for x in (-5.5,-2.0,2.0,5.5):
        pine(x,11.5,R.uniform(1.7,2.1))
    sun();area((-9,-10,14),(0,0,0),1700,(1,.69,.40),12)
    cam=camera((0,-21,30),(0,0,.65),22.0)
    scene.render.resolution_x=720;scene.render.resolution_y=1080
    bpy.context.view_layer.update()
    # The button and label anchors derive from the SAME camera used to render.
    # GUI coordinates use bottom-left origin, just like this projection.
    lines=["-- Generated by tools/art/render_town.py; normalized map anchors.","return {"]
    for name,key,x,y in LOTS:
        p=world_to_camera_view(scene,cam,Vector((x,y-.23,.78)))
        q=world_to_camera_view(scene,cam,Vector((x,y-1.88,.12)))
        lines.append('    {name="%s",frame="%s",x=%.6f,y=%.6f,label_y=%.6f},'%(name,key,p.x,p.y,q.y))
    lines.append("}")
    (ROOT/"systems/town_layout.lua").write_text("\n".join(lines)+"\n")
    render("town_map",720,1080)

# Interior model kit. Scene content is deliberately distinct per service.
def room():
    box("Floor",(0,0,-.12),(8,7,.24),stones[0])
    for i in range(-4,5):
        for j in range(-3,4):box("Flagstone",(i*.84,j*.77,.025),(.80,.73,.09),R.choice(stones),.022)
    box("Masonry",(0,2.2,1.6),(8,.26,3.2),mortar)
    for row in range(7):
        for i in range(-5,6):
            box("Stone course",(i*.76+(row%2)*.38,2.02,.22+row*.43),(.73,.27,.40),R.choice(stones),.020)
    for x in (-2.7,2.7):box("Oak post",(x,1.85,1.55),(.20,.24,3.1),darkwood,.025)
    box("Beam",(0,1.83,2.92),(5.65,.25,.24),wood,.025)
def table(x,y,w=1.8,d=.85,h=.92):
    box("Table top",(x,y,h),(w,d,.13),wood,.025)
    for dx in (-w*.41,w*.41):
        for dy in (-d*.36,d*.36):box("Table leg",(x+dx,y+dy,h*.47),(.125,.125,h*.94),wood,.02)
def shelf(x,y,z,w=1.25):
    box("Shelf",(x,y,z),(w,.40,.09),wood,.018)
def candle(x,y,z):
    rod("Candle holder",(x,y,z),(x,y,z+.07),.095,brass,.062)
    rod("Candle wax",(x,y,z+.07),(x,y,z+.31),.043,linen)
    sphere("Flame",(x,y,z+.36),(.021,.021,.058),amber);point((x,y,z+.39),14)
def bed(x,y,cover):
    box("Bed frame",(x,y,.41),(1.25,2.02,.20),wood,.045)
    for dx in (-.52,.52):
        for dy in (-.85,.85):box("Bed leg",(x+dx,y+dy,.24),(.12,.12,.41),darkwood,.018)
    box("Mattress",(x,y,.59),(1.16,1.93,.22),linen,.09)
    box("Folded cover",(x,y-.38,.73),(1.15,1.10,.12),cover,.04)
    box("Pillow",(x,y+.67,.76),(.72,.43,.19),linen,.09)
    box("Headboard",(x,y+.99,.82),(1.26,.13,.92),wood,.04)
def bottles(x,y,z,count):
    for i in range(count):
        px=x+(i-(count-1)/2)*.22
        sphere("Bottle",(px,y,z+.14),(.09,.085,.14),glass if i%2 else wood)
        rod("Bottle neck",(px,y,z+.24),(px,y,z+.34),.045,glass)
def books(x,y,z,count):
    for i in range(count):
        px=x+(i-(count-1)/2)*.15
        b=box("Book",(px,y,z+.16),(.13,.28,.32),[red,blue,green][i%3],.015)
        box("Book pages",(px,y-.15,z+.16),(.105,.035,.28),paper,.006)
def interior(key):
    wipe();R.seed(sum(ord(c) for c in key));room()
    if key=="sanitarium":
        bed(-1.40,.52,green);bed(1.36,.52,linen)
        table(0,.18,1.1,.65,.88);bottles(0,.18,.96,4)
        for z in (1.45,2.05):shelf(0,1.70,z,1.6);bottles(0,1.7,z+.04,6)
        candle(-.45,.12,.96)
    elif key=="tavern":
        table(0,.20,2.6,1.0);candle(-.86,.20,1.01);candle(.86,.20,1.01)
        for i in range(5):
            rod("Pewter tankard",(-.70+i*.35,.20,1.0),(-.70+i*.35,.20,1.24),.10,iron,.12)
        for x in (-2,-1.48,1.55,2.09):barrel(x,1.58,0,1.35)
        shelf(0,1.70,1.65,2.7);bottles(0,1.70,1.70,9)
        for x in (-1.0,1.0):box("Bench",(x,-.90,.47),(1.20,.32,.13),wood)
    elif key=="chapel":
        box("Apse recess",(0,1.82,1.64),(1.9,.12,2.90),black)
        box("Stained glass",(0,1.71,2.0),(.70,.07,1.28),blue,.03)
        rod("Altar cross",(0,1.60,1.17),(0,1.60,2.59),.068,brass)
        rod("Altar cross",(-.38,1.60,2.16),(.38,1.60,2.16),.06,brass)
        box("Stone altar",(0,1.05,.61),(1.75,.73,1.02),stones[2],.05)
        box("Altar cloth",(0,1.02,1.15),(1.84,.84,.055),linen)
        for x in (-.61,.61):candle(x,1.01,1.18)
        for side in (-1,1):
            for y in (-1.1,-.31,.48):
                box("Pew",(side*1.47,y,.47),(1.30,.37,.14),wood,.02)
                box("Pew back",(side*1.47,y+.19,.72),(1.30,.12,.53),wood,.025)
    elif key=="blacksmith":
        # Forging hearth, anvil, rack of weapons.
        box("Forge surround",(-1.43,1.54,.69),(2.1,1.12,1.28),stones[0],.05)
        box("Hearth cavity",(-1.43,.956,.94),(1.52,.11,.55),black,.03)
        box("Coals",(-1.43,.87,.76),(1.31,.38,.12),coal,.035);point((-1.43,.65,1.10),125)
        box("Hood",(-1.43,1.45,1.97),(1.78,.84,1.32),iron,.07)
        box("Anvil stump",(.58,.20,.42),(.67,.57,.84),wood,.05)
        box("Anvil",(.58,.20,1.00),(.97,.37,.27),iron,.045)
        rod("Anvil horn",(1.05,.20,1.02),(1.42,.20,1.03),.143,iron,0,6)
        for i in range(4):
            x=.48+i*.48
            rod("Sword grip",(x,1.78,1.01),(x,1.78,1.31),.035,wood)
            rod("Sword blade",(x,1.78,1.30),(x,1.78,2.43),.09,iron,.008,4)
            rod("Guard",(x-.16,1.78,1.30),(x+.16,1.78,1.30),.035,brass)
    elif key=="guild":
        for x in (-1.6,1.6):
            rod("Practice dummy",(x,.42,.1),(x,.42,1.77),.12,wood)
            rod("Dummy arms",(x-.44,.42,1.30),(x+.44,.42,1.30),.105,wood)
            sphere("Straw head",(x,.42,1.84),(.19,.17,.23),linen)
        table(0,1.27,1.68,.63);books(0,1.25,1.0,5)
        banner(0,1.82,2.20,blue)
        candle(-.64,1.27,1.0)
    elif key=="graveyard":
        wipe();box("Cemetery ground",(0,0,-.12),(8,7,.24),ground)
        box("Cemetery wall",(0,2.05,.63),(7,.20,1.26),stones[0],.04)
        for x in (-2.5,-1.3,0,1.3,2.5):
            for y in (-.7,.6):grave(x,y)
        for x in (-2.8,2.8):pine(x,1.6,2.7)
        candle(0,.14,.19);sun()
    elif key=="stagecoach":
        for x in (-2.18,2.18):
            box("Stable gate",(x,1.45,1.02),(1.0,.12,1.91),wood,.04)
            for i in range(3):box("Gate brace",(x,1.36,.38+i*.56),(1.1,.12,.12),darkwood)
        wagon(0,.38,linen)
        crate(1.74,-.12,0,.55);barrel(-1.65,.02,0,.90)
        lantern(-2.2,1.18,1.97)
    elif key=="nomad_wagon":
        # Cloth canopy, lamp, chests and trinket shelves.
        box("Curtain",(0,1.73,1.63),(4.5,.08,2.80),violet,.08)
        table(0,.40,2.55,.85)
        for i in range(5):
            x=-.93+i*.48
            sphere("Polished gemstone",(x,.37,1.09),(.12,.10,.10),[glass,brass,red,blue,green][i])
        for x in (-1.65,1.65):
            box("Travel chest",(x,1.34,.43),(.96,.53,.69),wood,.06)
            box("Chest bands",(x,1.05,.43),(.10,.035,.71),brass)
        candle(-1.07,.38,1.0);candle(1.07,.38,1.0)
    elif key=="market":
        stall(-1.40,.73,red);stall(1.40,.64,green)
        for x,y in ((-.45,-.10),(.41,-.02),(-1.6,-.65),(1.65,-.65)):crate(x,y,0,.51)
        barrel(0,1.71,0,1.0)
    elif key=="town_hall":
        table(0,.55,2.5,1.10,.96)
        for i in range(3):box("Councillor chair",(-.83+i*.83,1.25,1.05),(.63,.18,1.22),wood,.045)
        for x in (-1.02,1.02):candle(x,.55,1.04)
        box("Open ledger",(0,.36,1.06),(.61,.41,.06),paper,.02)
        banner(0,1.75,2.38,red)
        for i in range(5):box("Ledger rule",(0,.22+i*.055,1.095),(.43,.012,.006),darkwood)
    elif key=="inn":
        bed(-1.35,.44,blue);bed(1.35,.44,red)
        table(0,.46,.71,.63,.78);candle(0,.46,.86)
        shelf(0,1.68,1.80,1.05);books(0,1.67,1.85,4)
    area((-2.9,-3.8,4.2),(0,.5,1.0),230,(1,.68,.36),3.0)
    area((3.1,-.6,3.55),(0,.5,1.0),170,(.48,.65,1),3.2)
    camera((.15,-6.5,2.13),(0,.65,1.25),6.1)
    render(key,640,360)

args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
names=set(args)
if not names or "map" in names:map_scene()
for _,key,_,_ in LOTS:
    if not names or key in names:interior(key)
