-- Exercise the real menu and freecam key event listeners in registration order.
local function source(path)local f=assert(io.open(path,"rb"));local s=f:read("*a");f:close();return s end
local function section(s,a,b)local i=assert(s:find(a,1,true));return s:sub(i,assert(s:find(b,i,true))-1)end
local camera=section(source("modules/camera.lua"),"    connect(UserInputService.InputBegan, function(input)","\n    layoutPreview()")
local menu=section(source("core/ui.lua"),"connect(UserInputService.InputBegan, function(input)\n    -- Rebinding mode", "\n-- Watermark metrics")
local listeners={};local uis={InputBegan={}}
function uis:GetFocusedTextBox()return nil end
local K={Unknown="unknown",Insert="insert",F="f",Q="q",G="g"}
local ui={};function ui.consumeBinding(input)ui.bindingConsumed=input end
ui.getMarkerKey=function()return K.Q end
local env
env=setmetatable({uiState=ui,UserInputService=uis,Enum={KeyCode=K,UserInputType={Keyboard="keyboard"}},
    connect=function(_,fn)listeners[#listeners+1]=fn end,ctx={getBindKey=function()return K.Insert end,isCapturingBind=function()return env.capturingBind end},
    capturingFree=true,freeKey=K.F,freeState=nil,refreshKey=function()end,
    cancelFreeCapture=function()env.capturingFree=false end,
    setFree=function()env.freeToggles=env.freeToggles+1 end,freeToggles=0,
    capturingBind=false,bindKey=K.Insert,refreshBindValue=function()end,toggleMenu=function()env.menuToggles=env.menuToggles+1 end,menuToggles=0,
},{__index=_G})
ui.isCapturingFree=function()return env.capturingFree end;ui.getFreeKey=function()return env.freeKey end
assert(load(camera,"camera bind","t",env))();assert(load(menu,"menu bind","t",env))()
local function input(k)local e={UserInputType="keyboard",KeyCode=k};for _,fn in ipairs(listeners)do fn(e)end;ui.bindingConsumed=nil end
input(K.Insert);assert(env.freeKey==K.F and not env.capturingFree and env.menuToggles==0,"menu key cancels freecam capture without toggling")
env.capturingFree=true;input(K.Q);assert(env.freeKey==K.F,"marker key cannot be assigned to freecam")
env.capturingFree=true;input(K.G);assert(env.freeKey==K.G and env.freeToggles==0,"captured freecam key does not trigger it")
env.capturingBind=true;input(K.Q);assert(env.bindKey==K.Insert and env.menuToggles==0,"marker key cannot be assigned to menu")
env.capturingBind=true;input(K.G);assert(env.bindKey==K.Insert,"freecam key cannot be assigned to menu")
ui.markerCapturing=true;input(K.Insert);assert(env.menuToggles==0,"menu ignores marker capture")
ui.markerCapturing=false;input(K.Insert);assert(env.menuToggles==1,"menu key still works")
io.write("PASS: menu/freecam/marker key capture coordination\n")
