local make=assert(loadfile("core/marker_controller.lua"))()
local hit,hidden,drawn,toggles=nil,0,{},{}
local c=make({raycast=function()return hit end,hide=function()hidden=hidden+1 end,
    render=function(point)drawn[#drawn+1]=point end,changed=function(on)toggles[#toggles+1]=on end})
assert(not c.press() and not c.enabled,"off by default")
c.setEnabled(true);assert(c.enabled and toggles[1]);assert(not c.press(),"miss does not place")
hit={x=1};assert(c.press() and c.point==hit);c.step();assert(drawn[1]==hit,"renders point")
hit={x=2};assert(c.press() and not c.point,"second click clears rather than moves")
assert(c.press() and c.point==hit,"third click places a new point")
c.setEnabled(false);assert(not c.point and hidden>=2,"disable removes marker")
c.setEnabled(true);c.shutdown();c.setEnabled(true);assert(not c.enabled and not c.press(),"shutdown final")
io.write("PASS: waypoint state, no-hit, toggle, cleanup\n")
