-- Keeps independent local item replacements in sync with equipped items.
-- Adapter provides detection and all Roblox operations; this is mockable.
return function(adapter)
    local c={enabled=false}
    local entries={}
    local closed=false
    local function drop(id)
        local entry=entries[id]
        if not entry then return end
        entries[id]=nil
        for part,old in pairs(entry.hidden) do pcall(adapter.restore,part,old) end
        pcall(adapter.destroy,entry.visual)
    end
    local function clear()
        local ids={}
        for id in pairs(entries) do ids[#ids+1]=id end
        for _,id in ipairs(ids) do drop(id) end
    end
    function c.step()
        if closed or not c.enabled then return end
        local groups=adapter.scan()
        local active={}
        for _,group in ipairs(groups) do
            local id,anchor=group.id,group.anchor
            if id and anchor and not active[id] then
                active[id]=true
                local entry=entries[id]
                if entry and (entry.anchor~=anchor or not adapter.valid(entry.visual,anchor)) then
                    drop(id);entry=nil
                end
                if not entry then
                    local ok,visual=pcall(adapter.create,anchor)
                    if ok and visual then
                        entry={anchor=anchor,visual=visual,hidden={}}
                        entries[id]=entry
                    end
                end
                if entry and adapter.update then
                    local ok=pcall(adapter.update,entry.visual,anchor)
                    if not ok then drop(id);entry=nil end
                end
                if entry then
                    local keep={}
                    for _,part in ipairs(group.parts) do
                        keep[part]=true
                        if entry.hidden[part]==nil then
                            local ok,old=pcall(adapter.hide,part)
                            if ok and old~=nil then entry.hidden[part]=old end
                        else
                            pcall(adapter.maintain,part)
                        end
                    end
                    for part,old in pairs(entry.hidden) do
                        if not keep[part] then
                            pcall(adapter.restore,part,old);entry.hidden[part]=nil
                        end
                    end
                end
            end
        end
        local stale={}
        for id in pairs(entries) do if not active[id] then stale[#stale+1]=id end end
        for _,id in ipairs(stale) do drop(id) end
    end
    function c.setEnabled(on)
        if closed then return end
        c.enabled=on==true
        if not c.enabled then clear() else c.step() end
    end
    function c.shutdown()
        if closed then return end
        closed=true;c.enabled=false;clear()
    end
    return c
end
