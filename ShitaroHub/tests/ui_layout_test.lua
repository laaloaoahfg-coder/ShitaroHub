-- Layout the actual panel/row functions with a Roblox-free geometry mock.
local f=assert(io.open("core/ui.lua","rb"));local src=f:read("*a");f:close()
local function extract(startText,endText)
    local a=assert(src:find(startText,1,true));local b=assert(src:find(endText,a,true))
    return src:sub(a,b-1)
end
local function dimension(s,o)return {Scale=s,Offset=o}end
local udim2={fromOffset=function(x,y)return {X=dimension(0,x),Y=dimension(0,y)}end,
    new=function(xs,xo,ys,yo)return {X=dimension(xs,xo),Y=dimension(ys,yo)}end}
local objects={}
local function make(class,props,parent)
    local o={ClassName=class,Parent=parent};for k,v in pairs(props or {})do o[k]=v end
    objects[#objects+1]=o;return o
end
local env=setmetatable({UDim2=udim2,UDim={new=dimension},Color3={new=function()return {}end},
    window={Size=udim2.fromOffset(780,470)},panelWidths={},panelColumns={},panelGapBefore={},panelGroups={},
    make=make,localize=function()end,corner=function()end,stroke=function()end,colors={dim={},text={},faint={}}},{__index=_G})
local panels=extract("local function previewPanel(","\nlocal function previewToggle(")
local previewPanel,previewRow=assert(load(panels.."\nreturn previewPanel,previewRow","panels","t",env))()
local layout=assert(load(extract("local function layoutPreview()","\nlocal function clampWindow()").."\nreturn layoutPreview","layout","t",env))()
local misc={};env.panelWidths[misc]=350;env.panelColumns[misc]=2
local movement,first=previewPanel(misc,"movement.panel",1,9)
local sound,second=previewPanel(misc,"hitsound.panel",2,4)
local row,label=previewRow(movement,9,"hint",true)
assert(row.Position.Y.Offset==246 and row.Size.Y.Offset==30,"rows have top padding")
assert(movement.Size.Y.Offset==282 and row.Position.Y.Offset+30<=movement.Size.Y.Offset-6,"last row has bottom padding")
assert(label.TextWrapped==true,"long text can wrap within its row")
layout()
assert(first.Position.X.Offset==10 and second.Position.X.Offset==395,"movement and sound columns separated")
assert(first.Position.Y.Offset==10 and second.Position.Y.Offset==10,"both sections align at top")
assert(first.Size.X.Offset==375 and second.Size.X.Offset==375,"two equal columns stay inside 780px window")
assert(misc.CanvasSize.Y.Offset==326,"contents fit the standard viewport")
-- Narrow fallback: sections stack and manual canvas includes the last section.
env.window.Size=udim2.fromOffset(600,470);layout()
assert(first.Position.X.Offset==10 and second.Position.X.Offset==10 and first.Size.X.Offset==350)
assert(second.Position.Y.Offset==326 and misc.CanvasSize.Y.Offset==492,"narrow fallback scrolls to last section")
-- Other pages with a larger number of rows still have a reachable last row.
local visual={};env.panelWidths[visual]=410
local _,v1=previewPanel(visual,"esp.panel",1,7)
local _,v2=previewPanel(visual,"esp.filters",2,3);env.panelGapBefore[v2]=16
layout();assert(v2.Position.Y.Offset>=v1.Position.Y.Offset+v1.Size.Y.Offset+16)
assert(visual.CanvasSize.Y.Offset>=v2.Position.Y.Offset+v2.Size.Y.Offset+12)
local camera=assert(io.open("modules/camera.lua","rb")):read("*a")
local esp=assert(io.open("modules/esp.lua","rb")):read("*a")
assert(camera:find("camScroll.Position = UDim2.fromOffset(430, 0)",1,true),"camera header aligns with ESP")
assert(esp:find("visualsScroll.Size = UDim2.new(0, 430, 1, 0)",1,true),"ESP and camera input areas do not overlap")
io.write("PASS: panel padding, aligned columns, narrow scrolling, and camera layout\n")
