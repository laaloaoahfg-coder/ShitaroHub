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
            ["hitsound.test"]="test sound",["hitsound.play"]="play",["hitsound.hint"]="Built-in sound; hits are estimated and may be wrong.",
            ["hitsound.ready"]="ready (test playback)",["hitsound.missing"]="sound unavailable" },
        ru={ ["hitsound.panel"]="звук попадания (примерно)",["hitsound.off"]="звук попадания: выкл",
            ["hitsound.on"]="звук попадания: вкл",["hitsound.loading"]="загрузка звука...",
            ["hitsound.test"]="проверить звук",["hitsound.play"]="проверить",["hitsound.hint"]="Встроенный звук; попадания определяются приблизительно.",
            ["hitsound.ready"]="готово (проверьте звук)",["hitsound.missing"]="звук недоступен" },
    }
    for lang,pack in pairs(strings) do for key,value in pairs(pack) do ctx.locale[lang][key]=value end end
    local card=ctx.previewPanel(scroll,"hitsound.panel",2,4)
    local toggleRow,toggleLabel=ctx.previewRow(card,1,"",true)
    toggleLabel.Size=UDim2.new(1,-54,1,0);toggleLabel.TextSize=11;toggleLabel.TextWrapped=true
    ctx.localize(toggleLabel,"hitsound.panel")
    local track=ctx.make("Frame",{Name="HitSoundTrack",AnchorPoint=Vector2.new(1,.5),
        Position=UDim2.new(1,-12,.5,0),Size=UDim2.fromOffset(26,14),
        BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.86},toggleRow)
    ctx.corner(track,UDim.new(1,0))
    local knob=ctx.make("Frame",{AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,2,.5,0),
        Size=UDim2.fromOffset(10,10),BackgroundColor3=ctx.colors.sub,BackgroundTransparency=.15},track)
    ctx.corner(knob,UDim.new(1,0))
    local toggle=ctx.make("TextButton",{Name="HitSoundToggle",Size=UDim2.fromScale(1,1),ZIndex=5},toggleRow)
    local testRow,testLabel=ctx.previewRow(card,2,"",true)
    ctx.localize(testLabel,"hitsound.test")
    local test=ctx.make("TextButton",{Name="HitSoundTest",AnchorPoint=Vector2.new(1,.5),
        Position=UDim2.new(1,-12,.5,0),Size=UDim2.fromOffset(76,22),
        BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.94,
        TextColor3=ctx.colors.sub,TextSize=11,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=4},testRow)
    ctx.corner(test,UDim.new(0,6));ctx.localize(test,"hitsound.play")
    local _,status=ctx.previewRow(card,3,"",true)
    status.Name="HitSoundStatus";status.Size=UDim2.new(1,-24,1,0);status.TextSize=11
    local _,hint=ctx.previewRow(card,4,"",true)
    hint.Size=UDim2.new(1,-24,1,0);hint.TextSize=10;hint.TextWrapped=true
    ctx.localize(hint,"hitsound.hint")
    local function paintToggle(on)
        ctx.animate(track,{BackgroundColor3=on and ctx.colors.accent or Color3.new(1,1,1),
            BackgroundTransparency=on and .35 or .86})
        ctx.animate(knob,{Position=UDim2.new(0,on and 14 or 2,.5,0),
            BackgroundColor3=on and ctx.colors.accent or ctx.colors.sub})
    end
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
            paintToggle(false);return
        end
        withSound(function()
            hit.setEnabled(true);paintToggle(true)
            if reconcile then pcall(reconcile) end
        end)
    end)
    local watches,tools={},{}
    local function disconnectWatch(other,entry)
        for _,link in ipairs(entry.links) do pcall(function() link:Disconnect() end) end
        hit.forget(other)
    end
    clearWatches=function()
        for other,entry in pairs(watches) do disconnectWatch(other,entry) end
        watches={}
        for _,link in pairs(tools) do pcall(function() link:Disconnect() end) end
        tools={}
    end
    reconcile=function()
        local present={}
        for _,other in ipairs(Players:GetPlayers()) do
            if other~=player then
                local char=other.Character
                if char and char.Parent then
                    present[other]=true
                    local hum=char:FindFirstChildOfClass("Humanoid")
                    local existing=watches[other]
                    if not existing or existing.char~=char or existing.hum~=hum then
                        if existing then disconnectWatch(other,existing) end
                        local entry={char=char,hum=hum,links={}}
                        local function watchHealth(read,signal)
                            local previous=read()
                            entry.links[#entry.links+1]=signal:Connect(function()
                                if closed or other.Character~=char or not char.Parent then return end
                                local value=read()
                                if type(previous)=="number" and type(value)=="number" then
                                    hit.health(other,previous,value,os.clock())
                                end
                                previous=value
                            end)
                        end
                        if hum and hum.Parent then
                            watchHealth(function() return hum.Health end,hum.HealthChanged)
                        else
                            -- Custom player rigs can expose replicated Health attributes
                            -- on either Player or Character instead of a Humanoid.
                            for _,source in ipairs({other,char}) do
                                watchHealth(function() return source:GetAttribute("Health") end,
                                    source:GetAttributeChangedSignal("Health"))
                            end
                        end
                        watches[other]=entry
                    end
                end
            end
        end
        for other,entry in pairs(watches) do
            if not present[other] then disconnectWatch(other,entry);watches[other]=nil end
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
    local function findPlayer(part)
        local node=part
        for _=1,16 do
            if not node then return nil end
            if node:IsA("Model") then
                local other=Players:GetPlayerFromCharacter(node)
                if other and other~=player and other.Character==node then
                    return other
                end
            end
            node=node.Parent
        end
    end
    shot=function()
        if closed or not hit.enabled or ui.closed or ui.freeCamera or ui.menuOpen or UIS:GetFocusedTextBox() then return end
        local cam=Workspace.CurrentCamera;if not cam then return end
        local ok,target=pcall(function()
            local size=cam.ViewportSize
            local ray=cam:ViewportPointToRay(size.X/2,size.Y/2)
            local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
            local ignore={cam};if player.Character then ignore[#ignore+1]=player.Character end
            params.FilterDescendantsInstances=ignore
            local result=Workspace:Raycast(ray.Origin,ray.Direction*1000,params)
            return result and findPlayer(result.Instance) or nil
        end)
        if ok and target then hit.shot(target,os.clock()) end
    end
    ctx.connect(UIS.InputBegan,function(input,processed)
        if not hit.enabled or ui.menuOpen or input.UserInputType~=Enum.UserInputType.MouseButton1
            or UIS:GetFocusedTextBox() then return end
        -- Some games consume shooting input themselves. Accept it only with a
        -- locked game cursor, not when a normal UI has consumed the click.
        if processed and UIS.MouseBehavior~=Enum.MouseBehavior.LockCenter then return end
        firing=true;shot()
    end)
    ctx.connect(UIS.InputEnded,function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1 then firing=false end
    end)
    local lastWatch,lastShot=0,0
    ctx.connect(ctx.RunService.Heartbeat,function()
        if closed then return end
        if not hit.enabled then if next(watches) or next(tools) then clearWatches() end;return end
        if ui.menuOpen then firing=false end
        local now=os.clock()
        if now-lastWatch>=.5 then lastWatch=now;local ok=pcall(reconcile);if not ok then clearWatches() end end
        if firing and not ui.menuOpen and not UIS:GetFocusedTextBox() and now-lastShot>=.12 then lastShot=now;shot() end
    end)
    ctx.gui.Destroying:Connect(function()
        closed=true;generation=generation+1;firing=false;hit.shutdown();clearWatches()
        if sound then pcall(function() sound:Destroy() end);sound=nil end
    end)
end
