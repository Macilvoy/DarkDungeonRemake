local M={}
function M.run()
    local view=require("systems.company_view")
    for _,class in ipairs({"knight","rogue","mage"}) do
        assert(view.hero({class=class})=="hero_"..class)
        assert(view.refuge({class=class})=="refuge_"..class)
    end
    assert(not view.hero(nil) and not view.hero({class="unknown"}))
    assert(view.refuge(nil)=="refuge_empty")
    local save=require("services.save_service")
    local gen=require("systems.character_generator")
    local random=require("systems.random")
    local profile=require("services.profile_service").create()
    local rng=random.new(3245)
    for i,class in ipairs({"knight","rogue","mage"}) do
        profile.initial_candidates[i]=gen.generate(rng,"character_"..i,class,"initial")
    end
    local old_save,old_load=save.save,save.load
    local globals={"gui","vmath","hash","msg","sys","html5","init","on_message","on_input","update","final"}
    local old={}
    for _,key in ipairs(globals) do old[key]=_G[key] end
    local ok,err=pcall(function()
        local writes,posts=0,{}
        save.save=function()writes=writes+1;return true end
        save.load=function()return profile end
        html5=nil;hash=function(x)return x end
        msg={post=function(receiver,id)posts[#posts+1]=id end}
        sys={get_engine_info=function()return {is_debug=false} end}
        local function vec(x,y,z,w)
            if type(x)=="table" then return {x=x.x,y=x.y,z=x.z,w=x.w} end
            return {x=x or 0,y=y or 0,z=z or 0,w=w or 0}
        end
        vmath={vector3=vec,vector4=vec}
        local nodes,static={},{}
        local animation
        local function node(pos,size)
            local n={pos=pos,size=size,enabled=true}
            nodes[#nodes+1]=n
            return n
        end
        gui=setmetatable({
            get_node=function(id)
                if not static[id] then
                    local x,y,w,h=540,960,1,1
                    if id=="confirm_button" then y,w,h=120,940,126 end
                    if id=="character_container" then x,y=0,0 end
                    static[id]=node(vec(x,y),vec(w,h))
                end
                return static[id]
            end,
            new_box_node=node,
            new_text_node=function(pos,v)local n=node(pos,vec());n.text=v;return n end,
            set_enabled=function(n,v)n.enabled=v end,
            set_text=function(n,v)n.text=v end,
            set_position=function(n,v)n.pos=v end,
            get_position=function(n)return n.pos end,
            set_parent=function(n,p)assert(not n.deleted);n.parent=p end,
            get_parent=function(n)return n.parent end,
            move_below=function(n,reference)n.below=reference end,
            delete_node=function(n)assert(not n.deleted);n.deleted=true end,
            set_texture=function(n,v)n.texture=v end,
            play_flipbook=function(n,v)n.frame=v end,
            set_size=function(n,v)n.size=v end,
            set_scale=function(n,v)n.scale=v end,
            pick_node=function(n,x,y)
                return n.enabled and math.abs(x-n.pos.x)<=n.size.x/2 and math.abs(y-n.pos.y)<=n.size.y/2
            end,
            animate=function(n,p,v,ease,duration,delay,done)
                assert(not animation and duration>0)
                animation=function()n.pos=v;done()end
            end
        },{__index=function()return function()end end})
        local function finish()
            local f=assert(animation,"expected swipe animation")
            animation=nil;f()
        end
        local function current_frame(atlas,frame)
            for _,n in ipairs(nodes) do
                if not n.deleted and n.texture==atlas and n.frame==frame then return true end
            end
            return false
        end
        local self={}
        local function touch(x1,y1,x2,y2)
            on_input(self,"touch",{x=x1,y=y1,pressed=true})
            on_input(self,"touch",{x=x2,y=y2,released=true})
        end
        assert(loadfile("screens/character_selection/character_selection.gui_script"))()
        init(self)
        assert(static.character_art.frame=="hero_knight")
        assert(static.character_container.parent.below==static.confirm_button)
        local confirm_position=static.confirm_button.pos
        touch(850,1000,250,1000);finish();finish()
        assert(self.selected_index==2 and static.character_art.frame=="hero_rogue")
        assert(static.confirm_button.pos==confirm_position and not self.animating)
        touch(850,1000,825,1000);finish()
        assert(self.selected_index==2 and static.character_container.pos.x==0)
        touch(540,120,540,120)
        assert(self.naming and static.naming_overlay.enabled and writes==0)
        on_input(self,"name_cancel",{pressed=true})
        assert(not self.naming and not static.naming_overlay.enabled and not profile.initial_selection_completed)
        touch(540,120,540,120)
        on_input(self,"name_text_input",{text="Raven"})
        on_input(self,"confirm",{pressed=true})
        assert(profile.initial_selection_completed and #profile.company.roster==1)
        assert(profile.company.roster[1].class=="rogue" and profile.company.roster[1].name=="Raven")
        assert(not static.background.enabled and posts[#posts]=="open_refuge")
        assert(loadfile("screens/company_refuge/company_refuge.gui_script"))()
        self={};init(self);on_message(self,"open_refuge")
        assert(self.page=="hub" and current_frame("refuge","refuge_rogue"))
        touch(540,900,540,1250)
        assert(self.page=="roster" and current_frame("heroes","hero_rogue"))
        touch(540,250,540,250)
        assert(self.page=="hub" and current_frame("refuge","refuge_rogue"))
        local town=require("systems.town_view")
        local sites=town.hotspots()
        assert(#sites==11)
        local m=town.map
        local unique={}
        for i,site in ipairs(sites) do
            assert(not unique[site.frame] and town.interior(site.name)==site.frame)
            unique[site.frame]=true
            assert(site.x-site.width/2>=m.x-m.width/2 and site.x+site.width/2<=m.x+m.width/2)
            assert(site.y-site.height/2>=m.y-m.height/2 and site.y+site.height/2<=m.y+m.height/2+.001)
            assert(math.abs(site.art_y-site.y)<=site.height/2 and math.abs(site.label_y-site.y)<=site.height/2)
            for j=1,i-1 do
                local other=sites[j]
                assert(math.abs(other.x-site.x)>=(other.width+site.width)/2 or math.abs(other.y-site.y)>=(other.height+site.height)/2)
            end
        end
        touch(166,1730,166,1730)
        assert(self.page=="town" and current_frame("town_map","town_map"))
        local inventory=require("services.inventory_service")
        profile.company.gold=200
        for i,site in ipairs(sites) do
            local y=i%2==1 and site.art_y or site.label_y
            touch(site.x,y,site.x,y)
            assert(self.page=="building" and self.building==site.name and self.building_parent=="town")
            assert(current_frame("town_interiors",site.frame))
            if site.name=="Blacksmith" then
                local count=inventory.count(profile,"ash_staff")
                local gold=profile.company.gold
                touch(280,730,280,730)
                assert(inventory.count(profile,"ash_staff")==count+1 and profile.company.gold==gold-40)
                local resale=math.floor(inventory.value("ash_staff",inventory.list(profile,"ash_staff")[1])/2)
                touch(800,730,800,730)
                assert(inventory.count(profile,"ash_staff")==count and profile.company.gold==gold-40+resale)
            end
            touch(540,900,540,1250)
            assert(self.page=="town" and current_frame("town_map","town_map"))
        end
        touch(540,900,540,1250);assert(self.page=="hub")
        touch(850,1000,250,1000);assert(self.page=="town")
        touch(250,1000,850,1000);assert(self.page=="hub")
        profile.company.roster[1].injuries={"bleeding"}
        on_message(self,"open_refuge")
        touch(540,423,540,423)
        assert(self.page=="building" and self.building=="Sanitarium" and self.building_parent=="hub")
        touch(540,900,540,1250);assert(self.page=="hub")
        profile.company.roster[1].busy=true
        on_message(self,"open_refuge")
        assert(current_frame("refuge","refuge_empty"))
        touch(540,83,540,83)
        assert(self.page=="hub")
    end)
    save.save=old_save;save.load=old_load
    for _,key in ipairs(globals) do _G[key]=old[key] end
    assert(ok,err)
    print("Company art, carousel, naming, town hotspots, shop actions and refuge routing tests passed")
end
return M
