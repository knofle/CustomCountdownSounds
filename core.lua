-- core.lua

local addonName = ...

CCS = CCS or {}

-- Set true to enable the Mythic+ module
CCS.MPLUS_ENABLED = true

-- OnReady: init callbacks fired after AceDB is up.
CCS._onReadyQueue = CCS._onReadyQueue or {}
CCS._ready = false
function CCS.OnReady(fn)
    if CCS._ready then
        fn()
    else
        CCS._onReadyQueue[#CCS._onReadyQueue + 1] = fn
    end
end

-- Sound registration and CCS.ResolvePath now live in sounds.lua (loaded first).

--------------------------------------------------
-- Difficulty
--------------------------------------------------

local function getCurrentDifficulty()
    local _, instanceType, difficultyID = GetInstanceInfo()
    if instanceType == "raid" then
        if difficultyID == 16 or difficultyID == 233 then return "M"
        elseif difficultyID == 15 then return "H"
        end
        -- WoW: Forever raids have one difficulty with its own ID: use Heroic data.
        if CCS.IsForever then return "H" end
        -- /ccs test: any raid difficulty loads as Heroic. Session-only.
        if CCS._testMode then return "H" end
    elseif instanceType == "party" then
        -- 8 = Mythic Keystone, 23 = Mythic dungeon / M0
        if difficultyID == 8 or difficultyID == 9 or difficultyID == 23 then
            return "M"
        end
        -- /ccs test: any party instance loads as Mythic.
        if CCS._testMode then return "M" end
    end
    return nil
end

local function getInstanceType()
    local _, instanceType = GetInstanceInfo()
    return instanceType  -- "raid", "party", "none", etc.
end

-- instanceID (8th return of GetInstanceInfo; NOT UiMapID). Matches data zoneID.
local function getInstanceZone()
    local instanceID = select(8, GetInstanceInfo())
    return instanceID
end
CCS.GetInstanceZone = getInstanceZone

-- No valid zoneID = always load.
local function entryInZone(entry, zone)
    if entry.zoneID == nil then return true end
    return entry.zoneID == zone
end

CCS.getCurrentDifficulty = getCurrentDifficulty

--------------------------------------------------
-- AceDB
--------------------------------------------------

local dbDefaults = {
    profile = {
        showAllBosses = {},
        expandedSpells = {},
        customAuras    = {},  -- [bossKey] = { spellID, ... }
        channel       = "Master", -- output channel: Master/Music/SFX/Ambience/Dialog
    },
    char = {
        minimap              = { minimapPos = 225, hide = false },
        module               = "raid",
        activeDungeon        = "__all__",
        activeRaid           = "__all__",
        customTimerOverride  = false,
        scale                = 1.0,   -- standalone window scale
        throttleSeconds      = 0,     -- min gap before the same aura sound replays (0 = no limit)
    },
    global = {
        seenDisclaimer1215 = false,   -- account-wide: one-time 12.1.5 notice
    },
}

-- Raid data loads by season into CCS_Spells_Raid_S1/S2/S3. CCS_Spells_Raid is a
-- view onto the current season, swapped by SetSeason.
CCS_Spells_Raid_S1 = CCS_Spells_Raid_S1 or {}
CCS_Spells_Raid_S2 = CCS_Spells_Raid_S2 or {}
CCS_Spells_Raid_S3 = CCS_Spells_Raid_S3 or {}
CCS_Spells_Raid_F  = CCS_Spells_Raid_F  or {}
CCS_Spells_Raid    = CCS_Spells_Raid_S1

local _, _, _, tocVersion = GetBuildInfo()

-- WoW: Forever (interface 16001) runs the Midnight addon API but has its own
-- raids and no Mythic+. It only sees the Forever season.
CCS.IsForever = tocVersion < 100000
if CCS.IsForever then CCS.MPLUS_ENABLED = false end

local mplusDungeons_120 = {
    { key = "magisters_terrace",       label = "Magister's Terrace",      color = "|cffda8b45", icon = 7439625, zoneID = 2811, data = function() return CCS_Spells_Mplus_MagistersTerrace      end },
    { key = "maisara_caverns",         label = "Maisara Caverns",         color = "|cff7ec87e", icon = 7322719, zoneID = 2874, data = function() return CCS_Spells_Mplus_MaisaraCaverns         end },
    { key = "nexus_point_xenas",       label = "Nexus-Point Xenas",       color = "|cff6aacdc", icon = 7553062, zoneID = 2915, data = function() return CCS_Spells_Mplus_NexusPointXenas        end },
    { key = "windrunner_spire",        label = "Windrunner Spire",        color = "|cffe8c46a", icon = 7266215, zoneID = 2805, data = function() return CCS_Spells_Mplus_WindrunnerSpire        end },
    { key = "algethar_academy",        label = "Algeth'ar Academy",       color = "|cffc17de8", icon = 4578414, zoneID = 2526, data = function() return CCS_Spells_Mplus_AlgetharAcademy        end },
    { key = "pit_of_saron",            label = "Pit of Saron",            color = "|cff9dbde8", icon = 343641, zoneID = 658, data = function() return CCS_Spells_Mplus_PitOfSaron             end },
    { key = "seat_of_the_triumvirate", label = "Seat of the Triumvirate", color = "|cffdc8fe0", icon = 1711340, zoneID = 1753, data = function() return CCS_Spells_Mplus_SeatOfTheTriumvirate   end },
    { key = "skyreach",                label = "Skyreach",                color = "|cffe8e06a", icon = 1002596, zoneID = 1209, data = function() return CCS_Spells_Mplus_Skyreach               end },
}

local mplusDungeons_121 = {
    { key = "murder_row",              label = "Murder Row",              color = "|cffe07a3a", icon = 7266213, zoneID = 2813, data = function() return CCS_Spells_Mplus_MurderRow             end },
    { key = "den_of_nalorakk",         label = "Den of Nalorakk",         color = "|cff6dab5a", icon = 7266214, zoneID = 2825, data = function() return CCS_Spells_Mplus_DenOfNalorakk         end },
    { key = "blinding_vale",           label = "The Blinding Vale",       color = "|cff8ae0d4", icon = 7354408, zoneID = 2859, data = function() return CCS_Spells_Mplus_BlindingVale          end },
    { key = "voidscar_arena",          label = "Voidscar Arena",          color = "|cff8e5acb", icon = 7439626, zoneID = 2923, data = function() return CCS_Spells_Mplus_VoidscarArena         end },
    { key = "altar_of_fangs",          label = "Altar of Fangs",          color = "|cffc04a4a", icon = 7956175, zoneID = 2993, data = function() return CCS_Spells_Mplus_AltarOfFangs          end },
    { key = "ruby_life_pools",         label = "Ruby Life Pools",         color = "|cffe04a5a", icon = 4578416, zoneID = 2521, data = function() return CCS_Spells_Mplus_RubyLifePools         end },
    { key = "temple_of_sethraliss",    label = "Temple of Sethraliss",    color = "|cff5cb46c", icon = 2011143, zoneID = 1877, data = function() return CCS_Spells_Mplus_TempleOfSethraliss    end },
    { key = "kings_rest",              label = "Kings' Rest",             color = "|cffd4af37", icon = 2011123, zoneID = 1762, data = function() return CCS_Spells_Mplus_KingsRest             end },
}

-- Season 3 (12.2). Magister's Terrace and Maisara Caverns reuse the S1 data.
-- New icons are the journal's small button art, may need swapping.
local mplusDungeons_122 = {
    { key = "magisters_terrace",       label = "Magister's Terrace",      color = "|cffda8b45", icon = 7439625, zoneID = 2811, data = function() return CCS_Spells_Mplus_MagistersTerrace      end },
    { key = "maisara_caverns",         label = "Maisara Caverns",         color = "|cff7ec87e", icon = 7322719, zoneID = 2874, data = function() return CCS_Spells_Mplus_MaisaraCaverns         end },
    { key = "thraegars_stand",         label = "Thraegar's Stand",        color = "|cffd9a441", icon = 8500167, zoneID = 3062, data = function() return CCS_Spells_Mplus_ThraegarsStand         end },
    { key = "sanguine_depths",         label = "Sanguine Depths",         color = "|cffc0404a", icon = 3759932, zoneID = 2284, data = function() return CCS_Spells_Mplus_SanguineDepths         end },
    { key = "uldaman",                 label = "Uldaman: Legacy of Tyr",  color = "|cffe0b060", icon = 4746642, zoneID = 2451, data = function() return CCS_Spells_Mplus_Uldaman                end },
    { key = "iron_docks",              label = "Iron Docks",              color = "|cffb0b0b0", icon = 1060552, zoneID = 1195, data = function() return CCS_Spells_Mplus_IronDocks              end },
    { key = "the_stonecore",           label = "The Stonecore",           color = "|cff8fa07a", icon = 460872,  zoneID = 725,  data = function() return CCS_Spells_Mplus_TheStonecore           end },
    { key = "the_underrot",            label = "The Underrot",            color = "|cff9a6ac0", icon = 2178736, zoneID = 1841, data = function() return CCS_Spells_Mplus_TheUnderrot            end },
}

-- All seasons stay loaded; dropdown only picks which the UI shows.
if CCS.IsForever then
    CCS.SeasonRaids    = { F = CCS_Spells_Raid_F }
    CCS.SeasonDungeons = { F = {} }
    CCS.SEASON_ORDER   = { "F" }
else
    CCS.SeasonRaids    = { S1 = CCS_Spells_Raid_S1, S2 = CCS_Spells_Raid_S2, S3 = CCS_Spells_Raid_S3 }
    CCS.SeasonDungeons = { S1 = mplusDungeons_120,  S2 = mplusDungeons_121,  S3 = mplusDungeons_122 }
    CCS.SEASON_ORDER   = { "S1", "S2", "S3" }
end
CCS.SEASON_NAMES = { S1 = "Season 1", S2 = "Season 2", S3 = "Season 3", F = "Forever" }

-- Season defaults by patch (S3 on 12.2+, S2 on 12.1+, else S1), session-only.
local _season = CCS.IsForever and "F" or (tocVersion >= 120200) and "S3" or (tocVersion >= 120100) and "S2" or "S1"

function CCS.GetSeason() return _season end

-- Point display views at the selected season (registration ignores this).
local function applySeasonViews()
    CCS_Spells_Raid   = CCS.SeasonRaids[_season]    or CCS_Spells_Raid_S1
    CCS.MplusDungeons = CCS.SeasonDungeons[_season] or mplusDungeons_121
end

function CCS.SetSeason(season)
    if not CCS.SeasonRaids[season] then return end
    _season = season
    applySeasonViews()
    if CCS.ApplyModule then CCS.ApplyModule() end
    CCS.RefreshAll()
    if CCS._fullRebuild then CCS._fullRebuild() end
end

applySeasonViews()

local db

-- Make sure a profile has all its sub-tables. Called once on load and on every
-- profile switch, so GetProfile itself can stay a trivial (hot) accessor.
local function ensureProfileTables(p)
    if not p then return end
    if rawget(p, "warnEnabled")       == nil then rawset(p, "warnEnabled",       {}) end
    if rawget(p, "warnOverride")      == nil then rawset(p, "warnOverride",       {}) end
    if rawget(p, "countdownEnabled")  == nil then rawset(p, "countdownEnabled",   {}) end
    if rawget(p, "countdownOverride") == nil then rawset(p, "countdownOverride",  {}) end
    if rawget(p, "showAllBosses")     == nil then rawset(p, "showAllBosses",      {}) end
    if rawget(p, "expandedSpells")    == nil then rawset(p, "expandedSpells",     {}) end
    if rawget(p, "customAuras")       == nil then rawset(p, "customAuras",        {}) end
    if rawget(p, "channel")           == nil then rawset(p, "channel",     "Master") end
end
CCS._ensureProfileTables = ensureProfileTables

-- Hot path: called constantly by the accessors. Kept trivial; the sub-tables
-- are guaranteed present by ensureProfileTables on load/switch.
local _emptyProfile
function CCS.GetProfile()
    if not db then
        _emptyProfile = _emptyProfile or {
            warnEnabled={}, warnOverride={}, countdownEnabled={}, countdownOverride={},
            showAllBosses={}, expandedSpells={}, customAuras={},
        }
        return _emptyProfile
    end
    return db.profile
end

function CCS.GetChar()
    if not db then return dbDefaults.char end
    return db.char
end

function CCS.GetGlobal()
    if not db then return dbDefaults.global end
    return db.global
end

function CCS.GetProfileName()
    if not db then return "Default" end
    return db:GetCurrentProfile()
end

function CCS.GetProfileNames()
    if not db then return {"Default"} end
    local names = {}
    db:GetProfiles(names)
    table.sort(names)
    return names
end

function CCS.SetActiveProfile(name)
    if not db then return end
    db:SetProfile(name)
end

function CCS.NewProfile(name)
    if not db then return end
    db:SetProfile(name)
end

function CCS.CopyProfile(sourceName)
    if not db then return end
    db:CopyProfile(sourceName)
end

function CCS.DeleteProfile(name)
    if not db then return end
    db:DeleteProfile(name)
end

function CCS.ResetProfile()
    if not db then return end
    db:ResetProfile()
end

function CCS.GetDB()
    return db
end

--------------------------------------------------
-- Profile export / import
--------------------------------------------------
-- Profile exports as a printable string: the settings tables keyed by ability
-- key (survives spell-ID changes). Display prefs (scale, module) not exported.

local EXPORT_PREFIX = "CCS1"  -- magic marker + format version

-- Which profile fields travel with an export.
local EXPORT_KEYS = {
    warnEnabled = true, warnOverride = true,
    countdownEnabled = true, countdownOverride = true,
    channel = true, showAllBosses = true, expandedSpells = true,
    customAuras = true,
}

local function getLibs()
    local ser = LibStub and LibStub("LibSerialize", true)
    local def = LibStub and LibStub("LibDeflate", true)
    return ser, def
end

-- Serialize a profile to a string. Returns string, or nil + error.
-- Selective export support
--------------------------------------------------
-- map[key] = { season, kind="raid"|"dungeon", instance }
function CCS.BuildKeyInstanceMap()
    local map = {}
    for _, season in ipairs(CCS.SEASON_ORDER) do
        for _, entry in ipairs(CCS.SeasonRaids[season] or {}) do
            local inst = entry.raid
            if entry.abilities and inst then
                for _, ab in ipairs(entry.abilities) do
                    if ab.key then
                        map[ab.key] = { season = season, kind = "raid", instance = inst }
                    end
                end
            end
        end
        for _, dungeon in ipairs(CCS.SeasonDungeons[season] or {}) do
            local data = dungeon.data()
            if data then
                for _, entry in ipairs(data) do
                    local inst = dungeon.label
                    if entry.abilities and inst then
                        for _, ab in ipairs(entry.abilities) do
                            if ab.key then
                                map[ab.key] = { season = season, kind = "dungeon", instance = inst }
                            end
                        end
                    end
                end
            end
        end
    end
    return map
end

-- Instance names for a season, split into raids and dungeons, in display order.
function CCS.GetSeasonInstances(season)
    local raids, dungeons = {}, {}
    local seen = {}
    for _, entry in ipairs(CCS.SeasonRaids[season] or {}) do
        if entry.raid and not seen[entry.raid] then
            seen[entry.raid] = true
            raids[#raids + 1] = entry.raid
        end
    end
    for _, dungeon in ipairs(CCS.SeasonDungeons[season] or {}) do
        dungeons[#dungeons + 1] = dungeon.label
    end
    return raids, dungeons
end

-- Instances a set of keys touches (import preview). Sorted names.
function CCS.InstancesForKeys(keys)
    local map = CCS.BuildKeyInstanceMap()
    local hit, list = {}, {}
    for k in pairs(keys) do
        local info = map[k]
        if not info then
            -- Trigger keys (@stack/@remove) map through their base ability key.
            local ck = CCS.BaseKey(k)
            if ck ~= k then info = map[ck] end
        end
        if info and not hit[info.instance] then
            hit[info.instance] = true
            list[#list + 1] = info.instance
        end
    end
    table.sort(list)
    return list
end

function CCS.ExportProfile(profileName)
    local ser, def = getLibs()
    if not ser or not def then return nil, "Missing LibSerialize/LibDeflate." end
    if not db then return nil, "No database." end

    profileName = profileName or CCS.GetProfileName()
    local src = (profileName == CCS.GetProfileName()) and db.profile or (db.sv.profiles and db.sv.profiles[profileName])
    if not src then return nil, "Profile not found." end

    local payload = { name = profileName }
    for k in pairs(EXPORT_KEYS) do
        if src[k] ~= nil then payload[k] = src[k] end
    end
    local serialized = ser:Serialize(payload)
    local compressed = def:CompressDeflate(serialized, { level = 7 })
    if not compressed then return nil, "Compression failed." end
    return EXPORT_PREFIX .. def:EncodeForPrint(compressed)
end

-- Per-ability tables filtered on selective export (channel is global, dropped).
local ABILITY_KEYED = {
    warnEnabled = true, warnOverride = true,
    countdownEnabled = true, countdownOverride = true,
    showAllBosses = true, expandedSpells = true, customAuras = true,
}

-- Export only selected instances. selected = { [instanceName]=true }.
function CCS.ExportProfileFiltered(profileName, selected)
    local ser, def = getLibs()
    if not ser or not def then return nil, "Missing LibSerialize/LibDeflate." end
    if not db then return nil, "No database." end

    profileName = profileName or CCS.GetProfileName()
    local src = (profileName == CCS.GetProfileName()) and db.profile or (db.sv.profiles and db.sv.profiles[profileName])
    if not src then return nil, "Profile not found." end

    local map = CCS.BuildKeyInstanceMap()
    -- bossKey -> instance, so bossKey-keyed tables filter too.
    local bossInstance = {}
    for _, season in ipairs(CCS.SEASON_ORDER) do
        for _, entry in ipairs(CCS.SeasonRaids[season] or {}) do
            if entry.bossKey and entry.raid then bossInstance[entry.bossKey] = entry.raid end
        end
        for _, dungeon in ipairs(CCS.SeasonDungeons[season] or {}) do
            local data = dungeon.data()
            if data then
                for _, entry in ipairs(data) do
                    if entry.bossKey then bossInstance[entry.bossKey] = dungeon.label end
                end
            end
        end
    end

    local function keyIncluded(k)
        local info = map[k]
        if info then return selected[info.instance] end
        -- Strip a trigger suffix (@stack/@remove) and retry against the ability map.
        local ck = CCS.BaseKey and CCS.BaseKey(k)
        if ck and ck ~= k and map[ck] then return selected[map[ck].instance] end
        -- Maybe a bossKey or custom-aura key (ccs::user::<bossKey>::id).
        if bossInstance[k] then return selected[bossInstance[k]] end
        if ck and bossInstance[ck] then return selected[bossInstance[ck]] end
        return false
    end

    local payload = { name = profileName }
    local any = false
    for tbl in pairs(ABILITY_KEYED) do
        local srcTbl = src[tbl]
        if type(srcTbl) == "table" then
            local out = {}
            for k, v in pairs(srcTbl) do
                if keyIncluded(k) then out[k] = v; any = true end
            end
            if next(out) then payload[tbl] = out end
        end
    end
    if not any then return nil, "Nothing selected (or no settings on those instances)." end

    local serialized = ser:Serialize(payload)
    local compressed = def:CompressDeflate(serialized, { level = 7 })
    if not compressed then return nil, "Compression failed." end
    return EXPORT_PREFIX .. def:EncodeForPrint(compressed)
end

-- Decode + validate an import string (no writes). Returns payload or nil+error.
function CCS.DecodeProfile(str)
    local ser, def = getLibs()
    if not ser or not def then return nil, "Missing LibSerialize/LibDeflate." end
    if type(str) ~= "string" then return nil, "No import string." end

    str = str:gsub("%s+", "")  -- tolerate stray whitespace/newlines from pasting
    local prefix = str:sub(1, #EXPORT_PREFIX)
    if prefix ~= EXPORT_PREFIX then
        return nil, "Not a Custom Countdown Sounds profile string."
    end

    local body = str:sub(#EXPORT_PREFIX + 1)
    local decoded = def:DecodeForPrint(body)
    if not decoded then return nil, "String is corrupt (decode failed)." end
    local decompressed = def:DecompressDeflate(decoded)
    if not decompressed then return nil, "String is corrupt (decompress failed)." end

    local ok, payload = ser:Deserialize(decompressed)
    if not ok or type(payload) ~= "table" then return nil, "String is corrupt (bad data)." end

    -- Every field must be a table (or channel string); reject anything else.
    local clean = { name = type(payload.name) == "string" and payload.name or "Imported" }
    for k in pairs(EXPORT_KEYS) do
        local v = payload[k]
        if k == "channel" then
            if type(v) == "string" then clean.channel = v end
        elseif type(v) == "table" then
            clean[k] = v
        end
    end
    return clean
end

-- Write a payload into a profile (created if new), then switch to it.
function CCS.ImportProfile(payload, targetName)
    if not db then return false, "No database." end
    if type(payload) ~= "table" then return false, "Nothing to import." end
    targetName = targetName or payload.name or "Imported"

    db:SetProfile(targetName)          -- creates it if new, and makes it active
    db:ResetProfile()                  -- replace: start from a clean profile
    local p = CCS.GetProfile()
    for k in pairs(EXPORT_KEYS) do
        if k == "channel" then
            if payload.channel then p.channel = payload.channel end
        elseif payload[k] then
            p[k] = payload[k]
        end
    end

    if CCS.SyncCustomAuras then CCS.SyncCustomAuras() end
    if CCS.MigrateSoundNames then CCS.MigrateSoundNames() end
    if CCS._onProfileChange then CCS._onProfileChange() end
    -- Old strings may carry a font field; ignored (addon ships its own).
    return true
end

-- Stamp entries with dungeon colour, return combined list.
local function combineDungeons(onlyKey)
    local out = {}
    for _, dungeon in ipairs(CCS.MplusDungeons) do
        if not onlyKey or dungeon.key == onlyKey then
            local data = dungeon.data()
            if data then
                for _, entry in ipairs(data) do
                    entry._color = dungeon.color
                    out[#out + 1] = entry
                end
            end
        end
    end
    return out
end

local function applyModule()
    local m = (db and db.char.module) or "raid"
    if not CCS.MPLUS_ENABLED and m == "mplus" then
        if db then db.char.module = "raid" end
        m = "raid"
    end
    if m == "mplus" and CCS.MPLUS_ENABLED then
        local key = (db and db.char.activeDungeon) or "__all__"
        if key ~= "__all__" then

            local single = combineDungeons(key)
            if #single > 0 then
                CCS_Spells = single
                return
            end
            -- Stored dungeon gone; fall through to all.
            if db then db.char.activeDungeon = "__all__" end
        end
        CCS_Spells = combineDungeons(nil)
    else
        local raidKey = (db and db.char.activeRaid) or "__all__"
        if raidKey == "__all__" then
            CCS_Spells = CCS_Spells_Raid
        else
            local filtered = {}
            for _, entry in ipairs(CCS_Spells_Raid) do
                if entry.raid == raidKey then
                    filtered[#filtered + 1] = entry
                end
            end
            -- Stored raid gone; reset.
            if #filtered == 0 then
                if db then db.char.activeRaid = "__all__" end
                CCS_Spells = CCS_Spells_Raid
            else
                CCS_Spells = filtered
            end
        end
    end
end

CCS.ApplyModule = applyModule

function CCS.SetDungeon(key)
    if not db or not CCS.MPLUS_ENABLED then return end
    if key ~= "__all__" then
        local valid = false
        for _, dungeon in ipairs(CCS.MplusDungeons) do
            if dungeon.key == key then valid = true; break end
        end
        if not valid then
            print("|cffff5555CCS:|r Unknown dungeon '" .. tostring(key) .. "'.")
            return
        end
    end
    db.char.activeDungeon = key
    applyModule()
    CCS.RefreshAll()
    if CCS._fullRebuild then CCS._fullRebuild() end
end

function CCS.GetActiveDungeon()
    return (db and db.char.activeDungeon) or "__all__"
end

-- Ordered list of unique raid names.
function CCS.GetRaidList()
    local seen = {}
    local list = {}
    for _, entry in ipairs(CCS_Spells_Raid) do
        if entry.raid and not seen[entry.raid] then
            seen[entry.raid] = true
            list[#list + 1] = entry.raid
        end
    end
    return list
end

function CCS.GetActiveRaid()
    return (db and db.char.activeRaid) or "__all__"
end

function CCS.SetRaid(name)
    if not db then return end
    if name ~= "__all__" then
        local valid = false
        for _, entry in ipairs(CCS_Spells_Raid) do
            if entry.raid == name then valid = true; break end
        end
        if not valid then
            print("|cffff5555CCS:|r Unknown raid '" .. tostring(name) .. "'.")
            return
        end
    end
    db.char.activeRaid = name
    applyModule()
    CCS.RefreshAll()
    if CCS._fullRebuild then CCS._fullRebuild() end
end

function CCS.SetModule(name)
    if name ~= "raid" and name ~= "mplus" then
        print("|cffff5555CCS:|r Unknown module '" .. name .. "'. Use 'raid' or 'mplus'.")
        return
    end
    if name == "mplus" and not CCS.MPLUS_ENABLED then
        print("|cffff5555CCS:|r Mythic+ module is not enabled.")
        return
    end
    if not db then return end
    db.char.module = name
    applyModule()
    -- No RefreshAll here: sound registration is driven by the physical instance
    -- (see registerAll), not the viewed module, so switching tabs can't change
    -- what's registered. Only the UI needs to update.
    if CCS._fullRebuild then CCS._fullRebuild() end
end

function CCS.GetModule()
    if not CCS.MPLUS_ENABLED then return "raid" end
    return (db and db.char.module) or "raid"
end

function CCS.GetCustomTimerOverride()
    return CCS.GetChar().customTimerOverride == true
end

function CCS.SetCustomTimerOverride(val)
    CCS.GetChar().customTimerOverride = val
end

--------------------------------------------------
-- Extra aura triggers
--------------------------------------------------
-- Stack/remove triggers stored under suffixed keys (key@stack, key@remove).

-- Triggers with a sub-row ("apply" is the base ability, excluded).
CCS.EXTRA_EVENTS = { "stack", "remove" }
CCS.EVENT_SUFFIX = { apply = "", stack = "@stack", remove = "@remove" }
-- Display names for the trigger sub-rows.
CCS.EVENT_LABEL  = { apply = "Aura Applied", stack = "Stack Gain", remove = "Aura Removed" }
-- Sub-row tints: stack faint blue, remove faint red.
CCS.EVENT_COLOR  = { apply = "|cffabb4bc", stack = "|cffa6b7c6", remove = "|cffc6a6a6" }

-- Which unit an ability's aura is watched on. "player" is the default (absent
-- from data = player). The dropdown offers these in order.
CCS.UNIT_ORDER = { "player", "target", "focus",
                   "boss1", "boss2", "boss3", "boss4",
                   "boss5", "boss6", "boss7", "boss8" }
CCS.UNIT_LABEL = {
    player = "Player", target = "Target", focus = "Focus",
    boss1 = "Boss1", boss2 = "Boss2", boss3 = "Boss3", boss4 = "Boss4",
    boss5 = "Boss5", boss6 = "Boss6", boss7 = "Boss7", boss8 = "Boss8",
}
-- Ability-name colour by unit: player yellow (default), target/focus orange,
-- boss1-8 red. CCS.UnitNameColor(unit) returns the code (nil = leave default).
CCS.UNIT_NAME_COLOR = { target = "|cffff9d5c", focus = "|cffff9d5c" }
for i = 1, 8 do CCS.UNIT_NAME_COLOR["boss" .. i] = "|cffff5555" end
function CCS.UnitNameColor(unit)
    -- Multi-unit: colour by highest severity (boss > target/focus > player).
    if type(unit) == "table" then
        local best
        for _, u in ipairs(unit) do
            local c = CCS.UNIT_NAME_COLOR[u]
            if c == "|cffff5555" then return c end  -- boss red wins outright
            if c then best = c end
        end
        return best
    end
    if not unit or unit == "player" then return nil end
    return CCS.UNIT_NAME_COLOR[unit]
end

-- Tooltip line: "Aura on <Unit>" with "Aura on" light green and the unit name
-- in its severity colour (player yellow, target/focus orange, boss red).
CCS.UNIT_TOOLTIP_LABEL = {
    player = "Player Frame", target = "Target Frame", focus = "Focus Frame",
    boss1 = "Boss Frame 1", boss2 = "Boss Frame 2", boss3 = "Boss Frame 3",
    boss4 = "Boss Frame 4", boss5 = "Boss Frame 5", boss6 = "Boss Frame 6",
    boss7 = "Boss Frame 7", boss8 = "Boss Frame 8",
}
function CCS.UnitTooltipLine(unit)
    local function one(u)
        local name = CCS.UNIT_TOOLTIP_LABEL[u] or u
        local col  = CCS.UNIT_NAME_COLOR[u] or "|cffffe14d"  -- player yellow
        return col .. name .. "|r"
    end
    local names
    if type(unit) == "table" and #unit > 0 then
        local t = {}
        for _, u in ipairs(unit) do t[#t + 1] = one(u) end
        names = table.concat(t, ", ")
    else
        names = one((type(unit) == "table") and "player" or (unit or "player"))
    end
    return "|cff88ff88Aura on|r " .. names
end

-- Trigger tooltip bodies.
CCS.EVENT_TIP = {
    apply  = "Play a sound when this ability's aura is applied to you.",
    stack  = "Play a sound when this ability's aura gains a stack on you.",
    remove = "Play a sound when this ability's aura is removed from you.",
}

-- Reveals the expand chevrons + sub-rows (visibility only).
function CCS.GetExtraAuraTriggers()
    -- Always on where the client API supports stack/removal.
    if CCS.SupportsAuraTriggers and not CCS.SupportsAuraTriggers() then
        return false
    end
    return true
end

-- Trigger key has a sound set (ticked or overridden). Stays visible if so.
function CCS.HasTriggerConfig(triggerKey)
    if not triggerKey then return false end
    local p = CCS.GetProfile()
    return p.warnEnabled[triggerKey] == true or p.warnOverride[triggerKey] ~= nil
end

local VALID_CHANNELS = { Master = true, Music = true, SFX = true, Ambience = true, Dialog = true }
--------------------------------------------------
-- Audio channels
--------------------------------------------------
-- Output channels -> their volume + enable CVars.
local CHANNEL_CVARS = {
    Master   = { vol = "Sound_MasterVolume",   on = "Sound_EnableAllSound" },
    SFX      = { vol = "Sound_SFXVolume",       on = "Sound_EnableSFX"      },
    Music    = { vol = "Sound_MusicVolume",     on = "Sound_EnableMusic"    },
    Ambience = { vol = "Sound_AmbienceVolume",  on = "Sound_EnableAmbience" },
    Dialog   = { vol = "Sound_DialogVolume",    on = "Sound_EnableDialog"   },
}

-- Status of a channel: enabled (bool) and volume percent (0-100 integer).
-- "enabled" folds in the master switch, since a channel is only audible when
-- master sound is also on. Master's own volume still scales the final loudness,
-- but we report the channel's own slider so the number matches what the user
-- sees in WoW's audio panel.
function CCS.GetChannelStatus(channel)
    channel = channel or CCS.GetChannel()
    local map = CHANNEL_CVARS[channel]
    if not map then return true, 100 end
    local function cvBool(name)
        local v = GetCVar and GetCVar(name)
        return v ~= nil and v ~= "0"
    end
    local function cvNum(name)
        return tonumber(GetCVar and GetCVar(name)) or 1
    end
    local masterOn = cvBool("Sound_EnableAllSound")
    local chanOn   = (channel == "Master") or cvBool(map.on)
    local enabled  = masterOn and chanOn
    local pct      = math.floor(cvNum(map.vol) * 100 + 0.5)
    return enabled, pct
end

-- Set a channel's volume (0-1) and toggle. Master's switch is Sound_EnableAllSound.
-- These are ordinary (non-protected) CVars, so they only fail in combat, which
-- the UI guards against.
function CCS.SetChannelVolume(channel, v)
    local map = CHANNEL_CVARS[channel or CCS.GetChannel()]
    if not map or not SetCVar then return end
    v = math.max(0, math.min(1, v or 0))
    SetCVar(map.vol, tostring(v))
end

function CCS.SetChannelEnabled(channel, on)
    channel = channel or CCS.GetChannel()
    local map = CHANNEL_CVARS[channel]
    if not map or not SetCVar then return end
    -- Master uses the global "all sound" switch.
    local cvar = (channel == "Master") and "Sound_EnableAllSound" or map.on
    SetCVar(cvar, on and "1" or "0")
end

function CCS.GetChannel() return CCS.GetProfile().channel or "Master" end
function CCS.SetChannel(v)
    if VALID_CHANNELS[v] then CCS.GetProfile().channel = v end
end

--------------------------------------------------
-- Window and view settings
--------------------------------------------------
function CCS.GetScale() return CCS.GetChar().scale or 1.0 end
function CCS.SetScale(v)
    if type(v) == "number" then
        CCS.GetChar().scale = math.max(0.75, math.min(2.0, v))
    end
end

-- Global aura-sound throttle (seconds). Passed to AddAuraSound so the client
-- won't replay the same aura's sound more often than this. 0 = no limit.
function CCS.GetThrottle()
    local v = CCS.GetChar().throttleSeconds
    return type(v) == "number" and v or 0
end
function CCS.SetThrottle(v)
    if type(v) ~= "number" then return end
    CCS.GetChar().throttleSeconds = math.max(0, math.min(5, v))
    CCS.RefreshSounds()   -- re-register so the new throttle takes effect
end

function CCS.GetShowAllBoss(bossKey)
    if not bossKey then return false end
    return CCS.GetProfile().showAllBosses[bossKey] == true
end

function CCS.SetShowAllBoss(bossKey, val)
    if not bossKey then return end
    CCS.GetProfile().showAllBosses[bossKey] = val or nil
    CCS.RefreshSounds()
end

--------------------------------------------------
-- Spell expansion and visibility
--------------------------------------------------
-- Per-spell expansion: shows the apply/stack/remove sub-rows for one ability.
function CCS.IsSpellExpanded(key)
    if not key then return false end
    local t = CCS.GetProfile().expandedSpells
    return t and t[key] == true
end

function CCS.SetSpellExpanded(key, val)
    if not key then return end
    local p = CCS.GetProfile()
    p.expandedSpells = p.expandedSpells or {}
    p.expandedSpells[key] = val or nil
end

-- opt-in = at least one warn/countdown tick is on. a chosen sound alone
-- doesn't count, an unticked ability stays hidden.
function CCS.IsAbilityOptedIn(key)
    if not key then return false end
    local p = CCS.GetProfile()

    -- A chosen sound counts as opting in on its own. Unticking a box should not
    -- make the row vanish while the user's sound choice is still sitting on it;
    -- it only leaves once the sound is back to default as well.
    if p.warnEnabled[key] == true or p.warnOverride[key] ~= nil then return true end
    local ce = p.countdownEnabled[key]
    if ce and (ce.H == true or ce.M == true) then return true end
    local co = p.countdownOverride[key]
    if co and (co.H ~= nil or co.M ~= nil) then return true end

    -- Same for a sound set on only a stack or removal trigger.
    for _, event in ipairs(CCS.EXTRA_EVENTS) do
        local vKey = key .. CCS.EVENT_SUFFIX[event]
        if p.warnEnabled[vKey] == true or p.warnOverride[vKey] ~= nil then return true end
    end
    return false
end

-- Advanced abilities are visible if the boss's "Show non-default" is on
-- OR if the user has opted them in (any tick or chosen sound).
-- Non-advanced abilities are always active.
function CCS.IsAbilityActive(abilityKey)
    if not abilityKey then return true end

    local function scan(entries)
        for _, entry in ipairs(entries) do
            if entry.abilities then
                for _, ab in ipairs(entry.abilities) do
                    if ab.key == abilityKey then
                        if ab.advanced
                           and not CCS.GetShowAllBoss(entry.bossKey)
                           and not CCS.IsAbilityOptedIn(abilityKey) then
                            return false
                        end
                        return true
                    end
                end
            end
        end
        return nil  -- not found in this set
    end

    for _, season in ipairs(CCS.SEASON_ORDER) do
        local r = scan(CCS.SeasonRaids[season] or {})
        if r ~= nil then return r end
    end
    for _, season in ipairs(CCS.SEASON_ORDER) do
        for _, dungeon in ipairs(CCS.SeasonDungeons[season] or {}) do
            local data = dungeon.data()
            if data then
                local r = scan(data)
                if r ~= nil then return r end
            end
        end
    end
    return true
end

--------------------------------------------------
-- Profile data accessors
--------------------------------------------------

function CCS.isWarnEnabled(key)
    return CCS.GetProfile().warnEnabled[key] == true
end

function CCS.SetWarnEnabled(key, val)
    CCS.GetProfile().warnEnabled[key] = val
end

function CCS.GetWarnOverride(key)
    return CCS.GetProfile().warnOverride[key]
end

function CCS.SetWarnOverride(key, soundKey)
    CCS.GetProfile().warnOverride[key] = soundKey
end

-- Sound defaults from data fields. warn = soundH/soundM (or [1] of a pair);
-- countdown = [2] of the pair (soundM for M, else soundH).
function CCS.WarnDefault(ability)
    local s = ability.soundH or ability.soundM
    if type(s) == "table" then return s[1] end
    return s
end

-- 12.1.5 capped aura sound files at 5 seconds, so any countdown timer of 5.5s
-- or longer can no longer play. On that patch (and later) treat such long
-- countdown defaults as absent, so they drop out of the UI and never register,
-- without having to edit every data file. Pre-12.1.5 builds are unaffected.
local _capCountdowns = CCS.IsForever or (tocVersion or 0) >= 120105
local function countdownTooLong(key)
    if type(key) ~= "string" then return false end
    local whole, frac = key:match("^file:(%d+),?(%d*)s")
    if not whole then return false end
    local secs = tonumber(whole) + ((frac ~= "" and tonumber("0." .. frac)) or 0)
    return secs >= 5.5
end

function CCS.CountdownDefault(ability, diff)
    local s = (diff == "M") and ability.soundM or ability.soundH
    if type(s) == "table" then
        local cd = s[2]
        if _capCountdowns and countdownTooLong(cd) then return nil end
        return cd
    end
    return nil
end

function CCS.IsCDEnabled(key, diff)
    local t = CCS.GetProfile().countdownEnabled[key]
    return t and t[diff] == true or false
end

function CCS.SetCDEnabled(key, diff, val)
    local p = CCS.GetProfile()
    p.countdownEnabled[key] = p.countdownEnabled[key] or {}
    p.countdownEnabled[key][diff] = val
end

function CCS.GetCountdownOverride(key, diff)
    local t = CCS.GetProfile().countdownOverride[key]
    return t and t[diff] or nil
end

function CCS.SetCountdownOverride(key, diff, soundKey)
    local p = CCS.GetProfile()
    p.countdownOverride[key] = p.countdownOverride[key] or {}
    p.countdownOverride[key][diff] = soundKey
end

-- Iterate abilities for a module. cb(ability, isMplus, bossKey).
-- Iterate abilities for a module. cb(ability, isMplus, bossKey). Scoped to the
-- active tab: "__all__" walks the whole module, otherwise only the selected
-- raid (by name) or dungeon (by key), so bulk actions affect just that instance.
local function iterateModuleSpells(module, fn)
    if module == "raid" then
        local activeRaid = (db and db.char.activeRaid) or "__all__"
        for _, entry in ipairs(CCS_Spells_Raid) do
            if entry.abilities and (activeRaid == "__all__" or entry.raid == activeRaid) then
                for _, ability in ipairs(entry.abilities) do fn(ability, false, entry.bossKey) end
            end
        end
    elseif module == "mplus" then
        local activeDungeon = (db and db.char.activeDungeon) or "__all__"
        for _, dungeon in ipairs(CCS.MplusDungeons) do
            if activeDungeon == "__all__" or dungeon.key == activeDungeon then
                local data = dungeon.data()
                if data then
                    for _, entry in ipairs(data) do
                        if entry.abilities then
                            for _, ability in ipairs(entry.abilities) do fn(ability, true, entry.bossKey) end
                        end
                    end
                end
            end
        end
    end
end

local function fieldHasWarn(f)
    if f == nil then return false end
    if type(f) == "table" then return f[1] ~= nil end
    return true
end

-- Advanced abilities are only bulk-touchable when visible.
local function abilityVisibleForBulk(ability, bossKey)
    if not ability.advanced then return true end
    if CCS.GetShowAllBoss(bossKey) then return true end
    return CCS.IsAbilityOptedIn(ability.key)
end

-- Bulk warns: only visible abilities. Enable needs a default/override.
function CCS.SetAllWarn(val, module)
    module = module or CCS.GetModule()
    local p = CCS.GetProfile()
    iterateModuleSpells(module, function(ability, _, bossKey)
        if not abilityVisibleForBulk(ability, bossKey) then return end
        local hasDefault  = fieldHasWarn(ability.soundH) or fieldHasWarn(ability.soundM)
        local hasOverride = p.warnOverride[ability.key] ~= nil
        local currentlyOn = p.warnEnabled[ability.key] == true
        if val then
            if hasDefault or hasOverride then
                p.warnEnabled[ability.key] = true
            end
        elseif hasDefault or hasOverride or currentlyOn then
            p.warnEnabled[ability.key] = false
        end

        -- Trigger sub-rows have their own keys; handle them too.
        if CCS.SupportsAuraTriggers() then
            for _, event in ipairs(CCS.EXTRA_EVENTS) do
                local vKey     = ability.key .. CCS.EVENT_SUFFIX[event]
                local vDefault = CCS.GetEventDefault(ability, event) ~= nil
                local vOver    = p.warnOverride[vKey] ~= nil
                local vOn      = p.warnEnabled[vKey] == true
                if val then
                    if vDefault or vOver then p.warnEnabled[vKey] = true end
                elseif vDefault or vOver or vOn then
                    p.warnEnabled[vKey] = false
                end
            end
        end
    end)
end

-- Bulk enable/disable countdowns.
function CCS.SetAllCD(val, module)
    module = module or CCS.GetModule()
    local p = CCS.GetProfile()
    iterateModuleSpells(module, function(ability, isMplus, bossKey)
        if not abilityVisibleForBulk(ability, bossKey) then return end
        local function hasDefault(diff)
            return CCS.CountdownDefault(ability, diff) ~= nil
        end
        local function hasOverride(diff)
            return p.countdownOverride[ability.key] and p.countdownOverride[ability.key][diff] ~= nil
        end
        local function currentlyOn(diff)
            return p.countdownEnabled[ability.key] and p.countdownEnabled[ability.key][diff] == true
        end
        local function apply(diff)
            if val then
                if hasDefault(diff) or hasOverride(diff) then
                    p.countdownEnabled[ability.key] = p.countdownEnabled[ability.key] or {}
                    p.countdownEnabled[ability.key][diff] = true
                end
            elseif hasDefault(diff) or hasOverride(diff) or currentlyOn(diff) then
                p.countdownEnabled[ability.key] = p.countdownEnabled[ability.key] or {}
                p.countdownEnabled[ability.key][diff] = false
            end
        end
        if isMplus then
            apply("M")
        else
            apply("H")
            if not CCS.IsForever then apply("M") end   -- one difficulty there
        end
    end)
end

-- "all_on" / "all_off" / "mixed" for bulk warns.
function CCS.GetBulkWarnState(module)
    module = module or CCS.GetModule()
    local p = CCS.GetProfile()
    local seen, onCount = 0, 0
    iterateModuleSpells(module, function(ability, _, bossKey)
        if not abilityVisibleForBulk(ability, bossKey) then return end
        local hasDefault  = fieldHasWarn(ability.soundH) or fieldHasWarn(ability.soundM)
        local hasOverride = p.warnOverride[ability.key] ~= nil
        local currentlyOn = p.warnEnabled[ability.key] == true
        if not hasDefault and not hasOverride and not currentlyOn then return end
        seen = seen + 1
        if currentlyOn then onCount = onCount + 1 end
    end)
    if seen == 0 or onCount == 0 then return "all_off" end
    if onCount == seen then return "all_on" end
    return "mixed"
end

-- Same, for countdowns.
function CCS.GetBulkCDState(module)
    module = module or CCS.GetModule()
    local p = CCS.GetProfile()
    local seen, onCount = 0, 0
    iterateModuleSpells(module, function(ability, isMplus, bossKey)
        if not abilityVisibleForBulk(ability, bossKey) then return end
        local function hasDefault(diff)
            return CCS.CountdownDefault(ability, diff) ~= nil
        end
        local function hasOverride(diff)
            return p.countdownOverride[ability.key] and p.countdownOverride[ability.key][diff] ~= nil
        end
        local function isEnabled(diff)
            return p.countdownEnabled[ability.key] and p.countdownEnabled[ability.key][diff] == true
        end
        local diffs = isMplus and {"M"} or CCS.IsForever and {"H"} or {"H", "M"}
        for _, d in ipairs(diffs) do
            if hasDefault(d) or hasOverride(d) or isEnabled(d) then
                seen = seen + 1
                if isEnabled(d) then onCount = onCount + 1 end
            end
        end
    end)
    if seen == 0 or onCount == 0 then return "all_off" end
    if onCount == seen then return "all_on" end
    return "mixed"
end




--------------------------------------------------
-- Sound resolution
--------------------------------------------------

-- Dedupe resolve-failure warnings (print each once).
local _warnedResolveFailures = {}
local function warnResolveFailure(kind, soundKey, abilityKey)
    local k = abilityKey .. "|" .. tostring(soundKey) .. "|" .. kind
    if _warnedResolveFailures[k] then return end
    _warnedResolveFailures[k] = true
    if kind == "warn" then
        print("|cffff9900CCS:|r Warning — could not resolve sound '" .. tostring(soundKey) .. "' for " .. abilityKey)
    else
        print("|cffff9900CCS:|r Warning — could not resolve countdown sound '" .. tostring(soundKey) .. "' for " .. abilityKey)
    end
end

local function resolveAbilitySounds(ability, diff)
    local paths = {}

    if CCS.isWarnEnabled(ability.key) then
        local warnKey = CCS.GetWarnOverride(ability.key) or CCS.WarnDefault(ability)
        if warnKey then
            local p = CCS.ResolvePath(warnKey)
            if p then
                paths[#paths + 1] = p
            else
                warnResolveFailure("warn", warnKey, ability.key)
            end
        end
    end

    if CCS.IsCDEnabled(ability.key, diff) then
        local defaultCD = CCS.CountdownDefault(ability, diff)
        -- Overrides play regardless of manual mode (which only gates editing).
        local cdKey = CCS.GetCountdownOverride(ability.key, diff) or defaultCD
        if cdKey then
            local p = CCS.ResolvePath(cdKey)
            if p then
                paths[#paths + 1] = p
            else
                warnResolveFailure("cd", cdKey, ability.key)
            end
        end
    end

    return #paths > 0 and paths or nil
end

--------------------------------------------------
-- Aura Registration
--------------------------------------------------

-- Aura-sound API (12.1+): C_UnitAuras.AddAuraSound(trigger, sound).
local removeAuraSound = C_UnitAuras.RemoveAuraSound

-- apply uses the base key; stack/remove use key@stack / key@remove.
-- Bundled fonts: bold for large headings, regular elsewhere.
CCS.MEDIA_DIR    = "Interface\\AddOns\\CustomCountdownSounds\\media\\"
CCS.FONT_DIR     = "Interface\\AddOns\\CustomCountdownSounds\\fonts\\"
CCS.FONT_REGULAR = CCS.FONT_DIR .. "Expressway.ttf"
CCS.FONT_BOLD    = CCS.FONT_DIR .. "Expressway Bold.ttf"

-- Warm the font cache early: setting the faces on a throwaway fontstring forces
-- WoW to load them, so later SetFont calls (e.g. dropdown rows) don't fail the
-- first time a menu opens before the glyphs are ready.
do
    local warm = UIParent:CreateFontString(nil, "BACKGROUND")
    warm:SetFont(CCS.FONT_REGULAR, 12, "")
    warm:SetFont(CCS.FONT_BOLD, 12, "")
    warm:Hide()
end

-- Strip a variant suffix to get back the base ability key.
function CCS.BaseKey(key)
    if type(key) ~= "string" then return key end
    return (key:gsub("@%a+$", ""))
end

-- Default warn sound authored for an extra aura event, if any. Data files can
-- set soundStack / soundRemove alongside soundM, e.g.
--   { key = "x", label = "X", privateID = 123,
--     soundM = "file:warn", soundStack = "file:stack" }
-- A table is accepted for symmetry with soundM but only its warn slot is used,
-- since a countdown makes no sense on a stack or removal trigger.
function CCS.GetEventDefault(ability, event)
    if not ability then return nil end
    -- Written out rather than "cond and x or y": that idiom falls through to y
    -- whenever x is nil, which made a missing soundStack pick up soundRemove.
    local s
    if     event == "stack"  then s = ability.soundStack
    elseif event == "remove" then s = ability.soundRemove end
    if type(s) == "table" then return s[1] end
    return s
end

-- The whole rule for whether a trigger sub-row is listed, in one place:
-- its spell is open, the user gave it a sound, or the data file ships one.
-- That last case mirrors ordinary abilities, where a built-in sound makes the
-- row visible and extras stay hidden until configured.
function CCS.ShouldShowTrigger(ability, event)
    if not ability then return false end
    if CCS.GetExtraAuraTriggers() and CCS.IsSpellExpanded(ability.key) then return true end
    if CCS.HasTriggerConfig(ability.key .. CCS.EVENT_SUFFIX[event]) then return true end
    if ability.advanced then return false end
    return CCS.GetEventDefault(ability, event) ~= nil
end

-- Build the stand-in ability table a stack/remove sub-row registers under.
-- Its authored default (if any) is passed as soundM so the existing warn
-- resolution and dropdown logic pick it up with no special-casing.
function CCS.MakeEventAbility(ability, event)
    return {
        key       = ability.key .. CCS.EVENT_SUFFIX[event],
        label     = ability.label,
        privateID = ability.privateID,
        soundM    = CCS.GetEventDefault(ability, event),
        advanced  = ability.advanced,
        _event    = event,
        _parent   = ability,   -- registration always happens via the parent
    }
end

-- ONLY PLACE that knows the real API shape:
--     C_UnitAuras.AddAuraSound(trigger, sound)
-- trigger is an Enum.UnitAuraSoundTrigger value; sound carries the
-- unit/spell/file/channel.
local TRIGGER = {
    apply  = Enum.UnitAuraSoundTrigger.Added,
    stack  = Enum.UnitAuraSoundTrigger.ApplicationsIncreased,
    remove = Enum.UnitAuraSoundTrigger.Removed,
}

-- Kept for callers/other addons; always true on 12.1+.
function CCS.SupportsAuraTriggers()
    return true
end

local function callAddAuraSound(unitToken, spellID, path, channel, event)
    local sound = {
        unitToken     = unitToken,
        spellID       = spellID,
        soundFileName = path,
        outputChannel = channel,
    }
    -- Optional 12.x throttle: minimum gap before this aura's sound replays.
    local throttle = CCS.GetThrottle and CCS.GetThrottle() or 0
    if throttle > 0 then sound.throttleSeconds = throttle end
    local trigger = TRIGGER[event or "apply"]
    if CCS._auraSoundLog then
        print(("|cffffff00CCS:|r spell=%s event=%s trigger=%s (%s)")
            :format(tostring(spellID), tostring(event or "apply"),
                    tostring(trigger), type(trigger)))
    end
    if trigger ~= nil then
        local ok, id = pcall(C_UnitAuras.AddAuraSound, trigger, sound)
        if CCS._auraSoundLog then
            print(("   -> AddAuraSound ok=%s id=%s"):format(tostring(ok), tostring(id)))
        end
        if ok and id then return id end
    elseif CCS._auraSoundLog then
        print("   -> no trigger value for that event; skipping")
    end
    return nil
end

local handles = {}
-- Pending work that hit combat/dead lockdown; flushPending() drains them later.
local pendingRefreshAll = false
local pendingRefreshKeys = {}

-- 12.x AddOn restriction state (Combat / Encounter). AddAuraSound stays blocked
-- while a restriction is active even after InCombatLockdown() reads false, which
-- is what produced the rare ADDON_ACTION_BLOCKED on long pulls. Track it from
-- ADDON_RESTRICTION_STATE_CHANGED.
local _restrictions = {}
local function restricted()
    return next(_restrictions) ~= nil
end

-- Protected aura-sound APIs are blocked during combat lockdown, while dead, and
-- while any AddOn restriction is active.
local function canRegister()
    if InCombatLockdown() then return false end
    if UnitIsDeadOrGhost("player") then return false end
    if restricted() then return false end
    return true
end

local function unregisterAbility(key)
    if not handles[key] then return end
    if not canRegister() then
        pendingRefreshAll = true
        return
    end
    for _, id in ipairs(handles[key]) do
        -- pcall'd because the signature has moved before; log failures under
        -- the debug flag so a silent one can't quietly accumulate sounds.
        local ok, err = pcall(removeAuraSound, id)
        if CCS._auraSoundLog then
            print(("|cffffff00CCS:|r remove id=%s ok=%s%s")
                :format(tostring(id), tostring(ok), ok and "" or (" " .. tostring(err))))
        end
    end
    handles[key] = nil
end

-- How many sound registrations we currently believe are live.
function CCS.CountHandles()
    local keys, ids = 0, 0
    for _, list in pairs(handles) do
        keys = keys + 1
        ids  = ids + #list
    end
    return keys, ids
end

-- Returns a flat list of spellIDs. privateID can be scalar, array, or {H=, M=}.
local function getPrivateIDs(ability, diff)
    local pid = ability.privateID
    if not pid then return {} end
    if type(pid) == "table" then
        if pid.H ~= nil or pid.M ~= nil then
            -- H/M split
            local val = pid[diff]
            if not val then return {} end
            if type(val) == "table" then return val end
            return {val}
        end
        -- plain array, same for both diffs
        return pid
    end
    return {pid}
end

local function registerAbility(ability, diff, bossKey)
    if not ability then return end
    -- A variant's sounds are registered as part of its parent's pass below.
    -- Registering one directly would bind it to the apply trigger under the
    -- variant's own key, so it would fire when the aura lands.
    if ability._event then return end
    if not canRegister() then
        pendingRefreshAll = true
        return
    end
    -- Advanced abilities are gated by "Show non-default" for their boss, or
    -- by the user having opted in (any tick or override set on the ability).
    if ability.advanced then
        if bossKey then
            if not CCS.GetShowAllBoss(bossKey) and not CCS.IsAbilityOptedIn(ability.key) then
                return
            end
        else
            if not CCS.IsAbilityActive(ability.key) then return end
        end
    end
    local ids = getPrivateIDs(ability, diff)
    if #ids == 0 then return end

    -- Pre-12.1 could only attach sounds to private auras; enforce that here.
    -- Register one event's sounds under its own storage key.
    local function registerEvent(evAbility, evKey, event)
        -- Clear old handles first, so a sound the user just turned off stops
        -- even when we bail out below with nothing to register.
        if handles[evKey] then unregisterAbility(evKey) end
        local paths = resolveAbilitySounds(evAbility, diff)
        if not paths or #paths == 0 then return end
        handles[evKey] = {}

        -- Which unit's aura to listen on. Absent = player (all existing data).
        local unit = ability.unit or "player"
        for _, spellID in ipairs(ids) do
            for _, path in ipairs(paths) do
                local id = callAddAuraSound(unit, spellID, path,
                                            CCS.GetChannel(), event)
                if id then
                    handles[evKey][#handles[evKey] + 1] = id
                end
            end
        end
    end

    -- apply: the ability's own key, so existing settings keep working.
    registerEvent(ability, ability.key, "apply")

    -- stack / remove: same spell IDs, separate keys, no built-in default sound
    -- (the user picks one), so only register when they've enabled it.
    for _, event in ipairs(CCS.EXTRA_EVENTS) do
        local vKey = ability.key .. CCS.EVENT_SUFFIX[event]
        if CCS.isWarnEnabled(vKey) then
            registerEvent(CCS.MakeEventAbility(ability, event), vKey, event)
        elseif handles[vKey] then
            unregisterAbility(vKey)
        end
    end
end

local function unregisterAll()
    for key in pairs(handles) do
        unregisterAbility(key)
    end
end

local function registerAll()
    local diff = getCurrentDifficulty()
    if not diff then return end
    local instType = getInstanceType()
    local zone     = getInstanceZone()

    -- Register only the current zone's sounds, across every season (so the
    -- season dropdown never affects what plays). entryInZone lets entries with
    -- no zoneID through, so unmarked data still registers.
    if instType == "raid" then
        for _, season in ipairs(CCS.SEASON_ORDER) do
            for _, entry in ipairs(CCS.SeasonRaids[season] or {}) do
                if entry.abilities and entryInZone(entry, zone) then
                    for _, ability in ipairs(entry.abilities) do
                        registerAbility(ability, diff, entry.bossKey)
                    end
                end
            end
        end
    elseif instType == "party" and CCS.MPLUS_ENABLED then
        for _, season in ipairs(CCS.SEASON_ORDER) do
            for _, dungeon in ipairs(CCS.SeasonDungeons[season] or {}) do
                -- Dungeon-level zone gate: a dungeon with a zoneID only registers
                -- in that instance; without one it loads in any mythic dungeon /
                -- keystone (default), matching the old behaviour.
                if not dungeon.zoneID or dungeon.zoneID == zone then
                    local data = dungeon.data()
                    if data then
                        for _, entry in ipairs(data) do
                            if entry.abilities and entryInZone(entry, zone) then
                                for _, ability in ipairs(entry.abilities) do
                                    registerAbility(ability, diff, entry.bossKey)
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end

--------------------------------------------------
-- Refresh queue
--------------------------------------------------

local function flushPending()
    if not canRegister() then
        C_Timer.After(1, flushPending)
        return
    end
    if pendingRefreshAll then
        pendingRefreshAll = false
        pendingRefreshKeys = {}
        unregisterAll()
        registerAll()
        -- Combat re-entered mid-call; retry.
        if pendingRefreshAll then
            C_Timer.After(1, flushPending)
        end
    else
        for key, entry in pairs(pendingRefreshKeys) do
            unregisterAbility(key)
            local diff = getCurrentDifficulty()
            if diff then registerAbility(entry.ability, diff, entry.bossKey) end
        end
        pendingRefreshKeys = {}
    end
end

--------------------------------------------------
-- Public API
--------------------------------------------------

function CCS.RefreshAbility(key, ability, bossKey)
    if not canRegister() then
        pendingRefreshKeys[key] = {ability = ability, bossKey = bossKey}
        return
    end
    unregisterAbility(key)
    local diff = getCurrentDifficulty()
    if diff then registerAbility(ability, diff, bossKey) end
end

function CCS.RefreshAll()
    if not canRegister() then
        pendingRefreshAll = true
        return
    end
    unregisterAll()
    registerAll()
end

-- Alias.
CCS.RefreshSounds = CCS.RefreshAll

function CCS.EnableAll()
    CCS.SetAllWarn(true)
    CCS.SetAllCD(true)
    CCS.RefreshAll()
end

function CCS.DisableAll()
    CCS.SetAllWarn(false)
    CCS.SetAllCD(false)
    CCS.RefreshAll()
end


--------------------------------------------------
-- Debug
--------------------------------------------------

function CCS.DebugProfile()
    local p = CCS.GetProfile()
    local diff = getCurrentDifficulty()
    print("|cffffff00CCS Debug — Profile:|r " .. CCS.GetProfileName() .. "  |cffaaaaaa(diff: " .. (diff or "none") .. ")|r")

    local warned, counted = 0, 0
    for _, entry in ipairs(CCS_Spells) do
        if entry.abilities then
            for _, ability in ipairs(entry.abilities) do
                local warnOn  = CCS.isWarnEnabled(ability.key)
                local warnOvr = CCS.GetWarnOverride(ability.key)
                local hOn     = CCS.IsCDEnabled(ability.key, "H")
                local mOn     = CCS.IsCDEnabled(ability.key, "M")
                local hOvr    = CCS.GetCountdownOverride(ability.key, "H")
                local mOvr    = CCS.GetCountdownOverride(ability.key, "M")
                if warnOn or warnOvr or hOn or mOn or hOvr or mOvr then
                    local parts = {}
                    if warnOn  then parts[#parts+1] = "|cff00ff00warn|r" end
                    if warnOvr then parts[#parts+1] = "|cffaaaaaarwarn=" .. warnOvr .. "|r" end
                    if hOn     then parts[#parts+1] = "|cff00ff00HC|r" end
                    if hOvr    then parts[#parts+1] = "|cffaaaaaaHC=" .. hOvr .. "|r" end
                    if mOn     then parts[#parts+1] = "|cff00ff00M|r" end
                    if mOvr    then parts[#parts+1] = "|cffaaaaaaM=" .. mOvr .. "|r" end
                    print("  " .. ability.key .. ": " .. table.concat(parts, "  "))
                    if warnOn then warned = warned + 1 end
                    if hOn or mOn then counted = counted + 1 end
                end
            end
        end
    end
    print("|cffaaaaaa  " .. warned .. " warn(s), " .. counted .. " countdown(s) enabled.|r")
end

function CCS.DebugSounds()
    local count = 0
    -- Show the zone the game reports, so data-file zoneIDs can be confirmed
    -- against reality (this is the instanceID, the 8th GetInstanceInfo return).
    local name, instType = GetInstanceInfo()
    print(("|cffffff00CCS Debug — Zone:|r %s  |cffaaaaaa(id %s, type %s)|r")
        :format(tostring(name), tostring(getInstanceZone()), tostring(instType)))
    print("|cffffff00CCS Debug — Registered Sounds:|r")
    for key, ids in pairs(handles) do
        print("  " .. key .. ": " .. #ids .. " handle(s) — " .. table.concat(ids, ", "))
        count = count + 1
    end
    if count == 0 then
        print("|cffaaaaaa  No sounds currently registered.|r")
    else
        print("|cffaaaaaa  " .. count .. " ability/abilities registered.|r")
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:RegisterEvent("PLAYER_UNGHOST")
eventFrame:RegisterEvent("PLAYER_ALIVE")
eventFrame:RegisterEvent("ENCOUNTER_END")
eventFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
eventFrame:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED")

local dbReady = false
local pendingEnterWorld = false

eventFrame:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        local name = ...
        if name ~= addonName then return end

        db = LibStub("AceDB-3.0"):New("CCS_DB", dbDefaults, true)
        ensureProfileTables(db.profile)
        applyModule()

        -- Migrate old per-char minimap fields.
        if db.char.minimapAngle ~= nil then
            db.char.minimap.minimapPos = db.char.minimapAngle
            db.char.minimapAngle = nil
        end
        if db.char.minimapHidden ~= nil then
            db.char.minimap.hide = db.char.minimapHidden
            db.char.minimapHidden = nil
        end

        -- move showAllBosses from db.char into the profile (one-shot), then
        -- clear the char store so profile switches aren't overwritten.
        if db.char.showAllBosses then
            local p = CCS.GetProfile()
            for k, v in pairs(db.char.showAllBosses) do
                if p.showAllBosses[k] == nil then p.showAllBosses[k] = v end
            end
            db.char.showAllBosses = nil
        end

        -- Custom auras belong to the profile, so the injected rows have to be
        -- rebuilt whenever the active profile changes under us.
        local function profileSwitched()
            ensureProfileTables(db.profile)
            if CCS.SyncCustomAuras then CCS.SyncCustomAuras() end
            if CCS.MigrateSoundNames then CCS.MigrateSoundNames() end
            CCS.RefreshAll()
            if CCS._onProfileChange then CCS._onProfileChange() end
        end
        db.RegisterCallback(CCS, "OnProfileChanged", profileSwitched)
        db.RegisterCallback(CCS, "OnProfileCopied",  profileSwitched)
        db.RegisterCallback(CCS, "OnProfileReset",   profileSwitched)

        if CCS.SyncCustomAuras then CCS.SyncCustomAuras() end
        if CCS.MigrateSoundNames then CCS.MigrateSoundNames() end
        dbReady = true
        CCS._ready = true
        self:UnregisterEvent("ADDON_LOADED")

        for _, fn in ipairs(CCS._onReadyQueue) do
            local ok, err = pcall(fn)
            if not ok then
                print("|cffff5555CCS:|r OnReady callback error: " .. tostring(err))
            end
        end
        CCS._onReadyQueue = {}

        if pendingEnterWorld then
            pendingEnterWorld = false
            if not canRegister() then
                pendingRefreshAll = true
            else
                unregisterAll()
                C_Timer.After(0, function()
                    if not canRegister() then
                        pendingRefreshAll = true
                    else
                        registerAll()
                    end
                end)
            end
        end

    elseif event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
        if not dbReady then
            pendingEnterWorld = true
            return
        end
        if not canRegister() then
            pendingRefreshAll = true
            return
        end
        unregisterAll()
        local instType = getInstanceType()
        if instType ~= "raid" and instType ~= "party" then
            return
        end
        -- One-frame delay so difficultyID is populated.
        C_Timer.After(0, function()
            if not canRegister() then
                pendingRefreshAll = true
            else
                registerAll()
            end
        end)

    elseif event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_UNGHOST" or event == "PLAYER_ALIVE" then
        if pendingRefreshAll or next(pendingRefreshKeys) then
            flushPending()
        end

    elseif event == "ADDON_RESTRICTION_STATE_CHANGED" then
        -- Authoritative signal for when protected calls become legal again.
        local rType, rState = ...
        local T = Enum and Enum.AddOnRestrictionType
        local S = Enum and Enum.AddOnRestrictionState
        if T and S and (rType == T.Combat or rType == T.Encounter) then
            if rState == S.Active then
                _restrictions[rType] = true
            elseif rState == S.Inactive then
                _restrictions[rType] = nil
                if not restricted() and (pendingRefreshAll or next(pendingRefreshKeys)) then
                    flushPending()
                end
            end
        end

    elseif event == "ENCOUNTER_END" then
        -- Sounds persist between pulls.
    end
end)