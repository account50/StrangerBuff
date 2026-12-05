-- StrangerBuff: Diagnostics window (Options > Diagnostics). Shows what this client
-- lets the addon read, in a copyable window, and saves it for /reload.
local ADDON, ns = ...
local S, Q = ns.S, ns.Q

local copyFrame
local function ShowCopy(titleText, text)
  if not copyFrame then
    local f = CreateFrame("Frame", "StrangerBuffDiagFrame", UIParent)
    f:SetSize(680, 440)
    f:SetPoint("CENTER")
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    tinsert(UISpecialFrames, "StrangerBuffDiagFrame")
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.9)
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("TOPLEFT", 10, -8)
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("BOTTOMLEFT", 10, 8)
    hint:SetText("Click the text, Cmd+A then Cmd+C to copy. Also saved to SavedVariables on /reload.")
    local again = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    again:SetSize(90, 20)
    again:SetPoint("BOTTOMRIGHT", -10, 4)
    again:SetText("Refresh")
    again:SetScript("OnClick", function() ns.ShowDiagnostics() end)
    local sf = CreateFrame("ScrollFrame", "StrangerBuffDiagScroll", f, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 10, -30)
    sf:SetPoint("BOTTOMRIGHT", -30, 28)
    local eb = CreateFrame("EditBox", nil, sf)
    eb:SetMultiLine(true)
    eb:SetAutoFocus(false)
    eb:SetFontObject(ChatFontNormal)
    eb:SetWidth(630)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    sf:SetScrollChild(eb)
    f.edit = eb
    copyFrame = f
  end
  copyFrame.title:SetText(titleText)
  copyFrame.edit:SetText(text)
  copyFrame:Show()
end

-- How many buffs the client lists under a filter ("HELPFUL|PLAYER" = cast by me).
local function CountAuras(unit, filter)
  local f = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
  if type(f) ~= "function" then return "n/a" end
  local n = 0
  for i = 1, 40 do
    local ok, a = pcall(f, unit, i, filter)
    if not ok then return n .. "+ERR" end
    if ns.IsSecret(a) then return n .. "+secret" end
    if a == nil then break end
    n = n + 1
  end
  return tostring(n)
end

