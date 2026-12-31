-- Pure presentation layout; service logic and saves do not depend on the map.
local M={}
local layout=require("systems.town_layout")
M.map={x=540,y=895,width=1000,height=1500}
M.label_width=270
M.label_height=64
M.target_width=290
M.target_height=260
function M.hotspots()
    local sites={}
    local m=M.map
    for _,entry in ipairs(layout) do
        local x=m.x+(entry.x-.5)*m.width
        local label_y=m.y+(entry.label_y-.5)*m.height
        local bottom=label_y-M.label_height/2
        local height=entry.label_y>.65 and (m.y+m.height/2-bottom) or M.target_height
        sites[#sites+1]={
            name=entry.name,frame=entry.frame,x=x,label_y=label_y,
            y=bottom+height/2,
            width=M.target_width,height=height,
            art_y=m.y+(entry.y-.5)*m.height
        }
    end
    return sites
end
function M.interior(name)
    for _,site in ipairs(layout) do
        if site.name==name then return site.frame end
    end
end
return M
