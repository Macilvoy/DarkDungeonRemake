-- Textured perspective corridor rendered into a dynamic GUI RGB texture.
-- No external texture or image-model dependencies. Tile positions and lighting
-- come from dungeon_view; this module is deterministic and engine-independent.
local view=require("systems.dungeon_view")
local M={width=288,height=320}
local floor,abs,min,max,sin,cos=math.floor,math.abs,math.min,math.max,math.sin,math.cos
local char,concat=string.char,table.concat
local side,ceil,eye=1.28,2.78,view.eye
local palettes={
    crypt={{117,105,85},{107,96,77},{82,77,66}},
    caverns={{107,100,91},{91,80,68},{76,75,69}},
    sewers={{91,107,78},{68,86,60},{65,73,56}},
    woods={{104,83,58},{91,72,43},{74,75,48}}
}
local textures={}
local function hash(x,y,s)
    local n=(x*73+y*151+s*199)%997
    return ((n*n*17+n*29)%1009)/1009
end
local function make_texture(biome,face)
    local size=128;local b=palettes[biome] or palettes.crypt
    local color=b[face==1 and 1 or face==2 and 2 or 3]
    local out={}
    for y=0,size-1 do
        for x=0,size-1 do
            local fine=hash(x,y,face)
            local coarse=sin(x*.16+sin(y*.08)*1.6)*cos(y*.12+x*.035)
            local value=.83+.20*coarse+.15*(fine-.5)
            if biome=="crypt" or biome=="sewers" then
                local bh=face==2 and 64 or (biome=="sewers" and 24 or 32)
                local bw=face==2 and 64 or (biome=="sewers" and 48 or 64)
                local row=floor(y/bh);local xx=x+(row%2)*bw/2
                local bx=xx%bw;local by=y%bh
                local edge=min(bx,bw-1-bx,by,bh-1-by)
                local seam=1.6+.8*sin(y*.35+x*.19)
                value=value*(.77+.45*hash(floor(xx/bw),row,face+2))
                if edge<seam then value=value*.19
                elseif edge<seam+2.4 then value=value*(by<bh/2 and 1.36 or .55) end
                if biome=="sewers" then value=value*(.83+.22*sin(x*.11+sin(y*.19))) end
                -- Uneven chips and dark hairline cracks, not a checker texture.
                if abs(sin(x*.072+y*.15+sin(y*.21)))<.075 and coarse<-.20 then value=value*.57 end
            elseif biome=="caverns" then
                local vein=sin(x*.095+sin(y*.13)*1.9+cos(x*.19)*.8)
                value=.70+.29*coarse+.14*(fine-.5)+.11*vein
                if abs(vein)<.065 then value=value*.52 end
                if face==2 then value=value*(.75+.23*sin(x*.21+y*.15)) end
            else
                local grain=sin(x*.27+sin(y*.09)*2.1+sin(y*.23+x*.04))
                value=.68+.25*coarse+.16*grain+.13*(fine-.5)
                if face~=2 and abs(grain)<.10 then value=value*.46 end
                if face==2 then value=value*(.84+.12*cos(y*.31+x*.11)) end
            end
            local i=(y*size+x)*3
            out[i+1]=min(255,max(0,floor(color[1]*value)))
            out[i+2]=min(255,max(0,floor(color[2]*value)))
            out[i+3]=min(255,max(0,floor(color[3]*value)))
        end
    end
    return out
end
local function texture_set(biome)
    if not palettes[biome] then biome="crypt" end
    if not textures[biome] then
        textures[biome]={make_texture(biome,1),make_texture(biome,2),make_texture(biome,3)}
    end
    return textures[biome]
