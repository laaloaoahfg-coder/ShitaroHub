local function signal()
    local s={listeners={}}
    function s:Connect(fn)
        local l={fn=fn,on=true};self.listeners[#self.listeners+1]=l
        return {Disconnect=function()l.on=false end}
    end
    function s:Fire(...) for _,l in ipairs(self.listeners) do if l.on then l.fn(...) end end end
    return s
end
local function player(hp,max)
    local p={attrs={Health=hp,MaxHealth=max},signals={Health=signal(),MaxHealth=signal()},CharacterAdded=signal(),CharacterRemoving=signal()}
    function p:GetAttribute(k)return self.attrs[k] end
    function p:GetAttributeChangedSignal(k)return self.signals[k] end
    function p:set(k,v)self.attrs[k]=v;self.signals[k]:Fire()end
    function p:spawn(char)
        if self.Character then self.CharacterRemoving:Fire(self.Character) end
        self.Character=char;if char then self.CharacterAdded:Fire(char) end
    end
    return p
end
local function humanoid(hp)
    local h={Health=hp,MaxHealth=100,signals={Health=signal(),MaxHealth=signal()}}
    function h:GetPropertyChangedSignal(k)return self.signals[k]end
    function h:set(v)self.Health=v;self.signals.Health:Fire()end
    return h
end
local function character(h)
    local c={hum=h,ChildAdded=signal(),ChildRemoved=signal()}
    function c:FindFirstChildOfClass(k)assert(k=="Humanoid");return self.hum end
    function c:remove()local old=self.hum;self.hum=nil;self.ChildRemoved:Fire(old)end
    function c:add(new)self.hum=new;self.ChildAdded:Fire(new)end
    return c
end
local read=assert(loadfile("core/esp_health.lua"))()
local make=assert(loadfile("core/health_sound_controller.lua"))()
local me=player(100,100);local enemy=player(100,100);local h=humanoid(100);enemy:spawn(character(h))
local players={PlayerAdded=signal(),PlayerRemoving=signal(),list={me,enemy}}
function players:GetPlayers()return self.list end
local plays=0;local c=make(players,me,read,function()plays=plays+1 end)
c.setEnabled(true);assert(plays==0,"baseline is silent")
me:set("Health",1);h:set(30);assert(plays==0,"self and non-authoritative Humanoid are ignored")
enemy:set("Health",45);assert(plays==1,"100 to 45")
enemy:set("Health",0);assert(plays==2,"lethal decrease to zero")
enemy:set("Health",100);assert(plays==2,"healing is silent")
enemy:set("Health",0);assert(plays==3,"full health to zero")
local replacement=character(humanoid(100));enemy:spawn(replacement);enemy:set("Health",100);assert(plays==3,"respawn itself is silent")
enemy:set("Health",90);assert(plays==4)
-- A different source is baselined, not compared to the old value.
enemy:set("MaxHealth",nil);assert(plays==4)
replacement.hum:set(0);assert(plays==5,"Humanoid lethal damage")
replacement:remove();replacement:add(humanoid(100));assert(plays==5,"replacement Humanoid is baselined")
replacement.hum:set(45);assert(plays==6)
local late=player(100,100);players.PlayerAdded:Fire(late);late:set("Health",0);assert(plays==7,"late player")
players.PlayerRemoving:Fire(late);late:set("Health",90);late:set("Health",0);assert(plays==7,"left player disconnected")
c.setEnabled(false);replacement.hum:set(0);assert(plays==7,"disabled")
c.setEnabled(true);assert(plays==7,"re-enable baselines")
replacement.hum:set(100);replacement.hum:set(0);assert(plays==8)
c.shutdown();c.setEnabled(true);replacement.hum:set(100);replacement.hum:set(0);assert(plays==8,"shutdown final")
print("PASS: ESP health source, damage, lethal hits, respawn and cleanup")
