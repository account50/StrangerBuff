# StrangerBuff

A World of Warcraft: Forever addon for buffing the players around you, not only your group.

It shows a small box listing nearby friendly players who are missing one of your buffs. Click a name, or scroll the mouse wheel, and they get the buff. It also keeps track of your own buffs and reminders on a **[Me]** row.

![The StrangerBuff options window, and the box listing four nearby players who need a buff](art/screenshot.png)

- Built for WoW Forever, client 1.60.x, interface 16001.
- Standalone: no other addons or libraries needed.
- Works for every class. The buff list comes from your spellbook and your bags, and includes profession tracking such as Find Herbs.
- Everything is set up from an options window. No slash commands needed.

## Install

The addon has to end up in a folder named exactly `StrangerBuff` inside WoW Forever's AddOns folder:

| System | Default AddOns folder |
|---|---|
| macOS | `/Applications/World of Warcraft/_forever_/Interface/AddOns` |
| Windows | `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns` |

`_forever_` is the folder for WoW Forever. Don't use `_retail_` or `_classic_era_`.

### Option 1: download the ZIP

1. On the [GitHub page](https://github.com/account50/StrangerBuff), click **Code**, then **Download ZIP**.
2. Unzip it. You get a folder named `StrangerBuff-main`.
3. Rename that folder to `StrangerBuff`. The game ignores it under any other name.
4. Move it into the AddOns folder above. `StrangerBuff.toc` should sit directly inside `AddOns/StrangerBuff`, not one folder deeper.

### Option 2: clone with git

Open a terminal in the AddOns folder and run:

```bash
git clone https://github.com/account50/StrangerBuff.git
```

To update later, run `git pull` inside `AddOns/StrangerBuff`.

### Option 3: macOS install script

If you keep the source somewhere else, run this from the source folder:

```bash
./install.sh
```

It copies the addon into the default macOS AddOns folder and only touches `AddOns/StrangerBuff`. Pass a different AddOns path as the first argument if your game is installed elsewhere.

### Check that it loaded

1. **Restart the game** after a first install. After an update, typing `/reload` in chat is enough.
2. At character select, open **AddOns** and make sure **StrangerBuff** is ticked.
3. In game, you should see the StrangerBuff box on screen and a StrangerBuff button on the minimap.
4. Turn on friendly player nameplates (**Shift+V**), or the box has nobody to list.

## How to use it

1. Turn on **friendly player nameplates** (Shift+V, or Esc > Options > Nameplates). The addon finds nearby players through their nameplates. Your own party and raid members are found without one.
2. The **StrangerBuff box** lists nearby friendly players who are missing one of your buffs. Their names are class-colored, and icons show what each one is missing.
3. **Click a name** to cast their next missing buff on them. Click again for the next one. While your mouse is over the box, rows hold still, and anyone who gets fully buffed stays listed as "done" until you move away.
4. **Scroll the mouse wheel** (down by default) to buff:
   - over a **name in the box**: buffs that player;
   - over a **player in the world, or their nameplate**: buffs that player, if they're missing one of your buffs;
   - **anywhere else**: buffs the top player in range.
   The wheel is only taken over while there's someone to buff and you're out of combat, and even then it still zooms the camera as well (option). The rest of the time it's left alone. It's also left alone while you're mounted, on a flight path, looting, or eating or drinking, so a scroll can't dismount you or interrupt your drink. Clicking a name and the key bindings still work then.
5. If your target is a friendly player missing buffs, they're listed near the top, marked **[T]**. You're listed first, marked **[Me]**, when you're missing one of your own buffs (option).
6. A buff with 10% or less of its time left also puts that player on the list, with an amber icon (the percentage is an option; 0 turns it off). It's only offered when your rank is at least as strong as the one they have, so the cast can't fail against a more powerful buff.
7. Buffing someone from the box selects them for a moment. If you had someone selected, you go straight back to them afterwards (option).

Open the options from the gear icon on the box, the minimap button, or Esc > Options > AddOns > StrangerBuff.

Lost the box? Type `/sbuff show`. It turns the box and the minimap button back on and moves the box to the middle of the screen. While the box is turned off, the minimap button always stays visible (right-click it to bring the box back), even if you switched the button off.

Optional key bindings are under Esc > Options > Keybindings > AddOns > StrangerBuff:
- **Buff my target**: casts the next missing buff on your target. Press again for the next one.
- **Buff the next nearby player**: does the same as the mouse wheel.
- **Buff the player under my mouse**: buffs the player your cursor is over.

Macro alternatives: `/click StrangerBuffTargetButton LeftButton 1`, `/click StrangerBuffNextButton LeftButton 1`, `/click StrangerBuffMouseoverButton LeftButton 1`.

## Buffs it knows

Tick the ones you want in options. Only buffs your character has learned are listed. The best rank is read from your spellbook.

| Class | For other players | For yourself (your [Me] row) |
|---|---|---|
| Priest | Power Word: Fortitude, Divine Spirit, Shadow Protection, Fear Ward | Inner Fire, Shadowguard, Touch of Weakness |
| Druid | Mark of the Wild, Thorns | Omen of Clarity |
| Mage | Arcane Intellect, Amplify Magic, Dampen Magic | Mage Armor / Ice Armor / Frost Armor |
| Shaman | Water Breathing, Water Walking | Lightning Shield / Water Shield; Windfury / Flametongue / Rockbiter / Frostbrand Weapon |
| Warlock | Unending Breath, Detect Invisibility | Demon Armor / Demon Skin |
| Paladin | Blessings of Kings, Wisdom, Might, Light, Sanctuary, Salvation | Righteous Fury; Devotion, Retribution, Concentration, Sanctity and resistance auras |
| Hunter | | Aspects (Hawk, Monkey, Cheetah, Pack, Beast, Wild), Trueshot Aura |
| Warrior | | Battle Shout |

**Mistletoe (Winter Veil, any class):** while you carry mistletoe it is listed in options, off until you tick it. Clicking a player uses one on them. It is only given to other players, never you, and follows the "Who each buff is for" setting. After giving it, the addon leaves that player alone until it wears off, even if it can't see the buff on them.

Buffs separated by "/" are "one at a time" sets: having any of them up counts as buffed, and the first one you've ticked is the one offered. Buffs for other players also apply to you.

### Who each buff is for

Every buff in the "For other players" column has a button next to it in options. Click it to step through who gets that buff:

| Setting | Who is offered the buff |
|---|---|
| **Everyone** (default) | Any friendly player nearby |
| **My raid** | Only players in your party or raid |
| **My party** | Only your own party. In a raid, that's your subgroup. |
| **Only me** | Nobody else |

You're always included, whatever the setting. So you can hand out Power Word: Fortitude to everyone, keep Water Walking for your party, and keep Water Breathing for yourself. The choice is saved per buff and per character.

Party and raid members are listed as soon as they're close enough for the game to show them, even without a nameplate. Strangers still need a nameplate.

### Group buffs

When enough of the players one group cast would cover need the same buff, the addon casts the group version instead of the single one. That saves mana and clicks before a pull.

| Group version | Covers | Reagent |
|---|---|---|
| Prayer of Fortitude, Prayer of Spirit, Prayer of Shadow Protection | The target's party (their subgroup in a raid) | Holy or Sacred Candle |
| Gift of the Wild | The target's party | Wild Berries or Wild Thornroot |
| Arcane Brilliance | The target's party | Arcane Powder |
| Greater Blessings | Everyone of the target's class in your party or raid | Symbol of Kings |

- It's on by default and kicks in when **3** players need the buff. Both are in options under "Who to buff" (2 to 5 players).
- Only players in range, close enough to see, and high enough level for that rank are counted.
- No reagent, or not enough mana for the group version: you get the single buff instead.
- If a group cast fails because of a missing reagent, you get single buffs for 5 minutes, then it tries the group version again. Any other failure (line of sight, range) does the same after two in a row.
- You're told in chat when a reagent drops to 5 or fewer, and when it runs out. Hover the box's title to see how many you carry.

The reagents listed are the Classic ones. If Forever uses different ones, the addon still falls back to the single buff whenever the game says the group version can't be cast.

### Resurrection

Out of combat, dead party and raid members who are close by show up in the box, along with a dead friendly target. Click to resurrect them with Resurrection, Redemption or Ancestral Spirit (on by default) or Rebirth (off by default, since it has a long cooldown). Anyone who released their spirit, or who is already being resurrected, isn't offered. After you resurrect someone they're left alone for a minute while they decide. Each one can be turned off in the options buff list.

### Thank whoever buffs you

Two options, both off by default:

| Option | What it does |
|---|---|
| **Thank whoever buffs me** | Sends the player a `/thank`, at most once a minute per player |
| **Whisper thanks for the buff** | Whispers them, naming the buff: "Thank you for Arcane Intellect!" At most once every 10 minutes per player. |

- Several buffs in a row get a single thanks, and the whisper names them all.
- Only buffs that last a minute or more count. Heals over time, short shields and auras without a timer don't.
- Nothing is sent in combat, or while you're eating or drinking. If that ends within a minute, the thanks goes out then. Buffs you receive during combat aren't thanked, because the game hides them.
- Someone renewing a buff you already have may not be thanked, because the game doesn't always report it as a new buff.
- The game has to say who cast it. It does for your party and raid, your target, the player under your cursor and anyone with a nameplate. If it doesn't, nobody is thanked.

### Buff counter

The addon counts the players you buff (and how many of them were strangers) and the people you resurrect, for this session, all-time on this character, and all-time across all your characters. The bottom of the box shows all three buff counts, for example "Buffs: 12 session, 340 char, 1204 all" (**Show buff counter** in options turns that line off). For the full counts, hover the box's title, look at the bottom of the options window, or type `/sbuff stats`. A character is added to the total, with everything it has counted so far, the first time you log in on it with version 1.8.0 or later.

### Paladins: blessings by class

You can keep one of your blessings on each player. Left alone, the addon hands out the blessings you ticked in a fixed order: Kings first, then Wisdom for mana users or Might for everyone else.

To decide it yourself, click **Blessings by class** at the top of the options window. It shows one row per class and one icon per blessing you know:

- **Click a blessing** to give it to that class, for example Might for warriors and Wisdom for mages. Click it again to go back to automatic.
- **Click the red cross** to never bless that class.
- **All automatic** clears every choice.

A blessing chosen for a class is used whether or not it's ticked, and it replaces another blessing of yours on that player. If another paladin already gave them that blessing, they get your next ticked blessing instead. To hand out only what you chose, untick the blessings in the main list. The choices are saved per character.

### Reminders for yourself (all off until you tick them)

These also show on your [Me] row. They aren't ordinary buffs, so each is checked its own way:

| What | Counts as done when | Click does |
|---|---|---|
| Paladin seals | Any seal is up | Casts the seal you ticked |
| Warrior stances, druid forms, Shadowform | You're in a stance or form you ticked | Switches to it |
| Hunter and warlock pets | A living pet is out (ignored while mounted) | Calls or summons it |
| Tracking: Find Herbs, Find Minerals, Find Fish, Find Treasure, hunter Track abilities, Sense Demons, Sense Undead | Any minimap tracking is on | Switches on the one you ticked |
| Mage food, water and mana gems; warlock Healthstone, Soulstone, Spellstone, Firestone | One is in your bags (or held) | Conjures it. Warlock stones and most demons need a Soul Shard. |
| Rogue poisons, per hand | That weapon has a temporary enchant | Applies your best rank of the poison you ticked |
| Food | You have "Well Fed" | Eats the food you ticked |
| Flasks and elixirs | You have the buff with the same name as the item's effect | Drinks it |

Tracking drops when you die, which is when the reminder is useful. Because any tracking counts as done, switching to a different one by hand won't bring the reminder back. Tracking isn't an ordinary buff, so the addon asks the minimap tracking menu whether one is on. If the client doesn't offer that, it goes by what it saw you cast since you last died.

Food, flasks, elixirs and poisons are recognised from what is in your bags, so they are only listed in options while you carry them. After the addon uses an item it won't offer it again for 30 seconds. If it still can't see the effect, it stops offering that item for the session instead of using up the stack.

Left out on purpose: short combat cooldowns, sharpening stones and oils, scrolls, and Stealth.

## How it reaches a player (Forever specifics)

Measured on this client: a cast aimed at your target or at the player under your cursor works. A cast or a targeting action aimed at a nameplate slot is ignored. So for a name in the box, the addon first selects the player from your click, by name.

Party and raid members are different: the addon casts straight at them, and your target doesn't change. If the client turns out to ignore those casts, it selects them by name too, for the rest of the session. If the client refuses every name form, it switches (for that session) to stepping through nearby friendly players, one per click, until it reaches the right one, then buffs on the next click. Options > Diagnostics shows which path was used and whether it worked.

## Rules it follows

- Any rank of a buff, or its group version (Prayer of Fortitude, Gift of the Wild, Arcane Brilliance, Greater Blessings), counts as already buffed. A buff that still has time left is never overwritten.
- A buff in its last 10% (option) is offered as a refresh, but only when your rank is at least as strong as the one they have. If theirs is stronger, or its rank can't be read, they're left alone.
- Paladins: you keep at most one of your own blessings on a player. A blessing another paladin already put on them is never recast. The blessing you chose for a class comes first (see "Paladins: blessings by class").
- Uses a lower rank on players too low for your top rank (option).
- Divine Spirit, Arcane Intellect and Blessing of Wisdom go only to mana users (per-buff option).
- A buff set to **My raid**, **My party** or **Only me** is never offered to anyone outside that circle (per-buff option).
- Skips dead players, players out of range (shown dimmed; for party and raid members the game's group range check is used when the spell can't say), and for 5 seconds anyone a cast just failed on (for example, line of sight).
- Skips PvP-flagged players while you are not flagged yourself, so you don't get flagged by accident (option). Once you're flagged too, or if the game won't say whether you are, they're buffed like anyone else.
- Out of mana: nothing is cast, and one quiet chat line tells you.
- In combat the box pauses and every button is cleared. The game hides buff data from addons in combat. Everything resumes when combat ends.
- Where the game hides buffs outside combat too (a battleground or arena match), the addon goes by memory instead of treating everyone as unbuffed. See "Battlegrounds" below.

## Battlegrounds

Before the match starts, buffs can still be seen, so the addon works as usual. That is the best time to buff, and it says so in chat when you enter.

Once the match starts, the game hides buffs from addons until you leave, not only in combat. The addon switches to memory right away and tells you once in chat:

- A buff you cast is remembered until it should have run out, or until that player dies. You're offered it again then.
- A buff the addon saw on someone before the buffs were hidden is remembered the same way.
- Anyone else is offered each of your ticked buffs once. That includes you, on your [Me] row.
- If the game answers that the player already has a stronger buff, they're left alone for 5 minutes. After two failed casts in a row on the same player, that buff is left for 2 minutes.
- Food, flasks and elixirs are never used on a guess.

How long each buff lasts is learned from the real buff whenever it can be seen, and saved per character.

## Limitations

- **Out of combat only.** The game hides buff data from addons during combat, so the box pauses.
- **In battlegrounds it works from memory.** It can't see buffs other players cast there, so it may offer a buff to someone who already has it from another player.
- **Friendly nameplates must be on to see strangers.** That is the only way an addon can see who is nearby outside your own party or raid.
- **Buffing a stranger from the box changes your target for a moment.** Forever gives addons no other way to reach a player who isn't in your group, your target or under your cursor. With the default setting you're returned to your previous target. Party and raid members are buffed without touching your target.
- **Items: English and Spanish clients.** Food, flasks, elixirs, poisons, conjured items and mistletoe are recognised by their names and tooltip text, in English or Spanish. Spells work in any language. The addon's own windows and messages are in English.
- **An addon can't cast by itself.** Every cast comes from your own click, key press or wheel scroll.

## Troubleshooting

Options > **Diagnostics** opens a copyable report: what the client lets the addon see, which buffs it found for your character, who is listed and why, and recent activity. It's also saved to `WTF/Account/<account>/SavedVariables/StrangerBuff.lua` on `/reload`. The report includes what the addon saw the last time the game hid buffs, for example in a battleground.

To see Lua errors, type `/console scriptErrors 1` in game.

## License

MIT. See [LICENSE](LICENSE).
