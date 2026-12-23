-- StrangerBuff: thank a player who buffs me. Two options, both off by default:
--   thanks        send them a /thank emote
--   thankWhisper  whisper them a thank-you that names the buff
-- The whisper says thanks and nothing else. Never add a plug for the addon:
-- Blizzard's add-on policy doesn't allow advertising.
--
-- The client tells me about each buff that lands on me and which unit cast it.
-- That unit is only known for my group, my target, the player under my cursor
-- and players with a nameplate. When the game doesn't say who it was, nobody is
-- thanked: never a guess.
--
-- Both go out by name. Forever names have two parts, and which spelling each
-- function accepts isn't documented, so the addon reads what the game answers
-- ("You thank ...", "To ...", "No player named ...") and moves to the next
-- spelling when it didn't work. The one that works is remembered.
local ADDON, ns = ...
local Call, IsSecret = ns.Call, ns.IsSecret
local function IsTrue(fn, ...) return ns.Bool(Call(fn, ...)) == true end

local MIN_DURATION = 60 -- seconds: leaves out heals over time, shields, and auras with no timer
local EMOTE_EVERY = 60  -- per player: at most one emote this often (three buffs, one thanks)
local WHISPER_EVERY = 600 -- per player: whispers are more intrusive, so rarer
local DELAY, GAP = 1.2, 2 -- a moment after the buff; between two players
local KEEP = 60         -- drop a thanks that couldn't be sent for this long
local MAX_MISSES = 8    -- untargeted emotes before giving up for the session

local queue = {}
local lastEmote, lastWhisper = {}, {} -- [player] = when
local quietUntil, nextAt, timerOn = 0, 0, false
local emoted, whispered = nil, nil    -- the last of each, until the game answers
local misses = 0
local off = {}                        -- emote / whisper = true: stopped for this session

local function Separator()
  local c = Constants and Constants.CharacterNameSeparatorConsts
  local s = c and c.CHARACTERNAME_SURNAME_SEPARATOR
  return (type(s) == "string" and s ~= "") and s or " "
end
local FORMS = {
  function(e) return e.last and (e.first .. Separator() .. e.last) or e.first end,
  function(e) return e.last and (e.first .. "-" .. e.last) or e.first end,
  function(e) return e.first end,
}

local WHAT = { emote = "send a /thank", whisper = "whisper a thank-you" }
local function StopForSession(kind, why)
  if off[kind] then return end
  off[kind] = true
  ns.Log(kind .. " thanks stopped for this session: " .. why)
  ns.Print("can't " .. WHAT[kind] .. " on this client (" .. why .. "), so it's off for this session.")
end
local function EmoteOn() return ns.db.thanks and not off.emote end
local function WhisperOn() return ns.db.thankWhisper and not off.whisper end

local function SendEmote(e)
  local form = ns.db.thankForm or ns.thankTry or 1
  local name = FORMS[form](e)
  local send = (C_ChatInfo and C_ChatInfo.PerformEmote) or DoEmote
  if type(send) ~= "function" then return StopForSession("emote", "no emote function") end
  emoted = { first = e.first, form = form, t = GetTime() }
  local ok, err = pcall(send, "THANK", name)
  if not ok then
    emoted = nil
    ns.Log("thanking " .. name .. " failed: " .. ns.S(err))
    return StopForSession("emote", "the emote was refused")
  end
  ns.Log("thanked " .. name .. " for " .. table.concat(e.buffs, ", "))
end

-- "Arcane Intellect", "Arcane Intellect and Thorns", "A, B and C"
local function Listed(buffs)
  local n = #buffs
  if n <= 1 then return buffs[1] end
  return table.concat(buffs, ", ", 1, n - 1) .. " and " .. buffs[n]
end
function ns.ThankText(e) return "Thank you for " .. Listed(e.buffs) .. "!" end

local function SendWhisper(e, tried)
  local form = ns.db.whisperForm or tried or 1
  local name = FORMS[form](e)
  local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
  if type(send) ~= "function" then return StopForSession("whisper", "no chat function") end
  whispered = { e = e, form = form, t = GetTime() }
  local ok, err = pcall(send, ns.ThankText(e), "WHISPER", nil, name)
  if not ok then
    whispered = nil
    ns.Log("whispering " .. name .. " failed: " .. ns.S(err))
    return StopForSession("whisper", "the whisper was refused")
  end
  ns.Log("whispered thanks to " .. name)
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
  local now = GetTime()
  for i = #queue, 1, -1 do
    if now - queue[i].t > KEEP then table.remove(queue, i) end
  end
  if #queue == 0 then return end
  if MustWait() then return Schedule(3) end
  if now < nextAt then return Schedule(nextAt - now) end
  nextAt = now + GAP
  local e = table.remove(queue, 1)
  if e.emote and EmoteOn() then
    lastEmote[e.key] = now
    SendEmote(e)
  end
  if e.whisper and WhisperOn() then
    lastWhisper[e.key] = now
    SendWhisper(e)
  end
  if #queue > 0 then Schedule(GAP) end
