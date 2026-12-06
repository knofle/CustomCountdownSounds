-- data/S3/m_the_stonecore.lua
-- Season 3 (12.2). DRAFT from the journal only (no PTR logs yet, Dec 2026).
-- Only journal spells whose tooltip shows an aura on players. Verify against logs.

CCS_Spells_Mplus_TheStonecore = {
    {
        raid    = "The Stonecore",
        boss    = "Corborus",
        bossKey = "sc_corborus",
        section = "Corborus",
        journalInstanceID = 67,
        journalEncounterID = 110,
        abilities = {
            { key = "sc_quake",                     label = "Quake",                            privateID = 1229342,                soundM = nil,                           advanced = true }, -- journal, dot
        },
    },

    {
        raid    = "The Stonecore",
        boss    = "Slabhide",
        bossKey = "sc_slabhide",
        section = "Slabhide",
        journalInstanceID = 67,
        journalEncounterID = 111,
        abilities = {
            { key = "sc_stone_breath",              label = "Stone Breath",                     privateID = 1329823,                soundM = nil,                           advanced = true }, -- journal, heal absorb
        },
    },

    {
        raid    = "The Stonecore",
        boss    = "Ozruk",
        bossKey = "sc_ozruk",
        section = "Ozruk",
        journalInstanceID = 67,
        journalEncounterID = 112,
        abilities = {
            { key = "sc_petrifying_aura",           label = "Petrifying Aura",                  privateID = 1230565,                soundM = nil,                           advanced = true }, -- journal, dot + petrification
        },
    },

    {
        raid    = "The Stonecore",
        boss    = "High Priestess Azil",
        bossKey = "sc_azil",
        section = "High Priestess Azil",
        journalInstanceID = 67,
        journalEncounterID = 113,
        abilities = {
            { key = "sc_searing_curse",             label = "Searing Curse",                    privateID = 1323573,                soundM = nil,                           advanced = true }, -- journal, curse dot + heal absorb
            { key = "sc_ascension",                 label = "Ascension",                        privateID = 1323695,                soundM = nil,                           advanced = true }, -- journal, dot
        },
    },
}
