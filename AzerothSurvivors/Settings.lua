-- Scourge Survivors: music and the settings panel (0.7).
local _, ns = ...
local UI = ns.UI

---------------------------------------------------------------------------
-- music: WoW's own music files by FileDataID (PlayMusic dropped file paths in 8.2). Each id was checked against
-- the community listfile (github.com/wowdev/wow-listfile). PlayMusic loops the file and fades the zone music out;
-- StopMusic brings the zone music back. No CVar is touched: the game's own music volume/switch still applies.
---------------------------------------------------------------------------
local Music = {}
ns.Music = Music
Music.TRACKS = {
  menu   = 53486, -- sound/music/zonemusic/evilforest/dayevilforest01.mp3 (Tirisfal Glades)
  battle = 53593, -- sound/music/zonemusic/naxxramas/naxxramasabominationwing1.mp3 (Naxxramas)
  boss   = 53602, -- sound/music/zonemusic/naxxramas/naxxramaskelthuzad1.mp3 (Kel'Thuzad: while the Frost Lich lives)
}
Music.current = nil -- the track key playing now (nil: ours is stopped, the zone music plays)

-- play `want` (a TRACKS key) or stop with nil; does nothing when that is already the case
function Music.Set(want)
  if want == Music.current then return end
  if want and Music.TRACKS[want] then
    if PlayMusic then pcall(PlayMusic, Music.TRACKS[want]) end
    Music.current = want
  else
    if Music.current and StopMusic then pcall(StopMusic) end
    Music.current = nil
  end
end

function Music.Stop() Music.Set(nil) end

---------------------------------------------------------------------------
-- settings panel: same db fields as the slash commands (ns.Toggle / ns.SetScale / ns.ResetPosition in Main)
---------------------------------------------------------------------------
UI.SETTINGS = {
  { key = "music",       name = "Music",                    desc = "Tirisfal music on the class screen, Naxxramas in a run.  /azs music" },
  { key = "sound",       name = "Sound effects",            desc = "Level-ups, chests, hits, pickups.  /azs sound" },
  { key = "numbers",     name = "Damage numbers",           desc = "Numbers over enemies you hit.  /azs numbers" },
  { key = "anim",        name = "Animations",               desc = "Enemies bob, sway and flap as they move.  /azs anim" },
  { key = "radar",       name = "Minimap",                  desc = "Radar in the corner: chests, goblin, braziers, elites, boss.  /azs radar" },
  { key = "flightOffer", name = "Offer to play on flights", desc = "A card on long flights asks if you want to play.  /azs flight" },
}
UI.SET_W, UI.SET_H, UI.SET_ROW_H = 560, 470, 44
UI.SCALE_MIN, UI.SCALE_MAX, UI.SCALE_STEP = 0.6, 1.2, 0.05

function UI.InitSettings(frame)
  -- parented to the window (not the class screen) so the gear button can open it over the pause screen too
  local p = UI.SubPanel(frame, "settings", "Settings", UI.SET_W, UI.SET_H, frame:GetFrameLevel() + 35)
  p.head:SetText("Kept with your saved progress. Each setting also has its slash command.")
  local RH = UI.SET_ROW_H
  for i, s in ipairs(UI.SETTINGS) do
    local r = CreateFrame("Frame", nil, p)
    r:SetSize(UI.SET_W - 40, RH - 4)
    r:SetPoint("TOP", 0, -64 - (i - 1) * RH)
    r.name = r:CreateFontString(nil, "OVERLAY")
    r.name:SetFont(STANDARD_TEXT_FONT, 14, "OUTLINE")
    r.name:SetPoint("TOPLEFT", 6, -2)
    r.name:SetText(s.name)
    r.desc = r:CreateFontString(nil, "OVERLAY")
    r.desc:SetFont(STANDARD_TEXT_FONT, 10, "")
    r.desc:SetPoint("TOPLEFT", 6, -21)
    r.desc:SetWidth(UI.SET_W - 120)
    r.desc:SetJustifyH("LEFT")
    r.desc:SetTextColor(0.75, 0.75, 0.75)
    r.desc:SetText(s.desc)
    r.check = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate")
    r.check:SetSize(30, 30)
    r.check:SetPoint("RIGHT", -6, 0)
    r.check:SetScript("OnClick", function(self)
      self:SetChecked(ns.Toggle(s.key))
      ns.Sfx("click")
    end)
    r.key = s.key
    p.rows[i] = r
  end
  -- window scale: - [slider] +  (0.6 - 1.2, the same clamp as /azs scale)
  local top = -64 - #UI.SETTINGS * RH - 6
  local sc = CreateFrame("Frame", nil, p)
  sc:SetSize(UI.SET_W - 40, 40)
  sc:SetPoint("TOP", 0, top)
  sc.name = sc:CreateFontString(nil, "OVERLAY")
  sc.name:SetFont(STANDARD_TEXT_FONT, 14, "OUTLINE")
  sc.name:SetPoint("LEFT", 6, 0)
  sc.name:SetText("Window scale")
  sc.minus = CreateFrame("Button", nil, sc, "UIPanelButtonTemplate")
  sc.minus:SetSize(24, 20)
  sc.minus:SetPoint("LEFT", 150, 0)
  sc.minus:SetText("-")
  sc.minus:SetScript("OnClick", function() UI.SettingsScale((ns.db.scale or 1) - UI.SCALE_STEP) end)
  local sl = CreateFrame("Slider", nil, sc)
  sl:SetOrientation("HORIZONTAL")
  sl:SetSize(200, 16)
  sl:SetPoint("LEFT", 182, 0)
  sl:SetMinMaxValues(UI.SCALE_MIN, UI.SCALE_MAX)
  sl:SetValueStep(UI.SCALE_STEP)
  if sl.SetObeyStepOnDrag then sl:SetObeyStepOnDrag(true) end
  sl:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
  local track = sl:CreateTexture(nil, "BACKGROUND")
  track:SetPoint("LEFT", 0, 0)
  track:SetSize(200, 6)
  track:SetColorTexture(0.25, 0.22, 0.15, 1)
  sl:EnableMouse(true)
  -- the value follows the drag; the window rescales on release (rescaling under the cursor mid-drag jumps)
  sl:SetScript("OnValueChanged", function(self, v)
    if self.syncing then return end
    self.pending = v
    sc.val:SetText(string.format("%.2f", v))
  end)
  sl:SetScript("OnMouseUp", function(self)
    if self.pending then local v = self.pending; self.pending = nil; UI.SettingsScale(v) end
  end)
  sc.slider = sl
  sc.plus = CreateFrame("Button", nil, sc, "UIPanelButtonTemplate")
  sc.plus:SetSize(24, 20)
  sc.plus:SetPoint("LEFT", 390, 0)
  sc.plus:SetText("+")
  sc.plus:SetScript("OnClick", function() UI.SettingsScale((ns.db.scale or 1) + UI.SCALE_STEP) end)
  sc.val = sc:CreateFontString(nil, "OVERLAY")
  sc.val:SetFont(STANDARD_TEXT_FONT, 13, "OUTLINE")
  sc.val:SetPoint("LEFT", 424, 0)
  sc.val:SetWidth(50)
  sc.val:SetJustifyH("LEFT")
  p.scale = sc
  local reset = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
  reset:SetSize(200, 24)
  reset:SetPoint("TOP", 0, top - 48)
  reset:SetText("Reset window position")
  reset:SetScript("OnClick", function() ns.ResetPosition(); ns.Sfx("click") end)
  p.reset = reset
  p.refresh = UI.RefreshSettings
  return p
end

function UI.SettingsScale(v)
  v = math.max(UI.SCALE_MIN, math.min(UI.SCALE_MAX, v))
  v = math.floor(v / UI.SCALE_STEP + 0.5) * UI.SCALE_STEP
  ns.SetScale(v)
  UI.RefreshSettings(UI.subs.settings, ns.db)
end

function UI.RefreshSettings(p, db)
  p = p or UI.subs.settings
  db = db or ns.db
  if not p or not db then return end
  for _, r in ipairs(p.rows) do r.check:SetChecked(db[r.key] and true or false) end
  local s = db.scale or 1
  local sl = p.scale.slider
  sl.syncing = true
  sl:SetValue(math.max(UI.SCALE_MIN, math.min(UI.SCALE_MAX, s)))
  sl.syncing = nil
  sl.pending = nil
  p.scale.val:SetText(string.format("%.2f", s))
end
