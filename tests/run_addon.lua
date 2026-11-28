-- Minimal WoW client mock: loads the whole addon in TOC order, opens the window, plays a run
-- with simulated key presses and checks for Lua errors. Usage: lua5.1 tests/run_addon.lua [seconds]
local ROOT = (arg[0]:match("^(.*)/tests/") or ".") .. "/AzerothSurvivors/"
local SECONDS = tonumber(arg[1]) or 120

local calls = {}
local Widget = {}
local function widget(kind, parent)
  local w = { _kind = kind, _parent = parent, _shown = kind ~= "Frame" or true, _scripts = {}, _w = 0, _h = 0, _children = {} }
  if parent then parent._children[#parent._children + 1] = w end
  return setmetatable(w, Widget)
end
Widget.__index = function(self, k)
  local m = rawget(Widget, k)
  if m then return m end
  if type(k) == "string" and k:match("^[A-Z]") then
    calls[k] = (calls[k] or 0) + 1
    return function() end -- unknown widget API: accept silently (counted)
  end
  return nil
end
function Widget:SetScript(n, f) self._scripts[n] = f end
function Widget:GetScript(n) return self._scripts[n] end
function Widget:HookScript(n, f) self._scripts[n] = f end
function Widget:Show() local was = self._shown; self._shown = true; if not was and self._scripts.OnShow then self._scripts.OnShow(self) end end
function Widget:Hide() local was = self._shown; self._shown = false; if was and self._scripts.OnHide then self._scripts.OnHide(self) end end
function Widget:IsShown() return self._shown end
function Widget:IsVisible() return self._shown end
function Widget:SetShown(v) if v then self:Show() else self:Hide() end end
function Widget:SetSize(w, h) self._w, self._h = w, h end
function Widget:SetWidth(w) self._w = w end
function Widget:SetHeight(h) self._h = h end
function Widget:GetSize() return self._w, self._h end
function Widget:GetWidth() return self._w end
function Widget:GetHeight() return self._h end
function Widget:GetFrameLevel() return 1 end
function Widget:SetChecked(v) self._checked = v end
function Widget:GetChecked() return self._checked end
function Widget:GetStringHeight() return 14 end
function Widget:Click() local f = self._scripts.OnClick; if f then f(self) end end
function Widget:SetPoint(point, a, b, c, d)
  calls.SetPoint = (calls.SetPoint or 0) + 1
  assert(type(point) == "string", "SetPoint point")
  local rel, relPoint, x, y = self._parent, point, 0, 0 -- the last point, for the layout check
  if type(a) == "number" then x, y = a, b
  elseif type(a) == "table" then rel = a; if type(b) == "string" then relPoint, x, y = b, c, d else x, y = b, c end
  elseif type(a) == "string" then x, y = c, d; relPoint = b or point end
  self._pt = { point, rel, relPoint, x or 0, y or 0 }
end
function Widget:CreateTexture() return widget("Texture", self) end
function Widget:CreateFontString() return widget("FontString", self) end
function Widget:CreateLine() return widget("Line", self) end
function Widget:GetHighlightTexture() return widget("Texture", self) end
function Widget:SetText(t) assert(t ~= nil, "SetText(nil)"); self._text = t end
function Widget:GetText() return self._text end
function Widget:SetFont(path, size) assert(path and size, "SetFont args"); self._fsize = size end
function Widget:SetTexture(path)
  self._tex = path
  if _G.__missingArt and type(path) == "string" and _G.__missingArt[path:match("([^\\]+)$") or ""] then return false end
  return not _G.__noArt
end
function Widget:SetVertexColor(r, g, b) self._vc = { r, g, b } end
function Widget:SetTexCoord(...) self._tc = { ... } end
function Widget:SetPropagateKeyboardInput(v) assert(not _G.__inCombat, "SetPropagateKeyboardInput in combat"); self._prop = v end

_G.UIParent = widget("Frame"); UIParent._w, UIParent._h = 1920, 1080
function CreateFrame(kind, name, parent)
  local f = widget(kind, parent)
  if name then _G[name] = f end
  return f
end
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
local down = {}
-- clock, taxi and flight-master mocks (Flight.lua)
local clock = 1000
function GetTime() return clock end
function time() return 1700000000 + math.floor(clock) end
_G.__onTaxi = false
function UnitOnTaxi() return _G.__onTaxi end
function IsInInstance() return false end
local hooks_ = {}
function hooksecurefunc(name, f) hooks_[name] = f end
local TAXI = { { "Stormwind, Elwynn", "CURRENT", 0.50, 0.60 }, { "Ironforge, Dun Morogh", "REACHABLE", 0.55, 0.30 } }
function NumTaxiNodes() return #TAXI end
function TaxiNodeName(i) return TAXI[i][1] end
function TaxiNodeGetType(i) return TAXI[i][2] end
function TaxiNodePosition(i) return TAXI[i][3], TAXI[i][4] end
function GetTaxiMapID() return 1415 end
-- maps: a subzone with no keyword under Tirisfal Glades (parent walk), an unknown cave, an isle on a continent
local MAPS = {
  [9001] = { mapID = 9001, name = "Scarlet Watch Post", mapType = 5, parentMapID = 9002 },
  [9002] = { mapID = 9002, name = "Tirisfal Glades", mapType = 3, parentMapID = 1415 },
  [1415] = { mapID = 1415, name = "Eastern Kingdoms", mapType = 2, parentMapID = 947 },
  [947]  = { mapID = 947, name = "Azeroth", mapType = 1, parentMapID = 0 },
  [9100] = { mapID = 9100, name = "Nowhere Cave", mapType = 4, parentMapID = 0 },
  [9200] = { mapID = 9200, name = "Some Isle", mapType = 3, parentMapID = 1415 },
}
_G.__mapID = 9001
C_Map = {
  GetMapWorldSize = function() return 30000, 20000 end,
  GetBestMapForUnit = function(unit) assert(unit == "player"); return _G.__mapID end,
  GetMapInfo = function(id) return MAPS[id] end,
}
function TakeTaxiNode(i) if hooks_.TakeTaxiNode then hooks_.TakeTaxiNode(i) end end
RaidWarningFrame = {}
ChatTypeInfo = { RAID_WARNING = {}, SYSTEM = {} }
local raidMsgs = {}
function RaidNotice_AddMessage(_, msg) raidMsgs[#raidMsgs + 1] = msg end
BackdropTemplateMixin = {}
function IsKeyDown(k) return down[k] or false end
function GetCurrentKeyBoardFocus() return nil end
function InCombatLockdown() return _G.__inCombat or false end
local profT = 0
function debugprofilestop() return os.clock() * 1000 end
-- sound: SOUNDKIT names verified against wow-ui-source (Forever 1.60.1 SoundKitConstants.lua)
SOUNDKIT = { UI_GARRISON_COMMAND_TABLE_FOLLOWER_LEVEL_UP = 46893, UI_GARRISON_COMMAND_TABLE_CHEST_UNLOCK_GOLD_SUCCESS = 44332,
  UI_70_ARTIFACT_FORGE_TRAIT_GOLD_TRAIT = 54125, LOOT_WINDOW_COIN_SOUND = 120, IG_CREATURE_AGGRO_SELECT = 873, RAID_WARNING = 8959,
  UI_GARRISON_MISSION_COMPLETE_MISSION_FAIL_STINGER = 43503, LFG_REWARDS = 17316, UI_EPICLOOT_TOAST = 31578,
  UI_GARRISON_ARCHITECT_TABLE_UPGRADE = 44302, IG_MAINMENU_OPTION_CHECKBOX_ON = 856,
  UI_BONUS_LOOT_ROLL_START = 31579, TRADING_POST_UI_COLLECTING_COINS = 218228, UI_GARRISON_TOAST_INVASION_ALERT = 44292,
  UI_73_ARTIFACT_OVERLOADED_ORB_IMPACT_MEDIUM = 97597, UI_ADVENTURES_HEAL_FOLLOWER = 169288, UI_POWER_AURA_GENERIC = 23287,
  PUT_DOWN_SMALL_CHAIN = 1212, UI_73_ARTIFACT_OVERLOADED_ORB_IMPACT_LOW = 97598, UI_LEGENDARY_LOOT_TOAST = 63971,
  UI_72_ARTIFACT_FORGE_ACTIVATE_FINAL_TIER = 83681, UI_RUNECARVING_SELECT_LEGENDARY_POWER = 166310 }
local played = {}
function PlaySound(id) assert(type(id) == "number", "PlaySound needs a SoundKit id"); played[id] = (played[id] or 0) + 1; return true end
-- music (0.7): PlayMusic takes a FileDataID since 8.2 (paths dropped); the calls are recorded in order
local music = {}
function PlayMusic(id) assert(type(id) == "number", "PlayMusic needs a FileDataID"); music[#music + 1] = id; return true end
function StopMusic() music[#music + 1] = "stop" end
-- guild / addon messages
_G.__inGuild = false
function IsInGuild() return _G.__inGuild end
function UnitName(u) return u == "player" and "Tester" or nil end
function Ambiguate(name, ctx) assert(ctx, "Ambiguate context"); local n, realm = name:match("^([^-]+)-(.+)$"); if n and realm == "HomeRealm" then return n end return name end
local prefixes, sent = {}, {}
C_ChatInfo = {
  RegisterAddonMessagePrefix = function(prefix) assert(type(prefix) == "string" and #prefix <= 16); prefixes[prefix] = true; return true end,
  SendAddonMessage = function(prefix, msg, chatType, target)
    assert(prefixes[prefix], "prefix not registered: " .. tostring(prefix))
    assert(type(msg) == "string" and #msg <= 255, "bad addon message")
    sent[#sent + 1] = { prefix = prefix, msg = msg, chatType = chatType }
    return 0
  end,
}
-- achievement toast atlases (absent under NOART to exercise the fallback)
if not os.getenv("NOART") then
  C_Texture = { GetAtlasInfo = function(a) if a == "ui-achievement-alert-background" or a == "ui-achievement-iconframe" then return { width = 300, height = 88 } end end }
end
function SetPortraitTexture() end
function print(...) io.write(table.concat({ ... }, " "), "\n") end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
SlashCmdList = {}

local ns = {}
for line in io.lines(ROOT .. "AzerothSurvivors.toc") do
  if line:match("%.lua$") then
    assert(loadfile(ROOT .. line:gsub("\\", "/")))("AzerothSurvivors", ns)
  end
end

-- events
local evFrames = {}
local realCreate = CreateFrame
local function fire(ev, ...)
  for k, v in pairs(_G) do end
end
-- the event frame is the only frame with an OnEvent script; find it via the registry trick
local function allFrames() return nil end

local errors = 0
local function try(f, ...)
  local args, n = { ... }, select("#", ...)
  local ok, err = xpcall(function() return f(unpack(args, 1, n)) end, debug.traceback) -- 5.1 xpcall drops args
  if not ok then errors = errors + 1; print("ERROR: " .. err) end
  return ok
end

-- find event frame: scan upvalue-free approach - recreate by firing through the frame stored by Main.lua
-- Main.lua creates its event frame first via CreateFrame("Frame"); capture it by wrapping before load would be
-- cleaner, so reload with a capturing CreateFrame.
ns = {}
local created = {}
CreateFrame = function(kind, name, parent)
  local f = realCreate(kind, name, parent)
  created[#created + 1] = f
  return f
end
for line in io.lines(ROOT .. "AzerothSurvivors.toc") do
  if line:match("%.lua$") then
    assert(loadfile(ROOT .. line:gsub("\\", "/")))("AzerothSurvivors", ns)
  end
end
local function fireAll(ev, ...)
  for _, f in ipairs(created) do
    local h = f._scripts.OnEvent
    if h then try(h, f, ev, ...) end
  end
end

fireAll("ADDON_LOADED", "AzerothSurvivors")
assert(ns.db, "db not set")
local frame = _G.AzerothSurvivorsFrame
assert(frame, "no main frame")
frame._w, frame._h = 1200, 760

-- Title screen layout (1000x700): resolve each direct child's rectangle from its last SetPoint (vertical and
-- horizontal) with estimated text sizes, and check nothing overlaps or leaves the window.
-- Also used for the shop (two columns: rows inside the panel, a row's parts inside the row, nothing overlapping).
local checkTitleLayout, checkShopLayout
do
  local UI = ns.UI
  local t = UI.panels.title
  local W, H = 1000, 700
  local function textSize(r)
    local s = (r._text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local size, lines, longest = r._fsize or 12, 0, 0
    for line in (s .. "\n"):gmatch("(.-)\n") do
      local w = #line * size * 0.52
      local n = (r._w > 0 and w > r._w) and math.ceil(w / r._w) or 1
      lines = lines + n
      longest = math.max(longest, r._w > 0 and math.min(w, r._w) or w)
    end
    return (r._w > 0 and r._w or longest), lines * size * 1.2
  end
  local FX = { LEFT = 0, CENTER = 0.5, RIGHT = 1 }
  local function frac(p)
    local fx = p:match("LEFT") and 0 or (p:match("RIGHT") and 1 or 0.5)
    local fy = p:match("TOP") and 1 or (p:match("BOTTOM") and 0 or 0.5)
    return fx, fy
  end
  local rect
  rect = function(r)
    if r == t or r == nil then return 0, 0, W, H end
    local w, h = r._w, r._h
    if r._kind == "FontString" then w, h = textSize(r) end
    local pt = r._pt
    assert(pt, "layout: region without a point")
    local rx, ry, rw, rh = rect(pt[2] ~= t._parent and pt[2] or t)
    local ax, ay = frac(pt[3])
    local px, py = frac(pt[1])
    local x = rx + rw * ax + pt[4] - w * px
    local y = ry + rh * ay + pt[5] - h * py
    return x, y, w, h
  end
  local function overlap(a, b)
    return a.x < b.x + b.w - 1 and b.x < a.x + a.w - 1 and a.y < b.y + b.h - 1 and b.y < a.y + a.h - 1
  end
  local function inside(a, b) return a.x >= b.x - 0.5 and a.y >= b.y - 0.5 and a.x + a.w <= b.x + b.w + 0.5 and a.y + a.h <= b.y + b.h + 0.5 end
  local function box(r) local x, y, w, h = rect(r); return { r = r, x = x, y = y, w = w, h = h, name = r._text or r._kind } end
  checkShopLayout = function(label)
    local sp = UI.subs.shop
    local pb = box(sp)
    assert(inside(pb, { x = 0, y = 0, w = W, h = H }), "shop panel leaves the window")
    local rows = {}
    for _, r in ipairs(sp.rows) do
      local rb = box(r)
      assert(inside(rb, pb) and rb.y + rb.h <= pb.y + pb.h - 40, "shop row " .. r.id .. " leaves the panel or reaches the Back button")
      for _, o in ipairs(rows) do assert(not overlap(rb, o), "shop rows overlap: " .. r.id .. " and " .. o.r.id) end
      rows[#rows + 1] = rb
      local parts = { box(r.icon), box(r.name), box(r.desc), box(r.buy) }
      for i = 1, #parts do
        assert(inside(parts[i], rb), string.format("shop %s: %s leaves its row (%.0f,%.0f %.0fx%.0f in %.0f,%.0f %.0fx%.0f)", r.id,
          tostring(parts[i].name):sub(1, 30), parts[i].x, parts[i].y, parts[i].w, parts[i].h, rb.x, rb.y, rb.w, rb.h))
        for j = i + 1, #parts do
          assert(not overlap(parts[i], parts[j]), "shop " .. r.id .. ": " .. tostring(parts[i].name):sub(1, 30) .. " overlaps " .. tostring(parts[j].name):sub(1, 30))
        end
      end
    end
    print(string.format("shop layout ok (%s): %d items in two columns inside the panel, no overlaps", label, #rows))
  end
  checkTitleLayout = function(label)
  local skip = {}
  for _, s in pairs(UI.subs) do skip[s] = true end
  local boxes = {}
  for _, r in ipairs(t._children) do
    if r._pt and r._shown and not skip[r] and r._pt[2] ~= nil and (r._kind ~= "FontString" or (r._text or r == t.champion or r == t.info)) then
      if r == t.champion and not r._text then r._text = "Champion of Azeroth" end
      if r == t.info and not r._text then r._text = "|cffffd10099999 gold|r banked     Curses: Horde, Brutal, Haste, Frail" end
      local x, y, w, h = rect(r)
      boxes[#boxes + 1] = { r = r, x = x, y = y, w = w, h = h, name = r._text or r._kind }
      assert(x >= 0 and y >= 0 and x + w <= W + 0.5 and y + h <= H + 0.5,
        string.format("title layout: %s leaves the window (%.0f,%.0f %.0fx%.0f)", tostring(r._text or r._kind):sub(1, 30), x, y, w, h))
    end
  end
  for i = 1, #boxes do
    for j = i + 1, #boxes do
      local a, b = boxes[i], boxes[j]
      local ov = a.x < b.x + b.w - 1 and b.x < a.x + a.w - 1 and a.y < b.y + b.h - 1 and b.y < a.y + a.h - 1
      assert(not ov, string.format("title layout overlap: %s (%.0f,%.0f %.0fx%.0f) and %s (%.0f,%.0f %.0fx%.0f)",
        tostring(a.name):sub(1, 30), a.x, a.y, a.w, a.h, tostring(b.name):sub(1, 30), b.x, b.y, b.w, b.h))
    end
  end
  print(string.format("title layout ok%s: %d regions inside 1000x700, no overlaps", label and (" (" .. label .. ")") or "", #boxes))
    return #boxes
  end
  checkTitleLayout()
end
do
  local UI, C = ns.UI, ns.Content
  local t = UI.panels.title
  t.cont:Show(); t.cont:SetText("Continue saved Death Knight run (09:59, level 63)   F9")
  assert(not ns.db.unlockedDK and #C.VisibleClasses(ns.db) == 6, "the hidden class starts hidden")
  assert(not t.cards.deathknight._shown, "hidden class card shown before the unlock")
  local n6 = checkTitleLayout("6 classes")
  ns.db.unlockedDK = true
  UI.LayoutClasses(C.VisibleClasses(ns.db))
  assert(t.cards.deathknight._shown and t.cards.deathknight.key._text == 7, "7th card with key 7 after the unlock")
  local n7 = checkTitleLayout("7 classes, centred third row")
  assert(n7 == n6 + 1, "one more card")
  ns.db.unlockedDK = false
  UI.LayoutClasses(C.VisibleClasses(ns.db))
  assert(not t.cards.deathknight._shown, "relayout hides the card again")
end

local function key(k, isDown)
  down[k] = isDown or nil
  local h = frame._scripts[isDown and "OnKeyDown" or "OnKeyUp"]
  try(h, frame, k)
end
local function tick(dt)
  clock = clock + dt
  for _, f in ipairs(created) do
    local h = f._scripts.OnUpdate
    if h and f._shown then try(h, f, dt) end
  end
end

try(SlashCmdList.AZEROTHSURVIVORS, "")
assert(frame._shown, "window did not open")
key("SPACE", true)
assert(frame._prop == false, "SPACE should be consumed")
key("J", true)
assert(frame._prop == true, "J should propagate")
ns.db.debug = true
do -- movement keys steer the hero and are consumed only during play
  local S = ns.State()
  local x0 = S.p.x
  key("D", true); assert(frame._prop == false, "D should be consumed in play")
  for _ = 1, 30 do tick(1 / 60) end
  key("D", false)
  assert(S.p.x > x0 + 50, "hero did not move right: " .. S.p.x - x0)
end
_G.__noArt = os.getenv("NOART") and true or nil

local dt, t, levelups = 1 / 60, 0, 0
local dirs = { "W", "D", "S", "A" }
local held
while t < SECONDS and errors == 0 do
  local want = dirs[math.floor(t / 3) % 4 + 1]
  if want ~= held then
    if held then key(held, false) end
    key(want, true)
    held = want
  end
  tick(dt)
  t = t + dt
  -- level-up panel open? press 1-3
  local S = nil
  for i = 1, 3 do end
  if math.floor(t * 60) % 30 == 0 then key(tostring(math.random(3)), true) end
end
-- pause / resume / combat / quit paths
local S, m = ns.State()
if m == "play" or m == "levelup" then
  if m == "levelup" then key("1", true) end
  key("ESCAPE", true); tick(dt); assert(select(2, ns.State()) == "pause", "ESC should pause")
  key("W", true); assert(frame._prop == true, "W should walk the character while paused")
  key("ESCAPE", true); tick(dt); assert(select(2, ns.State()) == "play", "ESC should resume")
end
fireAll("PLAYER_REGEN_DISABLED"); _G.__inCombat = true
tick(dt); key("W", true) -- ignored while in combat
_G.__inCombat = false; fireAll("PLAYER_REGEN_ENABLED")
key("Q", true); tick(dt)
key("SPACE", true); for _ = 1, 120 do tick(dt) end
-- every class: game over -> C -> class key, then play a while with level-ups
for i, cls in ipairs(ns.Content.VisibleClasses(ns.db)) do
  local S0, m0 = ns.State()
  if m0 == "levelup" then key("1", true) end
  if m0 == "chest" then key("SPACE", true); key("SPACE", true); key("SPACE", true) end
  if select(2, ns.State()) == "levelup" then key("1", true) end
  if m0 ~= "over" then key("ESCAPE", true); tick(dt); key("Q", true); tick(dt) end
  assert(select(2, ns.State()) == "over", "expected game over before class switch, got " .. tostring(select(2, ns.State())))
  key("C", true)
  assert(select(2, ns.State()) == "title", "C should open class select")
  key(tostring(i), true)
  local S1 = ns.State()
  assert(S1.class == cls, "class " .. cls .. " not started: " .. tostring(S1.class))
  local held2
  for f = 1, 60 * 90 do
    local want = dirs[math.floor(f / 150) % 4 + 1]
    if want ~= held2 then if held2 then key(held2, false) end; key(want, true); held2 = want end
    tick(dt)
    if select(2, ns.State()) == "levelup" then key(tostring(math.random(3)), true) end
    if select(2, ns.State()) == "chest" then key("SPACE", true); key("SPACE", true) end
    if select(2, ns.State()) == "over" then break end
  end
  if held2 then key(held2, false) end
  local S2 = ns.State()
  local ws = {}
  for _, w in ipairs(S2.wlist) do ws[#ws + 1] = w.id .. w.level end
  print(string.format("%s: t=%.0f level=%d kills=%d state=%s  %s", cls, S2.t, S2.p.level, S2.kills, S2.state, table.concat(ws, " ")))
end
-- zone themes from the mocked map
do
  local S = ns.State()
  assert(S.zone == "tirisfal" and ns.Render.zone == "tirisfal", "zone theme from the map's parent: " .. tostring(S.zone))
  _G.__mapID = 9100; assert(ns.DetectZone() == nil, "unknown zone should have no theme")
  _G.__mapID = 9200; assert(ns.DetectZone() == "elwynn", "continent fallback")
  _G.__mapID = 1452; assert(ns.DetectZone() == "snow", "exact uiMapID (Winterspring)")
  _G.__mapID = nil; assert(ns.DetectZone() == nil, "no map")
  _G.__mapID = 9001
  print("zones ok: parent walk -> tirisfal, unknown -> none, continent -> elwynn, map id -> snow")
end

-- content: pets, enemy AI, enemy projectiles, splits, map events and pickups, straight on the sim
do
  local Sim, C = ns.Sim, ns.Content
  local function fresh(cls, weapon)
    local S = Sim.New({ class = cls, viewR = 600, weapon = weapon, cap = 0 })
    return S
  end
  local function hold(e) e.root = 1e9 end
  -- pets: the imp shoots, the wolf bites
  for _, pw in ipairs({ { "warlock", "imp" }, { "hunter", "wolf" } }) do
    local S = fresh(pw[1], pw[2])
    local e = Sim.SpawnEnemy(S, "brute", 150, 0, true); hold(e)
    local hp0 = e.hp
    for _ = 1, 240 do Sim.Step(S, 1 / 60, 0, 0) end
    local w = S.weapons[pw[2]]
    assert(w.pets and #w.pets == 1, pw[2] .. ": no pet")
    assert(e.hp < hp0 or e.dead, pw[2] .. ": the pet dealt no damage")
    print(string.format("%s ok: pet at %.0f,%.0f, brute %d -> %d hp", pw[2], w.pets[1].x, w.pets[1].y, hp0, math.max(0, e.hp)))
  end
  -- caster: keeps its distance, its bolt hits the player through the normal hit path (armor, iframes)
  do
    local S = fresh("mage"); S.wlist = {}; S.weapons = {}
    local e = Sim.SpawnEnemy(S, "caster", 400, 0, true)
    local hp0, t = S.p.hp, 0
    while S.p.hp >= hp0 and t < 10 do Sim.Step(S, 1 / 60, 0, 0); t = t + 1 / 60 end
    assert(S.p.hp < hp0 and S.lastHit and S.lastHit.kind == "enemybolt", "enemy bolt did not hit the player")
    assert(S.p.iframes > 0, "a bolt hit gives iframes")
    local dx = e.x - S.p.x
    assert(dx > 120 and dx < 300, "caster should keep about 220 px away, at " .. dx)
    print(string.format("caster ok: bolt hit for %.1f at %.1fs, caster keeps %.0f px", hp0 - S.p.hp, t, dx))
  end
  -- charger: telegraphs (stands, line), then dashes
  do
    local S = fresh("mage"); S.wlist = {}; S.weapons = {}; S.invuln = true
    local tele = 0
    S.hooks.fx = function(_, kind) if kind == "telegraph" then tele = tele + 1 end end
    local e = Sim.SpawnEnemy(S, "charger", 250, 0, true)
    local seen, maxSp, lx = {}, 0, e.x
    for _ = 1, 60 * 6 do
      Sim.Step(S, 1 / 60, 0, 0)
      seen[e.aiS] = true
      maxSp = math.max(maxSp, math.abs(e.x - lx) * 60)
      if e.x < -50 then e.x = 250 end
      lx = e.x
    end
    assert(tele > 0 and seen[2] and seen[3], "charger never telegraphed and dashed")
    assert(maxSp > 250, "dash too slow: " .. maxSp)
    print(string.format("charger ok: %d telegraphs, dash speed %.0f", tele, maxSp))
  end
  -- ooze splits into two oozelets
  do
    local S = fresh("mage"); S.wlist = {}; S.weapons = {}
    local e = Sim.SpawnEnemy(S, "ooze", 300, 0, true)
    Sim.Damage(S, e, 1e6)
    Sim.Step(S, 1 / 60, 0, 0)
    local n = 0
    for i = 1, S.nE do if S.enemies[i].kind == "oozelet" then n = n + 1 end end
    assert(n == 2, "ooze should split into 2 oozelets, got " .. n)
    print("ooze ok: split into " .. n)
  end
  -- brazier drops a pickup; magnet, chicken, bomb, coin work
  do
    local S = fresh("mage"); S.wlist = {}; S.weapons = {}
    local b = Sim.SpawnEnemy(S, "brazier", 200, 0, true)
    Sim.Damage(S, b, 1e6)
    Sim.Step(S, 1 / 60, 0, 0)
    local kind
    for i = 1, S.nI do local it = S.items[i]; if C.PICKUPS[it.kind] and it.kind ~= "coin" then kind = it.kind end end
    assert(kind, "brazier dropped no pickup")
    S.items, S.nI = {}, 0
    -- chicken
    S.p.hp = 10
    Sim.DropItem(S, "chicken", S.p.x, S.p.y)
    Sim.Step(S, 1 / 60, 0, 0)
    assert(math.abs(S.p.hp - (10 + S.p.maxhp * 0.3)) < 1, "chicken should heal 30%: " .. S.p.hp)
    -- magnet: a far crystal flies in
    local g = { x = S.p.x + 400, y = S.p.y, xp = 3, pull = false, dead = false }
    S.nG = S.nG + 1; S.gems[S.nG] = g
    Sim.DropItem(S, "magnet", S.p.x, S.p.y)
    Sim.Step(S, 1 / 60, 0, 0)
    assert(g.pull, "magnet should pull every crystal")
    local xp0, lv0 = S.p.xp, S.p.level
    for _ = 1, 90 do Sim.Step(S, 1 / 60, 0, 0) end
    assert(S.p.xp > xp0 or S.p.level > lv0 or S.state == "levelup", "pulled crystal not collected")
    S.state = "play"; S.pendingLevels = 0
    -- bomb: everything on screen takes damage
    local e1, e2 = Sim.SpawnEnemy(S, "brute", S.p.x + 300, S.p.y, true), Sim.SpawnEnemy(S, "elite", S.p.x - 250, S.p.y + 100, true)
    hold(e1); hold(e2)
    local h1, h2 = e1.hp, e2.hp
    Sim.Step(S, 1 / 60, 0, 0)
    Sim.DropItem(S, "bomb", S.p.x, S.p.y)
    Sim.Step(S, 1 / 60, 0, 0)
    assert((e1.dead or e1.hp < h1) and e2.hp < h2, "bomb should damage everything on screen")
    -- coin
    local g0 = S.gold
    Sim.DropItem(S, "coin", S.p.x, S.p.y, 7)
    Sim.Step(S, 1 / 60, 0, 0)
    assert(S.gold == g0 + 7, "coin value not counted")
    print("pickups ok: brazier dropped " .. kind .. ", chicken, magnet, bomb, coin")
  end
  -- gold goblin flees, spills coins when killed, escapes after its life otherwise
  do
    local S = fresh("mage"); S.wlist = {}; S.weapons = {}
    local gob = Sim.SpawnEnemy(S, "goblin", 150, 0, true)
    for _ = 1, 30 do Sim.Step(S, 1 / 60, 0, 0) end
    assert(gob.x > 150, "goblin should flee")
    Sim.Damage(S, gob, 1e6)
    Sim.Step(S, 1 / 60, 0, 0)
    local coins = 0
    for i = 1, S.nI do if S.items[i].kind == "coin" and S.items[i].value then coins = coins + 1 end end
    assert(coins == C.ENEMIES.goblin.coins, "goblin coins: " .. coins)
    local gob2 = Sim.SpawnEnemy(S, "goblin", 150, 0, true)
    for _ = 1, 60 * 16 do Sim.Step(S, 1 / 60, 0, 0) end
    local alive = false
    for i = 1, S.nE do if S.enemies[i] == gob2 and not gob2.dead then alive = true end end
    assert(not alive and S.kills == 1, "goblin should vanish after its life without a kill")
    print("goblin ok: fled, " .. coins .. " coins, escaped later")
  end
  -- corruption spreads on death
  do
    local S = fresh("warlock", "corruption")
    local a = Sim.SpawnEnemy(S, "brute", 100, 0, true); hold(a)
    local b = Sim.SpawnEnemy(S, "brute", 140, 0, true); hold(b)
    for _ = 1, 60 do Sim.Step(S, 1 / 60, 0, 0) end
    local victim = a.corr and a or b
    local other = victim == a and b or a
    other.corr = nil; other.dot, other.dotT = 0, 0
    assert(victim.corr, "corruption applied to nobody")
    Sim.Damage(S, victim, 1e6)
    Sim.Step(S, 1 / 60, 0, 0)
    assert(other.corr and other.dotT > 0, "corruption should spread on death")
    print("corruption ok: spread on death")
  end
  -- every new weapon and evolved form runs together, with all new enemies around (invulnerable)
  do
    local S = Sim.New({ class = "mage", viewR = 600, invuln = true })
    for _, cls in ipairs({ "mage", "warlock", "hunter" }) do
      for _, id in ipairs(C.CLASSES[cls].kit) do
        if not S.weapons[id] then Sim.AddWeapon(S, id) end
        if C.WEAPONS[id .. "_evo"] then Sim.AddWeapon(S, id .. "_evo") end
      end
    end
    for _, k in ipairs({ "caster", "charger", "ooze", "goblin", "brazier", "skeleton" }) do
      for j = 1, 3 do Sim.SpawnEnemy(S, k, math.cos(j) * 250, math.sin(j) * 250, true) end
    end
    for f = 1, 60 * 40 do
      if S.state == "levelup" then Sim.Choose(S, 1) end
      Sim.Step(S, 1 / 60, math.cos(f / 90), math.sin(f / 90))
    end
    assert(S.kills > 50, "all-weapons run killed too little: " .. S.kills)
    print(string.format("all new weapons ok: %d weapons, t=%.0f kills=%d zones=%d traps=%d bolts=%d", #S.wlist, S.t, S.kills, S.nZ, S.nTr, S.nEB))
  end
end

-- the same through the addon: draw every new class kit, enemy and pickup (render paths)
for ci, cls in ipairs({ "mage", "warlock", "hunter" }) do
  local _, m0 = ns.State()
  if m0 == "levelup" then key("1", true) end
  if select(2, ns.State()) ~= "over" then key("ESCAPE", true); tick(dt); key("Q", true); tick(dt) end
  key("C", true); key(tostring(3 + ci), true)
  local S = ns.State()
  assert(S.class == cls, cls .. " run")
  S.invuln = true
  for _, id in ipairs(ns.Content.CLASSES[cls].kit) do if not S.weapons[id] then ns.Sim.AddWeapon(S, id) end end
  for _, k in ipairs({ "caster", "charger", "ooze", "goblin", "brazier", "skeleton" }) do
    for j = 1, 2 do ns.Sim.SpawnEnemy(S, k, S.p.x + math.cos(j * 2 + ci) * 200, S.p.y + math.sin(j * 2 + ci) * 200, true) end
  end
  for _, it in ipairs({ "magnet", "chicken", "bomb", "coin" }) do ns.Sim.DropItem(S, it, S.p.x + 60, S.p.y + 20, 3) end
  for _ = 1, 60 * 10 do
    tick(dt)
    if select(2, ns.State()) == "levelup" then key("1", true) end
  end
  S.invuln = false
  print(string.format("render ok: %s with its whole kit, t=%.0f kills=%d", cls, S.t, S.kills))
end

-- quick save / load
do
  key("ESCAPE", true) -- close whatever screen
  try(SlashCmdList.AZEROTHSURVIVORS, "")
  if not frame._shown then try(SlashCmdList.AZEROTHSURVIVORS, "") end
  local _, m0 = ns.State()
  if m0 == "over" or m0 == "title" then key("SPACE", true) elseif m0 == "pause" then key("P", true) end
  for _ = 1, 600 do tick(dt); if select(2, ns.State()) == "levelup" then key("1", true) end; if select(2, ns.State()) == "chest" then key("SPACE", true); key("SPACE", true) end end
  if select(2, ns.State()) == "over" then key("SPACE", true); for _ = 1, 120 do tick(dt) end end
  if select(2, ns.State()) == "levelup" then key("1", true) end
  local S1 = ns.State()
  key("F6", true)
  assert(ns.db.save and math.abs(ns.db.save.t - S1.t) < 0.01, "F6 did not save")
  local savedT, savedLevel = S1.t, S1.p.level
  for _ = 1, 300 do tick(dt); if select(2, ns.State()) == "levelup" then key("1", true) end; if select(2, ns.State()) == "chest" then key("SPACE", true); key("SPACE", true) end end
  if select(2, ns.State()) == "over" then key("SPACE", true) end
  key("F9", true)
  local S2, m2 = ns.State()
  assert(S2 ~= S1 and math.abs(S2.t - savedT) < 0.01 and S2.p.level == savedLevel, "F9 did not load")
  assert(m2 == "pause" or m2 == "levelup", "loaded run should wait paused, got " .. m2)
  if m2 == "levelup" then key("1", true) else key("P", true) end
  assert(select(2, ns.State()) == "play", "P should resume")
  key("P", true); assert(select(2, ns.State()) == "pause", "P should pause")
  key("P", true)
  print(string.format("save/load ok: saved at t=%.1f level %d", savedT, savedLevel))
  -- a run that ends takes its quick save with it; a save of another run stays
  local function quit()
    if select(2, ns.State()) == "levelup" then key("1", true) end
    if select(2, ns.State()) == "play" then key("P", true) end
    assert(select(2, ns.State()) == "pause", "should be paused to quit")
    key("Q", true)
    assert(select(2, ns.State()) == "over", "Q should end the run")
  end
  key("F6", true)
  assert(ns.db.save and ns.db.save.runId == ns.State().runId, "save should carry the run id")
  quit()
  assert(ns.db.save == nil, "the ended run's save should be removed")
  key("SPACE", true)
  for _ = 1, 60 do tick(dt) end
  key("F6", true)
  ns.db.save.runId = "another-run"
  quit()
  assert(ns.db.save and ns.db.save.runId == "another-run", "another run's save should stay")
  ns.db.save.runId = nil -- an old save without an id goes with the next run that ends
  key("SPACE", true)
  quit()
  assert(ns.db.save == nil, "an old save without id should be removed when a run ends")
  key("SPACE", true)
  print("save cleanup ok: death/quit removes the run's save, other run's save stays")
end

-- flight: pick a destination, board, get the card, play, landing guard, land, learned time
do
  if frame._shown then key("ESCAPE", true); key("ESCAPE", true) end
  if frame._shown then try(SlashCmdList.AZEROTHSURVIVORS, "") end
  assert(not frame._shown, "window should be closed before the flight")
  TakeTaxiNode(2)
  _G.__onTaxi = true
  fireAll("PLAYER_CONTROL_LOST")
  for _ = 1, 120 do tick(dt) end
  local F = ns.Flight
  local left, src = F.SecondsLeft()
  assert(left and src == "estimate", "flight time should be estimated, got " .. tostring(left))
  local card = _G.AzerothSurvivorsFlightOffer
  assert(card and card._shown and card.mode == "ask", "card should ask")
  card.Ask.Play:Click()
  assert(frame._shown, "Play should open the game")
  for _ = 1, 60 do tick(dt) end
  local _, mF = ns.State()
  if mF == "title" or mF == "over" then key("2", true) ; if select(2, ns.State()) ~= "play" then key("SPACE", true) end end
  -- an estimate runs out but the flight goes on (UC -> Tarren Mill: estimate a minute short): stays open
  local guard = 0
  while (F.SecondsLeft() or 0) > -60 and guard < 60 * 900 do
    tick(dt); guard = guard + 1
    if select(2, ns.State()) == "levelup" then key("1", true) end
  end
  assert(frame._shown, "an estimate must not close the game before the real landing")
  assert(#raidMsgs == 0, "no landing banner on an estimate")
  ns.db.save = nil
  _G.__onTaxi = false
  fireAll("PLAYER_CONTROL_GAINED")
  for _ = 1, 60 do tick(dt) end
  local fl = F.State()
  assert(not fl, "flight should be over")
  assert(not frame._shown and ns.db.save, "landing puts the game away and saves it")
  local learned = ns.db.flightTimes and ns.db.flightTimes["stormwind, elwynn>ironforge, dun morogh"]
  assert(learned, "flight time should be learned")
  -- second flight: learned time, Not now -> row, Don't ask again turns the offer off
  TakeTaxiNode(2); _G.__onTaxi = true; fireAll("PLAYER_CONTROL_LOST")
  for _ = 1, 60 do tick(dt) end
  assert(select(2, F.SecondsLeft()) == "learned", "second flight should use the learned time")
  assert(card._shown and card.mode == "ask", "second flight asks again")
  card.Ask.Later:Click()
  assert(card._shown and card.mode == "row", "Not now leaves the Play row")
  -- recorded time: put away 10 s before landing
  card.Row:Click()
  assert(frame._shown, "row opens the game")
  local _, mR = ns.State()
  if mR == "pause" then key("P", true) elseif mR == "title" or mR == "over" then key("SPACE", true) end
  local g2 = 0
  while (F.SecondsLeft() or 0) > 9.5 and g2 < 60 * 900 do
    tick(dt); g2 = g2 + 1
    if select(2, ns.State()) == "levelup" then key("1", true) end
  end
  for _ = 1, 40 do tick(dt) end
  assert(not frame._shown, "a recorded time puts the game away 10 s before landing")
  assert(raidMsgs[1] == "Landing in 10 seconds", "landing banner missing: " .. tostring(raidMsgs[1]))
  _G.__onTaxi = false; fireAll("PLAYER_CONTROL_GAINED")
  for _ = 1, 60 do tick(dt) end
  -- Polestar's recording is used when we have none (node IDs from C_TaxiMap)
  C_TaxiMap = { GetAllTaxiNodes = function() return { { slotIndex = 1, nodeID = 11, name = "Undercity, Tirisfal" }, { slotIndex = 2, nodeID = 13, name = "Tarren Mill, Hillsbrad" } } end }
  PolestarCharDB = { flightTimes = { ["11>13"] = 141 } }
  TakeTaxiNode(2); _G.__onTaxi = true; fireAll("PLAYER_CONTROL_LOST")
  for _ = 1, 60 do tick(dt) end
  local leftP, srcP = F.SecondsLeft()
  assert(srcP == "polestar" and math.abs(leftP - 140) < 2, "Polestar's 141 s should be used, got " .. tostring(srcP) .. " " .. tostring(leftP))
  card.Ask.Later:Click()
  _G.__onTaxi = false; fireAll("PLAYER_CONTROL_GAINED")
  for _ = 1, 60 do tick(dt) end
  C_TaxiMap, PolestarCharDB = nil, nil
  TakeTaxiNode(2); _G.__onTaxi = true; fireAll("PLAYER_CONTROL_LOST")
  for _ = 1, 60 do tick(dt) end
  -- a fight on the way with the game open: saved, paused, closed
  card.Row:Click()
  assert(frame._shown, "row opens the game")
  fireAll("PLAYER_REGEN_DISABLED")
  assert(not frame._shown, "fight should put the game away")
  _G.__onTaxi = false; fireAll("PLAYER_CONTROL_GAINED")
  for _ = 1, 60 do tick(dt) end
  TakeTaxiNode(2); _G.__onTaxi = true; fireAll("PLAYER_CONTROL_LOST")
  for _ = 1, 60 do tick(dt) end
  card.Ask.Never:SetChecked(true)
  card.Ask.Later:Click()
  assert(not card._shown and ns.db.flightOffer == false, "Don't ask again should turn the offer off")
  _G.__onTaxi = false; fireAll("PLAYER_CONTROL_GAINED")
  for _ = 1, 60 do tick(dt) end
  ns.db.flightOffer = true
  print(string.format("flight ok: estimate stays open to landing, card, play, learned %ds, recorded time closes 10 s early, Polestar's time, not now, fight, don't ask again", learned))
end
-- 0.5 systems: chests, evolution, achievements + toast, gold + shop, curses, results, guild board, reroll/skip, sound
do
  local UI, Sim, C = ns.UI, ns.Sim, ns.Content
  local function settle() -- reach the game-over screen from wherever we are
    if not frame._shown then try(SlashCmdList.AZEROTHSURVIVORS, "") end
    for _ = 1, 20 do
      local _, m = ns.State()
      if m == "over" then return end
      if m == "levelup" then key("1", true)
      elseif m == "chest" then key("SPACE", true)
      elseif m == "play" then key("ESCAPE", true)
      elseif m == "pause" then key("Q", true)
      elseif m == "title" then key("SPACE", true) end
    end
    assert(select(2, ns.State()) == "over", "could not reach game over: " .. tostring(select(2, ns.State())))
  end
  local function playUntilFree(n)
    for _ = 1, n do
      tick(dt)
      local _, m = ns.State()
      if m == "levelup" then key("1", true) elseif m == "chest" then key("SPACE", true); key("SPACE", true) end
    end
  end
  settle()
  key("C", true)
  assert(select(2, ns.State()) == "title", "C should open the class screen")
  ns.db.gold, ns.db.meta, ns.db.curses = 0, {}, {}
  ns.db.ach.evolve = nil
  key("1", true)
  local S = ns.State()
  assert(S.class == "paladin" and S.rerolls == 0 and S.skips == 0, "fresh run without meta")
  playUntilFree(240)
  -- chest -> chest screen -> upgrade applied
  local picks0, lv0 = S.picks or 0, S.weapons.crusader and S.weapons.crusader.level
  Sim.DropItem(S, "chest", S.p.x, S.p.y, 1)
  tick(dt)
  assert(select(2, ns.State()) == "chest" and UI.panels.chest._shown, "picking up a chest should open the chest screen")
  key("SPACE", true)
  assert(S.chestN == 0 and (S.picks or 0) == picks0 + 1 and S.chestRewards and #S.chestRewards == 1, "chest should apply 1 upgrade")
  assert(UI.panels.chest.cards[1]._shown, "chest reward card shown")
  key("SPACE", true)
  assert(select(2, ns.State()) ~= "chest", "SPACE should close the chest screen")
  playUntilFree(5)
  -- evolution: maxed Crusader Strike + Might -> Templar's Verdict through a chest
  if not S.weapons.crusader then Sim.AddWeapon(S, "crusader") end
  while S.weapons.crusader.level < C.MAX_WEAPON_LEVEL do Sim.LevelWeapon(S, "crusader") end
  if not S.passives.might then Sim.AddPassive(S, "might") end
  local slot
  for i, w in ipairs(S.wlist) do if w.id == "crusader" then slot = i end end
  Sim.DropItem(S, "chest", S.p.x, S.p.y, 1)
  tick(dt)
  key("SPACE", true)
  assert(S.weapons.crusader_evo and not S.weapons.crusader and S.wlist[slot].id == "crusader_evo", "crusader should evolve in its slot")
  assert(S.wlist[slot].def.evolved and S.evolved.crusader == "crusader_evo", "evolved flag")
  assert(S.chestRewards[1].kind == "evolve", "chest reward should be the evolution")
  assert(played[SOUNDKIT.UI_70_ARTIFACT_FORGE_TRAIT_GOLD_TRAIT] and played[SOUNDKIT.UI_GARRISON_COMMAND_TABLE_CHEST_UNLOCK_GOLD_SUCCESS], "evolve/chest sounds")
  key("SPACE", true)
  for _ = 1, 3 do Sim.RollChoices(S); for _, c in ipairs(S.choices) do assert(c.id ~= "crusader" and c.id ~= "crusader_evo", "evolved weapon offered on level-up") end end
  S.choices = nil
  -- the evolve achievement is awarded live, with a toast
  playUntilFree(70)
  assert(ns.db.ach.evolve, "evolve achievement not awarded")
  assert(UI.toast._shown and UI.toast.shownId, "achievement toast should show")
  assert(played[SOUNDKIT.UI_EPICLOOT_TOAST], "achievement sound")
  -- coins: picked up into S.gold
  local g0 = S.gold
  Sim.DropItem(S, "coin", S.p.x, S.p.y, 10)
  tick(dt)
  assert(math.abs(S.gold - g0 - 10 * S.goldMul) < 1e-6, "coin should add gold: " .. S.gold - g0)
  for _ = 1, 20 do if (S.dmgBy.crusader_evo or 0) > 0 then break end; playUntilFree(60) end
  assert((S.dmgBy.crusader_evo or 0) > 0, "damage should be credited to the evolved weapon")
  for k in pairs(S.dmgBy) do assert(C.WEAPONS[k] or (UI.SOURCES[k] and k ~= "other"), "unknown dmgBy key " .. tostring(k)) end
  -- run end: gold banked, results screen with damage bars, guild message sent once
  S.gold = 1500.4
  _G.__inGuild = true
  local nSent = #sent
  settle()
  assert(ns.db.gold == 1500, "gold should be banked, got " .. tostring(ns.db.gold))
  assert(UI.panels.over._shown and UI.panels.over.rows[1]._shown, "results screen with damage rows")
  assert(UI.panels.over.rows[1].val._text:match("dps"), "results row should show DPS")
  assert(#sent == nSent + 1 and sent[#sent].chatType == "GUILD" and sent[#sent].prefix == "AzSurv", "one guild message per run end")
  assert(sent[#sent].msg:match("^R1:paladin:%d+:%d+:%d+:[01]$"), "guild message format: " .. sent[#sent].msg)
  assert(ns.db.guild.Tester and ns.db.guild.Tester.paladin, "own result stored")
  -- received guild results: stored best per player per class; malformed ignored
  fireAll("CHAT_MSG_ADDON", "AzSurv", "R1:rogue:400:3000:30:0", "GUILD", "Bob-HomeRealm", "", 0, 0, "", 0)
  fireAll("CHAT_MSG_ADDON", "AzSurv", "R1:rogue:300:9000:50:0", "GUILD", "Bob-HomeRealm", "", 0, 0, "", 0) -- worse: shorter
  fireAll("CHAT_MSG_ADDON", "AzSurv", "R1:druid:600:5000:44:1", "GUILD", "Ann-FarRealm", "", 0, 0, "", 0)
  fireAll("CHAT_MSG_ADDON", "AzSurv", "R1:rogue:abc:1:1:0", "GUILD", "Eve-HomeRealm", "", 0, 0, "", 0)
  fireAll("CHAT_MSG_ADDON", "AzSurv", "R1:rogue:100:1:1:0; drop", "GUILD", "Eve-HomeRealm", "", 0, 0, "", 0)
  fireAll("CHAT_MSG_ADDON", "Other", "R1:rogue:100:1:1:0", "GUILD", "Eve-HomeRealm", "", 0, 0, "", 0)
  assert(ns.db.guild.Bob and ns.db.guild.Bob.rogue.t == 400 and ns.db.guild.Bob.rogue.kills == 3000, "Bob's best should be stored")
  assert(ns.db.guild["Ann-FarRealm"].druid.won == true, "other-realm name keeps the realm")
  assert(not ns.db.guild.Eve and not ns.db.guild["Eve-HomeRealm"], "malformed messages must be ignored")
  assert(ns.Social.Board()[1].name == "Ann-FarRealm", "board sorts wins first")
  try(SlashCmdList.AZEROTHSURVIVORS, "board")
  -- shop: buy Might, Reroll and Skip on the class screen
  key("C", true)
  UI.panels.title.tabs.shop:Click()
  assert(UI.SubOpen() == "shop" and UI.subs.shop._shown, "Shop panel should open")
  local rows = {}
  for _, r in ipairs(UI.subs.shop.rows) do rows[r.id] = r end
  local cost = C.ShopCost("might", 0)
  rows.might.buy:Click()
  assert(ns.db.meta.might == 1 and ns.db.gold == 1500 - cost, "Might should be bought")
  rows.reroll.buy:Click(); rows.skip.buy:Click()
  assert(ns.db.meta.reroll == 1 and ns.db.meta.skip == 1, "Reroll and Skip should be bought")
  UI.panels.title.tabs.guild:Click()
  assert(UI.SubOpen() == "guild" and UI.subs.guild.lines[1]._text:match("Ann"), "Guild tab lists the board")
  UI.panels.title.tabs.ach:Click()
  assert(UI.SubOpen() == "ach", "Achievements panel")
  -- curses: Frail on
  UI.panels.title.tabs.curses:Click()
  for _, r in ipairs(UI.subs.curses.rows) do if r.id == "frail" then r.check:Click() end end
  assert(ns.db.curses.frail, "Frail should be on")
  assert(UI.subs.curses.mult._text:match("x1.25"), "curse multiplier shown")
  key("ESCAPE", true)
  assert(not UI.SubOpen() and frame._shown and select(2, ns.State()) == "title", "ESC closes the sub panel only")
  -- next run: shop ranks and curse applied
  key("1", true)
  S = ns.State()
  assert(math.abs(S.p.might - 1.05) < 1e-9, "Might rank should apply: " .. S.p.might)
  assert(S.p.maxhp == math.floor(120 * 0.7 + 0.5) and S.p.hp == S.p.maxhp, "Frail should cut max HP: " .. S.p.maxhp)
  assert(math.abs(S.xpMul - 1.25) < 1e-9 and math.abs(S.goldMul - 1.5) < 1e-9, "curse XP/gold multipliers")
  assert(S.rerolls == 1 and S.skips == 1, "rerolls/skips from the shop")
  assert(S.wslots == C.WEAPON_SLOTS + 1, "evolve achievement unlocks a 6th slot")
  -- save v2 keeps meta/curses/gold
  S.gold = 12
  key("F6", true)
  local sv = ns.db.save
  assert(sv and sv.v == ns.Sim.SAVE_VERSION and sv.meta.might == 1 and sv.curses.frail and sv.gold == 12 and sv.dmgBy, "save v2 fields")
  -- reroll (R) and skip (S) on the level-up screen
  S.pendingLevels = 2
  tick(dt)
  assert(select(2, ns.State()) == "levelup", "level-up expected")
  local before = S.choices
  key("R", true)
  assert(frame._prop == false and S.rerolls == 0 and S.choices ~= before and S.state == "levelup", "R should reroll")
  key("R", true)
  assert(S.rerolls == 0, "no rerolls left")
  key("S", true)
  assert(frame._prop == false and S.skips == 0 and S.pendingLevels == 1 and select(2, ns.State()) == "levelup", "S should skip one level")
  key("4", true) -- only 3 cards without Insight: ignored
  assert(select(2, ns.State()) == "levelup", "4 without a 4th card does nothing")
  key("1", true)
  assert(select(2, ns.State()) == "play", "pick returns to play")
  -- sound toggle
  local n0 = played[SOUNDKIT.LOOT_WINDOW_COIN_SOUND] or 0
  try(SlashCmdList.AZEROTHSURVIVORS, "sound")
  assert(ns.db.sound == false, "/azs sound toggles")
  Sim.DropItem(S, "coin", S.p.x, S.p.y, 1); tick(dt)
  assert((played[SOUNDKIT.LOOT_WINDOW_COIN_SOUND] or 0) == n0, "no sound when off")
  try(SlashCmdList.AZEROTHSURVIVORS, "sound")
  for _ = 1, 10 do Sim.DropItem(S, "coin", S.p.x, S.p.y, 1) end; tick(dt)
  assert((played[SOUNDKIT.LOOT_WINDOW_COIN_SOUND] or 0) - n0 == 1, "coin sound throttled")
  ns.db.curses = {}
  _G.__inGuild = false
  settle()
  print(string.format("systems ok: chest, evolution, achievement toast, coins, results with DPS, gold %d, shop, curses, guild board %d, reroll/skip, sound",
    ns.db.gold, #ns.Social.Board()))
end
-- merged 0.5: new-class evolutions through chests, pets after evolving, sounds of map events, every class's
-- damage attributed to a named source on the results screen
do
  local UI, Sim, C = ns.UI, ns.Sim, ns.Content
  local function settle()
    if not frame._shown then try(SlashCmdList.AZEROTHSURVIVORS, "") end
    for _ = 1, 20 do
      local _, m = ns.State()
      if m == "over" then return end
      if m == "levelup" then key("1", true)
      elseif m == "chest" then key("SPACE", true)
      elseif m == "play" then key("ESCAPE", true)
      elseif m == "pause" then key("Q", true)
      elseif m == "title" then key("SPACE", true) end
    end
    assert(select(2, ns.State()) == "over", "could not reach game over")
  end
  local function play(n)
    for _ = 1, n do
      tick(dt)
      local _, m = ns.State()
      if m == "levelup" then key("1", true) elseif m == "chest" then key("SPACE", true); key("SPACE", true) end
    end
  end
  local function startClass(cls)
    settle()
    key("C", true)
    for i, id in ipairs(C.VisibleClasses(ns.db)) do if id == cls then key(tostring(i), true) end end
    local S = ns.State()
    assert(S.class == cls and select(2, ns.State()) == "play", "start " .. cls)
    S.invuln = true
    return S
  end
  local function evolveByChest(S, wid)
    local r
    for _, x in ipairs(C.EVOLUTIONS) do if x.weapon == wid then r = x end end
    assert(r and C.WEAPONS[r.into], "recipe for " .. wid)
    if not S.weapons[wid] then
      if #S.wlist >= S.wslots then table.remove(S.wlist) end
      Sim.AddWeapon(S, wid)
    end
    while S.weapons[wid].level < C.MAX_WEAPON_LEVEL do Sim.LevelWeapon(S, wid) end
    if not S.passives[r.passive] then Sim.AddPassive(S, r.passive) end
    local slot
    for i, w in ipairs(S.wlist) do if w.id == wid then slot = i end end
    Sim.DropItem(S, "chest", S.p.x, S.p.y, 1)
    tick(dt)
    assert(select(2, ns.State()) == "chest", "chest screen for " .. wid)
    key("SPACE", true)
    assert(S.weapons[r.into] and not S.weapons[wid] and S.wlist[slot].id == r.into, wid .. " should evolve into " .. r.into)
    assert(S.chestRewards[1].kind == "evolve", "chest reward is the evolution")
    key("SPACE", true)
    return S.weapons[r.into]
  end
  -- Mage: Frostbolt -> Frostfire Bolt
  local S = startClass("mage")
  play(120)
  local w = evolveByChest(S, "frostbolt")
  play(600)
  assert((S.dmgBy.frostbolt_evo or 0) > 0, "Frostfire Bolt should deal damage")
  -- Hunter: Call Wolf -> The Beast Within; Warlock: Summon Imp -> Demonic Legion; pets keep fighting
  for _, pc in ipairs({ { "hunter", "wolf" }, { "warlock", "imp" } }) do
    S = startClass(pc[1])
    play(120)
    if not S.weapons[pc[2]] then Sim.AddWeapon(S, pc[2]) end
    play(60)
    assert(S.weapons[pc[2]].pets and #S.weapons[pc[2]].pets >= 1, pc[2] .. " pets before evolving")
    w = evolveByChest(S, pc[2])
    play(900)
    assert(w.pets and #w.pets == w.count, pc[2] .. " evolved pets: " .. tostring(w.pets and #w.pets))
    assert((S.dmgBy[w.id] or 0) > 0, w.id .. " pets should deal damage")
    for _, p in ipairs(w.pets) do assert(p.x == p.x and math.abs(p.x - S.p.x) < 2000, "pet position") end
    if not _G.__noArt then -- the pre-evolution pet textures are hidden: exactly one shown texture per pet
      local n = 0
      local function walk(r)
        for _, c in ipairs(r._children) do
          if c._kind == "Texture" and c._shown and type(c._tex) == "string" and c._tex:match("\\" .. pc[2] .. "$") then n = n + 1 end
          walk(c)
        end
      end
      walk(frame)
      assert(n == w.count, pc[2] .. ": " .. n .. " pet textures shown for " .. w.count .. " pets")
    end
  end
  -- Blessed Hammers -> Hammer of the Righteous: the old orbit textures are hidden
  S = startClass("paladin")
  play(60)
  w = evolveByChest(S, "hammers")
  play(30)
  if not _G.__noArt then
    local n = 0
    local function walk(r)
      for _, c in ipairs(r._children) do
        if c._kind == "Texture" and c._shown and type(c._tex) == "string" and c._tex:match("\\hammer$") then n = n + 1 end
        walk(c)
      end
    end
    walk(frame)
    assert(n == w.count, "hammers: " .. n .. " orbit textures shown for " .. w.count)
  end
  -- every class, 60 s each: all damage goes to a named skill or source (no "Other" row)
  for _, cls in ipairs(C.VisibleClasses(ns.db)) do
    S = startClass(cls)
    play(3600)
    assert(not S.dmgBy.other, cls .. ": damage credited to 'other': " .. tostring(S.dmgBy.other))
    for k in pairs(S.dmgBy) do assert(C.WEAPONS[k] or UI.SOURCES[k], cls .. ": unknown damage source " .. k) end
    settle()
    for _, r in ipairs(UI.panels.over.rows) do
      if r._shown then assert(r.name._text ~= "Other", cls .. ": results screen shows Other") end
    end
  end
  -- a bomb pickup is credited to the Goblin Bomb row
  S = startClass("paladin")
  play(300)
  Sim.DropItem(S, "bomb", S.p.x, S.p.y)
  play(2)
  assert((S.dmgBy.bomb or 0) > 0, "bomb damage")
  assert(played[SOUNDKIT.UI_73_ARTIFACT_OVERLOADED_ORB_IMPACT_MEDIUM], "bomb sound")
  S.hooks.fx(S, "ring"); S.hooks.fx(S, "goblin", S.p.x, S.p.y); S.hooks.fx(S, "goblinKilled", S.p.x, S.p.y)
  assert(played[SOUNDKIT.UI_GARRISON_TOAST_INVASION_ALERT] and played[SOUNDKIT.UI_BONUS_LOOT_ROLL_START]
    and played[SOUNDKIT.TRADING_POST_UI_COLLECTING_COINS], "event sounds")
  Sim.DropItem(S, "chicken", S.p.x, S.p.y); Sim.DropItem(S, "magnet", S.p.x, S.p.y)
  play(2)
  assert(played[SOUNDKIT.UI_ADVENTURES_HEAL_FOLLOWER] and played[SOUNDKIT.UI_POWER_AURA_GENERIC], "pickup sounds")
  local br = Sim.SpawnEnemy(S, "brazier", S.p.x + 30, S.p.y, true)
  Sim.Damage(S, br, 1e6)
  assert(played[SOUNDKIT.PUT_DOWN_SMALL_CHAIN], "brazier sound")
  S.lastHit = nil
  settle()
  local found
  for _, r in ipairs(UI.panels.over.rows) do if r._shown and r.name._text == "Bomb" then found = true end end
  assert(found, "results screen should label bomb damage Bomb (bombs come from braziers)")
  do -- build tally on the results screen and /azs build
    local o = ns.UI.panels.over
    local txt = o.build._text or ""
    assert(txt:find("Skills", 1, true) and txt:find("Passives", 1, true) and txt:find("Stats", 1, true)
      and txt:find("damage x", 1, true) and txt:find("Shop", 1, true), "results screen shows the build tally: " .. txt:sub(1, 80))
    local printed = {}
    local oldPrint = print
    print = function(x) printed[#printed + 1] = tostring(x) end
    SlashCmdList.AZEROTHSURVIVORS("build")
    print = oldPrint
    local all = table.concat(printed, "\n")
    assert(all:find("build", 1, true) and all:find("Skills", 1, true) and all:find("Stats", 1, true), "/azs build prints the tally: " .. all:sub(1, 120))
    oldPrint("tally ok: " .. #printed .. " lines")
  end
  print("merge ok: frostbolt/wolf/imp evolve via chest, evolved pets fight, no 'other' damage for 6 classes, Bomb row")
end
-- 0.6 progression: Limit Break, Endless, the new shop items and prestige ranks, Ascension, kill-pop mirroring
do
  local UI, Sim, C, R = ns.UI, ns.Sim, ns.Content, ns.Render
  local function mode() return select(2, ns.State()) end
  local function settle()
    if not frame._shown then try(SlashCmdList.AZEROTHSURVIVORS, "") end
    for _ = 1, 20 do
      local m = mode()
      if m == "over" then return end
      if m == "levelup" then key("1", true)
      elseif m == "chest" then key("SPACE", true)
      elseif m == "victory" then key("C", true)
      elseif m == "play" then key("ESCAPE", true)
      elseif m == "pause" then key("Q", true)
      elseif m == "title" then key("SPACE", true) end
    end
    assert(mode() == "over", "could not reach game over: " .. tostring(mode()))
  end
  local function play(n)
    for _ = 1, n do
      tick(dt)
      local m = mode()
      if m == "levelup" then key("1", true) elseif m == "chest" then key("SPACE", true); key("SPACE", true) end
    end
  end
  local function startClass(cls)
    settle()
    key("C", true)
    for i, id in ipairs(C.CLASS_ORDER) do if id == cls then key(tostring(i), true) end end
    local S = ns.State()
    assert(S.class == cls and mode() == "play", "start " .. cls)
    return S
  end
  local function maxAll(S)
    for _, id in ipairs(S.cdef.kit) do
      if not S.weapons[id] and not S.evolved[id] and #S.wlist < S.wslots then Sim.AddWeapon(S, id) end
      if S.weapons[id] then while S.weapons[id].level < C.MAX_WEAPON_LEVEL do Sim.LevelWeapon(S, id) end end
    end
    for _, id in ipairs(C.PASSIVE_ORDER) do
      if S.passives[id] or #S.plist < C.PASSIVE_SLOTS then
        while (S.passives[id] or 0) < C.MAX_PASSIVE_LEVEL do Sim.AddPassive(S, id) end
      end
    end    S.wslots = #S.wlist -- no free (6th) slot left either
  end

  -- Limit Break (sim): offered when everything is maxed; stacks; Amount at most every 5th pick; caps
  do
    local S = Sim.New({ class = "mage", viewR = 677, cap = 0 })
    maxAll(S)
    S.state, S.pendingLevels = "levelup", 50
    for _ = 1, 30 do
      Sim.RollChoices(S)
      assert(#S.choices == 3, "three Limit Break cards")
      for _, c in ipairs(S.choices) do
        assert(c.kind == "limit", "maxed: only Limit Break cards, got " .. c.kind)
        assert(c.id ~= "amount", "Amount is not offered before the 5th Limit Break pick")
      end
    end
    local m0 = S.p.might
    for k = 1, 4 do S.choices = { { kind = "limit", id = "might", level = k } }; assert(Sim.Choose(S, 1)) end
    assert(S.limit.might == 4 and math.abs(S.p.might - m0 - 0.12) < 1e-9, "Might stacks +3% each: " .. S.p.might - m0)
    local name, text = Sim.ChoiceText({ kind = "limit", id = "might", level = 5 })
    assert(name == "Limit Break: Might" and text:find("Might +12%", 1, true) and text:find("Might +15%", 1, true), "card shows the stack: " .. text)
    local seen = false
    for _ = 1, 100 do Sim.RollChoices(S); for _, c in ipairs(S.choices) do if c.id == "amount" then seen = true end end end
    assert(seen, "Amount should be offered from the 5th Limit Break pick")
    local fb, bz = S.weapons.frostbolt, S.weapons.blizzard
    local n0, z0 = Sim.Count(S, fb), Sim.Count(S, bz)
    S.choices = { { kind = "limit", id = "amount", level = 1 } }; Sim.Choose(S, 1)
    assert(Sim.Count(S, fb) == n0 + 1 and Sim.Count(S, bz) == z0, "Limit Break Amount: +1 on bolt/fan/missile skills only")
    for _ = 1, 100 do Sim.RollChoices(S); for _, c in ipairs(S.choices) do assert(c.id ~= "amount", "Amount again before 5 more picks") end end
    local hp0 = S.p.maxhp
    S.choices = { { kind = "limit", id = "maxhp", level = 1 } }; Sim.Choose(S, 1)
    assert(S.p.maxhp == hp0 + 10, "Health +10")
    for _ = 1, 10 do Sim.AddLimit(S, "speed") end
    for _ = 1, 50 do for _, id in ipairs(Sim.LimitOffers(S)) do assert(id ~= "speed", "speed caps at +40%") end end
    for _ = 1, 80 do Sim.AddLimit(S, "haste") end
    assert(S.p.haste >= C.LIMIT_HASTE_FLOOR - 1e-9, "cooldowns floor at 50%")
    for _, id in ipairs(Sim.LimitOffers(S)) do assert(id ~= "haste", "no cooldown card at the floor") end
    assert(UI.LimitLine(S):find("Might +12%", 1, true) and UI.LimitLine(S):find("Speed +40%", 1, true), "HUD/pause line: " .. UI.LimitLine(S))
    print("limit break ok: only Limit Break when maxed, Might +3% stacks, card shows the stack, Amount every 5th pick, caps and floor")
  end
  -- Limit Break through the addon: the level-up card, then the HUD line
  do
    local S = startClass("paladin")
    S.invuln = true
    maxAll(S)
    S.pendingLevels = 1
    tick(dt)
    assert(mode() == "levelup" and S.choices[1].kind == "limit", "level-up should offer Limit Break")
    key("1", true)
    play(2)
    assert(UI.limitText._text and UI.limitText._text:find("^Limit Break: "), "HUD Limit Break line: " .. tostring(UI.limitText._text))
  end

  -- Endless: 10:00 records the win and offers Cash out / Keep going; gold is banked once
  do
    ns.db.curses, ns.db.gold = {}, 0
    local S = startClass("paladin")
    S.invuln = true
    S.gold = 100.7
    _G.__inGuild = true
    clock = clock + 30 -- past the guild send gap
    local nSent = #sent
    S.t = C.RUN_SECONDS - 0.01
    tick(dt)
    assert(mode() == "victory" and UI.panels.victory._shown and S.state == "victory", "10:00 opens the victory panel, got " .. tostring(mode()))
    assert(ns.db.gold == 100 and S.banked == 100, "gold so far banked at 10:00: " .. ns.db.gold)
    local b = ns.db.bestByClass.paladin
    assert(b.won and b.t >= C.RUN_SECONDS, "best run recorded at 10:00")
    assert(ns.db.ach.win_paladin and ns.db.ach.survive10, "win achievements at 10:00")
    assert(#sent == nSent + 1 and sent[#sent].msg:match("^R1:paladin:600:%d+:%d+:1$"), "guild line at 10:00: " .. tostring(sent[#sent] and sent[#sent].msg))
    key("F6", true)
    assert(ns.db.save and ns.db.save.state == "victory" and ns.db.save.banked == 100, "a save on the victory panel keeps the banked gold")
    key("E", true)
    assert(mode() == "play" and S.endless and S.state == "play", "E keeps going (Endless)")
    S.gold = S.gold + 50
    clock = clock + 30
    play(60 * 15)
    assert(S.t > C.RUN_SECONDS + 14 and Sim.EndlessTime(S) > 14, "Endless plays on")
    assert(math.abs(Sim.EndlessGold(C.RUN_SECONDS + 60) - 1.1) < 1e-9, "gold per kill +10% per minute")
    settle()
    local total = math.floor(S.gold)
    assert(ns.db.gold == total, "Endless gold banked once: db " .. ns.db.gold .. " run " .. total)
    assert(UI.panels.over.title._text:find("Victory!", 1, true), "an Endless run that ends is still a victory")
    assert(UI.panels.over.stats._text:find("Endless +0:1", 1, true), "results show Endless +m:ss: " .. UI.panels.over.stats._text)
    b = ns.db.bestByClass.paladin
    assert(b.t > C.RUN_SECONDS + 14 and (b.endless or 0) >= 14, "best keeps the longest (Endless) time")
    local long, plain = sent[#sent].msg, sent[#sent - 1].msg
    assert(long:match("^R1:paladin:%d+:%d+:%d+:1:%d+:0$") and plain:match("^R1:paladin:%d+:%d+:%d+:1$"), "Endless guild lines: " .. plain .. " / " .. long)
    local function oldParse(msg) return msg:match("^R1:(%l+):(%d+):(%d+):(%d+):([01])$") end -- the 0.5 parser
    assert(oldParse(plain) and not oldParse(long), "old clients read the plain line and ignore the long one")
    local rec = ns.Social.Parse(long)
    assert(rec and rec.won and rec.endless >= 14 and not rec.asc, "new clients read the long line")
    assert(ns.Social.Parse("R1:rogue:400:3000:30:0").t == 400, "new clients read old lines")
    assert(not ns.Social.Parse("R1:rogue:400:3000:30:0:x") and not ns.Social.Parse("R1:rogue:400:3000:30:0:1:2:3"), "malformed long lines refused")
    assert((ns.db.guild.Tester.paladin.endless or 0) >= 14, "own board entry keeps the Endless time")
    assert(ns.db.save == nil, "the ended run's save is gone")
    -- cash out: the results screen, nothing banked twice
    S = startClass("paladin")
    S.invuln = true
    S.gold = 42.5
    local g0 = ns.db.gold
    S.t = C.RUN_SECONDS - 0.01
    tick(dt)
    assert(mode() == "victory", "victory panel again")
    key("C", true)
    assert(mode() == "over" and S.state == "won" and UI.panels.over._shown, "C cashes out to the results")
    assert(ns.db.gold == g0 + 42, "cash out banks once: " .. ns.db.gold - g0)
    -- the Frost Lich returns every 5 minutes in Endless, stronger
    local E = Sim.New({ class = "paladin", viewR = 677, cap = 0, invuln = true })
    E.t = 470; Sim.Step(E, 0.02, 0, 0); assert(not E.boss, "no boss before 8:00")
    E.t = C.BOSS_AT; Sim.Step(E, 0.02, 0, 0)
    assert(E.boss and E.boss.maxhp == C.ENEMIES.boss.hp, "the boss at 8:00")
    E.boss.dead = true; E.boss = nil; E.state = "play"
    E.t = 890; E.won10, E.endless = true, true; Sim.Step(E, 0.02, 0, 0); assert(not E.boss, "no return before 15:00")
    E.t = 900; Sim.Step(E, 0.02, 0, 0)
    assert(E.boss and E.boss.maxhp == C.ENEMIES.boss.hp * 2 and E.bossN == 2 and E.nextBoss == 1200, "the boss returns at 15:00 with double health")
    assert(Sim.HpScale(900) > 1 + 900 / 300 + (900 / 550) ^ 2, "enemy health climbs faster in Endless")
    print(string.format("endless ok: victory panel, banked %d at 10:00, Endless %ds, banked once (%d), long + plain guild lines, cash out, boss returns",
      100, math.floor(Sim.EndlessTime(S) > 0 and Sim.EndlessTime(S) or 15), total))
  end

  -- the new shop items and prestige ranks
  do
    settle()
    key("C", true)
    ns.db.gold, ns.db.meta = 1e7, {}
    UI.panels.title.tabs.shop:Click()
    checkShopLayout("empty")
    local rows = {}
    for _, r in ipairs(UI.subs.shop.rows) do rows[r.id] = r end
    assert(C.ShopMax("might", 4) == 5 and C.ShopMax("might", 5) == 10 and C.ShopMax("armor", 3) == 3, "prestige ranks only after the base ranks")
    assert(C.ShopCost("armor", 3) == nil and C.ShopCost("might", 10) == nil and C.ShopCost("might", 5) > 2 * C.ShopCost("might", 4), "prestige prices")
    for _ = 1, 4 do rows.might.buy:Click() end
    assert(rows.might.name._text:find("4 / 5", 1, true), "base ranks show / 5: " .. rows.might.name._text)
    for _ = 1, 8 do rows.might.buy:Click() end
    assert(ns.db.meta.might == 10 and rows.might.name._text:find("10 / 10", 1, true) and rows.might.buy._text == "Max", "prestige up to 10")
    for _, id in ipairs({ "maxhp", "recovery", "growth" }) do for _ = 1, 10 do rows[id].buy:Click() end end
    local want = { revival = 2, banish = 3, amount = 1, cooldown = 5, area = 5, luck = 3, magnet = 2 }
    for id, n in pairs(want) do for _ = 1, n + 1 do rows[id].buy:Click() end end
    for id, n in pairs(want) do assert(ns.db.meta[id] == n, id .. " ranks: " .. tostring(ns.db.meta[id])) end
    checkShopLayout("prestige")
    key("ESCAPE", true)
    key("1", true)
    local S = ns.State()
    assert(S.class == "paladin" and mode() == "play", "run with the full shop")
    assert(math.abs(S.p.might - 1.5) < 1e-9, "Might rank 10: +50%")
    assert(S.p.maxhp == math.floor(120 * 2 + 0.5), "Max HP rank 10: +100%: " .. S.p.maxhp)
    assert(S.revives == 2 and S.banishes == 3 and S.amount == 1 and S.luck == 3, "revives, banishes, amount, luck")
    assert(math.abs(S.p.haste - 0.97 ^ 5) < 1e-9 and math.abs(S.p.area - 1.25) < 1e-9, "cooldown and area ranks")
    assert(math.abs(S.p.magnet - C.PLAYER.magnet * 1.2) < 1e-9, "magnet ranks: +20%")
    -- Amount: one more hammer / bolt
    local ham = Sim.AddWeapon(S, "hammers")
    local wr = Sim.AddWeapon(S, "wrath")
    Sim.SpawnEnemy(S, "brute", S.p.x + 150, S.p.y, true).hp = 1e9
    wr.timer = 0
    tick(dt)
    local bolts = 0
    for i = 1, S.nP do if S.projs[i].src == "wrath" then bolts = bolts + 1 end end
    assert(bolts == 2 and ham.orbs[3] and ham.orbs[4], "Amount: 2 wrath bolts, 2 hammers (" .. bolts .. ")")
    -- Revival: once per rank, half health, 2 s untouchable, then death
    local e = Sim.SpawnEnemy(S, "brute", S.p.x + 5, S.p.y, true)
    e.hp, e.root = 1e9, 1e9
    local function hitToDeath()
      e.x, e.y, e.dead = S.p.x + 5, S.p.y, false
      S.p.hp, S.p.iframes = 1, 0
      tick(dt)
    end
    local nRev = played[SOUNDKIT.UI_70_ARTIFACT_FORGE_TRAIT_GOLD_TRAIT] or 0
    hitToDeath()
    assert(mode() == "play" and S.revives == 1 and math.abs(S.p.hp - S.p.maxhp * 0.5) < 2 and S.p.iframes > 1.9, "first revive")
    assert((played[SOUNDKIT.UI_70_ARTIFACT_FORGE_TRAIT_GOLD_TRAIT] or 0) > nRev, "revive sound")
    hitToDeath()
    assert(mode() == "play" and S.revives == 0, "second revive")
    hitToDeath()
    assert(mode() == "over" and S.state == "dead", "no revives left: death")
    -- Banish: B then a card; that skill/passive is never offered again this run
    key("SPACE", true)
    S = ns.State()
    S.invuln = true
    S.pendingLevels = 1
    tick(dt)
    assert(mode() == "levelup" and UI.panels.levelup.banish._shown, "level-up with the Banish button")
    key("B", true)
    assert(UI.panels.levelup.title._text == "Banish which card?", "banish mode")
    local idx, id
    for i, c in ipairs(S.choices) do if not idx and (c.kind == "weapon" or c.kind == "passive") then idx, id = i, c.id end end
    key(tostring(idx), true)
    assert(S.banished[id] and S.banishes == 2 and mode() == "levelup" and UI.panels.levelup.title._text == "Level Up!", "card banished: " .. tostring(id))
    for _ = 1, 100 do Sim.RollChoices(S); for _, c in ipairs(S.choices) do assert(c.id ~= id, "banished card offered again") end end
    key("1", true)
    assert(mode() == "play", "pick after banish")
    -- Luck: chests sometimes give one more upgrade; Ascension 9: one fewer
    local L = Sim.New({ class = "paladin", viewR = 677, cap = 0, meta = { luck = 3 } })
    local more, base = 0, 0
    for _ = 1, 60 do
      L.chestN, L.state = 0, "play"
      Sim.DropItem(L, "chest", L.p.x, L.p.y, 1)
      Sim.Step(L, 1 / 60, 0, 0)
      if L.chestN == 2 then more = more + 1 elseif L.chestN == 1 then base = base + 1 end
    end
    assert(more > 10 and base > 10, "Luck 3: about 45% of chests +1 (" .. more .. "/60)")
    local A9 = Sim.New({ class = "paladin", viewR = 677, cap = 0, asc = 9 })
    Sim.DropItem(A9, "chest", A9.p.x, A9.p.y, 3); Sim.Step(A9, 1 / 60, 0, 0)
    assert(A9.chestN == 2, "A9: a 3-upgrade chest gives 2")
    print(string.format("shop ok: prestige after rank 5, 7 new items applied, Amount 2 bolts/hammers, 2 revives then death, banish, luck %d/60", more))
    ns.db.meta = {}
  end

  -- Ascension: A1 after a 4-curse win, the selector, twists, A-level on results and the guild line
  do
    settle()
    key("C", true)
    ns.db.asc, ns.db.ascSel, ns.db.class = {}, {}, "paladin"
    UI.TitleBest(ns.db, "paladin")
    assert(not UI.panels.title.asc._shown, "no selector before A1 is unlocked")
    ns.db.curses = { horde = true, brutal = true, haste = true, frail = true }
    key("1", true)
    local S = ns.State()
    assert(S.asc == 0, "no Ascension yet")
    S.invuln = true
    S.t = C.RUN_SECONDS - 0.01
    tick(dt)
    assert(mode() == "victory" and ns.db.asc.paladin == 1, "a 4-curse win unlocks A1")
    assert(UI.panels.victory.sub._text:find("Ascension 1 unlocked", 1, true), "victory panel names the unlock")
    key("C", true); key("C", true)
    ns.db.curses = {}
    assert(mode() == "title" and UI.panels.title.asc._shown, "selector shown once unlocked")
    UI.panels.title.asc.plus:Click()
    assert(ns.db.ascSel.paladin == 1 and UI.panels.title.asc.label._text:find("Ascension 1", 1, true), "+ selects A1")
    UI.panels.title.asc.plus:Click()
    assert(ns.db.ascSel.paladin == 1, "no higher than unlocked")
    checkTitleLayout("Ascension selector")
    key("1", true)
    S = ns.State()
    assert(S.asc == 1 and S.eliteEvery == 45 and S.nextElite == 45, "A1 run: elites every 45 s")
    S.invuln = true
    S.t = C.RUN_SECONDS - 0.01
    clock = clock + 30
    tick(dt)
    assert(mode() == "victory" and ns.db.asc.paladin == 2, "a win at the top level unlocks the next")
    assert(sent[#sent].msg:match("^R1:paladin:600:%d+:%d+:1:0:1$"), "A-level on the guild line: " .. sent[#sent].msg)
    key("C", true)
    assert(UI.panels.over.title._text:find("A1", 1, true) and UI.panels.over.stats._text:find("A1", 1, true), "A-level on the results")
    ns.Social.Record("Zed", ns.Social.Parse("R1:mage:754:9000:70:1:154:3"))
    key("C", true)
    UI.panels.title.tabs.guild:Click()
    local line
    for _, l in ipairs(UI.subs.guild.lines) do if l._text and l._text:find("Zed", 1, true) then line = l._text end end
    assert(line and line:find("A3", 1, true) and line:find("endless +2:34", 1, true), "guild board shows A-level and Endless: " .. tostring(line))
    key("ESCAPE", true)
    -- twists
    local function run(asc, t)
      local X = Sim.New({ class = "paladin", viewR = 677, cap = 0, invuln = true, asc = asc })
      X.t = t; Sim.Step(X, 0.02, 0, 0)
      return X
    end
    assert(run(3, 420).boss and not run(2, 420).boss, "A3: the boss at 7:00")
    local X = run(10, 1)
    assert(math.abs(X.eSpeedMul - 1.1) < 1e-9 and math.abs(X.spawnMul - 1.25) < 1e-9 and X.nChoices == 2, "A2 speed, A8 spawn, A4 cards")
    assert(math.abs(X.goldMul - 3) < 1e-9, "A10 gold x3")
    assert(Sim.New({ class = "paladin", asc = 4, meta = { insight = 1 } }).nChoices == 3, "A4 with Insight: 3 cards")
    local el = Sim.SpawnEnemy(X, "elite", 300, 0, true)
    assert(math.abs(X.eHpMul - 4) < 1e-9 and math.abs(X.eDmgMul - 3.5) < 1e-9, "A10: enemies x4 health, x3.5 damage")
    assert(math.abs(el.maxhp - C.ENEMIES.elite.hp * Sim.HpScale(X.t) * X.eHpMul * 1.5) < 1e-6, "A7: elites +50% health")
    local boss = Sim.SpawnEnemy(X, "boss", 200, 0, true)
    local sp0, dm0 = boss.speed, boss.dmg
    X.p.crit = 0
    Sim.Damage(X, boss, boss.hp * 0.6 / X.p.might)
    assert(boss.enraged and math.abs(boss.speed - sp0 * 1.5) < 1e-9 and math.abs(boss.dmg - dm0 * 1.5) < 1e-9, "A10: the boss enrages at half health")
    X.p.hp = 50
    Sim.DropItem(X, "potion", X.p.x, X.p.y); Sim.Step(X, 0.02, 0, 0)
    assert(math.abs(X.p.hp - 50 - X.p.maxhp * 0.15) < 0.5, "A6: potions heal half")
    print("ascension ok: A1 after a 4-curse win, selector, A2 unlocked, elites 45 s, boss 7:00, enrage, A-level on results and guild")
    ns.db.ascSel = {}
  end

  -- kill pops face the way their enemy faced (mirrored with SetTexCoord)
  if not _G.__noArt then
    local S = startClass("paladin")
    local e = Sim.SpawnEnemy(S, "ghoul", S.p.x + 120, S.p.y, true)
    e.face = -1
    local t = R.Kill(S, e)
    assert(t and t._tc and t._tc[1] == 1 and t._tc[2] == 0, "kill pop mirrored like a left-moving ghoul")
    e.face = 1
    local t2 = R.Kill(S, e)
    assert(t2 and t2 ~= t and (not t2._tc or t2._tc[1] == 0), "a right-moving ghoul's pop is not mirrored")
    print("kill pops ok: mirrored with their enemy")
  end
  _G.__inGuild = false
  settle()
end
-- the hidden class: invisible until The Frost Lich dies in a run with 2+ curses; then key 7, its kit, ghouls,
-- Death Coil heals, five evolutions, its achievements, the unlock toast and sound on the results screen
do
  local UI, Sim, C = ns.UI, ns.Sim, ns.Content
  local function settle()
    if not frame._shown then try(SlashCmdList.AZEROTHSURVIVORS, "") end
    for _ = 1, 20 do
      local _, m = ns.State()
      if m == "over" then return end
      if m == "levelup" then key("1", true)
      elseif m == "chest" then key("SPACE", true)
      elseif m == "play" then key("ESCAPE", true)
      elseif m == "pause" then key("Q", true)
      elseif m == "title" then key("SPACE", true) end
    end
    assert(select(2, ns.State()) == "over", "could not reach game over")
  end
  local function play(n)
    for _ = 1, n do
      tick(dt)
      local _, m = ns.State()
      if m == "levelup" then key("1", true) elseif m == "chest" then key("SPACE", true); key("SPACE", true) end
    end
  end
  local t = UI.panels.title
  ns.db.unlockedDK = false
  ns.db.ach.unlock_dk, ns.db.ach.win_deathknight = nil, nil
  -- hidden: no card, key 7 and StartClass do nothing, no achievement rows, no 6th-slot offers
  settle()
  key("C", true)
  assert(select(2, ns.State()) == "title" and not t.cards.deathknight._shown, "hidden class card on the class screen")
  assert(t.go._text:match("%-|cffffd1006|r"), "keys 1-6 before the unlock: " .. t.go._text)
  key("7", true)
  assert(select(2, ns.State()) == "title" and frame._prop == true, "key 7 must do nothing before the unlock")
  ns.StartClass("deathknight")
  assert(select(2, ns.State()) == "title", "StartClass must refuse the hidden class")
  t.tabs.ach:Click()
  for _, r in ipairs(UI.subs.ach.rows) do
    if r.id == "unlock_dk" or r.id == "win_deathknight" then assert(not r._shown, "hidden achievement row shown: " .. r.id) end
  end
  local visRows = 0
  for _, r in ipairs(UI.subs.ach.rows) do if r._shown then visRows = visRows + 1 end end
  assert(UI.subs.ach.head._text == string.format("0 / %d earned", visRows) or UI.subs.ach.head._text:match("/ " .. visRows .. " earned"), "achievement count without hidden rows")
  key("ESCAPE", true)
  local dkSkill = {}
  for _, id in ipairs(C.CLASSES.deathknight.kit) do dkSkill[id] = true end
  local function offersDK(unlocks)
    local S = Sim.New({ class = "paladin", viewR = 600, unlocks = unlocks })
    for _ = 1, 400 do
      for _, c in ipairs(Sim.RollChoices(S)) do if c.kind == "weapon" and dkSkill[c.id] then return true end end
    end
    return false
  end
  assert(not offersDK({ slot = 1 }), "6th-slot offers must not include the hidden class's skills before the unlock")
  assert(offersDK({ slot = 1, unlockedDK = true }), "6th-slot offers include the hidden class's skills after the unlock")
  -- a boss kill with one curse: no unlock
  local function bossRun(curses)
    ns.db.curses = curses
    key("1", true)
    local S = ns.State()
    assert(S.class == "paladin", "paladin run for the boss kill")
    S.invuln = true
    local boss = Sim.SpawnEnemy(S, "boss", S.p.x + 200, S.p.y, true)
    Sim.Damage(S, boss, 1e9)
    assert(S.bossKilled, "boss should be killed")
    play(150) -- live achievement checks run: the unlock waits for the results screen
    assert(not ns.db.unlockedDK, "the class must not unlock during play")
    settle()
    return S
  end
  bossRun({ horde = true })
  assert(not ns.db.unlockedDK, "one curse must not unlock the class")
  key("C", true)
  -- two curses: unlocked on the results screen, with the unlock toast and its own sound
  local n0 = played[SOUNDKIT.UI_LEGENDARY_LOOT_TOAST] or 0
  bossRun({ horde = true, brutal = true })
  assert(ns.db.unlockedDK == true and ns.db.ach.unlock_dk, "Frost Lich + 2 curses should unlock the class")
  assert(UI.panels.over._shown and UI.toast._shown and UI.toast.shownId == "unlock_dk", "unlock toast on the results screen")
  assert(UI.toast.head._text == "A new class has risen from the grave" and UI.toast.name._text == "Death Knight", "unlock toast text")
  assert((played[SOUNDKIT.UI_LEGENDARY_LOOT_TOAST] or 0) == n0 + 1, "unlock sound")
  assert(UI.panels.over.ach._text:match("Death Knight"), "results list the unlock")
  ns.db.curses = {}
  -- visible: 7 cards, key 7 plays the class
  key("C", true)
  assert(t.cards.deathknight._shown and t.go._text:match("%-|cffffd1007|r"), "7 cards after the unlock")
  checkTitleLayout("class screen after the unlock")
  do -- worst case: 7 cards, the Ascension selector and Continue all shown
    local UI = ns.UI
    ns.db.asc.paladin = math.max(ns.db.asc.paladin or 0, 3); ns.db.ascSel.paladin = 2
    UI.TitleBest(ns.db, "paladin")
    UI.panels.title.cont:Show(); UI.panels.title.cont:SetText("Continue saved Death Knight run (09:59, level 63)   F9")
    assert(UI.panels.title.asc._shown, "Ascension selector shown for paladin")
    checkTitleLayout("7 classes + Ascension + Continue")
  end
  t.tabs.ach:Click()
  for _, r in ipairs(UI.subs.ach.rows) do
    if r.id == "unlock_dk" or r.id == "win_deathknight" then assert(r._shown, "achievement row should show after the unlock: " .. r.id) end
  end
  key("ESCAPE", true)
  -- the new art may not be installed yet: every key falls back (hero -> class icon, ghoul -> tinted ghoul.tga)
  _G.__missingArt = { hero_dk = true, dk_ghoul = true, deathcoil = true, dnd = true, howlingblast = true }
  key("7", true)
  local S = ns.State()
  assert(S.class == "deathknight" and select(2, ns.State()) == "play" and S.wlist[1].id == "obliterate", "key 7 starts the Death Knight")
  assert(S.p.maxhp == 125 and S.p.armor >= 1, "Death Knight stats")
  S.invuln = true
  for _, id in ipairs(C.CLASSES.deathknight.kit) do if not S.weapons[id] then Sim.AddWeapon(S, id) end end
  for _, k in ipairs({ "caster", "charger", "ooze", "skeleton", "brute" }) do
    for j = 1, 3 do Sim.SpawnEnemy(S, k, S.p.x + math.cos(j * 2) * 200, S.p.y + math.sin(j * 2) * 200, true) end
  end
  play(60 * 20)
  for _, id in ipairs(C.CLASSES.deathknight.kit) do
    assert((S.dmgBy[id] or 0) > 0, "Death Knight skill dealt no damage: " .. id)
  end
  assert(S.weapons.raisedead.pets and #S.weapons.raisedead.pets == 1, "ghoul pet")
  do
    local hero, ghoul = false, 0
    local function walk(r)
      for _, c in ipairs(r._children) do
        if c._kind == "Texture" and c._shown and type(c._tex) == "string" then
          if c._tex == C.CLASSES.deathknight.icon then hero = true end
          local tint = C.WEAPONS.raisedead.petTint
          if c._tex:match("\\ghoul$") and c._vc and c._vc[1] == tint[1] and c._vc[2] == tint[2] then ghoul = ghoul + 1 end
        end
        walk(c)
      end
    end
    walk(frame)
    assert(hero, "without hero_dk the hero is drawn with the class icon")
    if not _G.__noArt then assert(ghoul >= 1, "without dk_ghoul the pet uses the ghoul art") end
  end
  _G.__missingArt = nil
  -- Death Coil heals per hit (straight on the sim, no regen)
  do
    local S2 = Sim.New({ class = "deathknight", viewR = 600, weapon = "deathcoil", cap = 0 })
    S2.p.hp, S2.p.regen = 50, 0
    for j = 1, 4 do local e = Sim.SpawnEnemy(S2, "brute", 140 + j * 20, j * 10, true); e.root = 1e9 end
    for _ = 1, 60 * 4 do Sim.Step(S2, 1 / 60, 0, 0) end
    assert((S2.dmgBy.deathcoil or 0) > 0 and S2.p.hp > 50, "Death Coil should heal: hp " .. S2.p.hp)
    -- the ghoul claws a held brute
    local S3 = Sim.New({ class = "deathknight", viewR = 600, weapon = "raisedead", cap = 0 })
    local e = Sim.SpawnEnemy(S3, "brute", 150, 0, true); e.root = 1e9
    local hp0 = e.hp
    for _ = 1, 240 do Sim.Step(S3, 1 / 60, 0, 0) end
    assert(e.hp < hp0 or e.dead, "the ghoul dealt no damage")
    print(string.format("death coil ok: hp 50 -> %.1f; ghoul ok: brute %d -> %d hp", S2.p.hp, hp0, math.max(0, e.hp)))
  end
  -- five evolutions through chests
  local evolved = {}
  for _, wid in ipairs(C.CLASSES.deathknight.kit) do
    local r
    for _, x in ipairs(C.EVOLUTIONS) do if x.weapon == wid then r = x end end
    assert(r and C.WEAPONS[r.into], "recipe for " .. wid)
    while S.weapons[wid].level < C.MAX_WEAPON_LEVEL do Sim.LevelWeapon(S, wid) end
    if not S.passives[r.passive] then
      if #S.plist >= C.PASSIVE_SLOTS then table.remove(S.plist) end
      Sim.AddPassive(S, r.passive)
    end
    local slot
    for i, w in ipairs(S.wlist) do if w.id == wid then slot = i end end
    if select(2, ns.State()) ~= "play" then play(1) end
    Sim.DropItem(S, "chest", S.p.x, S.p.y, 1)
    tick(dt)
    assert(select(2, ns.State()) == "chest", "chest screen for " .. wid)
    key("SPACE", true)
    assert(S.weapons[r.into] and not S.weapons[wid] and S.wlist[slot].id == r.into, wid .. " should evolve into " .. r.into)
    key("SPACE", true)
    evolved[#evolved + 1] = C.WEAPONS[r.into].name
  end
  for j = 1, 8 do -- a held pack in melee reach (ranged coils and ghouls otherwise kill everything first)
    local e = Sim.SpawnEnemy(S, "elite", S.p.x + math.cos(j) * 70, S.p.y + math.sin(j) * 70, true); e.root = 1e9
  end
  play(60 * 20)
  for _, w in ipairs(S.wlist) do
    if w.def.evolved then assert((S.dmgBy[w.id] or 0) > 0, w.id .. " should deal damage; " .. (function() local o = {} for k, v in pairs(S.dmgBy) do o[#o + 1] = k .. "=" .. math.floor(v) end return table.concat(o, " ") .. " t=" .. S.t .. " nE=" .. S.nE .. " mode=" .. tostring(select(2, ns.State())) end)()) end
  end
  local army = S.weapons.raisedead_evo
  assert(army and #army.pets == 4, "Army of the Dead: 4 ghouls")
  if not _G.__noArt then -- one shown ghoul texture per pet (the pre-evolution ghoul is hidden)
    local n = 0
    local function walk(r)
      for _, c in ipairs(r._children) do
        if c._kind == "Texture" and c._shown and type(c._tex) == "string" and c._tex:match("\\dk_ghoul$") then n = n + 1 end
        walk(c)
      end
    end
    walk(frame)
    assert(n == 4, n .. " ghoul textures shown for 4 ghouls")
  end
  assert(not S.dmgBy.other, "Death Knight: damage credited to 'other'")
  for k in pairs(S.dmgBy) do assert(C.WEAPONS[k] or UI.SOURCES[k], "unknown damage source " .. k) end
  -- Champion of Azeroth stays at the six base classes
  local have = {}
  for _, c in ipairs(C.CLASS_ORDER) do if c ~= "deathknight" then have["win_" .. c] = true end end
  for _, a in ipairs(C.ACHIEVEMENTS) do
    if a.id == "allclasses" then assert(a.check({ have = have }), "Champion of Azeroth needs only the six base classes") end
  end
  settle()
  print("hidden class ok: hidden before, 1 curse no unlock, 2 curses unlock + toast + sound, 7 cards, key 7, kit, ghoul, Death Coil heal, evolved: " .. table.concat(evolved, ", "))
end
-- 0.7 gameplay: Space dashes in play (and keeps its old meanings elsewhere), E fires the class ultimate (and keeps
-- going at the victory panel), legendaries from chests (Take / Leave), their HUD, tally, results rows and saves
do
  local UI, Sim, C = ns.UI, ns.Sim, ns.Content
  local function mode() return select(2, ns.State()) end
  local function settle()
    if not frame._shown then try(SlashCmdList.AZEROTHSURVIVORS, "") end
    for _ = 1, 20 do
      local m = mode()
      if m == "over" then return end
      if m == "levelup" then key("1", true)
      elseif m == "chest" then key("SPACE", true)
      elseif m == "victory" then key("C", true)
      elseif m == "play" then key("ESCAPE", true)
      elseif m == "pause" then key("Q", true)
      elseif m == "title" then key("SPACE", true) end
    end
    assert(mode() == "over", "could not reach game over: " .. tostring(mode()))
  end
  local function play(n)
    for _ = 1, n do
      tick(dt)
      local m = mode()
      if m == "levelup" then key("1", true) elseif m == "chest" then key("SPACE", true); key("SPACE", true) end
    end
  end
  local function startClass(cls)
    settle()
    key("C", true)
    assert(mode() == "title", "C opens the class screen")
    for i, id in ipairs(C.VisibleClasses(ns.db)) do if id == cls then key(tostring(i), true) end end
    local S = ns.State()
    assert(S.class == cls and mode() == "play", "start " .. cls)
    return S
  end
  -- Space at the results screen still starts a run; Space in play dashes
  settle()
  key("SPACE", true)
  assert(mode() == "play" and frame._prop == false, "SPACE on the results screen starts a run")
  local S = ns.State()
  S.invuln = false
  for _ = 1, 5 do tick(dt) end
  S.p.fx, S.p.fy = 0, 1
  local x0, y0 = S.p.x, S.p.y
  local nDash = played[42601] or 0
  key("SPACE", true)
  assert(frame._prop == false and S.dashT > 0 and S.dashInv > 0 and math.abs(S.dashCd - C.DASH.cd) < 1e-6, "SPACE in play dashes")
  assert((played[42601] or 0) == nDash + 1, "dash sound (SoundKit 42601)")
  key("SPACE", false)
  assert(frame._prop == false, "SPACE key-up is swallowed too")
  -- an enemy right on the path does not hurt during the dash
  local e = Sim.SpawnEnemy(S, "brute", S.p.x, S.p.y + 40, true); e.root = 1e9
  local hp0 = S.p.hp
  S.p.iframes = 0
  for _ = 1, 12 do tick(dt) end
  assert(math.abs(S.p.y - y0 - C.DASH.dist) < 6 and math.abs(S.p.x - x0) < 1, "dash covers its distance: " .. (S.p.y - y0))
  assert(S.p.hp >= hp0, "no contact damage while dashing")
  e.dead = true
  assert(ns.Render.dashBar._shown, "dash cooldown bar under the health bar")
  assert(UI.dashButton.cover._h > 1, "HUD dash button shows the cooldown")
  key("SPACE", true)
  assert(S.dashN == 1, "no second dash during the cooldown")
  for _ = 1, 60 * (C.DASH.cd + 0.2) do tick(dt); if mode() ~= "play" then if mode() == "levelup" then key("1", true) else key("SPACE", true); key("SPACE", true) end end end
  assert(S.dashCd <= 0 and not ns.Render.dashBar._shown, "dash recharged after its cooldown")
  do -- HUD layout: E button bottom centre, the dash button left of it, legendary slots right of the skill row
    local u, d = UI.ultButton, UI.dashButton
    assert(u._pt[1] == "BOTTOM" and u._pt[4] == 0 and u._pt[5] >= 8 and u._w <= 60, "E button at the bottom centre")
    assert(d._pt[2] == u and d._pt[1] == "BOTTOMRIGHT" and d._pt[3] == "BOTTOMLEFT" and d._pt[4] <= -8, "dash button left of the E button")
    assert(u.name._pt[1] == "BOTTOM" and u.name._pt[3] == "TOP", "ultimate name above its button")
    local lastSkill = 8 + 6 * 27 -- six weapon slots of 24 px every 27 px
    for i, f in ipairs(UI.legendSlots) do
      assert(f._pt[4] >= lastSkill + 4 and f._pt[4] + 24 <= 1000 / 2 - 60, "legendary slot " .. i .. " clear of the skills and the timer")
    end
    -- class cards: the start line (left) and the E line (right) do not meet (same estimate as the title check)
    for _, id in ipairs(C.CLASS_ORDER) do
      local b = UI.panels.title.cards[id]
      local s1 = (b.ult._text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
      local startW = #("Starts with " .. C.WEAPONS[C.CLASSES[id].start].name) * 10 * 0.52
      assert(10 + startW + 8 < 300 - 8 - #s1 * 10 * 0.52, id .. ": start and ultimate lines overlap on the card")
    end
  end
  print(string.format("dash ok: %.0f px, untouchable, %d s cooldown, bar + HUD button, sound; HUD layout", C.DASH.dist, C.DASH.cd))
  -- E: nothing until charged; then the class ultimate for every class (the hidden one too), credited to its row
  for _, cls in ipairs(C.CLASS_ORDER) do
    local hidden = not C.ClassVisible(cls, ns.db)
    if hidden then ns.db.unlockedDK = true end
    S = startClass(cls)
    S.invuln = true
    local u = C.CLASSES[cls].ult
    tick(dt)
    assert(u and UI.ultButton._shown and UI.ultButton.name._text == u.name, cls .. ": HUD ultimate button")
    key("E", true)
    assert(frame._prop == false and S.ultN == 0, cls .. ": E does nothing before the charge is full")
    for j = 1, 24 do Sim.SpawnEnemy(S, "brute", S.p.x + math.cos(j) * (60 + j * 6), S.p.y + math.sin(j) * (60 + j * 6), true) end
    play(10)
    S.ult = C.ULT.max
    tick(dt)
    local nU = played[SOUNDKIT.UI_72_ARTIFACT_FORGE_ACTIVATE_FINAL_TIER] or 0
    key("E", true)
    assert(S.ultN == 1 and S.ultT > 0 and S.ult == 0, cls .. ": E fires the ultimate")
    assert((played[SOUNDKIT.UI_72_ARTIFACT_FORGE_ACTIVATE_FINAL_TIER] or 0) == nU + 1, cls .. ": ultimate sound")
    play(60 * (u.dur + 1))
    assert(S.ultT == 0, cls .. ": the ultimate ends")
    if u.dmg or u.dmgMul or u.allCrit then assert((S.dmgBy[u.id] or 0) > 0, cls .. ": ultimate damage credited to " .. u.id) end
    if u.kind == "tranq" then assert(S.p.hp > 0, "druid alive") end
    for k in pairs(S.dmgBy) do assert(C.WEAPONS[k] or UI.SOURCES[k], cls .. ": unknown damage source " .. k) end
    -- charge from play: about a minute and a half for the first one
    local Q = Sim.New({ class = cls, viewR = 677, cap = 0, invuln = true })
    Q.xpMul, Q.nextSwarm, Q.nextElite = 0, 1e9, 1e9 -- nothing to kill, no level-ups
    local t = 0
    while not Sim.UltReady(Q) and t < 200 do Sim.Step(Q, 0.05, 0, 0); t = t + 0.05 end
    local full = C.ULT.max / C.ULT.perSec -- time alone (braziers may still give a few kills)
    assert(t > full * 0.8 and t < full + 1, cls .. ": with (almost) no kills the first ultimate after " .. t .. " s")
    settle()
    if u.dmg or u.dmgMul or u.allCrit then
      local row
      for _, r in ipairs(UI.panels.over.rows) do if r._shown and r.name._text == u.name then row = r end end
      assert(row, cls .. ": results row for " .. u.name)
    end
    if hidden then ns.db.unlockedDK = false end
  end
  print("ultimates ok: E charged/uncharged, every class's ultimate fires, ends, credits its row, charge from time")
  -- crowd control follows the 0.6.1 rules: Tranquility roots, but not the boss, and not twice inside the immunity
  do
    local T = Sim.New({ class = "druid", viewR = 677, cap = 0, invuln = true })
    local g = Sim.SpawnEnemy(T, "ghoul", 100, 0, true)
    local el = Sim.SpawnEnemy(T, "elite", -100, 0, true)
    local b = Sim.SpawnEnemy(T, "boss", 0, 150, true)
    Sim.Step(T, 1 / 60, 0, 0)
    T.ult = C.ULT.max
    assert(Sim.Ult(T), "Tranquility fires")
    assert(g.root > 1.4 and math.abs(el.root - g.root * 0.5) < 0.01 and b.root == 0 and b.slow > 0, "roots: full, half on elites, the boss only slowed")
    T.p.hp = 10
    g.dead, el.dead, b.dead, T.boss = true, true, true, nil -- nothing hits back while it heals
    for _ = 1, 60 * 5 do Sim.Step(T, 1 / 60, 0, 0) end
    assert(T.p.hp > 10 + T.p.maxhp * 0.27, "Tranquility heals about 30%: " .. T.p.hp)
    -- Time Warp: cooldowns x0.6 while it runs
    local M = Sim.New({ class = "mage", viewR = 677, cap = 0, invuln = true })
    local w = M.wlist[1]
    local h0 = Sim.Haste(M, w)
    M.ult = C.ULT.max; Sim.Ult(M)
    assert(math.abs(Sim.Haste(M, w) - h0 * 0.6) < 1e-9, "Time Warp shortens cooldowns")
    -- Rapid Fire: only the Hunter's own skills
    local Hn = Sim.New({ class = "hunter", viewR = 677, cap = 0, invuln = true })
    local own, other = Hn.wlist[1], Sim.AddWeapon(Hn, "frostbolt")
    Hn.ult = C.ULT.max; Sim.Ult(Hn)
    assert(Sim.Haste(Hn, own) < Hn.p.haste * 0.5 and Sim.Haste(Hn, other) == Hn.p.haste, "Rapid Fire: Hunter skills only")
    print("ultimate rules ok: roots (elite half, boss slowed), Tranquility heal, Time Warp and Rapid Fire cooldowns")
  end
  -- legendaries: none before 4:00; a boss chest always offers one; Leave = the normal upgrades; Take = the legendary
  S = startClass("paladin")
  S.invuln = true
  play(30)
  Sim.DropItem(S, "chest", S.p.x, S.p.y, 1)
  tick(dt)
  assert(mode() == "chest" and not S.legendOffer, "no legendary before 4:00")
  key("SPACE", true); key("SPACE", true)
  S.t = 300
  local it = Sim.DropItem(S, "chest", S.p.x, S.p.y, 1); it.boss = true
  tick(dt)
  assert(mode() == "chest" and S.legendOffer, "the Frost Lich's chest offers a legendary")
  local ch = UI.panels.chest
  assert(ch.leave._shown and ch.open._text == "Take (SPACE)" and ch.title._text:find("Legendary", 1, true), "Take / Leave on the chest screen")
  assert(ch.cards[1]._shown and ch.cards[1].desc._text == C.LegendText(C.LEGEND_BY_ID[S.legendOffer]), "the offer card shows the effect")
  assert(played[SOUNDKIT.UI_LEGENDARY_LOOT_TOAST], "legendary offer sound")
  do -- the two buttons sit side by side, inside the panel
    local o, l = ch.open._pt, ch.leave._pt
    assert(o[4] + 100 <= l[4] - 100 + 1 and math.abs(o[4]) + 100 <= 500 and math.abs(l[4]) + 100 <= 500, "Take and Leave overlap")
  end
  local picks0 = S.picks or 0
  key("L", true)
  assert(not S.legendOffer and #S.legends == 0 and S.chestN == 0 and S.chestRewards and S.chestRewards[1].kind ~= "legend", "Leave gives the normal upgrades")
  assert(not ch.leave._shown, "Leave button hidden after leaving")
  key("SPACE", true); key("SPACE", true)
  assert(mode() == "play", "back to play after Leave")
  local seen = {}
  for n = 1, 2 do
    it = Sim.DropItem(S, "chest", S.p.x, S.p.y, 3); it.boss = true
    tick(dt)
    local id = S.legendOffer
    assert(mode() == "chest" and id and not seen[id], "offer " .. n .. " (never one already held)")
    seen[id] = true
    local nL = played[SOUNDKIT.UI_RUNECARVING_SELECT_LEGENDARY_POWER] or 0
    key("SPACE", true)
    assert(S.legends[n] == id and S.legend[id] and S.chestN == 0, "SPACE takes the legendary")
    assert(S.chestRewards[1].kind == "legend" and ch.cards[1]._shown, "the legendary card on the chest screen")
    assert((played[SOUNDKIT.UI_RUNECARVING_SELECT_LEGENDARY_POWER] or 0) == nL + 1, "legendary sound")
    key("SPACE", true)
    assert(mode() == "play", "closed")
    play(2)
    assert(UI.legendSlots[n]._shown and UI.legendSlots[n].icon._tex == C.LEGEND_BY_ID[id].icon, "HUD legendary slot " .. n)
  end
  it = Sim.DropItem(S, "chest", S.p.x, S.p.y, 1); it.boss = true
  tick(dt)
  assert(mode() == "chest" and not S.legendOffer, "no offer with both slots full")
  key("SPACE", true); key("SPACE", true)
  local tally = table.concat(UI.BuildTally(S), "\n")
  assert(tally:find("Legendaries", 1, true), "the build tally lists the legendaries")
  -- save / load keeps the dash cooldown, the charge and the legendaries
  play(5)
  if mode() ~= "play" then play(5) end
  S.ult, S.dashCd = 57, 2.5
  key("F6", true)
  local sv = ns.db.save
  assert(sv and sv.v == 4 and #sv.legends == 2 and math.abs(sv.ult - 57) < 1e-6 and math.abs(sv.dashCd - 2.5) < 1e-6, "save v4 fields")
  key("F9", true)
  local S2 = ns.State()
  assert(S2 ~= S and S2.legends[1] == S.legends[1] and S2.legends[2] == S.legends[2] and math.abs(S2.ult - 57) < 1e-6, "load restores the legendaries and the charge")
  assert(math.abs(S2.p.might - S.p.might) < 1e-9 and S2.p.maxhp == S.p.maxhp and math.abs(S2.p.area - S.p.area) < 1e-9, "legendary stats after load")
  key("P", true)
  settle()
  -- every legendary's effect runs (two at a time), credited to a named source
  for i = 1, #C.LEGENDS, 2 do
    S = startClass(i <= 4 and "rogue" or "warlock")
    S.invuln = true
    S.p.hp = S.p.maxhp * 0.5
    for j = i, math.min(i + 1, #C.LEGENDS) do assert(Sim.AddLegend(S, C.LEGENDS[j].id), "add " .. C.LEGENDS[j].id) end
    for j = 1, 30 do Sim.SpawnEnemy(S, "ghoul", S.p.x + math.cos(j) * 150, S.p.y + math.sin(j) * 150, true) end
    for f = 1, 60 * 25 do
      tick(dt)
      local m = mode()
      if m == "levelup" then key("1", true) elseif m == "chest" then key("SPACE", true); key("SPACE", true) end
      if f % 90 == 0 then
        key("SPACE", true) -- dash (Warglaives)
        for j = 1, 6 do Sim.SpawnEnemy(S, "ghoul", S.p.x + math.cos(j + f) * 120, S.p.y + math.sin(j + f) * 120, true) end
      end
    end
    for j = i, math.min(i + 1, #C.LEGENDS) do
      local id = C.LEGENDS[j].id
      if id == "thunderfury" or id == "sulfuras" or id == "warglaives" or id == "frostmourne" then
        assert((S.dmgBy[id] or 0) > 0, id .. " should deal damage")
      end
    end
    for k in pairs(S.dmgBy) do assert(C.WEAPONS[k] or UI.SOURCES[k], "unknown damage source " .. k) end
    settle()
  end
  -- Val'anyr: heals become a shield, capped; the shield soaks a hit
  do
    local V = Sim.New({ class = "paladin", viewR = 677, cap = 0 })
    Sim.AddLegend(V, "valanyr")
    Sim.Heal(V, 1000)
    assert(math.abs(V.shield - V.p.maxhp * 0.3) < 1e-6, "shield capped at 30%")
    local hp = V.p.hp
    local b = Sim.SpawnEnemy(V, "brute", 5, 0, true)
    Sim.Step(V, 1 / 60, 0, 0)
    assert(V.p.hp == hp and V.shield < V.p.maxhp * 0.3, "the shield soaks the hit")
    -- Frostmourne: -15% base health; Atiesh within the area cap and cooldown floor; Thori'dal +1 bolt and pierce
    local F = Sim.New({ class = "mage", viewR = 677, cap = 0, meta = { area = 5 } })
    local hp0 = F.p.maxhp
    Sim.AddLegend(F, "frostmourne")
    assert(F.p.maxhp == hp0 - math.floor(C.CLASSES.mage.hp * 0.15 + 0.5), "Frostmourne health cut")
    for _ = 1, 5 do Sim.AddPassive(F, "area") end
    Sim.AddLegend(F, "atiesh")
    assert(F.p.area <= C.AREA_CAP + 1e-9, "Atiesh respects the area cap")
    assert(not Sim.AddLegend(F, "thoridal"), "only two slots")
    local T = Sim.New({ class = "mage", viewR = 677, cap = 0 })
    local fb = T.wlist[1]
    local n0 = Sim.Count(T, fb)
    Sim.AddLegend(T, "thoridal")
    assert(Sim.Count(T, fb) == n0 + 1, "Thori'dal +1 bolt")
    T.p.haste = 0.5
    Sim.AddLegend(T, "atiesh")
    assert(T.p.haste >= C.LIMIT_HASTE_FLOOR - 1e-9, "Atiesh respects the cooldown floor")
    -- Warglaives halve the dash cooldown
    local G = Sim.New({ class = "rogue", viewR = 677, cap = 0 })
    Sim.AddLegend(G, "warglaives")
    assert(Sim.Dash(G) and math.abs(G.dashCd - C.DASH.cd * C.LEGEND_BY_ID.warglaives.dashCd) < 1e-9, "Warglaives: shorter cooldown")
    assert(not Sim.Dash(G), "no dash during the cooldown")
    -- no dash, no ultimate outside play
    G.state = "levelup"; G.dashCd = 0; G.ult = C.ULT.max
    assert(not Sim.Dash(G) and not Sim.Ult(G), "dash/ultimate only in play")
  end
  -- E keeps going at the victory panel (the ultimate stays charged)
  S = startClass("paladin")
  S.invuln = true
  S.ult = C.ULT.max
  S.t = C.RUN_SECONDS - 0.01
  tick(dt)
  assert(mode() == "victory", "victory panel")
  key("E", true)
  assert(mode() == "play" and S.endless and S.ultN == 0 and S.ult == C.ULT.max, "E at the victory panel keeps going (no ultimate)")
  key("E", true)
  assert(S.ultN == 1, "then E fires the ultimate")
  settle()
  -- class cards name the ultimate
  key("C", true)
  for _, id in ipairs(C.VisibleClasses(ns.db)) do
    local b = UI.panels.title.cards[id]
    assert(b.ult and b.ult._text:find(C.CLASSES[id].ult.name, 1, true), id .. ": class card names the ultimate")
  end
  checkTitleLayout("0.7 class cards")
  print("legendaries ok: none before 4:00, boss chest offers, Leave = upgrades, Take x2, never a duplicate, slots full, HUD, tally, save v4, every effect, Val'anyr, caps; E at victory; class cards")
end

-- 0.7 QoL: music, settings panel, minimap radar, Evolution Codex, damage bars on the pause screen
do
  local UI, Sim, C, Radar = ns.UI, ns.Sim, ns.Content, ns.Radar
  local function mode() return select(2, ns.State()) end
  local function toTitle()
    if not frame._shown then try(SlashCmdList.AZEROTHSURVIVORS, "") end
    if UI.SubOpen() then UI.ShowSub(nil) end
    for _ = 1, 20 do
      local m = mode()
      if m == "title" then return end
      if m == "over" then key("C", true)
      elseif m == "levelup" then key("1", true)
      elseif m == "chest" then key("SPACE", true)
      elseif m == "victory" then key("C", true)
      elseif m == "play" then key("ESCAPE", true)
      elseif m == "pause" then key("Q", true) end
    end
    assert(mode() == "title", "could not reach the class screen, at " .. tostring(mode()))
  end
  local function play(n)
    for _ = 1, n do
      tick(dt)
      local m = mode()
      if m == "levelup" then key("1", true) elseif m == "chest" then key("SPACE", true); key("SPACE", true) end
    end
  end

  -- layout: rectangles from each region's last SetPoint, relative to the window (W x H); SetAllPoints = parent
  local W, H = 1200, 760
  local function textSize(r)
    local s = (r._text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local size, lines, longest = r._fsize or 12, 0, 0
    for line in (s .. "\n"):gmatch("(.-)\n") do
      local w = #line * size * 0.52
      local n = (r._w > 0 and w > r._w) and math.ceil(w / r._w) or 1
      lines = lines + n
      longest = math.max(longest, r._w > 0 and math.min(w, r._w) or w)
    end
    return (r._w > 0 and r._w or longest), lines * size * 1.2
  end
  local function frac(p)
    return p:match("LEFT") and 0 or (p:match("RIGHT") and 1 or 0.5), p:match("TOP") and 1 or (p:match("BOTTOM") and 0 or 0.5)
  end
  local rect
  rect = function(r)
    if r == frame then return 0, 0, W, H end
    local pt = r._pt
    if not pt then return rect(r._parent) end
    local w, h = r._w, r._h
    if r._kind == "FontString" then w, h = textSize(r) end
    local rx, ry, rw, rh = rect(pt[2] or r._parent)
    local ax, ay = frac(pt[3])
    local px, py = frac(pt[1])
    return rx + rw * ax + pt[4] - w * px, ry + rh * ay + pt[5] - h * py, w, h
  end
  local function box(r, name) local x, y, w, h = rect(r); return { r = r, x = x, y = y, w = w, h = h, name = name or r._text or r._kind } end
  local function overlap(a, b) return a.x < b.x + b.w - 1 and b.x < a.x + a.w - 1 and a.y < b.y + b.h - 1 and b.y < a.y + a.h - 1 end
  local function inside(a, b) return a.x >= b.x - 0.5 and a.y >= b.y - 0.5 and a.x + a.w <= b.x + b.w + 0.5 and a.y + a.h <= b.y + b.h + 0.5 end
  local function desc(b) return string.format("%s (%.0f,%.0f %.0fx%.0f)", tostring(b.name):sub(1, 32), b.x, b.y, b.w, b.h) end
  -- every box inside `outer`, none overlapping
  local function check(label, boxes, outer)
    for i, a in ipairs(boxes) do
      assert(inside(a, outer), label .. ": " .. desc(a) .. " leaves " .. desc(outer))
      for j = i + 1, #boxes do assert(not overlap(a, boxes[j]), label .. ": " .. desc(a) .. " overlaps " .. desc(boxes[j])) end
    end
    return #boxes
  end
  local SIZES = { { 1200, 760, "default 1200x760" }, { 1000, 700, "minimum 1000x700" } }
  local function atSizes(f) for _, sz in ipairs(SIZES) do W, H = sz[1], sz[2]; f(sz[3]) end; W, H = 1200, 760 end

  ---------------------------------------------------------------- music
  toTitle()
  try(SlashCmdList.AZEROTHSURVIVORS, "") -- close
  assert(not frame._shown, "window closed")
  assert(ns.db.music == true, "music defaults on")
  local T = ns.Music.TRACKS
  local function last() return music[#music] end
  local n0 = #music
  try(SlashCmdList.AZEROTHSURVIVORS, "")
  assert(mode() == "title" and last() == T.menu, "menu music on the class screen: " .. tostring(last()))
  for _ = 1, 30 do tick(dt) end
  assert(#music == n0 + 1, "the track is not restarted every frame")
  key("1", true)
  assert(mode() == "play" and last() == T.battle, "battle music in a run")
  local S = ns.State()
  S.invuln = true
  key("ESCAPE", true); tick(dt)
  assert(mode() == "pause" and last() == T.battle, "pausing keeps the battle music")
  key("ESCAPE", true); tick(dt)
  local boss = Sim.SpawnEnemy(S, "boss", S.p.x + 300, S.p.y, true)
  tick(dt)
  assert(last() == T.boss, "boss music while the Frost Lich lives")
  Sim.Damage(S, boss, 1e9); play(2)
  assert(last() == T.battle, "battle music again after the boss")
  fireAll("PLAYER_REGEN_DISABLED"); _G.__inCombat = true
  tick(dt)
  assert(last() == "stop", "real combat stops the music (zone music returns)")
  local nC = #music
  tick(dt); assert(#music == nC, "no music while in combat")
  _G.__inCombat = false; fireAll("PLAYER_REGEN_ENABLED"); tick(dt)
  assert(last() == T.battle, "battle music back after combat")
  try(SlashCmdList.AZEROTHSURVIVORS, "") -- close
  assert(last() == "stop", "closing the window stops the music")
  try(SlashCmdList.AZEROTHSURVIVORS, ""); tick(dt)
  assert(last() == T.battle, "reopening a paused run: battle music")
  -- the flight landing guard closes through PutAway: stopped too
  ns.PutAway()
  assert(not frame._shown and last() == "stop", "put away for a landing: music stopped")
  try(SlashCmdList.AZEROTHSURVIVORS, ""); tick(dt)
  try(SlashCmdList.AZEROTHSURVIVORS, "music")
  assert(ns.db.music == false and last() == "stop", "/azs music off stops it")
  local nOff = #music
  toTitle(); for _ = 1, 10 do tick(dt) end
  assert(#music == nOff, "no music while off")
  try(SlashCmdList.AZEROTHSURVIVORS, "music")
  assert(ns.db.music == true and last() == T.menu, "/azs music on: the class screen's track")
  local evOver = false
  key("1", true); S = ns.State(); key("ESCAPE", true); key("Q", true); tick(dt)
  assert(mode() == "over" and last() == T.menu, "results screen: menu music")
  print(string.format("music ok: menu %d, battle %d, boss %d; stops on close, combat, put-away and off; %d calls", T.menu, T.battle, T.boss, #music))

  ---------------------------------------------------------------- settings: same fields as the slash commands
  toTitle()
  UI.panels.title.tabs.settings:Click()
  local sp = UI.subs.settings
  assert(UI.SubOpen() == "settings" and sp._shown, "Settings tab opens the panel")
  local SLASH = { music = "music", sound = "sound", numbers = "numbers", anim = "anim", radar = "radar", flightOffer = "flight" }
  for _, r in ipairs(sp.rows) do
    local f = r.key
    assert(SLASH[f], "setting without a slash command: " .. f)
    local v0 = ns.db[f]
    assert(r.check._checked == v0, f .. ": check shows the db value")
    r.check:Click()
    assert(ns.db[f] == not v0 and r.check._checked == ns.db[f], f .. ": the check flips db." .. f)
    try(SlashCmdList.AZEROTHSURVIVORS, SLASH[f])
    assert(ns.db[f] == v0 and r.check._checked == v0, f .. ": /azs " .. SLASH[f] .. " flips it back and the panel follows")
  end
  local sl = sp.scale.slider
  local s0 = ns.db.scale
  sl._scripts.OnValueChanged(sl, 0.8, true)
  assert(ns.db.scale == s0, "scale applies on release, not mid-drag")
  sl._scripts.OnMouseUp(sl)
  assert(math.abs(ns.db.scale - 0.8) < 1e-9 and sp.scale.val._text == "0.80", "slider sets db.scale")
  sp.scale.plus:Click()
  assert(math.abs(ns.db.scale - 0.85) < 1e-9, "+ steps 0.05")
  try(SlashCmdList.AZEROTHSURVIVORS, "scale 1")
  UI.RefreshSettings()
  assert(ns.db.scale == 1 and sp.scale.val._text == "1.00", "/azs scale and the slider share db.scale")
  sl._scripts.OnValueChanged(sl, 0.3, true); sl._scripts.OnMouseUp(sl)
  assert(math.abs(ns.db.scale - UI.SCALE_MIN) < 1e-9, "slider clamps to 0.6")
  try(SlashCmdList.AZEROTHSURVIVORS, "scale 1")
  frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 40, -40)
  sp.reset:Click()
  assert(frame._pt[1] == "CENTER", "Reset window position")
  frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 40, -40)
  try(SlashCmdList.AZEROTHSURVIVORS, "reset")
  assert(frame._pt[1] == "CENTER", "/azs reset")
  -- layout: every row's parts inside it, rows inside the panel and above Back, at both window sizes
  atSizes(function(label)
    local pb = box(sp)
    local list = {}
    for _, r in ipairs(sp.rows) do
      local rb = box(r, r.key)
      list[#list + 1] = rb
      check("settings " .. r.key .. " (" .. label .. ")", { box(r.name), box(r.desc), box(r.check, "check") }, rb)
    end
    local sc = sp.scale
    local scb = box(sc, "scale row")
    list[#list + 1] = scb
    check("settings scale (" .. label .. ")", { box(sc.name), box(sc.minus, "-"), box(sc.slider, "slider"), box(sc.plus, "+"), box(sc.val) }, scb)
    list[#list + 1] = box(sp.reset, "reset")
    list[#list + 1] = box(sp.title)
    list[#list + 1] = box(sp.head)
    check("settings panel (" .. label .. ")", list, { x = pb.x, y = pb.y + 36, w = pb.w, h = pb.h - 36, name = "panel above Back" })
    assert(inside(pb, { x = 0, y = 0, w = W, h = H }), "settings panel leaves the window at " .. label)
  end)
  key("ESCAPE", true)
  assert(not UI.SubOpen() and mode() == "title", "ESC closes the settings panel")
  -- the gear button in the title bar: pauses a run and opens the panel over the pause screen
  key("1", true)
  assert(mode() == "play", "run for the gear button")
  frame.gearButton:Click()
  assert(mode() == "pause" and UI.SubOpen() == "settings" and sp._shown and UI.panels.pause._shown, "gear pauses and opens Settings")
  key("ESCAPE", true)
  assert(mode() == "pause" and not UI.SubOpen(), "ESC closes the panel first, the run stays paused")
  frame.gearButton:Click(); frame.gearButton:Click()
  assert(not UI.SubOpen(), "the gear toggles the panel")
  try(SlashCmdList.AZEROTHSURVIVORS, "settings")
  assert(UI.SubOpen() == "settings", "/azs settings")
  key("ESCAPE", true); key("ESCAPE", true)
  assert(mode() == "play", "then ESC resumes")
  print(string.format("settings ok: %d toggles flip the slash commands' fields, scale slider 0.6-1.2, reset, gear button, layout at 1200x760 and 1000x700", #sp.rows))

  ---------------------------------------------------------------- pause screen: damage bars and build tally
  S = ns.State()
  S.invuln = true
  for _, id in ipairs(C.CLASSES[S.class].kit) do if not S.weapons[id] and #S.wlist < S.wslots then Sim.AddWeapon(S, id) end end
  for id in pairs(C.PASSIVES) do if #S.plist < C.PASSIVE_SLOTS and not S.passives[id] then Sim.AddPassive(S, id) end end
  for _ = 1, 4 do Sim.AddLimit(S, "might") end
  for j = 1, 12 do Sim.SpawnEnemy(S, "brute", S.p.x + math.cos(j) * 120, S.p.y + math.sin(j) * 120, true) end
  play(60 * 8)
  if mode() ~= "play" then play(1) end
  -- worst case for the merge: one extra tally line (legendaries) on top of the current ones
  local realTally = UI.BuildTally
  UI.BuildTally = function(s)
    local l = realTally(s)
    l[#l + 1] = "|cffffd100Legendaries|r  Thunderfury (hits chain lightning), Ashbringer (+20% damage, kills heal)"
    return l
  end
  key("ESCAPE", true)
  local pz = UI.panels.pause
  assert(mode() == "pause" and pz._shown, "paused")
  local nDmg = 0
  for id, a in pairs(S.dmgBy) do if a >= 1 then nDmg = nDmg + 1 end end
  local shownRows = 0
  for _, r in ipairs(pz.rows) do if r._shown then shownRows = shownRows + 1 end end
  assert(nDmg > 0 and shownRows == math.min(nDmg, #pz.rows) and pz.dmgHead._shown, "pause shows the damage rows: " .. shownRows .. " of " .. nDmg)
  -- same order and colours as the results screen
  UI.FillDamage(UI.panels.over.rows, nil, S)
  for i, r in ipairs(pz.rows) do
    local o = UI.panels.over.rows[i]
    assert(r._shown == o._shown and (not r._shown or (r.name._text == o.name._text and r.icon._tex == o.icon._tex)), "pause row " .. i .. " matches the results row")
  end
  assert(pz.build._text:find("Skills", 1, true) and pz.build._text:find("Stats", 1, true) and pz.build._text:find("Limit Break", 1, true), "pause shows the build tally")
  assert(pz.sub._text:find("resume", 1, true), "pause keeps the keys line")
  atSizes(function(label)
    local list = { box(pz.title), box(pz.sub), box(pz.dmgHead) }
    for i, r in ipairs(pz.rows) do if r._shown then list[#list + 1] = box(r, "damage row " .. i) end end
    list[#list + 1] = box(pz.build, "build tally")
    check("pause (" .. label .. ")", list, { x = 0, y = 0, w = W, h = H, name = "window" })
  end)
  -- a reason line (combat / loaded save) still fits
  UI.Pause("|cffff4040You are in combat!|r  The game resumes control after combat.", S)
  atSizes(function(label)
    local list = { box(pz.title), box(pz.sub), box(pz.dmgHead) }
    for i, r in ipairs(pz.rows) do if r._shown then list[#list + 1] = box(r, "damage row " .. i) end end
    list[#list + 1] = box(pz.build, "build tally")
    check("pause with a reason (" .. label .. ")", list, { x = 0, y = 0, w = W, h = H, name = "window" })
  end)
  UI.BuildTally = realTally
  key("ESCAPE", true)
  print(string.format("pause ok: %d damage rows like the results screen, build tally (+1 extra line), no overlaps at 1200x760 and 1000x700", shownRows))

  ---------------------------------------------------------------- minimap radar
  assert(mode() == "play" and ns.db.radar, "radar run")
  play(2)
  assert(Radar.root._shown, "radar shown in play")
  local u0 = Radar.updates
  for _ = 1, 60 do tick(1 / 60) end
  local per = Radar.updates - u0
  assert(per >= 9 and per <= 11, "radar updates about every 0.1 s: " .. per .. " in 1 s")
  -- clear the field, then one of each
  for i = 1, S.nE do S.enemies[i].dead = true end
  for i = 1, S.nI do S.items[i].dead = true end
  play(1)
  local far = Sim.SpawnEnemy(S, "elite", S.p.x + 5000, S.p.y, true); far.root = 1e9
  local gob = Sim.SpawnEnemy(S, "goblin", S.p.x - 200, S.p.y + 100, true); gob.root = 1e9
  local brz = Sim.SpawnEnemy(S, "brazier", S.p.x, S.p.y - 300, true)
  local bs = Sim.SpawnEnemy(S, "boss", S.p.x, S.p.y + 9000, true); bs.root = 1e9
  Sim.DropItem(S, "chest", S.p.x + 400, S.p.y + 400, 1)
  S.arena = { x = S.p.x, y = S.p.y, r = 600 }
  for _ = 1, 8 do tick(1 / 60) end
  local seen = {}
  for i = 1, Radar.nDots do
    local d = Radar.dots[i]
    seen[d.style] = seen[d.style] or {}
    table.insert(seen[d.style], d)
    assert(math.sqrt(d.dx * d.dx + d.dy * d.dy) <= Radar.RIM + 1e-6, "dot outside the rim")
  end
  for _, st in ipairs({ "elite", "goblin", "brazier", "boss", "chest", "arena" }) do assert(seen[st], "radar shows " .. st) end
  local e1 = seen.elite[1]
  assert(math.abs(e1.dx - Radar.RIM) < 0.01 and math.abs(e1.dy) < 1 and e1.clamped, "a far elite is clamped to the rim on its side")
  local b1 = seen.boss[1]
  assert(b1.clamped and b1.dy > Radar.RIM - 1e-6, "the boss far above: clamped at the top")
  assert(not seen.goblin[1].clamped and seen.goblin[1].dx < 0 and seen.goblin[1].dy > 0, "goblin up-left, inside")
  assert(#seen.arena == 16, "arena ring: 16 points")
  S.arena = nil
  for i = Radar.nDots + 1, #Radar.dots do assert(not Radar.dots[i]._shown, "pooled dots beyond the count are hidden") end
  local pool = #Radar.dots
  for _ = 1, 30 do tick(1 / 60) end
  assert(#Radar.dots == pool, "no new textures while the scene stays the same")
  -- layout: inside the window, clear of the kills / gold / mode lines, the boss bar, skill slots and Limit Break
  atSizes(function(label)
    local rb = box(Radar.root, "radar")
    assert(inside(rb, { x = 0, y = 0, w = W, h = H }), "radar leaves the window at " .. label)
    -- every HUD region, shown or not (skill slots fill up), the right-hand lines at their longest
    local others = {}
    for _, c in ipairs(UI.hud._children) do
      if c._pt and c ~= Radar.root then
        if c._kind == "FontString" then
          if c._pt[1]:match("RIGHT") then c._text = "Ascension 10   Endless" end
          if (c._text or "") ~= "" then others[#others + 1] = box(c) end
        else
          others[#others + 1] = box(c, c._kind .. " " .. (c._w or 0) .. "x" .. (c._h or 0))
        end
      end
    end
    assert(#others >= 10, "found the HUD regions: " .. #others)
    for _, o in ipairs(others) do
      if o.w > 0 and o.h > 0 and o.w < W - 1 then -- the full-width XP bar is above the radar by its own check
        assert(not overlap(rb, o), "radar overlaps the HUD at " .. label .. ": " .. desc(o) .. " and " .. desc(rb))
      end
    end
    assert(rb.y + rb.h <= H - 62, "radar below the right-hand HUD lines")
  end)
  try(SlashCmdList.AZEROTHSURVIVORS, "radar")
  tick(dt)
  assert(not ns.db.radar and not Radar.root._shown, "/azs radar hides it")
  try(SlashCmdList.AZEROTHSURVIVORS, "radar"); tick(dt)
  assert(Radar.root._shown, "and shows it again")
  print(string.format("radar ok: %d updates/s, chest goblin brazier elite boss arena dots, far ones clamped to the rim, %d pooled dots, top-right below the HUD lines at 1200x760 and 1000x700", per, pool))

  ---------------------------------------------------------------- Evolution Codex
  assert(next(ns.db.codex), "earlier chest evolutions were recorded in db.codex")
  ns.db.codex = {} -- an existing player: starts empty
  local unl = ns.db.unlockedDK
  ns.db.unlockedDK = false
  toTitle()
  UI.panels.title.tabs.codex:Click()
  local cp = UI.subs.codex
  assert(UI.SubOpen() == "codex" and cp._shown, "Codex tab opens the panel")
  local nVisible = #C.CodexRecipes(ns.db)
  assert(cp.total == nVisible and cp.got == 0 and cp.head._text:find("0 / " .. nVisible, 1, true), "0 / n discovered: " .. cp.head._text)
  for _, r in ipairs(cp.rows) do
    if r._shown then
      assert(r.result._text:find("???", 1, true), "undiscovered rows read ???")
      assert(C.SkillOwner(r.id) ~= "deathknight", "hidden-class recipe shown before the unlock")
    end
  end
  local function layoutCodex(label)
    atSizes(function(sz)
      local pb = box(cp)
      assert(inside(pb, { x = 0, y = 0, w = W, h = H }), "codex leaves the window")
      local list = { box(cp.title), box(cp.head) }
      for i, r in ipairs(cp.rows) do
        if r._shown then
          local rb = box(r, r.id)
          list[#list + 1] = rb
          check("codex row " .. r.id .. " (" .. label .. ", " .. sz .. ")", { box(r.base, "base"), box(r.pas, "passive"), box(r.arrow), box(r.evo, "evo"), box(r.name), box(r.result) }, rb)
        end
      end
      check("codex (" .. label .. ", " .. sz .. ")", list, { x = pb.x, y = pb.y + 36, w = pb.w, h = pb.h - 36, name = "panel above Back" })
    end)
  end
  layoutCodex("hidden class locked")
  key("ESCAPE", true)
  -- a chest evolution in a live run records it
  key("1", true)
  S = ns.State()
  S.invuln = true
  local rc
  for _, x in ipairs(C.EVOLUTIONS) do if x.weapon == S.wlist[1].id then rc = x end end
  while S.weapons[rc.weapon].level < C.MAX_WEAPON_LEVEL do Sim.LevelWeapon(S, rc.weapon) end
  if not S.passives[rc.passive] then Sim.AddPassive(S, rc.passive) end
  Sim.DropItem(S, "chest", S.p.x, S.p.y, 1)
  tick(dt)
  assert(mode() == "chest", "chest for the codex evolution")
  key("SPACE", true)
  assert(S.weapons[rc.into] and ns.db.codex[rc.into] == true, "evolving records db.codex[" .. rc.into .. "]")
  key("SPACE", true)
  toTitle()
  UI.panels.title.tabs.codex:Click()
  assert(cp.got == 1 and cp.head._text:find("1 / " .. nVisible, 1, true), "1 discovered")
  local found
  for _, r in ipairs(cp.rows) do if r._shown and r.id == rc.into then found = r end end
  assert(found and found.result._text:find(C.WEAPONS[rc.into].name, 1, true), "the discovered row names the evolution")
  key("ESCAPE", true)
  -- the stress test does not count
  -- hidden class unlocked: its recipes join
  ns.db.unlockedDK = true
  UI.panels.title.tabs.codex:Click()
  local nAll = #C.CodexRecipes(ns.db)
  assert(nAll > nVisible and cp.total == nAll, "hidden-class recipes after the unlock: " .. nVisible .. " -> " .. nAll)
  local dkRows = 0
  for _, r in ipairs(cp.rows) do if r._shown and C.SkillOwner(r.id) == "deathknight" then dkRows = dkRows + 1 end end
  assert(dkRows == #C.CLASSES.deathknight.kit, "every hidden-class recipe shows: " .. dkRows)
  layoutCodex("hidden class unlocked")
  key("ESCAPE", true)
  ns.db.unlockedDK = unl
  -- title screen with the two new buttons, every optional widget shown
  ns.db.asc.paladin = math.max(ns.db.asc.paladin or 0, 3); ns.db.ascSel.paladin = 2
  ns.db.unlockedDK = true
  UI.TitleBest(ns.db, "paladin")
  UI.panels.title.cont:Show(); UI.panels.title.cont:SetText("Continue saved Death Knight run (09:59, level 63)   F9")
  checkTitleLayout("Codex + Settings buttons, 7 classes, Ascension, Continue")
  ns.db.unlockedDK = unl; ns.db.ascSel = {}
  UI.TitleBest(ns.db, ns.db.class)
  print(string.format("codex ok: empty start, 0/%d, chest evolution recorded, ??? until found, %d with the hidden class, layout at 1200x760 and 1000x700", nVisible, nAll))
end
try(SlashCmdList.AZEROTHSURVIVORS, "stress 600")
for _ = 1, 600 do tick(dt) end
try(SlashCmdList.AZEROTHSURVIVORS, "")
key("ESCAPE", true)

for c, b in pairs(ns.db.bestByClass or {}) do print(string.format("best %s: t=%.0f level=%d kills=%d", c, b.t, b.level, b.kills)) end
print("runs=" .. ns.db.runs)
print(string.format("errors=%d  SetPoint calls=%d  unknown-API calls: %s", errors, calls.SetPoint or 0,
  (function() local t = {} for k, v in pairs(calls) do if k ~= "SetPoint" then t[#t + 1] = k end end table.sort(t) return table.concat(t, " ") end)()))
os.exit(errors == 0 and 0 or 1)