end
local grids={}
-- Cache each pixel's camera ray and nearest side/floor/ceiling intersection.
-- Only the longitudinal position, terminal plane and lighting change per step.
local function grid(w,h,arched)
    local key=w..":"..h..":"..tostring(arched)
    if grids[key] then return grids[key] end
    local g={};local f=w*view.focal
    for py=0,h-1 do
        local ry=(h*.5-py-.5)/f
        local vert=ry<0 and -eye/ry or (ry>0 and (ceil-eye)/ry or 9999)
        for px=0,w-1 do
            local rx=(px+.5-w*.5)/f
            local wall=abs(rx)>.00001 and side/abs(rx) or 9999
            local d=min(wall,vert)
            local face=wall<vert and 1 or (ry<0 and 2 or 3)
            -- Elliptically vaulted cross-section, computed as a true ray /
            -- upper cylinder intersection rather than an overlaid arch image.
            if arched and ry>0 and eye+ry*d>1.52 then
                local oy=eye-1.52
                local a=rx*rx+ry*ry
                local b=2*oy*ry
                local c=oy*oy-side*side
                local hit=(-b+math.sqrt(b*b-4*a*c))/(2*a)
                if hit<d and eye+ry*hit>1.52 then d=hit;face=3 end
            end
            local vignette=max(.43,1-.34*((px-w*.5)/(w*.5))^2-.17*((py-h*.5)/(h*.5))^2)
            g[#g+1]={rx,ry,d,face,vignette}
        end
    end
    grids[key]=g;return g
end
function M.render(scene,w,h,flicker)
    w=w or M.width;h=h or M.height
    local light=max(0,min(100,scene.light or 100))
    if light==0 then return string.rep("\0",w*h*3) end
    local tx=texture_set(scene.biome)
    local arch=scene.biome~="woods"
    local rays=grid(w,h,arch)
    local result={}
    local reach=max(.4,scene.end_z)
    local offset=(scene.room or 0)*view.tile_length+(scene.step or 0)
    local brightness=(.24+.76*light/100)*(flicker or 1)
    local terminal=scene.terminal
    local stone_arch=scene.biome=="crypt" or scene.biome=="sewers"
    -- World-space variation remains stationary as the camera advances.
    local biome_seed=scene.biome=="caverns" and 17 or scene.biome=="woods" and 31 or scene.biome=="sewers" and 47 or 61
    for i=1,#rays do
        local p=rays[i];local rx,ry,d,face=p[1],p[2],p[3],p[4]
        local terminal_hit=d>=reach
        local alcove=false
        if terminal=="junction" and face==1 and d>reach-1.55 and d<reach then
            -- Side openings at the T-junction: continue the ray into a dark,
            -- shallow side passage; never preview unresolved branch contents.
            d=min(d*2.5,reach+2.4);alcove=true
        elseif terminal_hit then d=reach;face=1 end
        local x=rx*d;local y=eye+ry*d;local z=offset+d
        local u,v
        if terminal_hit then u=x*55;v=y*55
        elseif face==1 then u=z*55;v=y*55
        elseif face==3 and arch then u=z*55;v=(x+side)*70
        else u=x*55;v=z*55 end
        local t=tx[face]
        local k=((floor(v)%128)*128+floor(u)%128)*3
        local attenuation=brightness/(1+.19*d+.065*d*d)
        -- Darkness fades with distance rather than showing a bright flat back wall.
        local fog=max(0,1-(d/reach)^3)
        if terminal_hit and terminal=="dark" then fog=0 end
        if terminal_hit and terminal~="dark" then fog=.72 end
        if alcove then fog=.10 end
        local rib=z%view.tile_length
        local shape=1
        if stone_arch and not terminal_hit and face~=2 and rib<.18 then shape=.58+.34*min(1,rib/.18) end
        if face==3 then shape=shape*.69 elseif face==2 then shape=shape*.83 end
        local section=floor(z/view.tile_length)
        local variation=.82+.30*hash(section,face,biome_seed)
        local weathering=1-.13*max(0,sin(z*.73+biome_seed)*cos(y*2.1+x))
        -- Damp lower masonry and pooled floor moisture in the sewer biome.
        if scene.biome=="sewers" then
            if face==1 and y<.65 then weathering=weathering*(.72+.12*y/.65) end
            if face==2 then weathering=weathering*(.88+.12*sin(z*3+x*5)^2) end
        end
        local shade=attenuation*(.07+.93*fog)*shape*p[5]*1.95*variation*weathering
        -- An unlit terminal is a visibility boundary, not a physical wall.
        -- Fade both direct and ambient illumination into the same black void.
        local ambient=light/100*1.6
        if terminal=="dark" then
            local fade=max(0,min(1,(reach-d)/max(.4,view.tile_length)))
            shade=shade*fade
            ambient=ambient*fade
        end
        result[i]=char(
            min(255,max(0,floor(t[k+1]*shade*1.13+ambient))),
            min(255,max(0,floor(t[k+2]*shade*.97+ambient))),
            min(255,max(0,floor(t[k+3]*shade*.78+ambient))))
    end
    return concat(result)
end
return M
