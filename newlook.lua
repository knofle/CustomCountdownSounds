-- newlook.lua
-- Sound chips, the grouped sound picker, the raid banner and the on/off counts.
-- Loaded after widgets.lua and before ui.lua.
--
-- Set this to false to get the previous layout back (tickboxes, dropdowns and
-- the two-row title block). ui.lua still holds all of that code.
CCS.NEW_LOOK = true

if not CCS.NEW_LOOK then return end

-- Parts of the new look that can be switched back on.
CCS.SOUND_CHIPS = false   -- true: speaker button and grouped sound picker; false: tickbox and dropdown
CCS.NEW_DROPDOWN = true   -- true: flat dropdown list; false: the older bordered one
-- Boss picture on each boss line. "wide": zoomed in at the right end, sides fading into
-- the boss color; "right" or "middle": a small icon there; false: names only.
CCS.BOSS_ICONS = "wide"
CCS.SMOOTH_SCROLL = true  -- true: the wheel glides the ability list; false: it jumps two rows
CCS.UNROLL = true         -- true: opening a boss or an ability slides its extra rows out; false: they just appear
CCS.CRISP_TICKS = true    -- true: pixel-exact tickboxes; false: the older bordered ones
CCS.CRISP_EDGES = true    -- true: pixel-exact borders on boxes and buttons; false: the older ones
CCS.STEEL_BUTTONS = true  -- true: gunmetal tabs and top bar buttons, carbon around the tabs; false: carbon on the tabs
CCS.SHOW_COUNTS = false   -- true: "3 of 4 on" and meters on boss headers and side tabs

-- Column positions, from the left edge of a list row.
CCS.WARN_X  = 372   -- warning tickbox (or chip)
CCS.WARN_W  = 150
CCS.TIME_W  = 70    -- countdown chips, measured from the right-hand cell
CCS.TIME_X1 = 12
CCS.TIME_X2 = 88

local GOLD_R, GOLD_G, GOLD_B = 1, 0.82, 0

------------------------------------------------------------
-- What counts as "on"
------------------------------------------------------------

local function cdSound(a, diff, isMplus)
    local over = CCS.GetCountdownOverride(a.key, diff)
    if over then return over end
    if isMplus then return CCS.CountdownDefault(a, "M") or CCS.CountdownDefault(a, "H") end
    return CCS.CountdownDefault(a, diff)
end

-- True if at least one enabled sound on this ability would actually play.
function CCS.IsAbilityLive(a, isMplus)
    if CCS.isWarnEnabled(a.key) and (CCS.GetWarnOverride(a.key) or CCS.WarnDefault(a)) then return true end
    if a._event then return false end
    -- WoW: Forever has one difficulty, stored as Heroic.
    if not CCS.IsForever and CCS.IsCDEnabled(a.key, "M") and cdSound(a, "M", isMplus) then return true end
    if not isMplus and CCS.IsCDEnabled(a.key, "H") and cdSound(a, "H") then return true end
    if CCS.SupportsAuraTriggers() then
        for _, event in ipairs(CCS.EXTRA_EVENTS) do
            local key = a.key .. CCS.EVENT_SUFFIX[event]
            if CCS.isWarnEnabled(key)
               and (CCS.GetWarnOverride(key) or CCS.GetEventDefault(a, event)) then return true end
        end
    end
    return false
end

-- on, total for one boss. Hidden non-default abilities are left out.
function CCS.CountEntry(entry, isMplus)
    local on, total = 0, 0
    for _, a in ipairs(entry.abilities or {}) do
        if not a.advanced or CCS.GetShowAllBoss(entry.bossKey) or CCS.IsAbilityOptedIn(a.key) then
            total = total + 1
            if CCS.IsAbilityLive(a, isMplus) then on = on + 1 end
        end
    end
    return on, total
end

function CCS.CountEntries(entries, isMplus, raid)
    local on, total = 0, 0
    for _, entry in ipairs(entries or {}) do
        if not raid or entry.raid == raid then
            local n, t = CCS.CountEntry(entry, isMplus)
            on, total = on + n, total + t
        end
    end
    return on, total
end

------------------------------------------------------------
-- Small helpers
------------------------------------------------------------

local function showTip(self)
    if not self._tipTitle then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(self._tipTitle, 1, 1, 1)
    if self._tipBody then GameTooltip:AddLine(self._tipBody, 0.8, 0.8, 0.8, true) end
    GameTooltip:Show()
end

local function addWash(btn)
    local t = CCS.NewTexture(btn, nil, "HIGHLIGHT")
    t:SetAllPoints(); t:SetColorTexture(1, 1, 1, CCS.HOVER_WASH)
    return t
end

local function addMeter(parent)
    local m = CreateFrame("StatusBar", nil, parent)
    m:SetHeight(3)
    m:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    CCS.Unsnap(m:GetStatusBarTexture())
    local bg = CCS.NewTexture(m, nil, "BACKGROUND")
    bg:SetAllPoints(); bg:SetColorTexture(0.2, 0.2, 0.2, 1)
    return m
end

local function setMeter(m, on, total, r, g, b)
    m:SetMinMaxValues(0, math.max(1, total))
    m:SetValue(on)
    m:SetStatusBarColor(r, g, b, 1)
end

------------------------------------------------------------
-- Tickbox: sized in whole screen pixels
------------------------------------------------------------
-- One UI unit is rarely a whole number of pixels, so a 1-unit border gets rounded
-- to 1px on some sides and 2px on others. Here the box and its border are both
-- whole pixels, which keeps every side equal at any scale or scroll position.

local tickboxes = {}

local function fitTickbox(cb)
    local _, screenH = GetPhysicalScreenSize()
    local ppu = cb:GetEffectiveScale() * screenH / 768   -- screen pixels per UI unit
    if ppu <= 0 or ppu == cb._ccsPpu then return end
    cb._ccsPpu = ppu
    local px   = 1 / ppu
    local size = math.max(8, math.floor(cb._ccsUnits * ppu + 0.5)) * px
    local line = math.max(1, math.floor(ppu + 0.5)) * px
    -- A hair off center: an edge exactly between two pixels could round either way.
    local d = 0.03 * px
    cb:SetSize(size, size)
    cb._ccsEdge:SetPoint("TOPLEFT", d, d)
    cb._ccsEdge:SetPoint("BOTTOMRIGHT", d, d)
    cb._ccsFill:SetPoint("TOPLEFT", line + d, d - line)
    cb._ccsFill:SetPoint("BOTTOMRIGHT", d - line, line + d)
end

-- After a scale change. Hidden boxes are fitted when they show.
function CCS.FitTickboxes()
    for _, cb in ipairs(tickboxes) do
        if cb:IsVisible() then fitTickbox(cb) end
    end
    CCS.FitBorders()
end

