-- data/Forever/r_barrow_deeps.lua
-- Barrow Deeps (WoW: Forever, 10-player). Forever pool.
-- soundH = the one Forever difficulty (soundM kept the same), soundStack = Aura Stack, soundRemove = Aura Remove
--
-- FRAMEWORK ONLY: no logs or journal data yet (raid opens 2026-12-09, no PTR).
-- Boss names and order from the "Conqueror of the Deeps" achievement, not a kill order.
-- Older lists had Deepscar Matriarch where Chillhowl is now.

-- WoW: Forever only.
if select(4, GetBuildInfo()) >= 100000 then return end

local R = "Barrow Deeps"

local entries = {
    { raid = R, boss = "Chillhowl",                bossKey = "bd_chillhowl",       section = "|cff8fb8e0Chillhowl|r",                abilities = {} },
    { raid = R, boss = "Elder Tangleclaw",         bossKey = "bd_tangleclaw",      section = "|cff87b0daElder Tangleclaw|r",         abilities = {} },
    { raid = R, boss = "Khalith the Dreadspinner", bossKey = "bd_khalith",         section = "|cff97c0e6Khalith the Dreadspinner|r", abilities = {} },
    { raid = R, boss = "Well of Sorrow",           bossKey = "bd_well_of_sorrow",  section = "|cff8ab4dcWell of Sorrow|r",           abilities = {} },
    { raid = R, boss = "Amethrax",                 bossKey = "bd_amethrax",        section = "|cff93bce3Amethrax|r",                 abilities = {} },
    { raid = R, boss = "Del'lynar Songwood",       bossKey = "bd_dellynar",        section = "|cff85acd6Del'lynar Songwood|r",       abilities = {} },
    { raid = R, boss = "Ravus and Darlissa",       bossKey = "bd_ravus_darlissa",  section = "|cff9bc4e8Ravus and Darlissa|r",       abilities = {} },
    { raid = R, boss = "Sonya Darkhallow",         bossKey = "bd_sonya",           section = "|cff8cb6deSonya Darkhallow|r",         abilities = {} },
}

for _, e in ipairs(entries) do
    CCS_Spells_Raid_F[#CCS_Spells_Raid_F + 1] = e
end
