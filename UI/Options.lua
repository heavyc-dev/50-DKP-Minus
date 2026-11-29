-- Options window (the classic dialog box with the game's own check boxes and
-- panel buttons), plus the minimap button.
local _, ns = ...
local O = {}
ns.Options = O
local S = ns.Style

local CHECKS = {
    { "heraldGuild", "Announce fines in guild chat" },
    { "heraldParty", "Announce fines in party / raid chat (only when earned in a group)" },
    { "pettyPublic", "Also announce Petty (-5) fines" },
    { "quiet", "Quiet mode: announce nothing, answer no whispers" },
    { "whisper", "Answer !dkp and !shame (whisper, or \"!dkp YourName\" in group / guild)" },
    { "toast", "Show the toast" },
    { "sound", "Play the toast sound" },
    { "tooltip", "Show other users' balance on their tooltip" },
    { "ownTooltip", "Show your balance on your own tooltip" },
    { "repeatable", "Repeatable fines: some feats fine you again (max once an hour)" },
    { "experimental", "Unverified feats: enable C-rated feats that may not work on Forever" },
}
local TIER_STEPS = { 50, 100, 250, 500 }
local SHARE_STEPS = { "SAY", "GENERAL", "GUILD", "PARTY" }
local ROW = 22

local frame
local changed = false
local function Changed() changed = true end

local function Check(label, x, y, get, set)
    local cb = S.Check(frame, label)
    cb:SetPoint("TOPLEFT", x, y)
    cb:SetScript("OnShow", function(self) self:SetChecked(get()) end)
    cb:SetScript("OnClick", function(self)
        set(self:GetChecked() and true or false)
        S.Sound("click")
        Changed()
    end)
    cb:SetChecked(get())
    return cb
end

