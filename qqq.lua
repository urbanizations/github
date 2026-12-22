-- ╔═════════════════════════════════════════════════════════════════╗
-- ║   VALENCIA // NOCTURNE HUD v2.6                                 ║
-- ║   visuals tab · stretched res · morph · flats config · wallhop  ║
-- ╚═════════════════════════════════════════════════════════════════╝
if not game:IsLoaded() then
    pcall(function() game.Loaded:Wait() end)
end

if _G.ValenciaLibLoaded then
    if _G.ValenciaNotify then _G.ValenciaNotify("VALENCIA", "Already active.", 2, true) end
    return
end
_G.ValenciaLibLoaded = true

local Players           = game:GetService("Players")
local Workspace         = game:GetService("Workspace")
local TweenService      = game:GetService("TweenService")
local HttpService       = game:GetService("HttpService")
local CoreGui           = game:GetService("CoreGui")
local UserInputService  = game:GetService("UserInputService")
local RunService        = game:GetService("RunService")
local SoundService      = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Stats             = game:GetService("Stats")

local LocalPlayer       = Players.LocalPlayer
local firetouch         = firetouchinterest or (syn and syn.firetouchinterest) or (http and http.firetouchinterest)

-- ╔═════════════════════════════════════════════════════════════════╗
-- ║   FFLAGS                                                        ║
-- ╚═════════════════════════════════════════════════════════════════╝
local FPS_FFLAGS = {
    DFIntTaskSchedulerTargetFps                = "1000000",
    FFlagDisablePostFx                         = "true",
    DFFlagDisablePostFx                        = "true",
    FFlagDisableSunRays                        = "true",
    FIntRenderShadowIntensity                  = "0",
    DFIntRenderShadowIntensity                 = "0",
    DFIntCullFactorPixelThresholdShadowMapHigh = "25000",
    DFIntCullFactorPixelThresholdShadowMapLow  = "30000",
    FFlagRemoveOldParticles                    = "true",
}
local function getFflagSetter()
    local setter
    pcall(function()
        if type(setfflag) == "function" then setter = setfflag
        elseif getgenv and type(getgenv().setfflag) == "function" then setter = getgenv().setfflag
        elseif type(FFlagManager) == "table" and FFlagManager.Set then setter = FFlagManager.Set end
    end)
    return setter
end
local function ApplyFFlags()
    local setter = getFflagSetter()
    local count = 0
    if setter then for f, v in pairs(FPS_FFLAGS) do if pcall(setter, f, v) then count += 1 end end end
    pcall(function()
        if writefile then
            local parts = {}
            for k, v in pairs(FPS_FFLAGS) do table.insert(parts, string.format('    "%s": "%s"', k, v)) end
            writefile("FPS_FFlags.json", "{\n" .. table.concat(parts, ",\n") .. "\n}\n")
        end
    end)
    return count, (setter ~= nil)
end
local fflagCount, fflagLive = ApplyFFlags()

local function getFpsCapFn()
    local fn
    pcall(function()
        if type(setfpscap) == "function" then fn = setfpscap
        elseif getgenv and type(getgenv().setfpscap) == "function" then fn = getgenv().setfpscap
        end
    end)
    return fn
end
local function ApplyFpsCap(unlocked)
    local fn = getFpsCapFn()
    local capVal = unlocked and 0 or 60
    local okCap = false
    if fn then
        okCap = pcall(fn, capVal)
    end
    local setter = getFflagSetter()
    if setter then
        pcall(setter, "DFIntTaskSchedulerTargetFps", unlocked and "1000000" or "60")
    end
    return okCap
end

local guiParent = CoreGui
local ok = pcall(function()
    if gethui then guiParent = gethui() elseif cloneref then guiParent = cloneref(CoreGui) end
end)
if not ok or not guiParent then pcall(function() guiParent = LocalPlayer:WaitForChild("PlayerGui", 5) end) end

local ValenciaLib = {}

-- ╔═════════════════════════════════════════════════════════════════╗
-- ║                  NOCTURNE PALETTE & TOKENS                      ║
-- ╚═════════════════════════════════════════════════════════════════╝
local P = {
    void     = Color3.fromRGB(8, 8, 11),
    panel    = Color3.fromRGB(13, 13, 17),
    elevated = Color3.fromRGB(19, 19, 25),
    hover    = Color3.fromRGB(27, 27, 35),
    rule     = Color3.fromRGB(36, 36, 46),
    ruleHi   = Color3.fromRGB(68, 68, 84),
    ink      = Color3.fromRGB(244, 243, 248),
    inkDim   = Color3.fromRGB(142, 141, 154),
    inkMute  = Color3.fromRGB(86, 85, 98),
    crimson  = Color3.fromRGB(244, 72, 106),
    crimsonD = Color3.fromRGB(54, 16, 26),
    ice      = Color3.fromRGB(110, 206, 255),
    emerald  = Color3.fromRGB(82, 224, 146),
}

local FONT_DISPLAY = Enum.Font.GothamBlack
local FONT_UI      = Enum.Font.GothamMedium
local FONT_BOLD    = Enum.Font.GothamBold
local FONT_CODE    = Enum.Font.Code

local TW_SNAP  = TweenInfo.new(0.14, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local TW_ENTER = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local TW_EXIT  = TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.In)

local streamProofActive = false
local guiIsOpen = true
local clearAllToasts = function() end

local function corner(inst, px)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, px)
    c.Parent = inst
    return c
end

local function hairline(inst, color, thickness, trans)
    local s = Instance.new("UIStroke")
    s.Color = color or P.rule
    s.Thickness = thickness or 1
    s.Transparency = trans or 0
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = inst
    return s
end

local function tapAudio(pitch, vol)
    if streamProofActive or not guiIsOpen then return end
    pcall(function()
        local snd = Instance.new("Sound")
        snd.SoundId = "rbxassetid://9114220037"
        snd.PlaybackSpeed = pitch or 1.1
        snd.Volume = vol or 0.06
        snd.Parent = SoundService
        snd:Play()
        task.delay(0.8, function() snd:Destroy() end)
    end)
end

-- ╔═════════════════════════════════════════════════════════════════╗
-- ║                  FLOATING TOAST NOTIFICATIONS                   ║
-- ╚═════════════════════════════════════════════════════════════════╝
local notifGui = Instance.new("ScreenGui")
notifGui.Name = "Valencia_Toast_" .. HttpService:GenerateGUID(false):sub(1, 8)
notifGui.ResetOnSpawn = false
notifGui.DisplayOrder = 60
notifGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() notifGui.Parent = guiParent end)

local toastHolder = Instance.new("Frame")
toastHolder.Size = UDim2.new(0, 310, 1, -28)
toastHolder.Position = UDim2.new(1, -18, 0, 18)
toastHolder.AnchorPoint = Vector2.new(1, 0)
toastHolder.BackgroundTransparency = 1
toastHolder.Parent = notifGui

local toastList = Instance.new("UIListLayout")
toastList.SortOrder = Enum.SortOrder.LayoutOrder
toastList.Padding = UDim.new(0, 7)
toastList.HorizontalAlignment = Enum.HorizontalAlignment.Right
toastList.Parent = toastHolder

clearAllToasts = function()
    for _, child in ipairs(toastHolder:GetChildren()) do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end
end

function ValenciaLib:Notify(title, message, duration, force)
    if (streamProofActive or not guiIsOpen) and not force then return end
    duration = duration or 2.4
    tapAudio(1.25, 0.07)

    local card = Instance.new("Frame")
    card.Size = UDim2.new(0, 286, 0, 46)
    card.BackgroundColor3 = P.panel
    card.BackgroundTransparency = 1
    card.Position = UDim2.new(0, 28, 0, 0)
    card.BorderSizePixel = 0
    card.ClipsDescendants = true
    card.Parent = toastHolder
    corner(card, 10)
    hairline(card, P.ruleHi, 1, 0.15)

    local accentBar = Instance.new("Frame")
    accentBar.Size = UDim2.new(0, 3, 1, -14)
    accentBar.Position = UDim2.new(0, 10, 0, 7)
    accentBar.BackgroundColor3 = P.crimson
    accentBar.BorderSizePixel = 0
    accentBar.Parent = card
    corner(accentBar, 2)

    local tLbl = Instance.new("TextLabel")
    tLbl.Size = UDim2.new(1, -28, 0, 15)
    tLbl.Position = UDim2.new(0, 22, 0, 7)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = string.upper(tostring(title or "VALENCIA"))
    tLbl.TextColor3 = P.ink
    tLbl.Font = FONT_BOLD
    tLbl.TextSize = 10
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.Parent = card

    local mLbl = Instance.new("TextLabel")
    mLbl.Size = UDim2.new(1, -28, 0, 14)
    mLbl.Position = UDim2.new(0, 22, 0, 23)
    mLbl.BackgroundTransparency = 1
    mLbl.Text = tostring(message or "")
    mLbl.TextColor3 = P.inkDim
    mLbl.Font = FONT_UI
    mLbl.TextSize = 9
    mLbl.TextXAlignment = Enum.TextXAlignment.Left
    mLbl.Parent = card

    TweenService:Create(card, TW_SNAP, {Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 0.04}):Play()
    task.delay(duration, function()
        if card and card.Parent then
            local fade = TweenService:Create(card, TW_EXIT, {Position = UDim2.new(0, 28, 0, 0), BackgroundTransparency = 1})
            fade:Play()
            fade.Completed:Connect(function()
                if card and card.Parent then card:Destroy() end
            end)
        end
    end)
end
_G.ValenciaNotify = function(t, m, d, f) ValenciaLib:Notify(t, m, d, f) end

-- ╔═════════════════════════════════════════════════════════════════╗
-- ║                  MODULE CONTROLS (NOCTURNE)                     ║
-- ╚═════════════════════════════════════════════════════════════════╝
local PageClass = {}
PageClass.__index = PageClass

local function nextSeq(page)
    page.Seq = (page.Seq or 0) + 1
    return page.Seq
end

local function syncScroll(page)
    if page and page.Scroll and page.Layout then
        page.Scroll.CanvasSize = UDim2.new(0, 0, 0, page.Layout.AbsoluteContentSize.Y + 14)
    end
end

local function makeSlot(page, height)
    local slot = Instance.new("Frame")
    slot.Size = UDim2.new(1, 0, 0, height)
    slot.BackgroundColor3 = P.elevated
    slot.BackgroundTransparency = 0.15
    slot.BorderSizePixel = 0
    slot.LayoutOrder = nextSeq(page)
    slot.ZIndex = 5
    slot.Parent = page.Scroll
    corner(slot, 9)
    local st = hairline(slot, P.rule, 1, 0.25)
    syncScroll(page)
    return slot, st
end

function PageClass:AddSection(label)
    local wrap = Instance.new("Frame")
    wrap.Size = UDim2.new(1, 0, 0, 22)
    wrap.BackgroundTransparency = 1
    wrap.LayoutOrder = nextSeq(self)
    wrap.ZIndex = 5
    wrap.Parent = self.Scroll

    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.new(0, 150, 1, 0)
    txt.Position = UDim2.new(0, 2, 0, 2)
    txt.BackgroundTransparency = 1
    txt.Text = string.upper(tostring(label))
    txt.TextColor3 = P.crimson
    txt.Font = FONT_BOLD
    txt.TextSize = 9
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.ZIndex = 5
    txt.Parent = wrap

    local ruleLine = Instance.new("Frame")
    ruleLine.Size = UDim2.new(1, -110, 0, 1)
    ruleLine.Position = UDim2.new(0, 110, 0.5, 1)
    ruleLine.BackgroundColor3 = P.rule
    ruleLine.BackgroundTransparency = 0.35
    ruleLine.BorderSizePixel = 0
    ruleLine.ZIndex = 5
    ruleLine.Parent = wrap

    syncScroll(self)
end

function PageClass:AddButton(text, callback)
    callback = callback or function() end
    local slot, st = makeSlot(self, 34)

    local hit = Instance.new("TextButton")
    hit.Size = UDim2.new(1, 0, 1, 0)
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.Active = true
    hit.ZIndex = 8
    hit.Parent = slot

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -46, 1, 0)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = P.ink
    lbl.Font = FONT_UI
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 6
    lbl.Parent = slot

    local chip = Instance.new("Frame")
    chip.Size = UDim2.new(0, 20, 0, 20)
    chip.Position = UDim2.new(1, -30, 0.5, -10)
    chip.BackgroundColor3 = P.panel
    chip.BorderSizePixel = 0
    chip.ZIndex = 6
    chip.Parent = slot
    corner(chip, 6)
    hairline(chip, P.rule, 1, 0.2)

    local arrow = Instance.new("TextLabel")
    arrow.Size = UDim2.new(1, 0, 1, 0)
    arrow.BackgroundTransparency = 1
    arrow.Text = "↗"
    arrow.TextColor3 = P.inkDim
    arrow.Font = FONT_BOLD
    arrow.TextSize = 11
    arrow.ZIndex = 7
    arrow.Parent = chip

    hit.MouseEnter:Connect(function()
        tapAudio(1.6, 0.03)
        TweenService:Create(slot, TW_SNAP, {BackgroundColor3 = P.hover, BackgroundTransparency = 0}):Play()
        TweenService:Create(st, TW_SNAP, {Color = P.ruleHi}):Play()
        TweenService:Create(chip, TW_SNAP, {BackgroundColor3 = P.crimsonD}):Play()
        TweenService:Create(arrow, TW_SNAP, {TextColor3 = P.crimson}):Play()
    end)
    hit.MouseLeave:Connect(function()
        TweenService:Create(slot, TW_SNAP, {BackgroundColor3 = P.elevated, BackgroundTransparency = 0.15}):Play()
        TweenService:Create(st, TW_SNAP, {Color = P.rule}):Play()
        TweenService:Create(chip, TW_SNAP, {BackgroundColor3 = P.panel}):Play()
        TweenService:Create(arrow, TW_SNAP, {TextColor3 = P.inkDim}):Play()
    end)
    hit.Activated:Connect(function()
        tapAudio(0.95, 0.07)
        callback()
    end)
end

function PageClass:AddInput(text, placeholder, default, onSubmit)
    onSubmit = onSubmit or function() end
    local slot, st = makeSlot(self, 34)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.42, -14, 1, 0)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = P.ink
    lbl.Font = FONT_UI
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 6
    lbl.Parent = slot

    local box = Instance.new("Frame")
    box.Size = UDim2.new(0.54, -10, 0, 22)
    box.Position = UDim2.new(0.46, 0, 0.5, -11)
    box.BackgroundColor3 = P.panel
    box.BorderSizePixel = 0
    box.ZIndex = 6
    box.Parent = slot
    corner(box, 6)
    local bStroke = hairline(box, P.rule, 1, 0.25)

    local input = Instance.new("TextBox")
    input.Size = UDim2.new(1, -12, 1, 0)
    input.Position = UDim2.new(0, 6, 0, 0)
    input.BackgroundTransparency = 1
    input.Text = tostring(default or "")
    input.PlaceholderText = tostring(placeholder or "username")
    input.PlaceholderColor3 = P.inkMute
    input.TextColor3 = P.crimson
    input.Font = FONT_CODE
    input.TextSize = 10
    input.TextXAlignment = Enum.TextXAlignment.Left
    input.ClearTextOnFocus = false
    input.ZIndex = 7
    input.Parent = box

    input.Focused:Connect(function()
        TweenService:Create(bStroke, TW_SNAP, {Color = P.crimson, Transparency = 0}):Play()
        TweenService:Create(st, TW_SNAP, {Color = P.ruleHi}):Play()
    end)
    input.FocusLost:Connect(function(enterPressed)
        TweenService:Create(bStroke, TW_SNAP, {Color = P.rule, Transparency = 0.25}):Play()
        TweenService:Create(st, TW_SNAP, {Color = P.rule}):Play()
        if enterPressed then
            onSubmit(input.Text)
        end
    end)

    return {
        Set = function(_, v) input.Text = tostring(v or "") end,
        Get = function() return input.Text end
    }
end

function PageClass:AddToggle(text, default, callback)
    callback = callback or function() end
    local active = not not default
    local slot, st = makeSlot(self, 34)

    local hit = Instance.new("TextButton")
    hit.Size = UDim2.new(1, 0, 1, 0)
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.Active = true
    hit.ZIndex = 8
    hit.Parent = slot

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -64, 1, 0)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = P.ink
    lbl.Font = FONT_UI
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 6
    lbl.Parent = slot

    local pill = Instance.new("Frame")
    pill.Size = UDim2.new(0, 36, 0, 18)
    pill.Position = UDim2.new(1, -48, 0.5, -9)
    pill.BackgroundColor3 = P.panel
    pill.BorderSizePixel = 0
    pill.ZIndex = 6
    pill.Parent = slot
    corner(pill, 9)
    local pStroke = hairline(pill, P.ruleHi, 1, 0.2)

    local thumb = Instance.new("Frame")
    thumb.Size = UDim2.new(0, 12, 0, 12)
    thumb.Position = UDim2.new(0, 3, 0.5, -6)
    thumb.BackgroundColor3 = P.inkDim
    thumb.BorderSizePixel = 0
    thumb.ZIndex = 7
    thumb.Parent = pill
    corner(thumb, 6)

    local function renderState()
        TweenService:Create(pill, TW_SNAP, {BackgroundColor3 = active and P.crimson or P.panel}):Play()
        TweenService:Create(pStroke, TW_SNAP, {Color = active and P.crimson or P.ruleHi}):Play()
        TweenService:Create(thumb, TW_SNAP, {
            Position = active and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6),
            BackgroundColor3 = active and P.ink or P.inkDim
        }):Play()
    end
    renderState()

    hit.MouseEnter:Connect(function()
        TweenService:Create(slot, TW_SNAP, {BackgroundColor3 = P.hover, BackgroundTransparency = 0}):Play()
        TweenService:Create(st, TW_SNAP, {Color = P.ruleHi}):Play()
    end)
    hit.MouseLeave:Connect(function()
        TweenService:Create(slot, TW_SNAP, {BackgroundColor3 = P.elevated, BackgroundTransparency = 0.15}):Play()
        TweenService:Create(st, TW_SNAP, {Color = P.rule}):Play()
    end)
    hit.Activated:Connect(function()
        active = not active
        tapAudio(active and 1.45 or 0.85, 0.06)
        renderState()
        callback(active)
    end)

    return {
        Set = function(_, v, silent)
            active = not not v
            renderState()
            if not silent then callback(active) end
        end,
        Get = function() return active end
    }
