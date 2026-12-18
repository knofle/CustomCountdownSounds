-- data/Forever/r_barrow_deeps.lua
-- Barrow Deeps (WoW: Forever, 10-player). Forever pool.
-- soundH = the one Forever difficulty (soundM kept the same), soundStack = Aura Stack, soundRemove = Aura Remove
--
-- privateID values are the debuff IDs seen on players in Forever logs
-- (Warcraft Logs Forever zone 3003, Dec 2026, up to 10 ranked kills per boss).
-- "logs N/M" = seen in N of M kills. Not verified as private auras yet.
-- No journal IDs (Forever's journal data is hidden).
-- Bosses are in encounter ID order (3483-3491).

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
    {
        raid    = R,
        boss    = "Ravus and Darlissa",
        bossKey = "bd_ravus_darlissa",
        section = "|cff9bc4e8Ravus and Darlissa|r",
        abilities = {
            { key = "bd_primal_attraction",         label = "Primal Attraction",            privateID = {1292375, 1292376},     soundH = "file:seduction",                soundM = "file:seduction", }, -- logs 10/10, ~3 players, forced to walk to your soulmate
            { key = "bd_out_with_a_bang",           label = "Out With a Bang",              privateID = {1292397, 1292407},     soundH = "file:out",                      soundM = "file:out", }, -- logs 10/10, ~4 players, 6s, hits players within 15yd and leaves a pool
            { key = "bd_wicked_discharge",          label = "Wicked Discharge",             privateID = 1292412,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, standing in a shadow pool
            { key = "bd_consecration",              label = "Consecration",                 privateID = 1280353,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/10, ~2 players, standing in Consecration
        },
    },
    {
        raid    = R,
        boss    = "Elder Tangleclaw",
        bossKey = "bd_tangleclaw",
        section = "|cff87b0daElder Tangleclaw|r",
        abilities = {
            { key = "bd_crushing_waters",           label = "Crushing Waters",              privateID = 1301177,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, 1 player, encased until the bubble breaks
        },
    },
    {
        raid    = R,
        boss    = "Del'lynar Songwood",
        bossKey = "bd_dellynar",
        section = "|cff85acd6Del'lynar Songwood|r",
        abilities = {
            { key = "bd_runic_tempest",             label = "Runic Tempest",                privateID = 1295651,                soundH = "file:spread",                   soundM = "file:spread", }, -- logs 10/10, ~3 players, 12s, hurts players within 5yd
            { key = "bd_time_stop",                 label = "Time Stop",                    privateID = 1297966,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, raid-wide stun 12s
            { key = "bd_arcane_vulnerability",      label = "Arcane Vulnerability",         privateID = 1298674,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, raid-wide, +500% Arcane Orb damage taken, 30s
            { key = "bd_overflowing_mana",          label = "Overflowing Mana",             privateID = 1297904,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 6/10, standing in arcane essence
        },
    },
    {
        raid    = R,
        boss    = "Umbrinoth",
        bossKey = "bd_umbrinoth",
        section = "|cff91bae2Umbrinoth|r",
        abilities = {
            { key = "bd_mark_of_doom",              label = "Mark of Doom",                 privateID = 1295704,                soundH = "file:spread",                   soundM = "file:spread", }, -- logs 10/10, ~3 players, kills if not dispelled, dispel hits allies within 3yd
            { key = "bd_mark_of_chaos",             label = "Mark of Chaos",                privateID = 1295767,                soundH = "file:drop",                     soundM = "file:drop", }, -- logs 10/10, ~6 players, Legion Flames at your spot for 10s, infernal on expiry
            { key = "bd_mark_of_chaos_2",           label = "Mark of Chaos (short)",        privateID = 1295809,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, ~4 players, ~2s, second ID
            { key = "bd_infernal_slash",            label = "Infernal Slash",               privateID = 1295687,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, frontal stacks, +50% Infernal Slash damage taken
            { key = "bd_rain_of_chaos",             label = "Rain of Chaos",                privateID = 1295722,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, standing in hellfire
            { key = "bd_cave_in",                   label = "Cave In",                      privateID = 1295983,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, raid-wide stun 2s
        },
    },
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
    {
        raid    = R,
        boss    = "Sonya Darkhallow",
        bossKey = "bd_sonya",
        section = "|cff8cb6deSonya Darkhallow|r",
        abilities = {
            { key = "bd_shadow_strike",             label = "Shadow Strike",                privateID = 1292387,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, ~2 players, 14s dot, -25% speed, -95% armor
            { key = "bd_mark_of_the_raven",         label = "Mark of the Raven",            privateID = 1310753,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, ~7 players, <1s, no tooltip (maybe the ambush target)
            { key = "bd_fan_of_knives",             label = "Fan of Knives",                privateID = 1292396,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, ~5 players, bleed 15s
            { key = "bd_deepening_shadows",         label = "Deepening Shadows",            privateID = 1293002,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, raid-wide
            { key = "bd_trap_of_night",             label = "Trap of Night",                privateID = 1305350,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 6/10, root 6s
            { key = "bd_shadow_pool",               label = "Shadow Pool",                  privateID = 1305343,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 5/10, standing in shadow
        },
    },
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
