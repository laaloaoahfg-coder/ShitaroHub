-- Test actual shutdown/header and language popup geometry and interaction.
local f=assert(io.open("core/ui.lua","rb"));local src=f:read("*a");f:close()
local function extract(a,b)
    local start=assert(src:find(a,1,true));local stop=assert(src:find(b,start,true))
    return src:sub(start,stop-1)
end
local function d(s,o)return {Scale=s,Offset=o}end
local udim2={fromOffset=function(x,y)return {X=d(0,x),Y=d(0,y)}end,
    fromScale=function(x,y)return {X=d(x,0),Y=d(y,0)}end,
    new=function(xs,xo,ys,yo)return {X=d(xs,xo),Y=d(ys,yo)}end}
local function signal()
    local obj={}
    function obj:Connect(fn)self.fn=fn;return {Disconnect=function()end}end
    function obj:Fire(...)if self.fn then self.fn(...)end end
    return obj
end
local made={}
local function make(class,props,parent)
    local o={ClassName=class,Parent=parent,Activated=signal(),MouseEnter=signal(),MouseLeave=signal()}
    for k,v in pairs(props or {}) do o[k]=v end
    function o:Destroy()self.destroyed=true end
    made[#made+1]=o;return o
end
local env=setmetatable({UDim2=udim2,UDim={new=d},Vector2={new=function(x,y)return {X=x,Y=y}end},
    Color3={new=function()return {}end},make=make,corner=function()end,stroke=function()end,
    colors={bg={},text={},dim={},sub={}},fonts={bold={}},
    Enum={AutomaticSize={X="X"},TextXAlignment={Left="Left",Center="Center"},TextYAlignment={Top="Top",Center="Center"}},
    header={},sheet={},onMenuStyleChanged=function()end,
    localize=function(obj,key)obj.localizeKey=key;return obj end},{__index=_G})
local title=assert(load(extract("local titleRow = make(","\nrow(titleRow, 8)").."\nreturn titleRow","title","t",env))()
local close=assert(load(extract("local closeButton = make(","\ncorner(closeButton").."\nreturn closeButton","close","t",env))()
local radius=math.min(780,470)*.09
local function insideTopLeft(x,y)
    if x>=radius or y>=radius then return true end
    return (x-radius)^2+(y-radius)^2<=radius^2
end
assert(insideTopLeft(title.Position.X.Offset,8),"title inset clears curved upper-left edge")
local closeRight=780+close.Position.X.Offset
local closeY=20-close.Size.Y.Offset/2
assert(insideTopLeft(780-closeRight,closeY),"close control clears curved upper-right edge")
assert(close.ZIndex==31,"close control stays above drag handle")
local dialogChunk=extract('local dialog = make("Frame", {','\nlocal actions = make("Frame", {')
local dialog=assert(load(dialogChunk.."\nreturn dialog","dialog","t",env))()
local titleLabel,body
for _,o in ipairs(made)do if o.Name=="ShutdownTitle" then titleLabel=o elseif o.Name=="ShutdownBody" then body=o end end
assert(dialog.Size.X.Offset==380 and dialog.Size.Y.Offset==190 and titleLabel and body)
assert(titleLabel.Position.X.Offset>=26 and titleLabel.Position.Y.Offset>=20,"dialog title has safe margins")
assert(body.Position.X.Offset>=26 and body.TextWrapped and body.Size.Y.Offset>=70,"dialog body wraps in generous space")
assert(body.Position.Y.Offset+body.Size.Y.Offset<=190-22-30,"body does not overlap action buttons")
assert(src:find("connect(closeButton.Activated, function()",1,true) and src:find("connect(cancelButton.Activated, function()",1,true)
    and src:find("connect(confirmButton.Activated, function()",1,true),"shutdown interactions remain wired")
-- Key-bind fields do not show a dropdown arrow; language still does.
local iconCount=0
env.image=function(parent,key,size)assert(key=="chevron" and size>0);iconCount=iconCount+1;return make("ImageLabel",{},parent)end
env.colors.faint={}
local settingField=assert(load(extract("local function settingField(","\n-- language ").."\nreturn settingField","settings","t",env))()
local _,bindLabel=settingField({});assert(iconCount==0 and bindLabel.Size.X.Offset==-12,"menu and camera key fields have no arrow")
local _,languageLabel=settingField({},true);assert(iconCount==1 and languageLabel.Size.X.Offset==-24,"language dropdown retains its arrow")
local cameraFile=assert(io.open("modules/camera.lua","rb"));local camera=cameraFile:read("*a");cameraFile:close()
assert(camera:find("settingField(keyRow)",1,true) and src:find("settingField(bindRow)",1,true))
assert(src:find("settingField(languageRow, true)",1,true) and not src:find("local profileIcon",1,true),"only requested arrows removed")
-- Execute the real language popup construction for both locales and scales.
local menu={Visible=false};local field={AbsolutePosition={X=100,Y=120},AbsoluteSize={X=180,Y=24}}
env.languageMenu=menu;env.languageCorner={};env.languageField=field;env.languageItems={};env.menuScale={Scale=1}
env.languageOrder={"en","ru"};env.languageNames={en="english",ru="русский"};env.currentLanguage="en"
env.DEBUG_LAYOUT=false;env.refreshLanguageSurface=function()end;env.pinToScreen=function(_,x,y)menu.pin={X=x,Y=y}end
env.setCornerRadius=function(obj,r)obj.radius=r end
env.connect=function(sig,fn)return sig:Connect(fn)end
env.animate=function(obj,props)for k,v in pairs(props)do obj[k]=v end end
env.setLanguage=function(id)env.currentLanguage=id end
env.corner=function(obj,r)obj.cornerRadius=r end
local open,getItems=assert(load(extract("local function clearLanguageItems()","\nconnect(languageField.Activated")..
    "\nreturn openLanguageMenu,function()return languageItems end","language","t",env))()
for _,scale in ipairs({.7,1,1.5,2})do
    env.menuScale.Scale=scale;env.currentLanguage="en";field.AbsoluteSize={X=180*scale,Y=24*scale};open()
    local items=getItems();local item=items[1]
    assert(menu.Visible and #items==1 and item.Name=="ru","English offers Russian")
    assert(menu.Size.X.Offset==field.AbsoluteSize.X and menu.Size.Y.Offset==field.AbsoluteSize.Y and env.languageCorner.radius.Scale==.5,"popup exactly matches field size and has pill shape")
    assert(menu.pin.X==field.AbsolutePosition.X,"popup is centred under language field")
    assert(item.Position.X.Offset==0 and item.Position.Y.Offset==0 and item.Size.X.Scale==1 and item.Size.X.Offset==0
        and item.Size.Y.Offset==menu.Size.Y.Offset and item.cornerRadius.Scale==.5,
        "highlight covers the entire popup without a large border")
    assert(item.BackgroundTransparency==.97,"popup field uses original control fill")
    local popupLabel,popupArrow
    for _,o in ipairs(made) do
        if o.Parent==item and o.ClassName=="TextLabel" then popupLabel=o end
        if o.Parent==item and o.ClassName=="ImageLabel" then popupArrow=o end
    end
    assert(popupLabel and popupLabel.Position.X.Offset==6*scale and popupLabel.Size.X.Offset==-24*scale
        and popupArrow and popupArrow.Position.X.Offset==-8*scale,"popup matches field label and chevron")
    item.MouseEnter:Fire();assert(item.BackgroundTransparency==.97,"hover does not introduce a mismatched animation")
    item.Activated:Fire();assert(env.currentLanguage=="ru" and not menu.Visible,"selection changes language and closes popup")
    open();item=getItems()[1];assert(item.Name=="en","Russian offers English")
    item.Activated:Fire();assert(env.currentLanguage=="en" and not menu.Visible)
end
-- Bounds are taken from the real field, not assumed from the scale.
env.menuScale.Scale=1.3;field.AbsoluteSize={X=137,Y=31};env.currentLanguage="en";open()
assert(menu.Size.X.Offset==137 and menu.Size.Y.Offset==31 and menu.pin.X==field.AbsolutePosition.X)
assert(getItems()[1].Size.Y.Offset==31,"highlight also matches the measured height")
getItems()[1].Activated:Fire()
io.write("PASS: inset header, shutdown dialog bounds, rounded language popup and switching\n")
