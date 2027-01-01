-- Presentation-only perspective camera. The expedition owns tile traversal.
local M={width=1000,height=1060,x=540,y=1020,step_duration=.42,tile_length=2.8,eye=1.42,focal=.82}
local props={chest=true,trap=true,shrine=true,locked_door=true,exit=true,relic=true,cursed_object=true,camp=true,merchant=true,stranger=true}
local enemy_ids={crypt_guardian=true,restless_dead=true,cave_crawler=true,cave_bat=true,sewer_abomination=true,plague_rat=true,woodland_horror=true,thorn_beast=true,boss_crypt=true,boss_caverns=true,boss_sewers=true,boss_woods=true}
function M.enemy_frame(id) return enemy_ids[id] and id or "crypt_guardian" end
function M.hero_frame(class) return "rear_"..((class=="mage" or class=="rogue") and class or "knight") end
function M.depth(light)
    light=math.max(0,math.min(100,light or 100))
    return light==0 and 1 or math.ceil(light/25)+1
end
local function barrier(kind) return kind=="junction" or kind=="locked_door" or kind=="exit" end
function M.visible(e)
    local result={}
    local nodes=e.layout and e.layout.nodes or {}
    local current=nodes[e.node]
    -- The unresolved junction itself is the end of the visible corridor.
    if e.state=="event" and e.event=="junction" then return result end
    if e.state=="event" and e.event=="locked_door" then return result end
    local id=e.next_node or (current and current.next)
    local seen={}
    if e.node then seen[e.node]=true end
    for i=1,M.depth(e.torch) do
        local tile=nodes[id]
        if not tile or seen[id] then break end
        seen[id]=true
        result[#result+1]={distance=i,kind=tile.kind,enemy_id=tile.enemy_id,extra_enemy_id=tile.extra_enemy_id,id=id}
        if barrier(tile.kind) then break end
        id=tile.next
    end
    return result
end
function M.scene(e,progress)
    progress=math.max(0,math.min(1,progress or 0))
    local light=math.max(0,math.min(100,e.torch or 100))
    local data={biome=e.biome or "crypt",light=light,room=e.room or 0,step=progress*M.tile_length,objects={},end_z=(M.depth(light)+1)*M.tile_length,terminal="dark"}
    local visible=M.visible(e)
    -- At an unresolved event, the object is in the current tile ahead of
    -- the camera, not on the next tile. The normal view excludes cleared events.
    if e.state=="event" and e.event then
        table.insert(visible,1,{distance=0,kind=e.event,enemy_id=nil,id=e.node})
    end
    for _,tile in ipairs(visible) do
        local z=tile.distance*M.tile_length+1.38-data.step
        if z>.25 then
            local enemy=tile.kind=="combat" or tile.kind=="boss"
            if enemy or props[tile.kind] then
                data.objects[#data.objects+1]={id=tile.id,z=z,kind=tile.kind,enemy=enemy,frame=enemy and M.enemy_frame(tile.enemy_id or (tile.kind=="boss" and "boss_"..data.biome)) or tile.kind,distance=tile.distance,boss=tile.kind=="boss"}
                if enemy and tile.extra_enemy_id and light>0 then
                    data.objects[#data.objects].offset=-.45
                    data.objects[#data.objects].scale=.72
                    data.objects[#data.objects+1]={id=tile.id..":second",z=z+.35,kind=tile.kind,enemy=true,frame=M.enemy_frame(tile.extra_enemy_id),distance=tile.distance,offset=.45,scale=.72}
                end
            end
            if barrier(tile.kind) then
                data.end_z=z+.72;data.terminal=tile.kind;break
            end
        end
    end
    -- A short or exhausted path must not imply traversable geometry beyond its last tile.
    if data.terminal=="dark" and #visible<M.depth(light) then
        local last=visible[#visible]
        data.end_z=math.min(data.end_z,((last and last.distance or 0)+1)*M.tile_length)
    end
    data.end_z=math.max(.35,data.end_z-data.step*(data.terminal=="dark" and 1 or 0))
    if e.state=="combat" then
        data.objects={};data.step=0;data.end_z=13;data.terminal="dark"
        -- Combat still needs readable silhouettes; the torch continues to
        -- affect rules, but a very dim ambient backdrop preserves usability.
        data.light=math.max(18,light)
    end
    return data
end
-- Screen projection shares the camera's focal length and eye height.
-- Sprites retain the uniformly rendered 240x320 canvas and floor anchor.
function M.project(z,scale)
    z=math.max(.3,z)
    local f=M.width*M.focal
    local h=f*2.85/z*(scale or 1)
    return {x=M.x,y=M.y+f*(1.30*(scale or 1)-M.eye)/z,width=h*.75,height=h,z=z,scale=f/z}
end
function M.object_shade(scene,z)
    if scene.light<=0 then return 0 end
    return math.min(1,(.22+.78*scene.light/100)/(1+.11*z+.025*z*z))
end
return M
