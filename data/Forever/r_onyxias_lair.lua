-- data/Forever/r_onyxias_lair.lua
-- Onyxia's Lair (WoW: Forever, 40-player, one boss in three phases). Forever pool.
-- soundH = the one Forever difficulty (soundM kept the same), soundStack = Aura Stack, soundRemove = Aura Remove
--
-- FRAMEWORK ONLY: no logs or journal data yet (raid opens 2026-12-09, no PTR).

-- WoW: Forever only.
if select(4, GetBuildInfo()) >= 100000 then return end

local entries = {
    { raid = "Onyxia's Lair", boss = "Onyxia", bossKey = "ony_onyxia", section = "|cffd8603aOnyxia|r", abilities = {} },
}

for _, e in ipairs(entries) do
    CCS_Spells_Raid_F[#CCS_Spells_Raid_F + 1] = e
end
