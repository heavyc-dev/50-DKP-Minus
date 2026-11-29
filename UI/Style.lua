-- Shared look. Everything here is built from the game's own art, fonts and
-- frame templates (tooltip borders, dialog boxes, panel buttons, the spellbook
-- frame), referenced by path. The only art the addon ships is its own icon.
--
-- Templates are created through pcall with a plain fallback, so a client that
-- lacks one still gets a working (if plainer) widget.
local _, ns = ...
local S = {}
ns.Style = S

S.TEX = {
    tooltipBg = "Interface\\Tooltips\\UI-Tooltip-Background",
    tooltipBorder = "Interface\\Tooltips\\UI-Tooltip-Border",
    dialogBg = "Interface\\DialogFrame\\UI-DialogBox-Background",
    dialogBorder = "Interface\\DialogFrame\\UI-DialogBox-Border",
    dialogHeader = "Interface\\DialogFrame\\UI-DialogBox-Header",
    rowHighlight = "Interface\\QuestFrame\\UI-QuestTitleHighlight",
    ring = "Interface\\Minimap\\MiniMap-TrackingBorder",
    ringHighlight = "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight",
    circleMask = "Interface\\CharacterFrame\\TempPortraitAlphaMask",
    slot = "Interface\\Buttons\\UI-Quickslot2",
    squareHighlight = "Interface\\Buttons\\ButtonHilight-Square",
    checkHighlight = "Interface\\Buttons\\CheckButtonHilight",
    mouseHighlight = "Interface\\Buttons\\UI-Common-MouseHilight",
    pageArrow = "Interface\\Buttons\\UI-SpellbookIcon-",     -- .. "PrevPage-Up" etc.
    bookPanel = "Interface\\Spellbook\\UI-SpellbookPanel-",  -- .. "TopLeft" etc.
    bookTab = "Interface\\SpellBook\\SpellBook-SkillLineTab",
}

-- Text colours for writing on the book's parchment, where the usual bright
-- chat colours would wash out.
S.INK = { 0.18, 0.12, 0.06 }
S.INK_FAINT = { 0.38, 0.28, 0.16 }
S.INK_RED = { 0.60, 0.05, 0.04 }

local TIER_INK = {
    [5] = { 0.36, 0.30, 0.24 }, [50] = { 0.05, 0.42, 0.10 }, [100] = { 0.10, 0.28, 0.58 },
    [250] = { 0.42, 0.16, 0.58 }, [500] = { 0.70, 0.28, 0.00 },
}
function S.TierInk(fine)
    local c = TIER_INK[ns.TierOf(fine).fine]
    return c[1], c[2], c[3]
end

-- The tier's item-quality colour, for text and borders on dark backgrounds.
function S.TierColor(fine)
    local hex = ns.TierOf(fine).color
    return tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, tonumber(hex:sub(7, 8), 16) / 255
end

---------------------------------------------------------------------------
-- Frames and backdrops
---------------------------------------------------------------------------

-- CreateFrame with a template that may not exist: returns frame, usedTemplate.
function S.Template(kind, name, parent, template)
    if template then
        local ok, frame = pcall(CreateFrame, kind, name, parent, template)
        if ok and frame then return frame, true end
    end
    return CreateFrame(kind, name, parent), false
end

-- A frame that can carry a backdrop.
function S.Frame(kind, name, parent)
    return (S.Template(kind, name, parent, "BackdropTemplate"))
end

-- A dark panel with a hairline border that needs no template.
local function Skin(frame, alpha)
    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.05, 0.06, 0.08, alpha or 0.92)
    local function Edge(p1, p2, w, h)
        local t = frame:CreateTexture(nil, "BORDER")
        t:SetColorTexture(0, 0, 0, 1)
        t:SetPoint(p1)
        t:SetPoint(p2)
        if w then t:SetWidth(w) else t:SetHeight(h) end
    end
    Edge("TOPLEFT", "TOPRIGHT", nil, 1)
    Edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
    Edge("TOPLEFT", "BOTTOMLEFT", 1, nil)
    Edge("TOPRIGHT", "BOTTOMRIGHT", 1, nil)
end

local function Backdrop(frame, definition)
    if type(frame.SetBackdrop) ~= "function" then return false end
    return (pcall(frame.SetBackdrop, frame, definition))
end

