"""Original modeled encounter sprites for the portrait dungeon renderer.
Run Blender 4.3+ from repo root (no third-party textures required):
  blender -b -t 6 --python tools/art/render_encounters.py
Optional names after -- limit renders. All sprites share a 240x320 canvas.
"""
from pathlib import Path
import sys, math
# Reuse this project's own character modeling helpers, without running its
# existing selector/refuge renders.
source=Path(__file__).with_name("render_company.py")
code=source.read_text()
exec(compile(code[:code.index("def standing(kind):")],str(source),"exec"))
OUT=ROOT/"assets/dungeon/encounters"
OUT.mkdir(parents=True,exist_ok=True)
scene.cycles.samples=24
scene.cycles.use_denoising=False
scene.view_settings.exposure=.45
names=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def wanted(name):return not names or name in names
bone=mat("Ancient bone",(.39,.34,.24),0,.83,.05)
rot=mat("Corrupted skin",(.18,.23,.105),0,.85,.07)
fur=mat("Rat fur",(.13,.095,.075),0,.94,.09)
bark=mat("Twisted bark",(.15,.078,.036),0,.93,.12)
moss=mat("Lichen",(.12,.25,.08),0,.97,.11)
chitin=mat("Black chitin",(.085,.071,.051),.25,.42,.06)
membrane=mat("Wing membrane",(.18,.075,.058),0,.8,.06)
ruby=bpy.data.materials.new("Red ember eyes");ruby.use_nodes=True
p=ruby.node_tree.nodes.get("Principled BSDF");p.inputs["Base Color"].default_value=(.9,.025,.008,1)
p.inputs["Emission Color"].default_value=(1,.025,.004,1);p.inputs["Emission Strength"].default_value=3
def eyes(z,x=.072,y=-.19,r=.022):
    for s in (-1,1):ball("Ember eye",(s*x,y,z),(r,r*.55,r*.8),ruby,12)
def illumination():
    light("Warm torch",(-3,-4,4),(1,.66,.35),530,3)
    light("Cool edge",(3,2,3),(.36,.54,.84),250,2)
    light("Low fill",(1,-3,1),(.7,.76,.83),90,2)
def humanoid(kind,boss=False):
    armor=kind=="guardian"
    woodman=kind=="tree"
    material=steel if armor else bark if woodman else rot if kind=="sewer" else bone
    torso_mat=steel if armor else rot if kind=="sewer" else bark if woodman else cloth
    hip=1.03; shoulder=1.64
    rings("Worn torso",[(.92,0,0,.23,.18),(1.15,0,0,.30,.22),(1.52,0,0,.38,.24),(1.65,0,0,.29,.18)],torso_mat,14,.12)
    for s in (-1,1):
        knee=(s*.20,-.02,.55); ankle=(s*.22,-.05,.12)
        rod("Thigh",(s*.16,0,hip),knee,.11,material,.083)
        rod("Shin",knee,ankle,.09,material,.065)
        block("Foot",(s*.22,-.14,.09),(.22,.34,.18),material,.045)
        arm=(s*.33,0,shoulder); elbow=(s*.51,-.06,1.27); hand=(s*.49,-.25,1.03)
        rod("Upper arm",arm,elbow,.13,material,.095)
        rod("Forearm",elbow,hand,.10,material,.065)
        ball("Claw",hand,(.105,.09,.11),material,12)
        if armor:ball("Shoulder armor",arm,(.22,.21,.15),steel,12)
        if woodman:
            rod("Branch",arm,(s*.69,.04,2.16),.09,bark,.016,6)
            rod("Branch spur",(s*.50,.03,1.92),(s*.81,-.04,2.06),.045,bark,.005,6)
    rod("Neck",(0,0,1.58),(0,0,1.80),.09,material)
    ball("Skull" if not armor else "Helmet",(0,-.015,1.86),(.23,.20,.29),material,18)
    if armor:
        block("Visor",(0,-.196,1.87),(.30,.055,.075),black,.013)
        for s in (-1,1):rod("Helmet horn",(s*.14,0,2.04),(s*.29,.03,2.30 if boss else 2.13),.055,gold,.006,7)
        rod("Shaft",(.49,-.25,.12),(.49,-.25,2.2),.035,wood)
        rod("Spearhead",(.49,-.25,2.19),(.49,-.25,2.46),.10,edge,.007,4)
        for z in (1.15,1.28,1.41):block("Iron rib",(0,-.225,z),(.47,.045,.075),edge,.018)
    elif kind=="dead":
        for z in (1.21,1.33,1.45):
            for s in (-1,1):rod("Exposed rib",(0,-.24,z),(s*.28,-.07,z+.06),.043,bone,.023,8)
        block("Jaw",(0,-.13,1.65),(.23,.21,.13),bone,.035)
    elif woodman:
        for s in (-1,1):
            rod("Antler",(s*.13,0,2.02),(s*.30,.02,2.40),.066,bark,.013,7)
            rod("Twig",(s*.25,.01,2.29),(s*.47,.04,2.36),.033,bark,.006,6)
        for z in (1.12,1.39,1.65):ball("Moss knot",(.1,-.22,z),(.15,.05,.11),moss,13)
    else:
        for z,x in ((1.19,.18),(1.43,-.21),(1.63,.22)):
            ball("Putrid growth",(x,-.21,z),(.15,.09,.16),rot,14)
            ball("Pale cyst",(x,-.29,z+.04),(.058,.04,.054),bone,10)
    eyes(1.9,.075,-.219,.030 if boss else .024)
