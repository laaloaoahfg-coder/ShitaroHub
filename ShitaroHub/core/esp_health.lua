-- Exactly the source used by ESP: player attributes take precedence only
-- when both health and a positive maximum exist; otherwise use the Humanoid.
return function(owner, humanoid)
    if owner then
        local hp, maxHp = owner:GetAttribute("Health"), owner:GetAttribute("MaxHealth")
        if type(hp) == "number" and type(maxHp) == "number" and maxHp > 0 then
            return hp, maxHp, owner
        end
    end
    if humanoid then return humanoid.Health, humanoid.MaxHealth, humanoid end
    return nil
end
