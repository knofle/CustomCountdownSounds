-- data/S3/m_the_stonecore.lua
-- Season 3 (12.2). ALPHA, from 7 PTR keystone runs and the journal, Dec 2026.
-- "logs N/7" = seen in N of 7 runs. "journal" = from the journal.
-- Not in any of these runs: 1229342, 1323695.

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
            { key = "sc_rock_blast",                label = "Rock Blast",                       privateID = 1228473,                soundM = nil,                           advanced = true }, -- logs 7/7, bleed
            { key = "sc_shattering_bite",           label = "Shattering Bite",                  privateID = 80028,                  soundM = nil,                           advanced = true }, -- logs 7/7, stacking physical damage taken
            { key = "sc_sink_hole",                 label = "Sink Hole",                        privateID = 1229329,                soundM = nil,                           advanced = true }, -- logs 5/7, ground dot + slow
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
            { key = "sc_crystalline_fracture",      label = "Crystalline Fracture",             privateID = 1324994,                soundM = "file:hide", }, -- logs 7/7, ~2 players, 10s, then Rupture hits everyone in line of sight
            { key = "sc_rupture",                   label = "Rupture",                          privateID = 1325003,                soundM = nil,                           advanced = true }, -- logs 5/7, bleed 7s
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
            { key = "sc_petrification",             label = "Petrification",                    privateID = 1230566,                soundM = nil,                           advanced = true }, -- logs 7/7, stacking slow
            { key = "sc_broken",                    label = "Broken",                           privateID = 1323946,                soundM = nil,                           advanced = true }, -- logs 7/7, -10% damage done per hit into the Bulwark, 20s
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
            { key = "sc_searing_curse",             label = "Searing Curse",                    privateID = 1323573,                soundM = "file:curse", }, -- journal, curse dot + heal absorb
            { key = "sc_ascension",                 label = "Ascension",                        privateID = 1323695,                soundM = nil,                           advanced = true }, -- journal, dot
            { key = "sc_molten_meteor",             label = "Molten Meteor",                    privateID = 1323259,                soundM = "file:stack", }, -- logs 7/7, 6s in the tooltip (logs not usable), damage splits within 12yd
            { key = "sc_flames_of_ascension",       label = "Flames of Ascension",              privateID = 1323707,                soundM = nil,                           advanced = true }, -- logs 3/7, ground dot
        },
    },

    {
        raid    = "The Stonecore",
        boss    = "Trash mob abilities",
        bossKey = "sc_trash",
        section = "Trash mob abilities",
        abilities = {
            { key = "sc_meteor",                    label = "Meteor",                           privateID = 1326038,                soundM = {"file:stack","file:4s"}, }, -- logs 7/7, 1 player, 4s, damage splits within 4yd
            { key = "sc_blazing_shadowflame",       label = "Blazing Shadowflame",              privateID = 1330610,                soundM = nil,                           advanced = true }, -- logs 7/7, tank, 3.5s channel at the target
            { key = "sc_blazing_shadowflame_dot",   label = "Blazing Shadowflame (dot)",        privateID = 1330611,                soundM = nil,                           advanced = true }, -- logs 7/7, tank dot 6s
            { key = "sc_expose_armor",              label = "Expose Armor",                     privateID = 1325397,                soundM = nil,                           advanced = true }, -- logs 7/7, +10% physical taken
            { key = "sc_enveloping_shadowflame",    label = "Enveloping Shadowflame",           privateID = 451224,                 soundM = nil,                           advanced = true }, -- logs 7/7
            { key = "sc_arcane_missiles",           label = "Arcane Missiles",                  privateID = 1326020,                soundM = nil,                           advanced = true }, -- logs 7/7, channel 2.5s
            { key = "sc_frost_nova",                label = "Frost Nova",                       privateID = 1326028,                soundM = nil,                           advanced = true }, -- logs 7/7, root
            { key = "sc_earthquake",                label = "Earthquake",                       privateID = 1330577,                soundM = nil,                           advanced = true }, -- logs 7/7, stacking slow, everyone
            { key = "sc_ruptured_earth",            label = "Ruptured Earth",                   privateID = 1325568,                soundM = nil,                           advanced = true }, -- logs 7/7, ground dot
            { key = "sc_chained_mind",              label = "Chained Mind",                     privateID = 76711,                  soundM = nil,                           advanced = true }, -- logs 3/7, stun 10s
        },
    },
}
