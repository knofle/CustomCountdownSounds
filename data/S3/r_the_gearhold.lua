-- data/S3/r_the_gearhold.lua
-- The Gearhold (12.2 raid). Season 3 pool. ALPHA, early PTR data.
-- soundH = Heroic, soundM = Mythic, soundStack = Aura Stack, soundRemove = Aura Remove
--
-- privateID values are the debuff IDs seen on players in Heroic PTR logs
-- (Warcraft Logs, Dec 2026, 10 of 11 kills). Journal: instance 1328, encounter 2910.
-- Not verified as private auras yet. No Mythic logs yet.
-- Left out: Innermost Fears Revealed (1325869, shows on every boss, see Worldcore),
-- Debilitating Venom (1295123, item effect).

-- 12.2+ only.
if select(4, GetBuildInfo()) < 120200 then return end

local entries = {
    {
        raid    = "The Gearhold",
        boss    = "Noctinaxx",
        bossKey = "noctinaxx",
        section = "|cff6fbfb3Noctinaxx|r",
        journalInstanceID = 1328,
        journalEncounterID = 2910,
        abilities = {
            { key = "gh_falling_fragments",         label = "Falling Fragments",            privateID = 1323564,                soundH = "file:move",                     soundM = "file:move", }, -- logs 10/10, 15s dot + 30% slow on several players, every ~60s
            { key = "gh_resonating_screech",        label = "Resonating Screech",           privateID = 1305849,                soundH = "file:damage",                   soundM = "file:damage", }, -- logs 10/10, everyone, ~10s breath then screech, every ~120s (too long for a 5s countdown)
            { key = "gh_discordant_ringing",        label = "Discordant Ringing",           privateID = 1328963,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, tanks, 90s stacking, +500% Sonic Blast damage
            { key = "gh_azerite_shards",            label = "Azerite Shards",               privateID = 1294385,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/10, raid dot 15s, one per crystal broken by Screech
            { key = "gh_azerite_surge",             label = "Azerite Surge",                privateID = 1323836,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, stacking +2% damage/healing buff from broken crystals, 25s
        },
    },
}

for _, e in ipairs(entries) do
    CCS_Spells_Raid_S3[#CCS_Spells_Raid_S3 + 1] = e
end