-- The game tooltip's look: dark blue-black fill, thin rounded border.
function S.Tooltip(frame, alpha)
    local ok = Backdrop(frame, {
        bgFile = S.TEX.tooltipBg, edgeFile = S.TEX.tooltipBorder,
        tile = true, tileSize = 16, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    if ok then
        frame:SetBackdropColor(0.09, 0.09, 0.19, alpha or 0.95)
        frame:SetBackdropBorderColor(1, 1, 1, 1)
    else
        Skin(frame, alpha)
    end
end

function S.BorderColor(frame, r, g, b)
    if type(frame.SetBackdropBorderColor) == "function" then
        pcall(frame.SetBackdropBorderColor, frame, r, g, b, 1)
    end
end

-- The classic dialog box: thick gold-trimmed border and a title plate.
function S.Dialog(frame, title)
    local ok = Backdrop(frame, {
        bgFile = S.TEX.dialogBg, edgeFile = S.TEX.dialogBorder,
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    if not ok then Skin(frame, 0.96) end
    if title then
        local header = frame:CreateTexture(nil, "ARTWORK")
        header:SetTexture(S.TEX.dialogHeader)
        header:SetSize(320, 64)
        header:SetPoint("TOP", 0, 12)
        local text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        text:SetPoint("TOP", header, "TOP", 0, -14)
        text:SetText(title)
    end
end

---------------------------------------------------------------------------
-- Widgets
---------------------------------------------------------------------------

-- The red panel button.
function S.Button(parent, label, width, height, onClick)
    local button, templated = S.Template("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width or 100, height or 22)
    if templated then
        button:SetText(label)
    else
        Skin(button, 0.6)
        local text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("CENTER")
        text:SetText(label)
        function button:SetText(value) text:SetText(value) end
    end
    if onClick then button:SetScript("OnClick", onClick) end
    return button
end

-- The round red X.
function S.Close(parent, onClick)
    local button, templated = S.Template("Button", nil, parent, "UIPanelCloseButton")
    if not templated then
        button:SetSize(24, 24)
        local text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        text:SetPoint("CENTER")
        text:SetText("x")
    end
    button:SetScript("OnClick", onClick)
    return button
end

-- A check box with a label to its right. `button.label` is the font string.
function S.Check(parent, label)
    local button, templated = S.Template("CheckButton", nil, parent, "UICheckButtonTemplate")
    button:SetSize(22, 22)
    local text = button.Text
    if type(text) ~= "table" then text = button.text end
    if type(text) ~= "table" then
        text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("LEFT", button, "RIGHT", 2, 0)
    end
    if text.SetFontObject and _G.GameFontHighlightSmall then text:SetFontObject(_G.GameFontHighlightSmall) end
    text:SetText(label)
    button.label = text
    if not templated then
        local box = button:CreateTexture(nil, "BACKGROUND")
        box:SetAllPoints()
        box:SetColorTexture(1, 1, 1, 0.15)
        local tick = button:CreateTexture(nil, "OVERLAY")
        tick:SetPoint("TOPLEFT", 5, -5)
        tick:SetPoint("BOTTOMRIGHT", -5, 5)
        tick:SetColorTexture(1, 0.82, 0, 1)
        local state = false
        function button:SetChecked(checked)
            state = checked and true or false
            tick:SetShown(state)
        end
        function button:GetChecked() return state end
        button:HookScript("PreClick", function(self) self:SetChecked(not state) end)
    end
    -- Let a click on the label count too, but no further than the label: a
    -- wider area would cover whatever sits beside it.
    if button.SetHitRectInsets then
        local width = text.GetStringWidth and text:GetStringWidth()
        if type(width) ~= "number" or width <= 0 then width = 180 end
        button:SetHitRectInsets(0, -(width + 4), 0, 0)
    end
    return button
end

-- The golden highlight bar used by quest and trainer lists.
function S.RowHighlight(button)
    local texture = button:CreateTexture(nil, "HIGHLIGHT")
    texture:SetTexture(S.TEX.rowHighlight)
    texture:SetBlendMode("ADD")
    texture:SetAllPoints()
    texture:SetVertexColor(1, 0.82, 0, 0.6)
    return texture
end

-- Clips `texture` to a circle with the portrait mask.
function S.Round(parent, texture)
    if not parent.CreateMaskTexture then return end
    local ok, mask = pcall(parent.CreateMaskTexture, parent)
    if ok and mask then
        mask:SetTexture(S.TEX.circleMask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(texture)
        texture:AddMaskTexture(mask)
    end
end

-- An icon inside the action-button frame art.
function S.Icon(parent, size, icon)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(size, size)
    local texture = holder:CreateTexture(nil, "ARTWORK")
    texture:SetAllPoints()
    texture:SetTexture(icon)
    local art = holder:CreateTexture(nil, "OVERLAY")
    art:SetTexture(S.TEX.slot)
    art:SetSize(size * 64 / 37, size * 64 / 37)
    art:SetPoint("CENTER", 0, -1)
    return holder
end

---------------------------------------------------------------------------
-- Text
---------------------------------------------------------------------------

-- Dark ink, no drop shadow: for text written straight on parchment.
function S.Ink(fontString, colour)
    local c = colour or S.INK
    fontString:SetTextColor(c[1], c[2], c[3])
    fontString:SetShadowColor(0, 0, 0, 0)
    return fontString
end

-- The quest log's heading font is the game's own "writing on parchment" face,
-- and already follows the client's locale.
local PAGE_FONTS = {
    title = _G.QuestTitleFont and "QuestTitleFont" or "GameFontNormalLarge",
    name = "GameFontNormal",
    body = "GameFontHighlight",
    small = "GameFontHighlightSmall",
}

-- A left-aligned ink font string. kind: "title", "name", "body" or "small".
function S.Page(parent, kind, colour)
    local fs = parent:CreateFontString(nil, "OVERLAY", PAGE_FONTS[kind] or PAGE_FONTS.body)
    fs:SetJustifyH("LEFT")
    return S.Ink(fs, colour)
end

-- Same face, another size.
function S.Resize(fontString, size)
    local path, _, flags = fontString:GetFont()
    if type(path) == "string" then fontString:SetFont(path, size, type(flags) == "string" and flags or "") end
    return fontString
end

-- A thin ink rule.
function S.Rule(parent, alpha)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetColorTexture(S.INK[1], S.INK[2], S.INK[3], alpha or 0.35)
    t:SetHeight(1)
    return t
end

---------------------------------------------------------------------------
-- Sounds
---------------------------------------------------------------------------
local SOUNDS = {
    open = { "IG_SPELLBOOK_OPEN", 829 },
    close = { "IG_SPELLBOOK_CLOSE", 830 },
    page = { "IG_ABILITY_PAGE_TURN", 836 },
    click = { "IG_MAINMENU_OPTION_CHECKBOX_ON", 856 },
}

function S.Sound(which)
    local sound = SOUNDS[which]
    if sound and PlaySound then
        pcall(PlaySound, (SOUNDKIT and SOUNDKIT[sound[1]]) or sound[2])
    end
end