-- A label with a value button to its right; click steps forward, right-click back.
local function Cycle(x, y, width, steps, key, label, format)
    local text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("TOPLEFT", x, y - 5)
    text:SetText(label)
    local b = S.Button(frame, "", width, 20)
    b:SetPoint("LEFT", text, "RIGHT", 6, 0)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local function Update() b:SetText(format(ns.settings[key])) end
    b:SetScript("OnShow", Update)
    b:SetScript("OnClick", function(_, mouse)
        local at = 1
        for i, v in ipairs(steps) do if v == ns.settings[key] then at = i end end
        ns.settings[key] = steps[(at - 1 + (mouse == "RightButton" and -1 or 1)) % #steps + 1]
        S.Sound("click")
        Update()
        Changed()
    end)
    Update()
    return b
end

local function UrlPopup(title, url)
    StaticPopupDialogs.FIFTYDKPMINUS_URL = StaticPopupDialogs.FIFTYDKPMINUS_URL or {
        text = "%s\nCopy this link (Ctrl+C):",
        button1 = OKAY or "Okay", hasEditBox = true, editBoxWidth = 320,
        OnShow = function(self, data)
            local box = self.editBox or self.EditBox or (self.GetEditBox and self:GetEditBox())
            if box then box:SetText(data or "") box:HighlightText() box:SetFocus() end
        end,
        EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    }
    StaticPopup_Show("FIFTYDKPMINUS_URL", title, nil, url)
end

StaticPopupDialogs.FIFTYDKPMINUS_RESET = {
    text = "Wipe this character's ledger? Every fine, counter and feat is erased. This cannot be undone.",
    button1 = "Wipe it", button2 = CANCEL or "Cancel",
    OnAccept = function() ns.Engine.ResetCharacter() ns.Print("Ledger wiped. A clean sheet. Enjoy it while it lasts.") end,
    timeout = 0, whileDead = true, hideOnEscape = true, showAlert = true,
}

local function Header(text, x, y)
    local header = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetPoint("TOPLEFT", x, y)
    header:SetText(text)
end

local function Build()
    local packRows = math.ceil(#ns.packOrder / 4)
    frame = S.Frame("Frame", "FiftyDKPMinusOptions", UIParent)
    frame:Hide() -- new frames start shown
    frame:SetSize(600, 36 + 18 + #CHECKS * ROW + 40 + 18 + packRows * ROW + 64)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetClampedToScreen(true)
    S.Dialog(frame, "50 DKP Minus")
    tinsert(UISpecialFrames, "FiftyDKPMinusOptions") -- Escape closes it

    local close = S.Close(frame, function() frame:Hide() end)
    close:SetPoint("TOPRIGHT", -4, -4)

    local y = -36
    Header("Announcements and display", 24, y)
    y = y - 18
    for _, c in ipairs(CHECKS) do
        local key = c[1]
        Check(c[2], 22, y, function() return ns.settings[key] end, function(v) ns.settings[key] = v end)
        y = y - ROW
    end

    y = y - 6
    Cycle(26, y, 120, TIER_STEPS, "minTier", "Announce from", function(v) return ns.TierOf(v).name .. " (-" .. v .. ")" end)
    Cycle(310, y, 90, SHARE_STEPS, "shareChannel", "Toast click and /minus last go to",
        function(v) return v == "GENERAL" and "/1 general" or "/" .. v:lower() end)
    y = y - 34

    Header("Feat packs", 24, y)
    y = y - 18
    for i, pack in ipairs(ns.packOrder) do
        local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
        Check(pack, 22 + col * 138, y - row * ROW,
            function() return not ns.settings.packsOff[pack] end,
            function(v) ns.Engine.SetPack(pack, v) end)
    end

    local bug = S.Button(frame, "Report a Bug", 110, 22, function()
        UrlPopup("Bugs are fined at the standard rate.", ns.REPO .. "/issues/new?template=bug_report.yml")
        ns:Fire("BUG_REPORT")
    end)
    bug:SetPoint("BOTTOMLEFT", 22, 20)
    local suggest = S.Button(frame, "Suggest a Feat", 120, 22, function()
        UrlPopup("Submitters are credited in flavor text.", ns.REPO .. "/issues/new?template=suggest_a_feat.yml")
    end)
    suggest:SetPoint("LEFT", bug, "RIGHT", 6, 0)
    local log = S.Button(frame, "Changelog", 96, 22, function()
        for i = 1, #ns.CHANGELOG do ns.Print(ns.CHANGELOG[i]) end
        ns:Fire("CHANGELOG")
    end)
    log:SetPoint("LEFT", suggest, "RIGHT", 6, 0)
    local reset = S.Button(frame, "Reset Character", 130, 22, function() StaticPopup_Show("FIFTYDKPMINUS_RESET") end)
    reset:SetPoint("BOTTOMRIGHT", -22, 20)

    frame:SetScript("OnShow", function() changed = false end)
    frame:SetScript("OnHide", function() ns:Fire("SETTINGS_CLOSE", { changed = changed }) end)
end

function O.Toggle()
    if not ns.ready then return end
    if not frame then Build() end
    if frame:IsShown() then frame:Hide() else frame:Show() end
end

---------------------------------------------------------------------------
-- Minimap button: left-click ledger, right-click quiet mode, drag to move.
---------------------------------------------------------------------------
local function Place(button)
    local angle = math.rad(ns.settings.minimapAngle or 215)
    local radius = (Minimap:GetWidth() / 2) + 6
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

ns.logins[#ns.logins + 1] = function()
    if not Minimap or ns.settings.minimapHide then return end
    local b = CreateFrame("Button", "FiftyDKPMinusMinimapButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    -- Square artwork, masked to a circle and framed like a stock minimap button.
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(22, 22)
    icon:SetPoint("CENTER")
    icon:SetTexture(ns.ICON)
    S.Round(b, icon)
    -- The ring's opening is not centred in its texture: it lies 1.5 px right of
    -- and 0.5 px above the middle. Shifting it back centres it on the icon.
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT", -1.5, -0.5)
    border:SetTexture(S.TEX.ring)
    b:SetHighlightTexture(S.TEX.ringHighlight)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then
            SlashCmdList.FIFTYDKPMINUS("quiet")
        else
            ns.Ledger:Toggle()
        end
    end)
    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            ns.settings.minimapAngle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
            Place(self)
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("50 DKP Minus")
        GameTooltip:AddLine(("%s DKP (%s)"):format(ns.BalanceText(ns.char.balance), ns.Rank(ns.char.balance)), 0.8, 0.13, 0.13)
        GameTooltip:AddLine("Account: " .. ns.BalanceText(ns.AccountTotal()), 0.8, 0.8, 0.8)
        GameTooltip:AddLine("Left-click: ledger. Right-click: quiet mode" .. (ns.settings.quiet and " (on)." or "."), 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    Place(b)
end
