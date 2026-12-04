-- Built-in local-only approximate hit sound. No remotes or hooks.
return function(ctx,scroll)
    local Players,player,ui=ctx.Players,ctx.player,ctx.uiState
    local UIS,Loader=ctx.UserInputService,ctx.Loader
    local Workspace=game:GetService("Workspace")
    local soundService=game:GetService("SoundService")
    local config=(getgenv and getgenv().ShitaroConfig) or {}
    local rootDir=config.Folder or "ShitaroHub"
    local cacheDir=rootDir.."/cache/hit_sound_v1"
    local cacheFile=cacheDir.."/hit_sound_v1.mp3"
    local strings={
        en={ ["hitsound.panel"]="hit sound (approx.)",["hitsound.off"]="hit sound: off",
            ["hitsound.on"]="hit sound: on",["hitsound.loading"]="loading sound...",
            ["hitsound.test"]="test sound",["hitsound.hint"]="Built-in sound; hits are estimated and may be wrong.",
            ["hitsound.ready"]="ready (test playback)",["hitsound.missing"]="sound unavailable" },
        ru={ ["hitsound.panel"]="звук попадания (примерно)",["hitsound.off"]="звук попадания: выкл",
            ["hitsound.on"]="звук попадания: вкл",["hitsound.loading"]="загрузка звука...",
            ["hitsound.test"]="проверить звук",["hitsound.hint"]="Встроенный звук; попадания определяются приблизительно.",
            ["hitsound.ready"]="готово (проверьте звук)",["hitsound.missing"]="звук недоступен" },
    }
    for lang,pack in pairs(strings) do for key,value in pairs(pack) do ctx.locale[lang][key]=value end end
    local card=ctx.previewPanel(scroll,"hitsound.panel",2,4)
    local function button(name,y,x,w,key)
        local b=ctx.make("TextButton",{Name=name,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,26),
            BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.9,TextSize=11,
            TextColor3=ctx.colors.sub,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=4},card)
        ctx.corner(b,UDim.new(0,8));ctx.localize(b,key);return b
    end
    local toggle=button("HitSoundToggle",6,12,200,"hitsound.off")
    local test=button("HitSoundTest",39,12,150,"hitsound.test")
    local status=ctx.make("TextLabel",{Name="HitSoundStatus",Position=UDim2.fromOffset(12,70),
        Size=UDim2.new(1,-24,0,22),TextSize=11,TextColor3=ctx.colors.sub,TextWrapped=true,ZIndex=3},card)
    local hint=ctx.make("TextLabel",{Position=UDim2.fromOffset(12,93),Size=UDim2.new(1,-24,0,27),
        TextSize=11,TextColor3=ctx.colors.sub,TextWrapped=true,ZIndex=3},card)
    ctx.localize(hint,"hitsound.hint")
    local function show(key) status.Text=ctx.L(key) end
    local sound,closed,busy,generation=nil,false,false,0
    local reconcile,shot,clearWatches
    local firing=false
    local hit=Loader.module("core/hit_sound_controller.lua")({play=function()
        if sound then pcall(function() sound:Stop();sound.TimePosition=0;sound:Play() end) end
    end})
    local function fetchAsset()
        if type(writefile)~="function" or type(makefolder)~="function" or type(isfolder)~="function"
            or type(getcustomasset)~="function" then error("unsupported executor",0) end
        local data=Loader.fetch("assets/hit_sound_v1.mp3")
        if type(data)~="string" or #data<1000 or #data>1024*1024 or data:sub(1,3)~="ID3" then
            error("invalid sound",0)
        end
        if not isfolder(rootDir) then makefolder(rootDir) end
        if not isfolder(rootDir.."/cache") then makefolder(rootDir.."/cache") end
        if not isfolder(cacheDir) then makefolder(cacheDir) end
        writefile(cacheFile,data)
        local asset=getcustomasset(cacheFile)
        if type(asset)~="string" or asset=="" then error("getcustomasset",0) end
        return asset
    end
    local function withSound(action)
        if closed or busy then return end
        if sound then action();return end
        busy=true;generation=generation+1;local ticket=generation;show("hitsound.loading")
        task.spawn(function()
            local ok,asset=pcall(fetchAsset)
            if closed or ticket~=generation then return end
            busy=false
            if not ok then show("hitsound.missing");return end
            local s
            local made=pcall(function()
                s=Instance.new("Sound");s.Name="ShitaroHitSound";s.SoundId=asset
                s.Volume=.7;s.Looped=false;s.Parent=soundService
            end)
            if not made then if s then pcall(function() s:Destroy() end) end;show("hitsound.missing");return end
            sound=s;show("hitsound.ready");action()
        end)
    end
    ctx.connect(test.Activated,function()
        withSound(function()
            local ok=pcall(function() sound:Stop();sound.TimePosition=0;sound:Play() end)
            if not ok then show("hitsound.missing") end
        end)
    end)
    ctx.connect(toggle.Activated,function()
        if busy then generation=generation+1;busy=false;show("hitsound.off");return end
        if hit.enabled then
            hit.setEnabled(false);firing=false;if clearWatches then clearWatches() end
            toggle.Text=ctx.L("hitsound.off");return
        end
        withSound(function()
            hit.setEnabled(true);toggle.Text=ctx.L("hitsound.on")
            if reconcile then pcall(reconcile) end
        end)
    end)
    local watches,tools={},{}
    clearWatches=function()
        for _,entry in pairs(watches) do pcall(function() entry.link:Disconnect() end);hit.forget(entry.hum) end
        watches={}
        for _,link in pairs(tools) do pcall(function() link:Disconnect() end) end
        tools={}
    end
    reconcile=function()
        local present={}
        for _,other in ipairs(Players:GetPlayers()) do
            if other~=player then
                local char=other.Character
                local hum=char and char:FindFirstChildOfClass("Humanoid")
                if hum and hum.Parent then
                    present[other]=true
                    local existing=watches[other]
                    if not existing or existing.hum~=hum then
                        if existing then existing.link:Disconnect();hit.forget(existing.hum) end
                        local entry={hum=hum,health=hum.Health}
                        entry.link=hum.HealthChanged:Connect(function(new)
                            if closed or other.Character~=char or not hum.Parent then return end
                            local old=entry.health;entry.health=new
                            hit.health(hum,old,new,os.clock())
                        end)
                        watches[other]=entry
                    end
                end
            end
        end
        for other,entry in pairs(watches) do
            if not present[other] then entry.link:Disconnect();hit.forget(entry.hum);watches[other]=nil end
        end
        local active={};local char=player.Character
        if char then
            for _,item in ipairs(char:GetChildren()) do
                if item:IsA("Tool") then
                    active[item]=true
                    if not tools[item] then tools[item]=item.Activated:Connect(function() if hit.enabled and shot then shot() end end) end
                end
            end
        end
        for item,link in pairs(tools) do if not active[item] then link:Disconnect();tools[item]=nil end end
    end
    local function hasWeapon()
        local char=player.Character
        if char then for _,item in ipairs(char:GetChildren()) do if item:IsA("Tool") then return true end end end
        local cam=Workspace.CurrentCamera
        if cam then
            for _,item in ipairs(cam:GetDescendants()) do
                if item:IsA("Model") or item:IsA("Tool") then
                    local n=item.Name:lower()
                    if n:find("weapon",1,true) or n:find("gun",1,true) or n:find("rifle",1,true) or n:find("pistol",1,true) then return true end
                end
            end
        end
        return false
    end
    local function findHumanoid(part)
        local node=part
        for _=1,16 do
            if not node then return nil end
            if node:IsA("Model") then
                local other=Players:GetPlayerFromCharacter(node)
                if other and other~=player and other.Character==node then
                    local hum=node:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health>0 then return hum end
                    return nil
                end
            end
            node=node.Parent
        end
    end
    shot=function()
        if closed or not hit.enabled or ui.closed or ui.freeCamera or UIS:GetFocusedTextBox() or not hasWeapon() then return end
        local cam=Workspace.CurrentCamera;if not cam then return end
        local ok,target=pcall(function()
            local size=cam.ViewportSize
            local ray=cam:ViewportPointToRay(size.X/2,size.Y/2)
            local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
            local ignore={cam};if player.Character then ignore[#ignore+1]=player.Character end
            params.FilterDescendantsInstances=ignore
            local result=Workspace:Raycast(ray.Origin,ray.Direction*1000,params)
            return result and findHumanoid(result.Instance) or nil
        end)
        if ok and target then hit.shot(target,os.clock()) end
    end
    ctx.connect(UIS.InputBegan,function(input,processed)
        if not hit.enabled or processed or input.UserInputType~=Enum.UserInputType.MouseButton1 or UIS:GetFocusedTextBox() then return end
        firing=true;shot()
    end)
    ctx.connect(UIS.InputEnded,function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1 then firing=false end
    end)
    local lastWatch,lastShot=0,0
    ctx.connect(ctx.RunService.Heartbeat,function()
        if closed then return end
        if not hit.enabled then if next(watches) or next(tools) then clearWatches() end;return end
        local now=os.clock()
        if now-lastWatch>=.5 then lastWatch=now;local ok=pcall(reconcile);if not ok then clearWatches() end end
        if firing and not UIS:GetFocusedTextBox() and now-lastShot>=.12 then lastShot=now;shot() end
    end)
    ctx.gui.Destroying:Connect(function()
        closed=true;generation=generation+1;firing=false;hit.shutdown();clearWatches()
        if sound then pcall(function() sound:Destroy() end);sound=nil end
    end)
end
