local create=assert(loadfile("core/item_skin_controller.lua"))()
local groups={};local created,destroyed=0,0;local fail=false
local adapter={
    scan=function() return groups end,
    valid=function(v,a) return v.alive and v.anchor==a end,
    create=function(anchor) if fail then error("failure") end;created=created+1;return {alive=true,anchor=anchor} end,
    destroy=function(v) v.alive=false;destroyed=destroyed+1 end,
    hide=function(p) local old=p.opacity;p.opacity=1;return old end,
    maintain=function(p) p.opacity=1 end,
    restore=function(p,old) if p.opacity==1 then p.opacity=old end end,
}
local c=create(adapter);local item,anchor={},{};local part={opacity=0.2};local part2={opacity=0}
groups={{id=item,anchor=anchor,parts={part}}}
c.step();assert(created==0 and part.opacity==0.2,"off by default")
fail=true;c.setEnabled(true);assert(created==0 and part.opacity==0.2,"failed create must not hide tool")
fail=false;c.step();assert(created==1 and part.opacity==1,"created before hide")
part.opacity=0.4;c.step();assert(part.opacity==1,"maintains hidden")
groups[1].parts={part2};c.step();assert(part.opacity==0.2 and part2.opacity==1,"changed parts restored")
part2.opacity=0.7;c.setEnabled(false);assert(part2.opacity==0.7 and destroyed==1,"respects external change on disable")
groups={{id=item,anchor=anchor,parts={part}}};c.setEnabled(true);assert(created==2 and part.opacity==1)
groups[1].anchor={};c.step();assert(created==3 and destroyed==2 and part.opacity==1,"anchor replacement")
groups={};c.step();assert(destroyed==3 and part.opacity==0.2,"unequip cleanup")
local cameraItem={};groups={{id=item,anchor=anchor,parts={part}},{id=cameraItem,anchor={},parts={part2}}}
c.step();assert(created==5 and part.opacity==1 and part2.opacity==1)
c.shutdown();assert(destroyed==5 and part.opacity==0.2 and part2.opacity==0.7,"shutdown clears all")
c.setEnabled(true);c.step();assert(created==5,"shutdown is final")
-- A broken rotation/scale update must restore the item, not leave it hidden.
local updateFailure=false;adapter.update=function() if updateFailure then error("broken weld") end end
local d=create(adapter);groups={{id=item,anchor=anchor,parts={part}}};d.setEnabled(true)
assert(part.opacity==1)
updateFailure=true;d.step();assert(part.opacity==0.2,"update error restores original")
updateFailure=false;d.step();assert(part.opacity==1,"visual may be recreated")
d.shutdown();assert(part.opacity==0.2)
io.write("PASS: item skin lifecycle, restoration and failures\n")
