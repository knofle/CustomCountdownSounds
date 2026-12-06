-- data/S3/m_the_underrot.lua
-- Season 3 (12.2). DRAFT from the journal only (no PTR logs yet, Dec 2026).
-- Only journal spells whose tooltip shows an aura on players. Verify against logs.

CCS_Spells_Mplus_TheUnderrot = {
    {
        raid    = "The Underrot",
        boss    = "Elder Leaxa",
        bossKey = "ur_leaxa",
        section = "Elder Leaxa",
        journalInstanceID = 1022,
        journalEncounterID = 2157,
        abilities = {
            { key = "ur_taint_of_ghuun",            label = "Taint of G'huun",                  privateID = 1328533,                soundM = nil,                           advanced = true }, -- journal, triggers Sanguine Rupture
            { key = "ur_sanguine_rupture",          label = "Sanguine Rupture",                 privateID = 1328535,                soundM = nil,                           advanced = true }, -- journal, heal absorb
        },
    },

    {
        raid    = "The Underrot",
        boss    = "Cragmaw the Infested",
        bossKey = "ur_cragmaw",
        section = "Cragmaw the Infested",
        journalInstanceID = 1022,
        journalEncounterID = 2131,
        abilities = {
            { key = "ur_serrated_fangs",            label = "Serrated Fangs",                   privateID = 260455,                 soundM = nil,                           advanced = true }, -- journal, tank bleed
        },
    },

    {
        raid    = "The Underrot",
        boss    = "Sporecaller Zancha",
        bossKey = "ur_zancha",
        section = "Sporecaller Zancha",
        journalInstanceID = 1022,
        journalEncounterID = 2130,
        abilities = {
            { key = "ur_decaying_spores",           label = "Decaying Spores",                  privateID = 273226,                 soundM = nil,                           advanced = true }, -- journal, disease dot
        },
    },

    {
        raid    = "The Underrot",
        boss    = "Unbound Abomination",
        bossKey = "ur_abomination",
        section = "Unbound Abomination",
        journalInstanceID = 1022,
        journalEncounterID = 2158,
        abilities = {
            { key = "ur_putrid_blood",              label = "Putrid Blood",                     privateID = 269301,                 soundM = nil,                           advanced = true }, -- journal, stacking disease dot
            { key = "ur_cleansing_light",           label = "Cleansing Light",                  privateID = 1331874,                soundM = nil,                           advanced = true }, -- journal, removes Putrid Blood nearby after 6s
            { key = "ur_purification_beam",         label = "Purification Beam",                privateID = 1331900,                soundM = nil,                           advanced = true }, -- journal, +200% damage taken
            { key = "ur_lingering_corruption",      label = "Lingering Corruption",             privateID = 269838,                 soundM = nil,                           advanced = true }, -- journal, dot
        },
    },
}
