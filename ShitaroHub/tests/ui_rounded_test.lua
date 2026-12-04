-- Exercise the actual menu factory and corner helper without Roblox.
local file=assert(io.open("core/ui.lua","rb"));local source=file:read("*a");file:close()
local start=assert(source:find("local menuRoot\n",1,true))
local finish=assert(source:find("\nlocal function stroke(",start,true))-1
local parents=setmetatable({},{__mode="k"})
local legacy=false
local function instance(class)
    local o={ClassName=class,children={},Name=class,Size={Y={Scale=0,Offset=24}}}
    function o:IsA(k)
        if self.ClassName==k then return true end
        local button=self.ClassName=="TextButton" or self.ClassName=="ImageButton"
        if k=="GuiButton" then return button end
        if k=="GuiObject" then
            return button or self.ClassName=="TextLabel" or self.ClassName=="ImageLabel"
                or self.ClassName=="TextBox" or self.ClassName=="Frame" or self.ClassName=="ScrollingFrame"
        end
        return false
    end
    function o:IsDescendantOf(root)
        local p=parents[self]
        while p do if p==root then return true end;p=parents[p] end
        return false
    end
    function o:FindFirstChildOfClass(k)
        for _,child in ipairs(self.children) do if child:IsA(k) then return child end end
    end
    return setmetatable(o,{__newindex=function(t,k,v)
        if k=="Parent" then parents[t]=v;if v then v.children[#v.children+1]=t end
        elseif legacy and t.ClassName=="UICorner" and (k=="TopLeftRadius" or k=="TopRightRadius"
            or k=="BottomLeftRadius" or k=="BottomRightRadius") then error("unknown property")
        else rawset(t,k,v) end
    end,__index=function(t,k) if k=="Parent" then return parents[t] end end})
end
local env=setmetatable({Instance={new=instance},UDim={new=function(s,o)return {Scale=s,Offset=o}end},
    Enum={TextXAlignment={Left="Left"}},fonts={normal={}},colors={text={}}},{__index=_G})
local chunk=source:sub(start,finish).."\nreturn make,corner,function(root) menuRoot=root end"
local make,corner,setRoot=assert(load(chunk,"ui factory","t",env))()
local menu=instance("ScreenGui");setRoot(menu)
local window=make("Frame",{Name="Menu",BackgroundTransparency=.16},menu)
local round=window:FindFirstChildOfClass("UICorner")
assert(round and round.CornerRadius.Scale==.09 and round.CornerRadius.Offset==0,"visible surfaces rounded automatically")
assert(corner(window,env.UDim.new(0,10))==round and round.CornerRadius.Scale==.09 and round.CornerRadius.Offset==0,"reuse and minimum radius")
assert(#window.children==1,"no duplicate UICorners")
local tab=make("TextButton",{},window)
local tabCorner=tab:FindFirstChildOfClass("UICorner")
assert(tabCorner and tabCorner.CornerRadius.Scale==.5,"transparent buttons rounded before hover or selection")
assert(tabCorner.TopLeftRadius.Scale==.5 and tabCorner.TopRightRadius.Scale==.5
    and tabCorner.BottomLeftRadius.Scale==.5 and tabCorner.BottomRightRadius.Scale==.5,
    "individual corner radii match")
local large=make("TextButton",{Size={Y={Scale=0,Offset=112}}},window)
assert(large:FindFirstChildOfClass("UICorner").CornerRadius.Scale==.16,"large card stays rounded without pill distortion")
local label=make("TextLabel",{},window);assert(not label:FindFirstChildOfClass("UICorner"),"transparent label unchanged")
local swatch=make("ImageLabel",{BackgroundTransparency=0},window)
assert(swatch:FindFirstChildOfClass("UICorner"),"image background rounded")
local capsule=corner(tab,env.UDim.new(1,0));assert(capsule==tabCorner and capsule.CornerRadius.Scale==1,"explicit circular radius preserved")
legacy=true
local oldButton=make("TextButton",{},window)
assert(oldButton:FindFirstChildOfClass("UICorner").CornerRadius.Scale==.5,"legacy client supports shorthand")
legacy=false
local outside=instance("ScreenGui")
local overlay=make("Frame",{BackgroundTransparency=0},outside)
assert(not overlay:FindFirstChildOfClass("UICorner"),"game overlay not styled")
local aim=corner(overlay,env.UDim.new(0,4));assert(aim.CornerRadius.Offset==4,"explicit overlay geometry not changed")
assert(source:find("menuRoot = gui",1,true),"factory bound to menu root")
assert(source:find("shitaro · r3",1,true),"menu version identifies the new build")
assert(source:find("setCornerRadius(languageCorner, UDim.new(0.12, 0))",1,true),"scaled dropdown stays rounded")
assert(not source:find('local tintClip = make("Frame"',1,true),"header does not cover rounded window")
assert(source:find("narrow and available or columnWidth",1,true),"wide layout keeps cards inside window")
io.write("PASS: rounded menu surfaces, buttons, corner reuse and overlay isolation\n")
