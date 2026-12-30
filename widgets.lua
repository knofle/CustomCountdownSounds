-- widgets.lua
-- custom dropdown (popup + button). loaded before ui.lua, exports CCS.CreateDropdown.

-- play a sound by its value key
local function previewSound(value)
    if not value or value == "__default__" then return end
    local path = CCS.ResolvePath and CCS.ResolvePath(value)
    if path then PlaySoundFile(path, CCS.GetChannel()) end
end

------------------------------------------------------------
-- Textured look (shared with ui.lua)
------------------------------------------------------------

-- WoW rounds every texture to the pixel grid by itself, on by default. Ours are already
-- placed on whole pixels (CCS.CRISP_EDGES in newlook.lua), and rounding them twice makes
-- borders uneven. Some UI addons turn it off for the whole game, which hides the problem.
function CCS.Unsnap(tex)
    if CCS.CRISP_EDGES and tex and tex.SetSnapToPixelGrid then
        tex:SetSnapToPixelGrid(false)
        tex:SetTexelSnappingBias(0)
    end
end

-- Use this instead of frame:CreateTexture for everything in our windows.
function CCS.NewTexture(frame, ...)
    local tex = frame:CreateTexture(...)
    CCS.Unsnap(tex)
    return tex
end

-- Vertical fade of one colour, from alpha aBottom to alpha aTop.
function CCS.SetFade(tex, r, g, b, aBottom, aTop)
    tex:SetColorTexture(1, 1, 1, 1)   -- gradient supplies the real colour/alpha
    if tex.SetGradient and CreateColor then
        tex:SetGradient("VERTICAL", CreateColor(r, g, b, aBottom), CreateColor(r, g, b, aTop))
    else
        tex:SetGradientAlpha("VERTICAL", r, g, b, aBottom, r, g, b, aTop)
    end
end

-- Repeating texture from media\\, behind the frame's content. size = UI units one
-- tile covers. l/r/t/b push the edges outward past the frame (negative = inset).
function CCS.AddTiled(frame, file, size, subLevel, l, r, t, b)
    l, r, t, b = l or 0, r or 0, t or 0, b or 0
    local tex = CCS.NewTexture(frame, nil, "BACKGROUND", nil, subLevel or 0)
    tex:SetPoint("TOPLEFT",     frame, "TOPLEFT",     -l,  t)
    tex:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT",  r, -b)
    tex:SetTexture(CCS.MEDIA_DIR .. file, "REPEAT", "REPEAT")
    local texW, texH, shift = 0, 0, 0
    local function apply()
        if texW > 0 and texH > 0 then
            tex:SetTexCoord(0, texW / size, shift, shift + texH / size)
        end
    end
    local function fit(_, w, h)
        texW, texH = (w or 0) + l + r, (h or 0) + t + b
        apply()
    end
    frame:HookScript("OnSizeChanged", fit)
    fit(nil, frame:GetWidth(), frame:GetHeight())
    -- Slide the pattern up by y UI units, to follow a scrolling list.
    function tex.ScrollTo(y)
        shift = ((y or 0) % size) / size
        apply()
    end
    return tex
end

-- Carbon fiber panel: weave, light from above, shade below, thin top highlight.
function CCS.AddCarbon(frame, l, r, t, b)
    local tex = CCS.AddTiled(frame, "carbon", 64, 0, l, r, t, b)
    local hi = CCS.NewTexture(frame, nil, "BACKGROUND", nil, 1)
    hi:SetPoint("TOPLEFT", tex, "TOPLEFT"); hi:SetPoint("BOTTOMRIGHT", tex, "RIGHT")
    CCS.SetFade(hi, 1, 1, 1, 0, 0.05)
    local lo = CCS.NewTexture(frame, nil, "BACKGROUND", nil, 1)
    lo:SetPoint("TOPLEFT", tex, "LEFT"); lo:SetPoint("BOTTOMRIGHT", tex, "BOTTOMRIGHT")
    CCS.SetFade(lo, 0, 0, 0, 0.30, 0)
    local line = CCS.NewTexture(frame, nil, "BACKGROUND", nil, 2)
    line:SetPoint("TOPLEFT", tex, "TOPLEFT"); line:SetPoint("TOPRIGHT", tex, "TOPRIGHT")
    line:SetHeight(1); line:SetColorTexture(1, 1, 1, 0.04)
    return tex
end

-- Smooth gunmetal for the buttons that sit on carbon (CCS.STEEL_BUTTONS in newlook.lua).
-- Not for ones on a brushed background. Call it after the button got its border.
local steelCount = 0
function CCS.AddSteel(btn)
    if not CCS.STEEL_BUTTONS then return end
    local tex = CCS.AddTiled(btn, "gunmetal", 128, 1)
    CCS.KeepInside(btn, tex)
    -- Every button gets its own piece of the sheet, so neighbors don't look copied.
    steelCount = steelCount + 1
    tex.ScrollTo(steelCount * 37)
    btn._ccsRest = 0.34   -- lighter border, to show against the metal
    CCS.SetEdgeColor(btn, btn._ccsRest)
end

