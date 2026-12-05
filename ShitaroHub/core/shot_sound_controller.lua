-- Local input cue, not a hit or server-confirmed shot detector.
return function(adapter)
    local c={enabled=false};local last=-math.huge;local closed=false
    function c.setEnabled(on)
        if closed then return end
        c.enabled=on==true
        last=-math.huge
    end
    function c.shot(now)
        if closed or not c.enabled or type(now)~="number" or now<last+0.12 then return false end
        last=now;adapter.play();return true
    end
    function c.shutdown() closed=true;c.enabled=false end
    return c
end