end

function PageClass:AddSlider(text, min, max, default, decimals, callback)
    callback = callback or function() end
    min = min or 0
    max = max or 100
    decimals = decimals or 0
    local factor = 10 ^ decimals
    local val = math.clamp(tonumber(default) or min, min, max)

    local slot, st = makeSlot(self, 44)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -84, 0, 16)
    lbl.Position = UDim2.new(0, 14, 0, 6)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = P.ink
    lbl.Font = FONT_UI
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 6
    lbl.Parent = slot

    local badge = Instance.new("Frame")
    badge.Size = UDim2.new(0, 56, 0, 18)
    badge.Position = UDim2.new(1, -68, 0, 5)
    badge.BackgroundColor3 = P.panel
    badge.BorderSizePixel = 0
    badge.ZIndex = 6
    badge.Parent = slot
    corner(badge, 5)
    hairline(badge, P.rule, 1, 0.25)

    local valLbl = Instance.new("TextLabel")
    valLbl.Size = UDim2.new(1, -8, 1, 0)
    valLbl.Position = UDim2.new(0, 4, 0, 0)
    valLbl.BackgroundTransparency = 1
    valLbl.Text = string.format("%." .. decimals .. "f", val)
    valLbl.TextColor3 = P.crimson
    valLbl.Font = FONT_CODE
    valLbl.TextSize = 10
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.ZIndex = 7
    valLbl.Parent = badge

    local rail = Instance.new("Frame")
    rail.Size = UDim2.new(1, -28, 0, 4)
    rail.Position = UDim2.new(0, 14, 0, 30)
    rail.BackgroundColor3 = P.panel
    rail.BorderSizePixel = 0
    rail.ZIndex = 6
    rail.Parent = slot
    corner(rail, 2)

    local initRatio = (val - min) / math.max(1e-4, max - min)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(initRatio, 0, 1, 0)
    fill.BackgroundColor3 = P.crimson
    fill.BorderSizePixel = 0
    fill.ZIndex = 7
    fill.Parent = rail
    corner(fill, 2)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 12, 0, 12)
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Position = UDim2.new(initRatio, 0, 0.5, 0)
    knob.BackgroundColor3 = P.ink
    knob.BorderSizePixel = 0
    knob.ZIndex = 8
    knob.Parent = rail
    corner(knob, 6)
    hairline(knob, P.crimson, 1.5, 0)

    local hit = Instance.new("TextButton")
    hit.Size = UDim2.new(1, 0, 0, 22)
    hit.Position = UDim2.new(0, 0, 0.5, -11)
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.Active = true
    hit.ZIndex = 9
    hit.Parent = rail

    local dragging = false
    local function setVal(raw, fire)
        val = math.clamp(math.floor((tonumber(raw) or min) * factor + 0.5) / factor, min, max)
        local ratio = (val - min) / math.max(1e-4, max - min)
        TweenService:Create(fill, TW_SNAP, {Size = UDim2.new(ratio, 0, 1, 0)}):Play()
        TweenService:Create(knob, TW_SNAP, {Position = UDim2.new(ratio, 0, 0.5, 0)}):Play()
        valLbl.Text = string.format("%." .. decimals .. "f", val)
        if fire then callback(val) end
    end
    local function fromPos(pos)
        local w = math.max(1, rail.AbsoluteSize.X)
        local alpha = math.clamp((pos.X - rail.AbsolutePosition.X) / w, 0, 1)
        setVal(min + (max - min) * alpha, true)
    end

    hit.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            TweenService:Create(st, TW_SNAP, {Color = P.crimson}):Play()
            fromPos(inp.Position)
        end
    end)
    UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            fromPos(inp.Position)
        end
    end)
    UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            if dragging then
                dragging = false
                TweenService:Create(st, TW_SNAP, {Color = P.rule}):Play()
            end
        end
    end)

    return {
        Set = function(_, nv, silent) setVal(nv, not silent) end,
        Get = function() return val end
    }
end

function PageClass:AddDropdown(text, options, default, callback)
    callback = callback or function() end
    options = options or {}
    local selected = default or options[1] or "-"
    local open = false

    local box = Instance.new("Frame")
    box.Size = UDim2.new(1, 0, 0, 34)
    box.BackgroundColor3 = P.elevated
    box.BackgroundTransparency = 0.15
    box.BorderSizePixel = 0
    box.ClipsDescendants = true
    box.LayoutOrder = nextSeq(self)
    box.ZIndex = 5
    box.Parent = self.Scroll
    corner(box, 9)
    local bStroke = hairline(box, P.rule, 1, 0.25)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -152, 0, 34)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = P.ink
    lbl.Font = FONT_UI
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 6
    lbl.Parent = box

    local curLbl = Instance.new("TextLabel")
    curLbl.Size = UDim2.new(0, 118, 0, 34)
    curLbl.Position = UDim2.new(1, -146, 0, 0)
    curLbl.BackgroundTransparency = 1
    curLbl.Text = tostring(selected)
    curLbl.TextColor3 = P.crimson
    curLbl.Font = FONT_CODE
    curLbl.TextSize = 10
    curLbl.TextXAlignment = Enum.TextXAlignment.Right
    curLbl.ZIndex = 6
    curLbl.Parent = box

    local caret = Instance.new("TextLabel")
    caret.Size = UDim2.new(0, 18, 0, 34)
    caret.Position = UDim2.new(1, -24, 0, 0)
    caret.BackgroundTransparency = 1
    caret.Text = "▾"
    caret.TextColor3 = P.inkDim
    caret.Font = FONT_BOLD
    caret.TextSize = 12
    caret.ZIndex = 6
    caret.Parent = box

    local drawer = Instance.new("ScrollingFrame")
    drawer.Size = UDim2.new(1, -16, 0, 0)
    drawer.Position = UDim2.new(0, 8, 0, 38)
    drawer.BackgroundTransparency = 1
    drawer.BorderSizePixel = 0
    drawer.ScrollingEnabled = true
    drawer.AutomaticCanvasSize = Enum.AutomaticSize.None
    drawer.CanvasSize = UDim2.new(0, 0, 0, 0)
    drawer.ScrollBarThickness = 2
    drawer.ScrollBarImageColor3 = P.crimson
    drawer.ZIndex = 6
    drawer.Parent = box

    local dLay = Instance.new("UIListLayout")
    dLay.SortOrder = Enum.SortOrder.LayoutOrder
    dLay.Padding = UDim.new(0, 4)
    dLay.Parent = drawer
    dLay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        drawer.CanvasSize = UDim2.new(0, 0, 0, dLay.AbsoluteContentSize.Y)
    end)

    local function pick(opt, silent)
        selected = opt
        curLbl.Text = tostring(opt)
        open = false
        if not silent then
            tapAudio(1.2, 0.07)
            callback(opt)
        end
        TweenService:Create(box, TW_SNAP, {Size = UDim2.new(1, 0, 0, 34)}):Play()
        TweenService:Create(drawer, TW_SNAP, {Size = UDim2.new(1, -16, 0, 0)}):Play()
        TweenService:Create(caret, TW_SNAP, {Rotation = 0, TextColor3 = P.inkDim}):Play()
        TweenService:Create(bStroke, TW_SNAP, {Color = P.rule}):Play()
        task.delay(0.15, function() syncScroll(self) end)
    end

    for idx, opt in ipairs(options) do
        local choice = Instance.new("TextButton")
        choice.Size = UDim2.new(1, 0, 0, 26)
        choice.BackgroundColor3 = P.panel
        choice.BorderSizePixel = 0
        choice.Text = tostring(opt)
        choice.TextColor3 = P.ink
        choice.Font = FONT_UI
        choice.TextSize = 10
        choice.AutoButtonColor = false
        choice.Active = true
        choice.LayoutOrder = idx
        choice.ZIndex = 8
        choice.Parent = drawer
        corner(choice, 6)
        hairline(choice, P.rule, 1, 0.25)

        choice.MouseEnter:Connect(function()
            tapAudio(1.8, 0.03)
            TweenService:Create(choice, TW_SNAP, {BackgroundColor3 = P.crimson, TextColor3 = P.void}):Play()
        end)
        choice.MouseLeave:Connect(function()
            TweenService:Create(choice, TW_SNAP, {BackgroundColor3 = P.panel, TextColor3 = P.ink}):Play()
        end)
        choice.Activated:Connect(function()
            pick(opt, false)
        end)
    end

    local trigger = Instance.new("TextButton")
    trigger.Size = UDim2.new(1, 0, 0, 34)
    trigger.BackgroundTransparency = 1
    trigger.Text = ""
    trigger.Active = true
    trigger.ZIndex = 7
    trigger.Parent = box
    trigger.Activated:Connect(function()
        open = not open
        tapAudio(1.05, 0.06)
        local hBox = open and math.min(156, dLay.AbsoluteContentSize.Y + 46) or 34
        local hList = open and math.min(112, dLay.AbsoluteContentSize.Y) or 0
        TweenService:Create(box, TW_SNAP, {Size = UDim2.new(1, 0, 0, hBox)}):Play()
        TweenService:Create(drawer, TW_SNAP, {Size = UDim2.new(1, -16, 0, hList)}):Play()
        TweenService:Create(caret, TW_SNAP, {Rotation = open and 180 or 0, TextColor3 = open and P.crimson or P.inkDim}):Play()
        TweenService:Create(bStroke, TW_SNAP, {Color = open and P.ruleHi or P.rule}):Play()
        task.delay(0.15, function() syncScroll(self) end)
    end)

    syncScroll(self)

    return {
        Set = function(_, o, silent) pick(o, silent) end,
        Get = function() return selected end
    }
end

function PageClass:AddTelemetry()
    local slot = makeSlot(self, 44)

    local tag = Instance.new("TextLabel")
    tag.Size = UDim2.new(1, -28, 0, 14)
    tag.Position = UDim2.new(0, 14, 0, 7)
    tag.BackgroundTransparency = 1
    tag.Text = "LIVE PERFORMANCE"
    tag.TextColor3 = P.inkMute
    tag.Font = FONT_BOLD
    tag.TextSize = 8
    tag.TextXAlignment = Enum.TextXAlignment.Left
    tag.ZIndex = 6
    tag.Parent = slot

    local readout = Instance.new("TextLabel")
    readout.Size = UDim2.new(1, -28, 0, 16)
    readout.Position = UDim2.new(0, 14, 0, 21)
    readout.BackgroundTransparency = 1
    readout.Text = "60 FPS  ·  0.0 MB"
    readout.TextColor3 = P.ink
    readout.Font = FONT_CODE
    readout.TextSize = 10
    readout.TextXAlignment = Enum.TextXAlignment.Left
    readout.ZIndex = 6
    readout.Parent = slot

    local last = 0
    RunService.RenderStepped:Connect(function(dt)
        if tick() - last > 0.5 then
            last = tick()
            local fps = math.floor(1 / math.max(1e-4, dt))
            local mem = math.floor(gcinfo()) / 1024
            readout.Text = string.format("%d FPS  ·  %.1f MB", fps, mem)
        end
    end)
end

-- ╔═════════════════════════════════════════════════════════════════╗
-- ║                  NOCTURNE WINDOW SHELL                          ║
-- ╚═════════════════════════════════════════════════════════════════╝
local HudClass = {}
HudClass.__index = HudClass

function HudClass:AddTab(name)
    local index = #self.Tabs + 1

    local navBtn = Instance.new("TextButton")
    navBtn.Size = UDim2.new(0, 92, 1, 0)
    navBtn.BackgroundColor3 = index == 1 and P.elevated or P.panel
    navBtn.BackgroundTransparency = index == 1 and 0 or 0.65
    navBtn.BorderSizePixel = 0
    navBtn.Text = ""
    navBtn.AutoButtonColor = false
    navBtn.Active = true
    navBtn.LayoutOrder = index
    navBtn.ZIndex = 6
    navBtn.Parent = self.NavStrip
    corner(navBtn, 8)
    local nStroke = hairline(navBtn, index == 1 and P.crimson or P.rule, 1, index == 1 and 0.25 or 0.5)

    local navLbl = Instance.new("TextLabel")
    navLbl.Size = UDim2.new(1, -8, 1, -3)
    navLbl.Position = UDim2.new(0, 4, 0, 0)
    navLbl.BackgroundTransparency = 1
    navLbl.Text = string.upper(name)
    navLbl.TextColor3 = index == 1 and P.ink or P.inkDim
    navLbl.Font = FONT_BOLD
    navLbl.TextSize = 9
    navLbl.ZIndex = 7
    navLbl.Parent = navBtn

    local underline = Instance.new("Frame")
    underline.Size = UDim2.new(index == 1 and 0.55 or 0, 0, 0, 2)
    underline.Position = UDim2.new(0.5, 0, 1, -3)
    underline.AnchorPoint = Vector2.new(0.5, 0.5)
    underline.BackgroundColor3 = P.crimson
    underline.BorderSizePixel = 0
    underline.ZIndex = 7
    underline.Parent = navBtn
    corner(underline, 1)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, 0, 1, 0)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollingEnabled = true
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.None
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.ScrollBarThickness = 2
    scroll.ScrollBarImageColor3 = P.crimson
    scroll.Visible = (index == 1)
    scroll.ZIndex = 5
    scroll.Parent = self.Body

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 6)
    layout.Parent = scroll
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 14)
    end)

    table.insert(self.Tabs, {
        Btn = navBtn,
        Stroke = nStroke,
        Lbl = navLbl,
        Bar = underline,
        Scroll = scroll,
    })

    navBtn.Activated:Connect(function()
        tapAudio(1.4, 0.06)
        for _, entry in ipairs(self.Tabs) do
            local sel = (entry.Btn == navBtn)
            entry.Scroll.Visible = sel
            TweenService:Create(entry.Btn, TW_SNAP, {
                BackgroundColor3 = sel and P.elevated or P.panel,
                BackgroundTransparency = sel and 0 or 0.65
            }):Play()
            TweenService:Create(entry.Stroke, TW_SNAP, {
                Color = sel and P.crimson or P.rule,
                Transparency = sel and 0.25 or 0.5
            }):Play()
            TweenService:Create(entry.Lbl, TW_SNAP, {TextColor3 = sel and P.ink or P.inkDim}):Play()
            TweenService:Create(entry.Bar, TW_SNAP, {Size = UDim2.new(sel and 0.55 or 0, 0, 0, 2)}):Play()
        end
    end)

    return setmetatable({Scroll = scroll, Layout = layout, Seq = 0}, PageClass)
end

