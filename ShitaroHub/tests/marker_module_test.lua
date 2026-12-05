local function signal()
    local s={links={}}
    function s:Connect(fn)local l={on=true,fn=fn};self.links[#self.links+1]=l;return {Disconnect=function()l.on=false end}end
    function s:Fire(...)for _,l in ipairs(self.links)do if l.on then l.fn(...)end end end
    return s
end
local V={};V.__index=function(v,k)if k=="Magnitude" then return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) end return V[k]end
local function v(x,y,z)return setmetatable({X=x,Y=y,Z=z},V)end
V.__sub=function(a,b)return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
V.__mul=function(a,b)return v(a.X*b,a.Y*b,a.Z*b)end
local controls={};local objects={}
local function object(class,props,parent)
    local o={ClassName=class,Parent=parent,Activated=signal(),InputBegan=signal(),Destroying=signal()}
    for k,val in pairs(props or {})do o[k]=val end
    if o.Name then controls[o.Name]=o end
    objects[#objects+1]=o
    function o:Destroy()self.destroyed=true end
    return setmetatable(o,{__newindex=function(t,k,val)rawset(t,k,val);if k=="Name" then controls[val]=t end end})
end
Vector2={new=function(x,y)return {X=x,Y=y}end};UDim={new=function(s,o)return {Scale=s,Offset=o}end}
UDim2={fromOffset=function(x,y)return {X={Offset=x},Y={Offset=y}}end,
    fromScale=function(x,y)return {X={Scale=x},Y={Scale=y}}end,
    new=function(xs,xo,ys,yo)return {X={Scale=xs,Offset=xo},Y={Scale=ys,Offset=yo}}end}
Color3={new=function(...)return {...}end,fromRGB=function(...)return {...}end}
local function key(name)return {Name=name}end
local keycodes={};for _,n in ipairs({"Q","W","A","S","D","E","Space","LeftShift","LeftControl","F","G","Insert","Unknown"})do keycodes[n]=key(n)end
Enum={KeyCode=keycodes,UserInputType={Keyboard="Keyboard",MouseButton1="MouseButton1",MouseButton2="MouseButton2"},
    MouseBehavior={LockCenter="LockCenter",Default="Default"},ScreenInsets={None="None"},
    ZIndexBehavior={Sibling="Sibling"},ApplyStrokeMode={Border="Border"},TextXAlignment={Center="Center"},
    RaycastFilterType={Exclude="Exclude"},RenderPriority={Last={Value=2000}}}
RaycastParams={new=function()return {}end}
math.clamp=function(x,a,b)return math.min(b,math.max(a,x))end;math.atan2=math.atan
local point=v(100,0,0);local root={Position=v(0,0,0)}
local char={PrimaryPart=root};function char:FindFirstChild(n)if n=="HumanoidRootPart" then return root end end
local player={Character=char}
local cam={ViewportSize={X=800,Y=600},CFrame={}}
function cam.CFrame:PointToObjectSpace(p)return v(p.X,p.Y,-10)end
function cam:ViewportPointToRay(x,y)self.vray={x,y};return {Origin=v(0,0,0),Direction=v(0,0,-1)}end
function cam:ScreenPointToRay(x,y)self.sray={x,y};return {Origin=v(0,0,0),Direction=v(0,0,-1)}end
function cam:WorldToViewportPoint(_)return self.projection or {X=400,Y=300,Z=10},self.onscreen~=false end
local workspace={CurrentCamera=cam,hits=0,hit=point}
function workspace:Raycast(origin,direction,params)
    self.hits=self.hits+1;self.params=params;self.rayDir=direction
    return self.hit and {Position=self.hit} or nil
end
game={GetService=function(_,n)assert(n=="Workspace");return workspace end}
local uis={InputBegan=signal(),MouseBehavior="LockCenter"}
function uis:GetFocusedTextBox()return self.focused and {} or nil end
function uis:GetMouseLocation()return {X=240,Y=170}end
local render={RenderStepped=signal()};function render:BindToRenderStep(n,p,f)self.name=n;self.priority=p;self.step=f end
function render:UnbindFromRenderStep(n)assert(n==self.name);self.unbound=true end
local gui={Destroying=signal()};local pg={};function pg:FindFirstChild()return nil end
local ui={};function ui.consumeBinding(input)ui.bindingConsumed=input end
local menu={Visible=false};local bindKey=keycodes.Insert;local isBinding=false
local ctx={player=player,uiState=ui,UserInputService=uis,gui=gui,RunService=render,window=menu,playerGui=pg,
    locale={ru={},en={}},colors={sub={},accent={}},panelGapBefore={},
    make=object,corner=function()end,localize=function()end,closeLanguageMenu=function()end,
    previewPanel=function()return {},{} end,previewRow=function()return {},object("TextLabel")end,
    settingField=function()return object("TextButton"),object("TextLabel")end,
    animate=function(obj,props)for k,val in pairs(props)do obj[k]=val end end,
    Loader={module=function(path)return assert(loadfile(path))()end},
    connect=function(s,fn)return s:Connect(fn)end,
    getBindKey=function()return bindKey end,isCapturingBind=function()return isBinding end,
    setCapturingBind=function(on)isBinding=on end,refreshBindValue=function()end}
ui.getFreeKey=function()return keycodes.F end;ui.isCapturingFree=function()return false end
assert(loadfile("modules/marker.lua"))()(ctx,{})
local icon,dist,arrow=controls.Waypoint,controls.Distance,controls.EdgeArrow
local function pressKey(k)uis.InputBegan:Fire({UserInputType="Keyboard",KeyCode=k},true)end
local function right(processed)uis.InputBegan:Fire({UserInputType="MouseButton2"},processed)end
local function left(processed)uis.InputBegan:Fire({UserInputType="MouseButton1"},processed)end
left(false);right(false);assert(workspace.hits==0 and not icon.Visible,"off by default")
pressKey(keycodes.Q);assert(controls.MarkerTrack.BackgroundTransparency==.35,"Q enables")
right(true);assert(workspace.hits==0,"right only removes, never places")
left(true);assert(workspace.hits==1 and cam.vray[1]==400 and cam.vray[2]==300,"locked/processed left uses crosshair")
assert(workspace.params.FilterDescendantsInstances[1]==cam and workspace.params.FilterDescendantsInstances[2]==char)
render.step();assert(icon.Visible and dist.Text=="28 m" and not arrow.Visible,"distance is from avatar")
root.Position=v(50,0,0);render.step();assert(dist.Text=="14 m","distance updates")
cam.onscreen=false;cam.projection={X=1000,Y=300,Z=10};render.step()
assert(icon.Visible and arrow.Visible and icon.Position.X.Offset>=758,"offscreen indicator at edge")
workspace.hit=v(200,0,0);left(true);assert(workspace.hits==2);render.step();assert(dist.Text=="42 m","left moves marker")
right(true);assert(not icon.Visible and workspace.hits==2,"right click removes")
workspace.hit=nil;left(false);render.step();assert(not icon.Visible,"no surface means no point")
workspace.hit=point;uis.MouseBehavior="Default";left(true);assert(workspace.hits==3,"processed GUI click ignored")
left(false);assert(workspace.hits==4 and cam.sray[1]==240 and cam.sray[2]==170,"unlocked cursor ray")
right(false);ui.freeCamera=true;uis.MouseBehavior="Default";left(true);assert(workspace.hits==5,"processed freecam left click accepted")
render.step();assert(icon.Visible)
pressKey(keycodes.Q);assert(controls.MarkerTrack.BackgroundTransparency==.86 and not icon.Visible,"Q toggles marker in freecam")
pressKey(keycodes.Q);left(true);render.step();assert(icon.Visible,"Q re-enables marker during freecam")
ui.freeCamera=false
menu.Visible=true;right(false);left(false);assert(icon.Visible and workspace.hits==6,"menu clicks do not modify marker")
local field=controls.MarkerKey;field.Activated:Fire();assert(ui.markerCapturing,"capture starts")
pressKey(keycodes.F);assert(not ui.markerCapturing and ui.getMarkerKey()==keycodes.Q,"camera binding rejected")
field.Activated:Fire();pressKey(keycodes.G);assert(ui.getMarkerKey()==keycodes.G,"binding changed")
menu.Visible=false;pressKey(keycodes.Q);assert(icon.Visible,"old binding no longer toggles")
pressKey(keycodes.G);assert(not icon.Visible and controls.MarkerTrack.BackgroundTransparency==.86,"new binding disables and clears")
assert(render.priority==2002,"marker renders after camera and aim")
gui.Destroying:Fire();assert(render.unbound and controls.ShitaroMarker.destroyed,"cleanup overlay and render binding")
io.write("PASS: marker UI, input, placement, distance, freecam, offscreen and rebind\n")
