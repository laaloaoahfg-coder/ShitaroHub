-- The shared view-model finder remains functional, but the skin diagnostic is gone.
local workspace={}
function workspace:GetChildren()return {}end
game={GetService=function(_,name)assert(name=="Workspace");return workspace end}
local vm=assert(loadfile("core/viewmodel.lua"))()
assert(type(vm.parts)=="function" and type(vm.arms)=="function" and type(vm.sample)=="function")
assert(vm.report==nil,"skin diagnostic generator removed")
local parts=vm.parts(nil,1);assert(#parts==0)
local arms=vm.arms(parts,nil);assert(#arms.Left==0 and #arms.Right==0)
vm.sample(nil,1)
local f=assert(io.open("modules/skins.lua","rb"));local src=f:read("*a");f:close()
assert(not src:find("diagButton",1,true) and not src:find("VM.report",1,true) and not src:find("setclipboard",1,true),"skin button and diagnostic action removed")
io.write("PASS: view-model finder preserved; skin diagnostics removed\n")
