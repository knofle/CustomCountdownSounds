-- data/S3/m_thraegars_stand.lua
-- Season 3 (12.2), new dungeon. ALPHA, from 7 PTR keystone runs and the journal, Dec 2026.
-- "logs N/7" = seen in N of 7 runs. "journal" = from the journal.

CCS_Spells_Mplus_ThraegarsStand = {
    {
        raid    = "Thraegar's Stand",
        boss    = "Deepskar Foremen",
        bossKey = "ts_foremen",
        section = "Deepskar Foremen",
        journalInstanceID = 1329,
        journalEncounterID = 2913,
        abilities = {
            { key = "ts_wrecking_ball",             label = "Fracturing Wrecking Ball",         privateID = 1328157,                soundM = "file:spread", }, -- logs 7/7, ~2 players, 2s, 6yd impact + knockback
        },
    },

    {
        raid    = "Thraegar's Stand",
        boss    = "Monokk",
        bossKey = "ts_monokk",
        section = "Monokk",
        journalInstanceID = 1329,
        journalEncounterID = 2914,
        abilities = {
            { key = "ts_charged_quake",             label = "Charged Quake",                    privateID = 1323663,                soundM = "file:spread", }, -- logs 7/7, ~3 players, dot 6s, hits players within 10yd on removal
            { key = "ts_resonating_echo",           label = "Resonating Echo",                  privateID = 1327386,                soundM = nil,                           advanced = true }, -- logs 7/7, pacify 2s from being hit
        },
    },

    {
        raid    = "Thraegar's Stand",
        boss    = "Stenvarg",
        bossKey = "ts_stenvarg",
        section = "Stenvarg",
        journalInstanceID = 1329,
        journalEncounterID = 2915,
        abilities = {
            { key = "ts_impaled",                   label = "Impaled",                          privateID = 1321373,                soundM = nil,                           advanced = true }, -- journal, 5s stun
            { key = "ts_titanic_bola",              label = "Titanic Bola",                     privateID = 1321870,                soundM = "file:targeted", }, -- logs 7/7, 1 player, dot + slow, pulls in and tethers others
            { key = "ts_titanic_bola_tether",       label = "Titanic Bola (tethered)",          privateID = 1329128,                soundM = nil,                           advanced = true }, -- logs 7/7, the players pulled in
            { key = "ts_titan_caltrops",            label = "Titan Caltrops",                   privateID = 1331585,                soundM = nil,                           advanced = true }, -- logs 7/7, ground slow
            { key = "ts_thraegar_remains",          label = "Thraegar Remains",                 privateID = 1322394,                soundM = nil,                           advanced = true }, -- logs 7/7, pickup
        },
    },

    {
        raid    = "Thraegar's Stand",
        boss    = "Trash mob abilities",
        bossKey = "ts_trash",
        section = "Trash mob abilities",
        abilities = {
            { key = "ts_boulder_fling",             label = "Boulder Fling",                    privateID = 1335902,                soundM = {"file:spread","file:4s"}, }, -- logs 7/7, 1 player, 4s in logs (tooltip says 20s), 8yd impact
            { key = "ts_boulder_fling_dot",         label = "Boulder Fling (bleed)",            privateID = 1335909,                soundM = nil,                           advanced = true }, -- logs 7/7, bleed 8s
            { key = "ts_gate_cracker",              label = "Gate Cracker",                     privateID = 1335050,                soundM = {"file:stack","file:4,5s"}, }, -- logs 7/7, 1 player, 4.5s in logs, damage splits
            { key = "ts_target_designation",        label = "Target Designation",               privateID = {1334988, 1334993},     soundM = nil,                           advanced = true }, -- logs 7/7, damage taken increased
            { key = "ts_rupturing_slam",            label = "Rupturing Slam",                   privateID = 1335092,                soundM = nil,                           advanced = true }, -- logs 7/7, dot 4s
            { key = "ts_scorching_azerite",         label = "Scorching Azerite",                privateID = 1325421,                soundM = nil,                           advanced = true }, -- logs 7/7, magic dot
            { key = "ts_purging_zone",              label = "Purging Zone",                     privateID = 1327460,                soundM = nil,                           advanced = true }, -- logs 7/7, ground dot
            { key = "ts_purging_flame",             label = "Purging Flame",                    privateID = 1336131,                soundM = nil,                           advanced = true }, -- logs 7/7, dot 6s
            { key = "ts_diseased_claws",            label = "Diseased Claws",                   privateID = 1317301,                soundM = nil,                           advanced = true }, -- logs 7/7, tank, damage taken increased
            { key = "ts_shredding_claws",           label = "Shredding Claws",                  privateID = 1332829,                soundM = nil,                           advanced = true }, -- logs 7/7, tank bleed
            { key = "ts_petrifying_curse",          label = "Petrifying Curse",                 privateID = 1317509,                soundM = nil,                           advanced = true }, -- logs 5/7, curse, stun 6s
        },
    },
}
