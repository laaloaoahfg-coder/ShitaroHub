-- Single local world-space waypoint. Rendering and raycasting are adapters.
return function(adapter)
    local c = {enabled=false, point=nil}
    local closed=false
    function c.setEnabled(on)
        if closed then return end
        on=on==true
        if on==c.enabled then return end
        c.enabled=on
        if not on then c.point=nil;adapter.hide() end
        adapter.changed(on)
    end
    function c.place()
        if closed or not c.enabled then return false end
        local ok,point=pcall(adapter.raycast)
        if ok and point then c.point=point;return true end
        return false
    end
    function c.remove()
        if closed or not c.enabled or not c.point then return false end
        c.point=nil;adapter.hide();return true
    end
    function c.step()
        if closed or not c.enabled or not c.point then return end
        adapter.render(c.point)
    end
    function c.shutdown()
        if closed then return end
        c.setEnabled(false);closed=true;adapter.hide()
    end
    return c
end