end
function Schedule(delay)
  if timerOn then return end
  timerOn = true
  C_Timer.After(delay, Flush)
end

local function Consider(a)
  if IsSecret(a) or type(a) ~= "table" then return end
  local helpful, src, dur, buff = a.isHelpful, a.sourceUnit, a.duration, a.name
  if IsSecret(helpful) or IsSecret(src) or IsSecret(dur) or IsSecret(buff) then return end
  if not helpful or type(buff) ~= "string" or type(dur) ~= "number" or dur < MIN_DURATION then return end
  if type(src) ~= "string" then
    ns.Log("got " .. buff .. ", but the game doesn't say from whom: nobody thanked")
    return
  end
  if IsTrue(UnitIsUnit, src, "player") or not IsTrue(UnitIsPlayer, src) then return end
  local ok, first, surname = pcall(UnitName, src)
  if not ok or IsSecret(first) or type(first) ~= "string" or first == "" then return end
  if IsSecret(surname) or type(surname) ~= "string" or surname == "" then surname = nil end
  local key = first .. (surname and (" " .. surname) or "")
  -- Already waiting to be thanked: name this buff too.
  for _, e in ipairs(queue) do
    if e.key == key then
      for _, b in ipairs(e.buffs) do if b == buff then return end end
      e.buffs[#e.buffs + 1] = buff
      return
    end
  end
  local now = GetTime()
  local emote = EmoteOn() and now - (lastEmote[key] or -EMOTE_EVERY) >= EMOTE_EVERY
  local whisper = WhisperOn() and now - (lastWhisper[key] or -WHISPER_EVERY) >= WHISPER_EVERY
  if not emote and not whisper then return end
  queue[#queue + 1] = { key = key, first = first, last = surname, buffs = { buff }, t = now, emote = emote, whisper = whisper }
  Schedule(DELAY)
end

ns.On("UNIT_AURA", function(_, unit, info)
  if IsSecret(unit) or unit ~= "player" or not (EmoteOn() or WhisperOn()) then return end
  if GetTime() < quietUntil or IsSecret(info) or type(info) ~= "table" then return end
  -- A full update (login, zoning) lists buffs I already had.
  local full, added = info.isFullUpdate, info.addedAuras
  if IsSecret(full) or full or IsSecret(added) or type(added) ~= "table" then return end
  for _, a in ipairs(added) do Consider(a) end
end)
ns.On("PLAYER_ENTERING_WORLD", function() quietUntil = GetTime() + 3 end)

-- My own emote line: did it name them?
ns.On("CHAT_MSG_TEXT_EMOTE", function(_, text, sender)
  local p = emoted
  if not p or GetTime() - p.t > 3 then return end
  if IsSecret(text) or IsSecret(sender) or type(text) ~= "string" or type(sender) ~= "string" then return end
  local me = Call(UnitName, "player")
  if type(me) ~= "string" or sender:sub(1, #me) ~= me then return end
  emoted = nil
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
  if misses >= MAX_MISSES then StopForSession("emote", "it doesn't accept player names") end
end)

-- "To <name>: ...": the whisper arrived.
ns.On("CHAT_MSG_WHISPER_INFORM", function(_, _, name)
  local p = whispered
  if not p or GetTime() - p.t > 5 or IsSecret(name) or type(name) ~= "string" then return end
  if name:sub(1, #p.e.first) ~= p.e.first then return end
  whispered = nil
  ns.db.whisperForm = p.form
end)

-- "No player named ...": nothing was delivered, so try the next spelling right away.
ns.On("CHAT_MSG_SYSTEM", function(_, text)
  local p, g = whispered, ERR_CHAT_PLAYER_NOT_FOUND_S
  if not p or GetTime() - p.t > 5 then return end
  if IsSecret(text) or type(text) ~= "string" or type(g) ~= "string" then return end
  local before, after = g:match("^(.-)%%s(.*)$")
  if not before or text:sub(1, #before) ~= before or text:sub(-#after) ~= after and after ~= "" then return end
  if not text:find(p.e.first, 1, true) then return end
  whispered = nil
  if ns.db.whisperForm or p.form >= #FORMS or not WhisperOn() then return end
  C_Timer.After(1, function() if WhisperOn() and not MustWait() then SendWhisper(p.e, p.form + 1) end end)
end)

-- The client blocked it: stop, rather than trigger that warning again.
local function Blocked(_, addon, func)
  if addon ~= ADDON or type(func) ~= "string" then return end
  if func:find("Emote", 1, true) then StopForSession("emote", "the game blocked it") end
  if func:find("SendChatMessage", 1, true) then StopForSession("whisper", "the game blocked it") end
end
ns.On("ADDON_ACTION_BLOCKED", Blocked)
ns.On("ADDON_ACTION_FORBIDDEN", Blocked)
