local M={}
M.width=1080
M.threshold=135
M.duration=0.18
function M.index(index,direction,count)
    return ((index-1+direction)%count)+1
end
function M.direction(dx,dy)
    if math.abs(dx)>=M.threshold and math.abs(dx)>math.abs(dy) then
        return dx<0 and 1 or -1
    end
end
function M.offset(dx)
    return math.max(-M.width,math.min(M.width,dx))
end
function M.move(node,origin,offset)
    local p=vmath.vector3(origin)
    p.x=p.x+offset
    gui.set_position(node,p)
end
function M.animate(node,origin,offset,callback)
    local p=vmath.vector3(origin)
    p.x=p.x+offset
    gui.animate(node,gui.PROP_POSITION,p,gui.EASING_OUTQUAD,M.duration,0,callback)
end
return M
