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
local files={["ShitaroHub/sounds/hit_sound.mp3"]=true,["ShitaroHub/sounds/selected.txt"]=true,["ShitaroHub/sounds/custom.ogg"]=true}
isfile=function(path)return files[path]==true end
readfile=function(path)assert(path:find("selected.txt",1,true));return "custom.ogg" end
getcustomasset=function(path)assert(files[path]);return "asset://"..path end
listfiles=function()return {"ShitaroHub/sounds/custom.ogg","ShitaroHub/sounds/hit_sound.mp3","outside/secret.mp3"}end
getgenv=function()return {}end
local ctx={Players=players,player=player,uiState={},UserInputService=uis,gui=gui,RunService={Heartbeat=hb},locale={en={},ru={}},colors={text={},sub={}},
    Loader={module=function(p)return assert(loadfile(p))()end},previewPanel=function()return {}end,
    make=object,corner=function()end,localize=function()end,L=function(k)return k end,
    connect=function(sig,fn)local link=sig:Connect(fn);links[#links+1]=link;return link end}
assert(loadfile("modules/hit_sound.lua"))()(ctx,{})
local toggle,choose,apply,test,path,status=controls.HitSoundToggle,controls.HitSoundChoose,controls.HitSoundApply,controls.HitSoundTest,controls.HitSoundPath,controls.HitSoundStatus
assert(path.Text=="hit_sound.mp3" and #soundCreated==0)
choose.Activated:Fire();assert(path.Text=="custom.ogg","helper selection")
choose.Activated:Fire();assert(path.Text=="custom.ogg","list first file")
choose.Activated:Fire();assert(path.Text=="hit_sound.mp3","list next file")
path.Text="../private.mp3";apply.Activated:Fire();assert(#soundCreated==0 and status.Text=="hitsound.missing","unsafe path rejected")
path.Text="hit_sound.mp3";apply.Activated:Fire();local sound=soundCreated[1]
assert(sound and sound.SoundId=="asset://ShitaroHub/sounds/hit_sound.mp3" and status.Text=="hitsound.ready")
test.Activated:Fire();assert(sound.plays==1,"test plays")
toggle.Activated:Fire();assert(toggle.Text=="hitsound.on")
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
os.clock=oldClock
io.write("PASS: custom hit-sound UI, approximate hit tracking and cleanup\n")
