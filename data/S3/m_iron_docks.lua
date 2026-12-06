-- data/S3/m_iron_docks.lua
-- Season 3 (12.2). DRAFT from the journal only (no PTR logs yet, Dec 2026).
-- Only journal spells whose tooltip shows an aura on players. Verify against logs.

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
            { key = "idk_fixate",                   label = "Fixate",                           privateID = 178139,                 soundM = nil,                           advanced = true }, -- journal, caged beast fixate
            { key = "idk_acid_splash",              label = "Acid Splash",                      privateID = 178156,                 soundM = nil,                           advanced = true }, -- journal, dot
            { key = "idk_deafening_roar",           label = "Deafening Roar",                   privateID = 1322330,                soundM = nil,                           advanced = true }, -- journal, silence 10s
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
        },
    },
}
