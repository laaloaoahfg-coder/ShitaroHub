local function signal()
    local s={items={}}
    function s:Connect(f) local i={on=true,fn=f};self.items[#self.items+1]=i;return {Disconnect=function() i.on=false end} end
    function s:Fire(...) for _,i in ipairs(self.items) do if i.on then i.fn(...) end end end
    return s
end
local controls={};local soundCreated={}
local function object(class,props,parent)
    local o={ClassName=class,Parent=parent,Activated=signal()};for k,v in pairs(props or {}) do o[k]=v end
    if o.Name then controls[o.Name]=o end
    function o:Destroy() self.destroyed=true;self.Parent=nil end
    if class=="Sound" then
        function o:Stop() self.stops=(self.stops or 0)+1 end
        function o:Play() self.plays=(self.plays or 0)+1 end
        soundCreated[#soundCreated+1]=o
    end
    return setmetatable(o,{__newindex=function(t,k,v) rawset(t,k,v);if k=="Name" then controls[v]=t end end})
end
Instance={new=function(class)return object(class)end}
Color3={new=function()return {}end};UDim={new=function()return {}end}
Vector2={new=function(...)return {...}end}
UDim2={fromOffset=function(...)return {...}end,fromScale=function(...)return {...}end,new=function(...)return {...}end}
Enum={TextXAlignment={Center="Center"},UserInputType={MouseButton1="MouseButton1"},RaycastFilterType={Exclude="Exclude"},MouseBehavior={LockCenter="LockCenter"}}
local audioService={};game={GetService=function(_,n)assert(n=="SoundService");return audioService end}
local char={Parent={}};local tool={Activated=signal(),Parent=char};function tool:IsA(k) return k=="Tool" end
function char:GetChildren()return {tool}end
local player={Character=char}
local uis={InputBegan=signal(),InputEnded=signal(),WindowFocusReleased=signal(),focused=false}
function uis:GetFocusedTextBox()return self.focused and {} or nil end
local gui={Destroying=signal()};local hb=signal();local links={};local fakeTime=0;local oldClock=os.clock;os.clock=function()return fakeTime end
local file=assert(io.open("assets/hit_sound_v1.mp3","rb"));local bytes=file:read("*a");file:close()
assert(#bytes>1000 and #bytes<1024*1024,"bundled audio exists")
local fetches,writes=0,0
isfolder=function()return true end;makefolder=function()end
writefile=function(path,data) assert(path=="ShitaroHub/cache/hit_sound_v1/hit_sound_v1.mp3" and data==bytes);writes=writes+1 end
getcustomasset=function(path)assert(path=="ShitaroHub/cache/hit_sound_v1/hit_sound_v1.mp3");return "asset://bundled" end
getgenv=function()return {}end
local queued={};task={spawn=function(fn)queued[#queued+1]=fn end}
local function runTask() local fn=table.remove(queued,1);assert(fn);fn() end
local ctx={player=player,uiState={},UserInputService=uis,gui=gui,RunService={Heartbeat=hb},locale={en={},ru={}},colors={text={},sub={},accent={}},
    Loader={module=function(p)return assert(loadfile(p))()end,fetch=function(p)assert(p=="assets/hit_sound_v1.mp3");fetches=fetches+1;return bytes end},
    previewPanel=function()return {}end,previewRow=function()return object("Frame"),object("TextLabel")end,
    make=object,corner=function()end,localize=function()end,L=function(k)return k end,
    animate=function(obj,properties)for k,v in pairs(properties)do obj[k]=v end end,
    connect=function(sig,fn)local link=sig:Connect(fn);links[#links+1]=link;return link end}
assert(loadfile("modules/hit_sound.lua"))()(ctx,{})
local toggle,test,status=controls.HitSoundToggle,controls.HitSoundTest,controls.HitSoundStatus
assert(not controls.HitSoundChoose and not controls.HitSoundApply and not controls.HitSoundPath,"no custom file UI")
assert(#soundCreated==0 and fetches==0,"disabled and lazy by default")
test.Activated:Fire();assert(status.Text=="hitsound.loading" and #queued==1 and #soundCreated==0)
runTask();local sound=soundCreated[1]
assert(fetches==1 and writes==1 and sound.SoundId=="asset://bundled" and sound.plays==1 and status.Text=="hitsound.ready","fetches bundled sound and tests")
toggle.Activated:Fire();assert(controls.HitSoundTrack.BackgroundTransparency==.35 and fetches==1,"reuses sound")
-- The cue depends only on input, not targets, raycasts or health.
fakeTime=1;uis.InputBegan:Fire({UserInputType="MouseButton1"},true)
assert(sound.plays==2,"processed fire input plays immediately without targets")
tool.Activated:Fire();assert(sound.plays==2,"duplicate Tool event is suppressed")
fakeTime=1.06;hb:Fire();assert(sound.plays==2,"held input is rate limited")
fakeTime=1.13;hb:Fire();assert(sound.plays==2,"held clip is allowed to finish")
fakeTime=2.43;hb:Fire();assert(sound.plays==3,"held input repeats after clip duration")
uis.InputEnded:Fire({UserInputType="MouseButton1"});fakeTime=2.8;hb:Fire()
assert(sound.plays==3,"release stops repeats")
fakeTime=3;tool.Activated:Fire();assert(sound.plays==4,"Tool activation plays without mouse")
local oldTool=tool;local char2={Parent={}};local tool2={Activated=signal(),Parent=char2}
function tool2:IsA(k)return k=="Tool" end;function char2:GetChildren()return {tool2}end
player.Character=char2;fakeTime=4;oldTool.Activated:Fire();assert(sound.plays==4,"old character cannot play before reconciliation")
hb:Fire();assert(not oldTool.Activated.items[1].on,"respawn disconnects old Tool")
tool2.Activated:Fire();assert(sound.plays==5,"respawned Tool works")
fakeTime=5;ctx.uiState.menuOpen=true;uis.InputBegan:Fire({UserInputType="MouseButton1"},true);tool2.Activated:Fire()
assert(sound.plays==5,"hub menu input does not play")
ctx.uiState.menuOpen=false;uis.focused=true;fakeTime=6;uis.InputBegan:Fire({UserInputType="MouseButton1"},false)
tool2.Activated:Fire();assert(sound.plays==5,"text input does not play")
uis.focused=false;ctx.uiState.freeCamera=true;fakeTime=7;uis.InputBegan:Fire({UserInputType="MouseButton1"},false)
assert(sound.plays==5,"free camera does not play")
ctx.uiState.freeCamera=false;fakeTime=8;uis.InputBegan:Fire({UserInputType="MouseButton1"},false)
assert(sound.plays==6);uis.WindowFocusReleased:Fire();fakeTime=10;hb:Fire();assert(sound.plays==6,"focus loss stops held input")
fakeTime=11;uis.InputBegan:Fire({UserInputType="MouseButton1"},false);assert(sound.plays==7)
ctx.uiState.menuOpen=true;hb:Fire();ctx.uiState.menuOpen=false;fakeTime=13;hb:Fire()
assert(sound.plays==7,"opening menu clears held input")
toggle.Activated:Fire();assert(not tool2.Activated.items[1].on,"disable disconnects tools")
fakeTime=14;uis.InputBegan:Fire({UserInputType="MouseButton1"},false);assert(sound.plays==7,"disabled input ignored")
for _,link in ipairs(links) do link:Disconnect() end
gui.Destroying:Fire();assert(sound.destroyed,"destroy cleans sound despite shared disconnection")
-- A delayed download must not enable or create sound after cancellation.
local gui2={Destroying=signal()};ctx.gui=gui2
assert(loadfile("modules/hit_sound.lua"))()(ctx,{})
local toggle2,status2=controls.HitSoundToggle,controls.HitSoundStatus
local before=#soundCreated
toggle2.Activated:Fire();assert(#queued==1 and status2.Text=="hitsound.loading")
toggle2.Activated:Fire();assert(status2.Text=="hitsound.off")
runTask();assert(#soundCreated==before,"canceled request is inert")
-- An unsupported executor or invalid payload fails without enabling sound.
local originalAsset=getcustomasset;getcustomasset=nil
toggle2.Activated:Fire();runTask();assert(status2.Text=="hitsound.missing" and #soundCreated==before)
getcustomasset=originalAsset
local originalFetch=ctx.Loader.fetch;ctx.Loader.fetch=function()return string.rep("x",2000) end
toggle2.Activated:Fire();runTask();assert(status2.Text=="hitsound.missing" and #soundCreated==before)
ctx.Loader.fetch=originalFetch
toggle2.Activated:Fire();gui2.Destroying:Fire();runTask();assert(#soundCreated==before,"closing during download cancels sound")
os.clock=oldClock
io.write("PASS: bundled sound UI, fire input and cleanup\n")
