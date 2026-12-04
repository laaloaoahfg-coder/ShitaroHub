-- modules/skins.lua - skins tab
-- A card with the anime girl: click it to swap your character's look for her
-- model, "reset" brings your own avatar back. Client side only: nobody else
-- sees it.
-- Returns function(ctx); ctx is built by core/ui.lua (shared UI helpers).
--
-- How the swap works
--   models/angel_v2.pack holds the model as 36 Roblox .mesh pieces (one per
--   body part and texture) plus textures. The pack is downloaded once into
--   the executor workspace (ShitaroHub/cache/angel_v2), then every piece is a
--   Part + SpecialMesh welded to the matching limb of your character. The
--   real body, hair, accessories and face are made invisible while it is on.
--   Needs an executor with writefile / readfile / isfile / makefolder /
--   getcustomasset.

return function(ctx)
local locale, player, Players, RunService, connect, make, corner, colors,
    animate, localize, previewPanel, pageScroll, tabs, window, layoutPreview,
    uiState, gui, Loader, L =
    ctx.locale,
    ctx.player,
    ctx.Players,
    ctx.RunService,
    ctx.connect,
    ctx.make,
    ctx.corner,
    ctx.colors,
    ctx.animate,
    ctx.localize,
    ctx.previewPanel,
    ctx.pageScroll,
    ctx.tabs,
    ctx.window,
    ctx.layoutPreview,
    ctx.uiState,
    ctx.gui,
    ctx.Loader,
    ctx.L

