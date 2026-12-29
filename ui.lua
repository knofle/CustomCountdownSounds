-- ui.lua
local addonName = ...

-- Sound chips, picker, banner and Settings panel. Switched in newlook.lua; with it
-- off, everything below falls back to the previous layout.
local NEW = CCS.NEW_LOOK

-- Live search filter for the ability list (lowercased). Empty = no filter.
local searchQuery = ""

------------------------------------------------------------
-- Tiny utilities
------------------------------------------------------------

-- Font registry: makeFontString remembers each label so applyFont() re-fonts all.
local _fontStrings = {}   -- { fs = <fontstring>, bold = <bool>, size = <n> }

-- Bundled fonts: bold for large headings, regular elsewhere.
local FONT_REGULAR = CCS.FONT_REGULAR
local FONT_BOLD    = CCS.FONT_BOLD

-- Headings use a *Large font object; the name picks the weight.
local function wantsBold(fontObject)
    return type(fontObject) == "string" and fontObject:find("Large") ~= nil
end

-- GetFont can return size 0 (truthy in Lua, renders nothing); guard it.
local DEFAULT_FACE = "Fonts\\FRIZQT__.TTF"
local function okSize(n)
    if type(n) == "number" and n > 0 then return n end
    return 12
end

-- Re-issue SetText to force a redraw once font glyphs load (clear first so it's
-- not optimised away).
local function refreshText(fs)
    local t = fs:GetText()
    if t and t ~= "" then
        fs:SetText("")
        fs:SetText(t)
    end
end

local function setFontSafe(fs, path, size, flags, fbFace, fbSize, fbFlags)
    if path and fs:SetFont(path, okSize(size), flags or "") then return true end
    fs:SetFont(fbFace or DEFAULT_FACE, okSize(fbSize or size), fbFlags or flags or "")
    return false
end

local function makeFontString(parent, layer, fontObject)
    local fs = parent:CreateFontString(nil, layer, fontObject)
    -- Keep the template's size and flags; only the face changes. The captured
    -- face is the fallback if our own font ever fails to load.
    local face, size, flags = fs:GetFont()
    local entry = {
        fs = fs, face = face or DEFAULT_FACE, size = okSize(size),
        flags = flags or "", bold = wantsBold(fontObject),
    }
    _fontStrings[#_fontStrings + 1] = entry
    -- Apply straight away, so rows pooled later (during prewarm) match too.
    setFontSafe(fs, entry.bold and FONT_BOLD or FONT_REGULAR,
                entry.size, entry.flags, entry.face, entry.size, entry.flags)
    return fs
end

local _templateBtnFS = {}  -- fontstrings from UIPanelButtonTemplate buttons

local function applyFont()
    local allOk = true
    for _, e in ipairs(_fontStrings) do
        if e.fs then
            if not setFontSafe(e.fs, e.bold and FONT_BOLD or FONT_REGULAR,
                        e.size, e.flags, e.face, e.size, e.flags) then allOk = false end
            refreshText(e.fs)
        end
    end
    -- Dropdown labels and menu-row fontstrings (created in widgets.lua). Button
    -- labels use _ccsDefault{Face,Flags}; pooled menu rows use _ccsFace/_ccsFlags.
    -- Accept either so both get re-fonted.
    for _, fs in ipairs(CCS._ddLabels or {}) do
        local size  = fs._ccsSize or 10
        local flags = fs._ccsDefaultFlags or fs._ccsFlags or ""
        local face  = fs._ccsDefaultFace  or fs._ccsFace
        if not setFontSafe(fs, FONT_REGULAR, size, flags, face, size, flags) then allOk = false end
        refreshText(fs)
    end
    -- Template button labels (Raid, Mythic+, Help, etc.).
    for _, e in ipairs(_templateBtnFS) do
        if e.fs then
            if not setFontSafe(e.fs, FONT_REGULAR, e.size, e.flags, e.face, e.size, e.flags) then allOk = false end
            refreshText(e.fs)
        end
    end
    -- Boxes that auto-size to their button text must re-measure after a font
    -- change, or wider glyphs overflow their fixed width.
    if CCS._sizeModuleBox then CCS._sizeModuleBox() end
    if CCS._sizeSeasonBox then CCS._sizeSeasonBox() end
    if CCS._sizeWarnBox   then CCS._sizeWarnBox()   end
    if CCS._sizeCdBox     then CCS._sizeCdBox()     end
    if CCS._sizeRaidTabStrip then CCS._sizeRaidTabStrip() end

    return allOk
end
CCS._applyFont = applyFont
CCS._makeFontString = makeFontString

-- Glyphs may load a few frames after login. Retry applyFont until one pass
-- lands cleanly (nothing fell back to the default face), then stop, instead of
-- firing a fixed burst of passes over the whole prewarmed row pool.
local _reapplyScheduled = false
local function scheduleFontReapply()
    if _reapplyScheduled then return end
    _reapplyScheduled = true
    local attempts = 0
    local function retry()
        attempts = attempts + 1
        if applyFont() or attempts >= 5 then
            _reapplyScheduled = false
            return
        end
        C_Timer.After(0.2, retry)
    end
    C_Timer.After(0.1, retry)
end

-- Register a UIPanelButtonTemplate button's label so applyFont restyles it.
local function registerButtonFont(btn)
    local fs = btn:GetFontString()
    if not fs then return end
    local face, size, flags = fs:GetFont()
    _templateBtnFS[#_templateBtnFS + 1] = {
        fs = fs, face = face or DEFAULT_FACE, size = okSize(size), flags = flags or "",
    }
end
CCS._registerButtonFont = registerButtonFont

local function withCombatGuard(fn)
    if InCombatLockdown() then
        print("|cffffff00CCS:|r Cannot change settings during combat.")
        return
    end
    fn()
end

-- Sub-row sounds register via the parent's pass; always refresh the parent.
local function refreshOwningAbility(a)
    if not a then return end
    local target = (a._event and a._parent) or a
    CCS.RefreshAbility(target.key, target)
end

local function setButtonBg(btn, r, g, b, a)
    if not btn._bg then
        local tex = btn:CreateTexture(nil, "BACKGROUND")
        tex:SetAllPoints()
        btn._bg = tex
        CCS.KeepInside(btn, tex)
    end
    btn._bg:SetColorTexture(r, g, b, a or 1)
end

-- "|cffRRGGBB" -> r, g, b (0-1), falling back to the gold accent.
local function colorRGB(code)
    local r, g, b = (code or ""):match("^|c%x%x(%x%x)(%x%x)(%x%x)")
    if not r then return unpack(CCS.ACCENT) end
    return tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255
end

-- isTab: softer sheen and border, and dimmed until hovered or selected.
local function stripButtonBorder(btn, isTab)
    if btn.Left   then btn.Left:Hide()   end
    if btn.Middle then btn.Middle:Hide() end
    if btn.Right  then btn.Right:Hide()  end
    setButtonBg(btn, 0.10, 0.10, 0.10)
    CCS.AddSheen(btn, isTab and 0.05 or 0.09)
    CCS.StyleControl(btn, isTab and 0.16 or nil)
    if isTab then
        if NEW then CCS.KeepInside(btn, CCS.AddMutedCarbon(btn, 1)) end   -- over the flat fill, under the sheen
        btn:HookScript("OnEnter", function(self) self:SetAlpha(1) end)
        btn:HookScript("OnLeave", function(self) self:SetAlpha(self._ccsSelected and 1 or 0.75) end)
    end
    -- Every custom button funnels through here, so register its label for
    -- font restyling in the same place.
    registerButtonFont(btn)
end

-- Brighten a border on hover (reads the resting colour so green survives).
local function addBorderHighlight(widget, border, r, g, b)
    if not widget or not border then return end
    r, g, b = r or CCS.EDGE_HOVER, g or CCS.EDGE_HOVER, b or CCS.EDGE_HOVER

    widget:HookScript("OnEnter", function()
        if border._ccsHover then return end
        border._ccsHover = true
        border._ccsR, border._ccsG, border._ccsB, border._ccsA = border:GetBackdropBorderColor()
        border:SetBackdropBorderColor(r, g, b, 1)
    end)
    widget:HookScript("OnLeave", function()
        if not border._ccsHover then return end
        border._ccsHover = false
        border:SetBackdropBorderColor(border._ccsR or 0.35, border._ccsG or 0.35,
                                      border._ccsB or 0.35, border._ccsA or 1)
    end)
end

local function stripCheckBorder(cb)
    local nt = cb:GetNormalTexture();    if nt then nt:SetTexture("") end
    local pt = cb:GetPushedTexture();    if pt then pt:SetTexture("") end
    local ht = cb:GetHighlightTexture(); if ht then ht:SetTexture("") end
    local dt = cb:GetDisabledTexture();  if dt then dt:SetTexture("") end
    cb:SetNormalTexture("")
    cb:SetPushedTexture("")
    cb:SetHighlightTexture("")
    cb:SetDisabledTexture("")
    if CCS.CRISP_TICKS then CCS.StyleTickbox(cb); return end
    cb:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
    local t = cb:GetCheckedTexture()
    if t then t:SetVertexColor(0.9, 0.9, 0.9, 1) end

    if not cb._ccsBg then
        local bg = cb:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0, 0, 0, 1)
        cb._ccsBg = bg
    end

    if not cb._ccsBorder then
        local border = CreateFrame("Frame", nil, cb, "BackdropTemplate")
        border:SetAllPoints()
        border:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        border:SetBackdropBorderColor(CCS.EDGE_REST, CCS.EDGE_REST, CCS.EDGE_REST, 1)
        border:SetFrameLevel(cb:GetFrameLevel() + 1)
        cb._ccsBorder = border
        addBorderHighlight(cb, border)
    end
end
CCS._stripCheckBorder = stripCheckBorder

local function setAdvancedCbBorder(cb, isAdvanced)
    if cb and cb.SetGreen then cb.SetGreen(isAdvanced); return end
    if not cb or not cb._ccsBorder then return end
    local b = cb._ccsBorder
    local r, g, bl = CCS.EDGE_REST, CCS.EDGE_REST, CCS.EDGE_REST
    if isAdvanced then r, g, bl = 0.30, 0.60, 0.30 end
    if b._ccsHover then
        -- Rows are pooled: if this one is rebound while the mouse is over it,
        -- update the colour OnLeave will restore, or it would repaint the
        -- previous ability's colour onto the new one.
        b._ccsR, b._ccsG, b._ccsB, b._ccsA = r, g, bl, 1
    else
        b:SetBackdropBorderColor(r, g, bl, 1)
    end
end

-- Tooltip on a frame. Chains existing OnEnter (not HookScript: rebindAll would stack).
local function addTooltip(frame, title, body, anchorLeft)
    frame:EnableMouse(true)

    if not frame._ccsTipHooked then
        frame._ccsPrevEnter = frame:GetScript("OnEnter")
        frame._ccsPrevLeave = frame:GetScript("OnLeave")
        frame._ccsTipHooked = true
    end

    frame._ccsTipTitle = title
    frame._ccsTipBody  = body
    frame._ccsTipLeft  = anchorLeft

    frame:SetScript("OnEnter", function(self)
        if self._ccsPrevEnter then self._ccsPrevEnter(self) end
        if self._ccsTipLeft then
            -- Open to the left, matching the ability tooltip.
            GameTooltip:SetOwner(self, "ANCHOR_NONE")
            GameTooltip:SetPoint("TOPRIGHT", self, "TOPLEFT", -10, 0)
        else
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        end
        GameTooltip:AddLine(self._ccsTipTitle, 1, 1, 1)
        if self._ccsTipBody then GameTooltip:AddLine(self._ccsTipBody, 0.8, 0.8, 0.8, true) end
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function(self)
        if self._ccsPrevLeave then self._ccsPrevLeave(self) end
        GameTooltip:Hide()
    end)
end

-- Exposed for custom_auras.lua, which builds a button in the same style.
CCS._addTooltip        = addTooltip
CCS._addBorderHighlight = addBorderHighlight


local CATEGORY_NAME = "Custom Countdown Sounds"

-- dropdown widget lives in widgets.lua
local CCS_CreateDropdown = CCS.CreateDropdown

------------------------------------------------------------
-- Sound / item helpers
------------------------------------------------------------

local COUNTDOWN_KEYS = {
    "file:2s", "file:2,5s",
    "file:3s", "file:3,5s",
    "file:4s", "file:4,5s",
    "file:5s",
    -- 5.5s and up removed: Blizzard caps aura sound files at 5 seconds, so
    -- longer countdown files no longer play.
}
local COUNTDOWN_LABELS = {
    ["file:2s"]="2.0 Seconds",   ["file:2,5s"]="2.5 Seconds",
    ["file:3s"]="3.0 Seconds",   ["file:3,5s"]="3.5 Seconds",
    ["file:4s"]="4.0 Seconds",   ["file:4,5s"]="4.5 Seconds",
    ["file:5s"]="5.0 Seconds",   ["file:5,5s"]="5.5 Seconds",
    ["file:6s"]="6.0 Seconds",   ["file:6,5s"]="6.5 Seconds",
    ["file:7s"]="7.0 Seconds",   ["file:7,5s"]="7.5 Seconds",
    ["file:8s"]="8.0 Seconds",   ["file:8,5s"]="8.5 Seconds",
    ["file:9s"]="9.0 Seconds",   ["file:9,5s"]="9.5 Seconds",
    ["file:10s"]="10.0 Seconds", ["file:10,5s"]="10.5 Seconds",
    ["file:11s"]="11.0 Seconds", ["file:11,5s"]="11.5 Seconds",
    ["file:12s"]="12.0 Seconds", ["file:12,5s"]="12.5 Seconds",
    ["file:13s"]="13.0 Seconds",
    ["file:3sfull"]="3.0 Seconds", ["file:3,5sfull"]="3.5 Seconds",
}

local function prettifyKey(key)
    if not key then return "none" end
    -- Custom label for a file: sound, if one is defined in sounds.lua.
    local custom = CCS.FILE_SOUND_LABELS and CCS.FILE_SOUND_LABELS[key]
    if custom then return custom end
    local s = key:gsub("^file:", ""):gsub("_", " ")
    -- Capitalise word-initial letters only.
    s = s:gsub("^(%a)", string.upper)
    s = s:gsub("(%s)(%a)", function(sp, ch) return sp .. ch:upper() end)
    return s
end

local function shortCountdownLabel(key)
    if not key then return nil end
    local full = COUNTDOWN_LABELS[key]
    if full then
        local n = full:match("^([%d%.]+)")
        if n then
            n = n:gsub("%.0$", "")  -- "6.0" -> "6"
            return n .. "s"
        end
        return full
    end
    return prettifyKey(key)
end

local function getDefaultWarn(ability)
    return CCS.WarnDefault(ability)
end

local function getDefaultCountdown(ability, diff)
    return CCS.CountdownDefault(ability, diff)
end

local function hasHeroic(ability) return ability.soundH ~= nil or CCS.GetCountdownOverride(ability.key, "H") ~= nil end
local function hasMythic(ability)  return ability.soundM ~= nil or CCS.GetCountdownOverride(ability.key, "M") ~= nil end

-- Prettify CCS sound labels; raid markers get the target icon + "RM" tag.
local RAID_ICON_TEX = " |TInterface\\TargetingFrame\\UI-RaidTargetingIcon_%d:0|t"
local RM_ICON_INDEX = {
    star = 1, circle = 2, diamond = 3, triangle = 4,
    moon = 5, square = 6, cross = 7, skull = 8,
}
local function decorateSoundName(name)
    -- The registered name already carries the coloured "CCS:" tag; reduce to
    -- the bare sound name and rebuild the label from it.
    local rest = (CCS.BareSoundName and CCS.BareSoundName(name)) or name:match("^CCS:%s*(.+)$")
    if not rest then return name end
    local pretty = rest:sub(1, 1):upper() .. rest:sub(2)
    -- Light-blue "CCS:" tag on every one of ours.
    local tag = (CCS.TAG_COLOR or "|cff9fd6f5") .. "CCS:|r "
    local idx = RM_ICON_INDEX[rest:lower()]
    if idx then
        return tag .. "RM " .. pretty .. RAID_ICON_TEX:format(idx)
    end
    -- Slight per-group tint on the name itself, if it belongs to a group.
    local g = CCS.SOUND_GROUP_OF and CCS.SOUND_GROUP_OF[rest:lower()]
    if g then
        return tag .. g.color .. pretty .. "|r"
    end
    return tag .. pretty
end

-- For the chips and the picker: a clean name (no "CCS:" tag) and the group tint.
CCS._rmIcon = RM_ICON_INDEX
function CCS.SoundLabel(value)
    if not value then return "none" end
    if CCS.FILE_SOUND_LABELS[value] then return CCS.FILE_SOUND_LABELS[value] end
    local bare = CCS.BareSoundName(value) or CCS.StripColor(value)
    local idx  = RM_ICON_INDEX[bare:lower()]
    if idx then return prettifyKey(bare) .. RAID_ICON_TEX:format(idx) end
    return prettifyKey(bare)
end
function CCS.SoundRGB(value)
    local bare = value and (CCS.BareSoundName(value) or value)
    local g    = bare and CCS.SOUND_GROUP_OF[bare:lower()]
    if not g then return 0.78, 0.78, 0.78 end
    return colorRGB(g.color)
end

local cachedSoundItems    = nil
local _warnItemsCache     = {}
local _countdownItemsCache = {}
-- Spell IDs already handed to the client to cache. RequestLoadSpellData is a
-- one-shot, so there's no point re-requesting on every rebind.
local _spellDataRequested = {}

