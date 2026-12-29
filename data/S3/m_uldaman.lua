-- data/S3/m_uldaman.lua
-- Season 3 (12.2). ALPHA, from 6 PTR keystone runs, Dec 2026.
-- "logs N/6" = seen in N of 6 runs (bosses: N of the boss pulls).
-- The Lost Dwarves: no boss pull showed up in these logs, journal IDs only.
-- Not verified as private auras yet.

CCS_Spells_Mplus_Uldaman = {
    {
        raid    = "Uldaman: Legacy of Tyr",
        boss    = "The Lost Dwarves",
        bossKey = "ul_lost_dwarves",
        section = "The Lost Dwarves",
        journalInstanceID = 1197,
        journalEncounterID = 2475,
        abilities = {
            { key = "ul_searing_cannonfire",        label = "Searing Cannonfire",               privateID = 375286,                 soundM = nil,                           advanced = true }, -- journal, magic dot
            { key = "ul_burning_pitch",             label = "Burning Pitch",                    privateID = 377825,                 soundM = nil,                           advanced = true }, -- journal, dot
        },
    },

    {
        raid    = "Uldaman: Legacy of Tyr",
        boss    = "Bromach",
        bossKey = "ul_bromach",
        section = "Bromach",
        journalInstanceID = 1197,
        journalEncounterID = 2487,
        abilities = {
            { key = "ul_grounding_brand",           label = "Grounding Brand",                  privateID = 1329322,                soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "ul_megashock",                 label = "Megashock",                        privateID = 1329644,                soundM = nil,                           advanced = true }, -- logs 2/7 (Dec 27+), stun 5s, +50% damage taken
        },
    },

    {
        raid    = "Uldaman: Legacy of Tyr",
        boss    = "Sentinel Talondras",
        bossKey = "ul_talondras",
        section = "Sentinel Talondras",
        journalInstanceID = 1197,
        journalEncounterID = 2484,
        abilities = {
            { key = "ul_radiant_ejection",          label = "Radiant Ejection",                 privateID = 1329831,                soundM = {"file:targeted","file:4s"}, }, -- logs 6/6, 4s in logs (tooltip says 10s)
            { key = "ul_radiant_ejection_dot",      label = "Radiant Ejection (dot)",           privateID = 1329847,                soundM = nil,                           advanced = true }, -- logs 7/7 (Dec 27+), 12s, lands when the 4s warning ends
            { key = "ul_resonating_orbs",           label = "Resonating Orbs",                  privateID = 372652,                 soundM = nil,                           advanced = true }, -- logs 5/6, journal 372623
            { key = "ul_rising_instability",        label = "Rising Instability",               privateID = 1335656,                soundM = nil,                           advanced = true }, -- logs 7/7 (Dec 27+), new Dec 22, +15% Sanitizing Pulse damage taken, stacks
            { key = "ul_titanic_residue",           label = "Titanic Residue",                  privateID = 1336756,                soundM = nil,                           advanced = true }, -- logs 6/7 (Dec 27+), new Dec 22, ground zone, -50% damage done + dot 15s
        },
    },

    {
        raid    = "Uldaman: Legacy of Tyr",
        boss    = "Emberon",
        bossKey = "ul_emberon",
        section = "Emberon",
        journalInstanceID = 1197,
        journalEncounterID = 2476,
        abilities = {
            { key = "ul_scorching_embers",          label = "Scorching Embers",                 privateID = 369110,                 soundM = "file:spread", }, -- logs 6/6, hurts nearby players, 8s in logs (tooltip says 3s)
            { key = "ul_searing_clap",              label = "Searing Clap",                     privateID = 369006,                 soundM = nil,                           advanced = true }, -- logs 6/6, tank, journal 369061
            { key = "ul_traveling_flames",          label = "Traveling Flames",                 privateID = 369052,                 soundM = nil,                           advanced = true }, -- logs 6/6, magic dot
        },
    },

    {
        raid    = "Uldaman: Legacy of Tyr",
        boss    = "Chrono-Lord Deios",
        bossKey = "ul_deios",
        section = "Chrono-Lord Deios",
        journalInstanceID = 1197,
        journalEncounterID = 2479,
        abilities = {
            { key = "ul_eternity_zones",            label = "Eternity Zones",                   privateID = {376325, 376333},       soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "ul_temporal_implosion",        label = "Temporal Implosion",               privateID = 377405,                 soundM = "file:out", }, -- logs 6/6, magic dot, Time Sink on removal
            { key = "ul_time_sink",                 label = "Time Sink",                        privateID = 1330639,                soundM = nil,                           advanced = true }, -- logs 6/6, heal absorb
            { key = "ul_buffeted_sand",             label = "Buffeted Sand",                    privateID = 1333121,                soundM = nil,                           advanced = true }, -- logs 3/6
        },
    },

    {
        raid    = "Uldaman: Legacy of Tyr",
        boss    = "Trash mob abilities",
        bossKey = "ul_trash",
        section = "Trash mob abilities",
        abilities = {
            { key = "ul_epoch_stomps",              label = "Epoch Stomps",                     privateID = 1328792,                soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "ul_withering_stone",           label = "Withering Stone",                  privateID = 1328345,                soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "ul_venom_spit",                label = "Venom Spit",                       privateID = 1328072,                soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "ul_stone_seal",                label = "Stone Seal",                       privateID = 1328347,                soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "ul_calcifying_gaze",           label = "Calcifying Gaze",                  privateID = 1335527,                soundM = "file:slow", }, -- logs 7/7 (Dec 27+), stacking slow since Dec 22 (was a root, 1327920, gone from the logs)
            { key = "ul_grounding_brand_trash",     label = "Grounding Brand (trash)",          privateID = 1327881,                soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "ul_brutal_clubbing",           label = "Brutal Clubbing",                  privateID = 1328025,                soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "ul_calcified",                 label = "Calcified",                        privateID = 1327962,                soundM = nil,                           advanced = true }, -- logs 2/6
            { key = "ul_rising_instability_trash",  label = "Rising Instability (trash)",       privateID = 1335655,                soundM = nil,                           advanced = true }, -- logs 7/7 (Dec 27+), new Dec 22, Refti Custodian, +15% Sanitizing Pulse damage taken, stacks
            { key = "ul_blessing_of_tyr",           label = "Blessing of Tyr",                  privateID = 1328726,                soundM = nil,                           advanced = true }, -- logs 7/7 (Dec 27+), dot inside the zone
        },
    },
}
