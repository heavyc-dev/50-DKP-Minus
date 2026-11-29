-- Ledger window: a guild officer's DKP ledger, kept in the game's own
-- spellbook frame. Side tabs: Statement, Offences, Guild, and Settings (which
-- opens the options dialog built in Options.lua).
local _, ns = ...
local L = {}
ns.Ledger = L
local S = ns.Style

local LEFT, WIDTH, TOP = 28, 312, -84   -- the page area inside the book art
local ROW_H = 38
local RED = S.INK_RED

local TABS = {
    { name = "Statement", heading = "Statement of Account", icon = "Interface\\Icons\\INV_Misc_Book_09",
        tip = "Your balance, standing and latest fines." },
    { name = "Offences", heading = "Schedule of Offences", icon = "Interface\\Icons\\INV_Misc_Note_02",
        tip = "Every fine on file, and hints for the ones still to come." },
    { name = "Guild", heading = "Guild Standings", icon = "Interface\\Icons\\INV_Shirt_GuildTabard_01",
        tip = "Guildmates with a ledger, most in debt first." },
    { name = "Settings", icon = "Interface\\Icons\\INV_Misc_Gear_01",
        tip = "Announcements, toast, tooltips and feat packs." },
}

local function InkHex(c) return ("|cff%02x%02x%02x"):format(math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255)) end

