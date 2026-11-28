-- Scourge Survivors: the minimap radar in the arena's top-right corner (0.7).
-- The player sits in the middle; chests, the gold goblin, braziers, elites and the boss are dots. Anything beyond
-- the radar's range is clamped to its rim, so things off screen still show their direction. Updated every 0.1 s
-- from pooled textures (no per-update allocation). Toggle: db.radar (settings panel, /azs radar).
local _, ns = ...
local Radar = {}
ns.Radar = Radar

local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local SIZE = 110 -- px
local RIM = 50 -- dots are clamped to this radius from the centre
local RANGE = 1.5 -- radar radius = 1.5 x the view radius (the screen's half diagonal) in world px
local EVERY = 0.1 -- s between updates
local MAX_DOTS = 48
Radar.SIZE, Radar.RIM, Radar.EVERY = SIZE, RIM, EVERY
-- top-right of the arena, below the kills / gold / Ascension-Endless lines (they end about 62 px down)
Radar.X, Radar.Y = -10, -70

-- dot styles: size, r, g, b
local STYLE = {
  chest   = { 7, 1, 0.82, 0.1 },
  goblin  = { 7, 1, 1, 0.3 },
  brazier = { 5, 1, 0.5, 0.15 },
  elite   = { 7, 0.75, 0.35, 1 },
  boss    = { 11, 1, 0.15, 0.15 },
  arena   = { 3, 0.8, 0.8, 0.9 },
}
Radar.STYLE = STYLE

local root, dots, view
local acc = 0
Radar.updates = 0 -- counted for the tests

local function disc(parent, layer, sub, size, r, g, b, a)
  local t = parent:CreateTexture(nil, layer, nil, sub)
  t:SetSize(size, size)
  if t:SetTexture(CIRCLE) then t:SetVertexColor(r, g, b, a or 1) else t:SetColorTexture(r, g, b, a or 1) end
  return t
end

function Radar.Init(frame)
  root = CreateFrame("Frame", nil, frame)
  root:SetSize(SIZE, SIZE)
  root:SetPoint("TOPRIGHT", frame, "TOPRIGHT", Radar.X, Radar.Y)
  root:SetFrameLevel(frame:GetFrameLevel() + 12) -- over the world and the HUD (10), under every panel (20)
  local edge = disc(root, "BACKGROUND", -1, SIZE, 0.45, 0.36, 0.15, 0.85)
  edge:SetPoint("CENTER")
  local bg = disc(root, "BACKGROUND", 0, SIZE - 4, 0.02, 0.03, 0.02, 0.72)
  bg:SetPoint("CENTER")
  -- the screen's area, as a thin rectangle around the player (sized each update)
  view = {}
  for i = 1, 4 do
    local l = root:CreateTexture(nil, "BORDER")
    l:SetColorTexture(1, 1, 1, 0.18)
    view[i] = l
  end
  local me = disc(root, "OVERLAY", 2, 6, 1, 1, 1, 1)
  me:SetPoint("CENTER")
  Radar.me = me
  dots = {}
  Radar.root, Radar.dots = root, dots
  root:Hide()
end

local nDots
local function dot(dx, dy, style)
  if nDots >= MAX_DOTS then return end
  nDots = nDots + 1
  local t = dots[nDots]
  if not t then
    t = disc(root, "ARTWORK", 0, 6, 1, 1, 1, 1)
    dots[nDots] = t
  end
  local d2 = dx * dx + dy * dy
  local clamped = d2 > RIM * RIM
  if clamped then
    local k = RIM / math.sqrt(d2)
    dx, dy = dx * k, dy * k
  end
  if t.style ~= style then
    t.style = style
    local s = STYLE[style]
    t:SetSize(s[1], s[1])
    t:SetVertexColor(s[2], s[3], s[4], 1)
  end
  if t.clamped ~= clamped then t.clamped = clamped; t:SetAlpha(clamped and 0.75 or 1) end
  t:ClearAllPoints()
  t:SetPoint("CENTER", root, "CENTER", dx, dy)
  t.dx, t.dy = dx, dy
  if not t:IsShown() then t:Show() end
end

-- true when the radar is on for this mode
local function wanted(S, mode)
  return S and ns.db and ns.db.radar and mode ~= "title" and mode ~= "over" and not S.stress
end

function Radar.Hide()
  if root and root:IsShown() then root:Hide() end
  acc = EVERY -- the next shown frame updates at once
end

-- called every frame from Main's OnUpdate; does the work every EVERY seconds
function Radar.Update(S, elapsed, mode, w, h)
  if not root then return end
  if not wanted(S, mode) then Radar.Hide() return end
  if not root:IsShown() then root:Show(); acc = EVERY end
  acc = acc + (elapsed or 0)
  if acc < EVERY then return end
  acc = acc - EVERY
  if acc > EVERY then acc = 0 end -- a long frame does not queue updates
  Radar.updates = Radar.updates + 1
  local p = S.p
  local px, py = p.x, p.y
  local k = RIM / ((S.viewR or 600) * RANGE)
  nDots = 0
  -- events and big enemies (boss last, so it draws on top)
  local E, boss = S.enemies, nil
  for i = 1, S.nE or 0 do
    local e = E[i]
    if not e.dead then
      local d = e.def
      if d and d.boss then boss = e
      elseif e.kind == "goblin" then dot((e.x - px) * k, (e.y - py) * k, "goblin")
      elseif e.kind == "brazier" then dot((e.x - px) * k, (e.y - py) * k, "brazier")
      elseif d and d.elite then dot((e.x - px) * k, (e.y - py) * k, "elite") end
    end
  end
  local I = S.items
  for i = 1, S.nI or 0 do
    local it = I[i]
    if it.kind == "chest" and not it.dead then dot((it.x - px) * k, (it.y - py) * k, "chest") end
  end
  -- an arena ring, if the run has one ({ x, y, r } in world px): 16 points on its circle
  local A = S.arena
  if type(A) == "table" and A.r then
    for j = 1, 16 do
      local a = j * math.pi / 8
      dot((A.x + math.cos(a) * A.r - px) * k, (A.y + math.sin(a) * A.r - py) * k, "arena")
    end
  end
  if boss then dot((boss.x - px) * k, (boss.y - py) * k, "boss") end
  for i = nDots + 1, #dots do if dots[i]:IsShown() then dots[i]:Hide() end end
  Radar.nDots = nDots
  -- the screen rectangle
  if w and h then
    local hw, hh = math.min(RIM, w / 2 * k), math.min(RIM, h / 2 * k)
    if hw ~= Radar.hw or hh ~= Radar.hh then
      Radar.hw, Radar.hh = hw, hh
      local t, b, l, r = view[1], view[2], view[3], view[4]
      t:SetSize(hw * 2, 1); t:SetPoint("CENTER", root, "CENTER", 0, hh)
      b:SetSize(hw * 2, 1); b:SetPoint("CENTER", root, "CENTER", 0, -hh)
      l:SetSize(1, hh * 2); l:SetPoint("CENTER", root, "CENTER", -hw, 0)
      r:SetSize(1, hh * 2); r:SetPoint("CENTER", root, "CENTER", hw, 0)
    end
  end
end
