-- StrangerBuff: say /thank to a player who buffs me (option, off by default).
--
-- The client tells me about each buff that lands on me and which unit cast it.
-- That unit is only known for my group, my target, the player under my cursor
-- and players with a nameplate. When the game doesn't say who it was, nobody is
-- thanked: never a guess.
--
-- The client calls the emote function with a player's name. Forever names have
-- two parts, and which spelling it accepts isn't documented, so the addon reads
-- the "You thank ..." line it causes and moves to the next spelling if the name
-- isn't in it. The one that works is remembered.
local ADDON, ns = ...
local Call, IsSecret = ns.Call, ns.IsSecret
local function IsTrue(fn, ...) return ns.Bool(Call(fn, ...)) == true end

local MIN_DURATION = 60 -- seconds: leaves out heals over time, shields, and auras with no timer
local PER_PLAYER = 60   -- thank the same player at most this often (three buffs, one thanks)
local DELAY, GAP = 1.2, 2 -- a moment after the buff; between two emotes
local KEEP = 60         -- drop a thanks that couldn't be sent for this long
local MAX_MISSES = 8    -- untargeted emotes before giving up for the session

local queue, last = {}, {} -- last[key] = when I last thanked (or queued) them
local quietUntil, nextAt, timerOn = 0, 0, false
local pending, misses, off = nil, 0, false

local FORMS = {
  function(e) return e.last and (e.first .. " " .. e.last) or e.first end,
  function(e) return e.last and (e.first .. "-" .. e.last) or e.first end,
  function(e) return e.first end,
}

local function StopForSession(why)
  if off then return end
  off = true
  wipe(queue)
  ns.Log("thanking stopped for this session: " .. why)
  ns.Print("can't thank players on this client (" .. why .. "), so it's off for this session.")
end

local function Send(e)
  local form = ns.db.thankForm or ns.thankTry or 1
  local name = FORMS[form](e)
  pending = { first = e.first, form = form, t = GetTime() }
  local ok, err
  if C_ChatInfo and type(C_ChatInfo.PerformEmote) == "function" then
    ok, err = pcall(C_ChatInfo.PerformEmote, "THANK", name)
  elseif type(DoEmote) == "function" then
    ok, err = pcall(DoEmote, "THANK", name)
  else
    return StopForSession("no emote function")
  end
  if not ok then
    pending = nil
    ns.Log("thanking " .. name .. " failed: " .. ns.S(err))
    return StopForSession("the emote was refused")
  end
  ns.Log("thanked " .. name .. " for " .. e.buff)
end

-- Not now: in combat, dead, eating or drinking, or while the game limits chat.
local function MustWait()
  if InCombatLockdown() or IsTrue(UnitIsDeadOrGhost, "player") then return true end
  if IsTrue(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown) then return true end
  return ns.Busy ~= nil and ns.Busy() == "eating or drinking"
end

local Schedule
local function Flush()
  timerOn = false
  if off or not ns.db.thanks then wipe(queue) return end
  local now = GetTime()
  for i = #queue, 1, -1 do
    if now - queue[i].t > KEEP then table.remove(queue, i) end
  end
  if #queue == 0 then return end
  if MustWait() then return Schedule(3) end
  if now < nextAt then return Schedule(nextAt - now) end
  nextAt = now + GAP
  Send(table.remove(queue, 1))
  if #queue > 0 then Schedule(GAP) end
end
function Schedule(delay)
  if timerOn then return end
  timerOn = true
  C_Timer.After(delay, Flush)
end

local function Consider(a)
  if IsSecret(a) or type(a) ~= "table" then return end
  local helpful, src, dur = a.isHelpful, a.sourceUnit, a.duration
  if IsSecret(helpful) or IsSecret(src) or IsSecret(dur) then return end
  if not helpful or type(dur) ~= "number" or dur < MIN_DURATION then return end
  local buff = (not IsSecret(a.name) and type(a.name) == "string") and a.name or "a buff"
  if type(src) ~= "string" then
    ns.Log("got " .. buff .. ", but the game doesn't say from whom: nobody thanked")
    return
  end
  if IsTrue(UnitIsUnit, src, "player") or not IsTrue(UnitIsPlayer, src) then return end
  local ok, first, surname = pcall(UnitName, src)
  if not ok or IsSecret(first) or type(first) ~= "string" or first == "" then return end
  if IsSecret(surname) or type(surname) ~= "string" or surname == "" then surname = nil end
  local key = first .. " " .. (surname or "")
  local now = GetTime()
  if last[key] and now - last[key] < PER_PLAYER then return end
  last[key] = now
  queue[#queue + 1] = { first = first, last = surname, buff = buff, t = now }
  Schedule(DELAY)
end

ns.On("UNIT_AURA", function(_, unit, info)
  if off or not ns.db.thanks or IsSecret(unit) or unit ~= "player" then return end
  if GetTime() < quietUntil or IsSecret(info) or type(info) ~= "table" then return end
  -- A full update (login, zoning) lists buffs I already had.
  local full, added = info.isFullUpdate, info.addedAuras
  if IsSecret(full) or full or IsSecret(added) or type(added) ~= "table" then return end
  for _, a in ipairs(added) do Consider(a) end
end)
ns.On("PLAYER_ENTERING_WORLD", function() quietUntil = GetTime() + 3 end)

-- My own emote line: did it name them?
ns.On("CHAT_MSG_TEXT_EMOTE", function(_, text, sender)
  local p = pending
  if not p or GetTime() - p.t > 3 then return end
  if IsSecret(text) or IsSecret(sender) or type(text) ~= "string" or type(sender) ~= "string" then return end
  local me = Call(UnitName, "player")
  if type(me) ~= "string" or sender:sub(1, #me) ~= me then return end
  pending = nil
  if text:find(p.first, 1, true) then
    misses = 0
    if ns.db.thankForm ~= p.form then ns.Log("thanking by name works on this client (spelling " .. p.form .. ")") end
    ns.db.thankForm = p.form
    return
  end
  -- A spelling known to work: they just left.
  if ns.db.thankForm then return end
  misses = misses + 1
  ns.thankTry = p.form % #FORMS + 1
  ns.Log("the thanks didn't reach " .. p.first .. "; trying another spelling next time")
  if misses >= MAX_MISSES then StopForSession("it doesn't accept player names") end
end)

-- The client blocked it: stop, rather than trigger that warning again.
local function Blocked(_, addon, func)
  if addon == ADDON and type(func) == "string" and func:find("Emote", 1, true) then
    StopForSession("the game blocked the emote")
  end
end
ns.On("ADDON_ACTION_BLOCKED", Blocked)
ns.On("ADDON_ACTION_FORBIDDEN", Blocked)
