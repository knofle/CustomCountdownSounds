-- data/S3/m_sanguine_depths.lua
-- Season 3 (12.2). ALPHA, from 6 PTR keystone runs (+17 to +20), Dec 2026.
-- "logs N/6" = seen in N of 6 runs (bosses: N of the boss pulls).
-- Not verified as private auras yet.

CCS_Spells_Mplus_SanguineDepths = {
    {
        raid    = "Sanguine Depths",
        boss    = "Kryxis the Voracious",
        bossKey = "sd_kryxis",
        section = "Kryxis the Voracious",
        journalInstanceID = 1189,
        journalEncounterID = 2388,
        abilities = {
            { key = "sd_severing_smash",            label = "Severing Smash",                   privateID = 1320222,                soundM = {"file:spread","file:4s"}, }, -- logs 6/6, 4s in logs, journal 319685
            { key = "sd_severing_smash_dot",        label = "Severing Smash (dot)",             privateID = 1320229,                soundM = nil,                           advanced = true }, -- logs 7/7 (Dec 27+), 8s, lands when the 4s warning ends
            { key = "sd_severed_essence",           label = "Severed Essence",                  privateID = 1320211,                soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "sd_coalesced_essence",         label = "Coalesced Essence",                privateID = 319687,                 soundM = nil,                           advanced = true }, -- logs 6/6, journal 319684
        },
    },

    {
        raid    = "Sanguine Depths",
        boss    = "Executor Tarvold",
        bossKey = "sd_tarvold",
        section = "Executor Tarvold",
        journalInstanceID = 1189,
        journalEncounterID = 2415,
        abilities = {
            { key = "sd_castigate",                 label = "Castigate",                        privateID = 322554,                 soundM = "file:spread", }, -- logs 6/7, 6s in logs, 6yd splash
            { key = "sd_residue",                   label = "Residue",                          privateID = 1320913,                soundM = nil,                           advanced = true }, -- logs 6/7
            { key = "sd_sintouched_anima",          label = "Sintouched Anima",                 privateID = 328494,                 soundM = nil,                           advanced = true }, -- logs 3/7, curse, 6s silence + pacify since Dec 22 (was a stun)
        },
    },

    {
        raid    = "Sanguine Depths",
        boss    = "Grand Proctor Beryllia",
        bossKey = "sd_beryllia",
        section = "Grand Proctor Beryllia",
        journalInstanceID = 1189,
        journalEncounterID = 2421,
        abilities = {
            { key = "sd_agonize",                   label = "Agonize",                          privateID = 328593,                 soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "sd_iron_spikes",               label = "Iron Spikes",                      privateID = 325254,                 soundM = nil,                           advanced = true }, -- logs 6/6, tank
            { key = "sd_fragment_of_radiance",      label = "Fragment of Radiance",             privateID = 328737,                 soundM = nil,                           advanced = true }, -- logs 6/6, helpful (reduces Rite of Supremacy)
            { key = "sd_rite_of_supremacy",         label = "Rite of Supremacy",                privateID = 1320963,                soundM = nil,                           advanced = true }, -- logs 2/6, journal 325360
        },
    },

    {
        raid    = "Sanguine Depths",
        boss    = "General Kaal",
        bossKey = "sd_kaal",
        section = "General Kaal",
        journalInstanceID = 1189,
        journalEncounterID = 2407,
        abilities = {
            { key = "sd_wicked_rush",               label = "Wicked Rush",                      privateID = 323845,                 soundM = {"file:targeted","file:4,5s"}, }, -- logs 6/6, 4.6s in logs (tooltip says 10s)
            { key = "sd_wicked_rush_dot",           label = "Wicked Rush (dot)",                privateID = 331415,                 soundM = nil,                           advanced = true }, -- logs 7/7 (Dec 27+), lands when the 4.6s warning ends
        },
    },

    {
        raid    = "Sanguine Depths",
        boss    = "Trash mob abilities",
        bossKey = "sd_trash",
        section = "Trash mob abilities",
        abilities = {
            { key = "sd_withering_anguish",         label = "Withering Anguish",                privateID = 1322648,                soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "sd_shining_radiance",          label = "Shining Radiance",                 privateID = 324092,                 soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "sd_sanctified_eruption",       label = "Sanctified Eruption",              privateID = 1321974,                soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "sd_overseers_chains",          label = "Overseer's Chains",                privateID = {1322369, 1322370},     soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "sd_serrated_bite",             label = "Serrated Bite",                    privateID = 1322669,                soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "sd_animated_weapon",           label = "Animated Weapon",                  privateID = 1331767,                soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "sd_wrack_soul",                label = "Wrack Soul",                       privateID = 321038,                 soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "sd_paper_cuts",                label = "Paper Cuts",                       privateID = 1322559,                soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "sd_umbral_eruption",           label = "Umbral Eruption",                  privateID = 1322101,                soundM = {"file:spread","file:3,5s"}, }, -- logs 6/6, 3.5s in logs (tooltip says 10s)
            { key = "sd_umbral_eruption_dot",       label = "Umbral Eruption (dot)",            privateID = 1322104,                soundM = nil,                           advanced = true }, -- logs 7/7 (Dec 27+), 8s, lands when the 3.5s warning ends
            { key = "sd_engorge",                   label = "Engorge",                          privateID = 1322120,                soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "sd_severing_slice",            label = "Severing Slice",                   privateID = 322429,                 soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "sd_bludgeoning_bashes",        label = "Bludgeoning Bashes",               privateID = 1322961,                soundM = nil,                           advanced = true }, -- logs 6/6
            { key = "sd_echoing_thrust",            label = "Echoing Thrust",                   privateID = 320991,                 soundM = nil,                           advanced = true }, -- logs 5/6, +100% physical taken
            { key = "sd_curse_of_suppression",      label = "Curse of Suppression",             privateID = 326836,                 soundM = nil,                           advanced = true }, -- logs 4/6, curse silence
            { key = "sd_volatile_trap",             label = "Volatile Trap",                    privateID = 334563,                 soundM = nil,                           advanced = true }, -- logs 4/6
            { key = "sd_wave_of_suppression",       label = "Wave of Suppression",              privateID = 1322185,                soundM = nil,                           advanced = true }, -- logs 1/6, curse silence
        },
    },
}