local function ReadByIndex(unit)
  local f = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
  if type(f) ~= "function" then return "n/a" end
  local names, hidden = {}, 0
  for i = 1, 40 do
    local ok, a = pcall(f, unit, i, "HELPFUL")
    if not ok then return "ERROR at " .. i .. ": " .. S(a) end
    if ns.IsSecret(a) then return "secret" end
    if a == nil then break end
    if type(a) ~= "table" then return "odd value at " .. i .. ": " .. type(a) end
    if ns.IsSecret(a.name) then
      -- Hidden by the game. Show the few fields it still gives out.
      hidden = hidden + 1
      names[#names + 1] = ("<hidden>#%s(id=%s src=%s byPlayer=%s dur=%s)"):format(S(a.auraInstanceID), S(a.spellId), S(a.sourceUnit),
        S(a.isFromPlayerOrPlayerPet), S(a.duration))
    else
      names[#names + 1] = S(a.name) .. "@" .. (ns.IsSecret(a.sourceUnit) and "<secret>" or S(a.sourceUnit))
    end
  end
  if #names == 0 then return "ok, no buffs" end
  return (hidden > 0 and (hidden .. " of " .. #names .. " hidden; cast by me: " .. CountAuras(unit, "HELPFUL|PLAYER") .. ": ") or "ok: ")
    .. table.concat(names, ", ")
end

-- Which addon restrictions are on (combat, encounter, PvP match...): 0 off, 1 starting, 2 on.
local function Restrictions()
  local T, R = Enum and Enum.AddOnRestrictionType, C_RestrictedActions
  if not (type(T) == "table" and R and type(R.GetAddOnRestrictionState) == "function") then return "n/a" end
  local parts = {}
  for name, v in pairs(T) do parts[#parts + 1] = S(name) .. "=" .. Q(R.GetAddOnRestrictionState, v) end
  table.sort(parts)
  return table.concat(parts, " ")
end

local function Where()
  local okI, inInst, instType = pcall(IsInInstance)
  return "instance=" .. (okI and (S(inInst) .. "/" .. S(instType)) or "ERR")
    .. " match=" .. Q(C_PvP and C_PvP.GetActiveMatchState)
    .. " aurasSecret=" .. Q(C_Secrets and C_Secrets.ShouldAurasBeSecret) .. " restrictions: " .. Restrictions()
end

local function UnitLine(unit)
  local okN, name = pcall(UnitName, unit)
  local okC, _, class = pcall(UnitClass, unit)
  return ("name=%s class=%s lvl=%s player=%s assist=%s pvp=%s dead=%s power=%s idSecret=%s"):format(
    okN and S(name) or "ERR", okC and S(class) or "ERR", Q(UnitLevel, unit), Q(UnitIsPlayer, unit),
    Q(UnitCanAssist, "player", unit), Q(UnitIsPVP, unit), Q(UnitIsDeadOrGhost, unit), Q(UnitPowerType, unit),
    Q(C_Secrets and C_Secrets.ShouldUnitIdentityBeSecret, unit))
end

local function CVar(name) return Q((C_CVar and C_CVar.GetCVar) or GetCVar, name) end

-- Called when the game starts or stops hiding buffs (combat ends are not seen:
-- the box is paused then). Keeps one sample for the Diagnostics report, so what
-- a battleground does can be read afterwards.
function ns.LogSecrecy(hiding, unit)
  if not hiding then
    ns.Log("buffs are readable again. " .. Where())
    return
  end
  ns.Log("the game is hiding buffs. " .. Where())
  local d = ns.diag
  if not d then return end
  local rep = { date("%Y-%m-%d %H:%M:%S") .. " " .. Q(GetRealZoneText) .. " " .. Where() }
  if type(unit) == "string" then
    rep[#rep + 1] = unit .. ": " .. UnitLine(unit)
    rep[#rep + 1] = "    auras: " .. ReadByIndex(unit)
  end
  rep[#rep + 1] = "me: auras: " .. ReadByIndex("player")
  local parts = {}
  for _, fam in ipairs(ns.known or {}) do
    if not fam.dynamic and not fam.kind and not fam.weapon and ns.IsEnabled(fam) then
      parts[#parts + 1] = ns.FamilyName(fam) .. "=" .. (ns.FamilyHidden(fam) and "hidden" or "readable")
    end
  end
  rep[#rep + 1] = "my ticked buffs: " .. (#parts > 0 and table.concat(parts, ", ") or "none")
  d.hidden, d.hiddenCount = rep, (d.hiddenCount or 0) + 1
end

function ns.ShowDiagnostics()
  local L = {}
  local function add(s) L[#L + 1] = s end
  add("== StrangerBuff v" .. ns.version .. " diagnostics @ " .. date("%Y-%m-%d %H:%M:%S"))
  local okB, ver, build, _, iface = pcall(GetBuildInfo)
  add("build: " .. (okB and (S(ver) .. "." .. S(build) .. " interface " .. S(iface)) or "ERR"))
  local okI, inInst, instType = pcall(IsInInstance)
  add("where: " .. Q(GetRealZoneText) .. " / " .. Q(GetSubZoneText) .. " instance=" .. (okI and (S(inInst) .. "/" .. S(instType)) or "ERR")
    .. " resting=" .. Q(IsResting) .. " combat=" .. S(InCombatLockdown()))
  add("secrecy: aurasSecret=" .. Q(C_Secrets and C_Secrets.ShouldAurasBeSecret) .. " pvpMatchState=" .. Q(C_PvP and C_PvP.GetActiveMatchState)
    .. " restrictions: " .. Restrictions())
  do
    local n, mine = 0, 0
    for _, m in pairs(ns.state.memo) do n = n + 1 if m.mine then mine = mine + 1 end end
    add(("-- hidden buffs: hiding now=%s for %s s; remembered buffs: %d (%d cast by me)"):format(S(ns.state.hiding),
      ns.state.hidingSince and tostring(math.floor(GetTime() - ns.state.hidingSince)) or "-", n, mine))
    local learned = {}
    for k, d in pairs(ns.db.dur or {}) do learned[#learned + 1] = k .. "=" .. S(d) end
    table.sort(learned)
    add("   buff durations learned: " .. (#learned > 0 and table.concat(learned, ", ") or "none yet"))
  end
  if ns.diag.hidden then
    add("-- last time the game hid buffs (" .. S(ns.diag.hiddenCount) .. " time(s) so far):")
    for _, line in ipairs(ns.diag.hidden) do add("  " .. line) end
  end
  add("cvars: friendlyPlayerPlates=" .. CVar("nameplateShowFriendlyPlayers") .. " showFriends=" .. CVar("nameplateShowFriends")
    .. " showAll=" .. CVar("nameplateShowAll") .. " maxDistance=" .. CVar("nameplateMaxDistance")
    .. " ActionButtonUseKeyDown=" .. CVar("ActionButtonUseKeyDown"))
  if #ns.unknownEvents > 0 then add("events not available: " .. table.concat(ns.unknownEvents, ", ")) end

  add("-- my buffs:")
  local known = ns.RebuildKnown()
  if #known == 0 then add("  none") end
  for _, fam in ipairs(known) do
    local ids = {}
    for _, r in ipairs(fam.known) do ids[#ids + 1] = tostring(r.id) end
    add(("  %s: ranks %s, cast #%s, enabled=%s%s%s%s, hiddenNow=%s"):format(ns.FamilyName(fam), table.concat(ids, ","), S(fam.top),
      S(ns.IsEnabled(fam)), fam.self and ", self only" or (", for=" .. ns.Scope(fam)), fam.excl and (", set=" .. fam.excl) or "",
      fam.manaOnly and (", manaOnly=" .. S(ns.IsManaOnly(fam))) or "", S(ns.FamilyHidden(fam))))
  end

  -- Paladin: the blessing chosen for each class (saved value, and what it resolves to).
  if #ns.KnownBlessings() > 0 then
    local parts = {}
    for _, class in ipairs(ns.BLESSING_CLASSES) do
      local saved, used = ns.db.blessingFor[class], ns.BlessingFor(class)
      parts[#parts + 1] = class .. "=" .. (used or "auto") .. ((saved and saved ~= used) and (" (saved " .. S(saved) .. ", not known)") or "")
    end
    add("-- blessings by class: " .. table.concat(parts, ", "))
  end

  -- Tracking (Find Herbs...): what the client lists, and how "is it on" was decided.
  local okT, tOn, tHow, tNames = pcall(ns.ActiveTracking)
  add("-- tracking: " .. (okT and ("on=" .. S(tOn) .. " via " .. S(tHow) .. " [" .. table.concat(tNames or {}, ", ") .. "]") or ("ERR " .. S(tOn)))
    .. " GetTrackingTexture=" .. Q(GetTrackingTexture) .. " remembered=" .. S(ns.state.tracking))
  local menu = ns.TrackingList()
  if not menu then
    add("  tracking menu: not available on this client")
  else
    local parts = {}
    for _, t in ipairs(menu) do parts[#parts + 1] = t.name .. "#" .. S(t.spellID) .. (t.active and "*" or (t.active == nil and "?" or "")) end
    add("  tracking menu (" .. #menu .. "): " .. table.concat(parts, ", "))
  end
  local inBook = {}
  for name, ids in pairs(ns.ScanSpellbook()) do
    if name:find("^Find ") or name:find("^Track ") or name:find("^Sense ") then inBook[#inBook + 1] = name .. "#" .. table.concat(ids, "/") end
  end
  table.sort(inBook)
  add("  tracking in spellbook: " .. (#inBook > 0 and table.concat(inBook, ", ") or "none"))

  add("-- settings: wheel=" .. S(ns.db.wheel) .. " (" .. S(ns.db.wheelKey) .. ") wheelHover=" .. S(ns.db.wheelHover)
    .. " skipPvP=" .. S(ns.db.skipPvP) .. " downrank=" .. S(ns.db.downrank) .. " maxRows=" .. S(ns.db.maxRows))

  add(("-- reaching players: strangers: by %s (worked before=%s); group members: %s (worked before=%s); wheel: %s"):format(
    S(ns.reach.mode), S(ns.db.reachOK), ns.reach.group == "direct" and "direct" or "by name", S(ns.db.groupOK),
    ns.Busy() and ("left alone, " .. ns.Busy()) or "available"))
  add("-- box: " .. #(ns.state.list or {}) .. " listed. status: " .. S(ns.state.status))
  for _, e in ipairs(ns.state.list or {}) do
    local m = {}
    for _, x in ipairs(e.missing) do m[#m + 1] = ns.FamilyName(x.fam) .. "#" .. tostring(x.spell) .. (x.refresh and " (refresh)" or "") end
    add(("  %s%s inRange=%s needs: %s"):format(e.isTarget and "[T] " or "", e.name, S(e.inRange), table.concat(m, ", ")))
  end

  local group = ns.Roster().units
  add("-- my group: " .. #group .. " other member(s)")
  for _, g in ipairs(group) do
    local info, why = ns.Evaluate(g.unit)
    add(("  %s (%s): %s visible=%s -> %s"):format(g.unit, g.party and "my party" or "raid", UnitLine(g.unit),
      Q(UnitIsVisible, g.unit), info and (#info.missing .. " missing") or ("skipped: " .. S(why))))
  end

  add("-- nameplates:")
  local plates = 0
  for i = 1, 40 do
    local u = "nameplate" .. i
    local okE, ex = pcall(UnitExists, u)
    if okE and ns.Bool(ex) == true then
      plates = plates + 1
      local info, why = ns.Evaluate(u)
      local verdict = info and (#info.missing .. " missing") or ("skipped: " .. S(why))
      add("  " .. u .. ": " .. UnitLine(u) .. " -> " .. verdict)
      if ns.Bool(ns.Call(UnitIsPlayer, u)) then add("      auras: " .. ReadByIndex(u)) end
    end
  end
  if plates == 0 then add("  none visible. Turn on friendly player nameplates (Shift+V) to fill the box.") end

  for _, u in ipairs({ "target", "mouseover" }) do
    local okE, ex = pcall(UnitExists, u)
    if okE and ns.Bool(ex) == true then
      local info, why = ns.Evaluate(u)
      add("-- " .. u .. ": " .. UnitLine(u) .. " -> " .. (info and (#info.missing .. " missing") or ("skipped: " .. S(why))))
      add("      auras: " .. ReadByIndex(u))
    end
  end

  add("-- recent activity:")
  for _, line in ipairs(ns.diag.log or {}) do add("  " .. line) end

  ns.diag.lastReport = L
  ShowCopy("StrangerBuff diagnostics", table.concat(L, "\n"))
end