-- Soft sheen over a button's flat background.
function CCS.AddSheen(frame, alpha, inset)
    inset = inset or 0
    local s = CCS.NewTexture(frame, nil, "BACKGROUND", nil, 2)
    s:SetPoint("TOPLEFT", inset, -inset); s:SetPoint("BOTTOMRIGHT", -inset, inset)
    CCS.SetFade(s, 1, 1, 1, 0, alpha)
    CCS.KeepInside(frame, s)
end

-- Shared control look: every button, dropdown and tickbox uses these greys.
CCS.EDGE_REST  = 0.27   -- resting 1px border
CCS.EDGE_HOVER = 0.58   -- border under the mouse
CCS.EDGE_DIM   = 0.18   -- disabled / locked
CCS.HOVER_WASH = 0.07   -- white wash under the mouse
CCS.ACCENT     = { 0.84, 0.66, 0.10 }   -- gold, for selected buttons

-- Borders in whole screen pixels (CCS.CRISP_EDGES in newlook.lua). One UI unit is rarely
-- a whole number of pixels, so a 1-unit border comes out 1px on some sides and 2px on
-- others. Here the border is whole pixels, fills end exactly at its inner side, and
-- controls get a whole-pixel size, so all of them look the same.
local bordered = {}

local function pinInside(f, tex, left, top, right, bottom)
    tex:ClearAllPoints()
    tex:SetPoint("TOPLEFT", f, "TOPLEFT", left, top)
    tex:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", right, bottom)
end

local function wholeSize(f, ppu)
    if f:GetNumPoints() > 1 then return end   -- stretched between anchors
    local w, h = f:GetWidth(), f:GetHeight()
    if w <= 0 or h <= 0 then return end
    -- Round from the size it was given, not from an earlier rounding.
    if not (f._ccsSetW and math.abs(w - f._ccsSetW) < 0.01) then f._ccsUnitW = w end
    if not (f._ccsSetH and math.abs(h - f._ccsSetH) < 0.01) then f._ccsUnitH = h end
    f._ccsSetW = math.max(1, math.floor(f._ccsUnitW * ppu + 0.5)) / ppu
    f._ccsSetH = math.max(1, math.floor(f._ccsUnitH * ppu + 0.5)) / ppu
    if math.abs(w - f._ccsSetW) > 0.001 or math.abs(h - f._ccsSetH) > 0.001 then
        f._ccsSizing = true
        f:SetSize(f._ccsSetW, f._ccsSetH)
        f._ccsSizing = nil
    end
end

local function fitBorder(f, force)
    local _, screenH = GetPhysicalScreenSize()
    local ppu = f:GetEffectiveScale() * screenH / 768   -- screen pixels per UI unit
    if ppu <= 0 or (ppu == f._ccsEdgePpu and force ~= true) then return end
    f._ccsEdgePpu = ppu
    if f._ccsWhole then wholeSize(f, ppu) end
    local px   = 1 / ppu
    local line = math.max(1, math.floor(ppu + 0.5)) * px
    -- A hair off: an edge exactly between two pixels could round either way.
    local d = 0.03 * px
    for _, e in ipairs(f._ccsBorders) do
        e[1]:SetPoint("TOPLEFT", d, d);           e[1]:SetPoint("TOPRIGHT", d, d);           e[1]:SetHeight(line)
        e[2]:SetPoint("BOTTOMLEFT", d, d);        e[2]:SetPoint("BOTTOMRIGHT", d, d);        e[2]:SetHeight(line)
        e[3]:SetPoint("TOPLEFT", d, d - line);    e[3]:SetPoint("BOTTOMLEFT", d, d + line);  e[3]:SetWidth(line)
        e[4]:SetPoint("TOPRIGHT", d, d - line);   e[4]:SetPoint("BOTTOMRIGHT", d, d + line); e[4]:SetWidth(line)
    end
    for _, tex in ipairs(f._ccsFills or {}) do
        pinInside(f, tex, line + d, d - line, d - line, line + d)
    end
    local bar = f._ccsBar   -- the solid bar of a selected button, over its border
    if bar then
        bar:ClearAllPoints()
        bar:SetPoint("BOTTOMLEFT", d, d)
        if f._ccsBarSide then
            bar:SetPoint("TOPLEFT", d, d)
            bar:SetWidth(math.max(1, math.floor(3 * ppu + 0.5)) * px)
        else
            bar:SetPoint("BOTTOMRIGHT", d, d)
            bar:SetHeight(math.max(1, math.floor(2 * ppu + 0.5)) * px)
        end
    end
end

-- The whole number of screen pixels closest to this many units, in units.
function CCS.Px(frame, units)
    if not CCS.CRISP_EDGES then return units end
    local _, screenH = GetPhysicalScreenSize()
    local ppu = frame:GetEffectiveScale() * screenH / 768
    if ppu <= 0 then return units end
    return math.max(1, math.floor(units * ppu + 0.5)) / ppu
end

-- Thin divider lines, kept at a whole number of pixels.
local lines = {}
local function fitLine(l)
    local size = CCS.Px(l.owner, l.units)
    if l.wide then l.tex:SetWidth(size) else l.tex:SetHeight(size) end
