local M={}
function M.run()
    local view=require("systems.dungeon_view")
    local raster=require("systems.corridor_renderer")
    assert(view.depth(100)==5 and view.depth(76)==5 and view.depth(75)==4)
    assert(view.depth(50)==3 and view.depth(25)==2 and view.depth(0)==1)
    local preview={torch=100,node="a",layout={nodes={a={next="b"},b={kind="combat",enemy_id="crypt_guardian",next="c"},c={kind="junction",next="d"},d={kind="chest"}}}}
    assert(#view.visible(preview)==2 and view.visible(preview)[1].enemy_id=="crypt_guardian")
    local cycle={torch=100,node="a",layout={nodes={a={next="b"},b={kind="empty",next="a"}}}}
    assert(#view.visible(cycle)==1,"current tile must not reappear in a cyclic preview")
    assert(view.scene(cycle,0).end_z==2*view.tile_length)
    assert(view.scene(cycle,.5).end_z==1.5*view.tile_length)
    cycle.layout.nodes.a.next="a"
    assert(#view.visible(cycle)==0,"self-loop must not produce a phantom tile")
    assert(view.scene(cycle,0).end_z==view.tile_length)
    local scene=view.scene(preview,0)
    assert(scene.terminal=="junction" and #scene.objects==1 and scene.objects[1].frame=="crypt_guardian")
    preview.layout.nodes.b.extra_enemy_id="restless_dead"
    local mixed_scene=view.scene(preview,0)
    assert(#mixed_scene.objects==2 and mixed_scene.objects[1].offset<0 and mixed_scene.objects[2].offset>0)
    assert(mixed_scene.objects[1].id~=mixed_scene.objects[2].id)
    preview.torch=0;assert(#view.scene(preview,0).objects==1)
    preview.torch=100;preview.layout.nodes.b.extra_enemy_id=nil
    local motion=view.scene(preview,.5)
    assert(math.abs(scene.objects[1].z-motion.objects[1].z-view.tile_length*.5)<.001)
    assert(view.project(2).width>view.project(5).width)
    local rgb=raster.render(scene,36,40)
    assert(#rgb==36*40*3 and rgb==raster.render(scene,36,40))
    assert(rgb~=raster.render(motion,36,40))
    -- The visibility cutoff must be black, while physical barriers remain visible.
    local cutoff={biome="crypt",light=100,end_z=.4,terminal="dark"}
    assert(raster.render(cutoff,36,40)==string.rep("\0",36*40*3))
    cutoff.terminal="locked_door"
    assert(raster.render(cutoff,36,40)~=string.rep("\0",36*40*3))
    for _,biome in ipairs({"sewers","caverns","woods"}) do
        preview.biome=biome;assert(rgb~=raster.render(view.scene(preview,0),36,40))
    end
    preview.biome="crypt";preview.torch=0
    assert(#view.visible(preview)==1 and raster.render(view.scene(preview,0),36,40)==string.rep("\0",36*40*3))
    preview.torch=100;preview.node="c";preview.state="event";preview.event="junction"
    assert(#view.visible(preview)==0 and view.scene(preview,0).terminal=="junction")
    preview.event="locked_door";assert(view.scene(preview,0).objects[1].frame=="locked_door")
    assert(view.hero_frame("mage")=="rear_mage" and view.enemy_frame("cave_bat")=="cave_bat")
    local save=require("services.save_service")
    local expedition=require("services.expedition_service")
    local random=require("systems.random")
    local gen=require("systems.character_generator")
    local rng=random.new(12345)
    local c=gen.generate(rng,"hero","knight","initial")
    c.injuries={};c.negative_quirks={};c.afflictions={}
    local profile={initial_selection_completed=true,rng_state=rng.get_state(),statistics={},
        company={economy_initialized=true,gold=100,inventory={ration=10},roster={c},selected_character_id=c.id,
        dungeon_offers={{id=1,biome="crypt",rank=1,objective="find_exit"}}}}
    local old_save,old_load=save.save,save.load
    local global_names={"gui","vmath","hash","msg","sys","init","on_message","on_input","update","final"}
    local old={}
    for _,key in ipairs(global_names) do old[key]=_G[key] end
    local ok,err=pcall(function()
        save.save=function()return true end
        save.load=function()return profile end
        assert(expedition.start(profile,"hero",1,{ration=2}))
        local e=profile.expedition
        e.layout={rank=1,nodes={a={next="b"},b={kind="empty",next="c"},c={kind="combat",enemy_id="crypt_guardian",extra_enemy_id="restless_dead",next="d"},d={kind="exit"}}}
        e.node="a"
        local nodes,animation={},nil
        local textures={};local uploads=0
        local function vec(x,y,z,w)
            if type(x)=="table" then return {x=x.x,y=x.y,z=x.z,w=x.w} end
            return {x=x or 0,y=y or 0,z=z or 0,w=w or 0}
        end
        vmath={vector3=vec,vector4=vec}
        hash=function(x)return x end
        msg={post=function()end}
        sys={get_engine_info=function()return {is_debug=false} end}
        local function new_node(pos,size)
            local n={pos=pos,size=size}
            nodes[#nodes+1]=n
            return n
        end
        gui=setmetatable({
            new_box_node=new_node,
            new_text_node=function(pos,value)local n=new_node(pos,vec(0,0,0));n.text=value;return n end,
            set_parent=function(n,p)assert(not n.deleted);n.parent=p end,
            get_parent=function(n)return n.parent end,
            delete_node=function(n)assert(not n.deleted);n.deleted=true end,
            new_texture=function(id,w,h,format,data,flip)
                assert(not textures[id] and format=="rgb" and #data==w*h*3 and flip)
                textures[id]={w=w,h=h};uploads=uploads+1;return true
            end,
            set_texture_data=function(id,w,h,format,data,flip)
                assert(textures[id] and textures[id].w==w and textures[id].h==h and #data==w*h*3 and flip)
                uploads=uploads+1
            end,
            delete_texture=function(id)assert(textures[id]);textures[id]=nil end,
            set_texture=function(n,v)n.texture=v end,
            set_position=function(n,v)n.pos=v end,
            set_enabled=function(n,v)n.enabled=v end,
            play_flipbook=function(n,v)n.frame=v end,
            set_size=function(n,v)n.size=v end,
            pick_node=function(n,x,y)
                assert(not n.deleted)
                return math.abs(x-n.pos.x)<=n.size.x/2 and math.abs(y-n.pos.y)<=n.size.y/2
            end,
            animate=function(n,p,v,ease,duration,delay,done)
                assert(not animation and not n.deleted and duration>0)
                animation=done
            end,
        },{__index=function()return function()end end})
        assert(loadfile("screens/company_refuge/company_refuge.gui_script"))()
        local self={}
        init(self);on_message(self,"open_refuge")
        local function tap(x,y)
            on_input(self,"touch",{x=x,y=y,pressed=true})
            on_input(self,"touch",{x=x,y=y,released=true})
        end
        local function has_texture(id,frame)
            for _,n in ipairs(nodes) do
                if not n.deleted and n.texture==id and (not frame or n.frame==frame) then return true end
            end
            return false
        end
        local function finish()
            while animation do local callback=animation;animation=nil;callback() end
            if self.travel then update(self,.1);assert(has_texture("corridor_motion"));update(self,1) end
            if self.condition_notice then
                while self.condition_notice do update(self,3);tap(540,790) end
            end
        end
        assert(has_texture("corridor_view") and self.expedition_scene.dynamic)
        tap(795,55);assert(self.retreat_confirm)
        tap(540,1050);assert(not animation and not self.travel and profile.expedition.room==0)
        tap(285,815);assert(not self.retreat_confirm and profile.expedition.state=="explore")
        tap(795,55);assert(self.retreat_confirm)
        on_input(self,"name_cancel",{pressed=true});assert(not self.retreat_confirm)
        tap(540,145);assert(self.pack_open)
        tap(540,1050);assert(not animation and not self.travel and profile.expedition.room==0)
        tap(540,145);assert(not self.pack_open)
        -- Opening an actual chest with a full bag forces the pack open.
        profile.expedition.state="event";profile.expedition.event="chest"
        profile.expedition.loot=14;profile.rng_state=1
        on_message(self,"open_refuge")
        tap(540,270);finish();assert(self.pack_open and profile.expedition.pending_loot)
        assert(expedition.load(profile.expedition)==16)
        local pending=profile.expedition.pending_loot
        tap(305,270);assert(profile.expedition.pending_loot==pending) -- full, take disabled
        tap(540,145);tap(785,1785);tap(795,55)
        on_input(self,"name_cancel",{pressed=true})
        assert(self.pack_open and not self.status_open and not self.retreat_confirm)
        tap(540,1050);assert(not self.travel and profile.expedition.room==0)
        -- Reload retains mandatory modal; discarding coins frees one slot.
        self.pack_open=false;on_message(self,"open_refuge");assert(self.pack_open)
        tap(875,1352);assert(expedition.load(profile.expedition)==15 and profile.expedition.pending_loot==pending)
        tap(540,145);assert(self.pack_open)
        tap(305,270);assert(not profile.expedition.pending_loot and expedition.load(profile.expedition)==16)
        tap(540,145);assert(not self.pack_open)
        tap(540,1050);assert(self.travel and self.animating)
        tap(540,268);assert(profile.expedition.room==0)
        finish();assert(profile.expedition.room==1 and has_texture("corridor_view") and not self.animating and uploads>=3)
        tap(285,268);finish()
        assert(profile.expedition.state=="combat" and has_texture("encounters","rear_knight") and has_texture("encounters",view.enemy_frame(profile.expedition.enemy.id)))
        assert(has_texture("encounters","restless_dead") and #expedition.enemies(profile.expedition)==2)
        tap(540,1550);assert(self.combat_enemy_index==2)
        tap(540,1550);assert(self.combat_enemy_index==1)
        tap(540,1550);assert(self.combat_enemy_index==2)
        local old_part=self.combat_part
        tap(540,305)
        assert(self.combat_part~=nil and self.combat_part~=old_part)
        local previous_stamina=profile.expedition.stamina
        profile.expedition.stamina=0
        tap(540,305) -- render the disabled action
        local previous_turn=profile.expedition.enemy.turn
        tap(286,220);assert(not animation and profile.expedition.enemy.turn==previous_turn)
        profile.expedition.stamina=previous_stamina
        tap(540,305)
        tap(286,220);assert(animation and self.animating)
        finish();assert(not self.animating)
        assert(profile.expedition.combat_log or profile.expedition.state~="combat")
        assert(profile.expedition.combat_log.target_slot==2)
        -- Confirm escape through the UI, then close the distinct retreat result.
        if profile.expedition.state=="combat" then
            tap(795,505);assert(self.retreat_confirm)
            tap(285,815);assert(not self.retreat_confirm)
        end
        profile.expedition.state="explore";profile.expedition.enemy=nil;profile.expedition.reinforcements=nil
        -- Force a render by opening/closing the status panel.
        tap(785,1785);tap(540,500)
        profile.company.roster[1].survival.health=0
        tap(785,1785);tap(540,500)
        local function has_text(fragment)
            for _,n in ipairs(nodes) do if not n.deleted and n.text and n.text:find(fragment,1,true) then return true end end
            return false
        end
        assert(has_text("CRITICAL"))
        tap(795,55);assert(self.retreat_confirm)
        tap(795,815);assert(profile.expedition.state=="retreat" and not self.retreat_confirm)
        assert(not has_text("CRITICAL") and profile.company.roster[1].alive)
        on_input(self,"name_cancel",{pressed=true});assert(not profile.expedition and self.page=="hub")
        -- A persisted death result never shows loot, rewards, or condition history.
        profile.company.dungeon_offers={{id=1,biome="crypt",rank=1,objective="find_exit"}}
        assert(expedition.start(profile,"hero",1,{}))
        profile.expedition.state="death";profile.company.roster[1].alive=false
        profile.expedition.condition_history={{category="injuries",id="bleeding",room=2,source="combat"}}
        profile.expedition.reward_gold=100;profile.expedition.cargo={ancient_coin=3}
        self.result_tab="conditions";on_message(self,"open_refuge")
        assert(has_text("Adventurer lost") or has_text("Adventurer Lost"))
        assert(not has_text("Conditions acquired") and not has_text("Bleeding") and not has_text("Ancient Coin"))
        assert(not self.condition_notice)
        on_input(self,"name_cancel",{pressed=true});assert(not profile.expedition and self.page=="hub")
        final(self);assert(not next(textures))
    end)
    for _,key in ipairs(global_names) do _G[key]=old[key] end
    save.save=old_save;save.load=old_load
    assert(ok,err)
    print("Dungeon presentation and input transition tests passed")
end
return M