function CCS.StyleTickbox(cb)
    if cb._ccsFill then return end
    cb._ccsUnits = cb:GetWidth()
    cb._ccsEdge = CCS.NewTexture(cb, nil, "BACKGROUND", nil, 0)
    cb._ccsFill = CCS.NewTexture(cb, nil, "BACKGROUND", nil, 1)
    cb:SetCheckedTexture(CCS.MEDIA_DIR .. "tick")
    local tick = cb:GetCheckedTexture()
    CCS.Unsnap(tick)
    tick:ClearAllPoints(); tick:SetAllPoints()

    local green, hover = false, false
    local function paint()
        if green then
            if hover then cb._ccsEdge:SetColorTexture(0.55, 0.92, 0.55, 1)
            else          cb._ccsEdge:SetColorTexture(0.36, 0.75, 0.36, 1) end
            cb._ccsFill:SetColorTexture(0.07, 0.11, 0.07, 1)
            tick:SetVertexColor(0.36, 0.75, 0.36, 1)
        else
            local v = hover and CCS.EDGE_HOVER or 0.33
            cb._ccsEdge:SetColorTexture(v, v, v, 1)
            cb._ccsFill:SetColorTexture(0.06, 0.06, 0.06, 1)
            tick:SetVertexColor(0.91, 0.91, 0.91, 1)
        end
    end
    -- Green: an extra ability, or one with a changed sound or time.
    function cb.SetGreen(on) green = on and true or false; paint() end
    cb:HookScript("OnEnter", function() hover = true;  paint() end)
    cb:HookScript("OnLeave", function() hover = false; paint() end)
    cb:HookScript("OnHide",  function() hover = false; paint() end)
    cb:HookScript("OnShow",  fitTickbox)
    paint()
    fitTickbox(cb)
    tickboxes[#tickboxes + 1] = cb
end

local scaleWatch = CreateFrame("Frame")
scaleWatch:RegisterEvent("UI_SCALE_CHANGED")
scaleWatch:RegisterEvent("DISPLAY_SIZE_CHANGED")
scaleWatch:SetScript("OnEvent", function()
    if CCS._afterScale then CCS._afterScale() end
    CCS.FitTickboxes()
end)

------------------------------------------------------------
-- Chip: one control in place of a tickbox plus a dropdown
------------------------------------------------------------
-- isSound: the speaker on the left toggles, the rest picks. Otherwise it is a countdown
-- chip: one button with a short label on the left, right-click toggles.

local function CreateChip(parent, width, isSound)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(width, CCS.CONTROL_H)

    local bg = CCS.NewTexture(f, nil, "BACKGROUND", nil, 0)
    bg:SetAllPoints()
    local tint = CCS.NewTexture(f, nil, "BACKGROUND", nil, 1)
    tint:SetAllPoints()

    local toggle = CreateFrame(isSound and "Button" or "Frame", nil, f)
    toggle:SetPoint("TOPLEFT"); toggle:SetPoint("BOTTOMLEFT"); toggle:SetWidth(24)
    local body = CreateFrame("Button", nil, f)
    body:SetPoint("TOPLEFT", toggle, isSound and "TOPRIGHT" or "TOPLEFT"); body:SetPoint("BOTTOMRIGHT")
    if isSound then addWash(toggle) end
    local wash = addWash(body)
    CCS.KeepInside(f, bg); CCS.KeepInside(f, tint)
    if not isSound then CCS.KeepInside(f, wash) end
    if CCS.CRISP_EDGES then CCS.KeepWhole(f) end
    f.toggle, f.body = toggle, body

    local spk, tag
    if isSound then
        spk = CCS.NewTexture(toggle, nil, "ARTWORK")
        spk:SetSize(15, 15); spk:SetPoint("CENTER", toggle, "CENTER", 1, 0)
    else
        tag = CCS._makeFontString(toggle, "ARTWORK", "GameFontNormalSmall")
        tag:SetPoint("LEFT", toggle, "LEFT", 6, 0)
    end
    f.tag = tag

    local arrow = CCS.NewTexture(body, nil, "ARTWORK")
    arrow:SetTexture(CCS.MEDIA_DIR .. "down_arrow")
    arrow:SetSize(7, 10); arrow:SetPoint("RIGHT", body, "RIGHT", -6, 0)
    arrow:SetVertexColor(0.85, 0.85, 0.85, 1); arrow:Hide()

    local text = CCS._makeFontString(body, "ARTWORK", "GameFontHighlightSmall")
    text:SetWordWrap(false)
    if isSound then
        text:SetPoint("LEFT", body, "LEFT", 3, 0); text:SetPoint("RIGHT", body, "RIGHT", -16, 0)
        text:SetJustifyH("LEFT")
    else
        text:SetJustifyH("RIGHT")
    end

    -- Green corner: changed from the default, or an extra that was switched on.
    local mark = CCS.NewTexture(body, nil, "OVERLAY")
    mark:SetSize(4, 4); mark:SetPoint("TOPRIGHT", body, "TOPRIGHT", -2, -2)
    mark:SetColorTexture(0.35, 0.8, 0.35, 1); mark:Hide()

    local s = { on = false, r = 0.8, g = 0.8, b = 0.8 }
    local function paint()
        local v = s.on and 0.11 or 0.065
        bg:SetColorTexture(v, v, v, 1)
        tint:SetShown(s.on)
        if s.on then CCS.SetFade(tint, s.r, s.g, s.b, 0.08, 0.20) end
        if f._hover then      CCS.SetEdgeColor(f, CCS.EDGE_HOVER)
        elseif s.on then      CCS.SetEdgeColor(f, s.r * 0.42, s.g * 0.42, s.b * 0.42)
        else                  CCS.SetEdgeColor(f, CCS.EDGE_DIM) end
        if isSound then
            spk:SetTexture(CCS.MEDIA_DIR .. (s.on and "speaker" or "speaker_off"))
            if s.on then spk:SetVertexColor(s.r, s.g, s.b, 1) else spk:SetVertexColor(0.4, 0.4, 0.4, 1) end
            if s.on then text:SetTextColor(1, 1, 1) else text:SetTextColor(0.45, 0.45, 0.45) end
            arrow:SetShown(f._hover and true or false)
        else
            if s.on then tag:SetTextColor(0.65, 0.65, 0.65) else tag:SetTextColor(0.38, 0.38, 0.38) end
            if s.on then text:SetTextColor(GOLD_R, GOLD_G, GOLD_B) else text:SetTextColor(0.42, 0.42, 0.42) end
        end
    end

    function f.Set(on, label, r, g, b, marked, canPick)
        s.on, s.r, s.g, s.b = on and true or false, r, g, b
        text:SetText(label)
        mark:SetShown(marked and true or false)
        if not isSound then
            -- The value is only pickable with Manual Timers on.
            arrow:SetShown(canPick and true or false)
            text:ClearAllPoints()
            if (tag:GetText() or "") ~= "" then
                text:SetPoint("RIGHT", body, "RIGHT", canPick and -17 or -8, 0)
            else   -- no label beside it, so it sits in the middle
                text:SetPoint("CENTER", f, "CENTER", canPick and -5 or 0, 0)
            end
        end
        paint()
    end

    local function enter(self) f._hover = true;  paint(); showTip(self) end
    local function leave()     f._hover = false; paint(); GameTooltip:Hide() end
    body:SetScript("OnEnter", enter); body:SetScript("OnLeave", leave)
    if isSound then
        toggle:SetScript("OnEnter", enter); toggle:SetScript("OnLeave", leave)
        toggle:SetScript("OnClick", function() if f.onToggle then f.onToggle() end end)
    else
        body:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    end
    body:SetScript("OnClick", function(_, button)
        if not isSound and button == "RightButton" then f.onToggle() elseif f.onPick then f.onPick() end
    end)
    f:SetScript("OnHide", function() f._hover = false end)
    return f
end

------------------------------------------------------------
-- Row chips. The original controls a chip replaces stay behind the row, hidden,
-- and still own the logic; the chips mirror them and press them.
------------------------------------------------------------

-- Faint light over a control, border included, while the mouse is on its row.
-- Above the border and below the text, so whatever color it has stays.
local ROW_LIFT = 0.06

local function setLift(f, on)
    local t = f._ccsLift
    if not t then
        if not on then return end
        t = CCS.NewTexture(f, nil, "BORDER", nil, 7)
        t:SetColorTexture(1, 1, 1, ROW_LIFT)
        local e = f._ccsEdges
        t:SetPoint("TOPLEFT",     e and e[1] or f._ccsEdge or f, "TOPLEFT")
        t:SetPoint("BOTTOMRIGHT", e and e[2] or f._ccsEdge or f, "BOTTOMRIGHT")
        f._ccsLift = t
    end
    t:SetShown(on)
end

function CCS.AttachChips(r, cdLabel)
    local warn   -- only with SOUND_CHIPS; otherwise ui.lua shows the tickbox and dropdown
    if CCS.SOUND_CHIPS then
        warn = CreateChip(r.leftCell, CCS.WARN_W, true)
        warn:SetPoint("LEFT", r.leftCell, "LEFT", CCS.WARN_X, 0)
    end
    local t1 = CreateChip(r.rightCell, CCS.TIME_W)
    t1:SetPoint("LEFT", r.rightCell, "LEFT", CCS.TIME_X1, 0)
    local t2 = CreateChip(r.rightCell, CCS.TIME_W)
    t2:SetPoint("LEFT", r.rightCell, "LEFT", CCS.TIME_X2, 0)

    -- Test button (speaker), only on the row under the mouse.
    local play = CreateFrame("Button", nil, r.leftCell)
    play:SetSize(20, CCS.CONTROL_H)
    play:SetPoint("RIGHT", r.leftCell, "LEFT", CCS.WARN_X - 3, 0)
    local tri = CCS.NewTexture(play, nil, "ARTWORK")
    tri:SetTexture(CCS.MEDIA_DIR .. "speaker"); tri:SetSize(16, 16); tri:SetPoint("CENTER")
    tri:SetVertexColor(0.75, 0.75, 0.75, 1)
    play:SetScript("OnEnter", function(self) tri:SetVertexColor(1, 1, 1, 1); showTip(self) end)
    play:SetScript("OnLeave", function() tri:SetVertexColor(0.75, 0.75, 0.75, 1); GameTooltip:Hide() end)
    play:SetScript("OnClick", function()
        local btn = r._isMplus and r.mplusTestBtn or r.raidTestBtn
        btn:GetScript("OnClick")(btn)
    end)
    play:Hide()

    -- Press one of the hidden tickboxes. The resync puts it back if the change
    -- was refused (combat).
    local function flick(cb)
        cb:SetChecked(not cb:GetChecked())
        cb:GetScript("OnClick")(cb)
        r.syncFromDB()
    end

    local function warnSound(a) return CCS.GetWarnOverride(a.key) or CCS.WarnDefault(a) end

    if warn then
        warn.onPick = function()
            local a = r._ability
            if a then CCS.OpenSoundPicker(warn, r.warnDD, a) end
        end
        warn.onToggle = function()
            local a = r._ability; if not a then return end
            -- Nothing to switch on yet, so ask for a sound instead.
            if not warnSound(a) and not CCS.isWarnEnabled(a.key) then warn.onPick(); return end
            flick(r.warnCB)
        end
    end

    local function setWarn(a, extra)
        local snd = warnSound(a)
        local cr, cg, cb = CCS.SoundRGB(snd)
        warn.Set(CCS.isWarnEnabled(a.key), snd and CCS.SoundLabel(snd) or "No sound", cr, cg, cb,
                 CCS.GetWarnOverride(a.key) ~= nil or (extra and CCS.isWarnEnabled(a.key)))
        local ev = a._event or "apply"
        warn.toggle._tipTitle = (ev == "apply") and "Warning Sound" or CCS.EVENT_LABEL[ev]
        warn.toggle._tipBody  = CCS.EVENT_TIP[ev] .. "\nClick to turn it on or off."
        warn.body._tipTitle   = warn.toggle._tipTitle
        warn.body._tipBody    = "Click to choose a sound."
        warn:Show()
    end

    local function wireTime(chip, getCB, getDD)
        chip.onToggle = function()
            if not r._ability then return end
            -- No time to switch on yet, so ask for one instead.
            if chip._noTime and CCS.GetCustomTimerOverride() then chip.onPick(); return end
            flick(getCB())
        end
        chip.onPick = function()
            if not CCS.GetCustomTimerOverride() then chip.onToggle(); return end
            local dd = getDD()
            dd._enabled, dd._popupAnchor = true, chip
            dd:GetScript("OnClick")(dd)
        end
    end
    wireTime(t1, function() return r._isMplus and r.cdCB or r.hCB end,
                 function() return r._isMplus and r.cdDD or r.hDD end)
    wireTime(t2, function() return r.mCB end, function() return r.mDD end)

    local function setTime(chip, a, diff, tag, name, default, extra)
        local over   = CCS.GetCountdownOverride(a.key, diff)
        local key    = over or default
        local on     = CCS.IsCDEnabled(a.key, diff)
        local manual = CCS.GetCustomTimerOverride()
        -- No countdown to offer: leave the space empty, as before.
        if not key and not on and not manual then chip:Hide(); return end
        chip.tag:SetText(tag)
        -- Still ticked after its time was cleared: nothing plays, so don't light it.
        chip._noTime = not key
        on = on and key ~= nil
        chip.Set(on, key and cdLabel(key) or "none", CCS.ACCENT[1], CCS.ACCENT[2], CCS.ACCENT[3],
                 over ~= nil or (extra and on), manual)
        chip.body._tipTitle = name
        chip.body._tipBody  = not manual and "Click to turn it on or off."
            or key and "Click to choose the time.\nRight-click to turn it on or off." or "Click to choose a time."
        chip:Show()
    end

    function r.syncChips()
        local a = r._ability
        if not a or a._infoOnly then
            if warn then warn:Hide() end
            t1:Hide(); t2:Hide(); play:Hide()
            r._live = false
            r.lbl:SetAlpha(1)
            return
        end
        local extra = a.advanced == true or (a._event ~= nil and a.soundM == nil)
        if warn then setWarn(a, extra) end

        if a._event then
            t1:Hide(); t2:Hide()
        elseif r._isMplus then
            setTime(t1, a, "M", "", "Countdown", r._cdDefaultCD, extra)
            t2:Hide()
        elseif CCS.IsForever then
            setTime(t1, a, "H", "", "Countdown", r._hDefaultCD, extra)
            t2:Hide()
        else
            setTime(t1, a, "H", "HC", "Heroic Countdown", r._hDefaultCD, extra)
            setTime(t2, a, "M", "M",  "Mythic Countdown", r._mDefaultCD, extra)
        end

        local live = CCS.IsAbilityLive(a, r._isMplus)
        r._live = live
        r.lbl:SetAlpha(live and 1 or 0.5)
        r.icon:SetDesaturated(not live)
        r.icon:SetAlpha(live and 1 or 0.5)
        play._tipTitle = "Test"
        play._tipBody  = (r._isMplus or CCS.IsForever) and "Plays what you will hear when you get this debuff."
            or "Plays what you will hear in a mythic raid encounter.\nShift-click for heroic."
        play:SetShown(live and r._hovered and true or false)
    end

    local lifted = { r.warnCB, r.warnDD, r.infoDD, r.resetBtn, t1, t2, warn }
    function r.setHover(on)
        r._hovered = on
        for _, f in ipairs(lifted) do setLift(f, on) end
        play:SetShown(on and r._live and true or false)
    end
end

------------------------------------------------------------
-- Boss headers and side tabs
------------------------------------------------------------

-- Carbon on the boss names and the side tabs: how much of the weave shows
-- (0 none, 1 as strong as the title bar).
local CARBON_MUTED = 0.5
function CCS.AddMutedCarbon(frame, subLevel)
    local tex = CCS.AddTiled(frame, "carbon", 64, subLevel)
    tex:SetAlpha(CARBON_MUTED)
    return tex
end

local HDR_EDGE_ALPHA = 0.14   -- the faint border above and below each boss name

local function addHeaderEdge(hdr, side)
    local e = CreateFrame("Frame", nil, hdr)   -- a frame, to stay above the pictures
    e:SetFrameLevel(hdr:GetFrameLevel() + 5)
    e:SetPoint(side .. "LEFT"); e:SetPoint(side .. "RIGHT")
    e._line = CCS.NewTexture(e, nil, "OVERLAY")
    e._line:SetAllPoints()
    return e
end

-- top: draw the upper border too. Not when another line already sits right above.
function CCS.StyleBossHeader(hdr, r, g, b, top)
    if not hdr._bar then
        hdr._edge, hdr._edgeTop = addHeaderEdge(hdr, "BOTTOM"), addHeaderEdge(hdr, "TOP")
        CCS.AddMutedCarbon(hdr, -1)
        hdr._base = CCS.NewTexture(hdr, nil, "BACKGROUND", nil, 0)
        hdr._base:SetAllPoints(); hdr._base:SetColorTexture(1, 1, 1, 0.035)
        hdr._tint = CCS.NewTexture(hdr, nil, "BACKGROUND", nil, 1)
        hdr._tint:SetAllPoints()
        hdr._bar = CCS.NewTexture(hdr, nil, "ARTWORK")
        hdr._bar:SetPoint("TOPLEFT"); hdr._bar:SetPoint("BOTTOMLEFT"); hdr._bar:SetWidth(3)
        if CCS.SHOW_COUNTS then
            hdr._count = CCS._makeFontString(hdr, "ARTWORK", "GameFontHighlightSmall")
            hdr._count:SetPoint("RIGHT", hdr, "RIGHT", -18, 0)
            hdr._count:SetTextColor(0.55, 0.55, 0.55)
            hdr._meter = addMeter(hdr)
            hdr._meter:SetWidth(60); hdr._meter:SetPoint("RIGHT", hdr, "RIGHT", -84, 0)
        end
    end
    local _, screenH = GetPhysicalScreenSize()
    for _, e in ipairs({ hdr._edge, hdr._edgeTop }) do
        e:SetHeight(768 / (screenH * hdr:GetEffectiveScale()))   -- one screen pixel
        e._line:SetColorTexture(r, g, b, HDR_EDGE_ALPHA)
    end
    hdr._edgeTop:SetShown(top)
    CCS.SetFade(hdr._tint, r, g, b, 0.02, 0.09)
    hdr._bar:SetColorTexture(r * 0.7, g * 0.7, b * 0.7, 1)
    hdr._cr, hdr._cg, hdr._cb = r, g, b
end

-- Zoomed boss picture at the right end of the line, cut off at the top and bottom.
-- Three pieces: the sides fade out through the boss color, the middle is clear.
local STRIP_ZOOM  = 100    -- width of the whole journal picture (it is half as tall)
local STRIP_TOP   = 0.14   -- how much of its top is cut off
local STRIP_SIDE  = 36     -- width of each fading side
local STRIP_MID   = 26     -- width of the clear middle
local STRIP_ALPHA = 0.85

-- Lines are reused, so this runs on every rebind; no file hides the picture.
function CCS.SetBossStrip(hdr, file)
    local s = hdr._strip
    if not file then
        if s then for _, t in ipairs(s) do t:Hide() end end
        return
    end
    if not s then
        s = {}
        for i = 1, 3 do   -- right to left, each one attached to the last
            local t = CCS.NewTexture(hdr, nil, "BACKGROUND", nil, 2)
            local to, edge, x = s[i - 1] or hdr, i == 1 and "RIGHT" or "LEFT", i == 1 and -8 or 0   -- 8: the scrollbar
            t:SetPoint("TOPRIGHT", to, "TOP" .. edge, x, 0)
            t:SetPoint("BOTTOMRIGHT", to, "BOTTOM" .. edge, x, 0)
            t:SetWidth(i == 2 and STRIP_MID or STRIP_SIDE)
            s[i] = t
        end
        hdr._strip = s
    end
    local r, g, b = hdr._cr, hdr._cg, hdr._cb
    local bottom  = STRIP_TOP + hdr:GetHeight() / (STRIP_ZOOM / 2)
    local right   = 0.5 + (STRIP_MID / 2 + STRIP_SIDE) / STRIP_ZOOM
    for i, t in ipairs(s) do
        local left = right - (i == 2 and STRIP_MID or STRIP_SIDE) / STRIP_ZOOM
        t:SetTexture(file)
        t:SetTexCoord(left, right, STRIP_TOP, bottom)
        right = left
        if t.SetGradient and CreateColor then
            local clear, faded = CreateColor(1, 1, 1, STRIP_ALPHA), CreateColor(r, g, b, 0)
            t:SetGradient("HORIZONTAL", i == 3 and faded or clear, i == 1 and faded or clear)
        else
            t:SetAlpha(i == 2 and STRIP_ALPHA or STRIP_ALPHA / 2)
        end
        t:Show()
    end
end

function CCS.UpdateBossCount(hdr, isMplus)
    if not hdr._entry or not hdr._count then return end
    local on, total = CCS.CountEntry(hdr._entry, isMplus)
    hdr._count:SetText(on .. " of " .. total .. " on")
    hdr._count:SetShown(total > 0); hdr._meter:SetShown(total > 0)
    setMeter(hdr._meter, on, total, hdr._cr, hdr._cg, hdr._cb)
end

function CCS.SetTabCount(tab, left, on, total, r, g, b, active)
    if not tab._count then
        tab._count = CCS._makeFontString(tab, "OVERLAY", "GameFontHighlightSmall")
        tab._count:SetPoint("RIGHT", tab, "BOTTOMRIGHT", -7, 10)
        tab._meter = addMeter(tab)
    end
    tab._meter:ClearAllPoints()
    tab._meter:SetPoint("LEFT",  tab, "BOTTOMLEFT",  left, 10)
    tab._meter:SetPoint("RIGHT", tab, "BOTTOMRIGHT", -46, 10)
    tab._count:SetText(on .. "/" .. total)
    local v = active and 0.65 or 0.5
    tab._count:SetTextColor(v, v, v)
    local k = active and 1 or 0.55
    setMeter(tab._meter, on, total, r * k, g * k, b * k)
end

------------------------------------------------------------
-- WoW: Forever boss faces
------------------------------------------------------------
-- No dungeon journal there, so the game draws a portrait from the boss's model.
-- A number is the model's display ID. { npc = } is a creature ID, for bosses whose
-- display ID isn't known: the game is asked for it, and the line stays plain if it
-- has no answer. Group bosses show one member.
local FACES = {
    bd_well_of_sorrow = 144287,
    bd_amethrax       = 144670,
    bd_ravus_darlissa = 105317,   -- Ravus
    bd_tangleclaw     = 145087,
    bd_dellynar       = 142070,
    bd_umbrinoth      = 144614,
    bd_khalith        = 144154,
    bd_sonya          = { npc = 259912 },
    bd_chillhowl      = 141938,
    hs_bandalar       = 136071,
    hs_gloomlurker    = 140148,
    hs_battalion      = 136165,   -- Vaelorian
    hs_sylvestris     = 140306,
    hs_anara          = 136065,
    hs_minderel       = 138023,
    hs_stillwind      = 136167,
    hs_ancient_decay  = 137771,
    hs_gharalis       = 138177,
    hs_kathris        = 136184,
    hs_council        = 136168,   -- Elder Sendariel
    hs_nythus         = 137726,
    hs_wild_king      = 139553,   -- beast form
    ony_onyxia        = 8570,
}
local FACE_SIZE  = 64     -- the portrait is square; the line shows a strip of it
local FACE_TOP   = 0.2    -- how much of its top is cut off
local FACE_ALPHA = 0.85

-- One frame per boss, moved between lines. The game redraws a portrait every time
-- it is set and only keeps so many, so each is set once and then kept.
local faces = {}

local function drawFace(face, displayID)
    if SetPortraitTextureFromCreatureDisplayID then
        pcall(SetPortraitTextureFromCreatureDisplayID, face.tex, displayID)
    end
end

local function askForFace(face, npcID)
    local model = CreateFrame("PlayerModel", nil, UIParent)
    model:SetSize(1, 1); model:SetPoint("CENTER"); model:SetAlpha(0)
    model:SetScript("OnModelLoaded", function(self)
        local ok, displayID = pcall(self.GetDisplayInfo, self)
        if ok and type(displayID) == "number" and displayID > 0 then
            drawFace(face, displayID)
            self:Hide()
        end
    end)
    pcall(model.SetCreature, model, npcID)
end

function CCS.SetBossFace(hdr, bossKey)
    local id = CCS.BOSS_ICONS and FACES[bossKey or ""]
    local face = id and faces[bossKey]
    if hdr._face and hdr._face ~= face then
        -- Only if it is still ours: another line may have taken it already.
        if hdr._face:GetParent() == hdr then hdr._face:Hide() end
        hdr._face = nil
    end
    if not id then return end
    if not face then
        face = CreateFrame("Frame", nil, hdr)
        face.tex = CCS.NewTexture(face, nil, "ARTWORK")
        face.tex:SetAllPoints()
        face.tex:SetAlpha(FACE_ALPHA)
        local fade = face:CreateMaskTexture()
        fade:SetTexture(CCS.MEDIA_DIR .. "sidefade", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        fade:SetAllPoints(face.tex)
        face.tex:AddMaskTexture(fade)
        faces[bossKey] = face
        if type(id) == "table" then askForFace(face, id.npc) else drawFace(face, id) end
    end
    hdr._face = face
    face:SetParent(hdr)
    face:ClearAllPoints()
    face:SetPoint("RIGHT", hdr, "RIGHT", -25, 0)   -- same middle as the journal pictures
    face:SetSize(FACE_SIZE, hdr:GetHeight())
    face.tex:SetTexCoord(0, 1, FACE_TOP, FACE_TOP + hdr:GetHeight() / FACE_SIZE)
    face:Show()
end

------------------------------------------------------------
-- Opening and closing a boss or an ability
------------------------------------------------------------
-- The extra rows unroll from the top while everything below slides. Works on the open
-- layout in both directions: "shown" is how many pixels of the extra rows are out, and
-- everything else follows from it. Opening rebuilds the list first, closing rebuilds last.
local UNROLL_SPEED = 22   -- higher settles faster

local anim                -- the one running, if any
local unroll = CreateFrame("Frame")
unroll:Hide()

local function setExtra(e, vis)
    if e.vis == vis then return end
    e.vis = vis
    local part = vis > 0 and vis < e.h
    for _, f in ipairs(e.frames) do
        f:SetShown(vis > 0)
        f:SetHeight(vis > 0 and vis or e.h)
        f:SetAlpha(part and vis / e.h or 1)
        f:SetClipsChildren(part)
    end
end

-- Put everything where it belongs with this many pixels out. all: off-screen too.
-- Each row moves in whole screen pixels counted from where it will come to rest;
-- a fraction off, and its text is drawn slightly differently until it stops.
local function place(a, shown, all)
    local _, screenH = GetPhysicalScreenSize()
    local px = 768 / (screenH * a.scroll:GetEffectiveScale())
    local function lift(before)   -- how far up a row with this much extra above it sits
        local up = math.max(0, before - shown)
        if a.goal > 0 then return math.min(before, math.floor(up / px + 0.5) * px) end
        return before - math.min(before, math.floor((before - up) / px + 0.5) * px)
    end
    local top    = -(a.scroll:GetVerticalScroll() or 0) + 60
    local bottom = top - (a.scroll:GetHeight() or 0) - 120
    for _, it in ipairs(a.items) do
        local up = lift(it.before)
        if up ~= it.up then
            local now, was = it.y + up, it.y + it.up
            if all or (now < top and now > bottom) or (was < top and was > bottom) then
                it.up = up
                for _, p in ipairs(it.points) do it.f:SetPoint(p[1], p[2], p[3], p[4], p[5] + up) end
            end
        end
    end
    for _, e in ipairs(a.extras) do
        -- Reaches down to whatever comes next. Its controls sit in its middle, so it
        -- only shrinks by even pixels, or they would land on half ones.
        local gone = lift(e.before + e.h) - lift(e.before)
        -- Not reached yet: hidden, or rounding could leave a one pixel sliver.
        if shown - e.before < px / 2 or e.h - gone < px / 2 then setExtra(e, 0)
        else setExtra(e, e.h - math.floor(gone / px / 2 + 0.01) * 2 * px) end
    end
    local part = shown / a.total
    a.arrow:SetRotation(-math.pi / 2 * part)
    for _, r in ipairs(a.stripes) do CCS.SetStripe(r, r._stripeOpen and part or 1 - part) end
    if a.nextEdge then a.nextEdge:SetAlpha(part) end
    local h = a.fullH - (a.total - shown)
    a.child:SetHeight(h)
    -- Closing near the end of the list: follow it up instead of showing empty space.
    -- Never while opening. The game can allow a little more scroll than the height
    -- says ("over"), and pulling that back would nudge the list.
    if a.goal == 0 then
        local max = math.max(a.safe, h - (a.scroll:GetHeight() or 0) + a.over)
        if (a.scroll:GetVerticalScroll() or 0) > max then a.scroll:SetVerticalScroll(max) end
    end
end

-- Drop the animation and leave the pooled frames clean. The list calls this before it
-- rebuilds, so a tab switch or anything else in the middle simply wins.
function CCS.StopUnroll()
    local a = anim; if not a then return end
    anim = nil
    unroll:Hide()
    for _, e in ipairs(a.extras) do setExtra(e, e.h) end
    a.arrow:SetRotation(0)
    if a.nextEdge then a.nextEdge:SetAlpha(1) end
end

-- What can be opened. force sets the flag without the side effects of set.
local KINDS = {
    boss = {
        isOpen = CCS.GetShowAllBoss,
        set    = CCS.SetShowAllBoss,
        force  = function(key, on) CCS.GetProfile().showAllBosses[key] = on or nil end,
    },
    spell = {
        isOpen = CCS.IsSpellExpanded,
        set    = CCS.SetSpellExpanded,
        force  = CCS.SetSpellExpanded,
    },
}

local function topOf(f) return (select(5, f:GetPoint(1))) end

-- Would this sub-row still be there with its ability closed? (It has a sound set.)
local function staysWhenClosed(ab, spellKey)
    if ab._infoOnly then return false end
    local was = CCS.IsSpellExpanded(spellKey)
    CCS.SetSpellExpanded(spellKey, false)
    local stays = CCS.ShouldShowTrigger(ab._parent, ab._event)
    CCS.SetSpellExpanded(spellKey, was)
    return stays
end

-- Read the open layout: which rows are extras, and what sits below them.
local function readLayout(pool, kind, key)
    local a = { kind = kind, key = key, extras = {}, items = {}, stripes = {}, total = 0 }
    local function addExtra(...)
        local e = { frames = { ... }, y = topOf((...)), h = (...):GetHeight(), before = a.total }
        e.vis = e.h
        a.total = a.total + e.h
        a.extras[#a.extras + 1] = e
    end

    local ownerY
    if kind == "boss" then
        local hdr, nextHdr, nextY
        for _, h in ipairs(pool.headers) do
            if h:IsShown() then
                if hdr then nextHdr, nextY = h, topOf(h); break end
                if h._bossKey == key then hdr = h end
            end
        end
        if not hdr then return end
        ownerY, a.arrow = topOf(hdr), hdr._arrow
        local extra = false
        local nOpen, nClosed = 0, 0   -- stripe numbers with and without the extras
        for _, r in ipairs(pool.rows) do
            if r.leftCell:IsShown() then
                local y, ab = topOf(r.leftCell), r._ability
                if y < ownerY and (not nextY or y > nextY) then
                    -- Sub-rows come right after their ability and go with it.
                    if not ab._event then
                        extra = ab.advanced and not CCS.IsAbilityOptedIn(ab.key)
                        nOpen = nOpen + 1
                        if not extra then nClosed = nClosed + 1 end
                    end
                    if extra then
                        addExtra(r.leftCell, r.rightCell)
                    elseif (nOpen - nClosed) % 2 == 1 then
                        -- Its stripe swaps, so fade it over on the way.
                        r._stripeOpen = nOpen % 2 == 1
                        a.stripes[#a.stripes + 1] = r
                    end
                end
            end
        end
        if hdr._addBtn then addExtra(hdr._addBtn) end
        -- Closed, the next name sits right under this one and they share a border,
        -- so its own upper one fades in and out on the way.
        if nextY and math.abs(ownerY - hdr:GetHeight() - a.total - nextY) < 0.01 then
            a.nextEdge = nextHdr._edgeTop
        end
    else
        for _, r in ipairs(pool.rows) do
            if r.leftCell:IsShown() then
                local ab = r._ability
                if ownerY then
                    if not ab._event then break end
                    if not staysWhenClosed(ab, key) then addExtra(r.leftCell, r.rightCell) end
                elseif ab.key == key then
                    ownerY, a.arrow = topOf(r.leftCell), r.chevron
                end
            end
        end
    end
    if a.total <= 0 then return end

    local function addItem(f)
        if not f or not f:IsShown() then return end
        local y = topOf(f)
        if y >= ownerY then return end
        local before = 0
        for _, e in ipairs(a.extras) do if e.y > y then before = before + e.h end end
        if before == 0 then return end
        local points = {}
        for i = 1, f:GetNumPoints() do points[i] = { f:GetPoint(i) } end
        a.items[#a.items + 1] = { f = f, y = y, before = before, points = points, up = 0 }
    end
    for _, r in ipairs(pool.rows) do addItem(r.leftCell); addItem(r.rightCell) end
    for _, h in ipairs(pool.headers) do addItem(h); if h:IsShown() then addItem(h._addBtn) end end
    for _, list in ipairs({ pool.raidBgs, pool.seps, pool.sepShadows }) do
        for _, f in ipairs(list) do addItem(f) end
    end
    a.child  = pool.headers[1]:GetParent()
    a.scroll = a.child:GetParent()
    a.fullH  = a.child:GetHeight()
    return a
end

unroll:SetScript("OnUpdate", function(_, dt)
    local a = anim; if not a then unroll:Hide(); return end
    -- A slow frame (rows being built) must not swallow the whole movement.
    a.pos = a.pos + (a.goal - a.pos) * (1 - math.exp(-UNROLL_SPEED * math.min(dt, 1 / 30)))
    if math.abs(a.goal - a.pos) >= 0.5 then place(a, a.pos); return end
    if a.goal == 0 then
        a.rebuild()           -- stops this and lays out the closed list
    else
        place(a, a.total, true)
        CCS.StopUnroll()
        a.arrow:SetTexture(CCS.MEDIA_DIR .. "down_arrow")
    end
end)

-- What was opened last, and where the list was scrolled to: closing it again right
-- after can always go back there.
local opened = {}

-- kind: "boss" (key is its bossKey) or "spell" (key is the ability's).
function CCS.ToggleUnroll(kind, key, pool, rebuild)
    local k = KINDS[kind]
    local open = not k.isOpen(key)
    k.set(key, open)

    -- Clicked again on the way: turn around from here.
    if anim and anim.kind == kind and anim.key == key then
        anim.goal = open and anim.total or 0
        return
    end
    -- How much further the game lets this list scroll than its height says. Read before
    -- anything changes, since the game only updates it a frame later.
    local child  = pool.headers[1]:GetParent()
    local scroll = child:GetParent()
    local at     = scroll:GetVerticalScroll() or 0
    local over   = anim and anim.over
        or math.max(0, (scroll:GetVerticalScrollRange() or 0) - math.max(0, child:GetHeight() - (scroll:GetHeight() or 0)))
    local safe   = 0
    if open then opened.kind, opened.key, opened.at = kind, key, at
    else
        if opened.kind == kind and opened.key == key then safe = opened.at end
        opened.key = nil
    end

    if open or anim then
        -- Something else may still be closing: put this one's flag back while the
        -- list is laid out open.
        if not open then k.force(key, true) end
        rebuild()
        if not open then k.force(key, false) end
    end
    local a = readLayout(pool, kind, key)
    if not a then rebuild(); return end
    a.rebuild = rebuild
    a.over, a.safe = over, open and at or safe
    a.pos  = open and 0 or a.total
    a.goal = open and a.total or 0
    anim = a
    a.arrow:SetTexture(CCS.MEDIA_DIR .. "right_arrow")
    place(a, a.pos)
    unroll:Show()
end

------------------------------------------------------------
-- Banner: raid or dungeon name, how much is on, and the column titles
------------------------------------------------------------

-- Raids without journal art (WoW: Forever) use the game's own loading screens.
-- { file ID, left, right, top, bottom, where the "All" slice is centered }
CCS.RAID_ART = {
    ["Barrow Deeps"]  = { 7963774, 0.12, 0.98, 0.330, 0.532, 0.69 },
    ["Hyjal Summit"]  = { 7963778, 0.12, 0.98, 0.240, 0.442, 0.68 },
    ["Onyxia's Lair"] = { 131863,  0.10, 0.94, 0.225, 0.422, 0.66 },
}

-- Banner art for a journal instance ID, or for a raid name in the table above.
-- Same fields as the table; nil if there is none.
local function bannerArt(instanceID)
    if CCS.RAID_ART[instanceID] then return CCS.RAID_ART[instanceID] end
    if type(instanceID) ~= "number" or not EJ_GetInstanceInfo then return nil end
    local ok, _, _, bgImage, _, loreImage = pcall(EJ_GetInstanceInfo, instanceID)
    if not ok then return nil end
    local art = loreImage or bgImage
    if not art or art == 0 or art == "" then return nil end
    -- A wide strip out of the journal's 390 x 336 picture, inside its painted frame.
    return { art, 0.055, 0.70, 0.24, 0.3335, 0.38 }
end

-- Brushed backing for the raid name strips inside the list (when several raids
-- are shown) and the side tabs. Same finish as the banner, a shade lighter than the list.
function CCS.AddPlainHeader(frame)
    local base = CCS.NewTexture(frame, nil, "BACKGROUND", nil, 0)
    base:SetAllPoints(); base:SetColorTexture(0.13, 0.13, 0.13, 1)
    CCS.AddTiled(frame, "brushed", 512, 1):SetAlpha(0.5)
    CCS.AddSheen(frame, 0.05)
end

-- The panel around the side tabs: carbon, a little weaker than the title bar's.
function CCS.AddTabPanel(frame)
    if not CCS.STEEL_BUTTONS then CCS.AddPlainHeader(frame); return end
    local base = CCS.NewTexture(frame, nil, "BACKGROUND", nil, -1)
    base:SetAllPoints(); base:SetColorTexture(0.05, 0.05, 0.05, 1)
    CCS.AddCarbon(frame):SetAlpha(0.8)
end

function CCS.CreateBanner(parent, edge, height)
    local b = CreateFrame("Frame", nil, parent)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", -edge, -1)
    b:SetPoint("TOPRIGHT", parent, "TOPRIGHT", edge, -1)
    b:SetHeight(height)
    -- No fill of its own: the window's brushed finish shows through.

    local art = CCS.NewTexture(b, nil, "BACKGROUND", nil, 3)
    art:SetPoint("TOPRIGHT"); art:SetPoint("BOTTOMRIGHT"); art:SetWidth(440)
    local shade = CCS.NewTexture(b, nil, "BACKGROUND", nil, 4)
    shade:SetPoint("BOTTOMLEFT"); shade:SetPoint("BOTTOMRIGHT"); shade:SetHeight(height * 0.6)
    CCS.SetFade(shade, 0, 0, 0, 0.25, 0)
    local line = CCS.NewTexture(b, nil, "ARTWORK")
    line:SetPoint("BOTTOMLEFT"); line:SetPoint("BOTTOMRIGHT")
    CCS.KeepLine(b, line, 1); line:SetColorTexture(0.3, 0.3, 0.3, 1)

    local name = CCS._makeFontString(b, "ARTWORK", "GameFontNormalLarge")
    name:SetPoint("TOPLEFT", b, "TOPLEFT", 15, -11)
    local count = CCS._makeFontString(b, "ARTWORK", "GameFontHighlightSmall")
    count:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 15, 11)
    count:SetTextColor(0.72, 0.72, 0.72)

    local cols = CreateFrame("Frame", nil, parent)
    cols:SetPoint("TOPLEFT", b, "BOTTOMLEFT"); cols:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", edge, 0)
    local cbg = CCS.NewTexture(cols, nil, "BACKGROUND")
    cbg:SetAllPoints(); cbg:SetColorTexture(0, 0, 0, 0.28)
    local function col(x, t)
        local fs = CCS._makeFontString(cols, "ARTWORK", "GameFontHighlightSmall")
        fs:SetPoint("LEFT", cols, "LEFT", x, 0)
        fs:SetTextColor(0.45, 0.45, 0.45); fs:SetText(t)
        return fs
    end
    col(15, "Ability"); col(CCS.WARN_X, "Warning")
    local c1, c2 = col(0, "Heroic"), col(0, "Mythic")

    function b.Layout(leftW, isMplus)
        c1:ClearAllPoints(); c1:SetPoint("LEFT", cols, "LEFT", leftW + CCS.TIME_X1, 0)
        c2:ClearAllPoints(); c2:SetPoint("LEFT", cols, "LEFT", leftW + CCS.TIME_X2, 0)
        local single = isMplus or CCS.IsForever   -- no Heroic/Mythic split
        c1:SetText(single and "Countdown" or "Heroic")
        c2:SetShown(not single)
    end
    -- "All" view: a slice of every instance's art. Each slice fades in from its
    -- left neighbour and out into its right one, so there are no hard edges.
    local slices = {}
    local function showSlices(list)
        local n = #list
        for i = n + 1, #slices do slices[i][1]:Hide(); slices[i][2]:Hide() end
        if n == 0 then return end
        local step = math.floor(440 / n)   -- whole pixels, so no gaps show between slices
        for i = 1, n do
            local a = list[i]
            local half = (a[3] - a[2]) * step / 440   -- half a slice, same zoom as a single picture
            local s = slices[i]
            if not s then
                s = { CCS.NewTexture(b, nil, "BACKGROUND", nil, 3), CCS.NewTexture(b, nil, "BACKGROUND", nil, 3) }
                slices[i] = s
            end
            local mid  = -(n - i) * step        -- where this slice is strongest, from the right edge
            local peak = 0.55 * i / n           -- stronger towards the right, like a single picture
            for side = 1, 2 do
                local t = s[side]
                t:SetShown(side == 1 or i < n)  -- the last slice ends at the window edge
                t:SetTexture(a[1])
                t:SetWidth(step)
                t:ClearAllPoints()
                local x = side == 1 and mid or mid + step
                t:SetPoint("TOPRIGHT", b, "TOPRIGHT", x, 0)
                t:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", x, 0)
                local u = side == 1 and a[6] - half or a[6]
                t:SetTexCoord(u, u + half, a[4], a[5])
                if t.SetGradient and CreateColor then
                    t:SetGradient("HORIZONTAL", CreateColor(1, 1, 1, side == 1 and 0 or peak),
                                                CreateColor(1, 1, 1, side == 1 and peak or 0))
                else
                    t:SetAlpha(peak * 0.5)
                end
            end
        end
    end

    -- instanceIDs: journal instances (or RAID_ART names) in this view, one or several.
    function b.SetInstance(text, instanceIDs)
        name:SetText(text)
        local list = {}
        for _, id in ipairs(instanceIDs) do
            local found = bannerArt(id)
            if found then list[#list + 1] = found end
        end
        showSlices(#list > 1 and list or {})
        local a = #list == 1 and list[1] or nil
        art:SetShown(a ~= nil)
        if a then
            art:SetTexture(a[1])
            art:SetTexCoord(a[2], a[3], a[4], a[5])
            if art.SetGradient and CreateColor then
                art:SetGradient("HORIZONTAL", CreateColor(1, 1, 1, 0), CreateColor(1, 1, 1, 0.55))
            else
                art:SetAlpha(0.35)
            end
        end
    end
    function b.SetCount(on, total)
        count:SetText(on .. " of " .. total .. " abilities on")
    end
    return b
end

------------------------------------------------------------
-- Settings panel shell (ui.lua fills it)
------------------------------------------------------------

function CCS.CreateSettingsPanel(win, width, height)
    -- Dims the window and closes the panel when clicked.
    local catcher = CreateFrame("Frame", nil, win)
    catcher:SetAllPoints(win)
    catcher:SetFrameStrata("HIGH"); catcher:SetFrameLevel(119)
    catcher:EnableMouse(true); catcher:Hide()
    local dim = CCS.NewTexture(catcher, nil, "BACKGROUND")
    dim:SetAllPoints(); dim:SetColorTexture(0, 0, 0, 0.4)

    local p = CreateFrame("Frame", nil, win, "BackdropTemplate")
    p:SetSize(width, height)
    p:SetFrameStrata("HIGH"); p:SetFrameLevel(120)
    CCS.SetBox(p, { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 }, true)
    p:SetBackdropColor(0.095, 0.095, 0.095, 1)
    p:SetBackdropBorderColor(0.42, 0.42, 0.42, 1)
    p:EnableMouse(true)
    local head = CreateFrame("Frame", nil, p)
    head:SetPoint("TOPLEFT", 1, -1); head:SetPoint("TOPRIGHT", -1, -1); head:SetHeight(28)
    CCS.AddCarbon(head)
    local t = CCS._makeFontString(head, "ARTWORK", "GameFontNormal")
    t:SetPoint("LEFT", head, "LEFT", 13, 0); t:SetText("Settings")
    p:Hide()

    function p.AddLine(y)
        local l = CCS.NewTexture(p, nil, "ARTWORK")
        l:SetPoint("TOPLEFT", 14, y); l:SetPoint("TOPRIGHT", -14, y)
        CCS.KeepLine(p, l, 1); l:SetColorTexture(0.22, 0.22, 0.22, 1)
    end
    catcher:SetScript("OnMouseDown", function() p:Hide() end)
    p:SetScript("OnShow", function() catcher:Show() end)
    p:SetScript("OnHide", function() catcher:Hide() end)
    win:HookScript("OnHide", function() p:Hide() end)
    return p
end

------------------------------------------------------------
-- Sound picker
------------------------------------------------------------

local PICK_W, PICK_H   = 440, 322
local LIST_TOP, LIST_B = 70, 8
local TITLE_H, CELL_H  = 19, 23
local GROUP_NAMES      = { "Conditions", "Movement", "Mechanics", "Alerts" }  -- order of CCS.SOUND_GROUPS

local picker

local function hexRGB(code)
    local r, g, b = (code or ""):match("^|c%x%x(%x%x)(%x%x)(%x%x)")
    if not r then return 0.85, 0.85, 0.85 end
    return tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255
end

local function buildPicker()
    local p = CreateFrame("Frame", "CCSSoundPicker", UIParent, "BackdropTemplate")
    p:SetSize(PICK_W, PICK_H)
    p:SetFrameStrata("HIGH"); p:SetFrameLevel(210)
    p:SetClampedToScreen(true); p:EnableMouse(true)
    p:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    p:SetBackdropColor(0.095, 0.095, 0.095, 1)
    p:SetBackdropBorderColor(0.42, 0.42, 0.42, 1)
    p:Hide()

    local catcher = CreateFrame("Frame", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("HIGH"); catcher:SetFrameLevel(209)
    catcher:EnableMouse(true); catcher:Hide()
    catcher:SetScript("OnMouseDown", function() p:Hide() end)
    if CCSStandaloneWindow then
        local dim = CCS.NewTexture(catcher, nil, "BACKGROUND")
        dim:SetAllPoints(CCSStandaloneWindow); dim:SetColorTexture(0, 0, 0, 0.4)
        CCSStandaloneWindow:HookScript("OnHide", function() p:Hide() end)
    end

    -- Head: which ability this is for, and search.
    local head = CreateFrame("Frame", nil, p)
    head:SetPoint("TOPLEFT", 1, -1); head:SetPoint("TOPRIGHT", -1, -1); head:SetHeight(34)
    CCS.AddCarbon(head)
    local icon = CCS.NewTexture(head, nil, "ARTWORK")
    icon:SetSize(20, 20); icon:SetPoint("LEFT", head, "LEFT", 8, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local search = CreateFrame("EditBox", nil, head, "BackdropTemplate")
    search:SetSize(150, 20); search:SetPoint("RIGHT", head, "RIGHT", -8, 0)
    CCS.SetBox(search, { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    search:SetBackdropColor(0.05, 0.05, 0.05, 1)
    search:SetBackdropBorderColor(CCS.EDGE_REST, CCS.EDGE_REST, CCS.EDGE_REST, 1)
    search:SetFontObject("GameFontHighlightSmall")
    search:SetTextInsets(6, 6, 0, 0); search:SetAutoFocus(false); search:SetMaxLetters(64)
    local hint = CCS._makeFontString(search, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("LEFT", search, "LEFT", 7, 0); hint:SetText("Search sounds...")
    local name = CCS._makeFontString(head, "ARTWORK", "GameFontNormal")
    name:SetPoint("LEFT", icon, "RIGHT", 7, 0); name:SetPoint("RIGHT", search, "LEFT", -8, 0)
    name:SetJustifyH("LEFT"); name:SetWordWrap(false)

    local sections, lines = {}, {}
    local filter, query, offset, maxOffset = "all", "", 0, 0
    local render

    -- Filter buttons.
    local filters = {}
    local function relist()
        lines = {}
        local function add(sec)
            local hits = {}
            for _, it in ipairs(sec.items) do
                if query == "" or it.search:find(query, 1, true) then hits[#hits + 1] = it end
            end
            if #hits == 0 then return end
            lines[#lines + 1] = { title = sec.title, sec = sec }
            for i = 1, #hits, sec.cols do
                local ln = { sec = sec }
                for j = 1, sec.cols do ln[j] = hits[i + j - 1] end
                lines[#lines + 1] = ln
            end
        end
        for _, sec in ipairs(sections) do
            if filter == "all" or sec.key == filter then add(sec) end
        end
        -- Furthest offset that still fills the list.
        local room, first = PICK_H - LIST_TOP - LIST_B, #lines + 1
        while first > 1 do
            room = room - (lines[first - 1].title and TITLE_H or CELL_H)
            if room < 0 then break end
            first = first - 1
        end
        maxOffset = math.max(0, first - 1)
        offset = 0
        for _, f in ipairs(filters) do CCS.SetSelected(f, f._key == filter, false, unpack(CCS.ACCENT)) end
        render()
    end

    local function addFilter(key, label, r, g, b)
        local f = CreateFrame("Button", nil, p)
        f:SetHeight(18)
        local bg = CCS.NewTexture(f, nil, "BACKGROUND")
        bg:SetAllPoints(); bg:SetColorTexture(0.09, 0.09, 0.09, 1)
        CCS.KeepInside(f, bg)
        CCS.AddSheen(f, 0.09); CCS.StyleControl(f)
        f._fs = CCS._makeFontString(f, "OVERLAY", "GameFontHighlightSmall")
        f._fs:SetPoint("CENTER"); f._fs:SetText(label); f._fs:SetTextColor(r, g, b)
        f._key = key
        f:SetScript("OnClick", function()
            filter, query = key, ""
            search:SetText("")
            relist()
        end)
        filters[#filters + 1] = f
    end
    addFilter("all", "All", 1, 1, 1)
    for i, g in ipairs(CCS.SOUND_GROUPS) do
        addFilter("g" .. i, GROUP_NAMES[i] or ("Group " .. i), hexRGB(g.color))
    end
    addFilter("marker", "Markers", 0.85, 0.85, 0.85)
    addFilter("other", "Other addons", 0.85, 0.85, 0.85)
    local function layoutFilters()
        local x = 8
        for _, f in ipairs(filters) do
            local w = math.ceil(f._fs:GetStringWidth()) + 14
            f:SetWidth(w)
            f:ClearAllPoints(); f:SetPoint("TOPLEFT", p, "TOPLEFT", x, -43)
            x = x + w + 4
        end
    end

    -- List.
    local list = CreateFrame("Frame", nil, p)
    list:SetPoint("TOPLEFT", 8, -LIST_TOP); list:SetPoint("BOTTOMRIGHT", -14, LIST_B)
    local none = CCS._makeFontString(list, "ARTWORK", "GameFontDisableSmall")
    none:SetPoint("TOP", list, "TOP", 0, -30); none:SetText("No sounds found.")

    local titles, cells = {}, {}
    local function preview(item)
        local value = item.value
        if value == "__default__" then value = p._default end
        local path = value and CCS.ResolvePath(value)
        if path then PlaySoundFile(path, CCS.GetChannel()) end
    end

    local function getCell(i)
        local c = cells[i]
        if c then return c end
        c = CreateFrame("Button", nil, list)
        c:SetHeight(20)
        local bg = CCS.NewTexture(c, nil, "BACKGROUND", nil, 0)
        bg:SetAllPoints(); bg:SetColorTexture(0.12, 0.12, 0.12, 1)
        local tint = CCS.NewTexture(c, nil, "BACKGROUND", nil, 1)
        tint:SetAllPoints()
        CCS.KeepInside(c, bg); CCS.KeepInside(c, tint)
        local strip = CCS.NewTexture(c, nil, "ARTWORK")
        strip:SetPoint("TOPLEFT"); strip:SetPoint("BOTTOMLEFT"); strip:SetWidth(2)
        local play = CreateFrame("Button", nil, c)
        play:SetSize(20, 20); play:SetPoint("RIGHT", c, "RIGHT", -1, 0)
        local tri = CCS.NewTexture(play, nil, "ARTWORK")
        tri:SetTexture(CCS.MEDIA_DIR .. "right_arrow"); tri:SetSize(11, 11); tri:SetPoint("CENTER")
        play:Hide()
        local tag = CCS._makeFontString(c, "ARTWORK", "GameFontDisableSmall")
        tag:SetPoint("RIGHT", c, "RIGHT", -7, 0)
        local fs = CCS._makeFontString(c, "ARTWORK", "GameFontHighlightSmall")
        fs:SetPoint("LEFT", c, "LEFT", 9, 0); fs:SetPoint("RIGHT", c, "RIGHT", -20, 0)
        fs:SetJustifyH("LEFT"); fs:SetWordWrap(false)

        function c.paint()
            local it = c._item; if not it then return end
            local r, g, b = c._r, c._g, c._b
            local sel = it.value == p._value
            tint:SetShown(sel)
            if sel then CCS.SetFade(tint, r, g, b, 0.12, 0.28) end
            strip:SetColorTexture(r * 0.8, g * 0.8, b * 0.8, 1)
            if c._over then  CCS.SetEdgeColor(c, CCS.EDGE_HOVER)
            elseif sel then  CCS.SetEdgeColor(c, r * 0.6, g * 0.6, b * 0.6)
            else             CCS.SetEdgeColor(c, 0.2) end
            if sel or c._over then fs:SetTextColor(1, 1, 1) else fs:SetTextColor(r, g, b) end
            fs:SetText(it.label)
            tag:SetText(it.tag or "")
            tag:SetShown(not c._over)
            play:SetShown(c._over and true or false)
        end
        -- The arrow is its own button, so moving onto it leaves the cell.
        local function over() c._over = true; c.paint() end
        local function out()
            if c:IsMouseOver() then return end
            c._over = false; c.paint()
        end
        c:SetScript("OnEnter", over);    c:SetScript("OnLeave", out)
        play:SetScript("OnEnter", over); play:SetScript("OnLeave", out)
        play:SetScript("OnClick", function() if c._item then preview(c._item) end end)
        c:SetScript("OnClick", function()
            local it, cb = c._item, p._onPick
            p:Hide()
            if it and cb then cb(it.value) end
        end)
        cells[i] = c
        return c
    end

    -- Scrollbar.
    local track = CreateFrame("Frame", nil, p)
    track:SetWidth(6)
    track:SetPoint("TOPRIGHT", -2, -LIST_TOP); track:SetPoint("BOTTOMRIGHT", -2, LIST_B)
    track:EnableMouse(true)
    local thumb = CCS.NewTexture(track, nil, "ARTWORK")
    thumb:SetColorTexture(0.5, 0.5, 0.5, 0.7); thumb:SetWidth(6)

    render = function()
        local room, y, i = PICK_H - LIST_TOP - LIST_B, 0, offset + 1
        local nt, nc, shown = 0, 0, 0
        local listW = PICK_W - 22
        while lines[i] do
            local ln = lines[i]
            local h = ln.title and TITLE_H or CELL_H
            if y + h > room then break end
            local sec = ln.sec
            if ln.title then
                nt = nt + 1
                local fs = titles[nt]
                if not fs then
                    fs = CCS._makeFontString(list, "ARTWORK", "GameFontHighlightSmall")
                    titles[nt] = fs
                end
                fs:ClearAllPoints(); fs:SetPoint("LEFT", list, "TOPLEFT", 0, -(y + TITLE_H / 2))
                fs:SetText(ln.title)
                fs:SetTextColor(sec.r * 0.65, sec.g * 0.65, sec.b * 0.65); fs:Show()
            else
                local w = (listW - (sec.cols - 1) * 4) / sec.cols
                for j = 1, sec.cols do
                    local it = ln[j]
                    if it then
                        nc = nc + 1
                        local c = getCell(nc)
                        c._item, c._r, c._g, c._b = it, sec.r, sec.g, sec.b
                        if it.r then c._r, c._g, c._b = it.r, it.g, it.b end
                        c:ClearAllPoints(); c:SetPoint("TOPLEFT", list, "TOPLEFT", (j - 1) * (w + 4), -y)
                        c:SetWidth(w); c:Show()
                        c._over = c:IsMouseOver() and true or false
                        c.paint()
                    end
                end
            end
            y, i, shown = y + h, i + 1, shown + 1
        end
        for k = nt + 1, #titles do titles[k]:Hide() end
        for k = nc + 1, #cells do cells[k]:Hide() end
        none:SetShown(#lines == 0)

        track:SetShown(maxOffset > 0)
        if maxOffset > 0 then
            local th = math.max(20, room * shown / #lines)
            thumb:SetHeight(th)
            thumb:ClearAllPoints()
            thumb:SetPoint("TOP", track, "TOP", 0, -(room - th) * offset / maxOffset)
        end
    end

    local function scrollTo(v)
        v = math.max(0, math.min(maxOffset, v))
        if v ~= offset then offset = v; render() end
    end
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel", function(_, delta) scrollTo(offset - delta * 2) end)
    track:SetScript("OnMouseDown", function(self)
        self:SetScript("OnUpdate", function(this)
            if not IsMouseButtonDown("LeftButton") then this:SetScript("OnUpdate", nil); return end
            local top, h = this:GetTop(), this:GetHeight()
            if not top or not h or h <= 0 then return end
            local cy = select(2, GetCursorPosition()) / this:GetEffectiveScale()
            scrollTo(math.floor(math.max(0, math.min(1, (top - cy) / h)) * maxOffset + 0.5))
        end)
    end)

    search:SetScript("OnTextChanged", function(self)
        local q = (self:GetText() or "")
        hint:SetShown(q == "")
        q = q:lower()
        if q == query then return end
        query = q
        if q ~= "" then filter = "all" end   -- typing searches everything
        relist()
    end)
    search:SetScript("OnEscapePressed", function() p:Hide() end)
    p:SetScript("OnHide", function()
        catcher:Hide(); track:SetScript("OnUpdate", nil)
        search:ClearFocus()
    end)

    -- Sort the dropdown's items into sections.
    local function buildSections(dd)
        local function sec(key, title, r, g, b, cols)
            local s = { key = key, title = title, r = r, g = g, b = b, cols = cols or 4, items = {} }
            sections[#sections + 1] = s
            return s
        end
        sections = {}
        local own, groups = sec("own", "For this ability", 0.7, 0.7, 0.7, 2), {}
        for i, g in ipairs(CCS.SOUND_GROUPS) do
            local r, gg, b = hexRGB(g.color)
            groups[i] = sec("g" .. i, GROUP_NAMES[i] or ("Group " .. i), r, gg, b)
        end
        local more   = sec("more",   "More", 0.85, 0.85, 0.85)
        local marker = sec("marker", "Raid markers", 0.85, 0.85, 0.85)
        local other  = sec("other",  "Other addons", 0.75, 0.75, 0.75, 2)

        local pinned = 1 + (dd._suggestN or 0)   -- the default, then suggestions
        for i, item in ipairs(dd._items) do
            local value = item.value
            local it, dest = { value = value }, nil
            if i <= pinned then
                dest = own
                local real = value
                if value == "__default__" then real, it.tag = dd._defaultSound, "default" end
                it.label = real and CCS.SoundLabel(real) or "No sound"
                it.r, it.g, it.b = CCS.SoundRGB(real)
            else
                it.label = CCS.SoundLabel(value)
                local bare = CCS.BareSoundName(value)
                local low  = bare and bare:lower()
                local g    = low and CCS.SOUND_GROUP_OF[low]
                if g then                            dest = groups[g.group]
                elseif low and CCS._rmIcon[low] then dest = marker
                elseif low then                      dest = more
                else                                 dest = other end
            end
            it.search = CCS.StripColor(it.label):lower()
            dest.items[#dest.items + 1] = it
        end
    end

    function p.Open(anchor, dd, ability)
        if p:IsShown() then p:Hide() end
        p._value, p._default = dd:GetValue() or "__default__", dd._defaultSound
        p._onPick = function(value)
            -- The row may have been rebound while this was open.
            if dd._abilityKey ~= ability.key then return end
            dd:SetValue(value)
            if dd._onSelect then dd._onSelect(value) end
        end
        local id  = CCS._scalarSpellID(ability.privateID)
        local tex = id and C_Spell.GetSpellTexture(id)
        if tex then icon:SetTexture(tex) else icon:SetColorTexture(0.2, 0.2, 0.2, 1) end
        name:SetText(ability._event and CCS.EVENT_LABEL[ability._event] or ability.label or "")
        buildSections(dd)
        filter, query = "all", ""
        search:SetText("")
        layoutFilters()
        p:SetScale(anchor:GetEffectiveScale() / UIParent:GetEffectiveScale())
        p:ClearAllPoints(); p:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -110, -2)
        catcher:Show(); p:Show()
        relist()
        search:SetFocus()
    end
    return p
end

function CCS.OpenSoundPicker(anchor, dd, ability)
    if InCombatLockdown() then
        print("|cffffff00CCS:|r Cannot change settings during combat.")
        return
    end
    picker = picker or buildPicker()
    picker.Open(anchor, dd, ability)
end