---------------------------------------------------------------------------
-- Paged lists: rows on the page, turned with the spellbook's arrows.
-- An item is { left, right, sub, faint, header, bar = {r,g,b}, tip = {...}, onClick }.
---------------------------------------------------------------------------
local function CreateRow(panel, i)
    local row = CreateFrame("Button", nil, panel)
    row:SetSize(WIDTH, ROW_H)
    row:SetPoint("TOPLEFT", L.frame, "TOPLEFT", LEFT, TOP - (i - 1) * ROW_H)

    row.bar = row:CreateTexture(nil, "ARTWORK")
    row.bar:SetPoint("TOPLEFT", 1, -5)
    row.bar:SetPoint("BOTTOMLEFT", 1, 5)
    row.bar:SetWidth(3)

    row.head = S.Page(row, "title", RED)
    row.head:SetPoint("BOTTOMLEFT", 2, 6)

    row.right = S.Page(row, "name", RED)
    row.right:SetPoint("TOPRIGHT", -4, -5)
    row.right:SetJustifyH("RIGHT")

    row.left = S.Page(row, "name")
    row.left:SetPoint("TOPLEFT", 10, -5)
    row.left:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
    row.left:SetWordWrap(false)

    row.sub = S.Page(row, "small", S.INK_FAINT)
    row.sub:SetPoint("TOPLEFT", 10, -21)
    row.sub:SetWidth(WIDTH - 14)
    row.sub:SetWordWrap(false)

    row.rule = S.Rule(row, 0.16)
    row.rule:SetPoint("BOTTOMLEFT", 6, 0)
    row.rule:SetPoint("BOTTOMRIGHT", -2, 0)

    S.RowHighlight(row)
    row:SetScript("OnEnter", function(self)
        local tip = self.item and self.item.tip
        if not tip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(tip[1])
        for n = 2, 3 do     -- either line may be missing
            if tip[n] then GameTooltip:AddLine(tip[n], 1, 1, 1, true) end
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:SetScript("OnClick", function(self)
        if self.item and self.item.onClick then
            S.Sound("click")
            self.item.onClick()
        end
    end)
    return row
end

local function Paint(row, item)
    row.item = item
    row:EnableMouse(not item.header)
    if item.header then
        row.head:SetText(item.left)
        row.left:SetText("")
    else
        row.head:SetText("")
        row.left:SetText(item.left or "")
    end
    local ink = item.faint and S.INK_FAINT or S.INK
    row.left:SetTextColor(ink[1], ink[2], ink[3])
    row.right:SetText(item.right or "")
    row.sub:SetText(item.sub or "")
    if item.bar then
        row.bar:SetColorTexture(item.bar[1], item.bar[2], item.bar[3])
        row.bar:Show()
    else
        row.bar:Hide()
    end
end

local function ShowPage(list)
    local pages = math.max(1, math.ceil(#list.items / list.per))
    list.page = math.min(math.max(list.page, 1), pages)
    local first = (list.page - 1) * list.per
    for i, row in ipairs(list.rows) do
        local item = list.items[first + i]
        if item and not item.blank then
            Paint(row, item)
            row:Show()
        else
            row:Hide()
        end
    end
    list.pageText:SetText(pages > 1 and ("Page %d of %d"):format(list.page, pages) or "")
    list.prev:SetEnabled(list.page > 1)
    list.next:SetEnabled(list.page < pages)
end

local function Turn(list, step)
    local before = list.page
    list.page = list.page + step
    ShowPage(list)
    if list.page ~= before then S.Sound("page") end
end

local function CreateArrow(panel, list, direction, x)
    local art = S.TEX.pageArrow .. direction .. "Page-"
    local button = CreateFrame("Button", nil, panel)
    button:SetSize(32, 32)
    button:SetPoint("CENTER", L.frame, "BOTTOMLEFT", x, 105)
    button:SetNormalTexture(art .. "Up")
    button:SetPushedTexture(art .. "Down")
    button:SetDisabledTexture(art .. "Disabled")
    button:SetHighlightTexture(S.TEX.mouseHighlight, "ADD")
    button:SetScript("OnClick", function() Turn(list, direction == "Prev" and -1 or 1) end)
    return button
end

local function CreateList(panel, per)
    local list = { rows = {}, items = {}, per = per, page = 1 }
    for i = 1, per do list.rows[i] = CreateRow(panel, i) end
    list.prev = CreateArrow(panel, list, "Prev", 50)
    list.next = CreateArrow(panel, list, "Next", 314)
    list.pageText = S.Page(panel, "name")
    list.pageText:SetPoint("CENTER", L.frame, "BOTTOMLEFT", 182, 105)
    panel:EnableMouseWheel(true)
    panel:SetScript("OnMouseWheel", function(_, delta) Turn(list, delta > 0 and -1 or 1) end)
    return list
end

---------------------------------------------------------------------------
-- Tabs
---------------------------------------------------------------------------
local function RefreshStatement(p)
    local char = ns.char
    p.balance:SetText(ns.BalanceText(char.balance))
    p.rank:SetText(ns.Rank(char.balance))
    p.detail:SetText(("This week  %s%s|r      Account  %s%s|r"):format(
        InkHex(RED), ns.BalanceText(char.weekly), InkHex(RED), ns.BalanceText(ns.AccountTotal())))
    p.count:SetText(("%d of %d offences on file"):format(ns.Engine.CountEarned(), #ns.feats))
    for i = 1, 5 do
        local e = char.log[i]
        local line = p.lines[i]
        if e then
            line.left:SetText(("%s   %s"):format(date("%d %b", e.t), e.name))
            line.right:SetText(ns.FineText(e.fine))
            line.where:SetText(e.z or "")
        else
            line.left:SetText(i == 1 and "No fines on record. This will not last." or "")
            line.right:SetText("")
            line.where:SetText("")
        end
    end
end

local function RefreshOffences(p)
    local list = p.list
    local items = {}
    for _, pack in ipairs(ns.packOrder) do
        local header = false
        for _, f in ipairs(ns.feats) do
            if f.pack == pack and ns.Engine.Eligible(f) ~= false then
                local name, fine, e = ns.Engine.EarnedInfo(f)
                -- /gkick Worthy feats show nothing at all until earned.
                if e or not f.hidden then
                    if not header then
                        header = true
                        -- A heading never sits alone at the foot of a page.
                        if #items % list.per == list.per - 1 then items[#items + 1] = { blank = true } end
                        items[#items + 1] = { header = true, left = pack .. (ns.settings.packsOff[pack] and "  (off)" or "") }
                    end
                    if e then
                        local tier = ns.TierOf(fine)
                        items[#items + 1] = {
                            left = name, right = ns.FineText(fine), sub = f.flavor or "", bar = { S.TierInk(fine) },
                            tip = { name, f.flavor, ("%s fine, %s"):format(tier.name, date("%d %b %Y", e.t)) },
                        }
                    else
                        items[#items + 1] = { left = "? ? ?", faint = true, sub = f.hint or "",
                            tip = { "Not yet on file", f.hint } }
                    end
                end
            end
        end
    end
    list.items = items
    ShowPage(list)
end

local function RefreshGuild(p)
    local list = p.list
    local rows = ns.Sync:Leaderboard(p.weekly)
    local items = {}
    for i, r in ipairs(rows) do
        local item = {
            left = ("%d.  %s%s"):format(i, r.name, r.me and "  (you)" or ""),
            right = ns.BalanceText(p.weekly and r.weekly or r.total),
            sub = (p.weekly and ("All time " .. ns.BalanceText(r.total)) or ("This week " .. ns.BalanceText(r.weekly)))
                .. (r.latest ~= "" and ("     Latest: " .. r.latest) or ""),
        }
        if not r.me then
            item.tip = { r.name, r.latest ~= "" and ("Latest: " .. r.latest) or nil, "Click to request their five worst." }
            item.onClick = function()
                ns.Sync:Request(r.name)
                p.status:SetText("Requested " .. r.name .. "'s file...")
            end
        end
        items[i] = item
    end
    list.items = items
    ShowPage(list)
    if #rows == 1 then p.status:SetText("No guildmates with a ledger seen yet. Yours is the worst by default.") end
end

function L:ShowTopFive(name, payload)
    local parts = {}
    for id, tier in payload:gmatch("([%w_]+):(%d+)") do
        local f = ns.featById[id]
        local t = f and f.tiers[tonumber(tier)]
        if t then parts[#parts + 1] = ("%s (%s)"):format(t[2] or f.name, ns.FineText(t[3])) end
    end
    local msg = name .. "'s worst: " .. (#parts > 0 and table.concat(parts, ", ") or "nothing on file")
    ns.Print(msg)
    if L.frame and L.panels.Guild.status then L.panels.Guild.status:SetText(msg) end
end

---------------------------------------------------------------------------
-- Frame
---------------------------------------------------------------------------
local function Select(name)
    if name == "Settings" then
        -- Not a page of the book: it opens the options dialog.
        L.buttons.Settings:SetChecked(false)
        if ns.Options then ns.Options.Toggle() end
        return
    end
    L.tab = name
    for tab, panel in pairs(L.panels) do
        if tab == name then panel:Show() else panel:Hide() end
    end
    for _, info in ipairs(TABS) do
        L.buttons[info.name]:SetChecked(info.name == name)
        if info.name == name then L.heading:SetText(info.heading) end
    end
    L:Refresh()
end

local function CreateTab(index, info)
    local f = L.frame
    local tab = CreateFrame("CheckButton", nil, f)
    tab:SetSize(32, 32)
    tab:SetPoint("TOPLEFT", f, "TOPRIGHT", -32, -65 - (index - 1) * 40)

    local back = tab:CreateTexture(nil, "BACKGROUND")
    back:SetTexture(S.TEX.bookTab)
    back:SetSize(64, 64)
    back:SetPoint("TOPLEFT", -3, 11)

    tab:SetNormalTexture(info.icon)
    tab:SetHighlightTexture(S.TEX.squareHighlight, "ADD")
    tab:SetCheckedTexture(S.TEX.checkHighlight)
    local checked = tab:GetCheckedTexture()
    if type(checked) == "table" and checked.SetBlendMode then checked:SetBlendMode("ADD") end

    tab:SetScript("OnClick", function()
        S.Sound("page")
        Select(info.name)
    end)
    tab:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(info.name)
        GameTooltip:AddLine(info.tip, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    tab:SetScript("OnLeave", function() GameTooltip:Hide() end)
    L.buttons[info.name] = tab

    if info.heading then
        local p = CreateFrame("Frame", nil, f)
        p:SetAllPoints()
        p:Hide()
        L.panels[info.name] = p
    end
end

local function BuildStatement(s)
    local f = L.frame
    local right = LEFT + WIDTH

    s.balance = S.Resize(S.Page(s, "title", RED), 34)
    s.balance:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT + 2, TOP)
    local unit = S.Page(s, "title", RED)
    unit:SetPoint("BOTTOMLEFT", s.balance, "BOTTOMRIGHT", 6, 4)
    unit:SetText("DKP")

    -- The addon's stamp, pressed into the corner of the page.
    local seal = s:CreateTexture(nil, "OVERLAY")
    seal:SetSize(88, 88)
    seal:SetTexture(ns.SEAL)
    seal:SetPoint("TOPRIGHT", f, "TOPLEFT", right, TOP + 4)

    local standing = S.Page(s, "small", S.INK_FAINT)
    standing:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT + 4, TOP - 42)
    standing:SetText("STANDING")
    s.rank = S.Page(s, "title")
    s.rank:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT + 2, TOP - 54)
    s.detail = S.Page(s, "small")
    s.detail:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT + 4, TOP - 80)
    s.count = S.Page(s, "small", S.INK_FAINT)
    s.count:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT + 4, TOP - 94)

    local recent = S.Page(s, "title")
    recent:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT + 2, TOP - 116)
    recent:SetText("Most Recent Fines")
    local rule = S.Rule(s, 0.4)
    rule:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT + 2, TOP - 138)
    rule:SetPoint("TOPRIGHT", f, "TOPLEFT", right, TOP - 138)

    s.lines = {}
    for i = 1, 5 do
        local y = TOP - 116 - i * 28
        local line = {}
        line.right = S.Page(s, "name", RED)
        line.right:SetPoint("TOPRIGHT", f, "TOPLEFT", right - 2, y)
        line.right:SetJustifyH("RIGHT")
        line.left = S.Page(s, "name")
        line.left:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT + 4, y)
        line.left:SetPoint("RIGHT", line.right, "LEFT", -6, 0)
        line.left:SetWordWrap(false)
        line.where = S.Page(s, "small", S.INK_FAINT)
        line.where:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT + 4, y - 14)
        s.lines[i] = line
    end

    local share = S.Button(s, "Share", 76, 22, function() ns.Herald:SharePrompt() end)
    share:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", LEFT, 94)
    local hint = S.Button(s, "Hint", 76, 22, function() ns.Engine.Hint() end)
    hint:SetPoint("LEFT", share, "RIGHT", 4, 0)
    local note = S.Page(s, "small", S.INK_FAINT)
    note:SetPoint("LEFT", hint, "RIGHT", 8, 0)
    note:SetWidth(WIDTH - 2 * 76 - 12)
    note:SetText("All fines are final. Appeals go to your raid leader.")
