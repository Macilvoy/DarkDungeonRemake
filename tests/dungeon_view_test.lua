local M={}
function M.run()
    local view=require("systems.dungeon_view")
    assert(view.frame({state="explore",room=0})=="crypt_corridor_01")
    assert(view.frame({state="explore",room=1})=="crypt_corridor_02")
    assert(view.frame({state="event",room=2})=="crypt_corridor_01")
    assert(view.frame({state="combat",room=1})=="crypt_combat")
    local preview={torch=100,node="a",layout={nodes={a={next="b"},b={kind="combat",enemy_id="crypt_guardian",next="c"},c={kind="junction"}}}}
    assert(#view.visible(preview)==2 and view.visible(preview)[1].enemy_id=="crypt_guardian")
    preview.torch=0;assert(#view.visible(preview)==1)
    assert(view.project(1).width>view.project(5).width)
    local layers=view.layers({torch=100})
    assert(#layers==5 and layers[1].brightness<layers[5].brightness)
    assert(#view.layers({torch=0})==1)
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
        e.layout={rank=1,nodes={a={next="b"},b={kind="empty",next="c"},c={kind="combat",next="d"},d={kind="exit"}}}
        e.node="a"
        local nodes,animation={},nil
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
            set_texture=function(n,v)n.texture=v end,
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
        local function frame()
            for i=#nodes,1,-1 do local n=nodes[i];if not n.deleted and n.texture=="crypt" then return n.frame end end
        end
        local function finish()
            local callback=assert(animation,"animation expected")
            animation=nil;callback()
        end
        assert(frame()=="crypt_corridor_01")
        tap(795,55);assert(self.retreat_confirm)
        tap(540,1050);assert(not animation and profile.expedition.room==0)
        tap(285,815);assert(not self.retreat_confirm and profile.expedition.state=="explore")
        tap(795,55);assert(self.retreat_confirm)
        on_input(self,"name_cancel",{pressed=true});assert(not self.retreat_confirm)
        tap(540,145);assert(self.pack_open)
        tap(540,1050);assert(not animation and profile.expedition.room==0)
        tap(540,145);assert(not self.pack_open)
        tap(540,1050);assert(animation and self.animating)
        tap(540,268);assert(profile.expedition.room==0)
        finish();assert(profile.expedition.room==1 and frame()=="crypt_corridor_02" and not self.animating)
        tap(285,268);finish()
        assert(profile.expedition.state=="combat" and frame()=="crypt_combat")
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
        -- Confirm escape through the UI, then close the distinct retreat result.
        if profile.expedition.state=="combat" then
            tap(795,505);assert(self.retreat_confirm)
            tap(285,815);assert(not self.retreat_confirm)
        end
        profile.expedition.state="explore";profile.expedition.enemy=nil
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
        assert(has_text("CRITICAL") and profile.company.roster[1].alive)
        on_input(self,"name_cancel",{pressed=true});assert(not profile.expedition and self.page=="hub")
    end)
    for _,key in ipairs(global_names) do _G[key]=old[key] end
    save.save=old_save;save.load=old_load
    assert(ok,err)
    print("Dungeon presentation and input transition tests passed")
end
return M
