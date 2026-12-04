-- Approximate association of a local shot and observed health reduction.
-- No claim of server confirmation or attribution to this player is possible.
return function(adapter)
    local c={enabled=false};local pending={};local lastSound=-math.huge;local closed=false
    function c.setEnabled(on)
        if closed then return end
        c.enabled=on==true;pending={}
    end
    function c.shot(target,now)
        if not closed and c.enabled and target then pending[target]=now+1 end
    end
    function c.health(target,old,new,now)
        if closed or not c.enabled or type(old)~="number" or type(new)~="number" then return false end
        if old<=new or old<=0 or not pending[target] then return false end
        local deadline=pending[target];pending[target]=nil
        if now>deadline or now<lastSound+0.12 then return false end
        lastSound=now;adapter.play();return true
    end
    function c.forget(target) pending[target]=nil end
    function c.shutdown() closed=true;c.enabled=false;pending={} end
    return c
end
