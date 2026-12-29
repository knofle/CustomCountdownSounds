-- data/S3/m_the_underrot.lua
-- Season 3 (12.2). ALPHA, from 7 PTR keystone runs and the journal, Dec 2026.
-- "logs N/7" = seen in N of 7 runs. "journal" = from the journal.
-- Not in any of these runs: 1331874.

CCS_Spells_Mplus_TheUnderrot = {
    {
        raid    = "The Underrot",
        boss    = "Elder Leaxa",
        bossKey = "ur_leaxa",
        section = "Elder Leaxa",
        journalInstanceID = 1022,
        journalEncounterID = 2157,
        abilities = {
            { key = "ur_taint_of_ghuun",            label = "Taint of G'huun",                  privateID = 1328533,                soundM = "file:move", }, -- journal, triggers Sanguine Rupture
            { key = "ur_sanguine_rupture",          label = "Sanguine Rupture",                 privateID = 1328535,                soundM = nil,                           advanced = true }, -- journal, heal absorb
            { key = "ur_corrupted_blood",           label = "Corrupted Blood",                  privateID = 1328539,                soundM = nil,                           advanced = true }, -- logs 7/7, ground, -99% damage and healing done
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
            { key = "ur_upheaval",                  label = "Upheaval",                         privateID = 259718,                 soundM = "file:out", }, -- logs 7/7, ~2 players, 6.5s, 8yd knock up, also destroys spore pods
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
            { key = "ur_putrid_blood",              label = "Putrid Blood",                     privateID = 269301,                 soundM = nil,                           advanced = true }, -- journal, stacking dot, not disease dispellable since Dec 22
            { key = "ur_cleansing_light",           label = "Cleansing Light",                  privateID = 1331874,                soundM = "file:stack", }, -- journal, removes Putrid Blood nearby after 6s
            { key = "ur_lingering_corruption",      label = "Lingering Corruption",             privateID = 269838,                 soundM = nil,                           advanced = true }, -- journal, dot
        },
    },

    {
        raid    = "The Underrot",
        boss    = "Trash mob abilities",
        bossKey = "ur_trash",
        section = "Trash mob abilities",
        abilities = {
            { key = "ur_dark_omen",                 label = "Dark Omen",                        privateID = 265568,                 soundM = "file:spread", }, -- logs 7/7, 1 player, 6s, damage within 4yd
            { key = "ur_wicked_embrace",            label = "Wicked Embrace",                   privateID = 266265,                 soundM = nil,                           advanced = true }, -- logs 7/7, magic dot 12s
            { key = "ur_withering_curse",           label = "Withering Curse",                  privateID = 1328049,                soundM = nil,                           advanced = true }, -- logs 7/7, curse, applies Wither
            { key = "ur_wither",                    label = "Wither",                           privateID = 1328052,                soundM = nil,                           advanced = true }, -- logs 7/7, stacking max health reduction + slow
            { key = "ur_corrupt",                   label = "Corrupt",                          privateID = 1328159,                soundM = nil,                           advanced = true }, -- logs 7/7, dot 6s
            { key = "ur_void_spit",                 label = "Void Spit",                        privateID = 272180,                 soundM = nil,                           advanced = true }, -- logs 7/7, dot 5s
            { key = "ur_barbed_spear",              label = "Barbed Spear",                     privateID = 265376,                 soundM = nil,                           advanced = true }, -- logs 7/7, slow 8s
            { key = "ur_putrefying_pollen",         label = "Putrefying Pollen",                privateID = 1327927,                soundM = nil,                           advanced = true }, -- logs 7/7, disease, heal absorb, everyone
            { key = "ur_wave_of_decay",             label = "Wave of Decay",                    privateID = 278789,                 soundM = nil,                           advanced = true }, -- logs 7/7, ground dot
            { key = "ur_corrupted_blood_trash",     label = "Corrupted Blood (trash)",          privateID = 1327669,                soundM = nil,                           advanced = true }, -- logs 7/7, ground, -99% damage and healing done
            { key = "ur_rampant_rot",               label = "Rampant Rot",                      privateID = 1327783,                soundM = nil,                           advanced = true }, -- logs 7/7, tank disease, explodes at 5 stacks
            { key = "ur_rotting_bite",              label = "Rotting Bite",                     privateID = 1327968,                soundM = nil,                           advanced = true }, -- logs 7/7, tank disease, armor reduction
            { key = "ur_frozen_bone",               label = "Frozen Bone",                      privateID = 1328154,                soundM = nil,                           advanced = true }, -- logs 7/7, tank, melee attack speed
            { key = "ur_blood_harvest",             label = "Blood Harvest",                    privateID = 1327591,                soundM = nil,                           advanced = true }, -- logs 7/7, bleed 6s
            { key = "ur_rot_spew",                  label = "Rot Spew",                         privateID = 1327843,                soundM = nil,                           advanced = true }, -- logs 6/7, haste reduction 10s
            { key = "ur_orb_of_despair",            label = "Orb of Despair",                   privateID = 1327656,                soundM = nil,                           advanced = true }, -- logs 5/7, curse, max health reduction 20s
        },
    },
}
