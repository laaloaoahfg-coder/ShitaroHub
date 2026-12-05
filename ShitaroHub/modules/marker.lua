-- Local waypoint: raycast under crosshair/cursor, usable with free camera.
return function(ctx,scroll)
    local player,ui,uis,gui,run=ctx.player,ctx.uiState,ctx.UserInputService,ctx.gui,ctx.RunService
    local Workspace=game:GetService("Workspace")
    local keys={
        en={ ["marker.panel"]="waypoint",["marker.enabled"]="waypoint mode",
            ["marker.key"]="waypoint key",["marker.hint"]="Left: place / Right: remove" },
        ru={ ["marker.panel"]="метка",["marker.enabled"]="режим метки",
            ["marker.key"]="клавиша метки",["marker.hint"]="ЛКМ: поставить / ПКМ: убрать" },
    }
    for lang,pack in pairs(keys) do for key,text in pairs(pack) do ctx.locale[lang][key]=text end end
    local card,holder=ctx.previewPanel(scroll,"marker.panel",3,3)
    ctx.panelGapBefore[holder]=16
    local row,label=ctx.previewRow(card,1,"",true);ctx.localize(label,"marker.enabled")
    local white=Color3.new(1,1,1)
    local track=ctx.make("Frame",{Name="MarkerTrack",AnchorPoint=Vector2.new(1,.5),
        Position=UDim2.new(1,-12,.5,0),Size=UDim2.fromOffset(26,14),
        BackgroundColor3=white,BackgroundTransparency=.86},row)
    ctx.corner(track,UDim.new(1,0))
    local knob=ctx.make("Frame",{AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,2,.5,0),
        Size=UDim2.fromOffset(10,10),BackgroundColor3=ctx.colors.sub,BackgroundTransparency=.15},track)
    ctx.corner(knob,UDim.new(1,0))
    local toggle=ctx.make("TextButton",{Name="MarkerToggle",Size=UDim2.fromScale(1,1),ZIndex=5},row)
    local keyRow,keyLabel=ctx.previewRow(card,2,"",true);ctx.localize(keyLabel,"marker.key")
    local keyField,keyValue=ctx.settingField(keyRow);keyField.Name="MarkerKey"
    local _,hint=ctx.previewRow(card,3,"",true);hint.Size=UDim2.new(1,-24,1,0)
    hint.TextSize=11;ctx.localize(hint,"marker.hint")

    -- An original, scalable icon built from UI primitives: concentric gold
    -- locator, central diamond, pointer and a dark distance plate. No asset
    -- download or executor-specific image API is needed.
    local old=ctx.playerGui:FindFirstChild("ShitaroMarker")
    if old then old:Destroy() end
    local overlay=ctx.make("ScreenGui",{Name="ShitaroMarker",IgnoreGuiInset=true,ResetOnSpawn=false,
        ScreenInsets=Enum.ScreenInsets.None,ClipToDeviceSafeArea=false,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=9001},ctx.playerGui)
    local icon=ctx.make("Frame",{Name="Waypoint",Visible=false,AnchorPoint=Vector2.new(.5,.5),
        Size=UDim2.fromOffset(44,72),BackgroundTransparency=1},overlay)
    local gold=Color3.fromRGB(255,191,75)
    local ring=ctx.make("Frame",{Name="Ring",AnchorPoint=Vector2.new(.5,.5),
        Position=UDim2.fromOffset(22,20),Size=UDim2.fromOffset(27,27),
        BackgroundColor3=Color3.fromRGB(20,25,34),BackgroundTransparency=.18,ZIndex=2},icon)
    ctx.corner(ring,UDim.new(1,0))
    ctx.make("UIStroke",{Color=gold,Thickness=2,Transparency=.08,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},ring)
    local diamond=ctx.make("Frame",{Name="Diamond",AnchorPoint=Vector2.new(.5,.5),
        Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(9,9),Rotation=45,
        BackgroundColor3=gold,BackgroundTransparency=0,ZIndex=3},ring)
    ctx.corner(diamond,UDim.new(0,2))
    local pin=ctx.make("Frame",{Name="Pointer",AnchorPoint=Vector2.new(.5,.5),
        Position=UDim2.fromOffset(22,34),Size=UDim2.fromOffset(8,8),Rotation=45,
        BackgroundColor3=gold,BackgroundTransparency=0,ZIndex=1},icon)
    ctx.corner(pin,UDim.new(0,1))
    local distance=ctx.make("TextLabel",{Name="Distance",AnchorPoint=Vector2.new(.5,0),
        Position=UDim2.fromOffset(22,42),Size=UDim2.fromOffset(68,20),
        BackgroundColor3=Color3.fromRGB(20,25,34),BackgroundTransparency=.12,
        TextColor3=white,TextSize=13,TextXAlignment=Enum.TextXAlignment.Center,
        TextStrokeTransparency=.6,ZIndex=3},icon)
    ctx.corner(distance,UDim.new(1,0))
    local edge=ctx.make("TextLabel",{Name="EdgeArrow",Visible=false,AnchorPoint=Vector2.new(.5,.5),
        Position=UDim2.fromOffset(22,4),Size=UDim2.fromOffset(22,18),
        Text="▲",TextColor3=gold,TextSize=15,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=4},icon)

    local function raycast()
        local cam=Workspace.CurrentCamera
        if not cam then return nil end
        local ray
        if ui.freeCamera or uis.MouseBehavior==Enum.MouseBehavior.LockCenter then
            local size=cam.ViewportSize;ray=cam:ViewportPointToRay(size.X*.5,size.Y*.5)
        else
            local pos=uis:GetMouseLocation();ray=cam:ScreenPointToRay(pos.X,pos.Y)
        end
        local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
        local ignore={cam};if player.Character then ignore[#ignore+1]=player.Character end
        params.FilterDescendantsInstances=ignore
        local result=Workspace:Raycast(ray.Origin,ray.Direction*3000,params)
        return result and result.Position or nil
    end
    local function render(point)
        local cam=Workspace.CurrentCamera
        if not cam then icon.Visible=false;return end
        local projected,onScreen=cam:WorldToViewportPoint(point)
        local size=cam.ViewportSize
        if size.X<1 or size.Y<1 then icon.Visible=false;return end
        local marginX=math.min(42,size.X/2);local marginY=math.min(42,size.Y/2)
        local x,y=projected.X,projected.Y
        local offscreen=not onScreen or projected.Z<=0
        if offscreen then
            local relative=cam.CFrame:PointToObjectSpace(point)
            local dx,dy=relative.X,-relative.Y
            if math.abs(dx)+math.abs(dy)<.001 then dy=1 end
            local halfX=math.max(1,size.X*.5-marginX)
            local halfY=math.max(1,size.Y*.5-marginY)
            local ratio=math.max(math.abs(dx)/halfX,math.abs(dy)/halfY)
            x,y=size.X*.5+dx/ratio,size.Y*.5+dy/ratio
            edge.Rotation=math.deg(math.atan2(dx,-dy))
        else
            x=math.clamp(x,marginX,size.X-marginX)
            y=math.clamp(y,marginY,size.Y-marginY)
        end
        local char=player.Character
        local root=char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
        if root then
            distance.Text=tostring(math.floor((point-root.Position).Magnitude*.28+.5)).." m"
        else
            distance.Text="-- m"
        end
        icon.Position=UDim2.fromOffset(x,y);edge.Visible=offscreen;icon.Visible=true
    end
    local controller=ctx.Loader.module("core/marker_controller.lua")({
        raycast=raycast,render=render,hide=function()icon.Visible=false end,
        changed=function(on)
            ctx.animate(track,{BackgroundColor3=on and ctx.colors.accent or white,
                BackgroundTransparency=on and .35 or .86})
            ctx.animate(knob,{Position=UDim2.new(0,on and 14 or 2,.5,0),
                BackgroundColor3=on and ctx.colors.accent or ctx.colors.sub})
        end,
    })
    local key=Enum.KeyCode.Q
    local capturing=false
    local function refreshKey()keyValue.Text=capturing and "..." or key.Name end
    local function cancelCapture()
        capturing=false;ui.markerCapturing=false;refreshKey()
    end
    ui.cancelMarkerCapture=cancelCapture
    ui.getMarkerKey=function()return key end
    local function beginCapture()
        ctx.closeLanguageMenu()
        ctx.setCapturingBind(false);ctx.refreshBindValue()
        if ui.cancelFreeCapture then ui.cancelFreeCapture() end
        capturing=true;ui.markerCapturing=true;refreshKey()
    end
    refreshKey()
    ctx.connect(keyField.Activated,function()if capturing then cancelCapture() else beginCapture() end end)
    ctx.connect(keyField.InputBegan,function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton2 then beginCapture() end
    end)
    ctx.connect(toggle.Activated,function()controller.setEnabled(not controller.enabled)end)
    local freeMove={
        [Enum.KeyCode.W]=true,[Enum.KeyCode.A]=true,[Enum.KeyCode.S]=true,[Enum.KeyCode.D]=true,
        [Enum.KeyCode.Space]=true,
        [Enum.KeyCode.LeftShift]=true,[Enum.KeyCode.LeftControl]=true,
    }
    ctx.connect(uis.InputBegan,function(input,processed)
        if ui.closed then return end
        if input.UserInputType==Enum.UserInputType.Keyboard then
            if capturing then
                ui.consumeBinding(input)
                local other=ui.getFreeKey and ui.getFreeKey()
                if input.KeyCode~=Enum.KeyCode.Unknown and input.KeyCode~=ctx.getBindKey()
                    and input.KeyCode~=other then key=input.KeyCode end
                cancelCapture();return
            end
            if ui.bindingConsumed==input or ctx.isCapturingBind() or (ui.isCapturingFree and ui.isCapturingFree())
                or uis:GetFocusedTextBox() or ctx.window.Visible then return end
            if input.KeyCode==key and not (ui.freeCamera and freeMove[key]) then
                controller.setEnabled(not controller.enabled)
            end
        elseif input.UserInputType==Enum.UserInputType.MouseButton1
            or input.UserInputType==Enum.UserInputType.MouseButton2 then
            if ctx.window.Visible or uis:GetFocusedTextBox() or capturing then return end
            -- ContextActionService marks free-camera clicks processed; accept
            -- them there and with a locked game cursor, but not normal UI clicks.
            if processed and not ui.freeCamera and uis.MouseBehavior~=Enum.MouseBehavior.LockCenter then return end
            if input.UserInputType==Enum.UserInputType.MouseButton1 then
                controller.place()
            else
                controller.remove()
            end
        end
    end)
    local stepName="ShitaroMarker"..tostring(math.random(100000,999999))
    local bound=pcall(function()run:BindToRenderStep(stepName,Enum.RenderPriority.Last.Value+2,function()controller.step()end)end)
    if not bound then ctx.connect(run.RenderStepped,function()controller.step()end) end
    gui.Destroying:Connect(function()
        controller.shutdown();cancelCapture()
        if ui.cancelMarkerCapture==cancelCapture then ui.cancelMarkerCapture=nil;ui.getMarkerKey=nil end
        pcall(function()run:UnbindFromRenderStep(stepName)end)
        overlay:Destroy()
    end)
end