function ValenciaLib:CreateWindow()
    local W, H = 564, 416

    local screen = Instance.new("ScreenGui")
    screen.Name = "Valencia_Nocturne_" .. HttpService:GenerateGUID(false):sub(1, 8)
    screen.ResetOnSpawn = false
    screen.DisplayOrder = 100
    screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function() screen.Parent = guiParent end)

    local recoverScreen = Instance.new("ScreenGui")
    recoverScreen.Name = "Valencia_Recover_" .. HttpService:GenerateGUID(false):sub(1, 8)
    recoverScreen.ResetOnSpawn = false
    recoverScreen.DisplayOrder = 1000
    recoverScreen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function() recoverScreen.Parent = guiParent end)

    local dockToggle = Instance.new("TextButton")
    dockToggle.Size = UDim2.new(0, 76, 0, 28)
    dockToggle.Position = UDim2.new(0, 14, 0, 14)
    dockToggle.BackgroundColor3 = P.panel
    dockToggle.BackgroundTransparency = 0.1
    dockToggle.BorderSizePixel = 0
    dockToggle.Text = ""
    dockToggle.AutoButtonColor = false
    dockToggle.Active = true
    dockToggle.ZIndex = 20
    dockToggle.Parent = screen
    corner(dockToggle, 6)
    local dockStroke = hairline(dockToggle, P.ruleHi, 1, 0.25)

    local dockDot = Instance.new("Frame")
    dockDot.Size = UDim2.new(0, 5, 0, 5)
    dockDot.Position = UDim2.new(0, 11, 0.5, -2.5)
    dockDot.BackgroundColor3 = P.crimson
    dockDot.BorderSizePixel = 0
    dockDot.ZIndex = 21
    dockDot.Parent = dockToggle
    corner(dockDot, 3)

    local dockWatermark = Instance.new("TextLabel")
    dockWatermark.Size = UDim2.new(1, -22, 1, 0)
    dockWatermark.Position = UDim2.new(0, 20, 0, 0)
    dockWatermark.BackgroundTransparency = 1
    dockWatermark.Text = "HIDE"
    dockWatermark.TextColor3 = P.inkDim
    dockWatermark.Font = FONT_CODE
    dockWatermark.TextSize = 9
    dockWatermark.TextXAlignment = Enum.TextXAlignment.Left
    dockWatermark.ZIndex = 21
    dockWatermark.Parent = dockToggle

    local mobileRecoverDot = Instance.new("TextButton")
    mobileRecoverDot.Size = UDim2.new(0, 7, 0, 7)
    mobileRecoverDot.Position = UDim2.new(1, -18, 0, 56)
    mobileRecoverDot.BackgroundColor3 = P.ice
    mobileRecoverDot.BackgroundTransparency = 0.4
    mobileRecoverDot.BorderSizePixel = 0
    mobileRecoverDot.Text = ""
    mobileRecoverDot.AutoButtonColor = false
    mobileRecoverDot.Active = true
    mobileRecoverDot.Visible = false
    mobileRecoverDot.ZIndex = 999
    mobileRecoverDot.Parent = recoverScreen
    corner(mobileRecoverDot, 4)

    local root = Instance.new("Frame")
    root.Size = UDim2.new(0, W, 0, H)
    root.Position = UDim2.new(0.5, 0, 0.5, 0)
    root.AnchorPoint = Vector2.new(0.5, 0.5)
    root.BackgroundTransparency = 1
    root.ZIndex = 2
    root.Parent = screen

    local scaleInst = Instance.new("UIScale")
    scaleInst.Parent = root

    local function fitScreen()
        local vp = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
        local sx = (vp.X - 24) / W
        local sy = (vp.Y - 24) / H
        scaleInst.Scale = math.clamp(math.min(sx, sy, 1), 0.55, 1)
    end
    fitScreen()
    if Workspace.CurrentCamera then
        Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitScreen)
    end

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 1, 0)
    frame.Position = UDim2.new(0.5, 0, 0.5, 0)
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.BackgroundColor3 = P.void
    frame.BorderSizePixel = 0
    frame.ClipsDescendants = true
    frame.Active = true
    frame.ZIndex = 3
    frame.Parent = root
    corner(frame, 14)
    local frameStroke = hairline(frame, P.ruleHi, 1, 0.2)

    local frameScale = Instance.new("UIScale")
    frameScale.Scale = 0.94
    frameScale.Parent = frame

    local mast = Instance.new("Frame")
    mast.Size = UDim2.new(1, 0, 0, 44)
    mast.BackgroundColor3 = P.panel
    mast.BorderSizePixel = 0
    mast.ZIndex = 4
    mast.Parent = frame

    local mastBottom = Instance.new("Frame")
    mastBottom.Size = UDim2.new(1, 0, 0, 1)
    mastBottom.Position = UDim2.new(0, 0, 1, -1)
    mastBottom.BackgroundColor3 = P.rule
    mastBottom.BackgroundTransparency = 0.35
    mastBottom.BorderSizePixel = 0
    mastBottom.ZIndex = 4
    mastBottom.Parent = mast

    local brandMark = Instance.new("TextLabel")
    brandMark.Size = UDim2.new(0, 26, 0, 26)
    brandMark.Position = UDim2.new(0, 14, 0.5, -13)
    brandMark.BackgroundColor3 = P.crimsonD
    brandMark.BorderSizePixel = 0
    brandMark.Text = "V"
    brandMark.TextColor3 = P.crimson
    brandMark.Font = FONT_DISPLAY
    brandMark.TextSize = 15
    brandMark.ZIndex = 5
    brandMark.Parent = mast
    corner(brandMark, 7)
    hairline(brandMark, P.crimson, 1, 0.4)

    local brandTitle = Instance.new("TextLabel")
    brandTitle.Size = UDim2.new(0, 110, 1, 0)
    brandTitle.Position = UDim2.new(0, 48, 0, 0)
    brandTitle.BackgroundTransparency = 1
    brandTitle.Text = "VALENCIA"
    brandTitle.TextColor3 = P.ink
    brandTitle.Font = FONT_DISPLAY
    brandTitle.TextSize = 13
    brandTitle.TextXAlignment = Enum.TextXAlignment.Left
    brandTitle.ZIndex = 5
    brandTitle.Parent = mast

    local subTag = Instance.new("TextLabel")
    subTag.Size = UDim2.new(0, 120, 1, 0)
    subTag.Position = UDim2.new(0, 126, 0, 0)
    subTag.BackgroundTransparency = 1
    subTag.Text = "/ NOCTURNE 2.6"
    subTag.TextColor3 = P.inkMute
    subTag.Font = FONT_CODE
    subTag.TextSize = 9
    subTag.TextXAlignment = Enum.TextXAlignment.Left
    subTag.ZIndex = 5
    subTag.Parent = mast

    local function topAction(symbol, xOffset, fn)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, 26, 0, 26)
        b.Position = UDim2.new(1, xOffset, 0.5, -13)
        b.BackgroundColor3 = P.elevated
        b.BorderSizePixel = 0
        b.Text = symbol
        b.TextColor3 = P.inkDim
        b.Font = FONT_BOLD
        b.TextSize = 12
        b.AutoButtonColor = false
        b.Active = true
        b.ZIndex = 9
        b.Parent = mast
        corner(b, 7)
        hairline(b, P.rule, 1, 0.25)
        b.MouseEnter:Connect(function()
            TweenService:Create(b, TW_SNAP, {BackgroundColor3 = P.hover, TextColor3 = P.ink}):Play()
        end)
        b.MouseLeave:Connect(function()
            TweenService:Create(b, TW_SNAP, {BackgroundColor3 = P.elevated, TextColor3 = P.inkDim}):Play()
        end)
        b.Activated:Connect(fn)
    end

    local tabBar = Instance.new("Frame")
    tabBar.Size = UDim2.new(1, -24, 0, 32)
    tabBar.Position = UDim2.new(0, 12, 0, 52)
    tabBar.BackgroundTransparency = 1
    tabBar.ZIndex = 4
    tabBar.Parent = frame

    local navStrip = Instance.new("Frame")
    navStrip.Size = UDim2.new(1, 0, 1, 0)
    navStrip.BackgroundTransparency = 1
    navStrip.ZIndex = 5
    navStrip.Parent = tabBar

    local navLay = Instance.new("UIListLayout")
    navLay.FillDirection = Enum.FillDirection.Horizontal
    navLay.SortOrder = Enum.SortOrder.LayoutOrder
    navLay.Padding = UDim.new(0, 8)
    navLay.Parent = navStrip

    local bodyWrap = Instance.new("Frame")
    bodyWrap.Size = UDim2.new(1, -24, 1, -118)
    bodyWrap.Position = UDim2.new(0, 12, 0, 90)
    bodyWrap.BackgroundColor3 = P.panel
    bodyWrap.BackgroundTransparency = 0.35
    bodyWrap.BorderSizePixel = 0
    bodyWrap.ZIndex = 4
    bodyWrap.Parent = frame
    corner(bodyWrap, 11)
    hairline(bodyWrap, P.rule, 1, 0.35)

    local body = Instance.new("Frame")
    body.Size = UDim2.new(1, -16, 1, -14)
    body.Position = UDim2.new(0, 8, 0, 7)
    body.BackgroundTransparency = 1
    body.ZIndex = 5
    body.Parent = bodyWrap

    local statusStrip = Instance.new("Frame")
    statusStrip.Size = UDim2.new(1, 0, 0, 24)
    statusStrip.Position = UDim2.new(0, 0, 1, -24)
    statusStrip.BackgroundColor3 = P.panel
    statusStrip.BorderSizePixel = 0
    statusStrip.ZIndex = 4
    statusStrip.Parent = frame

    local statusTopLine = Instance.new("Frame")
    statusTopLine.Size = UDim2.new(1, 0, 0, 1)
    statusTopLine.BackgroundColor3 = P.rule
    statusTopLine.BackgroundTransparency = 0.35
    statusTopLine.BorderSizePixel = 0
    statusTopLine.ZIndex = 4
    statusTopLine.Parent = statusStrip

    local statusLeft = Instance.new("TextLabel")
    statusLeft.Size = UDim2.new(1, -90, 1, 0)
    statusLeft.Position = UDim2.new(0, 14, 0, 0)
    statusLeft.BackgroundTransparency = 1
    statusLeft.Text = "valencia // nocturnal v2.6"
    statusLeft.TextColor3 = P.inkMute
    statusLeft.Font = FONT_CODE
    statusLeft.TextSize = 8
    statusLeft.TextXAlignment = Enum.TextXAlignment.Left
    statusLeft.ZIndex = 5
    statusLeft.Parent = statusStrip

    local fpsReadout = Instance.new("TextLabel")
    fpsReadout.Size = UDim2.new(0, 50, 1, 0)
    fpsReadout.Position = UDim2.new(1, -64, 0, 0)
    fpsReadout.BackgroundTransparency = 1
    fpsReadout.Text = "60 FPS"
    fpsReadout.TextColor3 = P.inkDim
    fpsReadout.Font = FONT_CODE
    fpsReadout.TextSize = 8
    fpsReadout.TextXAlignment = Enum.TextXAlignment.Right
    fpsReadout.ZIndex = 5
    fpsReadout.Parent = statusStrip

    local liveBeacon = Instance.new("Frame")
    liveBeacon.Size = UDim2.new(0, 5, 0, 5)
    liveBeacon.Position = UDim2.new(1, -14, 0.5, -2.5)
    liveBeacon.BackgroundColor3 = P.emerald
    liveBeacon.BorderSizePixel = 0
    liveBeacon.ZIndex = 5
    liveBeacon.Parent = statusStrip
    corner(liveBeacon, 3)

    local lastFpsTick = 0
    RunService.RenderStepped:Connect(function(dt)
        if tick() - lastFpsTick > 0.5 then
            lastFpsTick = tick()
            fpsReadout.Text = math.floor(1 / math.max(1e-4, dt)) .. " FPS"
        end
    end)

    guiIsOpen = true
    local animToken = 0

    local function syncDock(vis)
        local col = vis and P.crimson or P.ice
        TweenService:Create(dockStroke, TW_SNAP, {Color = col, Transparency = 0.25}):Play()
        TweenService:Create(dockDot, TW_SNAP, {BackgroundColor3 = col}):Play()
        dockWatermark.Text = vis and "HIDE" or "SHOW"
        dockWatermark.TextColor3 = vis and P.inkDim or P.ink
    end

    local function setVisible(vis)
        local nextOpen = not not vis
        guiIsOpen = nextOpen
        animToken += 1
        local tok = animToken
        syncDock(nextOpen)

        if nextOpen then
            tapAudio(1.25, 0.07)
            root.Visible = true
            frame.Visible = true
            frame.Position = UDim2.new(0.5, 0, 0.52, 0)
            frame.BackgroundTransparency = 1
            frameStroke.Transparency = 1
            frameScale.Scale = 0.94
            TweenService:Create(frame, TW_ENTER, {Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 0}):Play()
            TweenService:Create(frameStroke, TW_ENTER, {Transparency = 0.2}):Play()
            TweenService:Create(frameScale, TW_ENTER, {Scale = 1}):Play()
        else
            clearAllToasts()
            local outPos = TweenService:Create(frame, TW_EXIT, {Position = UDim2.new(0.5, 0, 0.52, 0), BackgroundTransparency = 1})
            local outStroke = TweenService:Create(frameStroke, TW_EXIT, {Transparency = 1})
            local outScale = TweenService:Create(frameScale, TW_EXIT, {Scale = 0.94})
            outPos:Play()
            outStroke:Play()
            outScale:Play()
            task.delay(0.17, function()
                if animToken == tok and not guiIsOpen then
                    root.Visible = false
                    clearAllToasts()
                end
            end)
        end
    end

    topAction("–", -60, function() setVisible(false) end)
    topAction("×", -30, function() setVisible(false) end)
    dockToggle.Activated:Connect(function() setVisible(not guiIsOpen) end)

    dockToggle.MouseEnter:Connect(function()
        TweenService:Create(dockToggle, TW_SNAP, {BackgroundColor3 = P.elevated, BackgroundTransparency = 0}):Play()
    end)
    dockToggle.MouseLeave:Connect(function()
        TweenService:Create(dockToggle, TW_SNAP, {BackgroundColor3 = P.panel, BackgroundTransparency = 0.1}):Play()
    end)

    local dragging, dragInput, dragOrigin, rootOrigin
    mast.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragOrigin = inp.Position
            rootOrigin = root.AbsolutePosition
            inp.Changed:Connect(function()
                if inp.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    mast.InputChanged:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
            dragInput = inp
        end
    end)
    UserInputService.InputChanged:Connect(function(inp)
        if inp == dragInput and dragging then
            local delta = inp.Position - dragOrigin
            root.Position = UDim2.new(0, rootOrigin.X + delta.X + root.AbsoluteSize.X / 2, 0, rootOrigin.Y + delta.Y + root.AbsoluteSize.Y / 2)
        end
    end)

    frame.Position = UDim2.new(0.5, 0, 0.52, 0)
    frame.BackgroundTransparency = 1
    frameStroke.Transparency = 1
    frameScale.Scale = 0.94
    TweenService:Create(frame, TW_ENTER, {Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 0}):Play()
    TweenService:Create(frameStroke, TW_ENTER, {Transparency = 0.2}):Play()
    TweenService:Create(frameScale, TW_ENTER, {Scale = 1}):Play()

    return setmetatable({
        NavStrip = navStrip,
        Body = body,
        Tabs = {},
        DockBtn = dockToggle,
        RecoverDot = mobileRecoverDot,
        SetOpen = setVisible,
    }, HudClass)
end

-- ╔═════════════════════════════════════════════════════════════════╗
-- ║                        STATE                                    ║
-- ╚═════════════════════════════════════════════════════════════════╝
local State = {
    HitboxEnabled = false, HitboxMode = "Adaptive", HitboxSize = 1.8,
    TargetPart = "Arms Only", HitboxCollide = false,
    ForceInvisible = false, HitboxTransparency = 0,
    RemoteBypass = true, LagCompEnabled = true, ServerReachEnabled = true,
    ReachDistance = 9.0, AntiFlingEnabled = true, StreamerMode = false,
    MobileStreamProof = false, FpsUnlockerEnabled = true,
    AutoWallhopEnabled = true, AdaptiveWallhopEnabled = true, RandomWallhop = true,
    AntiIceEnabled = false, SpeedEnabled = false,
    SpeedMode = "Legit", LegitSpeed = 16.5, BlatantSpeed = 32,
    WallhopSens = "Casual",
    StretchedResEnabled = true,
    StretchedRes = 0.83,
    BombHaloEnabled = false,
    DemonflameBombEnabled = false,
    DeterminedBombEnabled = false,
    MorphUsername = "",
}
local function SaveConfig()
    pcall(function()
        if writefile and makefolder then
            if isfolder and not isfolder("Valencia") then makefolder("Valencia") end
            writefile("Valencia/config.json", HttpService:JSONEncode(State))
        end
    end)
end
local function LoadConfig()
    pcall(function()
        if readfile and isfile and isfile("Valencia/config.json") then
            local d = HttpService:JSONDecode(readfile("Valencia/config.json"))
            if type(d) == "table" then
                for k, v in pairs(d) do
                    if State[k] ~= nil then
                        State[k] = v
                    end
                end
            end
        end
    end)
end
LoadConfig()
if tonumber(State.LegitSpeed) and tonumber(State.LegitSpeed) > 17.2 then
    State.LegitSpeed = 16.5
end
ApplyFpsCap(State.FpsUnlockerEnabled)

-- ╔═════════════════════════════════════════════════════════════════╗
-- ║                    R6 MORPH                                     ║
-- ╚═════════════════════════════════════════════════════════════════╝
local currentTargetUser = (State.MorphUsername ~= "" and State.MorphUsername) or nil
local ui = {}

local function WeldAccessoryR6(character, accClone)
    local handle = accClone:FindFirstChild("Handle")
    if not handle or not handle:IsA("BasePart") then return end

    handle.CanCollide = false
    handle.Anchored = false

    local handleAttachment = nil
    for _, child in ipairs(handle:GetChildren()) do
        if child:IsA("Attachment") then
            handleAttachment = child
            break
        end
    end

    local targetPart = nil
    local targetAttachment = nil

    if handleAttachment then
        for _, part in ipairs(character:GetChildren()) do
            if part:IsA("BasePart") then
                local match = part:FindFirstChild(handleAttachment.Name)
                if match and match:IsA("Attachment") then
                    targetPart = part
                    targetAttachment = match
                    break
                end
            end
        end
    end

    if not targetPart then
        targetPart = character:FindFirstChild("Head")
    end

    if targetPart then
        accClone.Parent = character

        if handleAttachment and targetAttachment then
            handle.CFrame = targetAttachment.WorldCFrame * handleAttachment.CFrame:Inverse()
        else
            if accClone:IsA("Accoutrement") or accClone:IsA("Hat") then
                handle.CFrame = targetPart.CFrame * accClone.AttachmentPoint:Inverse()
            else
                handle.CFrame = targetPart.CFrame
            end
        end

        local weld = Instance.new("WeldConstraint")
        weld.Name = "ValenciaAccWeld"
        weld.Part0 = handle
        weld.Part1 = targetPart
        weld.Parent = handle
    end
end

