-- Execute the actual cursor handoff functions with lightweight camera mocks.
local f=assert(io.open("core/ui.lua","rb"));local src=f:read("*a");f:close()
local a=assert(src:find("local function forceCursor()",1,true))
local b=assert(src:find("\ntoggleMenu = function()",a,true))
local code=src:sub(a,b-1)
local env=setmetatable({
    uiState={},cursorLocked=false,installCursorHook=function()end,
    writeCursor=function()end,Enum={CameraMode={LockFirstPerson="first",Classic="classic"},MouseBehavior={Default="default"}},
    UserInputService={MouseBehavior="locked",MouseIconEnabled=false,ModalEnabled=false},
    workspace={CurrentCamera={CFrame={Position={}},Focus={Position={}}}},
},{__index=_G})
local pos={__sub=function()return {Magnitude=env.distance}end}
setmetatable(env.workspace.CurrentCamera.CFrame.Position,pos)
local build=assert(load("local savedMode,savedZoom,lastPointer,pulledFrom,restoreTries\n"..code.."\nreturn forceCursor,releaseCursor","cursor","t",env))
local function check(mode,distance,expected)
    env.player={CameraMode=mode,CameraMinZoomDistance=.5,CameraMaxZoomDistance=64};env.distance=distance
    local force,release=build();force()
    assert(env.player.CameraMaxZoomDistance==expected,"preserves first-person zoom, leaves third-person alone")
    assert(env.player.CameraMode=="classic","unlocks cursor in first person")
    release();assert(env.player.CameraMode==mode and env.player.CameraMinZoomDistance==.5 and env.player.CameraMaxZoomDistance==64,"restores zoom and mode")
end
check("first",.5,.5);check("classic",.5,.5);check("classic",8,64)
print("PASS: menu first-person zoom pin and cursor release")
