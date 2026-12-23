-- StrangerBuff: options window (opened from the box's gear, the minimap button,
-- the addon compartment, or Esc > Options > AddOns). Only uses basic templates.
local ADDON, ns = ...

local W, H = 500, 860
local f = CreateFrame("Frame", "StrangerBuffOptions", UIParent)
f:SetSize(W, H)
f:SetPoint("CENTER")
f:SetFrameStrata("DIALOG")
f:SetScale(0.88) -- tall window: keep it on screen at any UI scale
f:SetClampedToScreen(true)
f:EnableMouse(true)
f:SetMovable(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", f.StopMovingOrSizing)
f:Hide()
tinsert(UISpecialFrames, "StrangerBuffOptions") -- Esc closes it

local bg = f:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(0.05, 0.05, 0.08, 0.95)
local border = f:CreateTexture(nil, "BORDER")
border:SetPoint("TOPLEFT")
border:SetPoint("TOPRIGHT")
border:SetHeight(28)
border:SetColorTexture(0.1, 0.3, 0.5, 0.9)

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 12, -7)
title:SetText("StrangerBuff")
local ver = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
ver:SetPoint("LEFT", title, "RIGHT", 8, 0)

local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", 0, 0)

-------------------------------------------------------------------------------
-- Widget helpers
-------------------------------------------------------------------------------
local widgets = {}   -- refreshers

local function Heading(text, x, y)
  local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  fs:SetPoint("TOPLEFT", x, y)
  fs:SetText(text)
  return fs
end

