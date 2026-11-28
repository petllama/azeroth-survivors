-- Scourge Survivors: the Evolution Codex (0.7). Every evolution recipe; the result reads "???" until the player
-- has evolved it once (db.codex[evolved skill id] = true, set by Main's evolve hook). Recipes of a class that is
-- still hidden are left out (C.CodexRecipes).
local _, ns = ...
local C, UI = ns.Content, ns.UI
local floor = math.floor

UI.CODEX_W, UI.CODEX_COLS, UI.CODEX_COL_W, UI.CODEX_TOP, UI.CODEX_BOTTOM = 940, 3, 300, 62, 438

local function icon(r, size)
  local t = r:CreateTexture(nil, "ARTWORK")
  t:SetSize(size, size)
  t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  return t
end

function UI.InitCodex(t)
  local p = UI.SubPanel(t, "codex", "Evolution Codex", UI.CODEX_W)
  -- one row per recipe (hidden-class rows included; refresh hides what the player may not see yet)
  for i = 1, #(C.EVOLUTIONS or {}) do
    local r = CreateFrame("Frame", nil, p)
    r.base, r.pas, r.evo = icon(r, 26), icon(r, 26), icon(r, 26)
    r.arrow = r:CreateFontString(nil, "OVERLAY")
    r.arrow:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
    r.arrow:SetText(">")
    r.name = r:CreateFontString(nil, "OVERLAY")
    r.name:SetFont(STANDARD_TEXT_FONT, 10, "")
    r.name:SetJustifyH("LEFT")
    r.result = r:CreateFontString(nil, "OVERLAY")
    r.result:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
    r.result:SetJustifyH("LEFT")
    r:Hide()
    p.rows[i] = r
  end
  p.refresh = UI.RefreshCodex
  return p
end

-- discovered / total for the recipes this db may see
function UI.CodexCount(db)
  local got, list = 0, C.CodexRecipes(db)
  for _, rc in ipairs(list) do if db.codex and db.codex[rc.into] then got = got + 1 end end
  return got, #list
end

function UI.RefreshCodex(p, db)
  p = p or UI.subs.codex
  db = db or ns.db
  if not p or not db then return end
  local list = C.CodexRecipes(db)
  local cols = UI.CODEX_COLS
  local perCol = math.max(1, math.ceil(#list / cols))
  local h = math.min(40, floor((UI.CODEX_BOTTOM - UI.CODEX_TOP) / perCol))
  local s = h - 8
  local got = 0
  for i, r in ipairs(p.rows) do
    local rc = list[i]
    if rc then
      local col, ri = floor((i - 1) / perCol), (i - 1) % perCol
      r:ClearAllPoints()
      r:SetSize(UI.CODEX_COL_W - 6, h - 2)
      r:SetPoint("TOPLEFT", 14 + col * (UI.CODEX_COL_W + 4), -UI.CODEX_TOP - ri * h)
      for k, ic in ipairs({ r.base, r.pas }) do
        ic:SetSize(s, s); ic:ClearAllPoints(); ic:SetPoint("LEFT", 2 + (k - 1) * (s + 2), 0)
      end
      r.arrow:ClearAllPoints(); r.arrow:SetPoint("LEFT", 2 + 2 * (s + 2) + 2, 0)
      r.evo:SetSize(s, s); r.evo:ClearAllPoints(); r.evo:SetPoint("LEFT", 2 + 2 * (s + 2) + 16, 0)
      local textX = 2 + 3 * (s + 2) + 20
      local tw = UI.CODEX_COL_W - 6 - textX - 4
      r.name:ClearAllPoints(); r.name:SetPoint("TOPLEFT", textX, -1); r.name:SetWidth(tw)
      r.result:ClearAllPoints(); r.result:SetPoint("BOTTOMLEFT", textX, 1); r.result:SetWidth(tw)
      local base, pas, evo = C.WEAPONS[rc.weapon], C.PASSIVES[rc.passive], C.WEAPONS[rc.into]
      local known = db.codex and db.codex[rc.into] and true or false
      if known then got = got + 1 end
      r.base:SetTexture(base.icon)
      r.pas:SetTexture(pas.icon)
      r.name:SetText(base.name .. " + " .. pas.name)
      r.name:SetTextColor(known and 0.9 or 0.6, known and 0.9 or 0.6, known and 0.9 or 0.6)
      if known then
        r.evo:SetTexture(evo.icon)
        r.evo:SetDesaturated(false)
        r.result:SetText("|cffffd100" .. evo.name .. "|r")
      else
        r.evo:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        r.evo:SetDesaturated(true)
        r.result:SetText("|cff888888???|r")
      end
      r.id = rc.into
      r:Show()
    else
      r.id = nil
      r:Hide()
    end
  end
  p.head:SetText(string.format("|cffffd100%d / %d|r discovered.  A skill at level %d plus its passive evolves when you open a chest.",
    got, #list, C.MAX_WEAPON_LEVEL or 6))
  p.got, p.total = got, #list
end