xpcall(function()
    local HttpService = game:GetService("HttpService")
    local Workspace = game:GetService("Workspace")

    local PACK_PATH = "models/angel_v2.pack"
    local PACK_NAME = "angel_v2"
    local WHITE = Color3.new(1, 1, 1)
    local HALO_COLOR = Color3.fromRGB(190, 235, 255)

    local config = (getgenv and getgenv().ShitaroConfig) or {}
    local ROOT_DIR = config.Folder or "ShitaroHub"
    local CACHE_DIR = ROOT_DIR .. "/cache/" .. PACK_NAME

    -- Text ---------------------------------------------------------------------

    local extra = {
        en = {
            ["skins.panel"] = "player model",
            ["skins.name"] = "Angel",
            ["skins.desc"] = "anime girl with wings and a halo",
            ["skins.hint"] = "To change your player model, click the card "
                .. "with the anime girl. Only you can see it.",
            ["skins.reset"] = "reset",
            ["skins.flip"] = "flip faces (model looks inside out)",
            ["skins.chip.apply"] = "click to apply",
            ["skins.chip.active"] = "active",
            ["skins.chip.busy"] = "working...",
            ["skins.s.idle"] = "your own model",
            ["skins.s.download"] = "downloading the model (about 5 MB)...",
            ["skins.s.ready"] = "model downloaded",
            ["skins.s.loading"] = "building the model...",
            ["skins.s.applied"] = "model applied",
            ["skins.s.reset"] = "your own model is back",
            ["skins.s.fail"] = "failed",
            ["skins.s.unsupported"] = "this executor cannot load custom "
                .. "models (needs writefile and getcustomasset)",
            ["skins.s.nochar"] = "no living character found",
            ["skins.diag"] = "copy diagnostics",
            ["skins.s.copied"] = "diagnostics copied to the clipboard",
            ["skins.s.printed"] = "no clipboard here: printed to the console",
        },
        ru = {
            ["skins.panel"] = "модель игрока",
            ["skins.name"] = "Ангел",
            ["skins.desc"] = "аниме девушка с крыльями и нимбом",
            ["skins.hint"] = "Чтобы изменить модель игрока, нажмите на "
                .. "карточку с аниме девушкой. Видно только вам.",
            ["skins.reset"] = "сброс",
            ["skins.flip"] = "перевернуть грани (модель выглядит наизнанку)",
            ["skins.chip.apply"] = "нажмите, чтобы применить",
            ["skins.chip.active"] = "включена",
            ["skins.chip.busy"] = "подождите...",
            ["skins.s.idle"] = "ваша обычная модель",
            ["skins.s.download"] = "скачиваю модель (около 5 МБ)...",
            ["skins.s.ready"] = "модель скачана",
            ["skins.s.loading"] = "собираю модель...",
            ["skins.s.applied"] = "модель применена",
            ["skins.s.reset"] = "обычная модель возвращена",
            ["skins.s.fail"] = "ошибка",
            ["skins.s.unsupported"] = "этот инжектор не умеет загружать "
                .. "модели (нужны writefile и getcustomasset)",
            ["skins.s.nochar"] = "живой персонаж не найден",
            ["skins.diag"] = "скопировать диагностику",
            ["skins.s.copied"] = "диагностика скопирована в буфер обмена",
            ["skins.s.printed"] = "буфера обмена нет: выведено в консоль",
        },
    }

    for language, pack in pairs(extra) do
        for key, text in pairs(pack) do
            locale[language][key] = text
        end
    end

    -- State --------------------------------------------------------------------

    local state = {
        enabled = false,   -- the skin should be on (also after respawn)
        busy = false,
        flip = false,      -- winding fix, see the toggle
    }

    local assets            -- the pack description once it is on disk
    local preparing = false
    local assetUrls = {}    -- file name -> rbxasset:// url
    local skinFolder
    local hidden = {}       -- instance -> original Transparency
    local watchers = {}     -- connections tied to the current skin
    local skinChar          -- the character the skin was built for
    local fit               -- where the model's right palm is, for held tools
    local gripOriginal = {} -- RightGrip weld -> its original C0
    local lastRebuild = 0
    local updateViewArms   -- defined with the view model code below

    -- UI -----------------------------------------------------------------------

    local skinScroll = pageScroll(tabs[5].page, "SkinsScroll")
    -- Stack the two skin panels instead of placing the second off-screen.
    ctx.panelWidths[skinScroll] = 350
    local card, holder = previewPanel(skinScroll, "skins.panel", 1, 10)

    local modelCard = make("TextButton", {
        Position = UDim2.fromOffset(12, 12),
        Size = UDim2.new(1, -24, 0, 112),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.93,
        ZIndex = 3,
    }, card)

    corner(modelCard, UDim.new(0, 10))

    local modelStroke = make("UIStroke", {
        Color = colors.accent,
        Transparency = 1,
        Thickness = 1.5,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, modelCard)

    local thumb = make("ImageLabel", {
        Position = UDim2.fromOffset(8, 8),
        Size = UDim2.fromOffset(68, 96),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.9,
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = 4,
    }, modelCard)

    corner(thumb, UDim.new(0, 8))

    localize(make("TextLabel", {
        Position = UDim2.fromOffset(88, 14),
        Size = UDim2.new(1, -96, 0, 20),
        TextSize = 15,
        FontFace = Font.new(
            "rbxasset://fonts/families/BuilderSans.json",
            Enum.FontWeight.Bold
        ),
        ZIndex = 4,
    }, modelCard), "skins.name")

    local descLabel = make("TextLabel", {
        Position = UDim2.fromOffset(88, 36),
        Size = UDim2.new(1, -96, 0, 32),
        TextSize = 12,
        TextColor3 = colors.dim,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        ZIndex = 4,
    }, modelCard)

    localize(descLabel, "skins.desc")

    local chip = make("TextLabel", {
        Position = UDim2.new(0, 88, 1, -32),
        Size = UDim2.fromOffset(150, 22),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.9,
        TextSize = 11,
        TextColor3 = colors.sub,
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 4,
    }, modelCard)

    corner(chip, UDim.new(1, 0))

    local hint = make("TextLabel", {
        Position = UDim2.fromOffset(14, 134),
        Size = UDim2.new(1, -28, 0, 34),
        TextSize = 12,
        TextColor3 = colors.sub,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        ZIndex = 3,
    }, card)

    localize(hint, "skins.hint")

    local resetButton = make("TextButton", {
        Position = UDim2.fromOffset(12, 176),
        Size = UDim2.fromOffset(96, 26),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.93,
        TextSize = 12,
        TextColor3 = colors.text,
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 4,
    }, card)

    corner(resetButton, UDim.new(0, 8))
    localize(resetButton, "skins.reset")

    local statusLabel = make("TextLabel", {
        Position = UDim2.fromOffset(118, 172),
        Size = UDim2.new(1, -130, 0, 34),
        TextSize = 11,
        TextColor3 = colors.dim,
        TextWrapped = true,
        ZIndex = 3,
    }, card)

    -- flip-faces toggle (fallback for the one thing that cannot be tested
    -- without Roblox: whether the engine treats the faces as inside out)
    local flipRow = make("Frame", {
        Position = UDim2.fromOffset(0, 214),
        Size = UDim2.new(1, 0, 0, 30),
        ZIndex = 3,
    }, card)

    localize(make("TextLabel", {
        Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -70, 1, 0),
        TextSize = 12,
        TextColor3 = colors.sub,
        ZIndex = 3,
    }, flipRow), "skins.flip")

    local flipTrack = make("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(26, 14),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.86,
        ZIndex = 3,
    }, flipRow)

    corner(flipTrack, UDim.new(1, 0))

    local flipKnob = make("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 2, 0.5, 0),
        Size = UDim2.fromOffset(10, 10),
        BackgroundColor3 = colors.sub,
        BackgroundTransparency = 0.15,
        ZIndex = 4,
    }, flipTrack)

    corner(flipKnob, UDim.new(1, 0))

    local flipHit = make("TextButton", {
        Size = UDim2.fromScale(1, 1),
        ZIndex = 6,
    }, flipRow)

    local diagButton = make("TextButton", {
        Position = UDim2.fromOffset(12, 250),
        Size = UDim2.fromOffset(200, 26),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.93,
        TextSize = 12,
        TextColor3 = colors.text,
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 4,
    }, card)

    corner(diagButton, UDim.new(0, 8))
    localize(diagButton, "skins.diag")

    local function paintFlip()
        animate(flipTrack, {
            BackgroundColor3 = state.flip and colors.accent or WHITE,
            BackgroundTransparency = state.flip and 0.35 or 0.86,
        })

        animate(flipKnob, {
            Position = UDim2.new(0, state.flip and 14 or 2, 0.5, 0),
            BackgroundColor3 = state.flip and colors.accent or colors.sub,
        })
    end

    local function setStatus(key, detail)
        local text = L(key)

        if detail then
            text = text .. ": " .. tostring(detail)
        end

        statusLabel.Text = text
    end

    local function paintCard()
        local key = state.busy and "skins.chip.busy"
            or (state.enabled and "skins.chip.active" or "skins.chip.apply")

        chip.Text = L(key)

        animate(modelStroke, {
            Transparency = state.enabled and 0.25 or 1,
        })

        animate(chip, {
            BackgroundColor3 = state.enabled and colors.accent or WHITE,
            BackgroundTransparency = state.enabled and 0.55 or 0.9,
        })
    end

    setStatus("skins.s.idle")
    paintCard()

    connect(modelCard.MouseEnter, function()
        animate(modelCard, { BackgroundTransparency = 0.88 })
    end)

    connect(modelCard.MouseLeave, function()
        animate(modelCard, { BackgroundTransparency = 0.93 })
    end)

    -- Pack on disk ---------------------------------------------------------------

    local function u32(text, index)
        local a, b, c, d = text:byte(index, index + 3)

        return a + b * 256 + c * 65536 + d * 16777216
    end

    local function supported()
        return type(writefile) == "function"
            and type(readfile) == "function"
            and type(isfile) == "function"
            and type(makefolder) == "function"
            and type(isfolder) == "function"
            and type(getcustomasset) == "function"
    end

    local function ensureFolder(path)
        if not isfolder(path) then
            makefolder(path)
        end
    end

    local function allFilesPresent(description)
        for _, file in ipairs(description.files) do
            if not isfile(CACHE_DIR .. "/" .. file.name) then
                return false
            end
        end

        return true
    end

    -- Downloads the pack once and unpacks it into the workspace folder.
    local function prepare()
        if assets then
            return assets
        end

        if not supported() then
            error("unsupported", 0)
        end

        while preparing do
            task.wait(0.1)
        end

        if assets then
            return assets
        end

        preparing = true

        local ok, result = pcall(function()
            ensureFolder(ROOT_DIR)
            ensureFolder(ROOT_DIR .. "/cache")
            ensureFolder(CACHE_DIR)

            local marker = CACHE_DIR .. "/pack.json"

            if isfile(marker) then
                local description = HttpService:JSONDecode(readfile(marker))

                if allFilesPresent(description) then
                    return description
                end
            end

            setStatus("skins.s.download")

            local data = Loader.fetch(PACK_PATH)

            if type(data) ~= "string" or data:sub(1, 4) ~= "SHP1" then
                error("the model file is missing or damaged (" .. PACK_PATH
                    .. ")", 0)
            end

            local headerLength = u32(data, 5)
            local description = HttpService:JSONDecode(
                data:sub(9, 8 + headerLength)
            )
            local offset = 9 + headerLength

            for _, file in ipairs(description.files) do
                writefile(
                    CACHE_DIR .. "/" .. file.name,
                    data:sub(offset, offset + file.size - 1)
                )

                offset = offset + file.size
            end

            writefile(marker, HttpService:JSONEncode(description))
            return description
        end)

        preparing = false

        if not ok then
            error(result, 0)
        end

        assets = result
        return assets
    end

    local function assetUrl(path)
        local url = assetUrls[path]

        if not url then
            url = getcustomasset(path)
            assetUrls[path] = url
        end

        if not url or url == "" then
            error("getcustomasset returned nothing for " .. path, 0)
        end

        return url
    end

    -- Copy of a mesh with every face's winding reversed (inside-out fix).
    local function flippedMeshPath(name)
        local path = CACHE_DIR .. "/flip_" .. name

        if not isfile(path) then
            local data = readfile(CACHE_DIR .. "/" .. name)
            local vertices = u32(data, 18)
            local faces = u32(data, 22)
            local start = 26 + vertices * 40
            local out = { data:sub(1, start - 1) }

            for index = 0, faces - 1 do
                local at = start + index * 12

                out[#out + 1] = data:sub(at, at + 3)
                    .. data:sub(at + 8, at + 11)
                    .. data:sub(at + 4, at + 7)

                if index % 30000 == 29999 then
                    task.wait()
                end
            end

            writefile(path, table.concat(out))
        end

        return path
    end

    -- Character ------------------------------------------------------------------

    local R6_PART = {
        LowerTorso = "Torso", UpperTorso = "Torso", Head = "Head",
        LeftUpperArm = "Left Arm", LeftLowerArm = "Left Arm",
        LeftHand = "Left Arm",
        RightUpperArm = "Right Arm", RightLowerArm = "Right Arm",
        RightHand = "Right Arm",
        LeftUpperLeg = "Left Leg", LeftLowerLeg = "Left Leg",
        LeftFoot = "Left Leg",
        RightUpperLeg = "Right Leg", RightLowerLeg = "Right Leg",
        RightFoot = "Right Leg",
    }

    local function liveCharacter()
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")

        if char and hum and root and root:IsA("BasePart") and hum.Health > 0 then
            return char, hum, root
        end

        return nil
    end

    -- Every part's CFrame in the root part's space with all joints at rest
    -- (animations ignored), so the skin lines up whatever pose we are in.
    local function restPose(char, root)
        local rest = { [root] = CFrame.new() }
        local joints = {}

        for _, item in ipairs(char:GetDescendants()) do
            if item:IsA("Motor6D") and item.Part0 and item.Part1 then
                joints[#joints + 1] = item
            end
        end

        for _ = 1, 30 do
            local changed = false

            for _, joint in ipairs(joints) do
                if rest[joint.Part0] and not rest[joint.Part1] then
                    rest[joint.Part1] = rest[joint.Part0]
                        * joint.C0 * joint.C1:Inverse()

                    changed = true
                end
            end

            if not changed then
                break
            end
        end

        return rest
    end

    -- First person: the game draws your arms from a model glued to the camera.
    -- Its arm parts are made invisible and the model's hands are put on them.
    local VM
    local viewArms = {}   -- side -> { part, carriers = {}, hidden = { part -> Transparency } }

    do
        local okVm, module = pcall(Loader.module, "core/viewmodel.lua")

        if okVm and type(module) == "table" then
            VM = module
        end
    end

    local function dropViewArm(entry)
        for _, carrier in ipairs(entry.carriers) do
            pcall(function()
                carrier:Destroy()
            end)
        end

        for part, original in pairs(entry.hidden) do
            pcall(function()
                part.Transparency = original
            end)
        end
    end

    local function removeViewArms()
        for _, entry in pairs(viewArms) do
            dropViewArm(entry)
        end

        viewArms = {}
    end

    local function clearWatchers()
        for _, connection in ipairs(watchers) do
            connection:Disconnect()
        end

        watchers = {}
    end

    -- While the skin is on, a held tool is moved from the real avatar's grip
    -- point onto the model's palm; this puts it back.
    local function restoreGrips()
        for weld, original in pairs(gripOriginal) do
            pcall(function()
                weld.C0 = original
            end)
        end

        gripOriginal = {}
    end

    local function restoreOriginal()
        for item, value in pairs(hidden) do
            pcall(function()
                item.Transparency = value
            end)
        end

        hidden = {}
        restoreGrips()
    end

    local function removeSkin()
        clearWatchers()
        removeViewArms()
        restoreOriginal()
        fit = nil
        skinChar = nil

        if skinFolder then
            pcall(function()
                skinFolder:Destroy()
            end)

            skinFolder = nil
        end
    end

    local BODY = {
        Head = true, UpperTorso = true, LowerTorso = true, Torso = true,
        LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
        RightUpperArm = true, RightLowerArm = true, RightHand = true,
        LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true,
        RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
        ["Left Arm"] = true, ["Right Arm"] = true,
        ["Left Leg"] = true, ["Right Leg"] = true,
    }

    local function inAccessory(item)
        return item:FindFirstAncestorOfClass("Accessory") ~= nil
            or item:FindFirstAncestorOfClass("Hat") ~= nil
    end

    -- The avatar itself: its body parts, accessories and the decals on them.
    -- Weapons, tools and any other model the game attaches to the character
    -- are NOT avatar, they must stay visible.
    local function isAvatar(item)
        local char = skinChar

        if not char then
            return false
        end

        if item:IsA("BasePart") then
            if item.Parent == char then
                return BODY[item.Name] == true
            end

            return inAccessory(item)
        end

        if item:IsA("Decal") or item:IsA("Texture") then
            local parent = item.Parent

            return parent ~= nil
                and ((parent.Parent == char and BODY[parent.Name] == true)
                    or inAccessory(parent))
        end

        return false
    end

    -- Makes one piece of the real avatar invisible and keeps it that way.
    local function hide(item)
        if skinFolder and item:IsDescendantOf(skinFolder) then
            return
        end

        if not isAvatar(item) then
            return
        end

        if hidden[item] == nil then
            hidden[item] = item.Transparency

            -- games bring the real avatar back (new round, respawn scripts):
            -- put it away again the moment that happens
            watchers[#watchers + 1] = item
                :GetPropertyChangedSignal("Transparency")
                :Connect(function()
                    if hidden[item] ~= nil and item.Transparency ~= 1 then
                        item.Transparency = 1
                    end
                end)
        end

        item.Transparency = 1
    end

    -- Whatever the character holds (a Tool through RightGrip, or a weapon
    -- model the game welds to the hand) sits at the real avatar's grip point.
    -- It is moved onto the palm of the model, so the weapon is in her hand.
    local function isHeldJoint(joint, char)
        if not fit or not joint:IsA("JointInstance")
            or joint.Part0 ~= fit.gripPart then
            return false
        end

        local other = joint.Part1

        if not other or (skinFolder and other:IsDescendantOf(skinFolder)) then
            return false
        end

        if other.Parent == char and BODY[other.Name] then
            return false
        end

        return not inAccessory(other)
    end

    local function adjustHeld(joint)
        gripOriginal[joint] = joint.C0

        local shift = fit.gripRest:VectorToObjectSpace(fit.palm - fit.ref)

        joint.C0 = CFrame.new(shift) * joint.C0
    end

    local function scanHeld(char)
        if not fit then
            return
        end

        for _, item in ipairs(char:GetDescendants()) do
            if gripOriginal[item] == nil and isHeldJoint(item, char) then
                adjustHeld(item)
            end
        end
    end

    -- Position of the joint that carries `part`, in the root part's space.
    local function jointPosition(char, rest, part)
        for _, item in ipairs(char:GetDescendants()) do
            if item:IsA("Motor6D") and item.Part1 == part
                and item.Part0 and rest[item.Part0] then
                return (rest[item.Part0] * item.C0).Position
            end
        end

        return nil
    end

    -- Shoulder, elbow, wrist and hand end of this avatar's arm (rest pose).
    local function avatarArm(char, rest, r6, side, model)
        if r6 then
            local arm = char:FindFirstChild(side .. " Arm")
            local shoulder = arm and rest[arm] and jointPosition(char, rest, arm)

            if not shoulder then
                return nil
            end

            local tip = rest[arm].Position - Vector3.new(0, arm.Size.Y / 2, 0)
            local total = model.S[2] - model.End[2]

            return {
                S = shoulder,
                E = shoulder:Lerp(tip, (model.S[2] - model.E[2]) / total),
                W = shoulder:Lerp(tip, (model.S[2] - model.W[2]) / total),
                End = tip,
            }
        end

        local upper = char:FindFirstChild(side .. "UpperArm")
        local lower = char:FindFirstChild(side .. "LowerArm")
        local hand = char:FindFirstChild(side .. "Hand")

        if not (upper and lower and hand and rest[hand]) then
            return nil
        end

        local shoulder = jointPosition(char, rest, upper)
        local elbow = jointPosition(char, rest, lower)
        local wrist = jointPosition(char, rest, hand)

        if not (shoulder and elbow and wrist) then
            return nil
        end

        return {
            S = shoulder, E = elbow, W = wrist,
            End = rest[hand].Position - Vector3.new(0, hand.Size.Y / 2, 0),
        }
    end

    -- which two joints of the arm a piece spans
    local ARM_SEGMENT = {
        UpperArm = { "S", "E" },
        LowerArm = { "E", "W" },
        Hand = { "W", "End" },
    }

    local function sideOf(group)
        if group:sub(1, 4) == "Left" then
            return "Left", group:sub(5)
        end

        if group:sub(1, 5) == "Right" then
            return "Right", group:sub(6)
        end

        return nil, group
    end

    local function buildSkin(char, hum, root)
        local description = assets
        local rest = restPose(char, root)
        local r6 = hum.RigType == Enum.HumanoidRigType.R6

        -- standing height of this avatar -> scale of the model
        local feet = r6 and { "Left Leg", "Right Leg" }
            or { "LeftFoot", "RightFoot" }

        local bottom = math.huge

        for _, name in ipairs(feet) do
            local part = char:FindFirstChild(name)

            if part and rest[part] then
                bottom = math.min(
                    bottom,
                    rest[part].Position.Y - part.Size.Y / 2
                )
            end
        end

        local head = char:FindFirstChild("Head")

        if bottom == math.huge or not head or not rest[head] then
            error("could not read the avatar's body parts", 0)
        end

        local top = rest[head].Position.Y + head.Size.Y / 2
        local scale = (top - bottom) / description.ref_height

        -- the arms are fitted joint by joint to this avatar's arms, so the
        -- hand ends up where the avatar's hand (and its weapon) is
        local arms = {}

        for _, side in ipairs({ "Left", "Right" }) do
            arms[side] = avatarArm(
                char, rest, r6, side, description.arms[side]
            )
        end

        removeSkin()

        skinFolder = Instance.new("Folder")
        skinFolder.Name = "ShitaroSkin"
        skinFolder.Parent = char
        skinChar = char

        local palm, palmPart

        for _, piece in ipairs(description.pieces) do
            local part = char:FindFirstChild(
                r6 and R6_PART[piece.group] or piece.group
            )

            if part and rest[part] then
                -- y scale and y / z shift of this piece (x stays: the model
                -- keeps its own width, arms swing around an x-parallel axis)
                local sy, ty, tz = scale, bottom, 0
                local side, kind = sideOf(piece.group)
                local segment = ARM_SEGMENT[kind]
                local avatar = side and arms[side]
                local model = side and description.arms[side]

                if segment and avatar and model then
                    local from, to = model[segment[1]], model[segment[2]]
                    local a, b = avatar[segment[1]], avatar[segment[2]]
                    local length = math.abs(to[2] - from[2])

                    if length > 1e-4 then
                        sy = math.clamp(
                            math.abs(b.Y - a.Y) / length,
                            scale * 0.6,
                            scale * 1.6
                        )
                    end

                    ty = a.Y - sy * from[2]
                    tz = a.Z - scale * from[3]
                end

                local offset = CFrame.new(0, ty, tz)

                local meshFile = state.flip and flippedMeshPath(piece.mesh)
                    or (CACHE_DIR .. "/" .. piece.mesh)

                local carrier = Instance.new("Part")
                carrier.Name = "Skin_" .. piece.group
                carrier.Size = Vector3.new(2, 2, 2)
                carrier.Transparency = 0
                carrier.Anchored = false
                carrier.CanCollide = false
                carrier.CanTouch = false
                carrier.CanQuery = false
                carrier.Massless = true
                carrier.Material = piece.neon and Enum.Material.Neon
                    or Enum.Material.SmoothPlastic

                if piece.neon then
                    carrier.Color = HALO_COLOR
                end

                carrier.CFrame = root.CFrame * offset

                local mesh = Instance.new("SpecialMesh")
                mesh.MeshType = Enum.MeshType.FileMesh
                mesh.MeshId = assetUrl(meshFile)
                mesh.TextureId = assetUrl(CACHE_DIR .. "/" .. piece.texture)
                mesh.Scale = Vector3.new(scale, sy, scale)
                mesh.Parent = carrier

                local weld = Instance.new("Weld")
                weld.Part0 = part
                weld.Part1 = carrier
                weld.C0 = rest[part]:Inverse() * offset
                weld.C1 = CFrame.new()
                weld.Parent = carrier

                carrier.Parent = skinFolder

                -- where the model's right palm is (for held tools)
                if piece.group == "RightHand" and model then
                    palmPart = part
                    palm = Vector3.new(
                        scale * model.Palm[1],
                        sy * model.Palm[2] + ty,
                        scale * model.Palm[3] + tz
                    )
                end
            end
        end

        if palm and palmPart then
            -- where the real avatar holds things (its grip attachment)
            local attachment = palmPart:FindFirstChild("RightGripAttachment")

            fit = {
                gripPart = palmPart,
                gripRest = rest[palmPart],
                palm = palm,
                ref = attachment and (rest[palmPart] * attachment.CFrame).Position
                    or (rest[palmPart].Position
                        - Vector3.new(0, palmPart.Size.Y / 2, 0)),
            }
        end

        -- hide the real avatar now and whatever it loads later (hats, face)
        for _, item in ipairs(char:GetDescendants()) do
            hide(item)
        end

        watchers[#watchers + 1] = char.DescendantAdded:Connect(function(item)
            task.defer(hide, item)
        end)

        scanHeld(char)
    end

    -- Actions --------------------------------------------------------------------

    local function waitForAppearance(char)
        for _ = 1, 32 do
            if player:HasAppearanceLoaded() and char.Parent then
                return
            end

            task.wait(0.25)
        end
    end

    local function failure(err)
        local message = tostring(err)

        if message == "unsupported" then
            setStatus("skins.s.unsupported")
        else
            setStatus("skins.s.fail", message)
        end

        warn("[shitaro/skins] " .. message)
    end

    local function apply()
        if state.busy then
            return
        end

        state.busy = true
        paintCard()
        setStatus("skins.s.loading")

        task.spawn(function()
            local ok, err = pcall(function()
                prepare()

                local char, hum, root = liveCharacter()

                if not char then
                    error("nochar", 0)
                end

                buildSkin(char, hum, root)
            end)

            state.busy = false

            if ok then
                state.enabled = true
                setStatus("skins.s.applied")
            elseif tostring(err) == "nochar" then
                setStatus("skins.s.nochar")
            else
                state.enabled = false
                removeSkin()
                failure(err)
            end

            paintCard()
        end)
    end

    -- Builds the skin again for the current character (respawn, new round,
    -- or the game replaced body parts and the skin lost its welds).
    local function rebuild(delay)
        if state.busy or not state.enabled then
            return
        end

        state.busy = true
        lastRebuild = os.clock()
        paintCard()

        task.spawn(function()
            if delay and delay > 0 then
                task.wait(delay)
            end

            local char = player.Character

            if char then
                waitForAppearance(char)
            end

            local ok, err = pcall(function()
                local live, hum, root = liveCharacter()

                if live then
                    buildSkin(live, hum, root)
                end
            end)

            state.busy = false

            if not ok then
                failure(err)
            end

            paintCard()
        end)
    end

    local function reset()
        state.enabled = false
        removeSkin()
        setStatus("skins.s.reset")
        paintCard()
    end

    connect(modelCard.Activated, function()
        if not state.enabled then
            apply()
        end
    end)

    connect(resetButton.Activated, reset)

    connect(flipHit.Activated, function()
        state.flip = not state.flip
        paintFlip()

        if state.enabled and not state.busy then
            apply()
        end
    end)

    -- a new character (respawn, next round): build the skin for it
    connect(player.CharacterAdded, function(char)
        removeSkin()

        if not state.enabled then
            return
        end

        task.spawn(function()
            char:WaitForChild("Humanoid", 10)
            char:WaitForChild("HumanoidRootPart", 10)
            rebuild(0)
        end)
    end)

    local function longest(size)
        return math.max(size.X, size.Y, size.Z)
    end

    -- Puts the model's upper arm / forearm / hand on a view model arm part.
    -- The part's longest side is the arm; its end nearer to the camera is the
    -- shoulder. The model's arm is scaled to that length and laid along it,
    -- its front turned to the camera's up direction.
    local function buildViewArm(side, group, cam)
        local ref

        for _, part in ipairs(group) do
            if not ref or longest(part.Size) > longest(ref.Size) then
                ref = part
            end
        end

        local model = assets.arms[side]
        local size = ref.Size
        local axis, length

        if size.X >= size.Y and size.X >= size.Z then
            axis, length = Vector3.new(1, 0, 0), size.X
        elseif size.Y >= size.Z then
            axis, length = Vector3.new(0, 1, 0), size.Y
        else
            axis, length = Vector3.new(0, 0, 1), size.Z
        end

        local camCF = cam.CFrame
        local endA = ref.CFrame:PointToWorldSpace(axis * (length / 2))
        local endB = ref.CFrame:PointToWorldSpace(axis * (-length / 2))
        local shoulder, handDir

        if (endA - camCF.Position).Magnitude < (endB - camCF.Position).Magnitude then
            shoulder, handDir = axis * (length / 2), axis * -1
        else
            shoulder, handDir = axis * (-length / 2), axis
        end

        -- which way the front of the arm faces: towards the camera's up
        local up = ref.CFrame:VectorToObjectSpace(camCF.UpVector)
        up = up - handDir * up:Dot(handDir)

        if up.Magnitude < 0.2 then
            up = ref.CFrame:VectorToObjectSpace(camCF.LookVector)
            up = up - handDir * up:Dot(handDir)
        end

        if up.Magnitude < 0.2 then
            return nil
        end

        local front = up.Unit

        local from = Vector3.new(model.S[1], model.S[2], model.S[3])
        local tip = Vector3.new(model.End[1], model.End[2], model.End[3])
        local modelUp = (from - tip).Unit
        local modelBack = Vector3.new(0, 0, 1)
        modelBack = (modelBack - modelUp * modelBack:Dot(modelUp)).Unit

        local targetUp = handDir * -1
        local targetBack = front * -1
        local zero = Vector3.new(0, 0, 0)

        local rotation = CFrame.fromMatrix(
            zero, targetUp:Cross(targetBack), targetUp, targetBack
        ) * CFrame.fromMatrix(
            zero, modelUp:Cross(modelBack), modelUp, modelBack
        ):Inverse()

        local scale = length / (from - tip).Magnitude
        local offset = CFrame.new(shoulder) * rotation * CFrame.new(from * -scale)

        local entry = { part = ref, carriers = {}, hidden = {} }

        for _, piece in ipairs(assets.pieces) do
            local pieceSide, kind = sideOf(piece.group)

            if pieceSide == side and ARM_SEGMENT[kind] then
                local meshFile = state.flip and flippedMeshPath(piece.mesh)
                    or (CACHE_DIR .. "/" .. piece.mesh)

                local carrier = Instance.new("Part")
                carrier.Name = "ShitaroVM_" .. piece.group
                carrier.Size = Vector3.new(1, 1, 1)
                carrier.Anchored = false
                carrier.CanCollide = false
                carrier.CanTouch = false
                carrier.CanQuery = false
                carrier.Massless = true
                carrier.Material = Enum.Material.SmoothPlastic
                carrier.CFrame = ref.CFrame * offset

                local mesh = Instance.new("SpecialMesh")
                mesh.MeshType = Enum.MeshType.FileMesh
                mesh.MeshId = assetUrl(meshFile)
                mesh.TextureId = assetUrl(CACHE_DIR .. "/" .. piece.texture)
                mesh.Scale = Vector3.new(scale, scale, scale)
                mesh.Parent = carrier

                local weld = Instance.new("Weld")
                weld.Part0 = ref
                weld.Part1 = carrier
                weld.C0 = offset
                weld.C1 = CFrame.new()
                weld.Parent = carrier

                carrier.Parent = ref.Parent
                entry.carriers[#entry.carriers + 1] = carrier
            end
        end

        return entry
    end

    -- Called by the watchdog: keeps the model's hands on whatever arms the
    -- game's view model has right now (they are rebuilt on every weapon swap).
    function updateViewArms()
        if not VM or not assets or not assets.arms then
            return
        end

        local cam = Workspace.CurrentCamera

        if not cam then
            return
        end

        local arms = VM.arms(VM.parts(cam, os.clock()), cam)

        for _, side in ipairs({ "Left", "Right" }) do
            local group = arms[side]
            local entry = viewArms[side]

            if #group == 0 then
                if entry then
                    dropViewArm(entry)
                    viewArms[side] = nil
                end
            else
                local best

                for _, part in ipairs(group) do
                    if not best or longest(part.Size) > longest(best.Size) then
                        best = part
                    end
                end

                local broken = not entry or entry.part ~= best or not best.Parent

                if entry and not broken then
                    for _, carrier in ipairs(entry.carriers) do
                        if not carrier.Parent then
                            broken = true
                        end
                    end
                end

                if broken then
                    if entry then
                        dropViewArm(entry)
                        viewArms[side] = nil
                    end

                    viewArms[side] = buildViewArm(side, group, cam)
                    entry = viewArms[side]
                end

                if entry then
                    for _, part in ipairs(group) do
                        if entry.hidden[part] == nil then
                            entry.hidden[part] = part.Transparency
                        end

                        part.Transparency = 1
                    end
                end
            end
        end
    end

    local function skinHealthy(char)
        if not skinFolder or skinFolder.Parent ~= char or skinChar ~= char then
            return false
        end

        for _, carrier in ipairs(skinFolder:GetChildren()) do
            local weld = carrier:FindFirstChildOfClass("Weld")

            if not weld or not weld.Part0
                or not weld.Part0:IsDescendantOf(char) then
                return false
            end
        end

        return true
    end

    -- Watchdog (4 times a second while the skin is on): rebuilds the skin if
    -- the game replaced the character or its body parts, keeps the real
    -- avatar hidden and puts a newly equipped tool into the model's hand.
    local watchTime = 0

    connect(RunService.Heartbeat, function(dt)
        watchTime = watchTime + dt

        if watchTime < 0.25 or not state.enabled or state.busy then
            return
        end

        watchTime = 0

        local char = liveCharacter()

        if not char then
            return
        end

        if not skinHealthy(char) then
            if os.clock() - lastRebuild > 1.5 then
                rebuild(0.1)
            end

            return
        end

        for item in pairs(hidden) do
            if item.Parent and item.Transparency ~= 1 then
                item.Transparency = 1
            end
        end

        for _, item in ipairs(char:GetDescendants()) do
            hide(item)
        end

        scanHeld(char)
        pcall(updateViewArms)
    end)

    -- the view model's arms stay invisible whatever the game does to them
    connect(RunService.RenderStepped, function()
        for _, entry in pairs(viewArms) do
            for part in pairs(entry.hidden) do
                if part.Parent and part.Transparency ~= 1 then
                    part.Transparency = 1
                end
            end
        end
    end)

    connect(diagButton.Activated, function()
        local ok, text = pcall(function()
            if not VM then
                return "core/viewmodel.lua could not be loaded"
            end

            return VM.report(player, Workspace.CurrentCamera)
        end)

        local report = ok and text or ("report failed: " .. tostring(text))

        if type(setclipboard) == "function"
            and pcall(setclipboard, report) then
            setStatus("skins.s.copied")
        else
            print(report)
            setStatus("skins.s.printed")
        end
    end)

    -- Thumbnail: download the pack the first time the tab is opened ----------------

    local thumbRequested = false

    local function loadThumbnail()
        if thumbRequested then
            return
        end

        thumbRequested = true

        task.spawn(function()
            local ok, err = pcall(function()
                prepare()
                thumb.Image = assetUrl(CACHE_DIR .. "/thumb.png")
            end)

            if ok then
                if not state.enabled then
                    setStatus("skins.s.ready")
                end
            else
                thumbRequested = false
                failure(err)
            end
        end)
    end

    connect(tabs[5].page:GetPropertyChangedSignal("Visible"), function()
        if tabs[5].page.Visible then
            loadThumbnail()
        end
    end)

    if tabs[5].page.Visible then
        loadThumbnail()
    end

    -- not registered through connect(): that list is disconnected first
    gui.Destroying:Connect(function()
        state.enabled = false
        pcall(removeSkin)
    end)

    -- Independent held-item skin; does not alter the player model card.
    local itemOk,itemErr=pcall(function()
        Loader.module("modules/item_skin.lua")(ctx,skinScroll)
    end)
    if not itemOk then warn("[shitaro/item-skin] "..tostring(itemErr)) end

    -- the card is taller than a row panel: tell the layout
    holder.Size = UDim2.fromOffset(240, 22 + 300)
    layoutPreview()
end, function(err)
    warn("[shitaro/skins] " .. tostring(err) .. "\n" .. debug.traceback())
end)
end
