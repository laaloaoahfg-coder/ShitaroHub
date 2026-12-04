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
    return o
end
Instance={new=function(class)return object(class)end}
Color3={new=function()return {}end};UDim={new=function()return {}end}
UDim2={fromOffset=function(...)return {...}end,new=function(...)return {...}end}
Enum={TextXAlignment={Center="Center"},UserInputType={MouseButton1="MouseButton1"},RaycastFilterType={Exclude="Exclude"}}
local vector={};vector.__mul=function()return setmetatable({},vector)end
RaycastParams={new=function()return {}end}
local cam={ViewportSize={X=100,Y=100},GetDescendants=function()return {}end}
function cam:ViewportPointToRay(x,y) assert(x==50 and y==50);return {Origin={},Direction=setmetatable({},vector)} end
local enemyChar={Parent={}}
function enemyChar:IsA(k)return k=="Model" end
local hum={Health=100,Parent=enemyChar,HealthChanged=signal()}
function enemyChar:FindFirstChildOfClass(k) if k=="Humanoid" then return hum end end
local targetPart={Parent=enemyChar};function targetPart:IsA()return false end
local world={CurrentCamera=cam};function world:Raycast(_,_,params) assert(params.FilterDescendantsInstances[1]==cam);return {Instance=targetPart} end
local audioService={};game={GetService=function(_,n)if n=="Workspace" then return world elseif n=="SoundService" then return audioService end error(n) end}
local char={Parent={}};local tool={Activated=signal(),Parent=char};function tool:IsA(k) return k=="Tool" end
function char:GetChildren()return {tool}end
local player={Character=char};local other={Character=enemyChar};local players={}
function players:GetPlayers()return {player,other}end
function players:GetPlayerFromCharacter(model)if model==enemyChar then return other end end
local uis={InputBegan=signal(),InputEnded=signal()};function uis:GetFocusedTextBox()return nil end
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
local ctx={Players=players,player=player,uiState={},UserInputService=uis,gui=gui,RunService={Heartbeat=hb},locale={en={},ru={}},colors={text={},sub={}},
    Loader={module=function(p)return assert(loadfile(p))()end,fetch=function(p)assert(p=="assets/hit_sound_v1.mp3");fetches=fetches+1;return bytes end},
    previewPanel=function()return {}end,make=object,corner=function()end,localize=function()end,L=function(k)return k end,
    connect=function(sig,fn)local link=sig:Connect(fn);links[#links+1]=link;return link end}
assert(loadfile("modules/hit_sound.lua"))()(ctx,{})
local toggle,test,status=controls.HitSoundToggle,controls.HitSoundTest,controls.HitSoundStatus
assert(not controls.HitSoundChoose and not controls.HitSoundApply and not controls.HitSoundPath,"no custom file UI")
assert(#soundCreated==0 and fetches==0,"disabled and lazy by default")
test.Activated:Fire();assert(status.Text=="hitsound.loading" and #queued==1 and #soundCreated==0)
runTask();local sound=soundCreated[1]
assert(fetches==1 and writes==1 and sound.SoundId=="asset://bundled" and sound.plays==1 and status.Text=="hitsound.ready","fetches bundled sound and tests")
toggle.Activated:Fire();assert(toggle.Text=="hitsound.on" and fetches==1,"reuses sound")
fakeTime=1;uis.InputBegan:Fire({UserInputType="MouseButton1"},false);hum.Health=90;hum.HealthChanged:Fire(90)
assert(sound.plays==2,"recent shot + target health drop produces cue")
hum.Health=80;hum.HealthChanged:Fire(80);assert(sound.plays==2,"unmarked health drop ignored")
uis.InputEnded:Fire({UserInputType="MouseButton1"})
fakeTime=3;uis.InputBegan:Fire({UserInputType="MouseButton1"},true);hum.Health=70;hum.HealthChanged:Fire(70)
assert(sound.plays==2,"processed UI input ignored")
fakeTime=4;tool.Activated:Fire();hum.Health=60;hum.HealthChanged:Fire(60);assert(sound.plays==3,"tool activation also tracks shot")
local oldHum=hum
local newChar={Parent={}};function newChar:IsA(k)return k=="Model" end
local newHum={Health=100,Parent=newChar,HealthChanged=signal()}
function newChar:FindFirstChildOfClass(k) if k=="Humanoid" then return newHum end end
other.Character=newChar;enemyChar=newChar;hum=newHum;targetPart.Parent=newChar
fakeTime=5;hb:Fire();assert(not oldHum.HealthChanged.items[1].on,"respawn disconnects old health")
tool.Activated:Fire();hum.Health=90;hum.HealthChanged:Fire(90);assert(sound.plays==4,"new character is observed")
toggle.Activated:Fire();assert(not hum.HealthChanged.items[1].on,"disable immediately disconnects")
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
io.write("PASS: bundled hit-sound UI, approximate hit tracking and cleanup\n")
