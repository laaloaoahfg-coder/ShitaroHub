-- Local cue on replicated player health decreases; not damage attribution.
return function(ctx,scroll)
    local Loader=ctx.Loader
    local soundService=game:GetService("SoundService")
    local config=(getgenv and getgenv().ShitaroConfig) or {}
    local rootDir=config.Folder or "ShitaroHub"
    local cacheDir=rootDir.."/cache/hit_sound_v1"
    local cacheFile=cacheDir.."/hit_sound_v1.mp3"
    local strings={
        en={ ["hitsound.panel"]="sound on health loss",["hitsound.off"]="sound: off",
            ["hitsound.on"]="sound: on",["hitsound.loading"]="loading sound...",
            ["hitsound.test"]="test sound",["hitsound.play"]="play",["hitsound.hint"]="Plays when another player loses health.",
            ["hitsound.ready"]="ready (test playback)",["hitsound.missing"]="sound unavailable" },
        ru={ ["hitsound.panel"]="звук при снижении хп",["hitsound.off"]="звук: выкл",
            ["hitsound.on"]="звук: вкл",["hitsound.loading"]="загрузка звука...",
            ["hitsound.test"]="проверить звук",["hitsound.play"]="проверить",["hitsound.hint"]="Звучит при снижении здоровья другого игрока.",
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
    local readHealth=Loader.module("core/esp_health.lua")
    local hit=Loader.module("core/health_sound_controller.lua")(ctx.Players,ctx.player,readHealth,function()
        if sound then pcall(function() sound:Stop();sound.TimePosition=0;sound:Play() end) end
    end)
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
            hit.setEnabled(false)
            paintToggle(false);return
        end
        withSound(function()
            hit.setEnabled(true);paintToggle(true)
        end)
    end)
    ctx.gui.Destroying:Connect(function()
        closed=true;generation=generation+1;hit.shutdown()
        if sound then pcall(function() sound:Destroy() end);sound=nil end
    end)
end
