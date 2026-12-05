local make=assert(loadfile("core/movement_controller.lua"))()
local function humanoid(initial)
    local data={Parent={},WalkSpeed=initial,JumpPower=50,JumpHeight=7,UseJumpPower=true};local listeners={}
    local h={}
    setmetatable(h,{__index=function(_,k)return data[k]end,__newindex=function(_,k,v)
        local old=data[k];data[k]=v
        if k=="WalkSpeed" and old~=v then for _,l in ipairs(listeners) do if l.on then l.fn() end end end
    end})
    function h:watch(fn)
        local l={fn=fn,on=true};listeners[#listeners+1]=l
        return function() l.on=false end
    end
    return h,listeners
end
local h,links=humanoid(16);local root={Parent={}};local suspended=false
local adapter={resolve=function()return h,root end,watchSpeed=function(hum,fn)return hum:watch(fn)end,
    suspended=function()return suspended end,gravity=function()return 196 end,clearFall=function()end,
    shouldSlowFall=function()return false end,applyFall=function()error("unexpected")end}
local c=make(adapter);c.setValue("speed",65);c.setEnabled("speed",true)
assert(h.WalkSpeed==65 and links[1].on)
h.WalkSpeed=20;assert(h.WalkSpeed==65,"immediately repairs game reset without slider/heartbeat")
h.WalkSpeed=24;assert(h.WalkSpeed==65)
suspended=true;h.WalkSpeed=0;assert(h.WalkSpeed==0,"freecam can own speed")
suspended=false;c.step();assert(h.WalkSpeed==65)
c.setEnabled("speed",false);assert(h.WalkSpeed==0,"restore most recent external value")
h.WalkSpeed=18;assert(h.WalkSpeed==18,"disabled does not fight game")
c.setEnabled("speed",true);local old,oldLinks=h,links;h,links=humanoid(22);root={Parent={}};c.step()
assert(not oldLinks[1].on and old.WalkSpeed==18 and h.WalkSpeed==65,"respawn disconnects old watch")
h.WalkSpeed=30;assert(h.WalkSpeed==65)
c.shutdown();assert(not links[1].on and h.WalkSpeed==30,"shutdown restores speed and disconnects")
h.WalkSpeed=12;assert(h.WalkSpeed==12)
io.write("PASS: speed reset watcher, reentrancy, freecam, respawn and cleanup\n")
