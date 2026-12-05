-- Exercise the real menu/freecam handoff and the shared metatable guard.
local f=assert(io.open("core/ui.lua","rb"));local src=f:read("*a");f:close()
local a=assert(src:find("local cursorLocked = false",1,true))
local b=assert(src:find("toggleMenu = function()",a,true))
local portion=src:sub(a,b-1)
local state={};local window={Visible=false};local hooks=0
local uis={MouseBehavior="Default",MouseIconEnabled=true,ModalEnabled=false}
local player={CameraMode="Classic",CameraMinZoomDistance=.5,CameraMaxZoomDistance=64}
local meta={__newindex=function(self,k,v)rawset(self,k,v)end}
local env=setmetatable({uiState=state,window=window,player=player,UserInputService=uis,
    workspace={CurrentCamera=nil},
    Enum={MouseBehavior={Default="Default",LockCenter="LockCenter"},CameraMode={Classic="Classic",LockFirstPerson="First"}},
    getrawmetatable=function()return meta end,
    hookmetamethod=function(_,key,fn)assert(key=="__newindex");local old=meta.__newindex;meta.__newindex=fn;hooks=hooks+1;return old end,
},{__index=_G})
local build=assert(load(portion.."\nreturn forceCursor,releaseCursor,verifyHooks","handoff","t",env))
local open,close,verify=build()
local function menuOpen()window.Visible=true;open()end
local function menuClose()window.Visible=false;close()end
-- Game locked: entering freecam from menu must remember lock rather than Default.
uis.MouseBehavior="LockCenter";menuOpen();local first=state.captureFreeCursor();assert(first.behavior=="LockCenter")
state.freeCamera=true;menuClose();assert(uis.MouseBehavior=="LockCenter")
state.freeCamera=false;state.restoreFreeCursor(first);assert(uis.MouseBehavior=="LockCenter")
-- Game unlocked: freecam entered from menu must restore Default, not its own lock.
uis.MouseBehavior="Default";menuOpen();local second=state.captureFreeCursor();state.freeCamera=true
menuClose();assert(uis.MouseBehavior=="LockCenter")
state.freeCamera=false;state.restoreFreeCursor(second);assert(uis.MouseBehavior=="Default")
-- Modal and icon state are restored as well after freecam/menu nesting.
uis.MouseBehavior="Default";uis.MouseIconEnabled=false;uis.ModalEnabled=true
local modal=state.captureFreeCursor();state.freeCamera=true;uis.MouseBehavior="LockCenter"
menuOpen();menuClose();assert(uis.ModalEnabled==false)
state.freeCamera=false;state.restoreFreeCursor(modal)
assert(uis.MouseIconEnabled==false and uis.ModalEnabled==true,"freecam restores icon and modal state")
uis.MouseIconEnabled=true;uis.ModalEnabled=false
-- Enter freecam while menu is closed, then disable it inside the menu.
uis.MouseBehavior="Default";local third=state.captureFreeCursor();state.freeCamera=true;uis.MouseBehavior="LockCenter"
menuOpen();state.freeCamera=false;state.restoreFreeCursor(third);assert(uis.MouseBehavior=="Default")
menuClose();assert(uis.MouseBehavior=="Default","menu must not restore freecam's temporary lock")
-- The reverse initial mode must retain the game lock.
uis.MouseBehavior="LockCenter";local fourth=state.captureFreeCursor();state.freeCamera=true
menuOpen();state.freeCamera=false;state.restoreFreeCursor(fourth);menuClose()
assert(uis.MouseBehavior=="LockCenter")
-- One hook for the shared Roblox metatable; repeated verification does not
-- continuously install nested hooks or suppress writes to unrelated objects.
menuOpen();local initial=hooks
for _=1,100 do verify() end
assert(hooks==initial,"verification must not stack mutually competing hooks")
local unrelated={};meta.__newindex(unrelated,"CameraMode","custom")
assert(unrelated.CameraMode=="custom","other instances are not blocked")
meta.__newindex(uis,"MouseBehavior","Default")
menuClose();assert(uis.MouseBehavior=="Default","latest blocked game request is handed back")
-- If another script installs a new hook, we re-install once, not every frame.
menuOpen();local previous=meta.__newindex
meta.__newindex=function(...)return previous(...)end
verify();local after=hooks;for _=1,100 do verify() end
assert(hooks==after and after==initial+1,"re-hook once after external replacement")
menuClose()
local cam=assert(io.open("modules/camera.lua","rb")):read("*a")
assert(cam:find("uiState.captureFreeCursor()",1,true) and cam:find("uiState.restoreFreeCursor(fs.mouse)",1,true),"camera uses handoff")
io.write("PASS: freecam/menu cursor handoffs, game intent and single hook\n")
