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
local player={}
local uis={InputBegan=signal(),InputEnded=signal(),WindowFocusReleased=signal()}
function uis:GetFocusedTextBox() return self.focused and {} or nil end
local enemy={attrs={Health=100,MaxHealth=100},changed={Health=signal(),MaxHealth=signal()},CharacterAdded=signal(),CharacterRemoving=signal()}
function enemy:GetAttribute(k)return self.attrs[k]end
function enemy:GetAttributeChangedSignal(k)return self.changed[k]end
function enemy:set(k,v)self.attrs[k]=v;self.changed[k]:Fire()end
local players={PlayerAdded=signal(),PlayerRemoving=signal()}
function players:GetPlayers()return {player,enemy}end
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
local ctx={player=player,Players=players,uiState={},UserInputService=uis,gui=gui,RunService={Heartbeat=hb},locale={en={},ru={}},colors={text={},sub={},accent={}},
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
enemy:set("Health",80);assert(sound.plays==1,"other damage without local fire is silent")
local mouse={UserInputType="MouseButton1"}
fakeTime=1;uis.InputBegan:Fire(mouse,true)
enemy:set("Health",45);assert(sound.plays==2,"local fire and health loss play")
enemy:set("Health",0);assert(sound.plays==3,"lethal damage plays")
uis.InputEnded:Fire(mouse);fakeTime=1.5;enemy:set("Health",100);enemy:set("Health",90)
assert(sound.plays==4,"brief delay after release supports replication")
fakeTime=2;enemy:set("Health",80);assert(sound.plays==4,"old fire cannot trigger")
uis.InputBegan:Fire(mouse,true);ctx.uiState.isTeammate=function()return true end;ctx.uiState.refreshSides=function()end
enemy:set("Health",70);assert(sound.plays==4,"known teammate excluded")
ctx.uiState.isTeammate=function()return false end
ctx.uiState.menuOpen=true;hb:Fire();enemy:set("Health",60);assert(sound.plays==4,"menu cancels shot")
ctx.uiState.menuOpen=false;enemy:set("Health",50);assert(sound.plays==4,"menu does not leave firing stuck")
uis.InputBegan:Fire(mouse,true);uis.WindowFocusReleased:Fire();enemy:set("Health",40);assert(sound.plays==4,"focus loss cancels firing")
local char={};local tool={Parent=char,Activated=signal()};function tool:IsA(k)return k=="Tool" end
function char:GetChildren()return {tool}end;player.Character=char
fakeTime=3;hb:Fire();tool.Activated:Fire();enemy:set("Health",30);assert(sound.plays==5,"Tool activation counts as firing")
fakeTime=4;enemy:set("Health",20);assert(sound.plays==5,"Tool shot window expires")
toggle.Activated:Fire();assert(controls.HitSoundTrack.BackgroundTransparency==.86,"disable sound")
enemy:set("Health",0);assert(sound.plays==5,"disabled health loss is silent")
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
io.write("PASS: bundled sound UI and cleanup\n")
