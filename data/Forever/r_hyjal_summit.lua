-- data/Forever/r_hyjal_summit.lua
-- Hyjal Summit (WoW: Forever, 20-player). Forever pool.
-- soundH = the one Forever difficulty (soundM kept the same), soundStack = Aura Stack, soundRemove = Aura Remove
--
-- privateID values are the debuff IDs seen on players in Forever logs
-- (Warcraft Logs Forever zone 3002, Dec 2026, up to 8 ranked kills per boss).
-- "logs N/M" = seen in N of M kills. Durations are from the logs; many are
-- shorter than the tooltip because they get dispelled. Not verified as
-- private auras yet. No journal IDs (Forever's journal data is hidden).
-- Bosses are in encounter ID order (3337-3349).
-- Thin data so far: Council of Thorns and Nythus (2 kills), The Wild King (1 kill).

-- WoW: Forever only.
if select(4, GetBuildInfo()) >= 100000 then return end

local R = "Hyjal Summit"

local entries = {
    {
        raid    = R,
        boss    = "Bandalar, Summit Guardian",
        bossKey = "hs_bandalar",
        section = "|cff5fd08aBandalar, Summit Guardian|r",
        abilities = {
            { key = "hs_heavens_wrath",             label = "Heaven's Wrath",               privateID = 1250387,                soundH = {"file:out","file:5s"},          soundM = {"file:out","file:5s"}, }, -- logs 8/8, ~3 players, explodes on you + nearby after 5.2s
            { key = "hs_entangling_roots",          label = "Entangling Roots",             privateID = 1250381,                soundH = "file:root",                     soundM = "file:root", }, -- logs 8/8, ~5 players, magic, 9s
        },
    },
    {
        raid    = R,
        boss    = "Old Gloomlurker",
        bossKey = "hs_gloomlurker",
        section = "|cff62d38dOld Gloomlurker|r",
        abilities = {}, -- logs 8/8: no boss debuffs on players
    },
    {
        raid    = R,
        boss    = "Time-Lost Battalion",
        bossKey = "hs_battalion",
        section = "|cff66d690Time-Lost Battalion|r",
        abilities = {
            { key = "hs_fel_kindling",              label = "Fel Kindling",                 privateID = 1290729,                soundH = "file:spread",                   soundM = "file:spread", }, -- logs 8/8, ~5 players, burns you + nearby allies, 20s, magic
            { key = "hs_chaos_brand",               label = "Chaos Brand",                  privateID = 1290793,                soundH = "file:move",                     soundM = "file:move", }, -- logs 8/8, 1 player, 8s, leaves fel fire patches
            { key = "hs_curse_of_the_mountain",     label = "Curse of the Mountain",        privateID = 1313152,                soundH = "file:curse",                    soundM = "file:curse", }, -- logs 8/8, 5s curse, then the root below
            { key = "hs_curse_of_the_mountain_root", label = "Curse of the Mountain (root)", privateID = 1313153,               soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 6/8, rooted 10s
            { key = "hs_phasic_rend",               label = "Phasic Rend",                  privateID = 1291147,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, 1 player, 10s, builds phase energy
            { key = "hs_arcane_bloom",              label = "Arcane Bloom",                 privateID = 1313330,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, magic, 5s
            { key = "hs_arcane_bloom_dot",          label = "Arcane Bloom (damage)",        privateID = 1291383,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 6/8
            { key = "hs_fel_fire",                  label = "Fel Fire",                     privateID = 1313148,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, ground
            { key = "hs_slow_poison",               label = "Slow Poison",                  privateID = 1294208,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 7/8, poison
        },
    },
    {
        raid    = R,
        boss    = "Sylvestris Dusksong",
        bossKey = "hs_sylvestris",
        section = "|cff5bcc86Sylvestris Dusksong|r",
        abilities = {
            { key = "hs_ruination",                 label = "Ruination",                    privateID = 1272973,                soundH = "file:curse",                    soundM = "file:curse", }, -- logs 6/6, ~8 players, curse, big hit after 10s
            { key = "hs_rain_of_arrows",            label = "Rain of Arrows",               privateID = 1272606,                soundH = "file:move",                     soundM = "file:move", }, -- logs 6/6, arrows at your location
            { key = "hs_storm_leap",                label = "Storm Leap",                   privateID = 1272962,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 6/6, Stormwraith, 30% slow 10s
            { key = "hs_rupture",                   label = "Rupture",                      privateID = 1272982,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 6/6, 1 player bleed 10s
        },
    },
    {
        raid    = R,
        boss    = "Anara Chillwind",
        bossKey = "hs_anara",
        section = "|cff5ecf89Anara Chillwind|r",
        abilities = {
            { key = "hs_lunar_mark",                label = "Lunar Mark",                   privateID = 1271351,                soundH = "file:drop",                     soundM = "file:drop",                       soundRemove = "file:clear", }, -- logs 8/8, ~6 players, magic, star forms on removal
            { key = "hs_umbral_mark",               label = "Umbral Mark",                  privateID = 1271352,                soundH = "file:drop",                     soundM = "file:drop",                       soundRemove = "file:clear", }, -- logs 8/8, ~3 players, magic, deadly black hole forms on removal
            { key = "hs_lunar_fire",                label = "Lunar Fire",                   privateID = 1270650,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, 1 player, magic, hits 20yd on expiry
            { key = "hs_umbral_fire",               label = "Umbral Fire",                  privateID = 1270651,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 7/8, 1 player, magic, hits 20yd on expiry
            { key = "hs_singularity",               label = "Singularity",                  privateID = 1293991,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 7/8, raid-wide pull, 15s
            { key = "hs_collapsing_star",           label = "Collapsing Star",              privateID = 1271414,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, ground
            { key = "hs_umbral_collapse",           label = "Umbral Collapse",              privateID = 1294914,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, ground
        },
    },
    {
        raid    = R,
        boss    = "Elder Minderel",
        bossKey = "hs_minderel",
        section = "|cff60d18bElder Minderel|r",
        abilities = {
            { key = "hs_enfeeble",                  label = "Enfeeble",                     privateID = 1288558,                soundH = "file:curse",                    soundM = "file:curse", }, -- logs 8/8, ~4 players, curse, hit + -25% damage after 10s
            { key = "hs_bloom",                     label = "Bloom",                        privateID = 1288559,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, poison 30s
            { key = "hs_wither",                    label = "Wither",                       privateID = 1288560,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, disease, 30% slow 10s
            { key = "hs_moonfire",                  label = "Moonfire",                     privateID = 1331079,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, raid-wide 12s
            { key = "hs_lucent_beam",               label = "Lucent Beam",                  privateID = 1300821,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, magic
            { key = "hs_debilitate",                label = "Debilitate",                   privateID = 1307882,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, 1 player
            { key = "hs_faerie_fire",               label = "Faerie Fire",                  privateID = 1288561,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, tank armor
            { key = "hs_cyclonic_winds",            label = "Cyclonic Winds",               privateID = 1289941,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, ~3 players, stun 6s
        },
    },
    {
        raid    = R,
        boss    = "Tracker Stillwind",
        bossKey = "hs_stillwind",
        section = "|cff57c682Tracker Stillwind|r",
        abilities = {
            { key = "hs_freezing_trap_ice",         label = "Freezing Trap (ice patch)",    privateID = 1294444,                soundH = "file:move",                     soundM = "file:move", }, -- logs 7/8, standing in the ice, 35% slow
            { key = "hs_freezing_trap",             label = "Freezing Trap (stun)",         privateID = 1294353,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 7/8, ~7 players, stunned 6s
            { key = "hs_serrated_barb",             label = "Serrated Barb",                privateID = 1287976,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, ~6 players per cast, bleed 15s
            { key = "hs_biting_chill",              label = "Biting Chill",                 privateID = 1289375,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, raid-wide
            { key = "hs_chilling_blade",            label = "Chilling Blade",               privateID = 1294273,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, ~2 players
            { key = "hs_pierce_armor",              label = "Pierce Armor",                 privateID = 1288908,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 7/8, tank, -75% armor 15s
        },
    },
    {
        raid    = R,
        boss    = "Ancient of Decay",
        bossKey = "hs_ancient_decay",
        section = "|cff58c884Ancient of Decay|r",
        abilities = {
            { key = "hs_mycosis",                   label = "Mycosis",                      privateID = 1258971,                soundH = "file:out",                      soundM = "file:out",                        soundRemove = "file:clear", }, -- logs 8/8, raid disease
            { key = "hs_spore_scarred",             label = "Spore-Scarred",                privateID = 1258753,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, +20% nature damage taken
            { key = "hs_rotting_breath",            label = "Rotting Breath",               privateID = 1258572,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, -25% healing taken, 30s
        },
    },
    {
        raid    = R,
        boss    = "Gharalis the Abyssal",
        bossKey = "hs_gharalis",
        section = "|cff55c480Gharalis the Abyssal|r",
        abilities = {
            { key = "hs_reeking_miasma",            label = "Reeking Miasma",               privateID = 1298627,                soundH = "file:debuff",                   soundM = "file:debuff", }, -- logs 8/8, ~3 players, hurts nearby, can be washed off
            { key = "hs_boiling_scream",            label = "Boiling Scream",               privateID = 1263086,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, raid-wide
            { key = "hs_piercing_wail",             label = "Piercing Wail",                privateID = 1287735,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 7/8, raid stun 8s
            { key = "hs_vicious_bite",              label = "Vicious Bite",                 privateID = 1263129,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, tank bleed 20s
            { key = "hs_rotting_spit",              label = "Rotting Spit",                 privateID = 1263738,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 7/8, ground
        },
    },
    {
        raid    = R,
        boss    = "Kathris the Haunted",
        bossKey = "hs_kathris",
        section = "|cff69d993Kathris the Haunted|r",
        abilities = {
            { key = "hs_soul_rip",                  label = "Soul Rip",                     privateID = {1286299, 1286298, 1269555}, soundH = {"file:targeted","file:5s"}, soundM = {"file:targeted","file:5s"}, }, -- logs 8/8, 5s then stun + Fragmented Soul, dispel hurts the dispeller
            { key = "hs_tortured_mind",             label = "Tortured Mind",                privateID = 1289435,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, curse 12s
            { key = "hs_shrouding_bolt",            label = "Shrouding Bolt",               privateID = 1269404,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, tank stacks 25s
            { key = "hs_aura_of_fear",              label = "Aura of Fear",                 privateID = 1294620,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 7/8, fear 3s
            { key = "hs_malady",                    label = "Malady",                       privateID = 1270427,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 4/8, raid-wide 5s
            { key = "hs_shadow_vent",               label = "Shadow Vent",                  privateID = 1289433,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 8/8, ground
        },
    },
    {
        raid    = R,
        boss    = "Council of Thorns",
        bossKey = "hs_council",
        section = "|cff64d48eCouncil of Thorns|r",
        abilities = {
            { key = "hs_hurricane",                 label = "Hurricane",                    privateID = 1289130,                soundH = "file:move",                     soundM = "file:move", }, -- logs 2/2, standing in Hurricane, 50% slow
            { key = "hs_council_moonfire",          label = "Moonfire",                     privateID = 1280468,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 2/2, 1 player, magic, leaves an arcane well on expiry
            { key = "hs_mass_insect_swarm",         label = "Mass Insect Swarm",            privateID = 1289133,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 2/2, raid-wide poison
            { key = "hs_emerald_weakness",          label = "Emerald Weakness",             privateID = 1289126,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 2/2, -15% healing taken
            { key = "hs_astral_weakness",           label = "Astral Weakness",              privateID = 1289131,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 2/2, +25% arcane/nature damage taken
            { key = "hs_arcane_weakness",           label = "Arcane Weakness",              privateID = 1335345,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 2/2, +25% arcane damage taken
            { key = "hs_rake",                      label = "Rake",                         privateID = 1289140,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 2/2, tank bleed
            { key = "hs_rip",                       label = "Rip",                          privateID = 1289141,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 2/2, tank bleed
        },
    },
    {
        raid    = R,
        boss    = "Nythus the Dreambound",
        bossKey = "hs_nythus",
        section = "|cff5acb85Nythus the Dreambound|r",
        abilities = {
            { key = "hs_crushing_brambles",         label = "Crushing Brambles",            privateID = 1271000,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 2/2, ~5 players per cast, rooted and unable to act
            { key = "hs_crushing_embrace",          label = "Crushing Embrace",             privateID = 1334278,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 2/2, stun 3s
            { key = "hs_breath_of_decay",           label = "Breath of Decay",              privateID = 1315237,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 2/2, tank, +60% nature damage taken
        },
    },
    {
        raid    = R,
        boss    = "The Wild King",
        bossKey = "hs_wild_king",
        section = "|cff67d791The Wild King|r",
        abilities = {
            { key = "hs_wild_king_fixate",          label = "Fixate",                       privateID = 1327369,                soundH = "file:fixate",                   soundM = "file:fixate", }, -- logs 1/1, 1 player per cast, ~19s
            { key = "hs_malignancy",                label = "Malignancy",                   privateID = 1269624,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 1/1, raid-wide poison
            { key = "hs_dreamfall",                 label = "Dreamfall",                    privateID = 1327341,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 1/1, raid-wide
            { key = "hs_dire_laceration",           label = "Dire Laceration",              privateID = 1269603,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 1/1, tank bleed, -50% healing taken
            { key = "hs_dreadful_screech",          label = "Dreadful Screech",             privateID = 1269585,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 1/1, fear
            { key = "hs_savage_slam",               label = "Savage Slam",                  privateID = 1269877,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 1/1, stun 4s
            { key = "hs_assimilation",              label = "Assimilation",                 privateID = 1269532,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 1/1, standing in the pool
        },
    },
}

for _, e in ipairs(entries) do
    CCS_Spells_Raid_F[#CCS_Spells_Raid_F + 1] = e
end