def crawler(kind,boss=False):
    material=chitin if kind=="spider" else bark if kind=="thorn" else fur
    z=.88 if boss else .68
    ball("Body",(0,.20,z),(.44,.53,.33),material,20)
    ball("Head",(0,-.36,z+.04),(.28,.29,.25),material,17)
    for s in (-1,1):
        count=3 if boss else 2
        for i in range(count):
            y=-.3+i*.48
            joint=(s*(.63+.07*i),y,z+.20)
            end=(s*(.85+.07*i),y-.16,.08)
            rod("Bent leg",(s*.26,y,z),joint,.075,material,.055)
            rod("Lower leg",joint,end,.052,material,.017)
        if kind=="spider":
            rod("Fang",(s*.10,-.59,z),(s*.14,-.67,z-.24),.059,bone,.007)
        elif kind=="thorn":
            rod("Thorn",(s*.22,.26,z+.24),(s*.55,.19,z+.78),.075,bark,.005,5)
        else:
            ball("Ear",(s*.21,-.38,z+.27),(.09,.047,.11),membrane)
    if kind=="rat":rod("Tail",(0,.56,z-.11),(.53,1.01,.19),.055,membrane,.008)
    eyes(z+.09,.12,-.62,.045)
def bat():
    ball("Furred body",(0,0,1.42),(.19,.20,.37),fur)
    ball("Head",(0,-.12,1.72),(.19,.18,.18),fur)
    for s in (-1,1):
        rod("Ear",(s*.11,-.06,1.80),(s*.19,-.05,2.04),.077,fur,.008)
        coords=[(s*.12,0,1.6),(s*.42,0,2.01),(s*.95,.01,1.87),(s*.77,.04,1.40),(s*.57,.02,1.49),(s*.39,.01,1.02),(s*.16,0,1.28)]
        wing=mesh("Leathery wing",coords,[tuple(range(7))],membrane)
        wing.modifiers.new("Wing thickness","SOLIDIFY").thickness=.018
        for i in (2,3,5):rod("Wing spar",coords[1],coords[i],.025,fur,.009,7)
        rod("Claw",(s*.10,0,1.2),(s*.14,-.04,1.03),.04,fur,.012)
    eyes(1.76,.068,-.30,.024)