local function StripCharacterAppearance(character, head)
    for _, item in ipairs(character:GetChildren()) do
        if item:IsA("Accessory")
            or item:IsA("Accoutrement")
            or item:IsA("Shirt")
            or item:IsA("Pants")
            or item:IsA("ShirtGraphic")
            or item:IsA("BodyColors") then
            item:Destroy()
        end
    end

    if head then
        for _, child in ipairs(head:GetChildren()) do
            if child:IsA("Decal") then
                child:Destroy()
            end
        end
    end
end

local function ApplyAppearanceModelR6(character, head, appearanceModel)
    for _, item in ipairs(appearanceModel:GetChildren()) do
        if item:IsA("Accessory") or item:IsA("Accoutrement") then
            WeldAccessoryR6(character, item:Clone())
        elseif item:IsA("Shirt") or item:IsA("Pants") or item:IsA("ShirtGraphic") or item:IsA("BodyColors") then
            item:Clone().Parent = character
        elseif item.Name == "Head" then
            for _, headChild in ipairs(item:GetChildren()) do
                if headChild:IsA("Decal") then
                    local faceClone = headChild:Clone()
                    faceClone.Name = "face"
                    faceClone.Parent = head
                end
            end
        elseif item:IsA("Decal") then
            local faceClone = item:Clone()
            faceClone.Name = "face"
            faceClone.Parent = head
        end
    end
end

local function ApplyR6Morph(character, username)
    username = tostring(username or ""):gsub("%s+", "")
    if not character or username == "" then return end
    local humanoid = character:WaitForChild("Humanoid", 5)
    local head = character:WaitForChild("Head", 5)
    if not humanoid or not head then return end

    ValenciaLib:Notify("VALENCIA", "Fetching @" .. username .. "...", 1.5)

    local idOk, userId = pcall(function()
        return Players:GetUserIdFromNameAsync(username)
    end)

    if not idOk or not userId then
        ValenciaLib:Notify("Error", "User @" .. username .. " not found!", 3)
        return
    end

    local appOk, appearanceModel = pcall(function()
        return Players:GetCharacterAppearanceAsync(userId)
    end)

    if not appOk or not appearanceModel then
        ValenciaLib:Notify("Error", "Failed to fetch avatar data.", 3)
        return
    end

    StripCharacterAppearance(character, head)
    ApplyAppearanceModelR6(character, head, appearanceModel)

    appearanceModel:Destroy()
    currentTargetUser = username
    State.MorphUsername = username
    SaveConfig()
    ValenciaLib:Notify("Success", "Morphed into @" .. username .. "!", 2.5)
end

local function ResetMorph()
    currentTargetUser = nil
    State.MorphUsername = ""
    if ui.morphBox then
        ui.morphBox:Set("")
    end
    SaveConfig()

    local char = LocalPlayer.Character
    if char then
        local head = char:FindFirstChild("Head")
        StripCharacterAppearance(char, head)
        if LocalPlayer.UserId and LocalPlayer.UserId > 0 then
            pcall(function()
                local myModel = Players:GetCharacterAppearanceAsync(LocalPlayer.UserId)
                if myModel then
                    ApplyAppearanceModelR6(char, head, myModel)
                    myModel:Destroy()
                end
            end)
        end
    end
    ValenciaLib:Notify("VALENCIA", "Morph reset.", 1.8)
end

-- ╔═════════════════════════════════════════════════════════════════╗
-- ║                    STRETCHED RESOLUTION                         ║
-- ╚═════════════════════════════════════════════════════════════════╝
local env = (getgenv and getgenv()) or _G
env.Resolution = env.Resolution or {}
env.Resolution[".gg/scripters"] = tonumber(State.StretchedRes) or 0.83

if env.gg_scripters == nil then
    RunService.RenderStepped:Connect(function()
        if not State.StretchedResEnabled then return end
        local cam = Workspace.CurrentCamera
        if cam then
            local yScale = tonumber(State.StretchedRes) or env.Resolution[".gg/scripters"] or 0.83
            cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, yScale, 0, 0, 0, 1)
        end
    end)
    env.gg_scripters = "Aori0001"
end

-- ╔═════════════════════════════════════════════════════════════════╗
-- ║                    BOMB / HITBOX (FFA + BOTS)                   ║
-- ╚═════════════════════════════════════════════════════════════════╝
local function isBombName(name)
    local n = tostring(name or ""):lower()
    return n:find("bomb", 1, true) ~= nil or n:find("timebomb", 1, true) ~= nil
end

local function LocalHasBomb()
    local char = LocalPlayer.Character
    if char then
        for _, child in ipairs(char:GetChildren()) do
            if isBombName(child.Name) then
                if child:IsA("Tool") or child:IsA("Model") or child:IsA("BasePart") then
                    return true
                end
            end
        end
    end
    local bp = LocalPlayer:FindFirstChild("Backpack")
    if bp then
        for _, child in ipairs(bp:GetChildren()) do
            if isBombName(child.Name) then
                if child:IsA("Tool") or child:IsA("Model") or child:IsA("BasePart") then
                    return true
                end
            end
        end
    end
    return false
end

