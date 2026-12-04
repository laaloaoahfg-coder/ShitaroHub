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
        en={ ["itemskin.panel"]="held item skin",["itemskin.button"]="rubber model: off",
            ["itemskin.on"]="rubber model: on",["itemskin.loading"]="loading model...",
            ["itemskin.hint"]="Client-side. Tools and named camera weapons only.",
            ["itemskin.wait"]="waiting for a held item",["itemskin.fail"]="model unavailable: " },
        ru={ ["itemskin.panel"]="скин предмета",["itemskin.button"]="резиновая модель: выкл",
            ["itemskin.on"]="резиновая модель: вкл",["itemskin.loading"]="загрузка модели...",
            ["itemskin.hint"]="Видно только вам. Для Tool и распознанного оружия камеры.",
            ["itemskin.wait"]="ожидание предмета в руке",["itemskin.fail"]="модель недоступна: " },
    }
    for lang,pack in pairs(text) do for key,value in pairs(pack) do ctx.locale[lang][key]=value end end
    local card=ctx.previewPanel(scroll,"itemskin.panel",2,3)
    local button=ctx.make("TextButton",{Name="ItemSkinToggle",Position=UDim2.fromOffset(12,8),
        Size=UDim2.new(1,-24,0,28),BackgroundColor3=Color3.new(1,1,1),
        BackgroundTransparency=0.9,TextSize=12,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=4},card)
    ctx.corner(button,UDim.new(0,8))
    local hint=ctx.make("TextLabel",{Position=UDim2.fromOffset(12,40),Size=UDim2.new(1,-24,0,42),
        TextWrapped=true,TextSize=11,TextColor3=ctx.colors.sub,ZIndex=3},card)
    ctx.localize(hint,"itemskin.hint")
    local function label(key,detail)
        button.Text=ctx.L(key)..(detail and (": "..detail) or "")
    end
    label("itemskin.button")
    local function prepare()
        if asset then return asset end
        if type(writefile)~="function" or type(makefolder)~="function" or type(isfolder)~="function"
            or type(getcustomasset)~="function" then error("writefile/getcustomasset",0) end
        local data=Loader.fetch("models/rubber_item_v1.mesh")
        if type(data)~="string" or #data~=256105 or data:sub(1,13)~="version 2.00\n" then error("mesh file",0) end
        if not isfolder(rootDir) then makefolder(rootDir) end
        if not isfolder(rootDir.."/cache") then makefolder(rootDir.."/cache") end
        if not isfolder(cacheDir) then makefolder(cacheDir) end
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
    function adapter.create(anchor)
        local carrier
        local ok,result=pcall(function()
            carrier=Instance.new("Part");carrier.Name="ShitaroItemSkin"
            carrier.Size=Vector3.new(1,1,1);carrier.CanCollide=false;carrier.CanTouch=false;carrier.CanQuery=false
            carrier.Massless=true;carrier.Anchored=false;carrier.Material=Enum.Material.SmoothPlastic
            carrier.Color=Color3.fromRGB(208,125,130)
            local offset=CFrame.new(0,0,-0.65)*CFrame.Angles(-math.pi/2,0,0)
            carrier.CFrame=anchor.CFrame*offset
            local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.FileMesh;mesh.MeshId=asset;mesh.Parent=carrier
            local weld=Instance.new("Weld");weld.Part0=anchor;weld.Part1=carrier;weld.C0=offset;weld.Parent=carrier
            carrier.Parent=anchor
            return carrier
        end)
        if not ok then if carrier then pcall(function() carrier:Destroy() end) end;error(result) end
        return result
    end
    function adapter.valid(visual,anchor) return visual and visual.Parent==anchor and anchor.Parent~=nil end
    function adapter.destroy(visual) visual:Destroy() end
    function adapter.hide(part)
        local old=part.LocalTransparencyModifier
        part.LocalTransparencyModifier=1
        return old
    end
    function adapter.maintain(part) if part.Parent then part.LocalTransparencyModifier=1 end end
    function adapter.restore(part,old)
        if part.Parent and part.LocalTransparencyModifier==1 then part.LocalTransparencyModifier=old end
    end
    local controller=Loader.module("core/item_skin_controller.lua")(adapter)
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