def gate():
    for x in (-.65,.65):block("Gate upright",(x,0,1.06),(.18,.26,2.12),stone[1],.035)
    block("Lintel",(0,0,2.10),(1.5,.26,.20),stone[2],.035)
    for i in range(7):block("Oak plank",((i-3)*.167,0,1.05),(.16,.13,1.93),wood,.016)
    for z in (.48,1.59):block("Iron band",(0,-.09,z),(1.12,.055,.085),steel,.012)
    ball("Lock",(0,-.14,1.05),(.075,.06,.085),gold)
def chest():
    block("Chest base",(0,0,.28),(.96,.6,.53),wood,.035)
    block("Chest lid",(0,0,.62),(1.0,.64,.20),wood,.06)
    for x in (-.35,.35):block("Corner strap",(x,-.31,.36),(.09,.05,.70),steel,.01)
    block("Latch",(0,-.33,.53),(.12,.06,.15),gold,.018)
def shrine(relic=False):
    block("Plinth",(0,0,.14),(.80,.6,.28),stone[1],.045)
    block("Pedestal",(0,0,.55),(.43,.38,.65),stone[2],.035)
    block("Altar",(0,0,.96),(.9,.57,.17),stone[1],.025)
    if relic:
        ball("Reliquary",(0,0,1.17),(.18,.13,.20),gold);ball("Crystal",(0,-.09,1.22),(.08,.07,.13),crystal)
    else:
        for x in (-.28,.28):
            rod("Candle",(x,0,1.04),(x,0,1.28),.05,wax);ball("Flame",(x,0,1.32),(.028,.028,.07),em)
        rod("Weathered idol",(0,0,1.04),(0,0,1.54),.09,bone,.04)
def camp():
    for i in range(7):
        a=i*math.tau/7;ball("Fire ring",(math.cos(a)*.36,math.sin(a)*.36,.09),(.16,.14,.11),stone[i%4],12)
    for a in (0,1.1,2.2):
        rod("Log",(-.29*math.cos(a),-.29*math.sin(a),.14),(.29*math.cos(a),.29*math.sin(a),.14),.07,wood)
    for x,z in ((-.08,.34),(.07,.40),(0,.50)):ball("Ember flame",(x,0,z),(.085,.08,.17),em,14)
def trap():
    block("Trap plate",(0,0,.035),(.85,.58,.07),steel,.02)
    for s in (-1,1):
        for i in range(5):
            x=(i-2)*.16
            rod("Trap tooth",(x,s*.27,.08),(x,s*.14,.32),.057,edge,.005,4)
def cursed():
    block("Cursed pedestal",(0,0,.16),(.62,.54,.32),stone[0],.02)
    rod("Obelisk",(0,0,.30),(0,0,1.24),.22,chitin,.065,5)
    ball("Red stone",(0,-.06,1.06),(.10,.08,.12),ruby)
def sprite(name,model,rear=False):
    if not wanted(name):return
    wipe();model();illumination()
    camera((.17,6 if rear else -6,1.31),(0,0,1.30),2.85)
    render(name,240,320,True)
for kind in ("knight","rogue","mage"):sprite("rear_"+kind,lambda k=kind:character(k),True)
for name,kind,boss in (("crypt_guardian","guardian",False),("restless_dead","dead",False),("sewer_abomination","sewer",False),("woodland_horror","tree",False),("boss_crypt","guardian",True),("boss_sewers","sewer",True),("boss_woods","tree",True)):
    sprite(name,lambda k=kind,b=boss:humanoid(k,b))
for name,kind,boss in (("cave_crawler","spider",False),("plague_rat","rat",False),("thorn_beast","thorn",False),("boss_caverns","spider",True)):
    sprite(name,lambda k=kind,b=boss:crawler(k,b))
sprite("cave_bat",bat)
for name,model in (("locked_door",gate),("exit",gate),("chest",chest),("shrine",shrine),("relic",lambda:shrine(True)),("camp",camp),("trap",trap),("cursed_object",cursed),("merchant",lambda:character("mage")),("stranger",lambda:character("rogue"))):
    sprite(name,model)