local cachedLead = 0.09
task.spawn(function()
    while true do
        local ping = 50
        pcall(function() ping = Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
        cachedLead = (ping / 1000) + 0.04
        task.wait(0.5)
    end
end)
local function GetNetworkLead() return cachedLead end
local function PredictPosition(part, lt)
    if not part or not part:IsA("BasePart") then return Vector3.zero end
    local v = part.AssemblyLinearVelocity
    if v.Magnitude < 0.1 then return part.Position end
    return part.Position + (v * lt)
end
local OriginalData = {}
local function isTargetPart(part)
    if not part:IsA("BasePart") then return false end
    local n, m = part.Name, State.TargetPart
    if m == "Arms Only" then
        return n == "Left Arm" or n == "Right Arm" or n:find("Arm") or n:find("Hand")
    elseif m == "Head & Arms Only" then
        return n == "Head" or n == "Left Arm" or n == "Right Arm" or n:find("Arm") or n:find("Hand")
    elseif m == "HumanoidRootPart" then
        return n == "HumanoidRootPart"
    elseif m == "Head" then
        return n == "Head"
    elseif m == "Limbs Only" then
        return n:find("Arm") or n:find("Leg") or n:find("Hand") or n:find("Foot")
    else
        return n == "Head" or n == "HumanoidRootPart" or n:find("Torso") or n:find("Arm") or n:find("Leg") or n:find("Hand") or n:find("Foot")
    end
end
local function RestorePart(part)
    local d = OriginalData[part]
    if d and part and part.Parent then
        part.Size = d.Size; part.Transparency = d.Transparency; part.CanTouch = d.CanTouch
        part.CanCollide = d.CanCollide; part.Massless = d.Massless
    end
    OriginalData[part] = nil
end
local function RestoreChar(char)
    if not char then return end
    for _, part in ipairs(char:GetChildren()) do
        if part:IsA("BasePart") and OriginalData[part] then
            RestorePart(part)
        end
    end
end
local function RestoreAll()
    for p in pairs(OriginalData) do RestorePart(p) end
    OriginalData = {}
end

-- ── bot (NPC) discovery ──
local botCache = {}

local function IsBotModel(m)
    if not m or not m:IsA("Model") then return false end
    if m == LocalPlayer.Character then return false end
    if Players:GetPlayerFromCharacter(m) then return false end
    local n = m.Name:lower()
    if not (n:find("bot", 1, true) or n:find("dummy", 1, true) or n:find("npc", 1, true)) then return false end
    return m:FindFirstChildOfClass("Humanoid") ~= nil
end

local function ScanBots()
    local list = {}
    for _, m in ipairs(Workspace:GetDescendants()) do
        if IsBotModel(m) then
            list[#list + 1] = m
        end
    end
    botCache = list
end
ScanBots()
task.spawn(function()
    while true do
        task.wait(1.5)
        ScanBots()
    end
end)

local function GetAdaptiveMult(char)
    local ceilVal = math.max(1, tonumber(State.HitboxSize) or 1)
    if ceilVal <= 1 then return 1 end
    local lead = cachedLead
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not hrp or not myRoot then
        return math.clamp(1.25, 1, ceilVal)
    end
    local dist = (myRoot.Position - hrp.Position).Magnitude
    local speed = hrp.AssemblyLinearVelocity.Magnitude
    local velFactor = math.clamp(speed / 24, 0, 1)
    local pingFactor = math.clamp(lead / 0.25, 0, 1)
    local distFactor = math.clamp(dist / 36, 0, 1)
    local alpha = math.clamp(0.35 + (velFactor * 0.35) + (pingFactor * 0.15) + (distFactor * 0.15), 0.35, 1)
    local adaptive = 1 + ((ceilVal - 1) * alpha)
    return math.clamp(adaptive, 1, ceilVal)
end
local function EnforceNonCollideOnCharacter(char)
    if not char or char == LocalPlayer.Character then return end
    if State.HitboxMode ~= "Adaptive" then return end
    for _, part in ipairs(char:GetChildren()) do
        if part:IsA("BasePart") and (OriginalData[part] or isTargetPart(part)) then
            if part.CanCollide then
                part.CanCollide = false
            end
        end
    end
end
local function ProcessCharacter(char)
    if not char or char == LocalPlayer.Character then return end
    if not LocalHasBomb() then
        RestoreChar(char)
        EnforceNonCollideOnCharacter(char)
        return
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then
        RestoreChar(char)
        EnforceNonCollideOnCharacter(char)
        return
    end
    local en, lt = State.HitboxEnabled, GetNetworkLead()
    local isAdaptive = (State.HitboxMode == "Adaptive")
    local mult = math.max(1, tonumber(State.HitboxSize) or 1)
    if isAdaptive then
        mult = GetAdaptiveMult(char)
    end
    for _, part in ipairs(char:GetChildren()) do
        if part:IsA("BasePart") then
            if en and mult > 1 and isTargetPart(part) then
                if not OriginalData[part] then
                    OriginalData[part] = {Size = part.Size, Transparency = part.Transparency, CanTouch = part.CanTouch, CanCollide = part.CanCollide, Massless = part.Massless}
                end
                local b = OriginalData[part].Size
                local t = Vector3.new(b.X * mult, b.Y * mult, b.Z * mult)
                if State.LagCompEnabled and part.Name == "HumanoidRootPart" then
                    local mv = part.AssemblyLinearVelocity
                    if mv.Magnitude > 2 then
                        local f = math.clamp(mv.Magnitude * lt, 1, 6)
                        t = t + Vector3.new(f, 0, f)
                    end
                end
                if (part.Size - t).Magnitude > 0.01 then part.Size = t end
                local tr = OriginalData[part].Transparency
                if State.ForceInvisible or State.StreamerMode or State.MobileStreamProof then
                    tr = 1
                elseif State.HitboxTransparency > 0 then
                    tr = State.HitboxTransparency
                end
                if math.abs(part.Transparency - tr) > 0.01 then part.Transparency = tr end
                if part.CanTouch ~= true then part.CanTouch = true end
                local wantCollide = (not isAdaptive) and (State.HitboxCollide == true) or false
                if part.CanCollide ~= wantCollide then part.CanCollide = wantCollide end
                if part.Massless ~= true then part.Massless = true end
            else
                if OriginalData[part] then RestorePart(part) end
                if isAdaptive and isTargetPart(part) and part.CanCollide then
                    part.CanCollide = false
                end
            end
        end
    end
end
local function EnforceBotsNonCollide()
    if State.HitboxMode ~= "Adaptive" then return end
    for _, m in ipairs(botCache) do
        if m and m.Parent then
            EnforceNonCollideOnCharacter(m)
        end
    end
end
local function RefreshAll()
    if State.HitboxMode == "Adaptive" then
        State.HitboxCollide = false
    end
    if not State.HitboxEnabled or (tonumber(State.HitboxSize) or 1) <= 1 or not LocalHasBomb() then
        RestoreAll()
        if State.HitboxMode == "Adaptive" then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    EnforceNonCollideOnCharacter(p.Character)
                end
            end
            EnforceBotsNonCollide()
        end
        return
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            ProcessCharacter(p.Character)
        end
    end
    for _, m in ipairs(botCache) do
        if m and m.Parent then
            ProcessCharacter(m)
        end
    end
end

RunService.Stepped:Connect(function()
    if State.HitboxMode == "Adaptive" then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                EnforceNonCollideOnCharacter(p.Character)
            end
        end
        EnforceBotsNonCollide()
    end
end)

local function HookPlayerCharacterCollisions(plr)
    if plr == LocalPlayer then return end
    local function watchChar(c)
        if not c then return end
        c.ChildAdded:Connect(function(child)
            if child:IsA("BasePart") and State.HitboxMode == "Adaptive" and isTargetPart(child) then
                child.CanCollide = false
            end
        end)
    end
    if plr.Character then watchChar(plr.Character) end
    plr.CharacterAdded:Connect(watchChar)
end
for _, plr in ipairs(Players:GetPlayers()) do
    HookPlayerCharacterCollisions(plr)
end
Players.PlayerAdded:Connect(HookPlayerCharacterCollisions)

Workspace.DescendantAdded:Connect(function(d)
    if d:IsA("Model") then
        task.defer(function()
            if IsBotModel(d) then
                ScanBots()
                if State.HitboxEnabled then
                    ProcessCharacter(d)
                end
            end
        end)
    end
end)
Workspace.DescendantRemoving:Connect(function(d)
    if d:IsA("Model") and IsBotModel(d) then
        task.defer(ScanBots)
    end
end)

-- ╔═════════════════════════════════════════════════════════════════╗
-- ║        ANGELIC HALO · DEMONFLAME · DETERMINED SOUL              ║
-- ╚═════════════════════════════════════════════════════════════════╝
local activeHalos  = {}
local activeSouls  = {}
local activeFlames = {}

local HALO_GOLD   = Color3.fromRGB(255, 249, 205)
local DEMON_GREEN = Color3.fromRGB(128, 255, 96)

local function AnyBombVisual()
    return State.BombHaloEnabled or State.DemonflameBombEnabled or State.DeterminedBombEnabled
end

local function IsOwnedByOtherPlayer(inst)
    if not inst then return false end
    local anc = inst
    while anc and anc ~= game do
        if anc:IsA("Model") then
            local plr = Players:GetPlayerFromCharacter(anc)
            if plr and plr ~= LocalPlayer then
                return true
            end
        end
        anc = anc.Parent
    end
    return false
end

local function IsStrictlyLocalBombPart(inst)
    if not inst or not inst:IsA("BasePart") then return false end
    if IsOwnedByOtherPlayer(inst) then return false end

    local character = LocalPlayer.Character
    local backpack  = LocalPlayer:FindFirstChild("Backpack")

    if character and inst:IsDescendantOf(character) then
        return true
    end
    if backpack and inst:IsDescendantOf(backpack) then
        return true
    end

    local toolOrModel = inst:FindFirstAncestorOfClass("Tool") or inst:FindFirstAncestorOfClass("Model")
    if toolOrModel then
        local ownerAttr = toolOrModel:GetAttribute("Holder") or toolOrModel:GetAttribute("Owner") or toolOrModel:GetAttribute("Player")
        if ownerAttr ~= nil and tostring(ownerAttr) ~= LocalPlayer.Name and tostring(ownerAttr) ~= tostring(LocalPlayer.UserId) then
            return false
        end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character and inst:IsDescendantOf(plr.Character) then
                return false
            end
        end
    end

    return (character ~= nil and LocalHasBomb())
end

local function IsLocalPlayerTool(inst)
    if not inst then return false end
    if IsOwnedByOtherPlayer(inst) then return false end
    local character = LocalPlayer.Character
    local backpack  = LocalPlayer:FindFirstChild("Backpack")

    if character and (inst == character or inst:IsDescendantOf(character)) then
        return true
    end
    if backpack and (inst == backpack or inst:IsDescendantOf(backpack)) then
        return true
    end

    local toolOrModel = inst:FindFirstAncestorOfClass("Tool") or inst:FindFirstAncestorOfClass("Model")
    if toolOrModel then
        local ownerChar = toolOrModel.Parent
        if ownerChar and ownerChar:IsA("Model") then
            local player = Players:GetPlayerFromCharacter(ownerChar)
            if player == LocalPlayer then return true end
        end
    end
    return false
end

local function IsFireEffect(inst)
    if not inst then return false end
    if inst:IsA("Fire") then return true end
    if inst:IsA("ParticleEmitter") then
        local n = inst.Name:lower()
        if n:find("fire", 1, true) or n:find("flame", 1, true) or n:find("spark", 1, true) then
            return true
        end
    end
    return false
end

local function KillFire(d)
    if not d then return end
    pcall(function()
        if d:IsA("Fire") then d.Enabled = false end
        d:Destroy()
    end)
end

local function StripBombFire(handle)
    if not handle or not IsLocalPlayerTool(handle) then return end
    local root = handle:FindFirstAncestorOfClass("Tool") or handle:FindFirstAncestorOfClass("Model") or handle
    if root == LocalPlayer.Character then
        root = handle
    end

    for _, d in ipairs(root:GetDescendants()) do
        if IsFireEffect(d) then
            KillFire(d)
        end
    end
end

local function WatchBombFire(handle)
    local root = handle:FindFirstAncestorOfClass("Tool") or handle:FindFirstAncestorOfClass("Model")
    if not root or root == LocalPlayer.Character then return nil end
    return root.DescendantAdded:Connect(function(d)
        if AnyBombVisual() and IsFireEffect(d) then
            KillFire(d)
        end
    end)
end

-- soft neon shell aura (glow, no light)
local function BuildGlowAura(folder, color)
    local shells = {}
    local specs = {
        { Name = "GlowInner", Mult = 1.22, Trans = 0.86 },
        { Name = "GlowOuter", Mult = 1.50, Trans = 0.93 },
    }
    for _, s in ipairs(specs) do
        local p = Instance.new("Part")
        p.Name = s.Name
        p.Size = Vector3.new(1, 1, 1)
        p.Color = color
        p.Material = Enum.Material.Neon
        p.Transparency = 1
        p.Anchored = true
        p.CanCollide = false
        p.CanTouch = false
        p.CanQuery = false
        p.CastShadow = false
        p.Parent = folder
        local m = Instance.new("SpecialMesh")
        m.MeshType = Enum.MeshType.Sphere
        m.Parent = p
        table.insert(shells, { Part = p, Mult = s.Mult, Trans = s.Trans })
    end
    return shells
end

local function UpdateGlowAura(shells, handle)
    for _, s in ipairs(shells) do
        if s.Part.Parent then
            s.Part.CFrame = handle.CFrame
            s.Part.Size = handle.Size * s.Mult
        end
    end
end

local function ParkGlowAura(shells)
    for _, s in ipairs(shells) do
        if s.Part.Parent then
            s.Part.CFrame = CFrame.new(0, -5000, 0)
        end
    end
end

local function CreatePixelHeart(parent)
    local pattern = {
        "01100110",
        "11111111",
        "11111111",
        "11111111",
        "01111110",
        "00111100",
        "00011000",
    }

    local holder = Instance.new("Frame")
    holder.Name = "SoulHeart"
    holder.AnchorPoint = Vector2.new(0.5, 0.5)
    holder.Position = UDim2.new(0.5, 0, 0.5, 0)
    holder.Size = UDim2.new(0.56, 0, 0.52, 0)
    holder.BackgroundTransparency = 1
    holder.ZIndex = 4
    holder.Parent = parent

    local rows = #pattern
    local cols = #pattern[1]
    local pxW = 1 / cols
    local pxH = 1 / rows
    local pixels = {}

    for r = 1, rows do
        local rowStr = pattern[r]
        for c = 1, cols do
            if rowStr:sub(c, c) == "1" then
                local glow = Instance.new("Frame")
                glow.BorderSizePixel = 0
                glow.BackgroundColor3 = Color3.fromRGB(165, 0, 0)
                glow.BackgroundTransparency = 0.52
                glow.Position = UDim2.new((c - 1) * pxW - 0.03, 0, (r - 1) * pxH - 0.03, 0)
                glow.Size = UDim2.new(pxW + 0.06, 0, pxH + 0.06, 0)
                glow.ZIndex = 5
                glow.Parent = holder

                local px = Instance.new("Frame")
                px.BorderSizePixel = 0
                px.BackgroundColor3 = Color3.fromRGB(235, 20, 20)
                px.BackgroundTransparency = 0.05
                px.Position = UDim2.new((c - 1) * pxW, 0, (r - 1) * pxH, 0)
                px.Size = UDim2.new(pxW + 0.005, 0, pxH + 0.005, 0)
                px.ZIndex = 6
                px.Parent = holder

                table.insert(pixels, { core = px, glow = glow })
            end
        end
    end

    return holder, pixels
end

local function ClearSoulForHandle(handle)
    local entry = activeSouls[handle]
    if entry then
        activeSouls[handle] = nil
        if entry.renderConn then pcall(function() entry.renderConn:Disconnect() end) end
        if entry.fireConn then pcall(function() entry.fireConn:Disconnect() end) end
        if entry.ancConn then pcall(function() entry.ancConn:Disconnect() end) end
        if entry.tag then pcall(function() entry.tag:Destroy() end) end
        if entry.anchor then pcall(function() entry.anchor:Destroy() end) end
    end
end

local function ClearAllSouls()
    for handle in pairs(activeSouls) do
        ClearSoulForHandle(handle)
    end
end

local function AttachDeterminedSoul(handle)
    if not State.DeterminedBombEnabled then return end
    if not handle or not handle:IsA("BasePart") then return end
    if activeSouls[handle] or handle:FindFirstChild("DeterminedSoulAssembly") then return end
    if not IsLocalPlayerTool(handle) or not IsStrictlyLocalBombPart(handle) then return end
    if not handle:IsDescendantOf(game) then return end

    StripBombFire(handle)

    pcall(function()
        local tag = Instance.new("Folder")
        tag.Name = "DeterminedSoulAssembly"
        tag.Parent = handle

        local anchor = Instance.new("Part")
        anchor.Name = "SoulAnchor"
        anchor.Size = Vector3.new(0.1, 0.1, 0.1)
        anchor.Transparency = 1
        anchor.Anchored = true
        anchor.CanCollide = false
        anchor.CanTouch = false
        anchor.CanQuery = false
        anchor.CastShadow = false
        anchor.Parent = Workspace

        local gui = Instance.new("BillboardGui")
        gui.Name = "DeterminedSoulGui"
        gui.Adornee = anchor
        gui.Size = UDim2.new(1.22, 0, 1.22, 0)
        gui.ExtentsOffset = Vector3.zero
        gui.AlwaysOnTop = false
        gui.LightInfluence = 0
        gui.MaxDistance = 120
        gui.Parent = anchor

        local box = Instance.new("Frame")
        box.Name = "BattleBox"
        box.AnchorPoint = Vector2.new(0.5, 0.5)
        box.Position = UDim2.new(0.5, 0, 0.5, 0)
        box.Size = UDim2.new(0.92, 0, 0.92, 0)
        box.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        box.BackgroundTransparency = 0
        box.BorderSizePixel = 0
        box.ClipsDescendants = true
        box.ZIndex = 2
        box.Parent = gui

        local border = Instance.new("UIStroke")
        border.Color = Color3.fromRGB(245, 245, 245)
        border.Thickness = 2.6
        border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        border.Parent = box

        local heartHolder, pixels = CreatePixelHeart(box)

        activeSouls[handle] = {
            tag = tag,
            anchor = anchor,
            renderConn = nil,
            fireConn = nil,
            ancConn = nil,
        }

        local fireWatchConn = WatchBombFire(handle)

        local renderConn
        renderConn = RunService.Heartbeat:Connect(function()
            if not State.DeterminedBombEnabled or not handle or not handle.Parent or not anchor.Parent or not handle:IsDescendantOf(game) or not IsStrictlyLocalBombPart(handle) then
                ClearSoulForHandle(handle)
                return
            end

            if not handle:IsDescendantOf(Workspace) then
                anchor.Position = Vector3.new(0, -5000, 0)
                return
            end

            local cam = Workspace.CurrentCamera
            local rightVec = cam and Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z) or Vector3.new(1, 0, 0)
            if rightVec.Magnitude > 0.001 then
                rightVec = rightVec.Unit
            else
                rightVec = Vector3.new(1, 0, 0)
            end

            local heightOffset = (handle.Size.Y * 0.5) + 0.72
            anchor.Position = handle.Position + Vector3.new(0, heightOffset, 0) + (rightVec * 0.25)
        end)

        local destroyConn
        destroyConn = handle.AncestryChanged:Connect(function(_, parent)
            if not parent or not handle:IsDescendantOf(game) or not IsStrictlyLocalBombPart(handle) then
                ClearSoulForHandle(handle)
            end
        end)

        if activeSouls[handle] then
            activeSouls[handle].renderConn = renderConn
            activeSouls[handle].fireConn = fireWatchConn
            activeSouls[handle].ancConn = destroyConn
        end

        task.spawn(function()
            local pulseInfo = TweenInfo.new(0.42, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

            local function SafeTween(inst, info, props)
                if inst and inst.Parent and inst:IsDescendantOf(game) then
                    local okTw, tw = pcall(function() return TweenService:Create(inst, info, props) end)
                    if okTw and tw then tw:Play() return tw end
                end
                return nil
            end

            while State.DeterminedBombEnabled and activeSouls[handle] and handle.Parent and handle:IsDescendantOf(game) and anchor.Parent and IsStrictlyLocalBombPart(handle) do
                SafeTween(heartHolder, pulseInfo, { Size = UDim2.new(0.38, 0, 0.35, 0) })
                for _, p in ipairs(pixels) do
                    SafeTween(p.core, pulseInfo, { BackgroundTransparency = 1 })
                    SafeTween(p.glow, pulseInfo, { BackgroundTransparency = 1 })
                end
                task.wait(0.50)

                if not (State.DeterminedBombEnabled and activeSouls[handle] and handle.Parent and handle:IsDescendantOf(game) and anchor.Parent and IsStrictlyLocalBombPart(handle)) then break end

                SafeTween(heartHolder, pulseInfo, { Size = UDim2.new(0.58, 0, 0.54, 0) })
                for _, p in ipairs(pixels) do
                    SafeTween(p.core, pulseInfo, {
                        BackgroundColor3 = Color3.fromRGB(245, 28, 28),
                        BackgroundTransparency = 0.05,
                    })
                    SafeTween(p.glow, pulseInfo, {
                        BackgroundTransparency = 0.52,
                    })
                end
                task.wait(0.50)
            end

            ClearSoulForHandle(handle)
        end)
    end)
end

-- ── ANGELIC HALO (neon ring + golden aura, no light) ──
local function ClearHaloForHandle(handle)
    local entry = activeHalos[handle]
    if entry then
        activeHalos[handle] = nil
        if entry.renderConn then pcall(function() entry.renderConn:Disconnect() end) end
        if entry.fireConn then pcall(function() entry.fireConn:Disconnect() end) end
        if entry.ancConn then pcall(function() entry.ancConn:Disconnect() end) end
        if entry.folder then pcall(function() entry.folder:Destroy() end) end
    end
end

local function ClearAllHalos()
    for handle in pairs(activeHalos) do
        ClearHaloForHandle(handle)
    end
end

local function AttachAngelicHalo(handle)
    if not State.BombHaloEnabled then return end
    if not handle or not handle:IsA("BasePart") then return end
    if activeHalos[handle] or handle:FindFirstChild("AngelicHaloAssembly") then return end
    if not IsStrictlyLocalBombPart(handle) then return end
    if not handle:IsDescendantOf(game) then return end

    StripBombFire(handle)

    pcall(function()
        local haloFolder = Instance.new("Folder")
        haloFolder.Name = "AngelicHaloAssembly"

        local glow = BuildGlowAura(haloFolder, HALO_GOLD)

        local halo = Instance.new("Part")
        halo.Name = "AngelicHalo"
        halo.Size = Vector3.new(1.56, 0.095, 1.56)
        halo.Color = HALO_GOLD
        halo.Material = Enum.Material.Neon
        halo.Transparency = 1
        halo.Anchored = true
        halo.CanCollide = false
        halo.CanTouch = false
        halo.CanQuery = false
        halo.CastShadow = false

        local ringMesh = Instance.new("SpecialMesh")
        ringMesh.MeshType = Enum.MeshType.FileMesh
        ringMesh.MeshId = "rbxassetid://3270017"
        ringMesh.Scale = Vector3.new(1.68, 1.68, 0.92)
        ringMesh.Parent = halo
        halo.Parent = haloFolder
        haloFolder.Parent = Workspace

        local renderConn
        local destroyConn
        activeHalos[handle] = {
            folder = haloFolder,
            halo = halo,
            glow = glow,
            renderConn = nil,
            fireConn = nil,
            ancConn = nil,
        }

        renderConn = RunService.Heartbeat:Connect(function()
            if not State.BombHaloEnabled or not handle or not handle.Parent or not halo.Parent or not handle:IsDescendantOf(game) then
                ClearHaloForHandle(handle)
                return
            end

            if not IsStrictlyLocalBombPart(handle) then
                ClearHaloForHandle(handle)
                return
            end

            if not handle:IsDescendantOf(Workspace) then
                halo.CFrame = CFrame.new(0, -5000, 0)
                ParkGlowAura(glow)
                return
            end

            local heightOffset = (handle.Size.Y * 0.5) + 0.95
            halo.CFrame = CFrame.new(handle.Position + Vector3.new(0, heightOffset, 0)) * CFrame.Angles(math.rad(90), 0, 0)
            UpdateGlowAura(glow, handle)
        end)

        destroyConn = handle.AncestryChanged:Connect(function(_, parent)
            if not parent or not handle:IsDescendantOf(game) or not IsStrictlyLocalBombPart(handle) then
                ClearHaloForHandle(handle)
            end
        end)

        if activeHalos[handle] then
            activeHalos[handle].renderConn = renderConn
            activeHalos[handle].fireConn = WatchBombFire(handle)
            activeHalos[handle].ancConn = destroyConn
        end

        task.spawn(function()
            local fadeInStart = TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
            local fadeInfo    = TweenInfo.new(1.0, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            local glowIn      = TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

            local function SafeTween(inst, info, props)
                if inst and inst.Parent and inst:IsDescendantOf(game) then
                    local okTw, tw = pcall(function() return TweenService:Create(inst, info, props) end)
                    if okTw and tw then tw:Play() return tw end
                end
                return nil
            end

            SafeTween(halo, fadeInStart, { Transparency = 0 })
            for _, s in ipairs(glow) do
                SafeTween(s.Part, glowIn, { Transparency = s.Trans })
            end
            task.wait(0.7)

            while State.BombHaloEnabled and activeHalos[handle] and handle.Parent and handle:IsDescendantOf(game) and haloFolder.Parent and IsStrictlyLocalBombPart(handle) do
                SafeTween(halo, fadeInfo, { Transparency = 0.85 })
                for _, s in ipairs(glow) do
                    SafeTween(s.Part, fadeInfo, { Transparency = math.min(0.99, s.Trans + 0.06) })
                end
                task.wait(1.1)

                if not (State.BombHaloEnabled and activeHalos[handle] and handle.Parent and handle:IsDescendantOf(game) and haloFolder.Parent and IsStrictlyLocalBombPart(handle)) then break end

                SafeTween(halo, fadeInfo, { Transparency = 0 })
                for _, s in ipairs(glow) do
                    SafeTween(s.Part, fadeInfo, { Transparency = s.Trans })
                end
                task.wait(1.1)
            end

            ClearHaloForHandle(handle)
        end)
    end)
end

-- ── DEMONFLAME BOMB (flat disc + sigil + stem) ──
local function ClearFlameForHandle(handle)
    local entry = activeFlames[handle]
    if entry then
        activeFlames[handle] = nil
        if entry.renderConn then pcall(function() entry.renderConn:Disconnect() end) end
        if entry.fireConn then pcall(function() entry.fireConn:Disconnect() end) end
        if entry.ancConn then pcall(function() entry.ancConn:Disconnect() end) end
        if entry.folder then pcall(function() entry.folder:Destroy() end) end
    end
end

local function ClearAllFlames()
    for handle in pairs(activeFlames) do
        ClearFlameForHandle(handle)
    end
end

local function MakeFlameEmitter(parent, name, texture, rate, sizeA, sizeB, lifeA, lifeB, speedA, speedB, spread, accel, drag, colors)
    local e = Instance.new("ParticleEmitter")
    e.Name = name
    e.Texture = texture
    e.Rate = rate
    e.Lifetime = NumberRange.new(lifeA, lifeB)
    e.Speed = NumberRange.new(speedA, speedB)
    e.SpreadAngle = Vector2.new(spread, spread)
    e.Acceleration = accel
    e.Drag = drag
    e.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, sizeA),
        NumberSequenceKeypoint.new(0.6, sizeA * 0.6),
        NumberSequenceKeypoint.new(1, sizeB),
    })
    e.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.1),
        NumberSequenceKeypoint.new(0.65, 0.55),
        NumberSequenceKeypoint.new(1, 1),
    })
    e.Color = colors
    e.LightEmission = 1
    e.LightInfluence = 0
    e.Rotation = NumberRange.new(0, 360)
    e.RotSpeed = NumberRange.new(-70, 70)
    e.ZOffset = 2
    e.Parent = parent
    return e
end

