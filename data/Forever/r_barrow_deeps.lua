-- data/Forever/r_barrow_deeps.lua
-- Barrow Deeps (WoW: Forever, 10-player). Forever pool.
-- soundH = the one Forever difficulty (soundM kept the same), soundStack = Aura Stack, soundRemove = Aura Remove
--
-- privateID values are the debuff IDs seen on players in Forever logs
-- (Warcraft Logs Forever zone 3003, Dec 2026, up to 8 ranked kills per boss).
-- "logs N/M" = seen in N of M kills. Not verified as private auras yet.
-- No journal IDs (Forever's journal data is hidden).
-- Bosses are in encounter ID order (3483-3491).
-- No kills logged yet: Ravus and Darlissa, Del'lynar Songwood, Sonya Darkhollow.

-- WoW: Forever only.
if select(4, GetBuildInfo()) >= 100000 then return end

local R = "Barrow Deeps"

local entries = {
    {
        raid    = R,
        boss    = "Well of Sorrow",
        bossKey = "bd_well_of_sorrow",
        section = "|cff8ab4dcWell of Sorrow|r",
        abilities = {
            { key = "bd_power_overwhelming",        label = "Power Overwhelming",           privateID = 1293537,                soundH = "file:spread",                   soundM = "file:spread", }, -- logs 8/8, ~3 players, stacking, hurts you + everyone within 8yd
        },
    },
    {
        raid    = R,
        boss    = "Amethrax",
        bossKey = "bd_amethrax",
        section = "|cff93bce3Amethrax|r",
        abilities = {
            { key = "bd_unstable_amethyst",         label = "Unstable Amethyst",            privateID = 1306262,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, ~4 players per cast
            { key = "bd_geode_pulse",               label = "Geode Pulse",                  privateID = 1305867,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, raid-wide 5s
            { key = "bd_jagged_wounds",             label = "Jagged Wounds",                privateID = 1303673,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, tank, +50% Crystal Breaker damage
        },
    },
    { raid = R, boss = "Ravus and Darlissa",       bossKey = "bd_ravus_darlissa",  section = "|cff9bc4e8Ravus and Darlissa|r",       abilities = {} },
    {
        raid    = R,
        boss    = "Elder Tangleclaw",
        bossKey = "bd_tangleclaw",
        section = "|cff87b0daElder Tangleclaw|r",
        abilities = {
            { key = "bd_crushing_waters",           label = "Crushing Waters",              privateID = 1301177,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, 1 player, encased until the bubble breaks
        },
    },
    { raid = R, boss = "Del'lynar Songwood",       bossKey = "bd_dellynar",        section = "|cff85acd6Del'lynar Songwood|r",       abilities = {} },
    {
        raid    = R,
        boss    = "Khalith the Dreadspinner",
        bossKey = "bd_khalith",
        section = "|cff97c0e6Khalith the Dreadspinner|r",
        abilities = {
            { key = "bd_fixate",                    label = "Fixate",                       privateID = 1308207,                soundH = "file:fixate",                   soundM = "file:fixate", }, -- logs 8/8, 1 player, 20s
            { key = "bd_ruinous_blight",            label = "Ruinous Blight",               privateID = 1292328,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, raid-wide poison
        },
    },
    { raid = R, boss = "Sonya Darkhollow",         bossKey = "bd_sonya",           section = "|cff8cb6deSonya Darkhollow|r",         abilities = {} },
    {
        raid    = R,
        boss    = "Chillhowl",
        bossKey = "bd_chillhowl",
        section = "|cff8fb8e0Chillhowl|r",
        abilities = {
            { key = "bd_blizzard",                  label = "Blizzard",                     privateID = 1311628,                soundH = "file:move",                     soundM = "file:move", }, -- logs 8/8, standing in Blizzard, 10s
            { key = "bd_bitter_cold",               label = "Bitter Cold",                  privateID = 1302609,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, tank stacks
            { key = "bd_snowdrift",                 label = "Snowdrift",                    privateID = 1305338,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 6/8, ground
        },
    },
}

for _, e in ipairs(entries) do
    CCS_Spells_Raid_F[#CCS_Spells_Raid_F + 1] = e
end
