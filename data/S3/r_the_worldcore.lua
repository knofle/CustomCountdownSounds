-- data/S3/r_the_worldcore.lua
-- The Worldcore (12.2 raid). Season 3 pool. ALPHA, early PTR data.
-- soundH = Heroic, soundM = Mythic, soundStack = Aura Stack, soundRemove = Aura Remove
--
-- privateID values are the debuff IDs seen on players in Heroic PTR logs
-- (Warcraft Logs, Dec 2026, 10 fights per boss). "logs N/10" = seen in N of 10 fights.
-- Where the journal uses a different ID, it is noted as "journal X".
-- Not verified as private auras yet. Mythic-only debuffs are marked "Mythic N/10"
-- (Mythic PTR logs, Dec 12, mostly wipes).
-- Not in any boss: Innermost Fears Revealed (1325869) shows on every boss, left out.

-- 12.2+ only.
if select(4, GetBuildInfo()) < 120200 then return end

local entries = {
    {
        raid    = "The Worldcore",
        boss    = "Azhemoth",
        bossKey = "azhemoth",
        section = "|cffe0606eAzhemoth|r",
        journalInstanceID = 1327,
        journalEncounterID = 2902,
        abilities = {
            { key = "wc_crystalline_sling",         label = "Crystalline Sling",            privateID = 1308553,                soundH = "file:targeted",                 soundM = "file:targeted", }, -- logs 10/10, journal 1308551
            { key = "wc_fixate",                    label = "Fixate (Azerite Shardling)",   privateID = 1313462,                soundH = "file:fixate",                   soundM = "file:fixate", }, -- logs 10/10, journal 1313460
            { key = "wc_bonecrumble_slam",          label = "Bonecrumble Slam",             privateID = 1313417,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, tank, journal 1313406
            { key = "wc_rupturing_spikes",          label = "Rupturing Spikes",             privateID = 1310960,                soundH = "file:drop",                     soundM = "file:drop", }, -- logs 10/10, journal 1310958
            { key = "wc_earthfracture_stomp",       label = "Earthfracture Stomp",          privateID = 1310265,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, raid-wide
            { key = "wc_fractured_earth",           label = "Fractured Earth",              privateID = 1310268,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_crumbled_azerite",          label = "Crumbled Azerite",             privateID = 1315455,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, journal 1315453 (area denial)
            { key = "wc_jagged_fists",              label = "Jagged Fists",                 privateID = 1327922,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, journal 1327918
            { key = "wc_radiant_deluge",            label = "Radiant Deluge",               privateID = 1327752,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_shattering_descent",        label = "Shattering Descent",           privateID = 1311565,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 9/10, journal 1311557
            { key = "wc_crystalline_collision",     label = "Crystalline Collision",        privateID = 1310229,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 2/10
            { key = "wc_azerite_chunk",             label = "Azerite Chunk",                privateID = 1332558,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- Heroic 2/10, carrying a chunk, 15s
        },
    },
    {
        raid    = "The Worldcore",
        boss    = "Keth'rezar, Oblivion's Grasp",
        bossKey = "kethrezar",
        section = "|cffd85a68Keth'rezar, Oblivion's Grasp|r",
        journalInstanceID = 1327,
        journalEncounterID = 2903,
        abilities = {
            { key = "wc_writhing_madness",          label = "Writhing Madness",             privateID = 1305273,                soundH = "file:drop",                     soundM = "file:drop", }, -- logs 10/10, ~5.5s in logs (varies), drops Consuming Horror on expiry
            { key = "wc_consuming_horror",          label = "Consuming Horror",             privateID = 1305304,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, pool
            { key = "wc_void_tempered",             label = "Void-Tempered",                privateID = 1310859,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_abyssal_domain",            label = "Abyssal Domain",               privateID = 1315919,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, journal 1306631 (tank aim)
            { key = "wc_oblivions_end",             label = "Oblivion's End",               privateID = 1315707,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_phantasmal_oblivion_target", label = "Phantasmal Oblivion (target)", privateID = 1308109,                soundH = "file:targeted",                 soundM = "file:targeted", }, -- not in our logs yet
            { key = "wc_phantasmal_oblivion",       label = "Phantasmal Oblivion",          privateID = 1308484,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_void_bound",                label = "Void Bound",                   privateID = 1304906,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 7/10
            { key = "wc_phantasmal_wrath",          label = "Phantasmal Wrath",             privateID = 1310880,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 5/10
            { key = "wc_phantasmal_echoes",         label = "Phantasmal Echoes",            privateID = 1308191,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 4/10
            { key = "wc_unchecked_rage",            label = "Unchecked Rage",               privateID = 1309615,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 1/10
            { key = "wc_unchecked_anger",           label = "Unchecked Anger",              privateID = 1307546,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 1/10, tank
        },
    },
    {
        raid    = "The Worldcore",
        boss    = "Forgewatcher Eccutus",
        bossKey = "forgewatcher_eccutus",
        section = "|cffe66a77Forgewatcher Eccutus|r",
        journalInstanceID = 1327,
        journalEncounterID = 2904,
        abilities = {
            { key = "wc_targeting_signature",       label = "Targeting Signature",          privateID = {1321121, 1326794, 1326795, 1326797}, soundH = "file:targeted",                 soundM = "file:targeted", }, -- logs 10/10, dispel leaves a decoy
            { key = "wc_energy_beam",               label = "Energy Beam",                  privateID = 1323845,                soundH = "file:targeted",                 soundM = "file:targeted", }, -- logs 10/10
            { key = "wc_celestial_static",          label = "Celestial Static",             privateID = 1318609,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, journal 1318610
            { key = "wc_lens_flare",                label = "Lens Flare",                   privateID = 1319070,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_containment_field",         label = "Containment Field",            privateID = {1319227, 1327665},     soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_hammer_of_conviction",      label = "Hammer of Conviction",         privateID = 1326097,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, tank, journal 1319247
            { key = "wc_matrix_obliteration",       label = "Matrix Obliteration",          privateID = 1319071,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 4/10
            { key = "wc_valdenar_perfected",        label = "Val'denar Perfected",          privateID = 1325077,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- Mythic 10/10 (Heroic 3/10), raid-wide
            { key = "wc_cynosure_staff",            label = "Cynosure Staff",               privateID = 1325999,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- Mythic 3/10, 1 player, 10s
        },
    },
    {
        raid    = "The Worldcore",
        boss    = "Vixilath",
        bossKey = "vixilath",
        section = "|cffdc5e6cVixilath|r",
        journalInstanceID = 1327,
        journalEncounterID = 2905,
        abilities = {
            { key = "wc_omega_beam",                label = "Omega Beam",                   privateID = 1308394,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, journal 1308392
            { key = "wc_void_spit",                 label = "Void Spit",                    privateID = 1312261,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_voidclaw_slam",             label = "Voidclaw Slam",                privateID = 1307480,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, tank, journal 1307463
            { key = "wc_cosmic_miasma",             label = "Cosmic Miasma",                privateID = 1308363,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_cosmic_collision",          label = "Cosmic Collision",             privateID = 1308158,                soundH = "file:targeted",                 soundM = "file:targeted", }, -- logs 10/10
            { key = "wc_destabilize",               label = "Destabilize",                  privateID = 1310059,                soundH = "file:break",                    soundM = "file:break", }, -- logs 10/10
            { key = "wc_volatile_detonation",       label = "Volatile Detonation",          privateID = 1312103,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 6/10
            { key = "wc_umbral_formation",          label = "Umbral Formation",             privateID = 1307527,                soundH = "file:drop",                     soundM = "file:drop", }, -- logs 10/10, journal 1307583 (Umbral Pillar)
            { key = "wc_unstable_energy",           label = "Unstable Energy",              privateID = {1324208, 1324212, 1324214, 1324218}, soundH = "file:drop",                     soundM = "file:drop", }, -- logs 10/10
            { key = "wc_titanic_resistance",        label = "Titanic Resistance",           privateID = 1308923,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_aegisguard_canister",       label = "Aegisguard Canister",          privateID = {1308611, 1308964, 1309276}, soundH = "file:safe",                     soundM = "file:safe", }, -- logs 10/10, munitions pickup
            { key = "wc_colossal_titanshell",       label = "Colossal Titanshell",          privateID = {1309002, 1309278, 1335081}, soundH = nil,                          soundM = nil,                       advanced = true                     }, -- logs 10/10, munitions pickup, journal 1308577
            { key = "wc_realmbreaker_round",        label = "Realmbreaker Round",           privateID = {1309001, 1309262},     soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, munitions pickup, journal 1308621
            { key = "wc_frantic_leap",              label = "Frantic Leap",                 privateID = 1312506,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 7/10, journal says Frantic Charge
        },
    },
    {
        raid    = "The Worldcore",
        boss    = "Gemellus Prime",
        bossKey = "gemellus_prime",
        section = "|cffe36674Gemellus Prime|r",
        journalInstanceID = 1327,
        journalEncounterID = 2907,
        abilities = {
            { key = "wc_cosmic_rip",                label = "Cosmic Rip",                   privateID = 1318409,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, journal 1318359
            { key = "wc_null_zone",                 label = "Null Zone",                    privateID = 1318431,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, journal 1318429
            { key = "wc_psychic_sear",              label = "Psychic Sear",                 privateID = {1315863, 1319555, 1319768}, soundH = "file:spread",                   soundM = "file:spread", }, -- logs 10/10, journal 1315869
            { key = "wc_astral_cinders",            label = "Astral Cinders",               privateID = {1315895, 1319554, 1322963, 1319769}, soundH = nil,               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_wrack",                     label = "Wrack",                        privateID = 1322960,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_galactic_blast",            label = "Galactic Blast",               privateID = 1315808,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, tank
            { key = "wc_out_of_space",              label = "Out of Space",                 privateID = 1322894,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_hunger_star",               label = "Hunger: Star",                 privateID = 1327119,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- wants a "large" sound
            { key = "wc_hunger_entropy",            label = "Hunger: Entropy",              privateID = 1327159,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- wants a "solo" sound
            { key = "wc_hunger_mote",               label = "Hunger: Mote",                 privateID = 1327136,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- wants a "small" sound
            { key = "wc_silent_oblivion",           label = "Silent Oblivion",              privateID = 1325658,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- Heroic 3/10, Mythic 3/10, magic silence 12s, raid-wide when not interrupted
            { key = "wc_insatiable_cosmos",         label = "Insatiable Cosmos",            privateID = 1327997,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- Mythic 2/10, stun from failing the Hunger groups
        },
    },
    {
        raid    = "The Worldcore",
        boss    = "The Oracle",
        bossKey = "the_oracle",
        section = "|cffd9586aThe Oracle|r",
        journalInstanceID = 1327,
        journalEncounterID = 2906,
        abilities = {
            { key = "wc_void_rift",                 label = "Void Rift",                    privateID = 1317842,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_phantasmal_burst",          label = "Phantasmal Burst",             privateID = 1318040,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_devour_soul",               label = "Devour Soul",                  privateID = {1317648, 1317861, 1317908, 1317910, 1318060}, soundH = "file:targeted",                 soundM = "file:targeted", }, -- logs 10/10
            { key = "wc_mindshatter_assault",       label = "Mindshatter Assault",          privateID = 1319371,                soundH = "file:soak",                     soundM = "file:soak", }, -- logs 10/10, journal 1319370
            { key = "wc_shattered_mind",            label = "Shattered Mind",               privateID = 1319387,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_void_mist",                 label = "Void Mist",                    privateID = 1319411,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, journal 1319410
            { key = "wc_desolation_beam",           label = "Desolation Beam",              privateID = 1319598,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, journal 1319578
            { key = "wc_dark_discharge",            label = "Dark Discharge",               privateID = 1322175,                soundH = {"file:out","file:5s"},          soundM = {"file:out","file:5s"}, }, -- logs 10/10, tank, 5s in logs, journal 1322173
            { key = "wc_dark_remnants",             label = "Dark Remnants",                privateID = 1322183,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_mind_crush",                label = "Mind Crush",                   privateID = 1326347,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_lights_hammer",             label = "Light's Hammer",               privateID = {1317594, 1320595},     soundH = "file:drop",                     soundM = "file:drop", }, -- logs 10/10, Turalyon Simulacrum, journal 1317592
            { key = "wc_lights_scars",              label = "Light's Scars",                privateID = 1319533,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, tank
            { key = "wc_ardent_leap",               label = "Ardent Leap",                  privateID = 1317557,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, Fervid Warrior, journal 1317555
            { key = "wc_ravenous_shade_fixate",     label = "Fixate (Ravenous Shade)",      privateID = {1326654, 1326658},     soundH = "file:fixate",                   soundM = "file:fixate", }, -- not in our logs yet
            { key = "wc_consume",                   label = "Consume",                      privateID = 1326672,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 6/10, Ravenous Shade
            { key = "wc_waves_of_agony",            label = "Waves of Agony",               privateID = 1321065,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 5/10, ~1 player, stacking area damage 10s
            { key = "wc_blinding_light",            label = "Blinding Light",               privateID = 1317550,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- Mythic 3/10, raid-wide disorient 10s
            { key = "wc_lightforce_barrage",        label = "Lightforce Barrage",           privateID = 1332573,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- Mythic 3/10, ~2 players, stacking dot 8s
            { key = "wc_umbral_collapse",           label = "Umbral Collapse",              privateID = 1335119,                soundH = "file:dispel",                     soundM = "file:dispel", }, -- Mythic only, up to 4 players, magic dot + slow until dispelled
        },
    },
    {
        raid    = "The Worldcore",
        boss    = "Echo of Archaedas",
        bossKey = "echo_of_archaedas",
        section = "|cffe86e7bEcho of Archaedas|r",
        journalInstanceID = 1327,
        journalEncounterID = 2908,
        abilities = {
            -- No kills yet: from Heroic wipes only. Stage Two IDs seen in 4/10 pulls.
            { key = "wc_neutralization",            label = "Neutralization",               privateID = 1334571,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_replication_circuit",       label = "Replication Circuit",          privateID = 1329337,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_the_dark_eclipse",          label = "The Dark Eclipse",             privateID = 1322483,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, journal 1317303
            { key = "wc_directive_whirlwind",       label = "Directive: Whirlwind",         privateID = 1322255,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_directive_bulwark",         label = "Directive: Bulwark",           privateID = 1322168,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_directive_eradicate",       label = "Directive: Eradicate",         privateID = 1333901,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 4/10
            { key = "wc_purging_protocol",          label = "Purging Protocol",             privateID = {1333946, 1333950},     soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, 1333950 on Mythic
            { key = "wc_containment",               label = "Containment",                  privateID = 1326854,                soundH = "file:fixate",                   soundM = "file:fixate", }, -- logs 10/10, journal 1326841
            { key = "wc_titanic_barrage",           label = "Titanic Barrage",              privateID = 1322677,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_lockdown_network",          label = "Lockdown Network",             privateID = 1319895,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10
            { key = "wc_lockdown",                  label = "Lockdown",                     privateID = 1321541,                soundH = "file:spread",                   soundM = "file:spread", }, -- logs 10/10
            { key = "wc_unauthorized_access",       label = "Unauthorized Access",          privateID = 1326106,                soundH = nil,                               soundM = nil,                               soundRemove = "file:move", }, -- logs 10/10, plays on removal (wants a "go light" sound)
            { key = "wc_extermination_beam",        label = "Extermination Beam",           privateID = 1326894,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, journal 1326892
            { key = "wc_dark_lightning",            label = "Dark Lightning",               privateID = 1325254,                soundH = {"file:spread","file:5s"},       soundM = {"file:spread","file:5s"}, }, -- logs 10/10, 5s in logs
            { key = "wc_forging_strike",            label = "Forging Strike",               privateID = 1321860,                soundH = "file:targeted",                 soundM = "file:targeted", }, -- logs 10/10, tank, journal 1317329
            { key = "wc_fractured_will",            label = "Fractured Will",               privateID = 1329815,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 10/10, tank stacks (consider soundStack)
            { key = "wc_corruption",                label = "Corruption",                   privateID = 1323705,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 4/10
            { key = "wc_corruption_overload",       label = "Corruption Overload",          privateID = 1323334,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 3/10
            { key = "wc_darkened_cosmos",           label = "Darkened Cosmos",              privateID = 1330866,                soundH = "file:drop",                     soundM = "file:drop", }, -- logs 4/10
            { key = "wc_umbral_constellation",      label = "Umbral Constellation",         privateID = 1330971,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 4/10
            { key = "wc_null_fracture",             label = "Null Fracture",                privateID = 1323491,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- logs 4/10, tank
            { key = "wc_eclipsed_verdict",          label = "Eclipsed Verdict",             privateID = 1323435,                soundH = "file:targeted",                 soundM = "file:targeted", }, -- logs 4/10
            { key = "wc_waning_twilight",           label = "Waning Twilight",              privateID = 1335361,                soundH = "file:move",                     soundM = "file:move", }, -- Mythic 10/10, in The Dark Eclipse without Unauthorized Access, -2% max health per 5s
            { key = "wc_eclipsed_mote",             label = "Eclipsed Spark",               privateID = 1335390,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- Mythic 10/10, healing absorb
            { key = "wc_dark_tethers",              label = "Dark Tethers",                 privateID = 1335607,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- Mythic 10/10, ~9 players per cast, no tooltip yet
            { key = "wc_umbral_grasp",              label = "Umbral Grasp",                 privateID = 1335603,                soundH = "file:spread",                     soundM = "file:spread", }, -- Mythic 10/10, players without Lockdown, 6s, then forms Dark Tethers
            { key = "wc_mainframe_component",       label = "Mainframe Component",          privateID = 1324619,                soundH = "file:collect",                  soundM = "file:collect",                    soundRemove = "file:clear", }, -- not in our logs yet, collect on apply, clear on removal
        },
    },
    {
        raid    = "The Worldcore",
        boss    = "Xal'atath",
        bossKey = "xalatath",
        section = "|cffd45464Xal'atath|r",
        journalInstanceID = 1327,
        journalEncounterID = 2909,
        abilities = {
            -- Not tested yet: journal IDs only, verify against logs.
            { key = "wc_whispers_of_dissension",    label = "Whispers of Dissension",       privateID = 1315504,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- journal
            { key = "wc_psychic_torment",           label = "Psychic Torment",              privateID = 1315496,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- journal
            { key = "wc_hungering_strikes",         label = "Hungering Strikes",            privateID = 1319847,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- journal, tank
            { key = "wc_twilight_execution",        label = "Twilight Execution",           privateID = 1315618,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- journal
            { key = "wc_maw_of_infinity",           label = "Maw of Infinity",              privateID = 1315632,                soundH = nil,                               soundM = nil,                       advanced = true                     }, -- journal
        },
    },
}

for _, e in ipairs(entries) do
    CCS_Spells_Raid_S3[#CCS_Spells_Raid_S3 + 1] = e
end
