local function signal()
    local s={links={}}
    function s:Connect(fn)
        local it={fn=fn,on=true};self.links[#self.links+1]=it
        return {Disconnect=function() it.on=false end}
    end
    function s:Fire(...) for _,it in ipairs(self.links) do if it.on then it.fn(...) end end end
    return s
end
local objects={}
local function object(class,name,parent)
    local obj={ClassName=class,Name=name or class,Parent=parent,children={},Activated=signal(),LocalTransparencyModifier=0}
    if parent then parent.children[#parent.children+1]=obj end
    function obj:IsA(k) return self.ClassName==k or (k=="BasePart" and self.ClassName=="Part") end
    function obj:GetChildren() local a={};for _,p in ipairs(self.children) do if p.Parent==self then a[#a+1]=p end end;return a end
    function obj:GetDescendants()
        local a={};local function visit(node) for _,p in ipairs(node:GetChildren()) do a[#a+1]=p;visit(p) end end
        visit(self);return a
    end
    function obj:FindFirstChild(n,recursive)
        local nodes=recursive and self:GetDescendants() or self:GetChildren()
        for _,p in ipairs(nodes) do if p.Name==n then return p end end
    end
    function obj:Destroy() self.destroyed=true;self.Parent=nil end
    objects[#objects+1]=obj;return obj
end
-- Emulate Parent assignment updating Roblox child lists.
local function instance(class)
    local o=object(class);local actualParent
    return setmetatable(o,{__newindex=function(t,k,v)
        if k=="Parent" then actualParent=v;if v then v.children[#v.children+1]=t end else rawset(t,k,v) end
    end,__index=function(_,k) if k=="Parent" then return actualParent end end})
end
local function fakeInstance(class)
    local o=instance(class);rawset(o,"Parent",nil);return o
end
Instance={new=fakeInstance};UDim2={fromOffset=function(...)return {...}end,new=function(...)return {...}end}
UDim={new=function(...)return {...}end};Vector3={new=function(...)return {...}end}
Vector2={new=function(...)return {...}end};Color3={new=function(...)return {...}end,fromRGB=function(...)return {...}end}
local cf={};cf.__mul=function(a,b) return setmetatable({op="mul",a=a,b=b},cf) end
CFrame={new=function(...)return setmetatable({op="new",args={...}},cf)end,
    Angles=function(...)return setmetatable({op="angles",args={...}},cf)end}
Enum={TextXAlignment={Center="Center"},Material={SmoothPlastic="SmoothPlastic"},MeshType={FileMesh="FileMesh"},ScaleType={Fit="Fit"}}
local world=object("Workspace","Workspace");world.CurrentCamera=object("Camera","Camera",world)
game={GetService=function(_,n) assert(n=="Workspace");return world end}
local char=object("Model","Character",object("Folder","World"));local tool=object("Tool","Rifle",char)
local handle=object("Part","Handle",tool);handle.CFrame=CFrame.new();local barrel=object("Part","Barrel",tool)
local cameraGun=object("Model","Weapon",world.CurrentCamera);local gun=object("Part","Handle",cameraGun);gun.CFrame=CFrame.new()
local hand=object("Part","RightHand",cameraGun);local arm=object("Part","RightLowerArm",cameraGun);local unrelated=object("Model","Unrelated",world.CurrentCamera)
local unrelatedPart=object("Part","Handle",unrelated)
local gui={Destroying=signal()};local hb=signal();local links={};local player={Character=char}
local buf=assert(io.open("models/rubber_item_v1.mesh","rb"));local meshData=buf:read("*a");buf:close()
local image=assert(io.open("models/rubber_item_preview_v1.png","rb"));local pngData=image:read("*a");image:close()
local env={};getgenv=function() return env end
local wrote=false
isfolder=function() return true end;makefolder=function() end;writefile=function(_,s) assert(s==meshData or s==pngData);if s==meshData then wrote=true end end
getcustomasset=function() return "asset://model" end
task={spawn=function(fn) fn() end};local oldClock=os.clock;local time=10;os.clock=function() return time end
local page={Visible=true,changed=signal()}
function page:GetPropertyChangedSignal(n) assert(n=="Visible");return self.changed end
local sliders={}
local ctx={player=player,gui=gui,RunService={Heartbeat=hb},locale={en={},ru={}},colors={sub={},dim={}},tabs={[5]={page=page}},
    Loader={fetch=function(p) if p:find("preview",1,true) then return pngData end return meshData end,module=function(p)return assert(loadfile(p))() end},
    previewPanel=function() return object("Frame") end,
    make=function(class,props,parent) local o=object(class,props.Name,parent);for k,v in pairs(props) do o[k]=v end;return o end,
    corner=function()end,localize=function()end,L=function(k)return k end,
    rowSlider=function(_,name,min,max,format,onChange)
        local slider={min=min,max=max,format=format}
        function slider.set(v,notify) slider.value=v;if notify then onChange(v) end end
        sliders[name]=slider;return slider
    end,
    connect=function(sig,fn)local l=sig:Connect(fn);links[#links+1]=l;return l end}
assert(loadfile("modules/item_skin.lua"))()(ctx,{})
local button,rotate,preview,status
for _,o in ipairs(objects) do
    if o.Name=="ItemSkinToggle" then button=o elseif o.Name=="ItemSkinRotate" then rotate=o
    elseif o.Name=="ItemSkinPreview" then preview=o elseif o.Name=="ItemSkinStatus" then status=o end
end
assert(preview.Image=="asset://model" and rotate and status,"card and preview are shown")
assert(sliders.ItemSkinSize and sliders.ItemSkinSize.value==35 and sliders.ItemSkinSize.min==10 and sliders.ItemSkinSize.max==100,"size slider defaults to 35 percent")
assert(button and handle.LocalTransparencyModifier==0,"disabled by default")
button.Activated:Fire();assert(wrote and handle.LocalTransparencyModifier==1 and barrel.LocalTransparencyModifier==1 and gun.LocalTransparencyModifier==1, "wrote="..tostring(wrote).." tool="..tostring(handle.LocalTransparencyModifier).." barrel="..tostring(barrel.LocalTransparencyModifier).." gun="..tostring(gun.LocalTransparencyModifier).." status="..tostring(status.Text))
assert(hand.LocalTransparencyModifier==0 and arm.LocalTransparencyModifier==0 and unrelatedPart.LocalTransparencyModifier==0,"does not hide arms or unrelated camera models")
local meshes=0;for _,o in ipairs(objects) do if o.ClassName=="SpecialMesh" then assert(o.MeshId=="asset://model");meshes=meshes+1 end end
assert(meshes==2,"one replacement per equipped/camera weapon")
local initialWeld,initialPart,initialMesh
for _,o in ipairs(objects) do if o.ClassName=="Weld" and o.Part0==handle then initialWeld=o;initialPart=o.Parent end end
assert(initialPart.Parent==world and initialPart.Size[1]==1 and initialPart.Size[2]==1,"replacement is not scaled as a character descendant")
for _,o in ipairs(objects) do if o.ClassName=="SpecialMesh" and o.Parent==initialPart then initialMesh=o end end
assert(initialMesh.Scale[1]==.35 and initialMesh.Scale[2]==.35,"mesh defaults to 35 percent scale")
assert(math.abs(initialWeld.C0.a.b.args[3]-(-.65*.35))<0.00001,"offset follows size")
assert(math.abs(initialWeld.C0.a.a.args[2]-math.pi/2)<0.00001,"default yaw is 90 degrees")
rotate.Activated:Fire();assert(math.abs(initialWeld.C0.a.a.args[2]-math.pi)<0.00001 and initialWeld.Parent==initialPart,"rotation updates without replacing")
initialPart.Size={2,2,2};initialMesh.Scale={2,2,2};time=10.5;hb:Fire()
assert(initialPart.Size[1]==1 and initialMesh.Scale[1]==.35,"unexpected size changes corrected")
sliders.ItemSkinSize.set(20,true)
assert(initialMesh.Scale[1]==.2 and math.abs(initialWeld.C0.a.b.args[3]-(-.65*.2))<0.00001,"slider updates scale and grip offset immediately")
tool.Parent=nil;time=11;hb:Fire();assert(gun.LocalTransparencyModifier==1 and barrel.LocalTransparencyModifier==0,"unequip restores old tool")
-- A weapon and camera replacement must clean old visuals and detect new ones.
local nextCamera=object("Camera","NewCamera");local nextGunModel=object("Model","Gun",nextCamera)
local nextGun=object("Part","Handle",nextGunModel);nextGun.CFrame=CFrame.new();world.CurrentCamera=nextCamera
time=12;hb:Fire();assert(gun.LocalTransparencyModifier==0 and nextGun.LocalTransparencyModifier==1,"camera swap replaces visuals")
local char2=object("Model","NewCharacter",object("Folder","World"));local tool2=object("Tool","NewTool",char2)
local handle2=object("Part","Handle",tool2);handle2.CFrame=CFrame.new();player.Character=char2
time=13;hb:Fire();assert(handle2.LocalTransparencyModifier==1,"respawn tool handled")
local respawnWeld;for _,o in ipairs(objects) do if o.ClassName=="Weld" and o.Part0==handle2 then respawnWeld=o end end
assert(respawnWeld and respawnWeld.Parent.Parent==world and respawnWeld.Parent.Size[1]==1
    and math.abs(respawnWeld.C0.a.a.args[2]-math.pi)<0.00001,"respawn keeps scale and chosen rotation")
local respawnMesh;for _,o in ipairs(objects) do if o.ClassName=="SpecialMesh" and o.Parent==respawnWeld.Parent then respawnMesh=o end end
assert(respawnMesh.Scale[1]==.2,"chosen size persists across respawn")
button.Activated:Fire();assert(nextGun.LocalTransparencyModifier==0 and handle2.LocalTransparencyModifier==0,"disable restores")
button.Activated:Fire();assert(nextGun.LocalTransparencyModifier==1 and handle2.LocalTransparencyModifier==1)
local newMesh;for _,o in ipairs(objects) do if o.ClassName=="SpecialMesh" and o.Parent and o.Parent.Parent==world and o.Parent~=respawnWeld.Parent then newMesh=o end end
assert(newMesh and newMesh.Scale[1]==.2,"chosen size survives toggling")
for _,link in ipairs(links) do link:Disconnect() end
gui.Destroying:Fire();assert(nextGun.LocalTransparencyModifier==0 and handle2.LocalTransparencyModifier==0,"shutdown restores even after shared links disconnect")
-- Unsupported executors must not hide the currently equipped item.
getcustomasset=nil
local gui2={Destroying=signal()};ctx.gui=gui2
assert(loadfile("modules/item_skin.lua"))()(ctx,{})
local secondButton;for _,o in ipairs(objects) do if o.Name=="ItemSkinToggle" then secondButton=o end end
secondButton.Activated:Fire()
assert(handle2.LocalTransparencyModifier==0 and nextGun.LocalTransparencyModifier==0 and (function() for _,o in ipairs(objects) do if o.Name=="ItemSkinStatus" then status=o end end return status.Text:find("itemskin.fail",1,true) end)(),"unsupported executor leaves originals visible")
gui2.Destroying:Fire()
os.clock=oldClock
io.write("PASS: item skin UI, tool/viewmodel filtering and cleanup\n")
