-- Scourge Survivors 0.7 gameplay data: the dash (Space), class ultimates (E) and legendaries from chests.
-- Pure data, no WoW API (loaded after Content.lua and ContentDK.lua; the hidden class's ultimate lives in ContentDK.lua).
local _, ns = ...
local C = ns.Content

---------------------------------------------------------------------------
-- Dash: Space in play. A short burst in the movement (or facing) direction; untouchable for `inv` seconds.
---------------------------------------------------------------------------
C.DASH = {
  dist = 90,       -- px
  time = 0.15,     -- s to cover dist
  inv = 0.2,       -- s of immunity to contact damage and enemy bolts (the dash itself plus a short grace)
  cd = 7,          -- s (110 px / 4 s / 0.3 s made the kiting bot win far more often; 7 s keeps it near the old rate)
}

---------------------------------------------------------------------------
-- Ultimates: E in play once the charge is full. Charge = perSec per second of play + perKill per kill, but kills
-- add at most killCap per second (a late-game horde would otherwise refill it every few seconds; up to killBank
-- seconds' worth waits in a bank). No charge while an ultimate runs. Damage numbers are scaled by Sim.HpScale(t) like the bomb, then by the player's might.
---------------------------------------------------------------------------
C.ULT = { max = 100, perSec = 0.8, perKill = 0.3, killCap = 0.45, killBank = 2 }

local ULTS = {
  paladin = {
    id = "avenging_wrath", kind = "wrath", name = "Avenging Wrath", icon = "Interface\\Icons\\Spell_Holy_AvengineWrath",
    color = { 1, 0.85, 0.35 },
    desc = "A burst of holy light around you hurls enemies back, then 8 sec of +40% damage.",
    dur = 8, radius = 230, dmg = 45, knock = 320, dmgMul = 0.4,
  },
  rogue = {
    id = "shadow_dance", kind = "dance", name = "Shadow Dance", icon = "Interface\\Icons\\Ability_Rogue_ShadowDance",
    color = { 0.65, 0.45, 1 },
    desc = "6 sec: every hit is critical, +30% move speed, and nothing that touches you hurts for the first 1.5 sec.",
    dur = 6, allCrit = true, speedMul = 1.3, imm = 1.5,
  },
  druid = {
    id = "tranquility", kind = "tranq", name = "Tranquility", icon = "Interface\\Icons\\Spell_Nature_Tranquility",
    color = { 0.5, 1, 0.6 },
    desc = "Heals 30% of your health over 5 sec and roots every enemy on screen for 1.5 sec (the Frost Lich is slowed).",
    dur = 5, heal = 0.3, root = 1.5,
  },
  mage = {
    id = "time_warp", kind = "warp", name = "Time Warp", icon = "Interface\\Icons\\Ability_Mage_TimeWarp",
    color = { 0.6, 0.7, 1 },
    desc = "8 sec: your cooldowns are 40% shorter and every enemy on screen is slowed.",
    dur = 8, cdMul = 0.6, slowEvery = 1,
  },
  warlock = {
    id = "summon_infernal", kind = "infernal", name = "Summon Infernal", icon = "Interface\\Icons\\Spell_Shadow_SummonInfernal",
    color = { 0.55, 1, 0.3 },
    desc = "An Infernal crashes into the thickest pack (damage, 1.5 sec stun) and fights at your side for 12 sec.",
    dur = 12, radius = 100, dmg = 15, stun = 1.5, aoe = 1.8, aoeR = 75, tick = 1, move = 180, size = 64,
  },
  hunter = {
    id = "rapid_fire", kind = "rapid", name = "Rapid Fire", icon = "Interface\\Icons\\Ability_Hunter_RunningShot",
    color = { 0.95, 0.8, 0.45 },
    desc = "6 sec: your Hunter skills' cooldowns are 60% shorter.",
    dur = 6, cdMul = 0.4, ownSkills = true,
  },
}
for cls, u in pairs(ULTS) do C.CLASSES[cls].ult = u end

-- every class's ultimate by id (results rows, tally); filled again by C.RegisterUlts after ContentDK adds its own
C.ULT_BY_ID = {}
function C.RegisterUlts()
  for _, cd in pairs(C.CLASSES) do if cd.ult then C.ULT_BY_ID[cd.ult.id] = cd.ult end end
end
C.RegisterUlts()

---------------------------------------------------------------------------
-- Legendaries: from 4:00 a chest may offer one instead of its upgrades (Take / Leave). Two slots per run.
-- text = the bonus, cost = the drawback (nil: none). Numbers in the table are read by Sim.
---------------------------------------------------------------------------
C.LEGEND_SLOTS = 2
C.LEGEND_FROM = 240          -- s
C.LEGEND_CHANCE = 0.12       -- per chest, +LEGEND_LUCK per shop Luck rank; the Frost Lich's chest always offers one
C.LEGEND_LUCK = 0.03

C.LEGENDS = {
  { id = "thunderfury", name = "Thunderfury, Blessed Blade of the Windseeker", short = "Thunderfury", icon = "Interface\\Icons\\INV_Sword_39",
    color = { 0.45, 0.75, 1 }, text = "Hits have a 12% chance to arc lightning to 3 more enemies and slow them.",
    chance = 0.12, jumps = 3, dmg = 8, range = 160, slow = 1.2, perSec = 2.5 },
  { id = "ashbringer", name = "The Ashbringer", short = "Ashbringer", icon = "Interface\\Icons\\INV_Sword_2H_AshbringerCorrupt",
    color = { 1, 0.85, 0.5 }, text = "+20% damage. Kills heal 1 health (at most 5 a second).",
    might = 0.20, heal = 1, healPerSec = 5 },
  { id = "frostmourne", name = "Frostmourne", short = "Frostmourne", icon = "Interface\\Icons\\INV_Sword_122",
    color = { 0.55, 0.85, 1 }, text = "Kills have a 10% chance to raise a ghoul that fights for you for 10 sec (at most 4).",
    cost = "-15% base health.", chance = 0.10, max = 4, life = 10, dmg = 8, cd = 0.7, move = 230, range = 300, hpCut = 0.15 },
  { id = "atiesh", name = "Atiesh, Greatstaff of the Guardian", short = "Atiesh", icon = "Interface\\Icons\\INV_Staff_Medivh",
    color = { 0.8, 0.6, 1 }, text = "+12% area, -8% cooldowns.",
    area = 0.12, haste = 0.92 },
  { id = "sulfuras", name = "Sulfuras, Hand of Ragnaros", short = "Sulfuras", icon = "Interface\\Icons\\INV_Hammer_Unique_Sulfuras",
    color = { 1, 0.5, 0.15 }, text = "Every 9 sec a meteor falls on the thickest pack of enemies.",
    every = 9, radius = 75, dmg = 14, delay = 0.6 },
  { id = "thoridal", name = "Thori'dal, the Stars' Fury", short = "Thori'dal", icon = "Interface\\Icons\\INV_Weapon_Bow_39",
    color = { 1, 0.85, 0.45 }, text = "+1 projectile and +1 pierce on bolt, fan and missile skills.",
    cost = "-10% damage.", amount = 1, pierce = 1, might = -0.10 },
  { id = "warglaives", name = "Warglaives of Azzinoth", short = "Warglaives", icon = "Interface\\Icons\\INV_Weapon_Glave_01",
    color = { 0.5, 1, 0.4 }, text = "Dash cooldown -40%. Dashing through enemies cuts them.",
    dashCd = 0.6, dmg = 24, radius = 34 },
  { id = "valanyr", name = "Val'anyr, Hammer of Ancient Kings", short = "Val'anyr", icon = "Interface\\Icons\\INV_Mace_99",
    color = { 1, 0.95, 0.6 }, text = "Your heals also give a shield for the same amount (at most 30% of your health).",
    cap = 0.3 },
}
C.LEGEND_BY_ID = {}
for _, l in ipairs(C.LEGENDS) do C.LEGEND_BY_ID[l.id] = l end

-- card text: effect plus the drawback in orange
function C.LegendText(l)
  return l.text .. (l.cost and ("  |cffff8040" .. l.cost .. "|r") or "")
end
