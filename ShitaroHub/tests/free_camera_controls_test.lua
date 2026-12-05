local f=assert(io.open("modules/camera.lua","rb"));local s=f:read("*a");f:close()
local a=assert(s:find("            local x, y, z = 0, 0, 0",1,true))
local b=assert(s:find("            local rotation = CFrame.Angles",a,true))
local movement=s:sub(a,b-1)
local down={};local env=setmetatable({Enum={KeyCode={W="W",A="A",S="S",D="D",Q="Q",E="E",Space="Space",LeftControl="Control"}},
    isDown=function(k)return down[k]==true end},{__index=_G})
local evaluate=assert(load(movement.."\nreturn x,y,z","free camera controls","t",env))
local function check(keys,expectedY)
    down={};for _,key in ipairs(keys)do down[key]=true end
    local x,y,z=evaluate();assert(y==expectedY,"vertical camera movement mismatch");return x,z
end
check({"Q"},0);check({"E"},0);check({"Q","E"},0)
check({"Space"},1);check({"Control"},-1);check({"Space","Control"},0)
local x,z=check({"W","D","Q","E"},0);assert(x==1 and z==-1,"horizontal flight preserved")
local esp=assert(io.open("modules/esp.lua","rb")):read("*a")
assert(s:find('ctx.Loader.module("modules/marker.lua")(ctx, camScroll)',1,true),"marker lives in right camera column")
assert(not esp:find('ctx.Loader.module("modules/marker.lua")(ctx, visualsScroll)',1,true),"not in left column")
io.write("PASS: freecam Q/E disabled, Space/Ctrl and horizontal movement preserved, marker right\n")
