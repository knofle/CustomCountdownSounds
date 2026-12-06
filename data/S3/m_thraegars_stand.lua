-- data/S3/m_thraegars_stand.lua
-- Season 3 (12.2), new dungeon. DRAFT from the journal only (no PTR logs yet, Dec 2026).
-- The journal shows few player auras here, so this list is thin. Verify against logs.

CCS_Spells_Mplus_ThraegarsStand = {
    {
        raid    = "Thraegar's Stand",
        boss    = "Deepskar Foremen",
        bossKey = "ts_foremen",
        section = "Deepskar Foremen",
        journalInstanceID = 1329,
        journalEncounterID = 2913,
        abilities = {
            -- No player auras in the journal yet.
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
            -- No player auras in the journal yet.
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
            { key = "ts_venerating_reprisal",       label = "Venerating Reprisal",              privateID = 1322577,                soundM = nil,                           advanced = true }, -- journal, group-wide damage 15s
        },
    },
}