end
function CCS.KeepLine(owner, tex, units, wide)
    local l = { owner = owner, tex = tex, units = units, wide = wide }
    lines[#lines + 1] = l
    fitLine(l)
end

-- After a scale change. Hidden ones are fitted when they show.
function CCS.FitBorders()
    for _, f in ipairs(bordered) do
        if f._ccsAlways or f:IsVisible() then fitBorder(f) end
    end
    for _, l in ipairs(lines) do fitLine(l) end
end

-- A background of a bordered frame: ends where the border begins.
function CCS.KeepInside(frame, tex)
    if not CCS.CRISP_EDGES then return end
    frame._ccsFills = frame._ccsFills or {}
    table.insert(frame._ccsFills, tex)
    if frame._ccsBorders then fitBorder(frame, true) end
end

-- 1px border from four textures. On the HIGHLIGHT layer it only shows on hover.
local function addEdges(frame, layer, v)
    local e = {}
    for i = 1, 4 do
        e[i] = CCS.NewTexture(frame, nil, layer)
        e[i]:SetColorTexture(v, v, v, 1)
    end
    if CCS.CRISP_EDGES then
        if not frame._ccsBorders then
            frame._ccsBorders = {}
            bordered[#bordered + 1] = frame
            frame:HookScript("OnShow", fitBorder)
            frame:HookScript("OnSizeChanged", function(self)
                if self._ccsWhole and not self._ccsSizing then fitBorder(self, true) end
            end)
        end
        table.insert(frame._ccsBorders, e)
        fitBorder(frame, true)
        return e
    end
    e[1]:SetPoint("TOPLEFT");    e[1]:SetPoint("TOPRIGHT");    e[1]:SetHeight(1)
    e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT"); e[2]:SetHeight(1)
    e[3]:SetPoint("TOPLEFT");    e[3]:SetPoint("BOTTOMLEFT");  e[3]:SetWidth(1)
    e[4]:SetPoint("TOPRIGHT");   e[4]:SetPoint("BOTTOMRIGHT"); e[4]:SetWidth(1)
    return e
end

function CCS.SetEdgeColor(frame, r, g, b)
    if not frame._ccsEdges then frame._ccsEdges = addEdges(frame, "BORDER", 0) end
    for _, t in ipairs(frame._ccsEdges) do t:SetColorTexture(r, g or r, b or r, 1) end
end

-- Whole-pixel size for a control, whatever size it is given.
local function keepWhole(frame)
    frame._ccsWhole = true
    if frame._ccsBorders then fitBorder(frame, true) end
end
CCS.KeepWhole = keepWhole

-- Stands in for SetBackdrop on a flat box with a 1px border. The color functions of
-- the backdrop keep working. always: refit it even while hidden, for frames whose
-- OnShow is set later on.
function CCS.SetBox(frame, info, always)
    if not CCS.CRISP_EDGES then frame:SetBackdrop(info); return end
    frame:SetBackdrop(nil)
    if frame._ccsEdges then return end
    frame._ccsAlways = always
    local fill
    if info.bgFile then
        fill = CCS.NewTexture(frame, nil, "BACKGROUND")
        CCS.KeepInside(frame, fill)
    end
    frame._ccsEdges = addEdges(frame, "BORDER", 0)
    local er, eg, eb, ea = 0, 0, 0, 1
    function frame:SetBackdropColor(r, g, b, a) if fill then fill:SetColorTexture(r, g, b, a or 1) end end
    function frame:SetBackdropBorderColor(r, g, b, a)
        er, eg, eb, ea = r, g, b, a or 1
        for _, t in ipairs(self._ccsEdges) do t:SetColorTexture(er, eg, eb, ea) end
    end
    function frame:GetBackdropBorderColor() return er, eg, eb, ea end
end

-- Border plus hover for any Button. Replaces Blizzard's own highlight glow.
function CCS.StyleControl(btn, rest)
    btn._ccsRest = rest or CCS.EDGE_REST
    CCS.SetEdgeColor(btn, btn._ccsRest)
    btn:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
    local hl = btn:GetHighlightTexture()
    if hl then
        CCS.Unsnap(hl)
        hl:ClearAllPoints(); hl:SetAllPoints()
        hl:SetTexCoord(0, 1, 0, 1)
        hl:SetBlendMode("BLEND")
        hl:SetVertexColor(1, 1, 1, CCS.HOVER_WASH)
        CCS.KeepInside(btn, hl)
    end
    addEdges(btn, "HIGHLIGHT", CCS.EDGE_HOVER)
    if CCS.CRISP_EDGES then keepWhole(btn) end
end

-- Selected state: a colour tint with a solid bar, on the left for tabs and
-- along the bottom for buttons.
function CCS.SetSelected(btn, on, isTab, r, g, b)
    btn._ccsSelected = on and true or false
    if on and not btn._ccsTint then
        btn._ccsTint = CCS.NewTexture(btn, nil, "BACKGROUND", nil, 4)
        btn._ccsTint:SetAllPoints()
        CCS.KeepInside(btn, btn._ccsTint)
        local bar = CCS.NewTexture(btn, nil, "ARTWORK")
        bar:SetPoint("BOTTOMLEFT")
        if isTab then bar:SetPoint("TOPLEFT"); bar:SetWidth(3)
        else          bar:SetPoint("BOTTOMRIGHT"); bar:SetHeight(2) end
        btn._ccsBar, btn._ccsBarSide = bar, isTab
        if btn._ccsBorders then fitBorder(btn, true) end
    end
    if btn._ccsTint then btn._ccsTint:SetShown(on); btn._ccsBar:SetShown(on) end
    if on then
        if isTab then CCS.SetFade(btn._ccsTint, r, g, b, 0.08, 0.30)
        else          CCS.SetFade(btn._ccsTint, r, g, b, 0.20, 0.04) end
        btn._ccsBar:SetColorTexture(r, g, b, 1)
    end
    if on and isTab then CCS.SetEdgeColor(btn, r * 0.5, g * 0.5, b * 0.5)
    else                 CCS.SetEdgeColor(btn, btn._ccsRest or CCS.EDGE_REST) end
end

------------------------------------------------------------
-- Dropdown widget
------------------------------------------------------------

local CCS_DropdownPopup

-- CCS.NEW_DROPDOWN (newlook.lua) picks the flat style. The older bordered one is
-- kept below and used when that is off. Both show the same number of rows.
local MAX_VISIBLE = 13
local function popupSizes()
    if CCS.NEW_DROPDOWN then return 18, 4, 8, 26 end
    return 16, 6, 14, 22
end

local function CCS_GetOrCreatePopup()
    if CCS_DropdownPopup then return CCS_DropdownPopup end

    local flat = CCS.NEW_DROPDOWN
    local ROW_H, PAD, SCROLL_W, SEARCH_H = popupSizes()
    local PREV_W   = 22

    local popup = CreateFrame("Frame", "CCS_DropdownPopup", UIParent, "BackdropTemplate")
    popup:SetFrameStrata("HIGH")
    popup:SetFrameLevel(200)
    popup:SetBackdrop({
        bgFile   = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Buttons/WHITE8X8",
        edgeSize = 1,
        insets   = { left=1, right=1, top=1, bottom=1 },
    })
    popup:SetBackdropColor(0.1, 0.1, 0.1, 0.97)
    popup:SetBackdropBorderColor(0.5, 0.5, 0.5, 1)
    if flat then
        CCS.SetBox(popup, { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        popup:SetBackdropColor(0.095, 0.095, 0.095, 1)
        popup:SetBackdropBorderColor(0.27, 0.27, 0.27, 1)
        if CCS.AddShadow then CCS.AddShadow(popup, 15, 0.5) end
    end
    popup:Hide()
    popup._buttons = {}
    popup._owner   = nil
    popup._offset  = 0

    local searchBox = CreateFrame("EditBox", nil, popup, "BackdropTemplate")
    searchBox:SetHeight(SEARCH_H)
    searchBox:SetPoint("TOPLEFT",  popup, "TOPLEFT",  PAD, -PAD)
    searchBox:SetPoint("TOPRIGHT", popup, "TOPRIGHT", -(PAD + SCROLL_W + 2), -PAD)
    searchBox:SetBackdrop({
        bgFile   = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Buttons/WHITE8X8",
        edgeSize = 1,
        insets   = { left=1, right=1, top=1, bottom=1 },
    })
    searchBox:SetBackdropColor(0.05, 0.05, 0.05, 1)
    searchBox:SetBackdropBorderColor(0.4, 0.4, 0.4, 1)
    searchBox:SetFontObject("GameFontHighlightSmall")
    searchBox:SetTextInsets(6, 6, 0, 0)
    searchBox:SetAutoFocus(false)
    searchBox:SetMaxLetters(64)
    searchBox:Hide()
    popup._searchBox = searchBox

    local searchHint = searchBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    searchHint:SetPoint("LEFT",  searchBox, "LEFT",  6, 0)
    searchHint:SetPoint("RIGHT", searchBox, "RIGHT", -6, 0)
    searchHint:SetJustifyH("LEFT")
    searchHint:SetText("Type to search...")
    if flat then
        -- No box of its own: a line under it separates it from the list.
        searchBox:ClearAllPoints()
        searchBox:SetPoint("TOPLEFT", popup, "TOPLEFT", 1, -1)
        searchBox:SetPoint("TOPRIGHT", popup, "TOPRIGHT", -1, -1)
        searchBox:SetBackdrop(nil)
        searchBox:SetTextInsets(12, 12, 0, 0)
        searchHint:SetPoint("LEFT", searchBox, "LEFT", 12, 0)
        local rule = CCS.NewTexture(searchBox, nil, "ARTWORK")
        rule:SetPoint("BOTTOMLEFT"); rule:SetPoint("BOTTOMRIGHT")
        rule:SetHeight(1); rule:SetColorTexture(0.2, 0.2, 0.2, 1)
    end

    local clipper = CreateFrame("Frame", nil, popup)
    clipper:SetPoint("BOTTOMRIGHT", popup, "BOTTOMRIGHT", -(PAD + SCROLL_W + 2), PAD)
    popup._clipper = clipper

    local track = CreateFrame("Frame", nil, popup, "BackdropTemplate")
    track:SetWidth(SCROLL_W)
    track:SetPoint("TOPRIGHT",    popup, "TOPRIGHT",    -PAD, -PAD)
    track:SetPoint("BOTTOMRIGHT", popup, "BOTTOMRIGHT", -PAD,  PAD)
    track:SetBackdrop({
        bgFile   = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Buttons/WHITE8X8",
        edgeSize = 1,
        insets   = { left=1, right=1, top=1, bottom=1 },
    })
    track:SetBackdropColor(0.05, 0.05, 0.05, 1)
    track:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)

    local thumb = CCS.NewTexture(track, nil, "OVERLAY")
    thumb:SetColorTexture(0.5, 0.5, 0.5, 0.8)
    popup._thumb = thumb
    popup._track = track
    if flat then
        track:SetBackdrop(nil)
        thumb:SetColorTexture(0.47, 0.47, 0.47, 1)
    end

    local function UpdateThumb()
        local total   = popup._total or 0
        local visible = math.min(total, MAX_VISIBLE)
        if total <= visible then thumb:Hide(); return end
        thumb:Show()
        local trackH = track:GetHeight()
        local ratio  = visible / total
        local thumbH = math.max(16, trackH * ratio)
        local travel = trackH - thumbH
        local frac   = (popup._offset or 0) / math.max(1, total - visible)
        thumb:SetHeight(thumbH)
        thumb:ClearAllPoints()
        if flat then
            thumb:SetWidth(3)
            thumb:SetPoint("TOPRIGHT", track, "TOPRIGHT", -2, -(travel * frac))
            return
        end
        thumb:SetPoint("TOPLEFT",  track, "TOPLEFT",  2, -(travel * frac))
        thumb:SetPoint("TOPRIGHT", track, "TOPRIGHT", -2, -(travel * frac))
    end

    local function Refresh()
        local items  = popup._items or {}
        local owner  = popup._owner
        local offset = popup._offset or 0
        local fontMissed = false  -- true if any row's custom font failed to load
        local wide   = owner and owner._widePreview
        local search = owner and (owner._widePreview or owner._wantSearch)
        for i = 1, MAX_VISIBLE do
            local row  = popup._buttons[i]
            local item = items[offset + i]
            if item then
                row._text:ClearAllPoints()
                row._text:SetPoint("LEFT", row._check, "RIGHT", 2, 0)
                if wide then
                    row._text:SetPoint("RIGHT", row, "RIGHT", -(PREV_W + 6), 0)
                    row._prev:Show()
                else
                    row._text:SetPoint("RIGHT", row, "RIGHT", -4, 0)
                    row._prev:Hide()
                end
                local label = item.label
                if flat then
                    -- "(default)" becomes a tag on the right, and the current
                    -- sound gets a gold bar instead of a star.
                    local bare = item.value == "__default__" and label:match("^(.*) %(default%)$")
                    row._tag:SetShown(bare ~= nil and bare ~= false)
                    if bare then
                        label = bare
                        row._tag:ClearAllPoints()
                        row._tag:SetPoint("RIGHT", row, "RIGHT", wide and -(PREV_W + 8) or -8, 0)
                    end
                    row._text:ClearAllPoints()
                    row._text:SetPoint("LEFT", row, "LEFT", 11, 0)
                    if bare then        row._text:SetPoint("RIGHT", row._tag, "LEFT", -4, 0)
                    elseif wide then    row._text:SetPoint("RIGHT", row, "RIGHT", -(PREV_W + 6), 0)
                    else                row._text:SetPoint("RIGHT", row, "RIGHT", -4, 0) end
                end
                row._text:SetText(label)
                -- Pooled rows: set the face every time. If the custom font
                -- isn't cached yet SetFont fails; fall back and retry shortly.
                local size  = row._text._ccsSize or 12
                local flags = row._text._ccsFlags or ""
                if not row._text:SetFont(CCS.FONT_REGULAR, size, flags) then
                    row._text:SetFont(row._text._ccsFace, size, flags)
                    fontMissed = true
                end
                local current = item.value == (owner and owner._value)
                row._check:SetText(current and not flat and "|cff00ff00*|r" or "")
                if flat then row._sel:SetShown(current); row._bar:SetShown(current) end
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT",  clipper, "TOPLEFT",  0, -(i-1)*ROW_H)
                row:SetPoint("TOPRIGHT", clipper, "TOPRIGHT", 0, -(i-1)*ROW_H)
                row:Show()
                row:SetScript("OnClick", function()
                    if owner then
                        owner._value = item.value
                        owner._label:SetText(item.shortLabel or item.label)
                        if owner._noGreen or item.value == "__default__" then
                            owner:SetBackdropColor(0.15, 0.15, 0.15, 1)
                        else
                            owner:SetBackdropColor(0.05, 0.28, 0.05, 1)
                        end
                        if owner._onSelect then owner._onSelect(item.value) end
                    end
                    popup:Hide()
                end)
                row._prev:SetScript("OnClick", function()
                    previewSound(item.value == "__default__" and popup._default or item.value)
                end)
            else
                row:Hide()
            end
        end
        UpdateThumb()
        -- A font that failed to load renders in the fallback face. Re-run once
        -- next frame so late-loading glyphs correct themselves without needing
        -- the user to scroll or reopen.
        if fontMissed and not popup._fontRetry then
            popup._fontRetry = true
            C_Timer.After(0.05, function()
                popup._fontRetry = nil
                if popup:IsShown() then Refresh() end
            end)
        end
    end
    popup._refresh = Refresh

    searchBox:SetScript("OnTextChanged", function(self)
        local txt = self:GetText()
        searchHint:SetShown(txt == "")
        local query = txt:lower()
        if query == "" then
            popup._items = popup._allItems
        else
            local filtered = {}
            for _, item in ipairs(popup._allItems) do
                if item.label:lower():find(query, 1, true) then
                    filtered[#filtered + 1] = item
                end
            end
            popup._items = filtered
        end
        popup._offset = 0
        popup._total  = #popup._items
        Refresh()
    end)
    searchBox:SetScript("OnEscapePressed", function() popup:Hide() end)

    popup:EnableMouseWheel(true)
    popup:SetScript("OnMouseWheel", function(_, delta)
        local total   = popup._total or 0
        local visible = math.min(total, MAX_VISIBLE)
        popup._offset = math.max(0, math.min(popup._offset - delta, total - visible))
        Refresh()
    end)

    track:EnableMouse(true)
    track:SetScript("OnMouseDown", function(_, btn)
        if btn ~= "LeftButton" then return end
        local total   = popup._total or 0
        local visible = math.min(total, MAX_VISIBLE)
        if total <= visible then return end
        track:SetScript("OnUpdate", function()
            local _, my = GetCursorPosition()
            local scale = track:GetEffectiveScale()
            local frac  = math.max(0, math.min(1, (track:GetTop() - my/scale) / track:GetHeight()))
            popup._offset = math.floor(frac * (total - visible) + 0.5)
            Refresh()
        end)
    end)
    track:SetScript("OnMouseUp", function() track:SetScript("OnUpdate", nil) end)

    CCS._ddLabels = CCS._ddLabels or {}
    for i = 1, MAX_VISIBLE do
        local row = CreateFrame("Button", nil, clipper)
        row:SetHeight(ROW_H)
        row._check = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row._check:SetPoint("LEFT", row, "LEFT", 6, 0)
        row._check:SetWidth(14)
        row._check:SetJustifyH("LEFT")
        row._text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
-- Register both so applyFont reaches pooled menu rows too.
        CCS._ddLabels[#CCS._ddLabels + 1] = row._text
        CCS._ddLabels[#CCS._ddLabels + 1] = row._check
        -- Capture face/size/flags now so a pooled row can restore exactly.
        row._text._ccsFace, row._text._ccsSize, row._text._ccsFlags = row._text:GetFont()

        row._text._ccsFace  = row._text._ccsFace  or "Fonts\\FRIZQT__.TTF"
        row._text._ccsSize  = row._text._ccsSize  or 12
        row._text._ccsFlags = row._text._ccsFlags or ""
        row._text:SetPoint("LEFT", row._check, "RIGHT", 2, 0)
        row._text:SetJustifyH("LEFT")
        if flat then
            local gr, gg, gb = unpack(CCS.ACCENT)
            row._sel = CCS.NewTexture(row, nil, "BACKGROUND")
            row._sel:SetAllPoints()
            if row._sel.SetGradient and CreateColor then
                row._sel:SetColorTexture(1, 1, 1, 1)
                row._sel:SetGradient("HORIZONTAL", CreateColor(gr, gg, gb, 0.30), CreateColor(gr, gg, gb, 0.03))
            else
                row._sel:SetColorTexture(gr, gg, gb, 0.18)
            end
            row._bar = CCS.NewTexture(row, nil, "ARTWORK")
            row._bar:SetPoint("TOPLEFT"); row._bar:SetPoint("BOTTOMLEFT")
            row._bar:SetWidth(2); row._bar:SetColorTexture(gr, gg, gb, 1)
            row._tag = CCS._makeFontString(row, "OVERLAY", "GameFontDisableSmall")
            row._tag:SetText("default")
        end
        local hl = CCS.NewTexture(row, nil, "HIGHLIGHT")
        hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.1)
        local prev = CreateFrame("Button", nil, row)
        prev:SetSize(PREV_W, ROW_H)
        prev:SetPoint("RIGHT", row, "RIGHT", -2, 0)
        -- Green wash on the speaker itself while hovered.
        local prevHL = CCS.NewTexture(prev, nil, "HIGHLIGHT")
        prevHL:SetAllPoints(); prevHL:SetColorTexture(0.4, 0.85, 0.4, 0.22)
        -- Speaker hover doesn't fire the row highlight; this fakes it.
        local rowLit = CCS.NewTexture(row, nil, "ARTWORK")
        rowLit:SetAllPoints(); rowLit:SetColorTexture(1, 1, 1, 0.1); rowLit:Hide()
        local prevTex = CCS.NewTexture(prev, nil, "ARTWORK")
        prevTex:SetSize(PREV_W - 6, PREV_W - 6)
        prevTex:SetPoint("CENTER")
        prevTex:SetTexture(CCS.MEDIA_DIR .. "speaker")
        prevTex:SetVertexColor(1, 1, 1, 0.7)
        prev:SetScript("OnEnter", function() prevTex:SetVertexColor(1, 1, 1, 1); rowLit:Show() end)
        prev:SetScript("OnLeave", function() prevTex:SetVertexColor(1, 1, 1, 0.7); rowLit:Hide() end)
        row._prev = prev
        row:Hide()
        popup._buttons[i] = row
    end

    local catcher = CreateFrame("Frame", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("HIGH")
    catcher:SetFrameLevel(199)
    catcher:Hide()
    catcher:EnableMouse(true)
    catcher:SetScript("OnMouseDown", function() popup:Hide() end)
    popup._catcher = catcher

    popup:SetScript("OnHide", function()
        catcher:Hide()
        track:SetScript("OnUpdate", nil)
        if popup._owner then popup._owner:SetOpenLook(false) end
        searchBox:SetText("")
        searchBox:ClearFocus()
    end)

    CCS_DropdownPopup = popup
    return popup
end

local function CCS_CreateDropdown(parent, width, height, fontSize)
    local btn = CreateFrame("Button", nil, parent, "BackdropTemplate")
    btn:SetSize(width or 120, height or 22)
    CCS.SetBox(btn, {
        bgFile   = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Buttons/WHITE8X8",
        edgeSize = 1,
        insets   = { left=1, right=1, top=1, bottom=1 },
    })
    btn:SetBackdropColor(0.15, 0.15, 0.15, 1)
    btn:SetBackdropBorderColor(CCS.EDGE_REST, CCS.EDGE_REST, CCS.EDGE_REST, 1)
    CCS.AddSheen(btn, 0.07, 1)
    -- Hover wash; hidden while disabled or locked.
    local wash = CCS.NewTexture(btn, nil, "HIGHLIGHT")
    wash:SetPoint("TOPLEFT", 1, -1); wash:SetPoint("BOTTOMRIGHT", -1, 1)
    wash:SetColorTexture(1, 1, 1, CCS.HOVER_WASH)
    CCS.KeepInside(btn, wash)
    if CCS.CRISP_EDGES then CCS.KeepWhole(btn) end

    local fontFace, _, fontFlags = GameFontHighlightSmall:GetFont()
    btn._label = btn:CreateFontString(nil, "OVERLAY")
    btn._labelSize = fontSize or 10   -- remembered so a custom font keeps this size
    -- Our font right away: rows are also built after the one-time font pass.
    if not (CCS.FONT_REGULAR and btn._label:SetFont(CCS.FONT_REGULAR, btn._labelSize, fontFlags)) then
        btn._label:SetFont(fontFace, btn._labelSize, fontFlags)
    end
    btn._label._ccsSize = btn._labelSize
    btn._label._ccsDefaultFace = fontFace
    btn._label._ccsDefaultFlags = fontFlags
    -- Register so CCS.RestyleDropdowns can re-font this label later.
    CCS._ddLabels = CCS._ddLabels or {}
    CCS._ddLabels[#CCS._ddLabels + 1] = btn._label
    btn._label:SetPoint("LEFT",  btn, "LEFT",  8,   0)
    btn._label:SetPoint("RIGHT", btn, "RIGHT", -18, 0)
    btn._label:SetJustifyH("LEFT")
    btn._label:SetText("--")

    local arrow = CCS.NewTexture(btn, nil, "OVERLAY")
    arrow:SetTexture("Interface\\AddOns\\CustomCountdownSounds\\media\\down_arrow")
    arrow:SetSize(7, 10)
    arrow:SetPoint("RIGHT", btn, "RIGHT", -6, 0)
    arrow:SetVertexColor(0.8, 0.8, 0.8, 1)
    btn._arrow = arrow
    if CCS.NEW_DROPDOWN then
        arrow:SetTexture(CCS.MEDIA_DIR .. "chevron")
        arrow:SetSize(10, 10)
        arrow:SetPoint("RIGHT", btn, "RIGHT", -7, 0)
    end

    -- Open state: gold border, arrow pointing up.
    function btn:SetOpenLook(open)
        if not CCS.NEW_DROPDOWN then return end
        self._open = open and true or false
        if self._open then
            local r, g, b = unpack(CCS.ACCENT)
            self:SetBackdropBorderColor(r, g, b, 1)
            arrow:SetVertexColor(r, g, b, 1)
            arrow:SetTexCoord(0, 1, 1, 0)
        else
            local v = not self._enabled and CCS.EDGE_DIM or (self:IsMouseOver() and CCS.EDGE_HOVER) or CCS.EDGE_REST
            self:SetBackdropBorderColor(v, v, v, 1)
            local a = self._enabled and 0.8 or 0.4
            arrow:SetVertexColor(a, a, a, 1)
            arrow:SetTexCoord(0, 1, 0, 1)
        end
    end

    btn._items    = {}
    btn._value    = nil
    btn._onSelect = nil
    btn._enabled  = true

    btn:SetScript("OnEnter", function(self)
        if self._enabled and not self._open then self:SetBackdropBorderColor(CCS.EDGE_HOVER, CCS.EDGE_HOVER, CCS.EDGE_HOVER, 1) end
    end)
    btn:SetScript("OnLeave", function(self)
        if self._enabled and not self._open then self:SetBackdropBorderColor(CCS.EDGE_REST, CCS.EDGE_REST, CCS.EDGE_REST, 1) end
    end)
    btn:SetScript("OnClick", function(self)
        if not self._enabled then return end
        local popup = CCS_GetOrCreatePopup()
        if popup:IsShown() and popup._owner == self then popup:Hide(); return end

        local flat = CCS.NEW_DROPDOWN
        local ROW_H, PAD, SCROLL_W, SEARCH_H = popupSizes()
        local hasSearch = self._widePreview or self._wantSearch
        -- _noScroll hides the empty scroll column (hasSearch overrides).
        local noScroll  = self._noScroll and not hasSearch
        local scrollW   = noScroll and 0 or SCROLL_W

        popup._owner    = self
        popup._allItems = self._items
        popup._items    = self._items
        popup._offset   = 0
        popup._total    = #self._items
        popup._default  = self._defaultSound

        popup._clipper:ClearAllPoints()
        popup._clipper:SetPoint("BOTTOMRIGHT", popup, "BOTTOMRIGHT", -(PAD + scrollW + (noScroll and 0 or 2)), PAD)
        if hasSearch then
            popup._searchBox:Show()
            popup._searchBox:SetText("")
            popup._clipper:SetPoint("TOPLEFT", popup, "TOPLEFT", PAD, -(PAD + SEARCH_H + 4))
        else
            popup._searchBox:Hide()
            popup._clipper:SetPoint("TOPLEFT", popup, "TOPLEFT", PAD, -PAD)
        end
        popup._track:SetShown(not noScroll)

        local visible = math.min(#self._items, MAX_VISIBLE)
        if flat then
            -- Rows run edge to edge; the scrollbar only takes room when needed.
            local scrolls = #self._items > MAX_VISIBLE
            local top     = 1 + PAD + (hasSearch and SEARCH_H or 0)
            scrollW = scrolls and SCROLL_W or 0
            popup._track:SetShown(scrolls)
            popup._track:ClearAllPoints()
            popup._track:SetPoint("TOPRIGHT",    popup, "TOPRIGHT",    -1, -top)
            popup._track:SetPoint("BOTTOMRIGHT", popup, "BOTTOMRIGHT", -1, 1 + PAD)
            popup._clipper:ClearAllPoints()
            popup._clipper:SetPoint("TOPLEFT",     popup, "TOPLEFT",     1, -top)
            popup._clipper:SetPoint("BOTTOMRIGHT", popup, "BOTTOMRIGHT", -(1 + scrollW), 1 + PAD)
        end
        local pw = hasSearch and (math.max(width * 2, 260) + scrollW + PAD)
                             or  ((self._popupWidth or width or 110) + scrollW + PAD)
        local extraH = hasSearch and (SEARCH_H + 4) or 0
        popup:SetSize(pw, PAD*2 + visible*ROW_H + extraH)
        if flat then
            local w = hasSearch and math.max(width * 2, 280) or (self._popupWidth or width or 110)
            popup:SetSize(w + (hasSearch and 0 or scrollW), 2 + PAD*2 + visible*ROW_H + (hasSearch and SEARCH_H or 0))
        end
        -- popup on UIParent; match owner scale.
        local ownerEff = self:GetEffectiveScale()
        local puEff    = UIParent:GetEffectiveScale()
        popup:SetScale(ownerEff / puEff)
        popup:ClearAllPoints()
        popup:SetPoint("TOPLEFT", self._popupAnchor or self, "BOTTOMLEFT", 0, -2)
        self:SetOpenLook(true)
        popup._refresh()
        popup:Show()
        popup._catcher:Show()
        if hasSearch then popup._searchBox:SetFocus() end
    end)

    function btn:SetItems(items)  self._items = items or {} end
    function btn:GetValue()       return self._value end
    function btn:SetOnSelect(fn)  self._onSelect = fn end

    -- Locked = display only: no arrow, clicks ignored. Used for data-file
    -- abilities whose unit is fixed; user-added ones stay openable.
    function btn:SetLocked(locked)
        self._enabled = not locked
        if self._arrow then self._arrow:SetShown(not locked) end
        -- Desaturate when locked so it reads as a display, not a control.
        if self._label then
            if locked then self._label:SetTextColor(0.5, 0.5, 0.5, 1)
            else           self._label:SetTextColor(1, 1, 1, 1) end
        end
        wash:SetShown(not locked)
        local v = locked and CCS.EDGE_DIM or CCS.EDGE_REST
        self:SetBackdropBorderColor(v, v, v, 1)
    end

    function btn:SetValue(value)
        self._value = value
        for _, item in ipairs(self._items) do
            if item.value == value then
                self._label:SetText(item.shortLabel or item.label)
                if self._noGreen or value == "__default__" then
                    self:SetBackdropColor(0.15, 0.15, 0.15, 1)
                else
                    self:SetBackdropColor(0.05, 0.28, 0.05, 1)
                end
                return
            end
        end
        self._label:SetText("--")
        self:SetBackdropColor(0.15, 0.15, 0.15, 1)
    end

    function btn:SetEnabled(enabled)
        self._enabled = enabled and true or false
        wash:SetShown(self._enabled)
        if self._enabled then
            self._label:SetTextColor(1,   1,   1)
            self._arrow:SetVertexColor(0.8, 0.8, 0.8, 1)
            local isOverride = (not self._noGreen) and self._value and self._value ~= "__default__"
            self:SetBackdropColor(isOverride and 0.05 or 0.15, isOverride and 0.28 or 0.15, isOverride and 0.05 or 0.15, 1)
            self:SetBackdropBorderColor(CCS.EDGE_REST, CCS.EDGE_REST, CCS.EDGE_REST, 1)
        else
            self._label:SetTextColor(0.5, 0.5, 0.5)
            self._arrow:SetVertexColor(0.4, 0.4, 0.4, 1)
            self:SetBackdropColor(0.1, 0.1, 0.1, 1)
            self:SetBackdropBorderColor(CCS.EDGE_DIM, CCS.EDGE_DIM, CCS.EDGE_DIM, 1)
        end
    end

    return btn
end

CCS = CCS or {}
CCS.CreateDropdown = CCS_CreateDropdown