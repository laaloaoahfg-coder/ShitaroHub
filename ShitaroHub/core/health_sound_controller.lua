-- Watch the same replicated player health ESP reads; no damage attribution.
return function(players, localPlayer, readHealth, play, allowDamage)
    local c = {enabled=false}
    local watches, global, closed = {}, {}, false
    local function disconnect(links)
        for _, link in ipairs(links) do link:Disconnect() end
    end
    local function clear(target)
        local w = watches[target]
        if w then disconnect(w.links); disconnect(w.charLinks); disconnect(w.humLinks); watches[target]=nil end
    end
    local function add(target)
        if target == localPlayer or watches[target] then return end
        local w = {links={},charLinks={},humLinks={}}
        watches[target]=w
        local function sample()
            if not c.enabled or watches[target] ~= w then return end
            local hp, _, source = readHealth(target, w.humanoid)
            if type(hp) == "number" and hp == hp then
                if source == w.source and type(w.hp) == "number" and hp < w.hp
                    and (not allowDamage or allowDamage(target)) then play() end
                w.source, w.hp = source, hp
            else
                w.source, w.hp = nil, nil
            end
        end
        local function refreshHumanoid()
            local hum = w.char and w.char:FindFirstChildOfClass("Humanoid")
            if hum ~= w.humanoid then
                disconnect(w.humLinks); w.humLinks={}; w.humanoid=hum
                if hum then
                    w.humLinks[#w.humLinks+1]=hum:GetPropertyChangedSignal("Health"):Connect(sample)
                    w.humLinks[#w.humLinks+1]=hum:GetPropertyChangedSignal("MaxHealth"):Connect(sample)
                end
            end
            sample()
        end
        local function character(char)
            if w.char ~= char then
                disconnect(w.charLinks);disconnect(w.humLinks)
                w.charLinks={};w.humLinks={};w.char=char;w.humanoid=nil
                -- Never compare health across lives, even if player attributes persist.
                w.source=nil;w.hp=nil
                if char then
                    w.charLinks[#w.charLinks+1]=char.ChildAdded:Connect(refreshHumanoid)
                    w.charLinks[#w.charLinks+1]=char.ChildRemoved:Connect(function(child)
                        if child == w.humanoid then
                            disconnect(w.humLinks);w.humLinks={};w.humanoid=nil;sample()
                        end
                    end)
                end
            end
            refreshHumanoid()
        end
        w.links[#w.links+1]=target:GetAttributeChangedSignal("Health"):Connect(sample)
        w.links[#w.links+1]=target:GetAttributeChangedSignal("MaxHealth"):Connect(sample)
        w.links[#w.links+1]=target.CharacterAdded:Connect(character)
        w.links[#w.links+1]=target.CharacterRemoving:Connect(function(char)
            if w.char == char then character(nil) end
        end)
        character(target.Character)
    end
    function c.setEnabled(on)
        if closed then return end
        on=on==true
        if on == c.enabled then return end
        c.enabled=on
        if on then
            global[#global+1]=players.PlayerAdded:Connect(add)
            global[#global+1]=players.PlayerRemoving:Connect(clear)
            for _,target in ipairs(players:GetPlayers()) do add(target) end
        else
            disconnect(global);global={}
            for target in pairs(watches) do clear(target) end
        end
    end
    function c.shutdown() c.setEnabled(false);closed=true end
    return c
end
