-- data/Forever/r_hyjal_summit.lua
-- Hyjal Summit (WoW: Forever, 20-player). Forever pool.
-- soundH = the one Forever difficulty (soundM kept the same), soundStack = Aura Stack, soundRemove = Aura Remove
--
-- FRAMEWORK ONLY: no logs or journal data yet (raid opens 2026-12-09, no PTR).
-- Boss names and order from the "Conqueror of the Wilds" achievement, not a kill order.
-- Sources disagree on the final boss (The Wild King or Nythus the Dreambound)
-- and on the spelling Sylvestris / Sylvesteris.

-- WoW: Forever only.
if select(4, GetBuildInfo()) >= 100000 then return end

local R = "Hyjal Summit"

local entries = {
    { raid = R, boss = "Bandalar",              bossKey = "hs_bandalar",        section = "|cff5fd08aBandalar|r",              abilities = {} },
    { raid = R, boss = "Ancient of Decay",      bossKey = "hs_ancient_decay",   section = "|cff58c884Ancient of Decay|r",      abilities = {} },
    { raid = R, boss = "Time-Lost Battalion",   bossKey = "hs_battalion",       section = "|cff66d690Time-Lost Battalion|r",   abilities = {} },
    { raid = R, boss = "Sylvestris Dusksong",   bossKey = "hs_sylvestris",      section = "|cff5bcc86Sylvestris Dusksong|r",   abilities = {} },
    { raid = R, boss = "Old Gloomlurker",       bossKey = "hs_gloomlurker",     section = "|cff62d38dOld Gloomlurker|r",       abilities = {} },
    { raid = R, boss = "Gharalis the Abyssal",  bossKey = "hs_gharalis",        section = "|cff55c480Gharalis the Abyssal|r",  abilities = {} },
    { raid = R, boss = "Kathris the Haunted",   bossKey = "hs_kathris",         section = "|cff69d993Kathris the Haunted|r",   abilities = {} },
    { raid = R, boss = "Anara Chillwind",       bossKey = "hs_anara",           section = "|cff5ecf89Anara Chillwind|r",       abilities = {} },
    { raid = R, boss = "Elder Minderel",        bossKey = "hs_minderel",        section = "|cff60d18bElder Minderel|r",        abilities = {} },
    { raid = R, boss = "Tracker Stillwind",     bossKey = "hs_stillwind",       section = "|cff57c682Tracker Stillwind|r",     abilities = {} },
    { raid = R, boss = "Council of Thorns",     bossKey = "hs_council",         section = "|cff64d48eCouncil of Thorns|r",     abilities = {} },
    { raid = R, boss = "Nythus the Dreambound", bossKey = "hs_nythus",          section = "|cff5acb85Nythus the Dreambound|r", abilities = {} },
    { raid = R, boss = "The Wild King",         bossKey = "hs_wild_king",       section = "|cff67d791The Wild King|r",         abilities = {} },
}

for _, e in ipairs(entries) do
    CCS_Spells_Raid_F[#CCS_Spells_Raid_F + 1] = e
end
