-- data/spells_mplus_magisters_terrace.lua

CCS_Spells_Mplus_MagistersTerrace = {
    {
        raid    = "Magister's Terrace",
        boss    = "Arcanotron Custos",
        bossKey = "mt_arcanotron",
        section = "Arcanotron Custos",
        journalInstanceID = 1300,
        journalEncounterID = 2659,
        abilities = {
            { key = "mt_arcane_residue",     label = "Arcane Residue",     privateID = 1214089, soundM = nil, advanced = true }, -- 12.2 PTR logs 5/5
            { key = "mt_unstable_energy",    label = "Unstable Energy",    privateID = 1243905, soundM = nil, advanced = true }, -- 12.2 PTR logs 5/5
            { key = "mt_ethereal_shackles",  label = "Ethereal Shackles",  privateID = 1214038, soundM = nil, advanced = true }, -- 12.2 PTR logs 5/5, magic root
        },
    },

    {
        raid    = "Magister's Terrace",
        boss    = "Seranel Sunlash",
        bossKey = "mt_seranel",
        section = "Seranel Sunlash",
        journalInstanceID = 1300,
        journalEncounterID = 2661,
        abilities = {
            { key = "mt_runic_mark",        label = "Runic Mark",         privateID = 1225792, soundM = "clear"  },
            { key = "mt_null_reaction",      label = "Null Reaction",      privateID = 1246446, soundM = nil, advanced = true }, -- 12.2 PTR logs 4/4
            { key = "mt_suppression_zone",   label = "Suppression Zone",   privateID = 1225015, soundM = nil, advanced = true }, -- 12.2 PTR logs 4/4, silence + pacify
            { key = "mt_feedback",           label = "Feedback",           privateID = 1225135, soundM = nil, advanced = true }, -- 12.2 PTR logs 4/4
            { key = "mt_wave_of_silence",    label = "Wave of Silence",    privateID = 1225205, soundM = nil, advanced = true }, -- 12.2 PTR logs 1/4
        },
    },
        
    {
        raid    = "Magister's Terrace",
        boss    = "Gemellus",
        bossKey = "mt_gemellus",
        section = "Gemellus",
        journalInstanceID = 1300,
        journalEncounterID = 2660,
        abilities = {
            { key = "mt_neural_link",        label = "Neural Link",       privateID = 1253709, soundM = "break"  },
            --{ key = "mt_cosmic_sting",       label = "Cosmic Sting",      privateID = 1223958, soundM = {"drop","file:ccs4s"}  }, --not private
            --{ key = "mt_astral_grasp",       label = "Astral Grasp",      privateID = 1224299, soundM = "pull"  }, --not private
            { key = "mt_void_secretions",    label = "Void Secretions",    privateID = 1224104, soundM = nil, advanced = true }, -- 12.2 PTR logs 4/4
            { key = "mt_cosmic_sting_b",     label = "Cosmic Sting",       privateID = 1284958, soundM = nil, advanced = true }, -- 12.2 PTR logs 4/4, new ID (1223958 was not private)
            { key = "mt_cosmic_radiation",   label = "Cosmic Radiation",   privateID = 1224401, soundM = nil, advanced = true }, -- 12.2 PTR logs 2/4
        },
        
    },
    {
    
    raid    = "Magister's Terrace",
        boss    = "Degentrius",
        bossKey = "mt_degentrius",
        section = "Degentrius",
        journalInstanceID = 1300,
        journalEncounterID = 2662,
        abilities = {
            { key = "mt_unstable_void_essence",         label = "Unstable Void Essence",        privateID = 1215157, soundM = nil  },
            { key = "mt_entropy_orb",                   label = "Entropy Orb",                  privateID = 1269631, soundM = nil  },
            --{ key = "mt_devouring_entropy",  label = "Devouring Entropy", privateID = 1215897, soundM = "targeted"  }, --not private
        },
    },

    {
        raid    = "Magister's Terrace",
        boss    = "Trash mob abilities",
        bossKey = "mt_trash",
        section = "Trash mob abilities",
        abilities = {
            -- From 12.2 PTR logs (6 keys). "N/6" = seen in N runs.
            { key = "mt_ignition",           label = "Ignition",           privateID = 1254338, soundM = nil, advanced = true }, -- 6/6, fire dot
            { key = "mt_holy_fire",          label = "Holy Fire",          privateID = 1255187, soundM = nil, advanced = true }, -- 6/6, magic dot
            { key = "mt_arcane_residue_t",   label = "Arcane Residue (trash)",    privateID = 1282053, soundM = nil, advanced = true }, -- 6/6
            { key = "mt_ethereal_shackles_t", label = "Ethereal Shackles (trash)", privateID = 1282055, soundM = nil, advanced = true }, -- 6/6, magic root
            { key = "mt_arcane_beam",        label = "Arcane Beam",        privateID = 1282050, soundM = nil, advanced = true }, -- 6/6
            { key = "mt_runic_glaive",       label = "Runic Glaive",       privateID = 1244907, soundM = nil, advanced = true }, -- 5/6, dot
            { key = "mt_shhhh",              label = "Shhhh!",             privateID = 1270762, soundM = nil, advanced = true }, -- 5/6, 6s stun
            { key = "mt_arcane_prison",      label = "Arcane Prison",      privateID = 1237728, soundM = nil, advanced = true }, -- 5/6, stun
            { key = "mt_devouring_strike",   label = "Devouring Strike",   privateID = 1264687, soundM = nil, advanced = true }, -- 4/6, heal absorb
            { key = "mt_void_bomb",          label = "Void Bomb",          privateID = 1248138, soundM = {"file:bomb","file:5s"}, }, -- 4/6, group damage on expiry
            { key = "mt_polymorph",          label = "Polymorph",          privateID = 468966,  soundM = nil, advanced = true }, -- 4/6, magic
            { key = "mt_flamestrike",        label = "Flamestrike",        privateID = 427473,  soundM = nil, advanced = true }, -- 3/6, ground dot
            { key = "mt_consuming_void",     label = "Consuming Void",     privateID = 1245068, soundM = nil, advanced = true }, -- 3/6, magic dot
            { key = "mt_terror_wave",        label = "Terror Wave",        privateID = 1264693, soundM = nil, advanced = true }, -- 1/6
            { key = "mt_void_blast",         label = "Void Blast",         privateID = 1265938, soundM = nil, advanced = true }, -- 1/6
        },
    },
}