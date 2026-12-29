-- data/S3/m_iron_docks.lua
-- Season 3 (12.2). ALPHA, from 10 PTR keystone runs (none finished) and the journal, Dec 2026.
-- "logs N/10" = seen in N of 10 runs. "journal" = from the journal.
-- Not in any of these runs: 163740, 163376, 1322330.

CCS_Spells_Mplus_IronDocks = {
    {
        raid    = "Iron Docks",
        boss    = "Fleshrender Nok'gar",
        bossKey = "idk_nokgar",
        section = "Fleshrender Nok'gar",
        journalInstanceID = 558,
        journalEncounterID = 1235,
        abilities = {
            { key = "idk_burning_arrows",           label = "Burning Arrows",                   privateID = 164632,                 soundM = nil,                           advanced = true }, -- journal, ground dot
            { key = "idk_massive_cleave",           label = "Massive Cleave",                   privateID = 1321875,                soundM = {"file:targeted","file:5s"}, }, -- logs 10/10, 1 player, 5.3s channel at the target
            { key = "idk_savage_leap",              label = "Savage Leap",                      privateID = 1321893,                soundM = {"file:spread","file:4s"}, }, -- logs 10/10, ~2 players, 4.3s, 10yd impact + bleed
            { key = "idk_savage_leap_dot",          label = "Savage Leap (bleed)",              privateID = 1321895,                soundM = nil,                           advanced = true }, -- logs 10/10, bleed 6s
        },
    },

    {
        raid    = "Iron Docks",
        boss    = "Grimrail Enforcers",
        bossKey = "idk_enforcers",
        section = "Grimrail Enforcers",
        journalInstanceID = 558,
        journalEncounterID = 1236,
        abilities = {
            { key = "idk_tainted_blood",            label = "Tainted Blood",                    privateID = 163740,                 soundM = nil,                           advanced = true }, -- journal, disease dot
            { key = "idk_jumper_cables",            label = "Malfunctioning Jumper Cables",     privateID = 163376,                 soundM = nil,                           advanced = true }, -- journal
            { key = "idk_flaming_slash",            label = "Flaming Slash",                    privateID = 1321957,                soundM = "file:stack", }, -- logs 10/10, 1 player, 5.8s, damage splits within 5yd
            { key = "idk_flaming_slash_dot",        label = "Flaming Slash (dot)",              privateID = 1321984,                soundM = nil,                           advanced = true }, -- logs 10/10, dot 4s
            { key = "idk_targeted_destruction",     label = "Targeted Destruction",             privateID = 1321995,                soundM = "file:fixate", }, -- logs 10/10, fixates then explodes after 8s, duration in logs not usable
            { key = "idk_fiery_cyclone",            label = "Fiery Cyclone",                    privateID = 1321987,                soundM = nil,                           advanced = true }, -- logs 9/10, stun from being hit
        },
    },

    {
        raid    = "Iron Docks",
        boss    = "Oshir",
        bossKey = "idk_oshir",
        section = "Oshir",
        journalInstanceID = 558,
        journalEncounterID = 1237,
        abilities = {
            { key = "idk_fixate",                   label = "Fixate",                           privateID = 178139,                 soundM = "file:fixate", }, -- journal, caged beast fixate
            { key = "idk_acid_splash",              label = "Acid Splash",                      privateID = 178156,                 soundM = nil,                           advanced = true }, -- journal, dot
            { key = "idk_deafening_roar",           label = "Deafening Roar",                   privateID = 1322330,                soundM = nil,                           advanced = true }, -- journal, silence 10s
            { key = "idk_erupting_stomp",           label = "Erupting Stomp",                   privateID = 1327307,                soundM = "file:targeted", }, -- logs 10/10, ~3 players, 6.5s, stomp towards the target
            { key = "idk_erupting_stomp_dot",       label = "Erupting Stomp (dot)",             privateID = {1327309, 1327313},     soundM = nil,                           advanced = true }, -- logs 10/10 (1327313 2/10), stacking dot 5s
            { key = "idk_rupturing_pounce",         label = "Rupturing Pounce",                 privateID = 1327320,                soundM = nil,                           advanced = true }, -- logs 6/10, bleed
        },
    },

    {
        raid    = "Iron Docks",
        boss    = "Skulloc",
        bossKey = "idk_skulloc",
        section = "Skulloc",
        journalInstanceID = 558,
        journalEncounterID = 1238,
        abilities = {
            { key = "idk_rive",                     label = "Rive",                             privateID = 1322566,                soundM = nil,                           advanced = true }, -- journal, tank, +10% physical taken
            { key = "idk_focused_fire",             label = "Focused Fire",                     privateID = 1322510,                soundM = "file:targeted", }, -- logs 10/10, 1 player, 3s warning before the shots
            { key = "idk_focused_fire_channel",     label = "Focused Fire (channel)",           privateID = 168398,                 soundM = nil,                           advanced = true }, -- logs 10/10, 9s, starts when the 3s warning ends
            { key = "idk_gronn_smash",              label = "Gronn Smash",                      privateID = 168227,                 soundM = nil,                           advanced = true }, -- logs 10/10, everyone, stun 3s
        },
    },

    {
        raid    = "Iron Docks",
        boss    = "Trash mob abilities",
        bossKey = "idk_trash",
        section = "Trash mob abilities",
        abilities = {
            { key = "idk_bladestorm",               label = "Bladestorm",                       privateID = 1331323,                soundM = "file:targeted", }, -- logs 9/10, 1 player, 6s, Battlemasters charge the target
            { key = "idk_explosive_shot",           label = "Explosive Shot",                   privateID = 1322758,                soundM = {"file:spread","file:4s"}, }, -- logs 3/10, 1 player, 4s, 8yd explosion
            { key = "idk_lava_spit",                label = "Lava Spit",                        privateID = 1322859,                soundM = {"file:spread","file:5s"}, }, -- logs 10/10, ~2 players, 5.2s, 6yd impact
            { key = "idk_searing_lava",             label = "Searing Lava",                     privateID = 1324612,                soundM = nil,                           advanced = true }, -- logs 10/10, ground dot
            { key = "idk_flame_breath",             label = "Flame Breath",                     privateID = 1324645,                soundM = nil,                           advanced = true }, -- logs 9/10, dot
            { key = "idk_sundering_slash",          label = "Sundering Slash",                  privateID = 1322706,                soundM = nil,                           advanced = true }, -- logs 10/10, tank, armor reduction
            { key = "idk_gushing_wound",            label = "Gushing Wound",                    privateID = 1327305,                soundM = nil,                           advanced = true }, -- logs 10/10, tank bleed 6s
            { key = "idk_hatchet_toss",             label = "Hatchet Toss",                     privateID = 173112,                 soundM = nil,                           advanced = true }, -- logs 10/10, bleed 6s
            { key = "idk_thundering_stomp",         label = "Thundering Stomp",                 privateID = 173135,                 soundM = nil,                           advanced = true }, -- logs 10/10, everyone
            { key = "idk_numbing_spear",            label = "Numbing Spear",                    privateID = 1322855,                soundM = nil,                           advanced = true }, -- logs 10/10, poison, applies Numbing Agent
            { key = "idk_numbing_agent",            label = "Numbing Agent",                    privateID = 1322857,                soundM = nil,                           advanced = true }, -- logs 10/10, stacking slow
            { key = "idk_earth_shock",              label = "Earth Shock",                      privateID = 1324574,                soundM = nil,                           advanced = true }, -- logs 2/10, magic slow
        },
    },
}