local function AttachDemonflame(handle)
    if not State.DemonflameBombEnabled then return end
    if not handle or not handle:IsA("BasePart") then return end
    if activeFlames[handle] or handle:FindFirstChild("DemonflameAssembly") then return end
    if not IsStrictlyLocalBombPart(handle) then return end
    if not handle:IsDescendantOf(game) then return end

    StripBombFire(handle)

    pcall(function()
        local folder = Instance.new("Folder")
        folder.Name = "DemonflameAssembly"

        local anchor = Instance.new("Part")
        anchor.Name = "DemonflameAnchor"
        anchor.Size = Vector3.new(0.1, 0.1, 0.1)
        anchor.Transparency = 1
        anchor.Anchored = true
        anchor.CanCollide = false
        anchor.CanTouch = false
        anchor.CanQuery = false
        anchor.CastShadow = false
        anchor.Parent = folder

        local glow = BuildGlowAura(folder, Color3.fromRGB(170, 255, 110))

        local auraExtra = Instance.new("Part")
        auraExtra.Name = "GlowHaze"
        auraExtra.Size = Vector3.new(1, 1, 1)
        auraExtra.Color = Color3.fromRGB(232, 255, 165)
        auraExtra.Material = Enum.Material.Neon
        auraExtra.Transparency = 1
        auraExtra.Anchored = true
        auraExtra.CanCollide = false
        auraExtra.CanTouch = false
        auraExtra.CanQuery = false
        auraExtra.CastShadow = false
        auraExtra.Parent = folder
        local hazeMesh = Instance.new("SpecialMesh")
        hazeMesh.MeshType = Enum.MeshType.Sphere
        hazeMesh.Parent = auraExtra
        table.insert(glow, { Part = auraExtra, Mult = 1.82, Trans = 0.95 })

        -- wide flat green disc (cylinder laid on its side, never rotates)
        local disc = Instance.new("Part")
        disc.Name = "DemonflameDisc"
        disc.Shape = Enum.PartType.Cylinder
        disc.Size = Vector3.new(0.09, 2.62, 2.62)
        disc.Color = DEMON_GREEN
        disc.Material = Enum.Material.Neon
        disc.Transparency = 1
        disc.Anchored = true
        disc.CanCollide = false
        disc.CanTouch = false
        disc.CanQuery = false
        disc.CastShadow = false
        disc.Parent = folder

        -- pale highlight band across the disc face
        local stripe = Instance.new("Part")
        stripe.Name = "DemonflameBand"
        stripe.Shape = Enum.PartType.Cylinder
        stripe.Size = Vector3.new(0.02, 1.95, 1.95)
        stripe.Color = Color3.fromRGB(205, 255, 150)
        stripe.Material = Enum.Material.Neon
        stripe.Transparency = 1
        stripe.Anchored = true
        stripe.CanCollide = false
        stripe.CanTouch = false
        stripe.CanQuery = false
        stripe.CastShadow = false
        stripe.Parent = folder

        -- thin yellow pentagram sigil flat on the disc
        local SYM_R = 0.9
        local symPoints = {}
        for k = 0, 4 do
            local a = math.rad(-90 + (k * 72))
            symPoints[k + 1] = Vector2.new(math.cos(a), math.sin(a)) * SYM_R
        end
        local symOrder = { {1, 3}, {3, 5}, {5, 2}, {2, 4}, {4, 1} }
        local symbol = {}
        for i = 1, #symOrder do
            local p = Instance.new("Part")
            p.Name = "DemonflameSigil" .. i
            p.Size = Vector3.new(0.028, 0.01, 0.1)
            p.Color = Color3.fromRGB(255, 232, 120)
            p.Material = Enum.Material.Neon
            p.Transparency = 1
            p.Anchored = true
            p.CanCollide = false
            p.CanTouch = false
            p.CanQuery = false
            p.CastShadow = false
            p.Parent = folder
            table.insert(symbol, p)
        end

        -- thin pale line from bomb up to the disc
        local stemBottom = Instance.new("Attachment")
        stemBottom.Name = "DemonflameStemBase"
        stemBottom.Parent = anchor

        local stemTop = Instance.new("Attachment")
        stemTop.Name = "DemonflameStemTip"
        stemTop.Parent = disc

        local beam = Instance.new("Beam")
        beam.Name = "DemonflameStem"
        beam.Attachment0 = stemBottom
        beam.Attachment1 = stemTop
        beam.Color = ColorSequence.new(Color3.fromRGB(238, 242, 235))
        beam.Transparency = NumberSequence.new(0.38)
        beam.Width0 = 0.03
        beam.Width1 = 0.03
        beam.Segments = 1
        beam.FaceCamera = true
        beam.LightEmission = 1
        beam.LightInfluence = 0
        beam.Parent = anchor

        local bodyAttach = Instance.new("Attachment")
        bodyAttach.Name = "FlameBody"
        bodyAttach.Position = Vector3.new(0, handle.Size.Y * 0.28, 0)
        bodyAttach.Parent = anchor

        local bodyColors = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(225, 255, 150)),
            ColorSequenceKeypoint.new(0.45, Color3.fromRGB(96, 240, 76)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 96, 34)),
        })
        MakeFlameEmitter(bodyAttach, "DemonflameBody", "rbxassetid://243098098",
            42, 0.85, 0.08, 0.45, 0.85, 2.2, 4.4, 24, Vector3.new(0, 6.5, 0), 3, bodyColors)

        local sparkAttach = Instance.new("Attachment")
        sparkAttach.Name = "FlameSparks"
        sparkAttach.Position = Vector3.new(0, handle.Size.Y * 0.1, 0)
        sparkAttach.Parent = anchor

        local sparkColors = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(240, 255, 180)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 210, 60)),
        })
        MakeFlameEmitter(sparkAttach, "DemonflameSparks", "rbxassetid://243098098",
            22, 0.26, 0.02, 0.85, 1.5, 3.5, 7, 48, Vector3.new(0, 9, 0), 0.6, sparkColors)

        folder.Parent = Workspace

        local renderConn
        local destroyConn
        activeFlames[handle] = {
            folder = folder,
            glow = glow,
            ring = disc,
            renderConn = nil,
            fireConn = nil,
            ancConn = nil,
        }

        renderConn = RunService.Heartbeat:Connect(function()
            if not State.DemonflameBombEnabled or not handle or not handle.Parent or not folder.Parent or not handle:IsDescendantOf(game) then
                ClearFlameForHandle(handle)
                return
            end

            if not IsStrictlyLocalBombPart(handle) then
                ClearFlameForHandle(handle)
                return
            end

            if not handle:IsDescendantOf(Workspace) then
                disc.CFrame = CFrame.new(0, -5000, 0)
                stripe.CFrame = CFrame.new(0, -5000, 0)
                anchor.CFrame = CFrame.new(0, -5000, 0)
                for _, p in ipairs(symbol) do p.CFrame = CFrame.new(0, -5000, 0) end
                ParkGlowAura(glow)
                return
            end

            local center = handle.Position + Vector3.new(0, (handle.Size.Y * 0.5) + 0.62, 0)
            local flat = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90))

            disc.CFrame = flat
            stripe.CFrame = CFrame.new(center + Vector3.new(0, 0.062, 0)) * CFrame.Angles(0, 0, math.rad(90))

            for i, pair in ipairs(symOrder) do
                local a, b = symPoints[pair[1]], symPoints[pair[2]]
                local dir = Vector3.new(b.X - a.X, 0, b.Y - a.Y)
                local len = math.max(0.01, dir.Magnitude)
                local mid = center + Vector3.new((a.X + b.X) * 0.5, 0.055, (a.Y + b.Y) * 0.5)
                local part = symbol[i]
                part.Size = Vector3.new(0.028, 0.01, len)
                part.CFrame = CFrame.lookAt(mid, mid + dir.Unit)
            end

            anchor.CFrame = handle.CFrame
            stemBottom.Position = Vector3.new(0, handle.Size.Y * 0.5, 0)
            UpdateGlowAura(glow, handle)
        end)

        destroyConn = handle.AncestryChanged:Connect(function(_, parent)
            if not parent or not handle:IsDescendantOf(game) or not IsStrictlyLocalBombPart(handle) then
                ClearFlameForHandle(handle)
            end
        end)

        if activeFlames[handle] then
            activeFlames[handle].renderConn = renderConn
            activeFlames[handle].fireConn = WatchBombFire(handle)
            activeFlames[handle].ancConn = destroyConn
        end

        task.spawn(function()
            local fadeInStart = TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
            local fadeInfo    = TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

            local function SafeTween(inst, info, props)
                if inst and inst.Parent and inst:IsDescendantOf(game) then
                    local okTw, tw = pcall(function() return TweenService:Create(inst, info, props) end)
                    if okTw and tw then tw:Play() return tw end
                end
                return nil
            end

            SafeTween(disc, fadeInStart, { Transparency = 0 })
            SafeTween(stripe, fadeInStart, { Transparency = 0.2 })
            for _, p in ipairs(symbol) do
                SafeTween(p, fadeInStart, { Transparency = 0.05 })
            end
            for _, s in ipairs(glow) do
                SafeTween(s.Part, fadeInStart, { Transparency = s.Trans })
            end
            task.wait(0.6)

            while State.DemonflameBombEnabled and activeFlames[handle] and handle.Parent and handle:IsDescendantOf(game) and folder.Parent and IsStrictlyLocalBombPart(handle) do
                SafeTween(disc, fadeInfo, { Transparency = 0.35 })
                SafeTween(stripe, fadeInfo, { Transparency = 0.45 })
                for _, p in ipairs(symbol) do
                    SafeTween(p, fadeInfo, { Transparency = 0.35 })
                end
                for _, s in ipairs(glow) do
                    SafeTween(s.Part, fadeInfo, { Transparency = math.min(0.99, s.Trans + 0.04) })
                end
                task.wait(0.9)

                if not (State.DemonflameBombEnabled and activeFlames[handle] and handle.Parent and handle:IsDescendantOf(game) and folder.Parent and IsStrictlyLocalBombPart(handle)) then break end

                SafeTween(disc, fadeInfo, { Transparency = 0 })
                SafeTween(stripe, fadeInfo, { Transparency = 0.2 })
                for _, p in ipairs(symbol) do
                    SafeTween(p, fadeInfo, { Transparency = 0.05 })
                end
                for _, s in ipairs(glow) do
                    SafeTween(s.Part, fadeInfo, { Transparency = s.Trans })
                end
                task.wait(0.9)
            end

            ClearFlameForHandle(handle)
        end)
    end)
end

local function InspectAndAttach(inst)
    if not AnyBombVisual() then return end
    pcall(function()
        if not inst or not inst.Parent then return end
        if IsOwnedByOtherPlayer(inst) then return end

        if IsFireEffect(inst) and IsLocalPlayerTool(inst) then
            local anc = inst.Parent
            while anc and anc ~= Workspace and anc ~= game do
                local n = anc.Name:lower()
                if n:find("bomb", 1, true) or n:find("timebomb", 1, true) then
                    KillFire(inst)
                    return
                end
                anc = anc.Parent
            end
        end

        local nameLower = inst.Name:lower()
        local parentName = inst.Parent and inst.Parent.Name:lower() or ""

        local isBomb = nameLower:find("bomb")
            or parentName:find("bomb")
            or nameLower == "timebomb"
            or (nameLower == "handle" and (parentName:find("bomb") or parentName:find("time")))

        if not isBomb then return end

        if inst:IsA("BasePart") then
            if inst.Name:lower() == "handle" or isBombName(inst.Name) then
                if State.BombHaloEnabled then AttachAngelicHalo(inst) end
                if State.DemonflameBombEnabled then AttachDemonflame(inst) end
                if State.DeterminedBombEnabled then AttachDeterminedSoul(inst) end
            end
        elseif inst:IsA("Tool") or inst:IsA("Model") then
            local primary = inst:FindFirstChild("Handle") or inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
            if primary then
                if State.BombHaloEnabled then AttachAngelicHalo(primary) end
                if State.DemonflameBombEnabled then AttachDemonflame(primary) end
                if State.DeterminedBombEnabled then AttachDeterminedSoul(primary) end
            end
        end
    end)
end

local function RefreshHalos()
    if not State.BombHaloEnabled then
        ClearAllHalos()
    else
        for handle in pairs(activeHalos) do
            if not IsStrictlyLocalBombPart(handle) then
                ClearHaloForHandle(handle)
            end
        end
    end

    if not State.DemonflameBombEnabled then
        ClearAllFlames()
    else
        for handle in pairs(activeFlames) do
            if not IsStrictlyLocalBombPart(handle) or not IsLocalPlayerTool(handle) then
                ClearFlameForHandle(handle)
            end
        end
    end

    if not State.DeterminedBombEnabled then
        ClearAllSouls()
    else
        for handle in pairs(activeSouls) do
            if not IsStrictlyLocalBombPart(handle) or not IsLocalPlayerTool(handle) then
                ClearSoulForHandle(handle)
            end
        end
    end

    if not AnyBombVisual() then return end

    local char = LocalPlayer.Character
    if char then
        for _, desc in ipairs(char:GetDescendants()) do
            InspectAndAttach(desc)
        end
    end
    local bp = LocalPlayer:FindFirstChild("Backpack")
    if bp then
        for _, desc in ipairs(bp:GetDescendants()) do
            InspectAndAttach(desc)
        end
    end
end

Workspace.DescendantAdded:Connect(InspectAndAttach)
if LocalPlayer then
    LocalPlayer.DescendantAdded:Connect(InspectAndAttach)
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if backpack then backpack.DescendantAdded:Connect(InspectAndAttach) end
    LocalPlayer.CharacterAdded:Connect(function(char)
        ClearAllHalos()
        ClearAllFlames()
        ClearAllSouls()
        char.ChildAdded:Connect(function(child) InspectAndAttach(child) end)
        char.DescendantAdded:Connect(function(desc) InspectAndAttach(desc) end)
    end)
end

-- ╔═════════════════════════════════════════════════════════════════╗
-- ║                    REACH / BOMB PASS                            ║
-- ╚═════════════════════════════════════════════════════════════════╝
local function GetTouchSource(myChar)
    if not myChar then return nil end
    for _, c in ipairs(myChar:GetChildren()) do
        if c:IsA("Tool") then
            local h = c:FindFirstChild("Handle") or c:FindFirstChildOfClass("BasePart")
            if h then return h end
        end
    end
    for _, c in ipairs(myChar:GetChildren()) do
        if c:IsA("BasePart") and (c.Name:lower():find("bomb") or c.Name:lower():find("timebomb")) then return c end
    end
    return myChar:FindFirstChild("RightHand") or myChar:FindFirstChild("Right Arm") or myChar:FindFirstChild("HumanoidRootPart")