local function getSoundItems()
    if cachedSoundItems then return cachedSoundItems end
    local LSM   = LibStub and LibStub("LibSharedMedia-3.0", true)
    local items = {}
    if LSM then
        -- LSM:List returns its internal table by reference — copy before sorting,
        -- otherwise we'd mutate the list every other addon sees.
        local raw  = LSM:List("sound") or {}
        local list = {}
        for i = 1, #raw do list[i] = raw[i] end
        -- CCS non-RM first (alphabetical), then CCS RM (Skull → Star), then everything else.
        -- Grouped CCS sounds first (in the order defined in sounds.lua, each
        -- group's own order preserved), then ungrouped CCS sounds, then the
        -- raid markers, then everything from other addons.
        local function sortKey(name)
            local rest = (CCS.BareSoundName and CCS.BareSoundName(name)) or name:match("^CCS:%s*(.+)$")
            if rest then
                local low = rest:lower()
                local idx = RM_ICON_INDEX[low]
                if idx then
                    return "2" .. string.format("%02d", 99 - idx)
                end
                local g = CCS.SOUND_GROUP_OF and CCS.SOUND_GROUP_OF[low]
                if g then
                    return "0" .. string.format("%02d%02d", g.group, g.order)
                end
                return "1" .. low
            end
            return "3" .. name:lower()
        end
        table.sort(list, function(a, b) return sortKey(a) < sortKey(b) end)
        for _, name in ipairs(list) do
            items[#items + 1] = { label = decorateSoundName(name), value = name }
        end
    end
    cachedSoundItems = items
    return items
end

local function buildWarnItems(defaultKey, suggest)
    -- Cache key folds in the suggestions, since they are per-ability.
    local k = (defaultKey or "__nil__")
    if suggest and #suggest > 0 then k = k .. "|" .. table.concat(suggest, ",") end
    if _warnItemsCache[k] then return _warnItemsCache[k] end
    local short = prettifyKey(defaultKey)
    local items = {{ label = short .. " (default)", shortLabel = short, value = "__default__" }}
    -- Pinned per-ability suggestions, right under the default. These are warn
    -- values (bundled name or file:) that aren't in LSM but are handy for this
    -- boss. A separator marks where the full LSM list begins.
    if suggest and #suggest > 0 then
        for _, val in ipairs(suggest) do
            local lbl = prettifyKey(val)
            items[#items + 1] = { label = lbl, shortLabel = lbl, value = val }
        end
    end
    for _, item in ipairs(getSoundItems()) do
        items[#items + 1] = { label = item.label, shortLabel = item.label, value = item.value }
    end
    _warnItemsCache[k] = items
    return items
end

local function buildCountdownItems(defaultKey)
    local k = defaultKey or "__nil__"
    if _countdownItemsCache[k] then return _countdownItemsCache[k] end
    -- Always one decimal: "6" -> "6.0", "6.5" -> "6.5".
    local function shortNum(s)
        local n = s:match("^([%d%.]+)")
        if not n then return s end
        if not n:find("%.") then n = n .. ".0" end
        return n
    end
    local shortDef = defaultKey and (COUNTDOWN_LABELS[defaultKey] or prettifyKey(defaultKey)) or "off"
    local items = {{ label = shortDef .. " (default)", shortLabel = shortNum(shortDef), value = "__default__" }}
    for _, ck in ipairs(COUNTDOWN_KEYS) do
        local full = COUNTDOWN_LABELS[ck]
        local num  = shortNum(full)
        items[#items + 1] = { label = num, shortLabel = num, value = ck }
    end
    _countdownItemsCache[k] = items
    return items
end

local function testAbility(ability, difficulty)
    if not CCS.IsAbilityActive(ability.key) then
        print("|cffffff00CCS:|r Test — |cffffffff" .. ability.label .. "|r is hidden by the boss's \"Show all\" toggle.")
        return
    end
    local anySoundPlayed = false
    if CCS.isWarnEnabled(ability.key) then
        local resolvedWarnKey = CCS.GetWarnOverride(ability.key) or CCS.WarnDefault(ability)
        local warnSoundPath = CCS.ResolvePath and CCS.ResolvePath(resolvedWarnKey)
        if warnSoundPath then
            PlaySoundFile(warnSoundPath, CCS.GetChannel())
            anySoundPlayed = true
        end
    end
    if CCS.IsCDEnabled(ability.key, difficulty) then
        local resolvedCDKey = CCS.GetCountdownOverride(ability.key, difficulty) or CCS.CountdownDefault(ability, difficulty)
        local cdSoundPath = resolvedCDKey and CCS.ResolvePath and CCS.ResolvePath(resolvedCDKey)
        if cdSoundPath then
            PlaySoundFile(cdSoundPath, CCS.GetChannel())
            anySoundPlayed = true
        end
    end
    if not anySoundPlayed then
        print("|cffffff00CCS:|r Test — |cffffffff" .. ability.label .. "|r: no sounds enabled or resolved for " .. difficulty .. ".")
    end
end



local BASE_ROW_H = NEW and 26 or 24
local ROW_HEIGHT = BASE_ROW_H   -- rounded to whole screen pixels by rebindAll
local CONTROL_H  = 20   -- every button and dropdown; leaves a 4px gap between rows
-- Alternating row background. An ability and all its sub-rows (stack, remove,
-- UnitID) share one stripe; the next ability gets the other.
-- Only the odd stripe is tinted; the even one matches the base background (no
-- texture shown), so it reads as a single faint alternating band.
local ZEBRA_ALPHA = 0.022
-- amount: 0 none, 1 full; in between while a stripe fades over (newlook.lua).
function CCS.SetStripe(r, amount)
    for _, z in ipairs({ r.zebraL, r.zebraR }) do
        if amount > 0 then z:SetColorTexture(1, 1, 1, ZEBRA_ALPHA * amount) end
        z:SetShown(amount > 0)
    end
end
local function setZebra(r, idx) CCS.SetStripe(r, idx % 2) end
CCS.ROW_HEIGHT = ROW_HEIGHT  -- custom_auras.lua sizes its row to match
CCS.CONTROL_H  = CONTROL_H
local DROPDOWN_HEIGHT       = CONTROL_H
local WARN_DROPDOWN_FONT_SIZE = 11  -- warning dropdown font size
local COUNTDOWN_DROPDOWN_FONT_SIZE   = 13  -- countdown dropdown font size
local BOSS_WIDE          = CCS.BOSS_ICONS == "wide"
local BASE_HEADER_H      = CCS.BOSS_ICONS and not BOSS_WIDE and 32 or NEW and 28 or 24
local SECTION_HEADER_H   = BASE_HEADER_H   -- rounded like ROW_HEIGHT
local BOSS_ICON          = 30  -- boss portrait size in the section header

-- Boss portrait from the dungeon journal (first creature of the encounter),
-- cached per encounter once found (a miss is retried, the journal data may
-- not be loaded yet).
local _bossPortraits = {}
local function bossPortrait(encounterID)
    if not encounterID or not EJ_GetCreatureInfo then return nil end
    if not _bossPortraits[encounterID] then
        local ok, _, _, _, _, iconImage = pcall(EJ_GetCreatureInfo, 1, encounterID)
        if ok and iconImage and iconImage ~= 0 then _bossPortraits[encounterID] = iconImage end
    end
    return _bossPortraits[encounterID]
end
local BANNER_H     = 58  -- new look: raid banner, with the column titles below it
local HEADER_BAR_H = NEW and (BANNER_H + 21) or 68  -- search row, then the All Warnings / All Countdowns row
local TOP_BLOCK_H  = NEW and 37 or 72  -- top carbon block: title row, then the output / season / module row
-- Spacing: PAD from the block's sides, GAP between related controls.
local PAD          = 10
local GAP          = 4
local LABEL_W      = NEW and 96 or 76  -- label column shared by Sound output and All Warnings
-- EDGE: how far panels, dividers and rows run past the 6px content inset, so
-- they meet the window's 1px outline.
local EDGE       = 5
-- INDENT: where content starts, after the arrow gutter.
local ARROW_X    = 14 + EDGE   -- centre of the arrow column, from the row's left edge
local INDENT     = 28 + EDGE
-- Ability rows indent this much past their boss header.
local ROW_INDENT = 10
-- Clickable area starts left of the arrow so it's clickable + highlighted.
local HDR_LEFT     = NEW and 0 or ARROW_X - 8       -- boss header frame edge
local ROW_LBL_LEFT = ARROW_X + ROW_INDENT - 8       -- ability lblFrame edge
local CHECKBOX_SIZE    = 16
local WARN_DROPDOWN_W       = 110   -- warn dropdown width
local COUNTDOWN_DROPDOWN_W       = 60    -- countdown dropdown width
local ARROW_PATH = CCS.MEDIA_DIR

--------------------------------------------------
-- Drop shadow
--------------------------------------------------
-- Black border texture behind a frame = shadow. Pushed out by edgeSize/2, one
-- frame level below. Needs media\shadow.tga (an edgeFile texture).
local SHADOW_TEXTURE = ARROW_PATH .. "shadow"
local SHADOW_SIZE    = 15    -- edgeSize; larger = wider, softer falloff
local SHADOW_ALPHA   = 0.20  -- lower = subtler

function CCS.AddShadow(frame, size, alpha)
    if not frame or frame._shadow then return frame and frame._shadow end
    size  = size  or SHADOW_SIZE
    alpha = alpha or SHADOW_ALPHA
    local s = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    s:EnableMouse(false)
    s:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
    local o = size / 2
    s:SetPoint("TOPLEFT",     frame, "TOPLEFT",     -o,  o)
    s:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT",  o, -o)
    s:SetBackdrop({ edgeFile = SHADOW_TEXTURE, edgeSize = size })
    s:SetBackdropBorderColor(0, 0, 0, alpha)
    -- The parent's level can be re-asserted after creation, so track it.
    frame:HookScript("OnShow", function(self)
        s:SetFrameLevel(math.max(0, self:GetFrameLevel() - 1))
    end)
    frame._shadow = s
    return s
end
local LEFT_PANEL_FRACTION  = NEW and 0.68 or 0.58  -- wider left panel; right cell padding tightened to suit

-- Column offsets
local RIGHT_CELL_PAD      = 12
local TEST_BTN_W          = 36   -- width of "Test" button
local DIFF_LBL_W          = 20   -- width of "HC:" / "M:" labels

-- Raid: HC section
local RAID_HC_LBL_X       = RIGHT_CELL_PAD
local RAID_HC_CHECKBOX_X  = RAID_HC_LBL_X + DIFF_LBL_W
local RAID_HC_DROPDOWN_X  = RAID_HC_CHECKBOX_X + CHECKBOX_SIZE + 4

-- Raid: M section
local RAID_MYTHIC_LBL_X      = RAID_HC_DROPDOWN_X + COUNTDOWN_DROPDOWN_W + 10
local RAID_MYTHIC_CHECKBOX_X = RAID_MYTHIC_LBL_X + DIFF_LBL_W
local RAID_MYTHIC_DROPDOWN_X = RAID_MYTHIC_CHECKBOX_X + CHECKBOX_SIZE + 4

-- Raid: Custom Timer is now a global header checkbox, no per-row X needed

-- M+: section
local MPLUS_CHECKBOX_X    = RIGHT_CELL_PAD
local MPLUS_DROPDOWN_X    = MPLUS_CHECKBOX_X + CHECKBOX_SIZE + 4

-- Raid header colors
local RAID_COLORS = {
    -- 12.0.x
    ["March on Quel'Danas"] = "|cff6fcf6f",
    ["The Dreamrift"]       = "|cff6aacdc",
    ["The Voidspire"]       = "|cffc17de8",
    ["Sporefall"]           = "|cffb8c777",
    -- 12.1.0
    ["The Venomous Abyss"]  = "|cff7fbf3f",
    ["The Tidebound Grotto"] = "|cff4dabd7",
    -- 12.1.5
    ["The Unbinding of Kith'ix"] = "|cffc17de8",
    -- 12.2.0
    ["The Worldcore"]       = "|cffe0606e",
    ["The Gearhold"]        = "|cff6fbfb3",
    -- WoW: Forever
    ["Barrow Deeps"]        = "|cff8fb8e0",
    ["Hyjal Summit"]        = "|cff5fd08a",
    ["Onyxia's Lair"]       = "|cffd8603a",
}

-- Boss names whose color in the data differs from their raid's, by bossKey.
local BOSS_COLORS = {
    kithix = RAID_COLORS["The Unbinding of Kith'ix"],
}

local RAID_ICONS = {
    -- 12.0.x
    ["March on Quel'Danas"] = 7454100,
    ["The Dreamrift"]       = 7448202,
    ["The Voidspire"]       = 7490911,
    ["Sporefall"]           = 7852823,   -- NOTE: given as "Rotmire", verify the name matches
    -- 12.1.0
    ["The Venomous Abyss"]  = 8039569,
    ["The Tidebound Grotto"] = 3012069,  -- placeholder
    -- 12.1.5
    ["The Unbinding of Kith'ix"] = 8214194,
    -- 12.2.0
    ["The Worldcore"]       = 8572861,   -- placeholder (journal button art)
    ["The Gearhold"]        = 8428176,   -- placeholder (journal button art)
}

------------------------------------------------------------
-- Frame pool
------------------------------------------------------------

local _pool = { rows={}, headers={}, raidBgs={}, seps={}, sepShadows={}, divider=nil }

-- Pick one spellID from any privateID shape, for icon/tooltip.
local function getScalarID(pid)
    if not pid then return nil end
    if type(pid) == "table" then
        if pid.H ~= nil or pid.M ~= nil then
            local val = pid.H or pid.M
            return type(val) == "table" and val[1] or val
        end
        return pid[1]  -- plain array
    end
    return pid
end

CCS._scalarSpellID = getScalarID

-- {label, id} pairs for tooltip lines.
local function getPrivateIDLines(pid)
    if not pid then return {} end
    if type(pid) == "table" then
        if pid.H ~= nil or pid.M ~= nil then
            local lines = {}
            local function addLines(label, val)
                if not val then return end
                if type(val) == "table" then
                    for _, id in ipairs(val) do
                        lines[#lines+1] = { label=label, id=id }
                    end
                else
                    lines[#lines+1] = { label=label, id=val }
                end
            end
            addLines("HC", pid.H)
            addLines("M",  pid.M)
            return lines
        end
        local lines = {}
        for _, id in ipairs(pid) do lines[#lines+1] = { label=nil, id=id } end
        return lines
    end
    return {{ label=nil, id=pid }}
end

local function acquireRow(scrollChild, idx)
    if _pool.rows[idx] then return _pool.rows[idx] end

    local leftCell  = CreateFrame("Frame", nil, scrollChild)
    local rightCell = CreateFrame("Frame", nil, scrollChild)

    -- New look: the tickboxes, dropdowns and Test buttons live on hidden frames.
    -- They still run the row; the chips (newlook.lua) show and press them.
    local ctlL, ctlR = leftCell, rightCell
    if NEW then
        ctlL = CreateFrame("Frame", nil, leftCell);  ctlL:SetAllPoints(); ctlL:Hide()
        ctlR = CreateFrame("Frame", nil, rightCell); ctlR:SetAllPoints(); ctlR:Hide()
    end
    -- The warning tickbox and dropdown stay visible unless chips replace them.
    local plainWarn = NEW and not CCS.SOUND_CHIPS
    local warnHost  = plainWarn and leftCell or ctlL

    -- Zebra background, one per cell, on the lowest layer so content draws over
    -- it. Colour is set per rebind by the ability's stripe index.
    local zebraL = leftCell:CreateTexture(nil, "BACKGROUND", nil, -8)
    zebraL:SetAllPoints(leftCell)
    local zebraR = rightCell:CreateTexture(nil, "BACKGROUND", nil, -8)
    zebraR:SetAllPoints(rightCell)

    -- Test button (label set later per module).
    local function makeTestBtn(parent, tooltipText)
        local btn = CreateFrame("Button", nil, parent)
        btn:SetSize(TEST_BTN_W, CONTROL_H)
        local bg = btn:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(); bg:SetColorTexture(0.06, 0.06, 0.06, 0.95)
        CCS.KeepInside(btn, bg)
        CCS.AddSheen(btn, 0.09)
        CCS.StyleControl(btn)
        local fs = makeFontString(btn, "OVERLAY", "GameFontNormalSmall")
        fs:SetAllPoints(); fs:SetJustifyH("CENTER"); fs:SetJustifyV("MIDDLE")
        fs:SetText("|cffaaaaaa Test|r")
        btn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
            GameTooltip:SetText(tooltipText, 1, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return btn
    end

    local raidTestBtn  = makeTestBtn(ctlL,
        CCS.IsForever and "Tests the sound as it will sound when you get this debuff."
        or "Tests the sound as it will play in a mythic raid encounter.\nShift-click for heroic.")
    raidTestBtn:SetPoint("RIGHT", leftCell, "RIGHT", -8, 0)
    local mplusTestBtn = makeTestBtn(ctlL,
        "Tests the sound as it will sound when you get this debuff.")
    mplusTestBtn:SetPoint("RIGHT", leftCell, "RIGHT", -8, 0)

    -- warnDD sits left of the test button area so layout is stable when the button hides.
    local warnDD = CCS_CreateDropdown(warnHost, plainWarn and CCS.WARN_W - CHECKBOX_SIZE - 4 or WARN_DROPDOWN_W,
        DROPDOWN_HEIGHT, WARN_DROPDOWN_FONT_SIZE)
    if plainWarn then warnDD:SetPoint("LEFT", leftCell, "LEFT", CCS.WARN_X + CHECKBOX_SIZE + 4, 0)
    else              warnDD:SetPoint("RIGHT", raidTestBtn, "LEFT", -4, 0) end
    warnDD._widePreview = true

    -- Unit dropdown for the expand's info line, custom auras only. Hidden except
    -- when a user-added ability's UnitID line is showing. Positioned in the info
    -- branch since only that row uses it.
    local infoDD = CCS_CreateDropdown(leftCell, 84, DROPDOWN_HEIGHT, WARN_DROPDOWN_FONT_SIZE)
    infoDD._noGreen = true
    infoDD:Hide()

    do
        local items = {}
        for _, u in ipairs(CCS.UNIT_ORDER) do
            items[#items + 1] = { label = CCS.UNIT_LABEL[u], value = u }
        end
        infoDD:SetItems(items)
    end

    local warnCB = CreateFrame("CheckButton", nil, warnHost, "UICheckButtonTemplate")
    warnCB:SetSize(CHECKBOX_SIZE, CHECKBOX_SIZE)
    warnCB:SetPoint("RIGHT", warnDD, "LEFT", -4, 0)
    stripCheckBorder(warnCB)

    local warnNoLbl = makeFontString(warnHost, "ARTWORK", "GameFontNormalSmall")
    warnNoLbl:SetText("|cff555555No default|r")
    if plainWarn then warnNoLbl:SetPoint("LEFT", warnCB, "RIGHT", 6, 0)
    else              warnNoLbl:SetPoint("RIGHT", raidTestBtn, "LEFT", -4, 0) end

    local icon = leftCell:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("LEFT", leftCell, "LEFT", INDENT + ROW_INDENT, 0)

    local lblFrame = CreateFrame("Button", nil, leftCell)
    lblFrame:SetPoint("LEFT",  leftCell, "LEFT", ROW_LBL_LEFT, 0)
    local function anchorLblRight()
        if NEW then lblFrame:SetPoint("RIGHT", leftCell, "LEFT", CCS.WARN_X - 26, 0)
        else        lblFrame:SetPoint("RIGHT", warnCB,   "LEFT", -6, 0) end
    end
    anchorLblRight()
    lblFrame:SetHeight(ROW_HEIGHT)
    lblFrame:RegisterForClicks("LeftButtonUp")
    local lbl = makeFontString(lblFrame, "ARTWORK", "GameFontNormal")
    -- Inset past the arrow and icon, which the frame now reaches over.
    lbl:SetPoint("LEFT",  lblFrame, "LEFT", (INDENT + ROW_INDENT + 22) - ROW_LBL_LEFT, 0)
    lbl:SetPoint("RIGHT", lblFrame, "RIGHT", 0, 0)
    lbl:SetJustifyH("LEFT"); lbl:SetJustifyV("MIDDLE")
    -- Expand arrow for the per-trigger sub-rows, in the gutter left of the
    -- spell icon so it lines up with the boss header arrows.
    local chevron = lblFrame:CreateTexture(nil, "ARTWORK")
    chevron:SetSize(8, 8)
    chevron:SetPoint("CENTER", lblFrame, "LEFT", (ARROW_X + ROW_INDENT) - ROW_LBL_LEFT, 0)
    chevron:SetVertexColor(0.44, 0.44, 0.44, 1)
    chevron:Hide()

    -- Raid right-cell controls
    local hLbl = makeFontString(ctlR, "ARTWORK", "GameFontNormalSmall")
    hLbl:SetText(CCS.IsForever and "" or "|cffaaaaaa HC:|r")
    local hCB = CreateFrame("CheckButton", nil, ctlR, "UICheckButtonTemplate")
    hCB:SetSize(CHECKBOX_SIZE, CHECKBOX_SIZE); stripCheckBorder(hCB)
    local hDD = CCS_CreateDropdown(ctlR, COUNTDOWN_DROPDOWN_W, DROPDOWN_HEIGHT, COUNTDOWN_DROPDOWN_FONT_SIZE)
    hDD._popupWidth = 130
    local hNoLbl = makeFontString(ctlR, "ARTWORK", "GameFontNormalSmall")
    hNoLbl:SetText("|cff555555No default|r")
    local hValLbl = makeFontString(ctlR, "ARTWORK", "GameFontNormalSmall")

    local mLbl = makeFontString(ctlR, "ARTWORK", "GameFontNormalSmall")
    mLbl:SetText("|cffaaaaaa M:|r")
    local mCB = CreateFrame("CheckButton", nil, ctlR, "UICheckButtonTemplate")
    mCB:SetSize(CHECKBOX_SIZE, CHECKBOX_SIZE); stripCheckBorder(mCB)
    local mDD = CCS_CreateDropdown(ctlR, COUNTDOWN_DROPDOWN_W, DROPDOWN_HEIGHT, COUNTDOWN_DROPDOWN_FONT_SIZE)
    mDD._popupWidth = 130
    local mNoLbl = makeFontString(ctlR, "ARTWORK", "GameFontNormalSmall")
    mNoLbl:SetText("|cff555555No default|r")
    local mValLbl = makeFontString(ctlR, "ARTWORK", "GameFontNormalSmall")

    -- M+ right-cell controls
    local cdCB = CreateFrame("CheckButton", nil, ctlR, "UICheckButtonTemplate")
    cdCB:SetSize(CHECKBOX_SIZE, CHECKBOX_SIZE); stripCheckBorder(cdCB)
    local cdDD = CCS_CreateDropdown(ctlR, COUNTDOWN_DROPDOWN_W, DROPDOWN_HEIGHT, COUNTDOWN_DROPDOWN_FONT_SIZE)
    cdDD._popupWidth = 130
    local cdNoLbl = makeFontString(ctlR, "ARTWORK", "GameFontNormalSmall")
    cdNoLbl:SetText("|cff555555No default|r")
    local cdValLbl = makeFontString(ctlR, "ARTWORK", "GameFontNormalSmall")

    -- "Set Default" button: resets this spell's ticks, warn sound and timers.
    -- Only shown when the spell carries a custom warn or countdown override.
    local resetBtn = CreateFrame("Button", nil, rightCell)
    resetBtn:SetSize(NEW and 62 or 80, CONTROL_H)
    local resetBg = resetBtn:CreateTexture(nil, "BACKGROUND")
    resetBg:SetAllPoints(); resetBg:SetColorTexture(0.06, 0.06, 0.06, 0.95)
    CCS.KeepInside(resetBtn, resetBg)
    CCS.AddSheen(resetBtn, 0.09)
    CCS.StyleControl(resetBtn)
    local resetFs = makeFontString(resetBtn, "OVERLAY", "GameFontNormalSmall")
    resetFs:SetAllPoints(); resetFs:SetJustifyH("CENTER"); resetFs:SetJustifyV("MIDDLE")
    resetFs:SetText("|cffaaaaaaSet Default|r")
    resetBtn:SetPoint("RIGHT", rightCell, "RIGHT", -(RIGHT_CELL_PAD + EDGE), 0)
    resetBtn:Hide()
    if NEW then
        addTooltip(resetBtn, "Reset", "Puts this ability's sound and timers back to the defaults.")
    end

    -- Row state
    local r = {
        leftCell=leftCell, rightCell=rightCell, zebraL=zebraL, zebraR=zebraR,
        warnDD=warnDD, warnCB=warnCB, warnNoLbl=warnNoLbl, icon=icon, lbl=lbl, lblFrame=lblFrame,
        chevron=chevron,
        raidTestBtn=raidTestBtn, mplusTestBtn=mplusTestBtn,
        hLbl=hLbl, hCB=hCB, hDD=hDD, hNoLbl=hNoLbl, hValLbl=hValLbl,
        mLbl=mLbl, mCB=mCB, mDD=mDD, mNoLbl=mNoLbl, mValLbl=mValLbl,
        cdCB=cdCB, cdDD=cdDD, cdNoLbl=cdNoLbl, cdValLbl=cdValLbl,
        resetBtn=resetBtn, infoDD=infoDD,
        _ability=nil, _isMplus=false,
        _hDefaultCD=nil, _mDefaultCD=nil, _cdDefaultCD=nil,
        _hOver=nil, _mOver=nil, _cdOver=nil,
        _warnNoDefault=false,
    }

    -- Visibility refreshers.

    -- True if the user has set any custom warn or countdown sound on this spell.
    local function hasOverride(a)
        if not a then return false end
        if CCS.GetWarnOverride(a.key) ~= nil then return true end
        if CCS.GetCountdownOverride(a.key, "H") ~= nil then return true end
        if CCS.GetCountdownOverride(a.key, "M") ~= nil then return true end
        return false
    end

    -- Show "Set Default" only when a custom sound override exists.
    local function refreshResetBtn()
        local a = r._ability
        if not a then resetBtn:Hide(); return end
        -- A user-added aura is removed from here instead. Sub-rows of one keep
        -- the normal Set Default, since removal belongs on the parent row.
        if a._custom then
            resetFs:SetText(NEW and "|cffff5555Remove|r" or "|cffff5555Remove Aura|r")
            if NEW then resetBtn._ccsTipTitle, resetBtn._ccsTipBody = "Remove Aura", "Removes this spell from the list." end
            resetBtn:Show()
        else
            resetFs:SetText(NEW and "|cffaaaaaaReset|r" or "|cffaaaaaaSet Default|r")
            if NEW then
                resetBtn._ccsTipTitle = "Reset"
                resetBtn._ccsTipBody  = "Puts this ability's sound and timers back to the defaults."
            end
            resetBtn:SetShown(hasOverride(a))
        end
    end
    r.refreshResetBtn = refreshResetBtn

    local function refreshTestBtn()
        if r._deferTest then return end
        local a = r._ability; if not a then return end
        local hasWarn = not r._warnNoDefault or CCS.isWarnEnabled(a.key)
        local hasSound
        if r._isMplus then
            hasSound = r._cdDefaultCD ~= nil or CCS.IsCDEnabled(a.key, "M")
        else
            hasSound = r._hDefaultCD ~= nil or r._mDefaultCD ~= nil
                    or CCS.IsCDEnabled(a.key, "H") or (not CCS.IsForever and CCS.IsCDEnabled(a.key, "M"))
        end
        local show = hasWarn or hasSound
        raidTestBtn:SetShown(show and not r._isMplus)
        mplusTestBtn:SetShown(show and r._isMplus)
        if r.syncChips then r.syncChips() end
    end
    local function refreshWarnDD()
        local a = r._ability; if not a then return end
        local en = warnCB:GetChecked()
        if not r._warnNoDefault or en or CCS.GetWarnOverride(a.key) then
            warnDD:Show(); warnDD:SetEnabled(en); warnNoLbl:Hide()
        else
            warnDD:Hide(); warnNoLbl:Show()
        end
        refreshTestBtn()
    end
    local function refreshHDD()
        local a = r._ability
        if not a or a._event then hLbl:Hide();  hCB:Hide(); hDD:Hide(); hNoLbl:Hide(); hValLbl:Hide(); return end
        local ctOn = CCS.GetCustomTimerOverride()
        local cbOn = hCB:GetChecked()
        local activeKey = r._hOver or r._hDefaultCD
        if ctOn and cbOn then
            hLbl:Show(); hCB:Show()
            hDD:Show(); hDD:SetEnabled(true)
            hNoLbl:Hide(); hValLbl:Hide()
        elseif ctOn and not activeKey then
            hLbl:Show(); hCB:Show()
            hNoLbl:Show(); hDD:Hide(); hValLbl:Hide()
        elseif activeKey then
            hLbl:Show(); hCB:Show()
            local col = r._hOver and "|cff40ff40" or "|cffcccccc"
            hValLbl:SetText(col .. shortCountdownLabel(activeKey) .. "|r")
            hValLbl:Show(); hDD:Hide(); hNoLbl:Hide()
        elseif cbOn then
            -- Ticked but no active key (manual-only CD, manual mode off).
            -- Keep the box visible so it can be unticked; nothing to play.
            hLbl:Show(); hCB:Show()
            hNoLbl:Show(); hDD:Hide(); hValLbl:Hide()
        else
            hLbl:Hide(); hCB:Hide()
            hDD:Hide(); hNoLbl:Hide(); hValLbl:Hide()
        end
        refreshTestBtn()
    end
    local function refreshMDD()
        local a = r._ability
        -- WoW: Forever has one difficulty, which uses the Heroic controls.
        if not a or a._event or CCS.IsForever then mLbl:Hide();  mCB:Hide(); mDD:Hide(); mNoLbl:Hide(); mValLbl:Hide(); return end
        local ctOn = CCS.GetCustomTimerOverride()
        local cbOn = mCB:GetChecked()
        local activeKey = r._mOver or r._mDefaultCD
        if ctOn and cbOn then
            mLbl:Show(); mCB:Show()
            mDD:Show(); mDD:SetEnabled(true)
            mNoLbl:Hide(); mValLbl:Hide()
        elseif ctOn and not activeKey then
            mLbl:Show(); mCB:Show()
            mNoLbl:Show(); mDD:Hide(); mValLbl:Hide()
        elseif activeKey then
            mLbl:Show(); mCB:Show()
            local col = r._mOver and "|cff40ff40" or "|cffcccccc"
            mValLbl:SetText(col .. shortCountdownLabel(activeKey) .. "|r")
            mValLbl:Show(); mDD:Hide(); mNoLbl:Hide()
        elseif cbOn then
            -- Ticked but no active key (manual-only CD, manual mode off).
            -- Keep the box visible so it can be unticked; nothing to play.
            mLbl:Show(); mCB:Show()
            mNoLbl:Show(); mDD:Hide(); mValLbl:Hide()
        else
            mLbl:Hide(); mCB:Hide()
            mDD:Hide(); mNoLbl:Hide(); mValLbl:Hide()
        end
        refreshTestBtn()
    end
    local function refreshCdDD()
        local a = r._ability
        if not a or a._event then cdCB:Hide(); cdDD:Hide(); cdNoLbl:Hide(); cdValLbl:Hide(); return end
        local ctOn = CCS.GetCustomTimerOverride()
        local cbOn = cdCB:GetChecked()
        local activeKey = r._cdOver or r._cdDefaultCD
        if ctOn and cbOn then
            cdCB:Show(); cdDD:Show(); cdDD:SetEnabled(true)
            cdNoLbl:Hide(); cdValLbl:Hide()
        elseif ctOn and not activeKey then
            cdCB:Show(); cdNoLbl:Show(); cdDD:Hide(); cdValLbl:Hide()
        elseif activeKey then
            cdCB:Show()
            local col = r._cdOver and "|cff40ff40" or "|cffcccccc"
            cdValLbl:SetText(col .. shortCountdownLabel(activeKey) .. "|r")
            cdValLbl:Show(); cdDD:Hide(); cdNoLbl:Hide()
        elseif cbOn then
            -- Ticked but no active key (manual-only CD, manual mode off).
            -- Keep the box visible so it can be unticked; nothing to play.
            cdCB:Show(); cdNoLbl:Show(); cdDD:Hide(); cdValLbl:Hide()
        else
            cdCB:Hide(); cdDD:Hide(); cdNoLbl:Hide(); cdValLbl:Hide()
        end
        refreshTestBtn()
    end
    r.refreshHDD  = refreshHDD
    r.refreshMDD  = refreshMDD
    r.refreshCdDD = refreshCdDD

    -- Wire tooltips
    addTooltip(warnDD,  "Warning Sound",          "Choose which sound plays when this aura is applied.")
    addTooltip(warnCB,  "Warning Sound",          "Play a sound when this ability's aura is applied to you.")
    if CCS.IsForever then
        addTooltip(hCB, "Countdown",       "Play a countdown sound when this aura is applied.")
        addTooltip(hDD, "Countdown Timer", "Choose the countdown timer in seconds.")
    else
        addTooltip(hCB, "Heroic Countdown",       "Play a countdown sound on Heroic difficulty.")
        addTooltip(hDD, "Heroic Countdown Timer", "Choose the countdown timer for Heroic difficulty.")
    end
    addTooltip(mCB,     "Mythic Countdown",       "Play a countdown sound on Mythic difficulty.")
    addTooltip(mDD,     "Mythic Countdown Timer", "Choose the countdown timer for Mythic difficulty.")
    addTooltip(cdCB,    "Countdown",              "Play a countdown sound when this aura is applied.")
    addTooltip(cdDD,    "Countdown Timer",        "Choose the countdown timer in seconds.")

    lblFrame:EnableMouse(true)
    lblFrame:SetScript("OnEnter", function(self)
        local a = r._ability
        if not a or not a.privateID then return end
        local pid = a.privateID
        local scalarID = getScalarID(pid)
        GameTooltip:SetOwner(self, "ANCHOR_NONE")
        GameTooltip:SetPoint("TOPRIGHT", self:GetParent(), "TOPLEFT", 0, 0)
        if scalarID and C_Spell and C_Spell.DoesSpellExist and C_Spell.DoesSpellExist(scalarID) then
            GameTooltip:SetSpellByID(scalarID)
        else
            GameTooltip:SetText(a.label or a.key, 1, 1, 1)
        end
        -- Author's note (green), if the data file provides one.
        if a.desc and a.desc ~= "" then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(a.desc, 0.4, 1, 0.4, true)
        end
        -- Which unit's aura this listens on.
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(CCS.UnitTooltipLine(a.unit))
        GameTooltip:AddLine(" ")
        local idLines = getPrivateIDLines(pid)
        if #idLines == 1 and not idLines[1].label then
            GameTooltip:AddLine("|cffaaaaaa SpellID: " .. idLines[1].id .. "|r")
        else
            for _, line in ipairs(idLines) do
                local prefix = line.label and ("SpellID (" .. line.label .. "): ") or "SpellID: "
                GameTooltip:AddLine("|cffaaaaaa " .. prefix .. line.id .. "|r")
            end
        end
        GameTooltip:Show()
    end)
    lblFrame:SetScript("OnLeave", function() GameTooltip:Hide() end)
    lblFrame:SetScript("OnClick", function()
        local a = r._ability
        -- Variant sub-rows aren't expandable; only the base ability row is.
        if not a or a._event then return end
        if not CCS.GetExtraAuraTriggers() then return end
        if CCS.UNROLL and CCS._fullRebuild then
            CCS.ToggleUnroll("spell", a.key, _pool, CCS._fullRebuild)
            return
        end
        CCS.SetSpellExpanded(a.key, not CCS.IsSpellExpanded(a.key))
        if CCS._fullRebuild then CCS._fullRebuild() end
    end)

    -- Test button clicks — wired here so r is in scope
    raidTestBtn:SetScript("OnClick",  function() local a = r._ability; if a then testAbility(a, (CCS.IsForever or IsShiftKeyDown()) and "H" or "M") end end)
    mplusTestBtn:SetScript("OnClick", function() local a = r._ability; if a then testAbility(a, "M") end end)

    -- If a tick change on an advanced ability makes it no longer visible
    -- (Show-non-default off and no more ticks on), rebuild so the row hides.
    local function maybeRebuildForVisibility(a)
        if not a then return end
        -- A sub-row's ticks count toward its parent being opted in, so check
        -- the base ability. Variant keys aren't in the data and would always
        -- report active.
        local isVariant = a._event ~= nil
        if not (a.advanced or isVariant) then return end
        local key = isVariant and CCS.BaseKey(a.key) or a.key
        if not CCS.IsAbilityActive(key) then
            if CCS._fullRebuild then CCS._fullRebuild() end
        end
    end

    -- Every control edits the DB then needs the same follow-up. Centralising it
    -- keeps the six handlers from drifting apart.
    --   changedTick: a warn/countdown checkbox moved (may change visibility)
    local function afterChange(a, changedTick)
        refreshOwningAbility(a)
        r.syncFromDB()
        r.refreshCbBorders()
        refreshResetBtn()
        if changedTick and CCS._refreshBulkUnderlines then
            CCS._refreshBulkUnderlines()
        end
        if CCS._refreshCounts then CCS._refreshCounts() end
        -- A chosen sound keeps a row visible just as a tick does, so this has
        -- to run for any change, not only tick changes. Clearing an override
        -- via Set Default is exactly the case that would otherwise be missed.
        maybeRebuildForVisibility(a)
        -- A trigger sub-row is on screen either because its spell is expanded
        -- or because it has a sound set. Once that sound is cleared, rebuild so
        -- the row goes away unless the spell is still expanded.
        if a._event and not CCS.HasTriggerConfig(a.key) then
            local stillOpen = CCS.GetExtraAuraTriggers()
                              and CCS.IsSpellExpanded(CCS.BaseKey(a.key))
            if not stillOpen and CCS._fullRebuild then CCS._fullRebuild() end
        end
    end

    -- The chips let you pick a sound while it is off, which also turns it on.
    -- (The old dropdowns are greyed out while off, so this never applies there.)
    local function picked(v, default) return NEW and (v ~= "__default__" or default ~= nil) end

    warnCB:SetScript("OnClick", function(self)
        withCombatGuard(function()
            local a = r._ability; if not a then return end
            CCS.SetWarnEnabled(a.key, self:GetChecked())
            afterChange(a, true)
        end)
    end)
    warnDD:SetOnSelect(function(v)
        withCombatGuard(function()
            local a = r._ability; if not a then return end
            CCS.SetWarnOverride(a.key, v ~= "__default__" and v or nil)
            if picked(v, warnDD._defaultSound) then CCS.SetWarnEnabled(a.key, true) end
            afterChange(a, NEW)
        end)
    end)
    hCB:SetScript("OnClick", function(self)
        withCombatGuard(function()
            local a = r._ability; if not a then return end
            CCS.SetCDEnabled(a.key, "H", self:GetChecked())
            afterChange(a, true)
        end)
    end)
    hDD:SetOnSelect(function(v)
        withCombatGuard(function()
            local a = r._ability; if not a then return end
            r._hOver = v ~= "__default__" and v or nil
            CCS.SetCountdownOverride(a.key, "H", r._hOver)
            if picked(v, r._hDefaultCD) then CCS.SetCDEnabled(a.key, "H", true) end
            afterChange(a, NEW)
        end)
    end)
    mCB:SetScript("OnClick", function(self)
        withCombatGuard(function()
            local a = r._ability; if not a then return end
            CCS.SetCDEnabled(a.key, "M", self:GetChecked())
            afterChange(a, true)
        end)
    end)
    mDD:SetOnSelect(function(v)
        withCombatGuard(function()
            local a = r._ability; if not a then return end
            r._mOver = v ~= "__default__" and v or nil
            CCS.SetCountdownOverride(a.key, "M", r._mOver)
            if picked(v, r._mDefaultCD) then CCS.SetCDEnabled(a.key, "M", true) end
            afterChange(a, NEW)
        end)
    end)
    cdCB:SetScript("OnClick", function(self)
        withCombatGuard(function()
            local a = r._ability; if not a then return end
            CCS.SetCDEnabled(a.key, "M", self:GetChecked())
            afterChange(a, true)
        end)
    end)
    cdDD:SetOnSelect(function(v)
        withCombatGuard(function()
            local a = r._ability; if not a then return end
            r._cdOver = v ~= "__default__" and v or nil
            CCS.SetCountdownOverride(a.key, "M", r._cdOver)
            if picked(v, r._cdDefaultCD) then CCS.SetCDEnabled(a.key, "M", true) end
            afterChange(a, NEW)
        end)
    end)

    resetBtn:SetScript("OnClick", function()
        withCombatGuard(function()
            local a = r._ability; if not a then return end
            if a._custom then
                CCS.RemoveCustomAura(a._customBoss, a._customID, a._customUnit)
                CCS.RefreshSounds()
                if CCS._fullRebuild then CCS._fullRebuild() end
                return
            end
            -- Clear the custom warn sound and timers, but leave the tick state
            -- alone. The ticks are what keep the row visible, so an opted-in
            -- advanced spell stays put on its own.
            CCS.SetWarnOverride(a.key, nil)
            CCS.SetCountdownOverride(a.key, "H", nil)
            CCS.SetCountdownOverride(a.key, "M", nil)
            r._hOver, r._mOver, r._cdOver = nil, nil, nil
            warnDD:SetValue("__default__")
            hDD:SetValue("__default__")
            mDD:SetValue("__default__")
            cdDD:SetValue("__default__")
            afterChange(a, false)
        end)
    end)

    -- rebind: zero-allocation row reuse.
    function r.rebind(ability, isMplus)
        r._ability = ability
        r._isMplus = isMplus
        -- Collapse the several refresh* calls below into one test-button refresh
        -- at the end; each helper would otherwise run it again.
        r._deferTest = true
        -- Rows are pooled, and only the branch matching the current module
        -- reassigns these. Clear them so nothing can read a value left behind
        -- by whatever ability this row held last.
        r._cdDefaultCD, r._hDefaultCD, r._mDefaultCD = nil, nil, nil
        r._cdOver,      r._hOver,      r._mOver      = nil, nil, nil

        local pid = ability.privateID
        local scalarID = getScalarID(pid)
        local texID = scalarID and C_Spell.GetSpellTexture(scalarID)
        if texID then icon:SetTexture(texID); icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        else          icon:SetColorTexture(0.2, 0.2, 0.2, 0.5) end
        -- Sub-rows share their parent's spell, so repeating the icon adds
        -- nothing; the empty space also reads as indentation.
        icon:SetShown(not ability._event)
        -- Colour the name by unit: orange target/focus, red boss1-8, default
        -- player. Skipped for info lines, which colour their own text.
        local uColor = (not ability._infoOnly) and CCS.UnitNameColor(ability.unit)
        if uColor then
            lbl:SetText(uColor .. (ability.label or "") .. "|r")
        else
            lbl:SetText(ability.label)
        end

        -- Info-only line (the UnitID line on expand): just a label, no warn/
        -- countdown controls. Custom auras get an editable unit dropdown; data-
        -- file abilities show plain text.
        -- UnitID info line (custom auras only): "UnitID:" label + an editable
        -- unit dropdown, no warn/countdown controls.
        if ability._infoOnly then
            chevron:Hide()
            warnCB:Hide(); warnDD:Hide(); warnNoLbl:Hide()
            raidTestBtn:Hide(); mplusTestBtn:Hide()
            hLbl:Hide(); hCB:Hide(); hDD:Hide(); hNoLbl:Hide(); hValLbl:Hide()
            mLbl:Hide(); mCB:Hide(); mDD:Hide(); mNoLbl:Hide(); mValLbl:Hide()
            cdCB:Hide(); cdDD:Hide(); cdNoLbl:Hide(); cdValLbl:Hide()
            -- "UnitID:" right-aligns just left of the dropdown column.
            lbl:SetText("|cff808080UnitID:|r")
            lbl:SetJustifyH("RIGHT")
            infoDD:ClearAllPoints()
            if NEW then infoDD:SetPoint("LEFT", leftCell, "LEFT", CCS.WARN_X + (plainWarn and CHECKBOX_SIZE + 4 or 0), 0)
            else        infoDD:SetPoint("RIGHT", raidTestBtn, "LEFT", -4, 0) end
            lblFrame:SetPoint("RIGHT", infoDD, "LEFT", -6, 0)
            infoDD:SetValue(ability.unit or "player")
            local ib, iid, iu = ability._customBoss, ability._customID, ability._customUnit
            infoDD:SetOnSelect(function(v)
                CCS.SetCustomAuraUnit(ib, iid, iu, v)
            end)
            infoDD:Show()
            resetBtn:Hide()
            if r.syncChips then r.syncChips() end
            r._deferTest = false
            return
        else
            infoDD:Hide()
            lbl:SetJustifyH("LEFT")
            -- Restore lblFrame's normal right edge (re-anchored for UnitID lines).
            anchorLblRight()
        end

        -- Arrow marks a row that can open into per-trigger sub-rows.
        if not ability._event and CCS.GetExtraAuraTriggers() then
            local open = CCS.IsSpellExpanded(ability.key)
            chevron:SetTexture(ARROW_PATH .. (open and "down_arrow" or "right_arrow"))
            chevron:Show()
        else
            chevron:Hide()
        end
        if scalarID and not _spellDataRequested[scalarID] then
            _spellDataRequested[scalarID] = true
            C_Spell.RequestLoadSpellData(scalarID)
        end

        local defaultWarn = getDefaultWarn(ability)
        r._warnNoDefault = (defaultWarn == nil)
        r._warnCtrl.abilityKey = ability.key
        warnDD:SetItems(buildWarnItems(defaultWarn, ability.suggest))
        warnDD._suggestN     = ability.suggest and #ability.suggest or 0
        warnDD._defaultWarn  = defaultWarn
        warnDD._defaultSound = defaultWarn
        warnDD._abilityKey   = ability.key
        warnDD:SetValue(CCS.GetWarnOverride(ability.key) or "__default__")
        -- Re-show the warn checkbox: a pooled row may have hidden it while it
        -- was last used for an info-only line.
        warnCB:Show()
        local warnEn = CCS.isWarnEnabled(ability.key)
        warnCB:SetChecked(warnEn)
        -- Pooled rows share one tickbox, so point its tooltip at whichever
        -- trigger this binding represents. The apply case must be restored
        -- explicitly or a recycled sub-row would keep the sub-row wording.
        local ev = ability._event or "apply"
        warnCB._ccsTipTitle = (ev == "apply") and "Warning Sound" or CCS.EVENT_LABEL[ev]
        warnCB._ccsTipBody  = CCS.EVENT_TIP[ev]
        refreshWarnDD()

        if isMplus then
             hLbl:Hide(); hCB:Hide(); hDD:Hide(); hNoLbl:Hide(); hValLbl:Hide()
             mLbl:Hide(); mCB:Hide(); mDD:Hide(); mNoLbl:Hide(); mValLbl:Hide()

            cdCB:ClearAllPoints();      cdCB:SetPoint(     "LEFT", rightCell, "LEFT", MPLUS_CHECKBOX_X, 0)
            cdDD:ClearAllPoints();      cdDD:SetPoint(     "LEFT", rightCell, "LEFT", MPLUS_DROPDOWN_X, 0)
            cdNoLbl:ClearAllPoints();   cdNoLbl:SetPoint(  "LEFT", rightCell, "LEFT", MPLUS_DROPDOWN_X, 0)
            cdValLbl:ClearAllPoints();  cdValLbl:SetPoint( "LEFT", rightCell, "LEFT", MPLUS_DROPDOWN_X, 0)

            r._cdDefaultCD = getDefaultCountdown(ability, "M") or getDefaultCountdown(ability, "H")
            r._cdOver      = CCS.GetCountdownOverride(ability.key, "M")
            r._cdCtrl.abilityKey = ability.key
            cdCB:SetChecked(CCS.IsCDEnabled(ability.key, "M"))
            cdDD:SetItems(buildCountdownItems(r._cdDefaultCD))
            cdDD._defaultSound = r._cdDefaultCD
            cdDD:SetValue(r._cdOver or "__default__")
            cdCB:Show()
            refreshCdDD()
        else
             cdCB:Hide(); cdDD:Hide(); cdNoLbl:Hide(); cdValLbl:Hide()

            r._hDefaultCD  = getDefaultCountdown(ability, "H")
            r._mDefaultCD  = getDefaultCountdown(ability, "M")
            r._hOver       = CCS.GetCountdownOverride(ability.key, "H")
            r._mOver       = CCS.GetCountdownOverride(ability.key, "M")
            r._hCtrl.abilityKey = ability.key
            r._mCtrl.abilityKey = ability.key

            hCB:SetChecked(CCS.IsCDEnabled(ability.key, "H"))
            hDD:SetItems(buildCountdownItems(r._hDefaultCD))
            hDD._defaultSound = r._hDefaultCD
            hDD:SetValue(r._hOver or "__default__")
            mCB:SetChecked(CCS.IsCDEnabled(ability.key, "M"))
            mDD:SetItems(buildCountdownItems(r._mDefaultCD))
            mDD._defaultSound = r._mDefaultCD
            mDD:SetValue(r._mOver or "__default__")

            local ctOn = CCS.GetCustomTimerOverride()
            if ctOn then
                -- Manual mode.
                hLbl:ClearAllPoints();      hLbl:SetPoint(     "LEFT", rightCell, "LEFT", RAID_HC_LBL_X, 0)
                hCB:ClearAllPoints();       hCB:SetPoint(      "LEFT", rightCell, "LEFT", RAID_HC_CHECKBOX_X, 0)
                hDD:ClearAllPoints();       hDD:SetPoint(      "LEFT", rightCell, "LEFT", RAID_HC_DROPDOWN_X, 0)
                hNoLbl:ClearAllPoints();    hNoLbl:SetPoint(   "LEFT", rightCell, "LEFT", RAID_HC_DROPDOWN_X, 0)
                hValLbl:ClearAllPoints();   hValLbl:SetPoint(  "LEFT", rightCell, "LEFT", RAID_HC_DROPDOWN_X, 0)
                mLbl:ClearAllPoints();      mLbl:SetPoint(     "LEFT", rightCell, "LEFT", RAID_MYTHIC_LBL_X, 0)
                mCB:ClearAllPoints();       mCB:SetPoint(      "LEFT", rightCell, "LEFT", RAID_MYTHIC_CHECKBOX_X, 0)
                mDD:ClearAllPoints();       mDD:SetPoint(      "LEFT", rightCell, "LEFT", RAID_MYTHIC_DROPDOWN_X, 0)
                mNoLbl:ClearAllPoints();    mNoLbl:SetPoint(   "LEFT", rightCell, "LEFT", RAID_MYTHIC_DROPDOWN_X, 0)
                mValLbl:ClearAllPoints();   mValLbl:SetPoint(  "LEFT", rightCell, "LEFT", RAID_MYTHIC_DROPDOWN_X, 0)
            else
                -- Simple mode (refresh handles visibility).
                hLbl:ClearAllPoints();      hLbl:SetPoint(     "LEFT", rightCell, "LEFT", RAID_HC_LBL_X, 0)
                hCB:ClearAllPoints();       hCB:SetPoint(      "LEFT", rightCell, "LEFT", RAID_HC_CHECKBOX_X, 0)
                hDD:ClearAllPoints();       hDD:SetPoint(      "LEFT", rightCell, "LEFT", RAID_HC_DROPDOWN_X, 0)
                hNoLbl:ClearAllPoints();    hNoLbl:SetPoint(   "LEFT", rightCell, "LEFT", RAID_HC_DROPDOWN_X, 0)
                hValLbl:ClearAllPoints();   hValLbl:SetPoint(  "LEFT", rightCell, "LEFT", RAID_HC_DROPDOWN_X, 0)
                mLbl:ClearAllPoints();      mLbl:SetPoint(     "LEFT", rightCell, "LEFT", RAID_MYTHIC_LBL_X, 0)
                mCB:ClearAllPoints();       mCB:SetPoint(      "LEFT", rightCell, "LEFT", RAID_MYTHIC_CHECKBOX_X, 0)
                mDD:ClearAllPoints();       mDD:SetPoint(      "LEFT", rightCell, "LEFT", RAID_MYTHIC_DROPDOWN_X, 0)
                mNoLbl:ClearAllPoints();    mNoLbl:SetPoint(   "LEFT", rightCell, "LEFT", RAID_MYTHIC_DROPDOWN_X, 0)
                mValLbl:ClearAllPoints();   mValLbl:SetPoint(  "LEFT", rightCell, "LEFT", RAID_MYTHIC_DROPDOWN_X, 0)
            end

            refreshHDD(); refreshMDD()
        end

        -- Green border marks advanced abilities and any tickbox the user has
        -- set a non-default value on (a warn or countdown override).
        r.refreshCbBorders()
        refreshResetBtn()
        -- Last, once every default and override above is in place. The earlier
        -- calls from the refresh helpers run too soon, and the countdown ones
        -- return early on sub-rows, so a pooled row would otherwise keep the
        -- previous ability's button state.
        r._deferTest = false
        refreshTestBtn()
    end

    -- Recolour the tickbox borders: green for advanced abilities or any box
    -- carrying a user override. Called on rebind and whenever an override changes.
    function r.refreshCbBorders()
        local a = r._ability; if not a then return end
        -- Green marks a non-default row. A trigger that ships with a sound is
        -- a default one, like any ability with a built-in sound; a trigger
        -- with no default is an extra and gets the marker.
        local adv = a.advanced == true or (a._event ~= nil and a.soundM == nil)
        setAdvancedCbBorder(warnCB, adv or (CCS.GetWarnOverride(a.key) ~= nil))
        if r._isMplus then
            setAdvancedCbBorder(cdCB, adv or (r._cdOver ~= nil))
        else
            setAdvancedCbBorder(hCB, adv or (r._hOver ~= nil))
            setAdvancedCbBorder(mCB, adv or (r._mOver ~= nil))
        end
    end

    -- Resync controls from DB without repositioning.
    function r.syncFromDB()
        local a = r._ability; if not a then return end
        r._deferTest = true
        local warnEn = CCS.isWarnEnabled(a.key)
        warnCB:SetChecked(warnEn)
        warnDD:SetEnabled(warnEn)
        refreshWarnDD()
        if r._isMplus then
            cdCB:SetChecked(CCS.IsCDEnabled(a.key, "M"))
            refreshCdDD()
        else
            hCB:SetChecked(CCS.IsCDEnabled(a.key, "H"))
            mCB:SetChecked(CCS.IsCDEnabled(a.key, "M"))
            refreshHDD(); refreshMDD()
        end
        r._deferTest = false
        refreshTestBtn()
    end

    -- ctrl tables for bulk enable/disable; abilityKey filled in by rebind.
    r._warnCtrl = {
        cb=warnCB, abilityKey=nil,
        syncFromDB = function() r.syncFromDB() end,
        setEnabled = function(en)
            local a = r._ability; if not a then return end
            CCS.SetWarnEnabled(a.key, en); warnCB:SetChecked(en)
            refreshOwningAbility(a); refreshWarnDD()
        end,
    }
    r._cdCtrl = {
        cb=cdCB, diff="M", abilityKey=nil,
        syncFromDB = function() r.syncFromDB() end,
        setEnabled = function(en)
            local a = r._ability; if not a then return end
            CCS.SetCDEnabled(a.key, "M", en); cdCB:SetChecked(en)
            refreshOwningAbility(a); refreshCdDD()
        end,
    }
    r._hCtrl = {
        cb=hCB, diff="H", abilityKey=nil,
        syncFromDB = function() r.syncFromDB() end,
        setEnabled = function(en)
            local a = r._ability; if not a then return end
            CCS.SetCDEnabled(a.key, "H", en); hCB:SetChecked(en)
            refreshOwningAbility(a); refreshHDD()
        end,
    }
    r._mCtrl = {
        cb=mCB, diff="M", abilityKey=nil,
        syncFromDB = function() r.syncFromDB() end,
        setEnabled = function(en)
            local a = r._ability; if not a then return end
            CCS.SetCDEnabled(a.key, "M", en); mCB:SetChecked(en)
            refreshOwningAbility(a); refreshMDD()
        end,
    }

    if NEW then CCS.AttachChips(r, shortCountdownLabel) end

    _pool.rows[idx] = r
    return r
end

local function acquireHeader(scrollChild, idx)
    if not _pool.headers[idx] then
        local frame = CreateFrame("Frame", nil, scrollChild)
        local lbl = makeFontString(frame, "ARTWORK", "GameFontHighlightLarge")
        lbl:SetPoint("LEFT", frame, "LEFT", INDENT - HDR_LEFT, 0)
        frame._lbl = lbl
        -- Boss portrait on the line (shown only when one is known).
        local portrait = frame:CreateTexture(nil, "ARTWORK")
        portrait:SetSize(BOSS_ICON, BOSS_ICON)
        if CCS.BOSS_ICONS == "right" then
            portrait:SetPoint("RIGHT", frame, "RIGHT", -17, 0)   -- in line with the Reset buttons
        else
            portrait:SetPoint("CENTER")
        end
        portrait:Hide()
        frame._portrait = portrait
        -- Expand arrow, sits just after the boss name. White with alpha, so it
        -- can be tinted to whatever colour the boss uses.
        local arrow = frame:CreateTexture(nil, "ARTWORK")
        arrow:SetSize(10, 10)
        arrow:SetPoint("CENTER", frame, "LEFT", ARROW_X - HDR_LEFT, 0)
        arrow:Hide()
        frame._arrow = arrow
        -- hover highlight, same as the ability rows
        local hl = frame:CreateTexture(nil, "HIGHLIGHT")
        hl:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 2)
        hl:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 3)
        hl:SetColorTexture(1, 1, 1, CCS.HOVER_WASH)
        if NEW then hl:ClearAllPoints(); hl:SetAllPoints() end
        frame:EnableMouse(true)

        -- Headers are pooled, so the scripts and per-entry data are set once
        -- here and read back from the frame on each rebind (rebindAll just
        -- stashes _entry/_bossKey/_hasAdvanced + the tooltip fields), instead
        -- of allocating fresh closures every rebuild.
        frame:SetScript("OnMouseUp", function(self, button)
            local entry = self._entry; if not entry then return end
            if button == "LeftButton" then
                if self._bossKey and self._hasAdvanced then
                    withCombatGuard(function()
                        if CCS.UNROLL and searchQuery == "" and CCS._fullRebuild then
                            CCS.ToggleUnroll("boss", self._bossKey, _pool, CCS._fullRebuild)
                            return
                        end
                        CCS.SetShowAllBoss(self._bossKey, not CCS.GetShowAllBoss(self._bossKey))
                        if CCS._fullRebuild then CCS._fullRebuild() end
                    end)
                end
            elseif button == "RightButton" then
                local iid = entry.journalInstanceID
                local eid = entry.journalEncounterID
                if iid and eid then
                    if InCombatLockdown() then
                        print("|cffffff00CCS:|r Can't open the journal in combat.")
                        return
                    end
                    local loadFn = (C_AddOns and C_AddOns.LoadAddOn) or UIParentLoadAddOn or LoadAddOn
                    if loadFn then loadFn("Blizzard_EncounterJournal") end
                    if EncounterJournal_OpenJournal then
                        EncounterJournal_OpenJournal(nil, iid, eid)
                    else
                        print("|cffffff00CCS:|r Encounter Journal isn't available.")
                    end
                else
                    print("|cffffff00CCS:|r No dungeon journal reference set for "
                        .. (entry.boss or entry.section or "this boss")
                        .. ". Add journalInstanceID and journalEncounterID to the entry.")
                end
            end
        end)
        -- Tooltip (anchored left, like the ability tooltip) from stored fields.
        frame:SetScript("OnEnter", function(self)
            if not self._ccsTipTitle then return end
            GameTooltip:SetOwner(self, "ANCHOR_NONE")
            GameTooltip:SetPoint("TOPRIGHT", self, "TOPLEFT", -10, 0)
            GameTooltip:AddLine(self._ccsTipTitle, 1, 1, 1)
            if self._ccsTipBody then GameTooltip:AddLine(self._ccsTipBody, 0.8, 0.8, 0.8, true) end
            GameTooltip:Show()
        end)
        frame:SetScript("OnLeave", function() GameTooltip:Hide() end)

        _pool.headers[idx] = frame
    end
    return _pool.headers[idx]
end

local function acquireRaidBg(scrollChild, idx)
    if not _pool.raidBgs[idx] then
        local bg  = CreateFrame("Frame", nil, scrollChild)
        if NEW then CCS.AddPlainHeader(bg) else CCS.AddCarbon(bg) end
        local lbl = makeFontString(bg, "OVERLAY", "GameFontNormalLarge")
        lbl:SetPoint("CENTER"); lbl:SetJustifyH("CENTER")
        bg._lbl = lbl
        _pool.raidBgs[idx] = bg
    end
    return _pool.raidBgs[idx]
end

local function acquireSep(scrollChild, idx)
    if not _pool.seps[idx] then
        local s = scrollChild:CreateTexture(nil, "BACKGROUND")
        _pool.seps[idx] = s
    end
    _pool.seps[idx]:SetHeight(CCS.Px(scrollChild, 1))
    return _pool.seps[idx]
end

-- Downward shadow under a separator: vertical gradient, no texture. Pooled per index.
local SEP_SHADOW_H     = 20     -- how far the fade reaches down
local SEP_SHADOW_ALPHA = 0.08   -- darkness at the top of the fade
-- Set the gradient every call: a pooled strip can switch direction on rebuild.
local function setSepGradient(sh, dir)
    local clear = CreateColor(0, 0, 0, 0)
    local dark  = CreateColor(0, 0, 0, SEP_SHADOW_ALPHA)
    if sh.SetGradient then
        -- SetGradient takes (min=bottom, max=top).
        if dir == "down" then
            sh:SetGradient("VERTICAL", clear, dark)   -- dark top, clear bottom
        else
            sh:SetGradient("VERTICAL", dark, clear)   -- dark bottom, clear top
        end
    else
        if dir == "down" then
            sh:SetGradientAlpha("VERTICAL", 0,0,0,0, 0,0,0,SEP_SHADOW_ALPHA)
        else
            sh:SetGradientAlpha("VERTICAL", 0,0,0,SEP_SHADOW_ALPHA, 0,0,0,0)
        end
    end
end

local function acquireSepStrip(scrollChild, idx)
    local sh = _pool.sepShadows[idx]
    if not sh then
        -- BORDER sits just above BACKGROUND (the sep line), so the fade tucks
        -- against the line without covering row backgrounds.
        sh = scrollChild:CreateTexture(nil, "BORDER")
        sh:SetColorTexture(1, 1, 1, 1)   -- gradient supplies the real colour/alpha
        _pool.sepShadows[idx] = sh
    end
    sh:SetHeight(SEP_SHADOW_H)
    sh:ClearAllPoints()
    return sh
end

-- Downward fade below a line: dark at the top edge (y), clear below.
local function acquireSepShadow(scrollChild, idx, y, totalWidth)
    local sh = acquireSepStrip(scrollChild, idx)
    setSepGradient(sh, "down")
    sh:SetPoint("TOPLEFT",  scrollChild, "TOPLEFT", 0,          y)
    sh:SetPoint("TOPRIGHT", scrollChild, "TOPLEFT", totalWidth, y)
    sh:Show()
    return sh
end

-- Upward fade above a line: dark at the bottom edge (yBottom), clear above.
local function acquireSepShadowUp(scrollChild, idx, yBottom, totalWidth)
    local sh = acquireSepStrip(scrollChild, idx)
    setSepGradient(sh, "up")
    sh:SetPoint("BOTTOMLEFT",  scrollChild, "TOPLEFT", 0,          yBottom)
    sh:SetPoint("BOTTOMRIGHT", scrollChild, "TOPLEFT", totalWidth, yBottom)
    sh:Show()
    return sh
end

local function acquireDivider(scrollChild)
    if not _pool.divider then
        local d = scrollChild:CreateTexture(nil, "BACKGROUND")
        d:SetColorTexture(0.3, 0.3, 0.3, 0.8)
        d:SetWidth(1)
        _pool.divider = d
    end
    return _pool.divider
end


------------------------------------------------------------
-- Deferred pool pre-warm
------------------------------------------------------------

-- Fill the row pool in the background so first open doesn't build all ~225 at once.

local PREWARM_PER_TICK = 5   -- rows per frame, small enough to not hitch
local _prewarmTicker

local function StopPrewarm()
    if _prewarmTicker then
        _prewarmTicker:Cancel()
        _prewarmTicker = nil
    end
end

local function StartPrewarm(scrollChild)
    StopPrewarm()

    local total = 0
    for _, entry in ipairs(CCS_Spells) do
        if entry.abilities then total = total + #entry.abilities end
    end
    if #_pool.rows >= total then return end

    local idx = #_pool.rows
    _prewarmTicker = C_Timer.NewTicker(0, function(ticker)
        for _ = 1, PREWARM_PER_TICK do
            idx = idx + 1
            if idx > total then
                ticker:Cancel()
                _prewarmTicker = nil
                return
            end
            local r = acquireRow(scrollChild, idx)
            -- hide until a later rebind positions them
            r.leftCell:Hide()
            r.rightCell:Hide()
        end
    end)
end

------------------------------------------------------------
-- rebindAll
------------------------------------------------------------

local function rebindAll(scrollChild, totalWidth, leftW, isMplus)
    local rightW = totalWidth - leftW
    if CCS.StopUnroll then CCS.StopUnroll() end

    -- New look: every height in the list is a whole number of screen pixels at the
    -- current scale. With fractions, the spacing would differ from row to row.
    local function P(units) return NEW and CCS.Px(scrollChild, units) or units end
    local rowH = P(BASE_ROW_H)
    if rowH ~= ROW_HEIGHT then
        ROW_HEIGHT, CCS.ROW_HEIGHT = rowH, rowH
        for _, r in ipairs(_pool.rows) do r.lblFrame:SetHeight(rowH) end
    end
    SECTION_HEADER_H = P(BASE_HEADER_H)

    local y        = P(4)
    local rowIdx   = 0
    local stripeIdx = 0  -- one per ability group (parent + its sub-rows)
    local hdrIdx   = 0
    local raidIdx  = 0
    local sepIdx   = 0
    local addIdx   = 0
    local lastRaid = nil
    local nameEnd  = nil  -- where the last boss name ended
    local divTopY  = nil

    local divider = acquireDivider(scrollChild)

    -- The banner already names a single raid, so skip its header in the list.
    local bannered = false
    if NEW then
        bannered = true
        for _, entry in ipairs(CCS_Spells) do
            if entry.raid ~= CCS_Spells[1].raid then bannered = false; break end
        end
        if bannered then y = 0 end
    end

    local filtering = searchQuery ~= ""
    local function abilityMatches(ability)
        return (ability.label or ""):lower():find(searchQuery, 1, true) ~= nil
    end
    -- True if the query matches the boss/section name (color codes stripped).
    local function bossMatches(entry)
        local name = CCS.StripColor(entry.boss or entry.section or "")
        return name:lower():find(searchQuery, 1, true) ~= nil
    end
    -- An entry is shown when filtering if its boss name matches (whole section)
    -- or any of its abilities match.
    local function entryMatches(entry)
        if bossMatches(entry) then return true end
        for _, ab in ipairs(entry.abilities) do
            if abilityMatches(ab) then return true end
        end
        return false
    end

    for _, entry in ipairs(CCS_Spells) do
        if entry.abilities and (not filtering or entryMatches(entry)) then

        -- When the boss name itself matches, show all its abilities.
        local bossHit = filtering and bossMatches(entry)

        local justRaidHdr = false

        if entry.raid and entry.raid ~= lastRaid and not bannered then
            lastRaid     = entry.raid
            justRaidHdr  = true
            if y < -8 then y = y - P(8) end

            sepIdx = sepIdx + 1
            local s1 = acquireSep(scrollChild, sepIdx)
            s1:SetColorTexture(0.4, 0.4, 0.4, 0.5)
            s1:ClearAllPoints()
            s1:SetPoint("TOPLEFT",  scrollChild, "TOPLEFT", 0,          y)
            s1:SetPoint("TOPRIGHT", scrollChild, "TOPLEFT", totalWidth, y)
            s1:Show()
            y = y - P(1)

            -- Upward fade above the header, darkest at the header's top edge and
            -- fading up, so the header pops out of the space above it.
            acquireSepShadowUp(scrollChild, sepIdx, y, totalWidth)

            raidIdx = raidIdx + 1
            local bg = acquireRaidBg(scrollChild, raidIdx)
            bg:ClearAllPoints()
            bg:SetPoint("TOPLEFT",  scrollChild, "TOPLEFT", 0,          y)
            bg:SetPoint("TOPRIGHT", scrollChild, "TOPLEFT", totalWidth, y)
            bg:SetHeight(P(32))
            bg._lbl:SetText((entry._color or RAID_COLORS[entry.raid] or "|cffcccccc") .. entry.raid .. "|r")
            bg:Show(); y = y - P(32)

            sepIdx = sepIdx + 1
            local s2 = acquireSep(scrollChild, sepIdx)
            s2:SetColorTexture(0.4, 0.4, 0.4, 0.5)
            s2:ClearAllPoints()
            s2:SetPoint("TOPLEFT",  scrollChild, "TOPLEFT", 0,          y)
            s2:SetPoint("TOPRIGHT", scrollChild, "TOPLEFT", totalWidth, y)
            s2:Show()
            acquireSepShadow(scrollChild, sepIdx, y - 1, totalWidth)
            if not divTopY then divTopY = y - 1 end
            y = y - P(8)
        end

        if not NEW and not justRaidHdr and y < -8 then
            sepIdx = sepIdx + 1
            local sep = acquireSep(scrollChild, sepIdx)
            sep:SetColorTexture(0.25, 0.25, 0.25, 0.6)
            sep:ClearAllPoints()
            sep:SetPoint("TOPLEFT",  scrollChild, "TOPLEFT", 0,          y)
            sep:SetPoint("TOPRIGHT", scrollChild, "TOPLEFT", totalWidth, y)
            sep:Show()
            acquireSepShadow(scrollChild, sepIdx, y - 1, totalWidth)
            y = y - 6
        end

        -- Stripes start over at each boss, so opening one leaves the others alone.
        if NEW then stripeIdx = 0 end
        hdrIdx = hdrIdx + 1
        local hdr = acquireHeader(scrollChild, hdrIdx)
        hdr:ClearAllPoints()
        hdr:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", HDR_LEFT, y)
        -- stop the highlight and click area at the middle divider
        hdr:SetSize(NEW and totalWidth or math.max(1, leftW - HDR_LEFT), SECTION_HEADER_H)

        local bossKey = entry.bossKey
        local hasAdvanced = false
        for _, ab in ipairs(entry.abilities) do
            if ab.advanced then hasAdvanced = true; break end
        end
        -- Expanding also reveals the Add Aura button, so a real boss is always
        -- worth opening even when every one of its abilities is a default.
        if bossKey then hasAdvanced = true end
        local showAll = not bossKey or CCS.GetShowAllBoss(bossKey)

        local bossColor = entry.bossKey and BOSS_COLORS[entry.bossKey]
        if bossColor and entry.section then
            entry.section = bossColor .. CCS.StripColor(entry.section) .. "|r"
        end
        local sectionText = entry.section or entry.boss
        if entry._color and sectionText then
            sectionText = entry._color .. sectionText .. "|r"
        end
        hdr._lbl:SetText(sectionText)

        -- Portrait: entry.bossIcon, else the journal's.
        local portrait = CCS.BOSS_ICONS and (entry.bossIcon or bossPortrait(entry.journalEncounterID))
        if portrait and not BOSS_WIDE then
            hdr._portrait:SetTexture(portrait)
            hdr._portrait:SetTexCoord(0.25, 0.75, 0, 1)  -- square crop of the 2:1 journal art
            hdr._portrait:Show()
        else
            hdr._portrait:Hide()
        end

        -- Expand arrow: right when collapsed, down when open. Tinted to match
        -- the boss colour, a shade darker so it reads as secondary.
        if bossKey and hasAdvanced then
            local open = CCS.GetShowAllBoss(bossKey)
            hdr._arrow:SetTexture(ARROW_PATH .. (open and "down_arrow" or "right_arrow"))
            local base = entry._color
                         or (entry.section and entry.section:match("(|c%x%x%x%x%x%x%x%x)"))
            local r, g, b = 0.67, 0.67, 0.67
            if base then
                local hr, hg, hb = base:match("^|c%x%x(%x%x)(%x%x)(%x%x)$")
                if hr then
                    local factor = 0.65
                    r = tonumber(hr, 16) / 255 * factor
                    g = tonumber(hg, 16) / 255 * factor
                    b = tonumber(hb, 16) / 255 * factor
                end
            end
            hdr._arrow:SetVertexColor(r, g, b, 1)
            hdr._arrow:Show()
        else
            hdr._arrow:Hide()
        end

        -- Left-click: toggle "Show non-default". Right-click: open the journal.
        -- Scripts live on the pooled frame (see acquireHeader); just stash this
        -- entry's data + tooltip text for them to read.
        hdr._entry       = entry
        hdr._addBtn      = nil
        hdr._bossKey     = bossKey
        hdr._hasAdvanced = hasAdvanced
        hdr._ccsTipTitle = entry.boss or entry.section or ""
        if bossKey and hasAdvanced then
            hdr._ccsTipBody = "Left-click to " .. (showAll and "hide" or "show") ..
                " non-default abilities.\nRight-click to open the dungeon journal."
        else
            hdr._ccsTipBody = "Right-click to open the dungeon journal."
        end

        if NEW then
            local cr, cg, cb = colorRGB(entry._color
                or (entry.section and entry.section:match("(|c%x%x%x%x%x%x%x%x)"))
                or RAID_COLORS[entry.raid] or "|cffcccccc")
            -- No upper border under another boss name or the column titles: both
            -- end in a line of their own.
            CCS.StyleBossHeader(hdr, cr, cg, cb, y ~= 0 and y ~= nameEnd)
            if BOSS_WIDE then CCS.SetBossStrip(hdr, portrait) end
            if BOSS_WIDE and CCS.IsForever then CCS.SetBossFace(hdr, bossKey) end
        end

        hdr:Show(); y = y - SECTION_HEADER_H
        nameEnd = y

        for _, ability in ipairs(entry.abilities) do
            local visible
            if filtering then
                -- Boss name matched: show the whole section. Otherwise show
                -- only abilities whose name matches, ignoring the advanced gate.
                visible = bossHit or abilityMatches(ability)
            else
                visible = not ability.advanced
                          or showAll
                          or CCS.IsAbilityOptedIn(ability.key)
            end
            if visible then
                rowIdx = rowIdx + 1
                stripeIdx = stripeIdx + 1
                local r = acquireRow(scrollChild, rowIdx)
                setZebra(r, stripeIdx)

                r.leftCell:SetSize(leftW, ROW_HEIGHT)
                r.leftCell:ClearAllPoints()
                r.leftCell:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0,     y)
                r.rightCell:SetSize(rightW, ROW_HEIGHT)
                r.rightCell:ClearAllPoints()
                r.rightCell:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", leftW, y)
                r.rebind(ability, isMplus)
                r.leftCell:Show(); r.rightCell:Show()

                y = y - ROW_HEIGHT

                -- One sub-row per extra aura trigger: the same spell, under its own
                -- storage key, so each carries an independent warning sound.
                if CCS.SupportsAuraTriggers() then
                    for _, event in ipairs(CCS.EXTRA_EVENTS) do
                        if CCS.ShouldShowTrigger(ability, event) then
                            rowIdx = rowIdx + 1
                            local vr = acquireRow(scrollChild, rowIdx)
                            setZebra(vr, stripeIdx)
                            local vAbility = CCS.MakeEventAbility(ability, event)
                            -- The parent row already names the spell, so a sub-row
                            -- only needs to say which trigger it is.
                            vAbility.label = "   |cff808080-|r "
                                             .. (CCS.EVENT_COLOR[event] or "|cff80d0ff")
                                             .. CCS.EVENT_LABEL[event] .. "|r"
                            vr.leftCell:SetSize(leftW, ROW_HEIGHT)
                            vr.leftCell:ClearAllPoints()
                            vr.leftCell:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, y)
                            vr.rightCell:SetSize(rightW, ROW_HEIGHT)
                            vr.rightCell:ClearAllPoints()
                            vr.rightCell:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", leftW, y)
                            vr.rebind(vAbility, isMplus)
                            -- Right cell stays shown so Set Default is reachable;
                            -- its countdown controls hide themselves on sub-rows.
                            vr.leftCell:Show(); vr.rightCell:Show()
                            y = y - ROW_HEIGHT
                        end
                    end
                end

                -- UnitID line goes LAST in the expand, custom auras only (data-
                -- file abilities show their unit in the tooltip instead).
                if ability._custom and not ability._event and CCS.IsSpellExpanded(ability.key) then
                    rowIdx = rowIdx + 1
                    local ur = acquireRow(scrollChild, rowIdx)
                    setZebra(ur, stripeIdx)
                    local uAbility = CCS.MakeEventAbility(ability, "apply")
                    uAbility._infoOnly = true
                    uAbility.unit  = ability.unit
                    uAbility._custom     = ability._custom
                    uAbility._customBoss = ability._customBoss
                    uAbility._customID   = ability._customID
                    uAbility._customUnit = ability._customUnit
                    uAbility.label = "|cff808080UnitID:|r"  -- overridden in rebind
                    ur.leftCell:SetSize(leftW, ROW_HEIGHT)
                    ur.leftCell:ClearAllPoints()
                    ur.leftCell:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, y)
                    ur.rightCell:SetSize(rightW, ROW_HEIGHT)
                    ur.rightCell:ClearAllPoints()
                    ur.rightCell:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", leftW, y)
                    ur.rebind(uAbility, isMplus)
                    ur.leftCell:Show(); ur.rightCell:Show()
                    y = y - ROW_HEIGHT
                end
            end
        end

        -- Add Aura sits under the last ability, only while this boss's
        -- non-default abilities are on show, and never mid-search.
        if bossKey and showAll and not filtering and CCS.AcquireAddAuraButton then
            addIdx = addIdx + 1
            local addBtn = CCS.AcquireAddAuraButton(scrollChild, addIdx)
            addBtn._bossKey = bossKey
            hdr._addBtn = addBtn
            addBtn:ClearAllPoints()
            addBtn:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", INDENT + ROW_INDENT, y)
            addBtn:SetHeight(ROW_HEIGHT)
            addBtn:Show()
            y = y - ROW_HEIGHT
        end

        -- New look: no gap, so the last stripe runs right up to the next boss name.
        if not NEW then y = y - 8 end

        end  -- if entry.abilities
    end

    -- Hide leftover pool entries.
    for i = rowIdx + 1, #_pool.rows   do _pool.rows[i].leftCell:Hide(); _pool.rows[i].rightCell:Hide() end
    for i = hdrIdx + 1, #_pool.headers do _pool.headers[i]:Hide() end
    for i = raidIdx + 1, #_pool.raidBgs do _pool.raidBgs[i]:Hide() end
    for i = sepIdx  + 1, #_pool.seps   do _pool.seps[i]:Hide() end
    for i = sepIdx  + 1, #_pool.sepShadows do _pool.sepShadows[i]:Hide() end
    if CCS.HideAddAuraButtonsFrom then CCS.HideAddAuraButtonsFrom(addIdx + 1) end

    local contentH = math.abs(y) + P(16)
    scrollChild:SetHeight(contentH)

    local topY = divTopY or 0
    divider:ClearAllPoints()
    divider:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", leftW, topY)
    local visibleH = scrollChild:GetParent() and scrollChild:GetParent():GetHeight() or 0
    divider:SetHeight(math.max(contentH, visibleH) - math.abs(topY))
    divider:SetShown(not NEW)

    -- Content height is now final, so refresh the thumb. The deferred call
    -- catches the settled scroll range a frame later.
    if CCS._updateScrollBar then
        CCS._updateScrollBar()
        C_Timer.After(0, CCS._updateScrollBar)
    end
end

------------------------------------------------------------
-- Options Panel
------------------------------------------------------------

-- Reusable mini slider. opts: width,min,max,step,thumbW, get(), format(v),
-- onChange(v, done) -- done=false during drag, true on release.
local function makeMiniSlider(parent, opts)
    local INSET  = 2
    local TW     = opts.thumbW or 40
    local minV, maxV, step = opts.min, opts.max, opts.step

    local s = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    s:SetSize(opts.width or 110, opts.height or 18)
    CCS.SetBox(s, { bgFile = "Interface/Buttons/WHITE8X8", edgeFile = "Interface/Buttons/WHITE8X8", edgeSize = 1 })
    s:SetBackdropColor(0.05, 0.05, 0.05, 1)
    s:SetBackdropBorderColor(CCS.EDGE_REST, CCS.EDGE_REST, CCS.EDGE_REST, 1)
    s:EnableMouse(true)

    local thumb = CreateFrame("Frame", nil, s, "BackdropTemplate")
    CCS.SetBox(thumb, { bgFile = "Interface/Buttons/WHITE8X8", edgeFile = "Interface/Buttons/WHITE8X8", edgeSize = 1 })
    thumb:SetBackdropColor(0.22, 0.22, 0.22, 1)
    thumb:SetBackdropBorderColor(0.45, 0.45, 0.45, 1)
    CCS.AddSheen(thumb, 0.09, 1)
    thumb:EnableMouse(false)
    local text = makeFontString(thumb, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("CENTER", thumb, "CENTER", 0, 0)

    s._value = opts.get and opts.get() or minV
    local function clampStep(v)
        v = minV + math.floor((v - minV) / step + 0.5) * step
        return math.max(minV, math.min(maxV, v))
    end
    local function refresh()
        local w = s:GetWidth() or 0
        local travel = math.max(0, w - 2 * INSET - TW)
        local frac = (maxV > minV) and (s._value - minV) / (maxV - minV) or 0
        thumb:SetSize(TW, (s:GetHeight() or 18) - 2 * INSET)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOPLEFT", s, "TOPLEFT", INSET + travel * frac, -INSET)
        text:SetText(opts.format and opts.format(s._value) or tostring(s._value))
    end
    local function valueFromCursor()
        local left = s:GetLeft(); if not left then return s._value end
        local x = GetCursorPosition() / s:GetEffectiveScale()
        local w = s:GetWidth(); if not w or w <= 0 then w = 1 end
        local travel = math.max(1, w - 2 * INSET - TW)
        local frac = (x - left - INSET - TW / 2) / travel
        return clampStep(minV + math.max(0, math.min(1, frac)) * (maxV - minV))
    end

    local dragging = false
    s:SetScript("OnMouseDown", function(self, btn)
        if btn ~= "LeftButton" or s._locked then return end
        dragging = true
        s._value = valueFromCursor(); refresh()
        if opts.onChange then opts.onChange(s._value, false) end
        self:SetScript("OnUpdate", function()
            s._value = valueFromCursor(); refresh()
            if opts.onChange then opts.onChange(s._value, false) end
        end)
    end)
    s:SetScript("OnMouseUp", function(self)
        if not dragging then return end
        dragging = false
        self:SetScript("OnUpdate", nil)
        if opts.onChange then opts.onChange(s._value, true) end
    end)
    s:HookScript("OnSizeChanged", refresh)
    if CCS.CRISP_EDGES then CCS.KeepWhole(s) end

    s.refresh = refresh
    function s:SyncValue()
        if opts.get then s._value = opts.get() end
        refresh()
    end
    -- Greyed / non-interactive state.
    function s:SetLocked(locked)
        s._locked = locked
        local a = locked and 0.35 or 1
        thumb:SetBackdropColor(0.22, 0.22, 0.22, a)
        thumb:SetBackdropBorderColor(0.45, 0.45, 0.45, a)
        text:SetAlpha(a)
        s:SetBackdropBorderColor(CCS.EDGE_REST, CCS.EDGE_REST, CCS.EDGE_REST, locked and 0.5 or 1)
    end

    refresh()
    return s
end

local function BuildCCSOptions(panel, isStandalone)
    -- Forward declarations
    local built, scrollChild, fullRebuild

    -- Top block
    local topBlock = CreateFrame("Frame", nil, panel)
    topBlock:SetPoint("TOPLEFT",  panel, "TOPLEFT",   6, -6)
    topBlock:SetPoint("TOPRIGHT", panel, "TOPRIGHT", isStandalone and -6 or -36, -6)
    topBlock:SetHeight(TOP_BLOCK_H)
    CCS.AddCarbon(topBlock, EDGE, EDGE, EDGE, 0)

    -- New look: everything that isn't used all the time sits in a Settings panel.
    local settings = NEW and CCS.CreateSettingsPanel(panel, 424, 232) or nil
    CCS._settingsPanel = settings
    local toolHost = settings or topBlock
    local SET_X    = 14   -- content inset inside that panel

    local title = makeFontString(topBlock, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("LEFT", topBlock, "TOPLEFT", PAD, -14)
    title:SetText(CATEGORY_NAME)

    local version = C_AddOns.GetAddOnMetadata(addonName, "Version") or ""
    if version:find("^@") then version = "dev" end
    local versionText = makeFontString(topBlock, "ARTWORK", "GameFontDisableSmall")
    versionText:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 6, 1)
    versionText:SetText(version)

    local loadDefaultsBtn = CreateFrame("Button", nil, toolHost, "UIPanelButtonTemplate")
    loadDefaultsBtn:SetSize(70, 20)
    loadDefaultsBtn:SetPoint("RIGHT", topBlock, "TOPRIGHT", -38, -14)
    loadDefaultsBtn:SetText("Defaults")
    stripButtonBorder(loadDefaultsBtn)
    addTooltip(loadDefaultsBtn, "Load Default Configuration",
        "Resets all settings on your current profile back to the default settings.")

    local profilesBtn = CreateFrame("Button", nil, toolHost, "UIPanelButtonTemplate")
    profilesBtn:SetSize(60, 20)
    profilesBtn:SetPoint("RIGHT", loadDefaultsBtn, "LEFT", -GAP, 0)
    profilesBtn:SetText("Profiles")
    stripButtonBorder(profilesBtn)
    addTooltip(profilesBtn, "Profiles", "Open the profile manager.")

    profilesBtn:SetScript("OnClick", function()
        CCS.ToggleProfiles()
    end)

    local helpBtn = CreateFrame("Button", nil, toolHost, "UIPanelButtonTemplate")
    helpBtn:SetSize(50, 20)
    helpBtn:SetPoint("RIGHT", profilesBtn, "LEFT", -GAP, 0)
    helpBtn:SetText("Help")
    stripButtonBorder(helpBtn)
    addTooltip(helpBtn, "Help", "How this addon works.")

    if NEW then
        helpBtn:ClearAllPoints();         helpBtn:SetPoint("LEFT", settings, "TOPLEFT", SET_X, -210)
        profilesBtn:ClearAllPoints();     profilesBtn:SetPoint("LEFT", helpBtn, "RIGHT", GAP, 0)
        loadDefaultsBtn:ClearAllPoints(); loadDefaultsBtn:SetPoint("LEFT", profilesBtn, "RIGHT", GAP, 0)
    end

    -- Confirm dialog (for Defaults button)
    local confirmDialog = CreateFrame("Frame", nil, toolHost, "BackdropTemplate")
    confirmDialog:SetSize(260, 70)
    if NEW then confirmDialog:SetPoint("TOPLEFT", helpBtn, "BOTTOMLEFT", 0, -6)
    else        confirmDialog:SetPoint("TOPRIGHT", topBlock, "TOPRIGHT", -12, -36) end
    confirmDialog:SetFrameStrata("HIGH")
    confirmDialog:SetFrameLevel(150)
    confirmDialog:SetBackdrop({
        bgFile   = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 10, insets = { left=3, right=3, top=3, bottom=3 },
    })
    confirmDialog:SetBackdropColor(0.08, 0.08, 0.08, 1)
    confirmDialog:SetBackdropBorderColor(0.8, 0.6, 0.1, 1)
    confirmDialog:Hide()

    local confirmText = makeFontString(confirmDialog, "OVERLAY", "GameFontNormalSmall")
    confirmText:SetPoint("TOP", confirmDialog, "TOP", 0, -10)
    confirmText:SetText("|cffffff00This will remove your custom settings\nand load the built-in defaults.|r")
    confirmText:SetJustifyH("CENTER")

    local yesBtn = CreateFrame("Button", nil, confirmDialog, "UIPanelButtonTemplate")
    yesBtn:SetSize(60, 20)
    yesBtn:SetPoint("BOTTOMLEFT", confirmDialog, "BOTTOMLEFT", 14, 8)
    yesBtn:SetText("Yes")
    stripButtonBorder(yesBtn)

    local noBtn = CreateFrame("Button", nil, confirmDialog, "UIPanelButtonTemplate")
    noBtn:SetSize(60, 20)
    noBtn:SetPoint("BOTTOMRIGHT", confirmDialog, "BOTTOMRIGHT", -14, 8)
    noBtn:SetText("No")
    stripButtonBorder(noBtn)
    noBtn:SetScript("OnClick", function() confirmDialog:Hide() end)

    loadDefaultsBtn:SetScript("OnClick", function()
        if confirmDialog:IsShown() then confirmDialog:Hide() else confirmDialog:Show() end
    end)

    -- Help popup
    local helpDialog = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    helpDialog:SetSize(440, 440)
    helpDialog:SetPoint("CENTER", panel, "CENTER", 0, 0)
    helpDialog:SetFrameStrata("FULLSCREEN_DIALOG")
    helpDialog:SetFrameLevel(400)
    helpDialog:SetBackdrop({
        bgFile   = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12, insets = { left=4, right=4, top=4, bottom=4 },
    })
    helpDialog:SetBackdropColor(0.06, 0.06, 0.06, 1)
    helpDialog:SetBackdropBorderColor(0.8, 0.6, 0.1, 1)
    helpDialog:EnableMouse(true)
    helpDialog:Hide()

    local helpTitle = makeFontString(helpDialog, "OVERLAY", "GameFontNormalLarge")
    helpTitle:SetPoint("TOP", helpDialog, "TOP", 0, -12)
    helpTitle:SetText("|cffFFD100Custom Countdown Sounds Help|r")

    local helpClose = CreateFrame("Button", nil, helpDialog, "UIPanelButtonTemplate")
    helpClose:SetSize(70, 22)
    helpClose:SetPoint("BOTTOM", helpDialog, "BOTTOM", 0, 12)
    helpClose:SetText("Close")
    stripButtonBorder(helpClose)
    helpClose:SetScript("OnClick", function() helpDialog:Hide() end)

    local helpScroll = CreateFrame("ScrollFrame", nil, helpDialog, "UIPanelScrollFrameTemplate")
    helpScroll:SetPoint("TOPLEFT", helpDialog, "TOPLEFT", 16, -40)
    helpScroll:SetPoint("BOTTOMRIGHT", helpDialog, "BOTTOMRIGHT", -32, 42)
    local helpContent = CreateFrame("Frame", nil, helpScroll)
    helpContent:SetSize(380, 10)
    helpScroll:SetScrollChild(helpContent)

    local helpText = makeFontString(helpContent, "ARTWORK", "GameFontHighlightSmall")
    helpText:SetPoint("TOPLEFT", helpContent, "TOPLEFT", 0, 0)
    helpText:SetWidth(376)
    helpText:SetJustifyH("LEFT")
    helpText:SetJustifyV("TOP")
    helpText:SetSpacing(3)
    helpText:SetText(table.concat({
        "|cffFFD100What this addon does|r",
        "It plays a sound when a debuff is applied on your character, and can also play a spoken countdown as the effect is about to expire.",
        " ",
        "|cffFFD100Left side and Right side|r",
        "|cff80d0ffWarning|r (left): plays the chosen sound when the debuff is applied to you.",
        "|cff80d0ffCountdown|r (right): plays a spoken timer as it runs out.",
        NEW and "Tick a warning to turn it on, and choose its sound in the dropdown. Click a countdown to turn it on or off. They don't depend on each other. Hover an ability and click the speaker to hear what will play" .. (CCS.IsForever and "." or " in a Mythic encounter.")
            or "Tick either, both, or neither. They don't depend on each other. Click the |cffccccccTest|r button to preview what sounds will play" .. (CCS.IsForever and "." or " in a Mythic encounter."),
        " " .. (CCS.IsForever and "" or "\n|cffFFD100Module: Raid vs Mythic+|r\n" ..
        (NEW and "Use the |cffccccccRaid|r and |cffccccccMythic+|r buttons" or "Use the |cffccccccModule|r buttons") .. " to switch between raid and Mythic+ data. In raid, abilities have separate countdown boxes for Heroic (HC) and Mythic (M) difficulty, since debuff durations sometimes differ.\n "),
        "|cffFFD100The Boss Ability List|r",
        "Most bosses already come with some defaults. " .. (NEW and "You just need to turn them on, and you can pick a different sound for each one."
            or "You just need to enable them by ticking the boxes, and you can pick a different sound in the dropdown next to each one."),
        "Extra abilities that don't have default sounds are hidden to keep the list clean. |cff80d0ffClick a boss name|r to show or hide them. ",
        " ",
        "|cffFFD100Profiles|r",
        (NEW and "These are under |cffccccccSettings|r. " or "") .. "Use |cffccccccProfiles|r to keep different setups (e.g. one per character or per role). You can also export a profile as a string to share it with someone else. |cffccccccDefaults|r resets your current profile back to the built-in settings.",
        " ",
        "|cffFFD100Advanced|r",
        "|cff80d0ffManual Timers|r" .. (NEW and " (in Settings)" or "") .. " lets you override a countdown's duration if a timer is ever wrong, and add countdowns to abilities that don't have a default one.",
        " ",
        "|cffFFD100Tips|r",
        "|cff80d0ffRight-click a boss name|r to open the Dungeon Journal to that boss.",
        NEW and "|cff80d0ffAll on / All off|r flip every visible ability at once. |cff80d0ffSettings|r can do just the warnings or just the countdowns."
            or "|cff80d0ffAll Warnings / All Countdowns|r flip every visible ability at once, so you can silence or enable a whole section quickly.",
        "|cff80d0ffSearch|r filters the list by ability name, including ones hidden under a collapsed boss.",
        "|cff80d0ffSound output|r sets which audio channel these sounds use, so you can control their volume from WoW's own audio panel.",
        " ",
        "|cffFFD100Ability colours|r",
        "An ability name is |cffffe14dyellow|r when its aura is on |cffffe14dyou|r, |cffff9d5corange|r when it's on your |cffff9d5ctarget or focus|r, and |cffff5555red|r when it's on a |cffff5555boss frame|r. Hover an ability to see which unit it watches.",
        " ",
        "|cffFFD100Questions or feedback?|r",
        "Leave a comment on CurseForge, or contact the following.",
        "|cff80d0ffDiscord:|r knofle   |cff80d0ffBattle.net:|r knofle#2235",
    }, "\n"))

    helpContent:SetHeight(helpText:GetStringHeight() + 10)

    helpBtn:SetScript("OnClick", function()
        if helpDialog:IsShown() then
            helpDialog:Hide()
        else
            helpContent:SetHeight(helpText:GetStringHeight() + 10)
            helpDialog:Show()
        end
    end)

    -- One-time 12.1.5 disclaimer. Auto-shows the first time the window is opened
    -- on interface 120105 (patch 12.1.5) and never again (saved account-wide),
    -- and never on any other version.
    local disclaimer = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    disclaimer:SetSize(460, 300)
    disclaimer:SetPoint("CENTER", panel, "CENTER", 0, 0)
    disclaimer:SetFrameStrata("FULLSCREEN_DIALOG")
    disclaimer:SetFrameLevel(410)
    disclaimer:SetBackdrop({
        bgFile   = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12, insets = { left=4, right=4, top=4, bottom=4 },
    })
    disclaimer:SetBackdropColor(0.06, 0.06, 0.06, 1)
    disclaimer:SetBackdropBorderColor(0.8, 0.6, 0.1, 1)
    disclaimer:EnableMouse(true)
    disclaimer:Hide()

    local disTitle = makeFontString(disclaimer, "OVERLAY", "GameFontNormalLarge")
    disTitle:SetPoint("TOP", disclaimer, "TOP", 0, -14)
    disTitle:SetText("|cffFFD100A note about patch 12.1.5|r")

    local disText = makeFontString(disclaimer, "ARTWORK", "GameFontHighlight")
    disText:SetPoint("TOPLEFT",  disclaimer, "TOPLEFT",  18, -44)
    disText:SetPoint("TOPRIGHT", disclaimer, "TOPRIGHT", -18, -44)
    disText:SetJustifyH("LEFT"); disText:SetJustifyV("TOP")
    disText:SetWordWrap(true); disText:SetSpacing(3)
    disText:SetText(table.concat({
        "In patch 12.1.5, Blizzard restricted aura sound files to under five seconds. That limits part of what this addon was built for, since the longer spoken countdowns can no longer play.",
        " ",
        "The warning sounds still work as normal, several of the shorter countdowns are still useful, and the addon still gives you a clean way to set up per-aura warnings.",
        " ",
        "I'll keep the aura list updated for future seasons where I can. Some warnings may end up a little more generic, and if updates fall behind you may need to set manual timers for countdowns.",
        " ",
        "Thanks for using Custom Countdown Sounds.  - Knofle",
    }, "\n"))

    local disClose = CreateFrame("Button", nil, disclaimer, "UIPanelButtonTemplate")
    disClose:SetSize(80, 22)
    disClose:SetPoint("BOTTOM", disclaimer, "BOTTOM", 0, 12)
    disClose:SetText("Close")
    stripButtonBorder(disClose)
    disClose:SetScript("OnClick", function() disclaimer:Hide() end)

    -- Show once on 12.1.5 only. GetBuildInfo's 4th return is the interface number.
    local function maybeShowDisclaimer()
        if select(4, GetBuildInfo()) ~= 120105 then return end
        local g = CCS.GetGlobal()
        if g.seenDisclaimer1215 then return end
        g.seenDisclaimer1215 = true
        disclaimer:Show()
        disclaimer:Raise()
    end
    CCS._maybeShowDisclaimer = maybeShowDisclaimer

    -- Invisible container for a label and its controls
    local function makeGroupBox(parent, anchor, anchorPt, xOff, yOff, selfPt)
        local box = CreateFrame("Frame", nil, parent)
        box:SetPoint(selfPt or "TOPLEFT", anchor, anchorPt, xOff, yOff)
        return box
    end


    local moduleBox = makeGroupBox(topBlock, topBlock, "BOTTOMRIGHT", -PAD, 12, "BOTTOMRIGHT")
    moduleBox:SetSize(170, CONTROL_H)  -- initial size, overridden by OnShow
    local moduleLbl = makeFontString(moduleBox, "ARTWORK", "GameFontNormalSmall")
    moduleLbl:SetText("|cffccccccModule|r")
    moduleLbl:SetPoint("LEFT", moduleBox, "LEFT", 0, 0)
    moduleLbl:SetShown(not NEW)
    local raidBtn = CreateFrame("Button", nil, moduleBox, "UIPanelButtonTemplate")
    raidBtn:SetSize(50, 20)
    if NEW then raidBtn:SetPoint("LEFT", moduleBox, "LEFT", 0, 0)
    else        raidBtn:SetPoint("LEFT", moduleLbl, "RIGHT", 8, 0) end
    raidBtn:SetText("Raid"); stripButtonBorder(raidBtn)
    addTooltip(raidBtn, "Raid Module", "Switch to raid spell data.")
    local mplusBtn = CreateFrame("Button", nil, moduleBox, "UIPanelButtonTemplate")
    mplusBtn:SetSize(60, 20); mplusBtn:SetPoint("LEFT", raidBtn, "RIGHT", GAP, 0)
    mplusBtn:SetText("Mythic+"); stripButtonBorder(mplusBtn)
    addTooltip(mplusBtn, "Mythic+ Module", "Switch to Mythic+ spell data.")
    -- auto-size module buttons and box; re-runs when the font changes
    local function sizeModuleBox()
        local lead   = NEW and 0 or moduleLbl:GetStringWidth() + 8
        local raidW  = raidBtn:GetFontString()  and raidBtn:GetFontString():GetStringWidth()  + 16 or 50
        local mplusW = mplusBtn:GetFontString() and mplusBtn:GetFontString():GetStringWidth() + 16 or 60
        raidBtn:SetWidth(raidW); mplusBtn:SetWidth(mplusW)
        -- box is anchored BOTTOMRIGHT, so growing the width extends it leftward
        moduleBox:SetSize(lead + raidW + GAP + mplusW, CONTROL_H)
    end
    moduleBox:SetScript("OnShow", function()
        sizeModuleBox()
        moduleBox:SetScript("OnShow", nil)
    end)
    CCS._sizeModuleBox = sizeModuleBox
    local function clearSearch()
        searchQuery = ""
        if CCS._searchBox then CCS._searchBox:SetText("") end
    end
    raidBtn:SetScript("OnClick",  function() clearSearch(); CCS.SetModule("raid")  end)
    mplusBtn:SetScript("OnClick", function() clearSearch(); CCS.SetModule("mplus") end)

    -- Season selector, to the left of the Module buttons. Chooses which season's
    -- raid + dungeon data the list shows. Registration always covers every
    -- season, so switching here only changes the view, never what plays.
    local seasonBox = makeGroupBox(topBlock, moduleBox, "LEFT", -20, 0, "RIGHT")
    seasonBox:SetSize(110, CONTROL_H)
    local seasonLbl = makeFontString(seasonBox, "ARTWORK", "GameFontNormalSmall")
    seasonLbl:SetText("|cffccccccSeason|r")
    seasonLbl:SetPoint("LEFT", seasonBox, "LEFT", 0, 0)

    local seasonDD = CCS_CreateDropdown(seasonBox, 60, 20, 11)
    seasonDD._noGreen  = true
    seasonDD._noScroll = true
    seasonLbl:SetShown(not NEW)
    if NEW then seasonDD:SetPoint("LEFT", seasonBox, "LEFT", 0, 0)
    else        seasonDD:SetPoint("LEFT", seasonLbl, "RIGHT", 8, 0) end
    local seasonItems = {}
    for _, s in ipairs(CCS.SEASON_ORDER) do
        seasonItems[#seasonItems + 1] = { label = (s == "F") and "Forever" or s, value = s }
    end
    seasonDD:SetItems(seasonItems)
    seasonDD:SetValue(CCS.GetSeason())
    seasonDD:SetOnSelect(function(v)
        withCombatGuard(function()
            clearSearch()
            CCS.SetSeason(v)
        end)
    end)
    addTooltip(seasonDD, "Season",
        "Which season's raids and dungeons to show. Sounds for all seasons stay active regardless.")

    -- size the season box to its contents; anchored RIGHT so it grows left
    local function sizeSeasonBox()
        local lead = NEW and 0 or (seasonLbl:GetStringWidth() or 40) + 8
        seasonBox:SetSize(lead + 60, CONTROL_H)
    end
    seasonBox:SetScript("OnShow", function()
        sizeSeasonBox()
        seasonBox:SetScript("OnShow", nil)
    end)
    CCS._sizeSeasonBox = sizeSeasonBox
    CCS._syncSeasonDD  = function() if seasonDD then seasonDD:SetValue(CCS.GetSeason()) end end
    -- WoW: Forever has a single season, so there is nothing to pick.
    if CCS.IsForever then seasonBox:Hide() end

    -- Output channel dropdown (below the title) + scale slider (next to title).
    local settingsBox = CreateFrame("Frame", nil, toolHost)
    -- Anchor to the frame, not the title fontstring. On a cold-font login the
    -- title has no measured height yet, so a BOTTOMLEFT anchor leaves this row
    -- unpositioned until a relayout (/reload or a scale change). A fixed frame
    -- anchor positions it at build time regardless of font state.
    if NEW then settingsBox:SetPoint("LEFT", settings, "TOPLEFT", SET_X, -50)
    else        settingsBox:SetPoint("TOPLEFT", topBlock, "TOPLEFT", PAD, -40) end
    settingsBox:SetSize(410, CONTROL_H)

    local chanLbl = makeFontString(settingsBox, "ARTWORK", "GameFontNormalSmall")
    chanLbl:SetText("|cffccccccSound output|r")
    chanLbl:SetPoint("LEFT", settingsBox, "LEFT", 0, 0)

    local CHANNEL_ITEMS = {
        { label = "Master",   value = "Master"   },
        { label = "Music",    value = "Music"    },
        { label = "Effects",  value = "SFX"      },
        { label = "Ambience", value = "Ambience" },
        { label = "Dialog",   value = "Dialog"   },
    }
    local chanDD = CCS_CreateDropdown(settingsBox, 90, 20, 11)
    chanDD._noGreen  = true
    chanDD._noScroll = true
    chanDD:SetPoint("LEFT", settingsBox, "LEFT", LABEL_W, 0)
    chanDD:SetItems(CHANNEL_ITEMS)
    chanDD:SetValue(CCS.GetChannel())
    -- Live control of the chosen channel: an ON/OFF toggle and a volume slider,
    -- both driving WoW's own sound CVars so they mirror the audio panel.
    local _suppressCVarRefresh = false  -- our own SetCVar fires CVAR_UPDATE; ignore it

    local chanToggle = CreateFrame("Button", nil, settingsBox)
    chanToggle:SetSize(34, 20)
    chanToggle:SetPoint("LEFT", chanDD, "RIGHT", GAP, 0)
    CCS.StyleControl(chanToggle)   -- border set live in refreshChanStatus
    local toggleBg = chanToggle:CreateTexture(nil, "BACKGROUND")
    toggleBg:SetAllPoints(); toggleBg:SetColorTexture(0.06, 0.06, 0.06, 0.95)
    CCS.KeepInside(chanToggle, toggleBg)
    CCS.AddSheen(chanToggle, 0.09, 1)
    local toggleFs = makeFontString(chanToggle, "OVERLAY", "GameFontNormalSmall")
    toggleFs:SetAllPoints(); toggleFs:SetJustifyH("CENTER"); toggleFs:SetJustifyV("MIDDLE")

    local volSlider, volPct  -- forward refs for the refresh closure

    local function refreshChanStatus()
        local enabled, pct = CCS.GetChannelStatus(CCS.GetChannel())
        toggleFs:SetText(enabled and "|cff66cc66ON|r" or "|cffcc6666OFF|r")
        -- Border matches the dropdown's when on, desaturated/dim when off.
        CCS.SetEdgeColor(chanToggle, enabled and CCS.EDGE_REST or CCS.EDGE_DIM)
        if volSlider then
            volSlider:SyncValue()
            -- Greyed and non-interactive while the channel is off.
            volSlider:SetLocked(not enabled)
        end
        if volPct then
            volPct:SetText(pct .. "%")
            volPct:SetAlpha(enabled and 1 or 0.35)
        end
    end
    CCS._refreshChanStatus = refreshChanStatus

    -- Master's off-switch silences everything, so toggling a non-master channel
    -- while master is off would look like it did nothing. Toggle reflects the
    -- channel's own switch; status still folds in master for the ON/OFF text.
    chanToggle:SetScript("OnClick", function()
        withCombatGuard(function()
            local ch = CCS.GetChannel()
            local enabled = CCS.GetChannelStatus(ch)
            _suppressCVarRefresh = true
            CCS.SetChannelEnabled(ch, not enabled)
            _suppressCVarRefresh = false
            refreshChanStatus()
        end)
    end)
    addTooltip(chanToggle, "Channel on/off",
        "Toggle this output channel's sound. Uses WoW's own audio setting.")

    -- Volume follows the ON toggle on the same row, percentage last.
    volPct = makeFontString(settingsBox, "ARTWORK", "GameFontNormalSmall")
    volPct:SetTextColor(0.8, 0.8, 0.8)
    volPct:SetJustifyH("LEFT")
    volPct:SetWidth(34)

    volSlider = makeMiniSlider(settingsBox, {
        width = 110, height = 12, min = 0, max = 1, step = 0.05, thumbW = 40,
        get    = function() local _, p = CCS.GetChannelStatus(CCS.GetChannel()); return p / 100 end,
        format = function() return "" end,   -- % shown beside it, not in the thumb
        onChange = function(v)
            _suppressCVarRefresh = true
            CCS.SetChannelVolume(CCS.GetChannel(), v)
            _suppressCVarRefresh = false
            volPct:SetText(("%d%%"):format(math.floor(v * 100 + 0.5)))
        end,
    })
    volSlider:ClearAllPoints()
    volSlider:SetPoint("LEFT", chanToggle, "RIGHT", 8, 0)
    volPct:SetPoint("LEFT", volSlider, "RIGHT", 8, 0)
    addTooltip(volSlider, "Channel volume",
        "This changes the value of your active WoW audio channel.")
    refreshChanStatus()

    chanDD:SetOnSelect(function(v)
        withCombatGuard(function()
            CCS.SetChannel(v)
            CCS.RefreshSounds()  -- re-register through the new channel
            refreshChanStatus()
        end)
    end)
    addTooltip(chanDD, "Sound output channel",
        "Which volume slider these sounds follow. 'Effects' uses your Sound Effects volume; the rest match their name.")

    -- Track the panel's own audio sliders/toggles live, but skip the echo from
    -- our own SetCVar calls (which would fight a live drag).
    settingsBox:RegisterEvent("CVAR_UPDATE")
    settingsBox:HookScript("OnEvent", function(_, evt)
        if evt == "CVAR_UPDATE" and not _suppressCVarRefresh then refreshChanStatus() end
    end)

    local scaleSlider
    if isStandalone then
        local scaleLbl = makeFontString(toolHost, "ARTWORK", "GameFontNormalSmall")
        scaleLbl:SetText("|cffccccccScale|r")
        -- Right-oriented up top, tucked just left of Help so it reads as window
        -- chrome and isn't confused with the sound-volume slider below.

        scaleSlider = makeMiniSlider(toolHost, {
            width = 120, height = CONTROL_H, thumbW = 46, min = 0.75, max = 2.0, step = 0.05,
            get    = function() return CCS.GetScale() end,
            format = function(v) return ("%d%%"):format(math.floor(v * 100 + 0.5)) end,
            -- Preview while dragging; apply the actual scale only on release,
            -- since SetScale mid-drag would jump the whole window around.
            onChange = function(v, done)
                if not done then return end
                CCS.SetScale(v)
                if CCS._applyWindowScale   then CCS._applyWindowScale(v)   end
                if CCS._applyProfilesScale then CCS._applyProfilesScale(v) end
            end,
        })
        if NEW then
            scaleLbl:SetPoint("LEFT", settings, "TOPLEFT", SET_X, -78)
            scaleSlider:SetPoint("LEFT", settings, "TOPLEFT", SET_X + LABEL_W, -78)
        else
            scaleSlider:SetPoint("RIGHT", helpBtn, "LEFT", -12, 0)
            scaleLbl:SetPoint("RIGHT", scaleSlider, "LEFT", -8, 0)
        end
        addTooltip(scaleSlider, "Window scale", "Resize the whole window.")
    end

    CCS._syncSettingsBox = function()
        chanDD:SetValue(CCS.GetChannel())
        refreshChanStatus()
        if scaleSlider then scaleSlider:SyncValue() end
        if CCS._syncSeasonDD then CCS._syncSeasonDD() end
    end

    local function refreshModuleBtns()
        local m = CCS.GetModule()
        CCS.SetSelected(raidBtn,  m == "raid",  false, unpack(CCS.ACCENT))
        CCS.SetSelected(mplusBtn, m == "mplus", false, unpack(CCS.ACCENT))
    end
    refreshModuleBtns()
    moduleBox:SetShown(CCS.MPLUS_ENABLED)

    -- Divider below top block
    local topDivider = panel:CreateTexture(nil, "ARTWORK")
    topDivider:SetColorTexture(0.35, 0.35, 0.35, 0.8)
    CCS.KeepLine(panel, topDivider, 1)
    topDivider:SetPoint("TOPLEFT",  topBlock, "BOTTOMLEFT",  -EDGE, 0)
    topDivider:SetPoint("TOPRIGHT", topBlock, "BOTTOMRIGHT",  EDGE, 0)

    -- Column header bar
    local headerBar = CreateFrame("Frame", nil, panel)
    headerBar:SetHeight(HEADER_BAR_H)
    headerBar:SetPoint("TOPLEFT",  topBlock, "BOTTOMLEFT",  0, 0)
    headerBar:SetPoint("TOPRIGHT", topBlock, "BOTTOMRIGHT", 0, 0)

    -- New look: the Settings button, and the banner in place of the tools below.
    local settingsBtn, banner, allOnBtn, allOffBtn
    local bulkHost = settings or headerBar
    if NEW then
        settingsBtn = CreateFrame("Button", nil, topBlock, "UIPanelButtonTemplate")
        settingsBtn:SetSize(72, CONTROL_H)
        settingsBtn:SetPoint("RIGHT", topBlock, "TOPRIGHT", -38, -14)
        settingsBtn:SetText("Settings"); stripButtonBorder(settingsBtn)
        addTooltip(settingsBtn, "Settings", "Sound output, volume, scale, manual timers, profiles and help.")
        settings:SetPoint("TOPRIGHT", settingsBtn, "BOTTOMRIGHT", 0, -4)
        settings.AddLine(-122); settings.AddLine(-190)
        settingsBtn:SetScript("OnClick", function() settings:SetShown(not settings:IsShown()) end)
        settings:HookScript("OnHide", function() confirmDialog:Hide() end)
        helpBtn:HookScript("OnClick",     function() settings:Hide() end)
        profilesBtn:HookScript("OnClick", function() settings:Hide() end)

        banner = CCS.CreateBanner(headerBar, EDGE, BANNER_H)
        allOffBtn = CreateFrame("Button", nil, banner, "UIPanelButtonTemplate")
        allOffBtn:SetSize(66, CONTROL_H)
        allOffBtn:SetPoint("BOTTOMRIGHT", banner, "BOTTOMRIGHT", -15, 8)
        allOffBtn:SetText("All off"); stripButtonBorder(allOffBtn)
        addTooltip(allOffBtn, "All off", "Turn off every warning and countdown shown here.")
        allOnBtn = CreateFrame("Button", nil, banner, "UIPanelButtonTemplate")
        allOnBtn:SetSize(66, CONTROL_H)
        allOnBtn:SetPoint("RIGHT", allOffBtn, "LEFT", -GAP, 0)
        allOnBtn:SetText("All on"); stripButtonBorder(allOnBtn)
        addTooltip(allOnBtn, "All on", "Turn on the default or user-set warnings and countdowns for every ability shown here.")
    end

    -- Global "Manual Timers (Advanced)" checkbox
    local durationOverrideCB = CreateFrame("CheckButton", nil, bulkHost, "UICheckButtonTemplate")
    durationOverrideCB:SetSize(16, 16)
    stripCheckBorder(durationOverrideCB)
    local durationOverrideLbl = makeFontString(bulkHost, "ARTWORK", "GameFontNormalSmall")
    durationOverrideLbl:SetText("|cffaaaaaa Manual Timers (Advanced)|r")
    durationOverrideLbl:SetPoint("LEFT", durationOverrideCB, "RIGHT", 2, 0)
    addTooltip(durationOverrideCB, "Manual Timers (Advanced)",
        "Check this if a debuff duration is wrong, you need to manually adjust it, or if you need them customized for some other reason.\nContact me if you want a default value changed.")

    -- Global "Extra aura triggers" checkbox, sits left of Manual Timers.

    -- Search box (filters the ability list live). Lives in the header bar on
    -- the same baseline as Manual Timers, left side, ~30% width.
    local searchBox = CreateFrame("EditBox", nil, NEW and topBlock or headerBar, "SearchBoxTemplate")
    searchBox:SetHeight(CONTROL_H)
    -- Its background sits one level below it, which must still clear the carbon.
    if NEW then searchBox:SetFrameLevel(topBlock:GetFrameLevel() + 3) end
    -- Flat box in place of the template's art. The template insets its text and
    -- icon from the art's left edge, 5px outside the frame, so match that.
    for _, k in ipairs({ "Left", "Middle", "Right" }) do
        if searchBox[k] then searchBox[k]:Hide() end
    end
    local searchBg = CreateFrame("Frame", nil, searchBox, "BackdropTemplate")
    searchBg:SetPoint("TOPLEFT", -5, 0); searchBg:SetPoint("BOTTOMRIGHT", 0, 0)
    searchBg:SetFrameLevel(math.max(0, searchBox:GetFrameLevel() - 1))
    CCS.SetBox(searchBg, { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    searchBg:SetBackdropColor(0.05, 0.05, 0.05, 1)
    searchBg:SetBackdropBorderColor(CCS.EDGE_REST, CCS.EDGE_REST, CCS.EDGE_REST, 1)
    if searchBox.Instructions then searchBox.Instructions:SetText("Search abilities...") end
    CCS._searchBox = searchBox
    local _searchTimer
    searchBox:HookScript("OnTextChanged", function(self)
        local q = (self:GetText() or ""):lower()
        if q == searchQuery then return end
        searchQuery = q
        -- Coalesce a burst of keystrokes into a single list rebuild.
        if _searchTimer then _searchTimer:Cancel() end
        _searchTimer = C_Timer.NewTimer(0.1, function()
            _searchTimer = nil
            if CCS._fullRebuild then CCS._fullRebuild() end
        end)
    end)

    -- Bulk action boxes inside headerBar
    local warnBox = makeGroupBox(bulkHost, bulkHost, "BOTTOMLEFT", 0, 0, "BOTTOMLEFT")
    warnBox:SetSize(200, CONTROL_H)
    local warnBoxLbl = makeFontString(warnBox, "ARTWORK", "GameFontNormalSmall")
    warnBoxLbl:SetText("|cffccccccAll Warnings|r")
    warnBoxLbl:SetPoint("LEFT", warnBox, "LEFT", 0, 0)
    local enableWarnBtn = CreateFrame("Button", nil, warnBox, "UIPanelButtonTemplate")
    enableWarnBtn:SetSize(54, CONTROL_H); enableWarnBtn:SetPoint("LEFT", warnBox, "LEFT", LABEL_W, 0)
    enableWarnBtn:SetText("Enable"); stripButtonBorder(enableWarnBtn)
    addTooltip(enableWarnBtn, "Enable", "Turn on the default or user-set warning sounds for every ability.")

    local disableWarnBtn = CreateFrame("Button", nil, warnBox, "UIPanelButtonTemplate")
    disableWarnBtn:SetSize(54, CONTROL_H); disableWarnBtn:SetPoint("LEFT", enableWarnBtn, "RIGHT", GAP, 0)
    disableWarnBtn:SetText("Disable"); stripButtonBorder(disableWarnBtn)
    addTooltip(disableWarnBtn, "Disable", "Turn off all warning sounds for every ability.")
    local function sizeWarnBox()
        local enW  = enableWarnBtn:GetFontString() and enableWarnBtn:GetFontString():GetStringWidth() + 16 or 68
        local disW = disableWarnBtn:GetFontString() and disableWarnBtn:GetFontString():GetStringWidth() + 16 or 68
        enableWarnBtn:SetWidth(enW); disableWarnBtn:SetWidth(disW)
        warnBox:SetSize(LABEL_W + enW + GAP + disW, CONTROL_H)
    end
    warnBox:SetScript("OnShow", function()
        sizeWarnBox()
        warnBox:SetScript("OnShow", nil)
    end)
    CCS._sizeWarnBox = sizeWarnBox

    local cdBox = makeGroupBox(bulkHost, bulkHost, "BOTTOMRIGHT", 0, 0, "BOTTOMRIGHT")
    cdBox:SetSize(214, CONTROL_H)
    local cdBoxLbl = makeFontString(cdBox, "ARTWORK", "GameFontNormalSmall")
    cdBoxLbl:SetText("|cffccccccAll Countdowns|r")
    cdBoxLbl:SetPoint("LEFT", cdBox, "LEFT", 0, 0)
    local enableCDBtn = CreateFrame("Button", nil, cdBox, "UIPanelButtonTemplate")
    enableCDBtn:SetSize(54, CONTROL_H); enableCDBtn:SetPoint("LEFT", cdBoxLbl, "RIGHT", 12, 0)
    if NEW then enableCDBtn:ClearAllPoints(); enableCDBtn:SetPoint("LEFT", cdBox, "LEFT", LABEL_W, 0) end
    enableCDBtn:SetText("Enable"); stripButtonBorder(enableCDBtn)
    addTooltip(enableCDBtn, "Enable", "Turn on the default or user-set countdown sounds for every ability.")

    local disableCDBtn = CreateFrame("Button", nil, cdBox, "UIPanelButtonTemplate")
    disableCDBtn:SetSize(54, CONTROL_H); disableCDBtn:SetPoint("LEFT", enableCDBtn, "RIGHT", GAP, 0)
    disableCDBtn:SetText("Disable"); stripButtonBorder(disableCDBtn)
    addTooltip(disableCDBtn, "Disable", "Turn off all countdown sounds.")
    local function sizeCdBox()
        local lblW = cdBoxLbl:GetStringWidth()
        local enW  = enableCDBtn:GetFontString() and enableCDBtn:GetFontString():GetStringWidth() + 16 or 68
        local disW = disableCDBtn:GetFontString() and disableCDBtn:GetFontString():GetStringWidth() + 16 or 68
        enableCDBtn:SetWidth(enW); disableCDBtn:SetWidth(disW)
        cdBox:SetSize(lblW + 12 + enW + GAP + disW, CONTROL_H)
    end
    cdBox:SetScript("OnShow", function()
        sizeCdBox()
        cdBox:SetScript("OnShow", nil)
    end)
    CCS._sizeCdBox = sizeCdBox

    -- Dungeon tab strip (M+ only)
    local TAB_H   = CCS.SHOW_COUNTS and 36 or 28
    local TAB_TEXT_Y = CCS.SHOW_COUNTS and 7 or 0   -- leaves room for the count below the name
    local TAB_PAD = 4
    local TAB_GAP = GAP
    local tabStrip = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    tabStrip:SetSize(110, TAB_PAD + ((#CCS.MplusDungeons + 1) * (TAB_H + TAB_GAP)) - TAB_GAP + TAB_PAD)
    tabStrip:SetPoint("TOPLEFT", headerBar, "TOPRIGHT", 6 + GAP, 0)   -- 6 = window inset
    CCS.SetBox(tabStrip, { edgeFile="Interface\\Buttons\\WHITE8x8", edgeSize=1 }, true)
    tabStrip:SetBackdropBorderColor(0.015, 0.015, 0.015, 1)
    if NEW then CCS.AddPlainHeader(tabStrip) else CCS.AddCarbon(tabStrip) end

    local tabButtons = {}

    -- "All" tab at the top
    local TAB_ICON = CCS.SHOW_COUNTS and 26 or 24   -- dungeon icon size in the tab strip (tabs are TAB_H tall)

    local allTab = CreateFrame("Button", nil, tabStrip, "UIPanelButtonTemplate")
    allTab:SetHeight(TAB_H)
    allTab:SetPoint("TOPLEFT",  tabStrip, "TOPLEFT",  4,  -TAB_PAD)
    allTab:SetPoint("TOPRIGHT", tabStrip, "TOPRIGHT", -4, -TAB_PAD)
    allTab:SetText("All")
    stripButtonBorder(allTab, true)
    local allFs = allTab:GetFontString()
    if allFs then
        -- line up with the dungeon tabs' icon space
        if NEW then allFs:ClearAllPoints() end
        allFs:SetPoint("LEFT",  allTab, "LEFT",  5 + TAB_ICON + 4, TAB_TEXT_Y)
        allFs:SetPoint("RIGHT", allTab, "RIGHT", -6, TAB_TEXT_Y)
        allFs:SetJustifyH("LEFT"); allFs:SetWordWrap(false); allFs:SetNonSpaceWrap(false)
    end
    allTab:SetScript("OnClick", function() CCS.SetDungeon("__all__") end)
    tabButtons["__all__"] = allTab

    -- Per-dungeon tabs are pooled and rebuilt from the CURRENT dungeon list, so
    -- a season switch repopulates them instead of leaving the old season's tabs.
    local _dgTabPool = {}
    local function rebuildDungeonTabs()
        -- hide all pooled per-item tabs and forget their keys
        for k in pairs(tabButtons) do
            if k ~= "__all__" then tabButtons[k] = nil end
        end
        for _, t in ipairs(_dgTabPool) do t:Hide() end
        for i, dungeon in ipairs(CCS.MplusDungeons) do
            local tab = _dgTabPool[i]
            if not tab then
                tab = CreateFrame("Button", nil, tabStrip, "UIPanelButtonTemplate")
                tab:SetHeight(TAB_H)
                stripButtonBorder(tab, true)
                _dgTabPool[i] = tab
            end
            tab:ClearAllPoints()
            tab:SetPoint("TOPLEFT",  tabStrip, "TOPLEFT",  4,  -i*(TAB_H+TAB_GAP) - TAB_PAD)
            tab:SetPoint("TOPRIGHT", tabStrip, "TOPRIGHT", -4, -i*(TAB_H+TAB_GAP) - TAB_PAD)
            tab:SetText((dungeon.color or "") .. dungeon.label .. "|r")
            tab._ccsColor = dungeon.color
            if dungeon.icon then
                local ic = tab._icon
                if not ic then
                    ic = tab:CreateTexture(nil, "ARTWORK")
                    ic:SetSize(TAB_ICON, TAB_ICON)
                    ic:SetPoint("LEFT", tab, "LEFT", 5, 0)
                    tab._icon = ic
                end
                ic:SetTexture(dungeon.icon)
                ic:SetTexCoord(0.07, 0.93, 0.07, 0.93)  -- trim border
                ic:Show()
            elseif tab._icon then
                tab._icon:Hide()
            end
            local fs = tab:GetFontString()
            if fs then
                if NEW then fs:ClearAllPoints() end
                fs:SetPoint("LEFT",  tab, "LEFT",  5 + TAB_ICON + 4, TAB_TEXT_Y)
                fs:SetPoint("RIGHT", tab, "RIGHT", -6, TAB_TEXT_Y)
                fs:SetJustifyH("LEFT"); fs:SetWordWrap(false); fs:SetNonSpaceWrap(false)
            end
            local key = dungeon.key
            tab:SetScript("OnClick", function() CCS.SetDungeon(key) end)
            tab:Show()
            tabButtons[key] = tab
        end
        -- resize strip to fit the current count
        tabStrip:SetHeight(TAB_PAD + ((#CCS.MplusDungeons + 1) * (TAB_H + TAB_GAP)) - TAB_GAP + TAB_PAD)
    end
    rebuildDungeonTabs()

    tabStrip:SetScript("OnShow", function(self)
        local maxW = 0
        for _, tab in pairs(tabButtons) do
            local fs = tab:GetFontString()
            if fs then maxW = math.max(maxW, fs:GetStringWidth()) end
        end
        local w = maxW + 5 + TAB_ICON + 4 + 6 + 4 + 4
        self:SetWidth(math.max(w, CCS.SHOW_COUNTS and 150 or 0))
        self:SetScript("OnShow", nil)
    end)

    local function refreshTabs()
        local active = CCS.GetActiveDungeon()
        for key, tab in pairs(tabButtons) do
            local isActive = key == active
            local bg = isActive and 0.15 or 0.07
            setButtonBg(tab, bg, bg, bg, isActive and 1 or 0.6)
            CCS.SetSelected(tab, isActive, true, colorRGB(tab._ccsColor))
            tab:SetAlpha(isActive and 1.0 or 0.75)
            if tab._icon then
                    if tab._icon.SetDesaturation then
                    tab._icon:SetDesaturation(isActive and 0 or 0.4)
                else
                    tab._icon:SetDesaturated(not isActive)
                end
                tab._icon:SetAlpha(isActive and 1.0 or 0.85)
            end
        end
    end

    -- Raid tab strip
    local raidList = CCS.GetRaidList()
    local raidTabStrip = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    raidTabStrip:SetSize(110, TAB_PAD + ((#raidList + 1) * (TAB_H + TAB_GAP)) - TAB_GAP + TAB_PAD)
    raidTabStrip:SetPoint("TOPLEFT", headerBar, "TOPRIGHT", 6 + GAP, 0)
    CCS.SetBox(raidTabStrip, { edgeFile="Interface\\Buttons\\WHITE8x8", edgeSize=1 }, true)
    raidTabStrip:SetBackdropBorderColor(0.015, 0.015, 0.015, 1)
    if NEW then CCS.AddPlainHeader(raidTabStrip) else CCS.AddCarbon(raidTabStrip) end

    local raidTabButtons = {}

    -- "All" tab at the top
    local raidAllTab = CreateFrame("Button", nil, raidTabStrip, "UIPanelButtonTemplate")
    raidAllTab:SetHeight(TAB_H)
    raidAllTab:SetPoint("TOPLEFT",  raidTabStrip, "TOPLEFT",  4,  -TAB_PAD)
    raidAllTab:SetPoint("TOPRIGHT", raidTabStrip, "TOPRIGHT", -4, -TAB_PAD)
    raidAllTab:SetText("All")
    stripButtonBorder(raidAllTab, true)
    raidAllTab:SetScript("OnClick", function() CCS.SetRaid("__all__") end)
    raidTabButtons["__all__"] = raidAllTab

    -- Text starts after the icon column, or near the edge when no raid in the
    -- list has an icon (WoW: Forever), so iconless tabs stay left aligned.
    local function raidTextLeft()
        for _, name in ipairs(CCS.GetRaidList()) do
            if RAID_ICONS[name] then return 5 + TAB_ICON + 4 end
        end
        return 8
    end
    local function anchorTabText(tab, left)
        local fs = tab:GetFontString()
        if not fs then return end
        fs:ClearAllPoints()
        fs:SetPoint("LEFT",  tab, "LEFT",  left, TAB_TEXT_Y)
        fs:SetPoint("RIGHT", tab, "RIGHT", -6, TAB_TEXT_Y)
        fs:SetJustifyH("LEFT"); fs:SetWordWrap(false); fs:SetNonSpaceWrap(false)
    end
    -- Width from the full text, measured on a free-standing fontstring: the
    -- tab's own label is clipped to the tab, so it under-reports long names.
    local measureFs = raidTabStrip:CreateFontString(nil, "BACKGROUND")
    measureFs:Hide()
    local function sizeRaidTabStrip()
        local maxW = 0
        for _, tab in pairs(raidTabButtons) do
            local fs = tab:GetFontString()
            local face, size, flags
            if fs then face, size, flags = fs:GetFont() end
            if face and size then
                measureFs:SetFont(face, size, flags or "")
                measureFs:SetText(fs:GetText() or "")
                maxW = math.max(maxW, measureFs:GetStringWidth())
            end
        end
        raidTabStrip:SetWidth(math.max(math.ceil(maxW) + raidTextLeft() + 6 + 4 + 4 + 4, CCS.SHOW_COUNTS and 150 or 0))
    end
    CCS._sizeRaidTabStrip = sizeRaidTabStrip

    -- Per-raid tabs are pooled and rebuilt from the CURRENT raid list, so a
    -- season switch repopulates them instead of showing the old season's raids.
    local _raidTabPool = {}
    local function rebuildRaidTabs()
        for k in pairs(raidTabButtons) do
            if k ~= "__all__" then raidTabButtons[k] = nil end
        end
        for _, t in ipairs(_raidTabPool) do t:Hide() end
        local list = CCS.GetRaidList()
        for i, raidName in ipairs(list) do
            local tab = _raidTabPool[i]
            if not tab then
                tab = CreateFrame("Button", nil, raidTabStrip, "UIPanelButtonTemplate")
                tab:SetHeight(TAB_H)
                stripButtonBorder(tab, true)
                _raidTabPool[i] = tab
            end
            tab:ClearAllPoints()
            tab:SetPoint("TOPLEFT",  raidTabStrip, "TOPLEFT",  4,  -i*(TAB_H+TAB_GAP) - TAB_PAD)
            tab:SetPoint("TOPRIGHT", raidTabStrip, "TOPRIGHT", -4, -i*(TAB_H+TAB_GAP) - TAB_PAD)
            local color = RAID_COLORS[raidName] or "|cffcccccc"
            tab:SetText(color .. raidName .. "|r")
            tab._ccsColor = color
            local raidIcon = RAID_ICONS[raidName]
            if raidIcon then
                local ic = tab._icon
                if not ic then
                    ic = tab:CreateTexture(nil, "ARTWORK")
                    ic:SetSize(TAB_ICON, TAB_ICON)
                    ic:SetPoint("LEFT", tab, "LEFT", 5, 0)
                    tab._icon = ic
                end
                ic:SetTexture(raidIcon)
                ic:SetTexCoord(0.07, 0.93, 0.07, 0.93)
                ic:Show()
            elseif tab._icon then
                tab._icon:Hide()
            end
            local rn = raidName
            tab:SetScript("OnClick", function() CCS.SetRaid(rn) end)
            tab:Show()
            raidTabButtons[raidName] = tab
        end
        local left = raidTextLeft()
        for _, tab in pairs(raidTabButtons) do anchorTabText(tab, left) end
        raidTabStrip:SetHeight(TAB_PAD + ((#list + 1) * (TAB_H + TAB_GAP)) - TAB_GAP + TAB_PAD)
        sizeRaidTabStrip()
    end
    rebuildRaidTabs()

    -- Re-measure on every show, and again a frame later once a freshly set
    -- font has its glyph metrics.
    raidTabStrip:SetScript("OnShow", function()
        sizeRaidTabStrip()
        C_Timer.After(0, sizeRaidTabStrip)
    end)

    local function refreshRaidTabs()
        local active = CCS.GetActiveRaid()
        for name, tab in pairs(raidTabButtons) do
            local isActive = name == active
            local bg = isActive and 0.15 or 0.07
            setButtonBg(tab, bg, bg, bg, isActive and 1 or 0.6)
            CCS.SetSelected(tab, isActive, true, colorRGB(tab._ccsColor))
            tab:SetAlpha(isActive and 1.0 or 0.75)
            if tab._icon then
                if tab._icon.SetDesaturation then
                    tab._icon:SetDesaturation(isActive and 0 or 0.4)
                else
                    tab._icon:SetDesaturated(not isActive)
                end
                tab._icon:SetAlpha(isActive and 1.0 or 0.85)
            end
        end
    end


    local function syncTabVisibility()
        local isMplus = CCS.MPLUS_ENABLED and CCS.GetModule() == "mplus"
        tabStrip:SetShown(isMplus)
        raidTabStrip:SetShown(not isMplus and #CCS.GetRaidList() > 1)
        -- Rebuild the tab buttons from the current season's list, then re-tint
        -- the active one. Rebuild first so a season switch repopulates them.
        if isMplus then
            rebuildDungeonTabs(); refreshTabs()
        else
            rebuildRaidTabs(); refreshRaidTabs()
        end
        refreshModuleBtns()
    end
    syncTabVisibility()

    -- Fixed divider under header bar (stays visible while scrolling)
    local headerDivider = panel:CreateTexture(nil, "OVERLAY", nil, 7)
    headerDivider:SetColorTexture(0.35, 0.35, 0.35, 1)
    CCS.KeepLine(panel, headerDivider, 1)
    headerDivider:SetPoint("TOPLEFT",  headerBar, "BOTTOMLEFT",  -EDGE, 0)
    headerDivider:SetPoint("TOPRIGHT", headerBar, "BOTTOMRIGHT",  EDGE, 0)

    -- Scroll frame
    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    if NEW then scroll:SetPoint("TOPLEFT", headerDivider, "BOTTOMLEFT", 0, 0)
    else        scroll:SetPoint("TOPLEFT", headerBar, "BOTTOMLEFT", -EDGE, -1) end
    scroll:SetPoint("BOTTOMRIGHT", panel,     "BOTTOMRIGHT", -6 + EDGE, 10)

    -- Brushed finish behind the list. It sits on the panel, under the window's
    -- fixed shading, and its pattern slides with the scroll so it moves with the rows.
    -- Fainter than the header's: the solid base hides the window's own brushed
    -- layer, and LIST_BRUSH is how much of the pattern shows (0 none, 1 full).
    local LIST_BRUSH = 0.4
    local listTop = 6 + TOP_BLOCK_H + HEADER_BAR_H + 1
    local listBase = panel:CreateTexture(nil, "BACKGROUND", nil, 2)
    listBase:SetPoint("TOPLEFT", 1, -listTop); listBase:SetPoint("BOTTOMRIGHT", -1, 1)
    listBase:SetColorTexture(0.1, 0.1, 0.1, 1)
    local listBg = CCS.AddTiled(panel, "brushed", 512, 3, -1, -1, -listTop, -1)
    listBg:SetAlpha(LIST_BRUSH)

    -- Blizzard's UIPanel thumb is fixed-size, so hide it and drive a custom
    -- track/thumb whose height reflects the visible/content ratio.
    if scroll.ScrollBar then
        scroll.ScrollBar:SetAlpha(0)
        scroll.ScrollBar:EnableMouse(false)
    end

    local MIN_THUMB = 24

    local sbTrack = CreateFrame("Frame", nil, panel)
    sbTrack:SetWidth(8)
    sbTrack:SetFrameLevel(scroll:GetFrameLevel() + 10)   -- above the rows and boss names it overlaps
    sbTrack:SetPoint("TOPRIGHT",    scroll, "TOPRIGHT",    0, 0)
    sbTrack:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 0, 0)
    local trackTex = sbTrack:CreateTexture(nil, "BACKGROUND")
    trackTex:SetAllPoints(); trackTex:SetColorTexture(1, 1, 1, 0.04)

    local sbThumb = CreateFrame("Frame", nil, sbTrack)
    sbThumb:SetWidth(8); sbThumb:EnableMouse(true)
    local thumbTex = sbThumb:CreateTexture(nil, "OVERLAY")
    thumbTex:SetAllPoints(); thumbTex:SetColorTexture(0.5, 0.5, 0.5, 0.7)

    local function placeThumb()
        local range  = scroll:GetVerticalScrollRange() or 0
        local trackH = sbTrack:GetHeight() or 0
        local thumbH = sbThumb:GetHeight() or MIN_THUMB
        if range <= 0 or trackH <= thumbH then
            sbThumb:ClearAllPoints(); sbThumb:SetPoint("TOP", sbTrack, "TOP", 0, 0); return
        end
        local frac = (scroll:GetVerticalScroll() or 0) / range
        frac = math.max(0, math.min(1, frac))
        sbThumb:ClearAllPoints()
        sbThumb:SetPoint("TOP", sbTrack, "TOP", 0, -(trackH - thumbH) * frac)
    end

    local function updateScrollBar()
        local trackH  = sbTrack:GetHeight() or 0
        local visible = scroll:GetHeight() or 0
        local range   = scroll:GetVerticalScrollRange() or 0
        local content = visible + range
        local cur     = scroll:GetVerticalScroll() or 0
        if cur > range then scroll:SetVerticalScroll(range) end   -- re-clamp after a grow
        if range <= 1 or content <= 0 or visible <= 0 then sbTrack:Hide(); return end
        sbTrack:Show()
        local ratio  = math.min(1, visible / content)
        local thumbH = math.max(MIN_THUMB, math.min(trackH, trackH * ratio))
        sbThumb:SetHeight(thumbH); placeThumb()
    end
    CCS._updateScrollBar = updateScrollBar

    -- Wheel glide: ease toward goal a little each frame. Runs only while moving.
    local GLIDE_SPEED = 14   -- higher settles faster
    local GLIDE_ROWS  = 3    -- rows per notch of the wheel
    local glide = CreateFrame("Frame", nil, scroll)
    glide:Hide()
    local pos, goal, lastSet = 0, 0, 0
    glide:SetScript("OnUpdate", function(self, dt)
        -- Something else moved the list (scrollbar, tab switch): let that win.
        if math.abs((scroll:GetVerticalScroll() or 0) - lastSet) > 0.01 then self:Hide(); return end
        local range = scroll:GetVerticalScrollRange() or 0
        goal = math.max(0, math.min(range, goal))
        pos = pos + (goal - pos) * (1 - math.exp(-GLIDE_SPEED * dt))
        -- Whole screen pixels only, so text and borders don't shimmer on the way.
        local _, screenH = GetPhysicalScreenSize()
        local px = 768 / (screenH * scroll:GetEffectiveScale())
        if math.abs(goal - pos) < px / 2 then pos = goal; self:Hide() end
        lastSet = math.min(range, math.floor(pos / px + 0.5) * px)
        scroll:SetVerticalScroll(lastSet)
    end)
    scroll:HookScript("OnHide", function() glide:Hide() end)   -- don't resume when the window reopens

    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local range = self:GetVerticalScrollRange() or 0
        if CCS.SMOOTH_SCROLL then
            local cur = self:GetVerticalScroll() or 0
            if not glide:IsShown() then pos, goal, lastSet = cur, cur, cur end
            -- Turning the wheel back reverses at once instead of finishing first.
            if (goal - pos) * delta > 0 then goal = pos end
            goal = math.max(0, math.min(range, goal - delta * ROW_HEIGHT * GLIDE_ROWS))
            glide:Show()
            return
        end
        local cur   = self:GetVerticalScroll() or 0
        self:SetVerticalScroll(math.max(0, math.min(range, cur - delta * ROW_HEIGHT * 2)))
        placeThumb()
    end)
    scroll:SetScript("OnVerticalScroll",      function(self)
        placeThumb()
        listBg.ScrollTo(self:GetVerticalScroll())
    end)
    scroll:SetScript("OnScrollRangeChanged",  function() updateScrollBar() end)
    scroll:HookScript("OnShow",               updateScrollBar)
    scroll:HookScript("OnSizeChanged",        updateScrollBar)

    sbThumb:RegisterForDrag("LeftButton")
    sbThumb:SetScript("OnMouseDown", function(self)
        self._startY = select(2, GetCursorPosition()) / scroll:GetEffectiveScale()
        glide:Hide()
        self._startScroll = scroll:GetVerticalScroll() or 0
        self:SetScript("OnUpdate", function(this)
            if not IsMouseButtonDown("LeftButton") then this:SetScript("OnUpdate", nil); return end
            local range  = scroll:GetVerticalScrollRange() or 0
            local trackH = sbTrack:GetHeight() or 0
            local thumbH = this:GetHeight() or MIN_THUMB
            local span   = trackH - thumbH
            if span <= 0 or range <= 0 then return end
            local y  = select(2, GetCursorPosition()) / scroll:GetEffectiveScale()
            local dy = this._startY - y
            scroll:SetVerticalScroll(math.max(0, math.min(range, this._startScroll + (dy / span) * range)))
            placeThumb()
        end)
    end)
    sbThumb:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)

    scrollChild = CreateFrame("Frame")
    scrollChild:SetWidth(1); scrollChild:SetHeight(1)
    scroll:SetScrollChild(scrollChild)

    -- Row hover: one strip across both cells, moved to whichever row is under the
    -- mouse. Polled because the cells' own controls would swallow OnEnter/OnLeave;
    -- the row search only runs when the mouse or the list has moved off a row.
    local rowHover = scrollChild:CreateTexture(nil, "BACKGROUND", nil, -6)
    rowHover:SetColorTexture(1, 1, 1, 0.05); rowHover:Hide()
    local rowMark = scrollChild:CreateTexture(nil, "BACKGROUND", nil, -5)
    rowMark:SetColorTexture(CCS.EDGE_HOVER, CCS.EDGE_HOVER, CCS.EDGE_HOVER, 1)
    CCS.KeepLine(scrollChild, rowMark, 2, true); rowMark:Hide()
    local hoverRow, lastX, lastY, lastScroll
    local function setHoverRow(r)
        if r == hoverRow then return end
        if hoverRow and hoverRow.setHover then hoverRow.setHover(false) end
        hoverRow = r
        if r and r.setHover then r.setHover(true) end
        rowHover:SetShown(r ~= nil); rowMark:SetShown(r ~= nil)
        if not r then return end
        rowHover:ClearAllPoints()
        rowHover:SetPoint("TOPLEFT", r.leftCell, "TOPLEFT"); rowHover:SetPoint("BOTTOMRIGHT", r.rightCell, "BOTTOMRIGHT")
        rowMark:ClearAllPoints()
        rowMark:SetPoint("TOPLEFT", r.leftCell, "TOPLEFT"); rowMark:SetPoint("BOTTOMLEFT", r.leftCell, "BOTTOMLEFT")
    end
    local function rowUnderMouse(r)
        return r.leftCell:IsShown() and (r.leftCell:IsMouseOver() or r.rightCell:IsMouseOver())
    end
    local function covered(f) return f and f:IsShown() and f:IsMouseOver() end
    scroll:HookScript("OnUpdate", function(self)
        -- Keep the row lit while its dropdown menu is open.
        if CCS_DropdownPopup and CCS_DropdownPopup:IsShown() then return end
        if CCSSoundPicker and CCSSoundPicker:IsShown() then return end
        if not self:IsMouseOver() or covered(helpDialog) or covered(disclaimer)
           or covered(confirmDialog) or covered(CCSProfilesWindow)
           or (settings and settings:IsShown()) then
            lastX = nil
            setHoverRow(nil); return
        end
        if hoverRow and rowUnderMouse(hoverRow) then return end
        local x, y = GetCursorPosition()
        local pos = self:GetVerticalScroll()
        if not hoverRow and x == lastX and y == lastY and pos == lastScroll then return end
        lastX, lastY, lastScroll = x, y, pos
        for _, r in ipairs(_pool.rows) do
            if rowUnderMouse(r) then setHoverRow(r); return end
        end
        setHoverRow(nil)
    end)
    scroll:HookScript("OnHide", function() setHoverRow(nil) end)

    -- Let the login handler kick off row prewarming before the window is ever
    -- shown, so the first open finds rows already pooled instead of building
    -- ~1000 frames synchronously. Safe to call repeatedly; StartPrewarm no-ops
    -- once the pool covers the current view.
    CCS._prewarmRows = function() StartPrewarm(scrollChild) end

    -- New look: right to left from the Settings button, skipping what is hidden,
    -- and the bulk controls inside the Settings panel.
    local function updateNewHeaders(totalWidth)
        local prev = settingsBtn
        if CCS.MPLUS_ENABLED then
            moduleBox:ClearAllPoints(); moduleBox:SetPoint("RIGHT", prev, "LEFT", -GAP, 0); prev = moduleBox
        end
        if not CCS.IsForever then
            seasonBox:ClearAllPoints(); seasonBox:SetPoint("RIGHT", prev, "LEFT", -GAP, 0); prev = seasonBox
        end
        searchBox:ClearAllPoints()
        searchBox:SetPoint("RIGHT", prev, "LEFT", -8, 0)
        searchBox:SetWidth(150)

        durationOverrideCB:ClearAllPoints()
        durationOverrideCB:SetPoint("LEFT", settings, "TOPLEFT", SET_X + LABEL_W, -104)
        durationOverrideLbl:ClearAllPoints()
        durationOverrideLbl:SetPoint("LEFT", durationOverrideCB, "RIGHT", 2, 0)
        durationOverrideCB:SetChecked(CCS.GetCustomTimerOverride())
        warnBox:ClearAllPoints(); warnBox:SetPoint("LEFT", settings, "TOPLEFT", SET_X, -142)
        cdBox:ClearAllPoints();   cdBox:SetPoint("LEFT",   settings, "TOPLEFT", SET_X, -170)

        local isMplus = CCS.GetModule() == "mplus"
        banner.Layout(math.floor((totalWidth or 0) * LEFT_PANEL_FRACTION), isMplus)
        local text = "|cffd9d9d9" .. (isMplus and "All dungeons" or "All raids") .. "|r"
        -- Every instance in the list, in order, for the banner art: its journal ID,
        -- or the raid's name when it has art of its own (WoW: Forever).
        local instanceIDs, seen = {}, {}
        for _, entry in ipairs(CCS_Spells) do
            local id = entry.journalInstanceID or (CCS.RAID_ART[entry.raid or ""] and entry.raid)
            if id and not seen[id] then seen[id] = true; instanceIDs[#instanceIDs + 1] = id end
        end
        if isMplus then
            for _, d in ipairs(CCS.MplusDungeons) do
                if d.key == CCS.GetActiveDungeon() then
                    text = (d.color or "") .. d.label .. "|r"
                    instanceIDs = { instanceIDs[1] }
                end
            end
        else
            local list = CCS.GetRaidList()
            local raid = CCS.GetActiveRaid()
            if #list == 1 then raid = list[1] end
            if raid ~= "__all__" then
                text = (RAID_COLORS[raid] or "|cffcccccc") .. raid .. "|r"
                instanceIDs = { instanceIDs[1] }
            end
        end
        banner.SetInstance(text, instanceIDs)
    end

    local function updateHeaders(totalWidth)
        if NEW then updateNewHeaders(totalWidth); return end
        warnBox:ClearAllPoints()
        warnBox:SetPoint("TOPLEFT", headerBar, "TOPLEFT", PAD, -38)

        cdBox:ClearAllPoints()
        -- lined up with the countdown column below
        cdBox:SetPoint("TOPLEFT", headerBar, "TOPLEFT",
            math.floor((totalWidth or 0) * LEFT_PANEL_FRACTION) - EDGE + RIGHT_CELL_PAD, -38)

        durationOverrideLbl:ClearAllPoints()
        durationOverrideLbl:SetPoint("RIGHT", headerBar, "TOPRIGHT", -PAD, -20)
        durationOverrideCB:ClearAllPoints()
        durationOverrideCB:SetPoint("RIGHT", durationOverrideLbl, "LEFT", 0, 0)
        durationOverrideCB:SetChecked(CCS.GetCustomTimerOverride())

        if CCS._searchBox then
            CCS._searchBox:ClearAllPoints()
            CCS._searchBox:SetPoint("TOPLEFT", headerBar, "TOPLEFT", PAD + 5, -10)
            CCS._searchBox:SetWidth(195)
        end
    end

    local _leftW = nil  -- set on first build, stable thereafter

    fullRebuild = function()
        if not built or not _leftW then return end
        local w = scroll:GetWidth()
        moduleBox:SetShown(CCS.MPLUS_ENABLED)
        rebindAll(scrollChild, w, _leftW, CCS.GetModule() == "mplus")
        updateHeaders(w)
        syncTabVisibility()
        updateScrollBar()
        if CCS._refreshBulkUnderlines then CCS._refreshBulkUnderlines() end
        if CCS._refreshCounts then CCS._refreshCounts() end
    end

    -- Profile change: full rebuild so per-profile show-non-default and
    -- opt-in visibility both take effect immediately.
    local _prevOnProfileChange = CCS._onProfileChange
    CCS._onProfileChange = function()
        if _prevOnProfileChange then _prevOnProfileChange() end
        if built then
            fullRebuild()
            if CCS._refreshBulkUnderlines then CCS._refreshBulkUnderlines() end
            if CCS._syncSettingsBox then CCS._syncSettingsBox() end
            if CCS._applyWindowScale then CCS._applyWindowScale(CCS.GetScale()) end
            if CCS._applyProfilesScale then CCS._applyProfilesScale(CCS.GetScale()) end
            if CCS._applyFont then CCS._applyFont() end
        end
    end

    CCS._fullRebuild = function() fullRebuild() end

    -- The window or the game changed scale: put everything back on whole pixels.
    -- A hidden window does it when it opens.
    CCS._afterScale = function()
        if not (NEW and built and panel:IsShown()) then return end
        if CCS._snapWindow then CCS._snapWindow() end
        fullRebuild()
        local pos = scroll:GetVerticalScroll() or 0
        if pos > 0 then scroll:SetVerticalScroll(CCS.Px(scroll, pos)) end
    end

    local function refreshBulkUnderlines()
        local ws = CCS.GetBulkWarnState()
        CCS.SetSelected(enableWarnBtn,  ws == "all_on",  false, unpack(CCS.ACCENT))
        CCS.SetSelected(disableWarnBtn, ws == "all_off", false, unpack(CCS.ACCENT))
        local cs = CCS.GetBulkCDState()
        CCS.SetSelected(enableCDBtn,  cs == "all_on",  false, unpack(CCS.ACCENT))
        CCS.SetSelected(disableCDBtn, cs == "all_off", false, unpack(CCS.ACCENT))
    end
    CCS._refreshBulkUnderlines = refreshBulkUnderlines

    -- "x of y on" on the banner, and with SHOW_COUNTS the boss headers and side tabs.
    if NEW then
        CCS._refreshCounts = function()
            local isMplus = CCS.GetModule() == "mplus"
            banner.SetCount(CCS.CountEntries(CCS_Spells, isMplus))
            if not CCS.SHOW_COUNTS then return end
            for _, hdr in ipairs(_pool.headers) do
                if hdr:IsShown() then CCS.UpdateBossCount(hdr, isMplus) end
            end
            local allOn, allTotal = 0, 0
            local function setTab(tab, left, active, on, total)
                if not tab then return end
                local r, g, b = 0.72, 0.72, 0.72
                if tab._ccsColor then r, g, b = colorRGB(tab._ccsColor) end
                CCS.SetTabCount(tab, left, on, total, r, g, b, active)
            end
            if isMplus then
                local left, active = 5 + TAB_ICON + 4, CCS.GetActiveDungeon()
                for _, d in ipairs(CCS.MplusDungeons) do
                    local on, total = CCS.CountEntries(d.data(), true)
                    allOn, allTotal = allOn + on, allTotal + total
                    setTab(tabButtons[d.key], left, d.key == active, on, total)
                end
                setTab(allTab, left, active == "__all__", allOn, allTotal)
            else
                local left, active = raidTextLeft(), CCS.GetActiveRaid()
                for _, raid in ipairs(CCS.GetRaidList()) do
                    local on, total = CCS.CountEntries(CCS_Spells_Raid, false, raid)
                    allOn, allTotal = allOn + on, allTotal + total
                    setTab(raidTabButtons[raid], left, raid == active, on, total)
                end
                setTab(raidAllTab, left, active == "__all__", allOn, allTotal)
            end
        end
        local function setAll(on)
            withCombatGuard(function()
                CCS.SetAllWarn(on); CCS.SetAllCD(on)
                fullRebuild()
                CCS.RefreshSounds()
            end)
        end
        allOnBtn:SetScript("OnClick",  function() setAll(true)  end)
        allOffBtn:SetScript("OnClick", function() setAll(false) end)
    end

    enableWarnBtn:SetScript("OnClick", function()
        withCombatGuard(function()
            CCS.SetAllWarn(true)
            fullRebuild()
            CCS.RefreshSounds()
            refreshBulkUnderlines()
        end)
    end)
    disableWarnBtn:SetScript("OnClick", function()
        withCombatGuard(function()
            CCS.SetAllWarn(false)
            fullRebuild()
            CCS.RefreshSounds()
            refreshBulkUnderlines()
        end)
    end)
    enableCDBtn:SetScript("OnClick", function()
        withCombatGuard(function()
            CCS.SetAllCD(true)
            fullRebuild()
            CCS.RefreshSounds()
            refreshBulkUnderlines()
        end)
    end)
    disableCDBtn:SetScript("OnClick", function()
        withCombatGuard(function()
            CCS.SetAllCD(false)
            fullRebuild()
            CCS.RefreshSounds()
            refreshBulkUnderlines()
        end)
    end)

    -- Global Manual mode (advanced) checkbox
    durationOverrideCB:SetScript("OnClick", function(self)
        withCombatGuard(function()
            CCS.SetCustomTimerOverride(self:GetChecked())
            CCS.RefreshSounds()
            fullRebuild()
        end)
    end)

    yesBtn:SetScript("OnClick", function()
        confirmDialog:Hide()
        withCombatGuard(function()
            CCS.ResetProfile()
            fullRebuild()
        end)
    end)

    panel:SetScript("OnShow", function()
        if CCS._snapWindow then CCS._snapWindow() end
        if CCS.FitTickboxes then CCS.FitTickboxes() end
        -- Invalidate caches so newly installed LSM sounds show up.
        cachedSoundItems = nil
        wipe(_warnItemsCache)

        -- Clear any stale search filter.
        searchQuery = ""
        if searchBox then searchBox:SetText("") end

        if not built then
            built = true
            local w = scroll:GetWidth()
            scrollChild:SetWidth(w)
            _leftW = math.floor(w * LEFT_PANEL_FRACTION)

            -- rebindAll creates only the rows it actually shows.
            rebindAll(scrollChild, w, _leftW, CCS.GetModule() == "mplus")
            updateHeaders(w)
            updateScrollBar()
            if CCS._refreshBulkUnderlines then CCS._refreshBulkUnderlines() end
            if CCS._refreshCounts then CCS._refreshCounts() end

            -- Cache the chosen font path first, then start prewarm, so rows
            -- created in the background pick it up. applyFont fonts what exists.
            StartPrewarm(scrollChild)
            -- match any saved font choice on first open; only keep retrying if
            -- a glyph wasn't cached yet.
            if not applyFont() then scheduleFontReapply() end
        else
            -- Already built; re-apply module then resync.
            if CCS.ApplyModule then CCS.ApplyModule() end
            fullRebuild()
        end
        if CCS._syncSettingsBox then CCS._syncSettingsBox() end
        maybeShowDisclaimer()
    end)

    return panel
end

------------------------------------------------------------
-- Minimap Button
------------------------------------------------------------

local toggleStandalone

local function CreateMinimapButton()
    local DBIcon = LibStub and LibStub("LibDBIcon-1.0", true)
    if not DBIcon then return end

    local LDB = LibStub("LibDataBroker-1.1", true)
    if not LDB then return end

    -- Spaceless key — button-manager addons sometimes miss names with spaces.
    local LDB_KEY = "CustomCountdownSounds"

    local dataObject = LDB:NewDataObject(LDB_KEY, {
        type  = "launcher",
        label = CATEGORY_NAME,
        icon  = "Interface\\AddOns\\" .. addonName .. "\\icon.tga",
        OnClick = function(_, btn)
            if InCombatLockdown() then
                print("|cffffff00CCS:|r Cannot open settings during combat.")
                return
            end
            if btn == "RightButton" and IsShiftKeyDown() then
                local char = CCS.GetChar()
                char.minimap.hide = true
                DBIcon:Hide(LDB_KEY)
                print("|cffffff00CCS:|r Minimap button hidden. Use |cffffffff/ccs minimap|r to restore.")
                return
            end
            toggleStandalone()
        end,
        OnTooltipShow = function(tt)
            tt:AddLine(CATEGORY_NAME, 1, 1, 1)
            tt:AddLine("Click to open settings.", 0.8, 0.8, 0.8)
            tt:AddLine("Drag to reposition.", 0.8, 0.8, 0.8)
            tt:AddLine("Shift+Right-click to hide.", 0.8, 0.8, 0.8)
        end,
    })

    local minimapDB = CCS.GetChar().minimap
    if not DBIcon:IsRegistered(LDB_KEY) then
        local f = CreateFrame("Frame")
        f:RegisterEvent("PLAYER_LOGIN")
        f:SetScript("OnEvent", function(self)
            DBIcon:Register(LDB_KEY, dataObject, minimapDB)
            self:UnregisterEvent("PLAYER_LOGIN")
        end)
    end
end

------------------------------------------------------------
-- Register, slash, init
------------------------------------------------------------

local function CreateStubPanel()
    local panel = CreateFrame("Frame", nil, UIParent)
    panel.name  = CATEGORY_NAME

    local title = makeFontString(panel, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
    title:SetText(CATEGORY_NAME)

    local desc = makeFontString(panel, "ARTWORK", "GameFontHighlight")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
    desc:SetWidth(500); desc:SetJustifyH("LEFT"); desc:SetWordWrap(true)
    desc:SetText(
        "Custom Countdown Sounds lets you configure sounds that play automatically when private auras " ..
        "land on you during " .. (CCS.IsForever and "" or "Heroic and Mythic ") .. "raid encounters. Each ability can have an independent " ..
        "warning sound (plays on aura apply) and a countdown sound (plays at a set interval before " ..
        "the ability fires). Sounds can be customised per-ability and saved into profiles."
    )

    local slashTitle = makeFontString(panel, "ARTWORK", "GameFontNormal")
    slashTitle:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -20)
    slashTitle:SetText("Slash Commands")

    local prev = slashTitle
    for _, entry in ipairs({
        { cmd="/ccs",          desc="Open the options window."         },
        { cmd="/ccs reset",    desc="Reset window position and size."  },
        { cmd="/ccs sounds",   desc="Debug registered sounds."         },
        { cmd="/ccs minimap",  desc="Toggle the minimap button."       },
    }) do
        local line = makeFontString(panel, "ARTWORK", "GameFontHighlight")
        line:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, prev == slashTitle and -8 or -4)
        line:SetJustifyH("LEFT")
        line:SetText("|cffffffff" .. entry.cmd .. "|r  —  " .. entry.desc)
        prev = line
    end

    local btn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    btn:SetSize(120, 24); btn:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -20)
    btn:SetText("Open Options")
    btn:SetScript("OnClick", function() toggleStandalone() end)

    -- Global sound throttle: how often the same aura sound may replay.
    local thrTitle = makeFontString(panel, "ARTWORK", "GameFontNormal")
    thrTitle:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", 0, -24)
    thrTitle:SetText("Sound Throttle")

    local thrDesc = makeFontString(panel, "ARTWORK", "GameFontHighlightSmall")
    thrDesc:SetPoint("TOPLEFT", thrTitle, "BOTTOMLEFT", 0, -6)
    thrDesc:SetWidth(500); thrDesc:SetJustifyH("LEFT"); thrDesc:SetWordWrap(true)
    thrDesc:SetText("Minimum seconds before the same aura's sound is allowed to play again. "
        .. "0 means no limit. Raise it if a repeating debuff spams its sound.")

    local thrSlider = makeMiniSlider(panel, {
        width = 240, height = 18, min = 0, max = 5, step = 0.5, thumbW = 46,
        get    = function() return CCS.GetThrottle() end,
        format = function(v) return (v <= 0) and "Off" or ("%.1fs"):format(v) end,
        -- Re-registering every drag frame is heavy, so only apply on release.
        onChange = function(v, done) if done then CCS.SetThrottle(v) end end,
    })
    thrSlider:SetPoint("TOPLEFT", thrDesc, "BOTTOMLEFT", 0, -10)

    -- Reflect the saved value whenever this options page is opened.
    panel:HookScript("OnShow", function() thrSlider:SyncValue() end)

    return panel
end

local function CreateStandaloneWindow()
    local MIN_H = 300
    local MAX_H = 1200

    local win = CreateFrame("Frame", "CCSStandaloneWindow", UIParent, "BackdropTemplate")
    win:SetSize(780, 600); win:SetPoint("CENTER")
    win:SetFrameStrata("HIGH"); win:SetFrameLevel(10); win:SetMovable(true); win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local left = self:GetLeft()
        local top  = self:GetTop()
        self:ClearAllPoints()
        self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
        CCS._snapWindow()
    end)
    -- Hard square edges (matches the profiles window): a 1px WHITE8X8 border on
    -- the backdrop's own fill, so corners stay crisp with no bg protrusion.
    CCS.SetBox(win, {
        bgFile   = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1,
    }, true)

    -- Top-left corner and height on whole screen pixels, so moving or resizing the
    -- window never changes how the things inside it are drawn.
    local function snapWindow(height)
        height = height or win:GetHeight()
        local left, top = win:GetLeft(), win:GetTop()
        if left and top and CCS.CRISP_EDGES then
            win:ClearAllPoints()
            local px = CCS.Px(win, 0)   -- one screen pixel; left can be negative, so round here
            win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT",
                math.floor(left / px + 0.5) * px, math.floor(top / px + 0.5) * px)
        end
        win:SetHeight(CCS.Px(win, height))
    end
    CCS._snapWindow = snapWindow
    win:SetBackdropColor(0.1, 0.1, 0.1, 0.98)
    win:SetBackdropBorderColor(0.015, 0.015, 0.015, 1)
    -- Flat areas: faint brushed finish, a touch lighter under the title block
    -- and fading darker toward the bottom. Inset 1px to keep the outline clear.
    CCS.AddTiled(win, "brushed", 512, 1, -1, -1, -1, -1)
    local shadeTop = win:CreateTexture(nil, "BACKGROUND", nil, 4)
    shadeTop:SetPoint("TOPLEFT", 1, -(6 + TOP_BLOCK_H)); shadeTop:SetPoint("TOPRIGHT", -1, -(6 + TOP_BLOCK_H))
    shadeTop:SetHeight(150)
    CCS.SetFade(shadeTop, 1, 1, 1, 0, 0.045)
    local shadeBottom = win:CreateTexture(nil, "BACKGROUND", nil, 4)
    shadeBottom:SetPoint("BOTTOMLEFT", 1, 1); shadeBottom:SetPoint("BOTTOMRIGHT", -1, 1)
    shadeBottom:SetHeight(225)
    CCS.SetFade(shadeBottom, 0, 0, 0, 0.42, 0)
    CCS.AddShadow(win)
    win:Hide()
    tinsert(UISpecialFrames, "CCSStandaloneWindow")

    local closeBtn = CreateFrame("Button", nil, win)
    closeBtn:SetSize(30, 30)
    closeBtn:SetPoint("TOPRIGHT", win, "TOPRIGHT", -4, -4)
    closeBtn:SetScript("OnClick", function() win:Hide() end)
    -- Plain X, no background circle. Sized up (~2x) from the template default.
    local cbX = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    do
        local _, sz, flags = cbX:GetFont()
        cbX:SetFont(FONT_REGULAR, (sz or 16) * 1.7, flags)
    end
    cbX:SetPoint("CENTER")
    cbX:SetText("|cffb0b0b0\195\151|r")  -- multiplication sign, reads as a clean X
    closeBtn:SetScript("OnEnter", function() cbX:SetText("|cffffffff\195\151|r") end)
    closeBtn:SetScript("OnLeave", function() cbX:SetText("|cffb0b0b0\195\151|r") end)

    -- Resize handle
    local handle = CreateFrame("Frame", nil, win)
    handle:SetHeight(8)
    handle:SetWidth(100)
    handle:SetPoint("BOTTOM", win, "BOTTOM", 0, 2)
    handle:EnableMouse(true)

    local handleTex = handle:CreateTexture(nil, "BACKGROUND")
    handleTex:SetAllPoints()
    handleTex:SetColorTexture(0.5, 0.5, 0.5, 0.3)

    local grip = makeFontString(handle, "OVERLAY", "GameFontNormalSmall")
    grip:SetPoint("CENTER")
    grip:SetText("|cff666666· · · · ·|r")

    handle:SetScript("OnEnter", function() handleTex:SetColorTexture(0.8, 0.8, 0.8, 0.4) end)
    handle:SetScript("OnLeave", function() handleTex:SetColorTexture(0.5, 0.5, 0.5, 0.3) end)

    handle:SetScript("OnMouseDown", function(self, btn)
        if btn ~= "LeftButton" then return end
        -- Re-anchor by TOPLEFT so height changes grow downward, keeping the
        -- top edge fixed. Work in the window's own scale throughout.
        local eff  = win:GetEffectiveScale()
        local left = win:GetLeft()
        local top  = win:GetTop()
        win:ClearAllPoints()
        win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
        snapWindow()
        handle:SetScript("OnUpdate", function()
            -- Cursor pixels -> window scale (not UIParent scale).
            local curY = select(2, GetCursorPosition()) / eff
            local newH = math.max(MIN_H, math.min(MAX_H, win:GetTop() - curY))
            win:SetHeight(CCS.Px(win, newH))
        end)
    end)
    handle:SetScript("OnMouseUp", function()
        handle:SetScript("OnUpdate", nil)
    end)

    -- Apply scale while keeping the window's top-left screen position fixed.
    local function applyScaleKeepTopLeft(v)
        local left, top = win:GetLeft(), win:GetTop()
        if not (left and top) then win:SetScale(v); return end
        -- Absolute screen position of the top-left corner (in pixels).
        local sx = left * win:GetEffectiveScale()
        local sy = top  * win:GetEffectiveScale()
        win:SetScale(v)
        -- Re-anchor so that same screen pixel maps to the new top-left.
        local newEff = win:GetEffectiveScale()
        win:ClearAllPoints()
        win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", sx / newEff, sy / newEff)
        if CCS._afterScale then CCS._afterScale() end
        if CCS.FitTickboxes then CCS.FitTickboxes() end
    end

    win:SetScale(CCS.GetScale and CCS.GetScale() or 1.0)
    CCS._applyWindowScale = applyScaleKeepTopLeft

    return BuildCCSOptions(win, true)
end

local standaloneWindow

-- Built lazily on first open, so login pays nothing. After the first build,
-- prewarm the row pool on idle so later scrolling stays smooth.
local function ensureStandaloneWindow()
    if not standaloneWindow then
        standaloneWindow = CreateStandaloneWindow()
        C_Timer.After(0.5, function()
            if CCS._prewarmRows then CCS._prewarmRows() end
        end)
    end
    return standaloneWindow
end

toggleStandalone = function()
    if InCombatLockdown() then
        print("|cffffff00CCS:|r Cannot open settings during combat.")
        return
    end
    local win = ensureStandaloneWindow()
    if not win then return end
    win:SetShown(not win:IsShown())
end

SLASH_CCS1 = "/ccs"
SlashCmdList["CCS"] = function(msg)
    local arg = msg and msg:match("^%s*(%S+)") or ""
    arg = arg:lower()

    if arg == "ejid" then
        if not EncounterJournal or not EncounterJournal:IsShown() then
            print("|cffffff00CCS:|r Open the Encounter Journal on a boss first, then run this.")
            return
        end
        local iid = EncounterJournal.instanceID
        local eid = EncounterJournal.encounterID
        print("|cffffff00CCS:|r journalInstanceID = " .. tostring(iid)
            .. ", journalEncounterID = " .. tostring(eid))
        return
    end

    if arg == "test" then
        -- Test mode: load module data in difficulties that normally don't
        -- register, so sounds can be checked on the PTR outside real content.
        -- Raid loads in Normal too (Heroic sound set); dungeons load in any
        -- party instance including follower, as Mythic. Session-only.
        CCS._testMode = not CCS._testMode
        if CCS._testMode then
            print("|cffffff00CCS:|r Test mode |cff00ff00enabled|r. Raid loads in Normal/Heroic/Mythic/Flex; dungeons load in Normal/Heroic/Mythic/M+/follower.")
        else
            print("|cffffff00CCS:|r Test mode |cffff5555disabled|r.")
        end
        CCS.RefreshAll()
        return
    end

    if arg == "minimap" then
        local char = CCS.GetChar()
        char.minimap.hide = not char.minimap.hide
        local DBIcon = LibStub and LibStub("LibDBIcon-1.0", true)
        if DBIcon then
            if char.minimap.hide then
                DBIcon:Hide("CustomCountdownSounds")
            else
                DBIcon:Show("CustomCountdownSounds")
            end
        end
        print("|cffffff00CCS:|r Minimap button " .. (char.minimap.hide
            and "hidden. Use |cffffffff/ccs minimap|r to restore."
            or  "shown."))
        return
    end

    if arg == "debug"       then CCS.DebugProfile(); return end
    if arg == "sounds"      then CCS.DebugSounds();  return end
    if arg == "debugsounds" then CCS.DebugSounds();  return end

    if arg == "mplus" then
        CCS.MPLUS_ENABLED = not CCS.MPLUS_ENABLED
        if not CCS.MPLUS_ENABLED and CCS.GetModule() == "mplus" then
            CCS.SetModule("raid")
        end
        if CCS.ApplyModule then CCS.ApplyModule() end
        print("|cffffff00CCS:|r Mythic+ module " .. (CCS.MPLUS_ENABLED and "|cff00ff00enabled|r." or "|cffff5555disabled|r."))
        if CCS._fullRebuild then CCS._fullRebuild() end
        return
    end

    if arg == "module" then
        local module = msg:match("^%s*%S+%s+(%S+)")
        if module then
            CCS.SetModule(module:lower())
        else
            print("|cffffff00CCS:|r Active module: |cffffffff" .. CCS.GetModule() ..
                  "|r. Use '/ccs module raid' or '/ccs module mplus'.")
        end
        return
    end

    if arg == "testh" or arg == "testm" then
        local difficulty = arg == "testh" and "H" or "M"
        local targetSpellID = tonumber(msg:match("^%s*%S+%s+(%S+)"))
        if not targetSpellID then
            print("|cffffff00CCS:|r Usage: /ccs testH [spellID] or /ccs testM [spellID]")
            return
        end
        local matchedAbility = nil
        for _, entry in ipairs(CCS_Spells) do
            if entry.abilities then
                for _, ability in ipairs(entry.abilities) do
                    local pid = ability.privateID
                    local ids = getPrivateIDLines(pid)
                    local match = false
                    for _, line in ipairs(ids) do
                        if line.id == targetSpellID then match = true; break end
                    end
                    if match then
                        matchedAbility = ability
                        break
                    end
                end
            end
            if matchedAbility then break end
        end
        if not matchedAbility then
            print("|cffffff00CCS:|r No ability found with spellID " .. targetSpellID)
            return
        end
        print("|cffffff00CCS:|r Test — |cffffffff" .. matchedAbility.label .. "|r (" .. difficulty .. ")")
        testAbility(matchedAbility, difficulty)
        return
    end

    if arg == "triggerdebug" then
        CCS._auraSoundLog = not CCS._auraSoundLog
        print("|cffffff00CCS:|r aura sound logging "
            .. (CCS._auraSoundLog and "|cff00ff00on|r." or "|cffff5555off|r."))
        if Enum and Enum.UnitAuraSoundTrigger then
            for k, v in pairs(Enum.UnitAuraSoundTrigger) do
                print(("   Enum.UnitAuraSoundTrigger.%s = %s"):format(k, tostring(v)))
            end
        else
            print("   |cffff5555Enum.UnitAuraSoundTrigger is missing.|r")
        end
        if CCS.CountHandles then
            local keys, ids = CCS.CountHandles()
            print(("   tracking %d abilities / %d sound registrations"):format(keys, ids))
        end
        if CCS._auraSoundLog then CCS.RefreshSounds() end
        return
    end

    if arg == "reset" then
        -- scale back to 100%
        CCS.SetScale(1.0)
        if CCS._applyWindowScale then CCS._applyWindowScale(1.0) end
        if CCS._syncSettingsBox then CCS._syncSettingsBox() end
        if standaloneWindow then
            standaloneWindow:ClearAllPoints()
            standaloneWindow:SetPoint("CENTER")
            standaloneWindow:SetSize(780, 600)
            CCS._snapWindow()
        end
        -- reset the profile window position and scale too
        if CCS.ResetProfilesPosition then CCS.ResetProfilesPosition() end
        print("|cffffff00CCS:|r Window position, size and scale reset.")
        return
    end

    toggleStandalone()
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("ADDON_LOADED")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= addonName then return end
        -- register the options category early so it shows in the list
        Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(CreateStubPanel(), CATEGORY_NAME))
        CreateMinimapButton()
        self:UnregisterEvent("ADDON_LOADED")
        return
    end

    if event == "PLAYER_LOGIN" then
        -- Window build is deferred to first open (see toggleStandalone /
        -- ensureStandaloneWindow), so it never costs anything at login. Nothing
        -- to do here now; kept registered only in case future login work is
        -- needed.
        self:UnregisterEvent("PLAYER_LOGIN")
        return
    end
end)