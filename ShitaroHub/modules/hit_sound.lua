-- Local-only approximate hit sound. No remotes, hooks, or native dialog calls.
return function(ctx,scroll)
    local Players,player,ui=ctx.Players,ctx.player,ctx.uiState
    local UIS,Loader=ctx.UserInputService,ctx.Loader
    local Workspace=game:GetService("Workspace")
    local soundService=game:GetService("SoundService")
    local config=(getgenv and getgenv().ShitaroConfig) or {}
    local folder=(config.Folder or "ShitaroHub").."/sounds"
    local strings={
        en={ ["hitsound.panel"]="hit sound (approx.)",["hitsound.off"]="hit sound: off",
            ["hitsound.on"]="hit sound: on",["hitsound.choose"]="choose file",["hitsound.apply"]="load",
            ["hitsound.test"]="test",["hitsound.hint"]="Place audio in ShitaroHub/sounds. Hits are estimated.",
            ["hitsound.ready"]="loaded (test playback)",["hitsound.missing"]="audio unavailable",
            ["hitsound.noFiles"]="no audio files found",["hitsound.empty"]="load an audio file first" },
        ru={ ["hitsound.panel"]="звук попадания (примерно)",["hitsound.off"]="звук попадания: выкл",
            ["hitsound.on"]="звук попадания: вкл",["hitsound.choose"]="выбрать файл",["hitsound.apply"]="загрузить",
            ["hitsound.test"]="проверить",["hitsound.hint"]="Положите аудио в ShitaroHub/sounds. Попадание определяется приблизительно.",
            ["hitsound.ready"]="загружено (проверьте звук)",["hitsound.missing"]="аудио недоступно",
            ["hitsound.noFiles"]="аудиофайлы не найдены",["hitsound.empty"]="сначала загрузите аудио" },
    }
    for lang,pack in pairs(strings) do for key,value in pairs(pack) do ctx.locale[lang][key]=value end end
    local card=ctx.previewPanel(scroll,"hitsound.panel",2,6)
    local function button(name,y,x,w,key)
        local b=ctx.make("TextButton",{Name=name,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,26),
            BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.9,TextSize=11,
            TextColor3=ctx.colors.sub,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=4},card)
        ctx.corner(b,UDim.new(0,8));ctx.localize(b,key);return b
    end
    local toggle=button("HitSoundToggle",6,12,220,"hitsound.off")
    local choose=button("HitSoundChoose",39,12,100,"hitsound.choose")
    local apply=button("HitSoundApply",39,118,82,"hitsound.apply")
    local test=button("HitSoundTest",39,206,82,"hitsound.test")
    local pathBox=ctx.make("TextBox",{Name="HitSoundPath",Position=UDim2.fromOffset(12,71),
        Size=UDim2.new(1,-24,0,25),Text="hit_sound.mp3",ClearTextOnFocus=false,TextSize=11,
        BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.9,TextColor3=ctx.colors.text,ZIndex=4},card)
    ctx.corner(pathBox,UDim.new(0,6))
    local status=ctx.make("TextLabel",{Name="HitSoundStatus",Position=UDim2.fromOffset(12,101),
        Size=UDim2.new(1,-24,0,22),TextSize=11,TextColor3=ctx.colors.sub,TextWrapped=true,ZIndex=3},card)
    local hint=ctx.make("TextLabel",{Position=UDim2.fromOffset(12,128),Size=UDim2.new(1,-24,0,50),
        TextSize=11,TextColor3=ctx.colors.sub,TextWrapped=true,ZIndex=3},card)
    ctx.localize(hint,"hitsound.hint")
    local function show(key) status.Text=ctx.L(key) end
    local function filename(name)
        if type(name)~="string" or #name==0 or #name>120 or name:find("[/\\:]") or name:find("..",1,true) then return nil end
        local ext=name:match("%.([^%.]+)$");ext=ext and ext:lower()
        if ext~="mp3" and ext~="ogg" and ext~="wav" and ext~="flac" then return nil end
        return name
    end
    local sound,closed;local selectedIndex=0;local lastSelected
    local reconcile,shot,clearWatches
    local firing=false
    local hit=Loader.module("core/hit_sound_controller.lua")({play=function()
        if sound then pcall(function() sound:Stop();sound.TimePosition=0;sound:Play() end) end
    end})
    local function safeAudio()
        local name=filename(pathBox.Text)
        if not name or type(isfile)~="function" or type(getcustomasset)~="function" then return false end
        local path=folder.."/"..name
        local ok,result=pcall(function()
            if not isfile(path) then return nil end
            local asset=getcustomasset(path)
            if type(asset)~="string" or asset=="" then return nil end
            local s=Instance.new("Sound")
            local loaded,err=pcall(function() s.Name="ShitaroHitSound";s.SoundId=asset;s.Volume=.7;s.Looped=false;s.Parent=soundService end)
            if not loaded then s:Destroy();error(err) end
            return s
        end)
        if not ok or not result then return false end
        if sound then pcall(function() sound:Destroy() end) end
        sound=result;return true
    end
    local function readSelection()
        if type(readfile)~="function" or type(isfile)~="function" then return nil end
        local ok,result=pcall(function()
            local path=folder.."/selected.txt"
            if not isfile(path) then return nil end
            return filename((readfile(path):gsub("[\r\n]+$","")))
        end)
        return ok and result or nil
    end
    local function candidates()
        local out,seen={},{}
        if type(listfiles)~="function" then return out end
        local ok,files=pcall(listfiles,folder)
        if not ok or type(files)~="table" then return out end
        for _,path in ipairs(files) do
            if type(path)=="string" then
                local normalized=path:gsub("\\","/")
                -- Accept only entries from this exact workspace directory.
                local prefix=folder:gsub("\\","/").."/"
                if normalized:sub(1,#prefix)==prefix then
                    local name=filename(normalized:sub(#prefix+1))
                    if name and not seen[name] then seen[name]=true;out[#out+1]=name end
                end
            end
        end
        table.sort(out);return out
    end
    ctx.connect(choose.Activated,function()
        local selected=readSelection()
        if selected and selected~=lastSelected then lastSelected=selected;pathBox.Text=selected;return end
        local files=candidates()
        if #files>0 then selectedIndex=selectedIndex%#files+1;pathBox.Text=files[selectedIndex];return end
        if selected then pathBox.Text=selected else show("hitsound.noFiles") end
    end)
    ctx.connect(apply.Activated,function() if safeAudio() then show("hitsound.ready") else show("hitsound.missing") end end)
    ctx.connect(test.Activated,function()
        if not sound then show("hitsound.empty");return end
        local ok=pcall(function() sound:Stop();sound.TimePosition=0;sound:Play() end)
        if not ok then show("hitsound.missing") end
    end)
    ctx.connect(toggle.Activated,function()
        if hit.enabled then
            hit.setEnabled(false);firing=false;if clearWatches then clearWatches() end
            toggle.Text=ctx.L("hitsound.off");return
        end
        if not sound and not safeAudio() then show("hitsound.empty");return end
        hit.setEnabled(true);toggle.Text=ctx.L("hitsound.on")
        if reconcile then pcall(reconcile) end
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
        closed=true;firing=false;hit.shutdown();clearWatches()
        if sound then pcall(function() sound:Destroy() end);sound=nil end
    end)
end