local function Check(parent, label, x, y, get, set, tip)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetPoint("TOPLEFT", x, y)
  local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  fs:SetPoint("LEFT", cb, "RIGHT", 2, 0)
  fs:SetText(label)
  cb.label = fs
  cb:SetScript("OnClick", function(self)
    set(self:GetChecked() and true or false)
    ns.ApplySettings()
  end)
  if tip then
    cb:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(label)
      GameTooltip:AddLine(tip, 1, 1, 1, true)
      GameTooltip:Show()
    end)
    cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  cb.refresh = function() cb:SetChecked(get() and true or false) end
  widgets[#widgets + 1] = cb
  return cb
end

-- Button that cycles through choices: { {value, label}, ... }
local function Cycle(label, x, y, choices, get, set)
  local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  fs:SetPoint("TOPLEFT", x, y - 5)
  fs:SetText(label)
  local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  b:SetSize(190, 22)
  b:SetPoint("TOPLEFT", x + 150, y)
  local function idx()
    local v = get()
    for i, c in ipairs(choices) do if c[1] == v then return i end end
    return 1
  end
  b:SetScript("OnClick", function()
    local i = idx() % #choices + 1
    set(choices[i][1])
    b:SetText(choices[i][2])
    ns.ApplySettings()
  end)
  b.refresh = function() b:SetText(choices[idx()][2]) end
  widgets[#widgets + 1] = b
  return b
end

-- [-] value [+]
local function Stepper(label, x, y, min, max, step, fmt, get, set)
  local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  fs:SetPoint("TOPLEFT", x, y - 5)
  fs:SetText(label)
  local minus = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  minus:SetSize(24, 22)
  minus:SetPoint("TOPLEFT", x + 150, y)
  minus:SetText("-")
  local val = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  val:SetPoint("LEFT", minus, "RIGHT", 8, 0)
  val:SetWidth(40)
  local plus = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  plus:SetSize(24, 22)
  plus:SetPoint("LEFT", val, "RIGHT", 8, 0)
  plus:SetText("+")
  local holder = {}
  holder.refresh = function() val:SetText(fmt:format(get())) end
  local function bump(d)
    local v = math.floor((get() + d) / step + 0.5) * step
    v = math.max(min, math.min(max, v))
    set(v)
    holder.refresh()
    ns.ApplySettings()
  end
  minus:SetScript("OnClick", function() bump(-step) end)
  plus:SetScript("OnClick", function() bump(step) end)
  widgets[#widgets + 1] = holder
  return holder
end

-------------------------------------------------------------------------------
-- Layout
-------------------------------------------------------------------------------
local db = function() return ns.db end
local y = -40

Heading("Buffs to give", 14, y)
local buffHint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
buffHint:SetPoint("TOPRIGHT", -16, y - 2)
buffHint:SetText("scroll for more")

-- Scrollable list: one row per buff this character knows.
local LIST_H, ROW_H = 150, 24
local scroll = CreateFrame("ScrollFrame", "StrangerBuffOptionsScroll", f, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 14, y - 18)
scroll:SetSize(W - 28 - 24, LIST_H)
local listBg = f:CreateTexture(nil, "BORDER")
listBg:SetPoint("TOPLEFT", scroll, -2, 2)
listBg:SetPoint("BOTTOMRIGHT", scroll, 24, -2)
listBg:SetColorTexture(0, 0, 0, 0.35)
local buffArea = CreateFrame("Frame", nil, scroll)
buffArea:SetSize(W - 28 - 24, LIST_H)
scroll:SetScrollChild(buffArea)

local buffRows = {} -- [family key] = { check =, mana =, scope =, note =, icon = }
local noBuffs = f:CreateFontString(nil, "OVERLAY", "GameFontDisable")
noBuffs:SetPoint("TOPLEFT", scroll, 6, -6)
noBuffs:SetWidth(W - 70)
noBuffs:SetJustifyH("LEFT")
noBuffs:SetText("This character doesn't know any buffs StrangerBuff handles yet. They appear here as you learn them.")

local SET_LABEL = {
  shamanshield = "one shield at a time",
  imbue = "one weapon imbue",
  magearmor = "one armor at a time",
  magemagic = "one at a time",
  lockarmor = "one armor at a time",
  aspect = "one aspect at a time",
  paladinaura = "one aura at a time",
  seal = "one seal at a time",
  stance = "the stance to be in",
  form = "the form to be in",
  pet = "one pet",
  tracking = "one tracking at a time",
  food = "one food buff",
  mhpoison = "main hand",
  ohpoison = "off hand",
}

local SCOPE_LABEL = { all = "Everyone", raid = "My raid", party = "My party", me = "Only me" }

-------------------------------------------------------------------------------
-- Paladin: which blessing each class gets. A small window with one row per
-- class and one icon per blessing I know. Click an icon to choose it, click it
-- again to go back to automatic.
-------------------------------------------------------------------------------
local CLASS_NAME = { WARRIOR = "Warrior", ROGUE = "Rogue", HUNTER = "Hunter", MAGE = "Mage", WARLOCK = "Warlock",
  PRIEST = "Priest", DRUID = "Druid", SHAMAN = "Shaman", PALADIN = "Paladin" }
local function ClassName(token)
  local n = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token]
  return (type(n) == "string" and n ~= "") and n or CLASS_NAME[token] or token
end

local BW, BROW, CELL = 450, 28, 26
local bless = CreateFrame("Frame", "StrangerBuffBlessings", f)
bless:SetSize(BW, 92 + #ns.BLESSING_CLASSES * BROW + 76)
bless:SetPoint("CENTER", f, "CENTER", 0, 80)
bless:SetFrameStrata("FULLSCREEN_DIALOG")
bless:SetClampedToScreen(true)
bless:EnableMouse(true)
bless:SetMovable(true)
bless:RegisterForDrag("LeftButton")
bless:SetScript("OnDragStart", bless.StartMoving)
bless:SetScript("OnDragStop", bless.StopMovingOrSizing)
bless:Hide()
ns.blessingFrame = bless
do
  local bbg = bless:CreateTexture(nil, "BACKGROUND")
  bbg:SetAllPoints()
  bbg:SetColorTexture(0.05, 0.05, 0.08, 0.98)
  local bar = bless:CreateTexture(nil, "BORDER")
  bar:SetPoint("TOPLEFT")
  bar:SetPoint("TOPRIGHT")
  bar:SetHeight(28)
  bar:SetColorTexture(0.1, 0.3, 0.5, 0.9)
  local t = bless:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  t:SetPoint("TOPLEFT", 12, -7)
  t:SetText("Blessings by class")
  local x = CreateFrame("Button", nil, bless, "UIPanelCloseButton")
  x:SetPoint("TOPRIGHT", 0, 0)
  local how = bless:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  how:SetPoint("TOPLEFT", 12, -38)
  how:SetWidth(BW - 24)
  how:SetJustifyH("LEFT")
  how:SetText("Click a blessing to give it to that class. Click it again to go back to automatic. The red cross means no blessing for that class.")
  local foot = bless:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  foot:SetPoint("BOTTOMLEFT", 12, 40)
  foot:SetWidth(BW - 24)
  foot:SetJustifyH("LEFT")
  foot:SetText("Automatic uses the blessings you ticked. A blessing chosen here is used for that class even if it isn't ticked. If another paladin already gave them that one, they get your next ticked blessing.")
end

bless.rows = {} -- [CLASS] = { label =, status =, none =, cells = { button per blessing } }

local function MakeCell(class)
  local b = CreateFrame("Button", nil, bless)
  b:SetSize(CELL - 6, CELL - 6)
  b.sel = b:CreateTexture(nil, "BACKGROUND")
  b.sel:SetPoint("TOPLEFT", -2, 2)
  b.sel:SetPoint("BOTTOMRIGHT", 2, -2)
  b.sel:SetColorTexture(1, 0.82, 0, 1)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints()
  b:SetScript("OnClick", function(self)
    -- Clicking the one already chosen goes back to automatic.
    local cur = ns.db.blessingFor[class]
    ns.db.blessingFor[class] = (cur ~= self.value) and self.value or nil
    ns.ApplySettings()
    bless.refresh()
  end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(self.tipTitle or "")
    GameTooltip:AddLine(self.tipText or "", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

function bless.refresh()
  for _, class in ipairs(ns.BLESSING_CLASSES) do
    local r = bless.rows[class]
    if r then
      local cur = ns.BlessingFor(class) -- nil when automatic, or when I no longer know the saved one
      local name
      for _, c in ipairs(r.cells) do
        local on = c:IsShown() and cur == c.value
        c.sel:SetShown(on)
        c.icon:SetAlpha(on and 1 or (cur and 0.25 or 0.55))
        if on then name = c.tipTitle end
      end
      r.none.sel:SetShown(cur == "none")
      r.none.icon:SetAlpha(cur == "none" and 1 or (cur and 0.25 or 0.55))
      if cur == "none" then
        r.status:SetText("|cffff6060no blessing|r")
      elseif name then
        r.status:SetText(name)
      else
        r.status:SetText("|cff909090automatic|r")
      end
    end
  end
end

local function BuildBlessings()
  local list = ns.KnownBlessings()
  for i, class in ipairs(ns.BLESSING_CLASSES) do
    local r = bless.rows[class]
    local top = -(74 + (i - 1) * BROW)
    if not r then
      r = { cells = {} }
      r.label = bless:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      r.label:SetPoint("TOPLEFT", 14, top - 4)
      r.label:SetText(ClassName(class))
      local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
      if c and c.r then r.label:SetTextColor(c.r, c.g, c.b) end
      r.status = bless:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      r.status:SetJustifyH("LEFT")
      r.none = MakeCell(class)
      r.none.value = "none"
      r.none.icon:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
      r.none.tipTitle = "No blessing"
      r.none.tipText = "Never bless a " .. ClassName(class) .. ". Click again for automatic."
      bless.rows[class] = r
    end
    for j, fam in ipairs(list) do
      local c = r.cells[j]
      if not c then
        c = MakeCell(class)
        c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.cells[j] = c
      end
      c.value = fam.key
      c.tipTitle = ns.FamilyName(fam)
      c.tipText = "Give this to every " .. ClassName(class) .. ". Click again for automatic."
      c.icon:SetTexture(ns.FamilyIcon(fam))
      c:ClearAllPoints()
      c:SetPoint("TOPLEFT", 100 + (j - 1) * CELL, top)
      c:Show()
    end
    for j = #list + 1, #r.cells do
      r.cells[j].value = nil
      r.cells[j]:Hide()
    end
    local x = 100 + #list * CELL + 8
    r.none:ClearAllPoints()
    r.none:SetPoint("TOPLEFT", x, top)
    r.status:ClearAllPoints()
    r.status:SetPoint("TOPLEFT", x + CELL + 6, top - 4)
  end
  bless.refresh()
end
bless:SetScript("OnShow", BuildBlessings)

local blessReset = CreateFrame("Button", nil, bless, "UIPanelButtonTemplate")
blessReset:SetSize(150, 22)
blessReset:SetPoint("BOTTOMLEFT", 12, 10)
blessReset:SetText("All automatic")
blessReset:SetScript("OnClick", function()
  for k in pairs(ns.db.blessingFor) do ns.db.blessingFor[k] = nil end
  ns.ApplySettings()
  bless.refresh()
end)
local blessDone = CreateFrame("Button", nil, bless, "UIPanelButtonTemplate")
blessDone:SetSize(80, 22)
blessDone:SetPoint("BOTTOMRIGHT", -12, 10)
blessDone:SetText("Done")
blessDone:SetScript("OnClick", function() bless:Hide() end)

-- Shown next to the "Buffs to give" heading, for a character who knows a blessing.
local blessBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
blessBtn:SetSize(150, 18)
blessBtn:SetPoint("TOPLEFT", 120, y + 3)
blessBtn:SetNormalFontObject("GameFontHighlightSmall")
blessBtn:SetHighlightFontObject("GameFontHighlightSmall")
blessBtn:SetText("Blessings by class")
blessBtn:SetScript("OnClick", function()
  if bless:IsShown() then bless:Hide() else bless:Show() end
end)
blessBtn:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:SetText("Blessings by class")
  GameTooltip:AddLine("Choose which blessing each class gets, for example Might for warriors and Wisdom for mages.", 1, 1, 1, true)
  GameTooltip:Show()
end)
blessBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
blessBtn:Hide()
f:SetScript("OnHide", function() bless:Hide() end)

local function BuildBuffList()
  for _, r in pairs(buffRows) do
    r.check:Hide()
    if r.mana then r.mana:Hide() end
    if r.scope then r.scope:Hide() end
  end
  local known = ns.RebuildKnown()
  noBuffs:SetShown(#known == 0)
  local anyBlessing = #ns.KnownBlessings() > 0
  blessBtn:SetShown(anyBlessing)
  if not anyBlessing then bless:Hide() end
  buffHint:SetShown(#known * ROW_H > LIST_H)
  for i, fam in ipairs(known) do
    local r = buffRows[fam.key]
    if not r then
      r = {}
      local tip
      if fam.gift then
        tip = "An item in your bags that you give to other players (not yourself). Clicking a player uses one on them; after that they are left alone until it wears off. It is listed here while you carry it."
      elseif fam.itemID then
        tip = "An item in your bags. Clicking your [Me] row uses one. It is listed here while you carry it."
      elseif fam.kind == "rez" then
        tip = "Lists dead party and raid members (and a dead friendly target) in the box, out of combat, so you can click to resurrect them. Not offered if they released their spirit or someone is already resurrecting them."
      elseif fam.kind == "form" then
        tip = "Reminds you on your [Me] row when you are not in this stance or form. If you tick several, the first one in this list is used."
      elseif fam.kind == "pet" then
        tip = "Reminds you on your [Me] row when you have no pet out (not while mounted)."
      elseif fam.kind == "conjure" then
        tip = "Reminds you on your [Me] row when you have none in your bags."
      elseif fam.kind == "track" then
        tip = "Reminds you on your [Me] row when no minimap tracking is on, for example after you die. Any tracking counts as done. If you tick several, the first one in this list is the one switched on."
      elseif fam.excl then
        tip = "Part of a set where only one can be active. If you tick several, the first one in this list that you know is used. Having any of them up counts as buffed."
      elseif fam.self then
        tip = "A buff for yourself. It shows on your own [Me] row."
      elseif fam.blessing then
        tip = "You can keep one of your blessings on each player. Ticked blessings are handed out automatically. To choose which class gets which, use \"Blessings by class\" above."
      end
      r.check = Check(buffArea, ns.FamilyName(fam), 0, 0,
        function() return ns.IsEnabled(fam) end,
        function(v) ns.db.buffs[fam.key] = v end, tip)
      r.icon = r.check:CreateTexture(nil, "ARTWORK")
      r.icon:SetSize(16, 16)
      r.icon:SetPoint("LEFT", r.check, "RIGHT", 2, 0)
      r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      r.check.label:ClearAllPoints()
      r.check.label:SetPoint("LEFT", r.icon, "RIGHT", 4, 0)
      r.note = r.check:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
      r.note:SetPoint("LEFT", r.check.label, "RIGHT", 6, 0)
      local note = fam.excl and SET_LABEL[fam.excl] or (fam.itemID and "item") or (fam.kind == "conjure" and "keep in bags")
        or (fam.kind == "rez" and "dead players") or (fam.self and "self") or nil
      r.note:SetText(note and ("(" .. note .. ")") or "")
      if fam.manaOnly then
        r.mana = Check(buffArea, "only mana users", 0, 0,
          function() return ns.IsManaOnly(fam) end,
          function(v) ns.db.manaOnly[fam.key] = v end,
          "Skip warriors and rogues, who get nothing from this buff.")
        r.mana:SetSize(18, 18)
        r.mana.label:SetFontObject("GameFontHighlightSmall")
      end
      if not fam.self and fam.kind ~= "rez" then
        -- A buff I can give to others: choose who it's for. Click to step through.
        local b = CreateFrame("Button", nil, buffArea, "UIPanelButtonTemplate")
        b:SetSize(76, 18)
        b:SetNormalFontObject("GameFontHighlightSmall")
        b:SetHighlightFontObject("GameFontHighlightSmall")
        b.refresh = function() b:SetText(SCOPE_LABEL[ns.Scope(fam)]) end
        b:SetScript("OnClick", function()
          local cur, nextScope = ns.Scope(fam), ns.SCOPES[1]
          for i, s in ipairs(ns.SCOPES) do
            if s == cur then nextScope = ns.SCOPES[i % #ns.SCOPES + 1] break end
          end
          ns.db.scope[fam.key] = (nextScope ~= "all") and nextScope or nil
          b.refresh()
          ns.ApplySettings()
        end)
        b:SetScript("OnEnter", function(self)
          GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
          GameTooltip:SetText("Who gets " .. ns.FamilyName(fam))
          GameTooltip:AddLine("Click to change. You're always included.", 1, 1, 1, true)
          GameTooltip:AddLine(" ")
          GameTooltip:AddLine("Everyone: any friendly player nearby.", 1, 1, 1, true)
          GameTooltip:AddLine("My raid: only players in your party or raid.", 1, 1, 1, true)
          GameTooltip:AddLine("My party: only your own party (your subgroup in a raid).", 1, 1, 1, true)
          GameTooltip:AddLine("Only me: nobody else.", 1, 1, 1, true)
          GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        r.scope = b
      end
      buffRows[fam.key] = r
    end
    r.icon:SetTexture(ns.FamilyIcon(fam))
    r.check:ClearAllPoints()
    r.check:SetPoint("TOPLEFT", 2, -(i - 1) * ROW_H)
    r.check:Show()
    r.check.refresh()
    if r.mana then
      r.mana:ClearAllPoints()
      r.mana:SetPoint("TOPLEFT", 252, -(i - 1) * ROW_H - 3)
      r.mana:Show()
      r.mana.refresh()
    end
    if r.scope then
      r.scope:ClearAllPoints()
      r.scope:SetPoint("TOPLEFT", 368, -(i - 1) * ROW_H - 3)
      r.scope:Show()
      r.scope.refresh()
    end
  end
  buffArea:SetHeight(math.max(LIST_H, #known * ROW_H))
end

y = y - 180
Heading("Who to buff", 14, y)
Check(f, "Skip PvP-flagged players, unless I'm flagged too", 14, y - 18,
  function() return db().skipPvP end, function(v) db().skipPvP = v end,
  "Buffing a PvP-flagged player flags you for PvP. While you're not flagged, they're left off the list. Once you're flagged yourself there's nothing to protect, so they're listed and buffed like anyone else.")
Check(f, "Use a lower rank on low-level players", 14, y - 42,
  function() return db().downrank end, function(v) db().downrank = v end,
  "A rank more than 10 levels above the player fails, so pick the highest rank that works.")
Check(f, "Show my target at the top", 14, y - 66,
  function() return db().showTarget end, function(v) db().showTarget = v end,
  "If your target is a friendly player missing buffs, list them first, marked [T].")
Check(f, "Include myself", 230, y - 66,
  function() return db().includeSelf end, function(v) db().includeSelf = v end,
  "List yourself, marked [Me], when you're missing one of your own buffs.")
Stepper("Re-buff under % left", 14, y - 94, 0, 50, 5, "%d",
  function() return db().refreshPct end, function(v) db().refreshPct = v end)
Check(f, "Thank whoever buffs me", 290, y - 94,
  function() return db().thanks end, function(v) db().thanks = v end,
  "Sends a /thank to a player who gives you a buff lasting a minute or more. At most once a minute per player, and never in combat. Strangers need a nameplate, or to be your target or under your cursor, so the game can say who buffed you.")
Check(f, "Cast group buffs", 14, y - 122,
  function() return db().groupBuffs end, function(v) db().groupBuffs = v end,
  "When enough of the players one group cast would cover need the buff, cast the group version instead: Prayer of Fortitude, Arcane Brilliance, Gift of the Wild, Greater Blessings. It uses a reagent; without one, or without the mana, you get the single buff. You're told in chat when a reagent runs low.")
Stepper("Players needing it", 190, y - 122, 2, 5, 1, "%d",
  function() return db().groupMin end, function(v) db().groupMin = v end)
Check(f, "Whisper thanks for the buff", 14, y - 146,
  function() return db().thankWhisper end, function(v) db().thankWhisper = v end,
  "Whispers a player who buffs you, naming the buff: \"Thank you for Arcane Intellect!\" At most once every 10 minutes per player, and never in combat.")

y = y - 180
Heading("Casting", 14, y)
Check(f, "Mouse wheel buffs the top player in range", 14, y - 18,
  function() return db().wheel end, function(v) db().wheel = v end,
  "Only while someone in the box needs a buff, you're out of combat, and the box is showing. The rest of the time the wheel zooms the camera as usual.")
Cycle("Wheel direction", 14, y - 46, {
  { "MOUSEWHEELDOWN", "Wheel down" },
  { "MOUSEWHEELUP", "Wheel up" },
  { "SHIFT-MOUSEWHEELDOWN", "Shift + wheel down" },
  { "CTRL-MOUSEWHEELDOWN", "Ctrl + wheel down" },
  { "ALT-MOUSEWHEELDOWN", "Alt + wheel down" },
}, function() return db().wheelKey end, function(v) db().wheelKey = v end)
Check(f, "Mouse wheel over a name buffs that player", 14, y - 74,
  function() return db().wheelHover end, function(v) db().wheelHover = v end,
  "Hover a name in the box and scroll to buff that player. Clicking a name buffs them too.")
Check(f, "Mouse wheel over a player in the world buffs them", 14, y - 98,
  function() return db().wheelMouseover end, function(v) db().wheelMouseover = v end,
  "Point at a friendly player (or their nameplate) who is missing one of your buffs and scroll. If they need nothing, the wheel works as usual.")
Check(f, "Return to my previous target after buffing", 14, y - 122,
  function() return db().restoreTarget end, function(v) db().restoreTarget = v end,
  "Buffing someone from the box has to select them for a moment. With this on, you go straight back to whoever you had selected.")
Check(f, "Mouse wheel still zooms the camera while buffing", 14, y - 146,
  function() return db().wheelZoom end, function(v) db().wheelZoom = v end,
  "A wheel scroll that buffs someone also zooms the camera, as if the addon weren't using the wheel. Turn off to have those scrolls only buff.")

y = y - 182
Heading("Box", 14, y)
Check(f, "Show the box", 14, y - 18,
  function() return not db().hidden end, function(v) ns.SetBoxHidden(not v, true) end,
  "While the box is off, the minimap button stays visible so you can bring it back (right-click it). You can also type /sbuff show.")
Check(f, "Lock position", 220, y - 18,
  function() return db().locked end, function(v) db().locked = v end)
Check(f, "Hide when nobody needs buffs", 14, y - 42,
  function() return db().hideWhenEmpty end, function(v) db().hideWhenEmpty = v end)
Check(f, "Hide in cities and inns", 220, y - 42,
  function() return db().hideResting end, function(v) db().hideResting = v end)
Check(f, "Minimap button", 14, y - 66,
  function() return not db().minimapHide end, function(v) db().minimapHide = not v end,
  "Left-click opens these options, right-click shows or hides the box. It stays visible while the box is turned off. Without it, type /sbuff to open options.")
Check(f, "Show buff counter", 220, y - 66,
  function() return db().showCounter end, function(v) db().showCounter = v end,
  "A line at the bottom of the box with how many players you've buffed: this session, all-time on this character, and all-time on all your characters.")
Stepper("Max rows", 14, y - 94, 1, 20, 1, "%d",
  function() return db().maxRows end, function(v) db().maxRows = v end)
Stepper("Scale", 14, y - 120, 0.5, 2.0, 0.05, "%.2f",
  function() return db().scale end, function(v) db().scale = v end)

-- Footer
local keys = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
keys:SetPoint("BOTTOMLEFT", 14, 40)
keys:SetWidth(W - 28)
keys:SetJustifyH("LEFT")
keys:SetText("Key bindings for \"Buff my target\" and \"Buff the next nearby player\": Esc > Options > Keybindings > AddOns > StrangerBuff.")

local stats = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
stats:SetPoint("BOTTOMLEFT", 14, 72)
stats:SetWidth(W - 28)
stats:SetJustifyH("LEFT")
widgets[#widgets + 1] = { refresh = function()
  stats:SetText(ns.StatsLines and table.concat(ns.StatsLines(), "\n") or "")
end }

local diag = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
diag:SetSize(120, 22)
diag:SetPoint("BOTTOMLEFT", 12, 10)
diag:SetText("Diagnostics")
diag:SetScript("OnClick", function() if ns.ShowDiagnostics then ns.ShowDiagnostics() end end)

local reset = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
reset:SetSize(140, 22)
reset:SetPoint("LEFT", diag, "RIGHT", 8, 0)
reset:SetText("Reset box position")
reset:SetScript("OnClick", function()
  if InCombatLockdown() then return end
  ns.db.point = nil
  ns.box:ClearAllPoints()
  ns.box:SetPoint("CENTER", UIParent, "CENTER", 300, 100)
end)

local done = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
done:SetSize(80, 22)
done:SetPoint("BOTTOMRIGHT", -12, 10)
done:SetText("Done")
done:SetScript("OnClick", function() f:Hide() end)

f:SetScript("OnShow", function()
  ver:SetText("v" .. ns.version)
  BuildBuffList()
  for _, w in ipairs(widgets) do if w.refresh then w.refresh() end end
end)

-------------------------------------------------------------------------------
function ns.ApplySettings()
  if ns.ApplyBoxLayout then ns.ApplyBoxLayout() end
  if ns.UpdateMinimap then ns.UpdateMinimap() end
  ns.state.skipUntil = {}
  ns.MarkDirty()
end

-- Turn the box on or off, and say how to get it back.
-- quiet: the change apply is left to the caller (options checkboxes apply it).
function ns.SetBoxHidden(hidden, quiet)
  ns.db.hidden = hidden and true or false
  if hidden then
    ns.Print("box hidden. Right-click the StrangerBuff minimap button or type /sbuff show to bring it back.")
  end
  if not quiet then ns.ApplySettings() end
end

-- Bring everything back: the box, the minimap button, the box's default place.
function ns.ShowEverything()
  ns.db.hidden, ns.db.minimapHide = false, false
  if not InCombatLockdown() then
    ns.db.point = nil
    ns.box:ClearAllPoints()
    ns.box:SetPoint("CENTER", UIParent, "CENTER", 300, 100)
  end
  ns.ApplySettings()
  if f:IsShown() then for _, w in ipairs(widgets) do if w.refresh then w.refresh() end end end
  ns.Print("box and minimap button shown, box moved back to the middle of the screen.")
end

function ns.ToggleOptions()
  if f:IsShown() then f:Hide() else f:Show() end
end

-- Esc > Options > AddOns > StrangerBuff: a small page with a button to this window.
ns.OnInit(function()
  if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
  local page = CreateFrame("Frame")
  page.name = "StrangerBuff"
  local t = page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  t:SetPoint("TOPLEFT", 16, -16)
  t:SetText("StrangerBuff")
  local b = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
  b:SetSize(200, 26)
  b:SetPoint("TOPLEFT", 16, -50)
  b:SetText("Open StrangerBuff options")
  b:SetScript("OnClick", function()
    if HideUIPanel and SettingsPanel then pcall(HideUIPanel, SettingsPanel) end
    f:Show()
  end)
  pcall(function()
    local cat = Settings.RegisterCanvasLayoutCategory(page, "StrangerBuff")
    Settings.RegisterAddOnCategory(cat)
  end)
end)