end

local function BuildGuild(g)
    local f = L.frame
    g.list = CreateList(g, 7)
    g.status = S.Page(g, "small", S.INK_FAINT)
    g.status:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT + 4, TOP - 7 * ROW_H - 4)
    g.status:SetSize(WIDTH - 8, 34)
    g.status:SetJustifyV("TOP")
    g.status:SetText("Click a name to request their five worst.")
    local toggle
    toggle = S.Button(g, "All time", 84, 20, function()
        g.weekly = not g.weekly
        toggle:SetText(g.weekly and "This week" or "All time")
        g.list.page = 1
        RefreshGuild(g)
    end)
    toggle:SetPoint("TOPRIGHT", f, "TOPRIGHT", -50, -41)
end

local function Build()
    local f = CreateFrame("Frame", "FiftyDKPMinusLedger", UIParent)
    L.frame = f
    f:Hide() -- new frames start shown
    f:SetSize(384, 512)
    f:SetPoint("CENTER")
    f:SetFrameStrata("MEDIUM")
    f:SetToplevel(true)
    f:SetHitRectInsets(0, 30, 0, 70)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetClampedToScreen(true)
    tinsert(UISpecialFrames, "FiftyDKPMinusLedger")

    -- The spellbook's own frame art, with the addon's icon as the portrait.
    local portrait = f:CreateTexture(nil, "BACKGROUND")
    portrait:SetTexture(ns.ICON)
    portrait:SetSize(58, 58)
    portrait:SetPoint("TOPLEFT", 10, -8)
    S.Round(f, portrait)
    for _, part in ipairs({
        { "TopLeft", "TOPLEFT", 256 }, { "TopRight", "TOPRIGHT", 128 },
        { "BotLeft", "BOTTOMLEFT", 256 }, { "BotRight", "BOTTOMRIGHT", 128 },
    }) do
        local texture = f:CreateTexture(nil, "ARTWORK")
        texture:SetTexture(S.TEX.bookPanel .. part[1])
        texture:SetSize(part[3], 256)
        texture:SetPoint(part[2])
    end

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("CENTER", 6, 230)
    title:SetText("50 DKP Minus")
    L.heading = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    L.heading:SetPoint("TOPLEFT", 84, -45)

    local close = S.Close(f, function() f:Hide() end)
    close:SetPoint("CENTER", f, "TOPRIGHT", -44, -25)

    L.panels, L.buttons = {}, {}
    for index, info in ipairs(TABS) do CreateTab(index, info) end

    BuildStatement(L.panels.Statement)
    L.panels.Offences.list = CreateList(L.panels.Offences, 8)
    BuildGuild(L.panels.Guild)

    f:SetScript("OnShow", function() S.Sound("open") end)
    f:SetScript("OnHide", function() S.Sound("close") end)
    Select("Statement")
end

function L:Refresh()
    if not L.frame or not L.frame:IsShown() then return end
    if L.tab == "Statement" then RefreshStatement(L.panels.Statement)
    elseif L.tab == "Offences" then RefreshOffences(L.panels.Offences)
    elseif L.tab == "Guild" then RefreshGuild(L.panels.Guild) end
end

function L:Toggle()
    if not ns.ready then return end
    if not L.frame then Build() end
    if L.frame:IsShown() then
        L.frame:Hide()
        return
    end
    L.frame:Show()
    L:Refresh()
    local char = ns.char
    local latest = char.lastFeatT or 0
    local stale = char.ledgerSeenT == latest
    char.ledgerSeenT = latest
    ns:Fire("LEDGER_OPEN", { stale = stale })
end