end
local remoteCache = {}
local function rebuildCache()
    local list = {}
    for _, o in ipairs(ReplicatedStorage:GetDescendants()) do
        if o:IsA("RemoteEvent") then
            local n = o.Name:lower()
            if n:find("give") or n:find("pass") or n:find("tag") or n:find("transfer") or n:find("bomb") then list[#list + 1] = o end
        end
    end
    remoteCache = list
end
rebuildCache()
task.spawn(function() while true do task.wait(3) rebuildCache() end end)
local lastScan = {}
Players.PlayerRemoving:Connect(function(p) lastScan[p] = nil end)
local function ScanRemotes(target)
    if not State.RemoteBypass or #remoteCache == 0 then return end
    local r = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    for _, o in ipairs(remoteCache) do
        o:FireServer(target)
        if target.Character then
            o:FireServer(target.Character)
            if r then o:FireServer(r) end
        end
    end
end
local REACH_IV = 0.05
local lastReach = 0
RunService.Heartbeat:Connect(function()
    if not State.ServerReachEnabled then return end
    local now = os.clock()
    if now - lastReach < REACH_IV then return end
    lastReach = now
    local myChar = LocalPlayer.Character if not myChar then return end
    local myRoot = myChar:FindFirstChild("HumanoidRootPart") if not myRoot then return end
    local src = GetTouchSource(myChar) if not src then return end
    pcall(function()
        if src:IsA("BasePart") and src.Parent:IsA("Tool") then
            if not src:GetAttribute("OriginalSize") then src:SetAttribute("OriginalSize", src.Size) end
            local tsz = Vector3.new(3.2, 3.2, 3.2)
            if src.Size ~= tsz then src.Size = tsz end
            src.CanCollide = false; src.Massless = true
        end
    end)
    local limit = tonumber(State.ReachDistance) or 9.0
    local myPos = myRoot.Position
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local er = p.Character:FindFirstChild("HumanoidRootPart")
            if er then
                local ep = er.Position
                if (myPos - ep).Magnitude <= limit or (myPos - PredictPosition(er, cachedLead)).Magnitude <= limit then
                    local ls = lastScan[p]
                    if not ls or now - ls > 0.10 then
                        lastScan[p] = now
                        pcall(ScanRemotes, p)
                    end
                    if firetouch then
                        local parts = p.Character:GetChildren()
                        for i = 1, #parts do
                            local pt = parts[i]
                            if pt:IsA("BasePart") then firetouch(src, pt, 0) firetouch(src, pt, 1) end
                        end
                    end
                end
            end
        end
    end
end)

-- ╔═════════════════════════════════════════════════════════════════╗
-- ║                    WALLHOP + ADAPTIVE / RANDOM                  ║
-- ╚═════════════════════════════════════════════════════════════════╝
env.Wallhop_Config = {
    wallCheckDistance = 2.2, requireVertical = true, sampleBand = 1.2, sampleCount = 11,
    seamTolerance = 0.6, directions = 8,
    minAirtime = 0.03, activationDistance = 2.0, requireApproach = true, approachDot = 0.0,
    singlePartFallback = false, fallbackMinCoverage = 0.35, fallbackApproachDot = 0.10,
    requireFreefall = true,
    skipLadders = true, clampHop = true, hopVelocity = 38,
    flickMinDistance = 55, flickMaxDuration = 0.32, flickMinVelocity = 400, flickMaxAge = 0.26,
    jumpCooldownMin = 0.38, jumpCooldownMax = 0.52,
    flickAngleMin = 24, flickAngleMax = 36, flickTowardWall = true, impulseStrength = 5.5,
    mode = "Flick", tapMaxDuration = 0.22, tapMaxDistance = 30,
    randHopJitter = 2.4,
    randImpulseJitter = 0.85,
    randAirtimeJitter = 0.025,
    randAngleExtra = 4.5,
    randMissChance = 0.04,
}
local cfg = env.Wallhop_Config

local SENS = {
    Casual = {
        flickMinDistance = 55, flickMaxDuration = 0.32, flickMinVelocity = 400, flickMaxAge = 0.26,
        singlePartFallback = false, seamTolerance = 0.6, fallbackApproachDot = 0.10, fallbackMinCoverage = 0.35,
        activationDistance = 2.0, wallCheckDistance = 2.2,
        hopVelocity = 38, impulseStrength = 5.5, jumpCooldownMin = 0.38, jumpCooldownMax = 0.52,
    },
    Normal = {
        flickMinDistance = 75, flickMaxDuration = 0.26, flickMinVelocity = 600, flickMaxAge = 0.20,
        singlePartFallback = false, seamTolerance = 0.55, fallbackApproachDot = 0.22, fallbackMinCoverage = 0.40,
        activationDistance = 1.75, wallCheckDistance = 2.2,
        hopVelocity = 40, impulseStrength = 6.0, jumpCooldownMin = 0.40, jumpCooldownMax = 0.55,
    },
    Flashy = {
        flickMinDistance = 100, flickMaxDuration = 0.20, flickMinVelocity = 850, flickMaxAge = 0.15,
        singlePartFallback = false, seamTolerance = 0.45, fallbackApproachDot = 0.32, fallbackMinCoverage = 0.45,
        activationDistance = 1.6, wallCheckDistance = 2.2,
        hopVelocity = 44, impulseStrength = 6.5, jumpCooldownMin = 0.34, jumpCooldownMax = 0.48,
    },
}
local function applySens(level, save)
    local t = SENS[level]
    if not t then return end
    for k, v in pairs(t) do cfg[k] = v end
    State.WallhopSens = level
    if save then SaveConfig() end
end
local function SaveWallhop()
    pcall(function()
        if writefile and makefolder then
            if isfolder and not isfolder("Valencia") then makefolder("Valencia") end
            writefile("Valencia/wallhop.json", HttpService:JSONEncode(cfg))
        end
    end)
end
local function LoadWallhop()
    pcall(function()
        if readfile and isfile and isfile("Valencia/wallhop.json") then
            local d = HttpService:JSONDecode(readfile("Valencia/wallhop.json"))
            if type(d) == "table" then for k, v in pairs(d) do if cfg[k] ~= nil then cfg[k] = v end end end
        end
    end)
end
applySens(State.WallhopSens or "Casual", false)
LoadWallhop()

local charRef, humRef, hrpRef
local lastJumpTime, lastCooldown, airStart = 0, 0.50, 0
local nextMinAirtime = cfg.minAirtime
local consecutiveHops = 0
local flickPending, flickTime = false, 0
local rayParams = RaycastParams.new()
do
    local okr, ft = pcall(function() return Enum.RaycastFilterType.Exclude end)
    rayParams.FilterType = okr and ft or Enum.RaycastFilterType.Blacklist
    rayParams.IgnoreWater = true
    pcall(function() rayParams.RespectCanCollide = true end)
end
local RAY_DIRS = {}
for i = 0, cfg.directions - 1 do
    local a = (i / cfg.directions) * math.pi * 2
    RAY_DIRS[i + 1] = Vector3.new(math.cos(a), 0, math.sin(a))
end
local function normAngle(a) return (a + math.pi) % (2 * math.pi) - math.pi end
local function getYaw(cf) local l = cf.LookVector return math.atan2(-l.X, -l.Z) end
local function rnd(a, b) return a + math.random() * (b - a) end
local function setYaw(yaw)
    local cf, pos = hrpRef.CFrame, hrpRef.CFrame.Position
    local d = normAngle(yaw - getYaw(cf))
    if math.abs(d) < 1e-4 then return end
    local lv, av = hrpRef.AssemblyLinearVelocity, hrpRef.AssemblyAngularVelocity
    hrpRef.CFrame = CFrame.new(pos) * CFrame.Angles(0, d, 0) * (cf - pos)
    hrpRef.AssemblyLinearVelocity, hrpRef.AssemblyAngularVelocity = lv, av
end
local function feetY() return hrpRef.Position.Y - hrpRef.Size.Y * 0.5 - (humRef.HipHeight or 0) end
local function isLadderPart(p)
    if not p then return false end
    local n = p.Name:lower()
    return p:IsA("TrussPart") or n:find("ladder") or n:find("climb")
end
local function isLadder()
    if not charRef then return false end
    if humRef:GetState() == Enum.HumanoidStateType.Climbing then return true end
    local d = Workspace:Raycast(hrpRef.Position, Vector3.new(0, -4, 0), rayParams)
    if d and isLadderPart(d.Instance) then return true end
    for _, dir in ipairs(RAY_DIRS) do
        local r = Workspace:Raycast(hrpRef.Position, dir * 2.6, rayParams)
        if r and isLadderPart(r.Instance) then return true end
    end
    return false
end
local function isWallHit(r, floorPart)
    if not r or not r.Instance then return false end
    local p = r.Instance
    if p == floorPart then return false end
    if not p:IsA("BasePart") or not p.CanCollide then return false end
    if cfg.skipLadders and isLadderPart(p) then return false end
    if cfg.requireVertical and math.abs(r.Normal.Y) >= 0.3 then return false end
    local anc = p
    while anc do
        if anc:IsA("Model") and Players:GetPlayerFromCharacter(anc) then return false end
        anc = anc.Parent
    end
    if math.max(p.Size.X, p.Size.Z) < 1.2 then return false end
    return true
end
local function findSeam(floorPart)
    local origin, fy = hrpRef.Position, feetY()
    local vy = hrpRef.AssemblyLinearVelocity.Y
    local hb = cfg.sampleBand + math.clamp(math.abs(vy) * 0.02, 0, 1.5)
    local n = cfg.sampleCount
    local step = (hb * 2) / (n - 1)
    local fb = nil
    for _, dir in ipairs(RAY_DIRS) do
        local pp, py = nil, nil
        local hits, feetHit = 0, false
        for k = 1, n do
            local y = fy - hb + step * (k - 1)
            local r = Workspace:Raycast(Vector3.new(origin.X, y, origin.Z), dir * cfg.wallCheckDistance, rayParams)
            if isWallHit(r, floorPart) then
                hits += 1
                if math.abs(y - fy) <= step * 0.75 then feetHit = true end
                if pp and r.Instance ~= pp then
                    if math.abs(((py + y) * 0.5) - fy) <= (cfg.seamTolerance + 0.3) then return dir, true end
                end
                pp, py = r.Instance, y
            else
                pp, py = nil, nil
            end
        end
        if cfg.singlePartFallback and not fb and feetHit and hits >= math.max(2, math.ceil(n * cfg.fallbackMinCoverage)) then
            fb = dir
        end
    end
    return fb, false
end

local function GetAdaptiveWallhopParams(dir, isSeam)
    local v = hrpRef and hrpRef.AssemblyLinearVelocity or Vector3.zero
    local hzSpeed = Vector3.new(v.X, 0, v.Z).Magnitude
    local speedFactor = math.clamp(hzSpeed / 24, 0, 1)
    local pingFactor = math.clamp(cachedLead / 0.25, 0, 1)

    local wallDist = cfg.wallCheckDistance
    if hrpRef and dir then
        local probe = Workspace:Raycast(Vector3.new(hrpRef.Position.X, feetY() + 0.2, hrpRef.Position.Z), dir * cfg.wallCheckDistance, rayParams)
        if probe and probe.Distance then
            wallDist = probe.Distance
        end
    end
    local distFactor = math.clamp(1 - (wallDist / math.max(0.5, cfg.wallCheckDistance)), 0, 1)
    local seamBonus = isSeam and 0.14 or 0.0
    local alpha = math.clamp(0.25 + (speedFactor * 0.38) + (distFactor * 0.22) + (pingFactor * 0.10) + seamBonus, 0.2, 1.0)

    local hopVal = cfg.hopVelocity + ((alpha - 0.5) * 6.5)
    local pushVal = cfg.impulseStrength + ((alpha - 0.5) * 2.2)
    local angleBoost = (alpha - 0.35) * 7.5
    local cdScale = 1.08 - (alpha * 0.18)

    return hopVal, pushVal, angleBoost, cdScale
end

local touchInfo = {}
UserInputService.TouchStarted:Connect(function(i)
    touchInfo[i] = { sp = i.Position, t = os.clock(), peak = 0, lm = os.clock(), fired = false }
end)
UserInputService.TouchMoved:Connect(function(i)
    local info = touchInfo[i]
    if not info or info.fired then return end
    local now = os.clock()
    local dtm = now - info.lm
    info.lm = now
    if dtm > 0.004 then
        local sp = i.Delta.Magnitude / dtm
        if sp > info.peak then info.peak = sp end
    end
    if (now - info.t) <= cfg.flickMaxDuration
       and (i.Position - info.sp).Magnitude >= cfg.flickMinDistance
       and info.peak >= cfg.flickMinVelocity then
        info.fired = true; flickPending = true; flickTime = now
    end
end)
UserInputService.TouchEnded:Connect(function(i)
    local info = touchInfo[i]
    touchInfo[i] = nil
    if not info or info.fired then return end
    if cfg.mode == "Tap" then
        local dt = os.clock() - info.t
        if dt <= cfg.tapMaxDuration and (i.Position - info.sp).Magnitude <= cfg.tapMaxDistance then
            flickPending = true
            flickTime = os.clock()
        end
    end
end)

local function snap(dir, angleSpread, pushAmount, angleShift)
    local shift = angleShift or 0
    local minA = math.max(12, cfg.flickAngleMin + shift - angleSpread)
    local maxA = math.max(minA + 2, cfg.flickAngleMax + shift + angleSpread)
    local ang = math.rad(rnd(minA, maxA))
    local side = 1
    if dir then
        local right = hrpRef.CFrame.LookVector:Cross(dir).Y < 0
        side = cfg.flickTowardWall and (right and -1 or 1) or (right and 1 or -1)
    end
    local base = getYaw(hrpRef.CFrame)
    local target = base + (ang * side)
    local outFrames = State.RandomWallhop and math.random(2, 4) or 3
    local inFrames  = State.RandomWallhop and math.random(2, 4) or 3
    task.spawn(function()
        for i = 1, outFrames do
            if not hrpRef or not hrpRef.Parent then return end
            setYaw(base + normAngle(target - base) * (i / outFrames))
            if dir then
                local v = hrpRef.AssemblyLinearVelocity
                hrpRef.AssemblyLinearVelocity = Vector3.new(
                    v.X + dir.X * (pushAmount / outFrames),
                    v.Y,
                    v.Z + dir.Z * (pushAmount / outFrames)
                )
            end
            RunService.RenderStepped:Wait()
        end
        for i = 1, inFrames do
            if not hrpRef or not hrpRef.Parent then return end
            setYaw(target + normAngle(base - target) * (i / inFrames))
            RunService.RenderStepped:Wait()
        end
        if hrpRef and hrpRef.Parent then setYaw(base) end
    end)
end

local function onChar(c)
    charRef = c
    humRef = c:WaitForChild("Humanoid")
    hrpRef = c:WaitForChild("HumanoidRootPart")
    rayParams.FilterDescendantsInstances = { c }
    lastJumpTime, airStart, flickPending, consecutiveHops = 0, 0, false, 0
    if State.FpsUnlockerEnabled then ApplyFpsCap(true) end
    if currentTargetUser and currentTargetUser ~= "" then
        task.spawn(function()
            task.wait(0.5)
            if c and c.Parent then
                ApplyR6Morph(c, currentTargetUser)
            end
        end)
    end
end
LocalPlayer.CharacterAdded:Connect(onChar)
if LocalPlayer.Character then onChar(LocalPlayer.Character) end

RunService.RenderStepped:Connect(function()
    if not hrpRef or not humRef or humRef.Health <= 0 then return end
    if humRef.FloorMaterial == Enum.Material.Air then
        if airStart == 0 then
            airStart = os.clock()
            nextMinAirtime = cfg.minAirtime + (State.RandomWallhop and rnd(0, cfg.randAirtimeJitter) or 0)
        end
    else
        airStart = 0
        consecutiveHops = 0
    end
    if not State.AutoWallhopEnabled then return end
    if cfg.mode ~= "Auto" then
        if not flickPending then return end
        if (os.clock() - flickTime) > cfg.flickMaxAge then flickPending = false return end
    end
    if isLadder() then return end
    if os.clock() - lastJumpTime < lastCooldown then return end
    if airStart == 0 or (os.clock() - airStart) < nextMinAirtime then return end
    if humRef.FloorMaterial ~= Enum.Material.Air then return end
    local st = humRef:GetState()
    if st == Enum.HumanoidStateType.Climbing or st == Enum.HumanoidStateType.Swimming then return end
    if cfg.requireFreefall and st ~= Enum.HumanoidStateType.Freefall then return end

    local fr = Workspace:Raycast(Vector3.new(hrpRef.Position.X, feetY() + 0.15, hrpRef.Position.Z), Vector3.new(0, -2.5, 0), rayParams)
    local floorPart = fr and fr.Instance
    local dir, isSeam = findSeam(floorPart)
    if not dir then return end
    if cfg.activationDistance > 0 then
        local r = Workspace:Raycast(Vector3.new(hrpRef.Position.X, feetY(), hrpRef.Position.Z), dir * cfg.activationDistance, rayParams)
        if not isWallHit(r, floorPart) then return end
    end
    if cfg.requireApproach then
        local v = hrpRef.AssemblyLinearVelocity
        local hz = Vector3.new(v.X, 0, v.Z)
        if isSeam then
            if hz.Magnitude > 1.5 and hz.Unit:Dot(dir) < cfg.approachDot then return end
        else
            if hz.Magnitude <= 1.5 then return end
            if hz.Unit:Dot(dir) < cfg.fallbackApproachDot then return end
        end
    end

    flickPending = false
    lastJumpTime = os.clock()

    local baseHop, basePush, angleShift, cdScale = cfg.hopVelocity, cfg.impulseStrength, 0, 1
    if State.AdaptiveWallhopEnabled then
        baseHop, basePush, angleShift, cdScale = GetAdaptiveWallhopParams(dir, isSeam)
    end

    local spread = State.RandomWallhop and cfg.randAngleExtra or 0
    local push   = basePush + (State.RandomWallhop and rnd(-cfg.randImpulseJitter, cfg.randImpulseJitter) or 0)
    local hopCap = baseHop + (State.RandomWallhop and rnd(-cfg.randHopJitter, cfg.randHopJitter) or 0)
    local cdExtra = State.RandomWallhop and rnd(0, 0.08) or 0
    lastCooldown = (rnd(cfg.jumpCooldownMin, cfg.jumpCooldownMax) * cdScale) + cdExtra

    if State.RandomWallhop and consecutiveHops >= 2 and math.random() < cfg.randMissChance then
        consecutiveHops = 0
        snap(dir, spread, push * 0.45, angleShift)
        return
    end

    consecutiveHops += 1
    snap(dir, spread, push, angleShift)
    humRef:ChangeState(Enum.HumanoidStateType.Jumping)

    if cfg.clampHop and hrpRef then
        local rt = hrpRef
        local v = rt.AssemblyLinearVelocity
        if v.Y > hopCap then rt.AssemblyLinearVelocity = Vector3.new(v.X, hopCap, v.Z) end
        RunService.RenderStepped:Once(function()
            if rt and rt.Parent then
                local v2 = rt.AssemblyLinearVelocity
                if v2.Y > hopCap then rt.AssemblyLinearVelocity = Vector3.new(v2.X, hopCap, v2.Z) end
            end
        end)
    end
end)

-- ╔═════════════════════════════════════════════════════════════════╗
-- ║                    SPEED / ANTI-ICE / ANTI-FLING                ║
-- ╚═════════════════════════════════════════════════════════════════╝
local function ResetSpeed()
    if LocalPlayer.Character then
        local h = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if h then h.WalkSpeed = 16 end
    end
end
RunService.RenderStepped:Connect(function(dt)
    if State.SpeedEnabled and LocalPlayer.Character then
        local h = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        local r = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if h and r and h.Health > 0 then
            local tgt = (State.SpeedMode == "Legit") and math.clamp(tonumber(State.LegitSpeed) or 16.5, 16, 17.2) or State.BlatantSpeed
            if h.WalkSpeed ~= tgt then h.WalkSpeed = tgt end
            if h.MoveDirection.Magnitude > 0 and tgt > 16 then
                r.CFrame = r.CFrame + (h.MoveDirection * ((tgt - 16) * dt))
            end
        end
    end
end)
local HighFric = PhysicalProperties.new(1, 100, 0, 100, 0)
local IceMat = {[Enum.Material.Ice] = true, [Enum.Material.Glacier] = true}
task.spawn(function()
    for _, o in ipairs(Workspace:GetDescendants()) do
        if o:IsA("BasePart") and (IceMat[o.Material] or o.Name:lower():find("ice")) then
            pcall(function() o.CustomPhysicalProperties = HighFric end)
        end
    end
end)
RunService.Stepped:Connect(function()
    if State.AntiIceEnabled and LocalPlayer.Character then
        local h = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        local r = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if h and r then
            h:SetStateEnabled(Enum.HumanoidStateType.Slipping, false)
            if h.MoveDirection.Magnitude == 0 and IceMat[h.FloorMaterial] then
                r.AssemblyLinearVelocity = Vector3.new(0, r.AssemblyLinearVelocity.Y, 0)
            end
        end
    end
    if State.AntiFlingEnabled and LocalPlayer.Character then
        local r = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if r then
            if r.AssemblyLinearVelocity.Magnitude > 100 then r.AssemblyLinearVelocity = Vector3.zero end
            if r.AssemblyAngularVelocity.Magnitude > 100 then r.AssemblyAngularVelocity = Vector3.zero end
        end
    end
end)
task.spawn(function()
    while true do
        task.wait(0.10)
        if State.HitboxEnabled and (tonumber(State.HitboxSize) or 1) > 1 then
            RefreshAll()
        else
            RestoreAll()
            if State.HitboxMode == "Adaptive" then
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer and p.Character then
                        EnforceNonCollideOnCharacter(p.Character)
                    end
                end
                EnforceBotsNonCollide()
            end
        end
        RefreshHalos()
    end
end)
LocalPlayer.CharacterAdded:Connect(function() RestoreAll() ResetSpeed() ClearAllHalos() ClearAllFlames() ClearAllSouls() end)

-- ╔═════════════════════════════════════════════════════════════════╗
-- ║                        BUILD NOCTURNE UI                        ║
-- ╚═════════════════════════════════════════════════════════════════╝
local Hud = ValenciaLib:CreateWindow()

local function safeAdd(fn, ...)
    local okCall, res = pcall(fn, ...)
    if not okCall then
        warn("[Valencia UI] " .. tostring(res))
        return nil
    end
    return res
end

local function applyMobileStreamProof(enabled)
    State.MobileStreamProof = enabled
    streamProofActive = enabled

    if Hud.DockBtn then Hud.DockBtn.Visible = not enabled end
    if Hud.RecoverDot then Hud.RecoverDot.Visible = enabled end

    if enabled then
        clearAllToasts()
        if Hud.SetOpen then Hud.SetOpen(false) end
    else
        if Hud.SetOpen then Hud.SetOpen(true) end
    end

    RestoreAll()
    RefreshAll()
    SaveConfig()
end

do
    local lastDotTap = 0
    Hud.RecoverDot.Activated:Connect(function()
        local now = os.clock()
        if now - lastDotTap <= 0.65 then
            lastDotTap = 0
            if ui.streamProof then
                ui.streamProof:Set(false, false)
            else
                applyMobileStreamProof(false)
            end
            ValenciaLib:Notify("VALENCIA", "Stream proof disabled.", 1.6, true)
        else
            lastDotTap = now
        end
    end)
end

local Combat = Hud:AddTab("Combat")
safeAdd(Combat.AddSection, Combat, "Targeting")
safeAdd(Combat.AddTelemetry, Combat)
ui.hb = safeAdd(Combat.AddToggle, Combat, "Hitbox Expander", State.HitboxEnabled, function(s)
    State.HitboxEnabled = s; RefreshAll(); SaveConfig()
end)
ui.mode = safeAdd(Combat.AddDropdown, Combat, "Mode", {"Adaptive", "Static"}, State.HitboxMode, function(v)
    State.HitboxMode = v
    if v == "Adaptive" then State.HitboxCollide = false end
    RestoreAll(); RefreshAll(); SaveConfig()
end)
ui.ceil = safeAdd(Combat.AddSlider, Combat, "Ceiling", 1, 15, State.HitboxSize, 1, function(v)
    State.HitboxSize = v; RefreshAll(); SaveConfig()
end)
ui.target = safeAdd(Combat.AddDropdown, Combat, "Parts", {"Arms Only", "Head & Arms Only", "All Body Parts & Limbs", "Limbs Only", "HumanoidRootPart", "Head"}, State.TargetPart, function(v)
    State.TargetPart = v; RestoreAll(); RefreshAll(); SaveConfig()
end)
safeAdd(Combat.AddSection, Combat, "Visuals & Privacy")
ui.streamProof = safeAdd(Combat.AddToggle, Combat, "Stream Proof (Mobile)", State.MobileStreamProof, function(s)
    applyMobileStreamProof(s)
end)
safeAdd(Combat.AddToggle, Combat, "Streamer (hide limbs)", State.StreamerMode, function(s)
    State.StreamerMode = s; RestoreAll(); RefreshAll(); SaveConfig()
end)
safeAdd(Combat.AddToggle, Combat, "Force Invisible", State.ForceInvisible, function(s)
    State.ForceInvisible = s; RestoreAll(); RefreshAll(); SaveConfig()
end)
safeAdd(Combat.AddSection, Combat, "Reach")
ui.reachBypass = safeAdd(Combat.AddToggle, Combat, "Bomb Pass Bypass", State.ServerReachEnabled, function(s)
    State.ServerReachEnabled = s; SaveConfig()
end)
ui.reachDist = safeAdd(Combat.AddSlider, Combat, "Reach Distance", 3, 15, State.ReachDistance, 1, function(v)
    State.ReachDistance = v; SaveConfig()
end)

local Move = Hud:AddTab("Movement")
safeAdd(Move.AddSection, Move, "Wallhop")
ui.whMode = safeAdd(Move.AddDropdown, Move, "Mode", {"Flick", "Tap", "Auto"}, cfg.mode, function(v)
    cfg.mode = v; SaveWallhop()
    ValenciaLib:Notify("VALENCIA", "Mode: " .. v, 1.6)
end)
ui.whSens = safeAdd(Move.AddDropdown, Move, "Sensitivity", {"Casual", "Normal", "Flashy"}, State.WallhopSens, function(v)
    applySens(v, true)
    ValenciaLib:Notify("VALENCIA", "Sensitivity: " .. v, 1.6)
end)
ui.autoWh = safeAdd(Move.AddToggle, Move, "Auto Wallhop", State.AutoWallhopEnabled, function(s)
    State.AutoWallhopEnabled = s; SaveConfig()
end)
ui.adaptWh = safeAdd(Move.AddToggle, Move, "Adaptive Wallhop", State.AdaptiveWallhopEnabled, function(s)
    State.AdaptiveWallhopEnabled = s; SaveConfig()
end)
ui.randWh = safeAdd(Move.AddToggle, Move, "Random Wallhop", State.RandomWallhop, function(s)
    State.RandomWallhop = s; SaveConfig()
end)
safeAdd(Move.AddSection, Move, "Customization")
safeAdd(Move.AddSlider, Move, "Flick Distance", 30, 150, cfg.flickMinDistance, 0, function(v)
    cfg.flickMinDistance = v; SaveWallhop()
end)
safeAdd(Move.AddSlider, Move, "Flick Speed", 100, 1200, cfg.flickMinVelocity, 0, function(v)
    cfg.flickMinVelocity = v; SaveWallhop()
end)
safeAdd(Move.AddSlider, Move, "Grace Window", 0.10, 0.60, cfg.flickMaxAge, 2, function(v)
    cfg.flickMaxAge = v; SaveWallhop()
end)
safeAdd(Move.AddSlider, Move, "Hop Strength", 20, 70, cfg.hopVelocity, 0, function(v)
    cfg.hopVelocity = v; SaveWallhop()
end)
safeAdd(Move.AddSlider, Move, "Side Push", 0, 14, cfg.impulseStrength, 1, function(v)
    cfg.impulseStrength = v; SaveWallhop()
end)
safeAdd(Move.AddSlider, Move, "Activation Dist", 1.0, 3.0, cfg.activationDistance, 1, function(v)
    cfg.activationDistance = v; SaveWallhop()
end)
safeAdd(Move.AddSlider, Move, "Cooldown", 0.20, 0.80, cfg.jumpCooldownMin, 2, function(v)
    cfg.jumpCooldownMin = v
    cfg.jumpCooldownMax = v + 0.12
    SaveWallhop()
end)
safeAdd(Move.AddButton, Move, "Reset to Sensitivity", function()
    applySens(State.WallhopSens or "Casual", true)
    SaveWallhop()
    ValenciaLib:Notify("VALENCIA", "Wallhop reset.", 1.6)
end)
safeAdd(Move.AddSection, Move, "Physics")
safeAdd(Move.AddToggle, Move, "FPS Unlocker", State.FpsUnlockerEnabled, function(s)
    State.FpsUnlockerEnabled = s
    local okCap = ApplyFpsCap(s)
    SaveConfig()
    ValenciaLib:Notify("VALENCIA", s and (okCap and "FPS cap set to 0 (unlocked)." or "FPS unlocker applied.") or "FPS cap set to 60.", 1.8)
end)
safeAdd(Move.AddToggle, Move, "Anti-Ice", State.AntiIceEnabled, function(s)
    State.AntiIceEnabled = s; SaveConfig()
end)
safeAdd(Move.AddToggle, Move, "Anti-Fling", State.AntiFlingEnabled, function(s)
    State.AntiFlingEnabled = s; SaveConfig()
end)

local Visuals = Hud:AddTab("Visuals")
safeAdd(Visuals.AddSection, Visuals, "Camera")
safeAdd(Visuals.AddToggle, Visuals, "Stretched Res", State.StretchedResEnabled, function(s)
    State.StretchedResEnabled = s; SaveConfig()
end)
ui.stretch = safeAdd(Visuals.AddSlider, Visuals, "Stretched Res", 0.65, 1.20, State.StretchedRes, 2, function(v)
    State.StretchedRes = v
    env.Resolution[".gg/scripters"] = v
    SaveConfig()
end)
safeAdd(Visuals.AddSection, Visuals, "Bomb")
ui.bombHalo = safeAdd(Visuals.AddToggle, Visuals, "Bomb Halo", State.BombHaloEnabled, function(s)
    State.BombHaloEnabled = s
    RefreshHalos()
    SaveConfig()
end)
ui.demonflame = safeAdd(Visuals.AddToggle, Visuals, "Demonflame Bomb", State.DemonflameBombEnabled, function(s)
    State.DemonflameBombEnabled = s
    RefreshHalos()
    SaveConfig()
end)
ui.determinedBomb = safeAdd(Visuals.AddToggle, Visuals, "Determined Bomb", State.DeterminedBombEnabled, function(s)
    State.DeterminedBombEnabled = s
    RefreshHalos()
    SaveConfig()
end)
safeAdd(Visuals.AddSection, Visuals, "Morph")
ui.morphBox = safeAdd(Visuals.AddInput, Visuals, "Morph Target", "username", State.MorphUsername, function(txt)
    State.MorphUsername = tostring(txt or ""):gsub("%s+", "")
    SaveConfig()
    if State.MorphUsername ~= "" and LocalPlayer.Character then
        ApplyR6Morph(LocalPlayer.Character, State.MorphUsername)
    end
end)
safeAdd(Visuals.AddButton, Visuals, "Apply Morph", function()
    local targetName = ui.morphBox and ui.morphBox:Get() or State.MorphUsername
    targetName = tostring(targetName or ""):gsub("%s+", "")
    State.MorphUsername = targetName
    SaveConfig()
    if targetName == "" then
        ValenciaLib:Notify("VALENCIA", "Enter a username first.", 2)
        return
    end
    if LocalPlayer.Character then
        ApplyR6Morph(LocalPlayer.Character, targetName)
    end
end)
safeAdd(Visuals.AddButton, Visuals, "Reset Morph", function()
    ResetMorph()
end)

local Set = Hud:AddTab("Settings")
safeAdd(Set.AddSection, Set, "Speed")
ui.speed = safeAdd(Set.AddToggle, Set, "Speed Boost", State.SpeedEnabled, function(s)
    State.SpeedEnabled = s; if not s then ResetSpeed() end; SaveConfig()
end)
ui.speedMode = safeAdd(Set.AddDropdown, Set, "Speed Mode", {"Legit", "Blatant"}, State.SpeedMode, function(v)
    State.SpeedMode = v; SaveConfig()
end)
ui.legitSpeed = safeAdd(Set.AddSlider, Set, "Legit Speed", 16.0, 17.2, State.LegitSpeed, 1, function(v)
    State.LegitSpeed = v; SaveConfig()
end)
ui.blatantSpeed = safeAdd(Set.AddSlider, Set, "Blatant Speed", 25, 100, State.BlatantSpeed, 1, function(v)
    State.BlatantSpeed = v; SaveConfig()
end)

local Configs = Hud:AddTab("Configs")
safeAdd(Configs.AddSection, Configs, "Presets")
safeAdd(Configs.AddButton, Configs, "Golden (Top 1 Global DD)", function()
    if ui.hb then ui.hb:Set(true) end
    if ui.mode then ui.mode:Set("Adaptive") end
    if ui.ceil then ui.ceil:Set(2.15) end
    if ui.target then ui.target:Set("Arms Only") end
    if ui.whMode then ui.whMode:Set("Flick") end
    if ui.whSens then ui.whSens:Set("Normal") end
    applySens("Normal", false)
    if ui.autoWh then ui.autoWh:Set(true) end
    if ui.adaptWh then ui.adaptWh:Set(true) end
    if ui.randWh then ui.randWh:Set(true) end
    if ui.speedMode then ui.speedMode:Set("Legit") end
    if ui.legitSpeed then ui.legitSpeed:Set(16.5) end
    SaveConfig(); SaveWallhop(); ValenciaLib:Notify("VALENCIA", "Preset: Golden (Top 1 Global DD)", 2.2)
end)
safeAdd(Configs.AddButton, Configs, "Golden (Top 1 Global) Flats", function()
    if ui.hb then ui.hb:Set(true) end
    if ui.mode then ui.mode:Set("Adaptive") end
    if ui.ceil then ui.ceil:Set(1.45) end
    if ui.target then ui.target:Set("Arms Only") end
    if ui.whSens then ui.whSens:Set("Casual") end
    applySens("Casual", false)
    if ui.autoWh then ui.autoWh:Set(false) end
    State.AutoWallhopEnabled = false
    if ui.adaptWh then ui.adaptWh:Set(true) end
    if ui.randWh then ui.randWh:Set(true) end
    if ui.speedMode then ui.speedMode:Set("Legit") end
    if ui.legitSpeed then ui.legitSpeed:Set(16.5) end
    SaveConfig(); SaveWallhop(); ValenciaLib:Notify("VALENCIA", "Preset: Golden (Top 1 Global) Flats", 2.2)
end)
safeAdd(Configs.AddButton, Configs, "Closet (default)", function()
    if ui.hb then ui.hb:Set(false) end
    if ui.mode then ui.mode:Set("Adaptive") end
    if ui.ceil then ui.ceil:Set(1.8) end
    if ui.target then ui.target:Set("Arms Only") end
    if ui.adaptWh then ui.adaptWh:Set(true) end
    if ui.randWh then ui.randWh:Set(true) end
    applySens("Casual", true)
    SaveConfig(); SaveWallhop(); ValenciaLib:Notify("VALENCIA", "Preset: closet", 2)
end)
safeAdd(Configs.AddButton, Configs, "Double Decker (dd)", function()
    if ui.hb then ui.hb:Set(true) end
    if ui.mode then ui.mode:Set("Adaptive") end
    if ui.ceil then ui.ceil:Set(2.2) end
    if ui.target then ui.target:Set("Arms Only") end
    if ui.adaptWh then ui.adaptWh:Set(true) end
    if ui.randWh then ui.randWh:Set(true) end
    SaveConfig(); SaveWallhop(); ValenciaLib:Notify("VALENCIA", "Preset: double decker (dd)", 2)
end)
safeAdd(Configs.AddButton, Configs, "Flats / No Jump", function()
    if ui.hb then ui.hb:Set(true) end
    if ui.mode then ui.mode:Set("Adaptive") end
    if ui.ceil then ui.ceil:Set(1.45) end
    if ui.target then ui.target:Set("Arms Only") end
    if ui.adaptWh then ui.adaptWh:Set(true) end
    if ui.randWh then ui.randWh:Set(true) end
    applySens("Casual", true)
    SaveConfig(); SaveWallhop(); ValenciaLib:Notify("VALENCIA", "Preset: flats", 2)
end)
safeAdd(Configs.AddButton, Configs, "Suspended", function()
    if ui.hb then ui.hb:Set(true) end
    if ui.mode then ui.mode:Set("Adaptive") end
    if ui.ceil then ui.ceil:Set(2.0) end
    if ui.target then ui.target:Set("Arms Only") end
    if ui.autoWh then ui.autoWh:Set(false) end
    State.AutoWallhopEnabled = false
    SaveConfig(); SaveWallhop(); ValenciaLib:Notify("VALENCIA", "Preset: suspended (no wallhop)", 2)
end)
safeAdd(Configs.AddSection, Configs, "Cosmetics")
safeAdd(Configs.AddButton, Configs, "Demonflame (visual)", function()
    if ui.bombHalo then ui.bombHalo:Set(false) end
    State.BombHaloEnabled = false
    if ui.determinedBomb then ui.determinedBomb:Set(false) end
    State.DeterminedBombEnabled = false
    if ui.demonflame then ui.demonflame:Set(true) end
    State.DemonflameBombEnabled = true
    RefreshHalos(); SaveConfig()
    ValenciaLib:Notify("VALENCIA", "Preset: demonflame", 2)
end)
safeAdd(Configs.AddButton, Configs, "Angel Halo (visual)", function()
    if ui.demonflame then ui.demonflame:Set(false) end
    State.DemonflameBombEnabled = false
    if ui.determinedBomb then ui.determinedBomb:Set(false) end
    State.DeterminedBombEnabled = false
    if ui.bombHalo then ui.bombHalo:Set(true) end
    State.BombHaloEnabled = true
    RefreshHalos(); SaveConfig()
    ValenciaLib:Notify("VALENCIA", "Preset: angel halo", 2)
end)
safeAdd(Configs.AddSection, Configs, "File")
safeAdd(Configs.AddButton, Configs, "Save Config", function()
    SaveConfig(); SaveWallhop(); ValenciaLib:Notify("VALENCIA", "Saved.", 1.6)
end)

RefreshHalos()

if currentTargetUser and currentTargetUser ~= "" and LocalPlayer.Character then
    task.spawn(function()
        task.wait(1.0)
        if LocalPlayer.Character then
            ApplyR6Morph(LocalPlayer.Character, currentTargetUser)
        end
    end)
end

if State.MobileStreamProof then
    applyMobileStreamProof(true)
else
    ValenciaLib:Notify("VALENCIA",
        "Nocturne 2.6 ready · " ..
        (fflagLive and (fflagCount .. " fflags active.") or "FFlags exported."), 3.2)
end