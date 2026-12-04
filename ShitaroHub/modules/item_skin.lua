-- Client-only cosmetic for equipped Tool and explicitly named camera weapons.
-- Never modifies tool behavior, remotes, character physics, or other players.
return function(ctx,scroll)
    local player,Loader,gui=ctx.player,ctx.Loader,ctx.gui
    local Workspace=game:GetService("Workspace")
    local config=(getgenv and getgenv().ShitaroConfig) or {}
    local rootDir=config.Folder or "ShitaroHub"
    local cacheDir=rootDir.."/cache/item_skin_v1"
    local meshPath=cacheDir.."/rubber_item_v1.mesh"
    local asset,preparing,closed,generation=nil,false,false,0
    local text={
        en={ ["itemskin.panel"]="held item skin",["itemskin.name"]="Rubber model",
            ["itemskin.desc"]="replaces the held item locally",["itemskin.button"]="click to apply",
            ["itemskin.on"]="active",["itemskin.loading"]="loading...",
            ["itemskin.hint"]="Client-side. Tools and named camera weapons only.",
            ["itemskin.rotate"]="rotate: ",["itemskin.size"]="size",["itemskin.fail"]="unavailable" },
        ru={ ["itemskin.panel"]="скин предмета",["itemskin.name"]="Резиновая модель",
            ["itemskin.desc"]="заменяет предмет в руке только у вас",["itemskin.button"]="нажмите, чтобы применить",
            ["itemskin.on"]="включена",["itemskin.loading"]="загрузка...",
            ["itemskin.hint"]="Видно только вам. Для Tool и распознанного оружия камеры.",
            ["itemskin.rotate"]="поворот: ",["itemskin.size"]="размер",["itemskin.fail"]="недоступно" },
    }
    for lang,pack in pairs(text) do for key,value in pairs(pack) do ctx.locale[lang][key]=value end end
    local card=ctx.previewPanel(scroll,"itemskin.panel",2,7)
    local button=ctx.make("TextButton",{Name="ItemSkinToggle",Position=UDim2.fromOffset(12,8),
        Size=UDim2.new(1,-24,0,112),BackgroundColor3=Color3.new(1,1,1),
        BackgroundTransparency=0.93,Text="",ZIndex=3},card)
    ctx.corner(button,UDim.new(0,10))
    local thumbnail=ctx.make("ImageLabel",{Name="ItemSkinPreview",Position=UDim2.fromOffset(8,8),
        Size=UDim2.fromOffset(68,96),BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=0.9,
        ScaleType=Enum.ScaleType.Fit,ZIndex=4},button)
    ctx.corner(thumbnail,UDim.new(0,8))
    local name=ctx.make("TextLabel",{Position=UDim2.fromOffset(88,14),Size=UDim2.new(1,-96,0,20),
        TextSize=13,TextWrapped=true,ZIndex=4},button)
    ctx.localize(name,"itemskin.name")
    local desc=ctx.make("TextLabel",{Position=UDim2.fromOffset(88,36),Size=UDim2.new(1,-96,0,32),
        TextSize=12,TextColor3=ctx.colors.dim,TextWrapped=true,ZIndex=4},button)
    ctx.localize(desc,"itemskin.desc")
    local chip=ctx.make("TextLabel",{Name="ItemSkinStatus",Position=UDim2.new(0,88,1,-32),
        Size=UDim2.new(1,-96,0,22),BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=0.9,
        TextSize=11,TextColor3=ctx.colors.sub,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=4},button)
    ctx.corner(chip,UDim.new(1,0))
    local rotateButton=ctx.make("TextButton",{Name="ItemSkinRotate",Position=UDim2.fromOffset(12,129),
        Size=UDim2.fromOffset(150,25),BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=0.94,
        TextSize=11,TextColor3=ctx.colors.sub,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=4},card)
    ctx.corner(rotateButton,UDim.new(0,8))
    local sizePercent=35
    local meshSize=Vector3.new(.35,.35,.35)
    local controller -- assigned after the Roblox adapter is defined
    local label
    local sizeRow=ctx.make("Frame",{Name="ItemSkinSizeRow",Position=UDim2.fromOffset(0,157),
        Size=UDim2.new(1,0,0,30),ZIndex=3},card)
    local sizeLabel=ctx.make("TextLabel",{Position=UDim2.fromOffset(12,0),Size=UDim2.new(.48,-12,1,0),
        TextSize=12,TextColor3=ctx.colors.sub,ZIndex=3},sizeRow)
    ctx.localize(sizeLabel,"itemskin.size")
    local sizeSlider=ctx.rowSlider(sizeRow,"ItemSkinSize",10,100,
        function(value) return tostring(math.floor(value+0.5)).."%" end,
        function(value)
            sizePercent=math.max(10,math.min(100,math.floor(value+0.5)))
            local size=sizePercent/100
            meshSize=Vector3.new(size,size,size)
            if controller and controller.enabled then
                local ok=pcall(controller.step)
                if not ok then controller.setEnabled(false);label("itemskin.fail") end
            end
        end)
    sizeSlider.set(sizePercent,false)
    local hint=ctx.make("TextLabel",{Position=UDim2.fromOffset(12,188),Size=UDim2.new(1,-24,0,22),
        TextWrapped=true,TextSize=10,TextColor3=ctx.colors.sub,ZIndex=3},card)
    ctx.localize(hint,"itemskin.hint")
    label=function(key,detail)
        chip.Text=ctx.L(key)..(detail and (": "..detail) or "")
    end
    label("itemskin.button")
    local function ensureCache()
        if type(writefile)~="function" or type(makefolder)~="function" or type(isfolder)~="function"
            or type(getcustomasset)~="function" then error("writefile/getcustomasset",0) end
        if not isfolder(rootDir) then makefolder(rootDir) end
        if not isfolder(rootDir.."/cache") then makefolder(rootDir.."/cache") end
        if not isfolder(cacheDir) then makefolder(cacheDir) end
    end
    local thumbnailRequested=false
    local function loadThumbnail()
        if closed or thumbnailRequested then return end
        thumbnailRequested=true
        task.spawn(function()
            local ok,url=pcall(function()
                ensureCache()
                local data=Loader.fetch("models/rubber_item_preview_v1.png")
                if type(data)~="string" or data:sub(1,8)~="\137PNG\r\n\26\n" then error("preview file",0) end
                local path=cacheDir.."/preview.png";writefile(path,data)
                local result=getcustomasset(path)
                if type(result)~="string" or result=="" then error("getcustomasset",0) end
                return result
            end)
            if closed then return end
            if ok then thumbnail.Image=url else thumbnailRequested=false end
        end)
    end
    local page=ctx.tabs[5].page
    ctx.connect(page:GetPropertyChangedSignal("Visible"),function() if page.Visible then loadThumbnail() end end)
    if page.Visible then loadThumbnail() end
    local angleIndex=3 -- the user-selected default of 270 degrees
    local function paintAngle() rotateButton.Text=ctx.L("itemskin.rotate")..tostring(angleIndex*90).."°" end
    paintAngle()
    local function prepare()
        if asset then return asset end
        ensureCache()
        local data=Loader.fetch("models/rubber_item_v1.mesh")
        if type(data)~="string" or #data~=256105 or data:sub(1,13)~="version 2.00\n" then error("mesh file",0) end
        writefile(meshPath,data)
        local url=getcustomasset(meshPath)
        if type(url)~="string" or url=="" then error("getcustomasset",0) end
        asset=url;return asset
    end
    local weaponWords={"weapon","gun","rifle","pistol","shotgun","sniper","knife","melee"}
    local function isWeaponName(name)
        name=string.lower(name)
        for _,word in ipairs(weaponWords) do if name:find(word,1,true) then return true end end
        return false
    end
    local function isArm(part,container)
        local node=part
        while node and node~=container do
            local s=string.lower(node.Name):gsub("[%s_%-]","")
            local side=s:sub(1,4)=="left" or s:sub(1,5)=="right"
            if s=="arm" or s=="hand" or (side and (s:find("arm",1,true) or s:find("hand",1,true)))
                or s:find("glove",1,true) or s:find("sleeve",1,true) then return true end
            node=node.Parent
        end
        return false
    end
    local function partsOf(container,skipArms)
        local parts={}
        for _,item in ipairs(container:GetDescendants()) do
            if item:IsA("BasePart") and item.Name~="ShitaroItemSkin" and (not skipArms or not isArm(item,container)) then
                parts[#parts+1]=item
                if #parts>=160 then break end
            end
        end
        return parts
    end
    local adapter={}
    function adapter.scan()
        local groups={}
        local char=player.Character
        if char and char.Parent then
            for _,child in ipairs(char:GetChildren()) do
                if child:IsA("Tool") then
                    local parts=partsOf(child,false)
                    local anchor=child:FindFirstChild("Handle")
                    if not (anchor and anchor:IsA("BasePart")) then anchor=parts[1] end
                    if anchor and #parts>0 then groups[#groups+1]={id=child,anchor=anchor,parts=parts} end
                end
            end
        end
        -- Only explicit named models under the current camera. Never guess
        -- based on proximity and never hide unrecognised arms or world parts.
        local cam=Workspace.CurrentCamera
        if cam then
            for _,item in ipairs(cam:GetDescendants()) do
                if (item:IsA("Model") or item:IsA("Tool")) and isWeaponName(item.Name) then
                    local parent=item.Parent;local nested=false
                    while parent and parent~=cam do
                        if (parent:IsA("Model") or parent:IsA("Tool")) and isWeaponName(parent.Name) then nested=true;break end
                        parent=parent.Parent
                    end
                    if not nested then
                        local parts=partsOf(item,true)
                        local anchor=item:FindFirstChild("Handle",true)
                        if not (anchor and anchor:IsA("BasePart") and not isArm(anchor,item)) then anchor=parts[1] end
                        if anchor and #parts>0 then groups[#groups+1]={id=item,anchor=anchor,parts=parts} end
                    end
                end
            end
        end
        return groups
    end
    local unitSize=Vector3.new(1,1,1)
    local function offset()
        return CFrame.Angles(0,angleIndex*math.pi/2,0)*CFrame.new(0,0,-0.65*sizePercent/100)*CFrame.Angles(-math.pi/2,0,0)
    end
    function adapter.create(anchor)
        local carrier
        local ok,result=pcall(function()
            carrier=Instance.new("Part");carrier.Name="ShitaroItemSkin"
            carrier.Size=unitSize;carrier.CanCollide=false;carrier.CanTouch=false;carrier.CanQuery=false
            carrier.Massless=true;carrier.Anchored=false;carrier.Material=Enum.Material.SmoothPlastic
            carrier.Color=Color3.fromRGB(208,125,130)
            local initial=offset()
            carrier.CFrame=anchor.CFrame*initial
            local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.FileMesh;mesh.MeshId=asset
            mesh.Scale=meshSize;mesh.Parent=carrier
            local weld=Instance.new("Weld");weld.Part0=anchor;weld.Part1=carrier;weld.C0=initial;weld.Parent=carrier
            -- Outside the character: Humanoid body scaling should not resize it.
            carrier.Parent=Workspace
            return {part=carrier,mesh=mesh,weld=weld,angle=angleIndex,size=sizePercent}
        end)
        if not ok then if carrier then pcall(function() carrier:Destroy() end) end;error(result) end
        return result
    end
    function adapter.valid(visual,anchor)
        return visual and visual.part and visual.part.Parent==Workspace and anchor.Parent~=nil
            and visual.mesh and visual.mesh.Parent==visual.part and visual.weld and visual.weld.Parent==visual.part
            and visual.weld.Part0==anchor
    end
    function adapter.update(visual)
        if visual.angle~=angleIndex or visual.size~=sizePercent then
            visual.weld.C0=offset();visual.angle=angleIndex;visual.size=sizePercent
        end
        if visual.part.Size~=unitSize then visual.part.Size=unitSize end
        if visual.mesh.Scale~=meshSize then visual.mesh.Scale=meshSize end
    end
    function adapter.destroy(visual) visual.part:Destroy() end
    function adapter.hide(part)
        local old=part.LocalTransparencyModifier
        part.LocalTransparencyModifier=1
        return old
    end
    function adapter.maintain(part) if part.Parent then part.LocalTransparencyModifier=1 end end
    function adapter.restore(part,old)
        if part.Parent and part.LocalTransparencyModifier==1 then part.LocalTransparencyModifier=old end
    end
    controller=Loader.module("core/item_skin_controller.lua")(adapter)
    ctx.connect(rotateButton.Activated,function()
        angleIndex=(angleIndex+1)%4;paintAngle()
        if controller.enabled then
            local ok=pcall(controller.step)
            if not ok then controller.setEnabled(false);label("itemskin.fail") end
        end
    end)
    local function disable()
        generation=generation+1;preparing=false;controller.setEnabled(false);label("itemskin.button")
    end
    ctx.connect(button.Activated,function()
        if preparing or controller.enabled then disable();return end
        generation=generation+1;local ticket=generation;preparing=true;label("itemskin.loading")
        task.spawn(function()
            local ok,err=pcall(prepare)
            if closed or ticket~=generation then return end
            preparing=false
            if not ok then label("itemskin.fail",tostring(err));return end
            local started,msg=pcall(controller.setEnabled,true)
            if not started then controller.setEnabled(false);label("itemskin.fail",tostring(msg));return end
            label("itemskin.on")
        end)
    end)
    local last=0
    ctx.connect(ctx.RunService.Heartbeat,function()
        if closed or not controller.enabled then return end
        local now=os.clock();if now-last<0.25 then return end;last=now
        local ok,err=pcall(controller.step)
        if not ok then controller.setEnabled(false);label("itemskin.fail",tostring(err)) end
    end)
    gui.Destroying:Connect(function() closed=true;generation=generation+1;controller.shutdown() end)
end
