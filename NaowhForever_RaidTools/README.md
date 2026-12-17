# Raid Tools

Boss reminders shown as text, bars, icons or circles on BigWigs or DBM bars and messages, spoken or
with a sound; a marker bar with Ready Check and Pull Timer; and the Raid List, a shopping list of
raid consumables; and the raid cooldowns: the group's cooldowns, Power Infusion and Innervate requests,
AOE taunt alerts and the kick rotation. Its pages sit in their own RAIDING band: Reminders (a page per
raid, All Reminders; Reminder Options opens first, with no Overview) and Raid Tools (the Marker Bar, the Raid List, Raid Cooldowns,
PI & Innervate, Taunt Alerts and Interrupts). Its switches and their defaults come from `ns.FEATURES.raidTools` and, for the raid
cooldowns, `raidCooldowns`, `raidPowerInfusion`, `raidInnervate`, `raidTaunts` and `raidInterrupts`.

## Layout

```
NaowhForever_RaidTools/
  NaowhForever_RaidTools.toc   its metadata, and one file line: RaidTools.xml
  RaidTools.xml                every file, in load order
  RaidTools.lua                the settings (ns.RaidToolsSettings), the module table (ns.RaidTools, RT) and
                               the helpers its files share
  Data/
    Raids.lua                  Forever's raids, bosses and abilities; each boss's abilities are the keys its
                               BigWigs module fires, kept in step by Tools/build/raid_abilities.py
  Media/
    Bosses/                    the boss cards' portraits, one per raid data portrait name
  Alerts.lua                   the reminders: their saved form, the alert: line Export and Import use, and
                               which ones load for a fight (RT.Alerts)
  View/
    Display.lua                the reminders on screen, their speech and sounds, and their HUD Editor
                               movers with the look panel their Settings opens (RT.Display)
    PowerBar.lua               the Encounter Power Bar: a boss fight's extra power bar for you, in raids
                               (RT.PowerBar)
    ShieldBar.lua              the Boss Shield Bar: a raid boss's shield as a bar that empties as it breaks
                               (RT.ShieldBar)
  Engine.lua                   fires a boss's reminders from BigWigs and DBM bars and messages, the game's
                               timeline and backup times from the pull, and custom ones also from the pull,
                               BigWigs' stages, boss casts and emotes (RT.Engine)
  Probe.lua                    the fight probe, off by default: logs each boss fight for building reminders
                               (RT.Probe)
  SpeechMute.lua               Only Speech on Dialog: mutes the game's sound files so speech has the Dialog
                               channel to itself
  Markers.lua                  the marker bar (RT.Markers)
  RaidList.lua                 the Raid List: each character's consumables, counted in bags and bank, and
                               when its window opens on its own (RT.RaidList)
  Cooldowns/
    Cooldowns.lua              the raid cooldowns' table (RT.Cooldowns): its five settings stores, sounds and
                               speech, the messages its files pass, the HUD Editor's state and /prt
    Sensor.lua                 a spell-filtered aura container per unit, talent ranks, class colours, spell
                               names and pixel-snapped sizes
    Requests.lua               the Power Infusion and Innervate popups on a whisper, and their macros
    Assign.lua                 shares each player's PI and Innervate target with the group
    RaidCDs.lua                the raid cooldown list, its cooldown sharing and the Spells to Track picker
    Taunt.lua                  the line counting down an AOE taunt's hold
    Interrupts.lua             the kick block's parsing and the box showing whose kick it is
    KickShare.lua              the leader or an assist sends the kick block to the raid
  UI/
    Widgets.lua                the Raids page's sizes and pieces built from Naowh Forever's own (RT.UI)
    TimesList.lua              the editor's list of trigger times
    Editor.lua                 the reminder editor (RT.Editor)
    RaidsPage.lua              the raid pages and All Reminders (ns.BuildRaidToolsTab)
    RaidListWindow.lua         the Raid List window (/nf raidlist)
    SettingsPage.lua           the settings cards: placing, speech, the marker bar, the Raid List, and the
                               reminder looks (`RT.LOOKS_PAGE`, on no options page; the HUD Editor opens them)
    CooldownsPage.lua          the raid cooldowns' settings cards and the kick block editor
  README.md                    this file
```

## Why

- Forever closes the combat log and shows no phase change, so reminders hang off the boss mods' own
  timers: BigWigs or DBM must be loaded and have a module for the boss. BigWigs' loader does not load on
  demand, so `BigWigsLoader` is there by `PLAYER_LOGIN` whichever addon loaded first. Every reminder is
  cancelled at `ENCOUNTER_END`.
- A reminder matches a fight by its encounter ID, or by its boss's name when the boss has no ID yet
  (`ENCOUNTER_START` passes both). Each boss's abilities are the spell keys its BigWigs_Forever module
  fires: run `python Tools/build/raid_abilities.py <BigWigs_Forever checkout>` after BigWigs changes
  (`--check` reports drift). Keys BigWigs only posts a message for are `messageOnly`, and a reminder made on
  one starts as a message reminder. A boss with no module keeps the abilities it had.
- Forever has no Dungeon Journal art for its own bosses, so their card portraits are ours: each boss's
  model screenshotted on black and on white, its alpha taken from the pair, cropped to the card's 2:1
  slot. A boss with journal art (Onyxia) uses that instead.
- Reminders are saved account-wide (`raidTools` in the account settings) and shared by Export and
  Import. Import skips a line identical to a reminder already in the list, so pasting the same export
  twice does not double it.
- The Load tab has no spec row: Forever has one spec per class, named for the class, so it only repeated
  Classes. A reminder still saves and exports `specs` so older strings import, but nothing reads it.
- Only While Tanking the Boss is checked as the reminder comes up, so it follows a tank swap. Forever has no
  `boss1`, so the boss is looked for on the target, focus, mouseover, nameplates and the group's targets: this
  fight's boss by the `npc` or `npcs` in the raid data, or a world boss when the ID is hidden or missing. Held
  means tanking it on the threat table, or, with threat hidden, the boss targeting you. `npcs` is every NPC the
  fight's BigWigs module enables on, written by `raid_abilities.py`, so a second boss or a mount (Sylvestris'
  Stormwraith) counts, for cast reminders too. Modules also enable on adds a tank holds, so the tool's `ADDS`
  leaves those out (Onyxian Warders); Wowhead lists Forever's bosses and adds alike as Elite. With no boss of the fight in sight, both
  Only While Tanking and Only While Off-Tanking stay down, and the probe logs "no boss in sight".
- Reminders listen to the boss mods' public messages: BigWigs' `BigWigs_Timer`, `BigWigs_StopBar`,
  `BigWigs_PauseBar`, `BigWigs_StopBars` and `BigWigs_Message`, DBM's `DBM_TimerBegin`, `DBM_TimerStop` and
  `DBM_Announce`. BigWigs sends `BigWigs_Timer` for every bar, shown in BigWigs or not (`BigWigs_StartBar` only
  for shown ones); cast bars send `BigWigs_CastTimer` instead and are not used. A reminder names the ability by
  the key the boss mod gives it, its spell ID unless one is typed, or a DBM timer's ID. Nothing of the boss
  mods' own is shipped, and anything secret is skipped. A boss mod can start a fight's first bars before this
  addon sees `ENCOUNTER_START`, so bars and messages are handled a frame later, and bars from up to 5 seconds
  before the pull are played once it comes. BigWigs bars count by key, since their text carries the cast count;
  DBM bars by timer ID, so a spell's cast and cooldown timers count apart. A bar stopped or paused drops what was
  still waiting from it, and the same reminder firing again replaces it. Sound or speech plays Play Sound After
  seconds after the reminder comes up.
- A bar reminder also fires from the game's encounter timeline (`ENCOUNTER_TIMELINE_EVENT_ADDED`, source
  Encounter only, so boss mods' own scripted events are left out). In a boss fight an event's spell is secret but
  its duration is not, so it is matched to an ability by `RT.TimelineDurations` in `Data/Raids.lua`, read from
  fight probe pulls; a cancelled or paused event drops what was waiting from it. Bar and message reminders can
  also have backup times from the pull, shown only when no boss mod or timeline has the reminder due or shown
  within 5 seconds. A boss mod bar and a timeline event for one cast replace each other's wait, and a reminder
  shown by one source is not shown again by another within 5 seconds, so each cast shows once.
- Reminders made on an ability fire only on the boss mod and the timeline. Ones made with + Reminder (`custom`, and any saved
  before that flag with no spell) may also fire on the pull, a boss cast (counted once from its start or, for
  an instant one, as it succeeds), or a boss emote or yell. Pull times count from their phase's start: phase 1
  is the pull, later ones start on `BigWigs_SetStage`. The others come up their times after the event.
- Forever has no `boss1`, so a boss cast is heard on whichever unit shows the boss: `boss1` to `boss5`, or a
  target, focus, mouseover or nameplate that passes the boss check Only While Tanking the Boss uses
  (`RT.Engine.IsBoss`). The cast's spell ID is looked up first, so other casters' casts cost one table lookup
  in a 40-man raid. One cast seen on several units counts once by its cast GUID; with the GUID hidden, starts of
  the spell within 0.3 seconds (`TOKEN_SLACK`) are one cast, and a spell seen starting counts no succeeded. A
  hidden spell ID can't name the reminder's spell, so that cast is skipped: if the boss's spell IDs are hidden in
  a raid fight, cast reminders can't fire there. The fight probe logs boss casts by the same check.
- The game plays text-to-speech only on its Dialog channel, so speech is as loud as the Dialog volume allows;
  Speech's one Volume slider is the game's own `Sound_DialogVolume`, and speech itself is sent at full volume. Only Speech on Dialog mutes every sound file ID up
  to 9,000,000 (Forever's highest is about 8.55 million) with `MuteSoundFile`, lowest first, about a millisecond's
  worth each frame, except the ping sounds and the files of the sound kits Raid Tools plays. Sounds played from
  addon files are not file IDs and still play. A mute lasts until the client closes, so the count done is saved
  with the client's start time (`GetTime() - GetSessionTime()`) and a reload carries on from it. Unmuting skips
  what Mute Sounds silences, but not what other addons muted.
- Naowh's presets are gone. Reminders they put in a player's list (any key in the old `raidTools.presets`,
  or a key starting `Naowh#`, the log-fitted test-build ones) are removed once on load, changed or not.
  Older ability reminders become boss mod ones: a boss cast reminder fires on its spell's message, the rest on
  its bar, and a pull reminder comes up as early before the ability as it did. Per-phase times, glows, taunt and
  list icons, debuff sounds, TTS At and Stay Up After are dropped.
- The separate addon this replaces (`ForeverRaidTools`) keeps the module off while it is enabled,
  asked by enable state as it loads, since it may load before or after this one. Its saved
  reminders do not move over: Export them there and Import them here.
- The fight probe exists because the game gives no boss timings to read: with it on, each fight's encounter
  ID and name, yells, emotes, boss casts, boss shields and timeline events are saved with their time from the pull, with
  what the reminders loaded for it and did with each boss mod bar and message, to see why one did not come up
  (`raidTools.probe`, the newest 3000 lines), to set reminder times and fill in `Data/Raids.lua`. It
  listens to nothing while off, and to the fight's events only between `ENCOUNTER_START` and `ENCOUNTER_END`;
  outside a fight it logs only boss mod bars and messages heard in a raid.
- The text, bar, icon and circle reminders, the Encounter Power Bar and the Boss Shield Bar are HUD Editor elements, with sample
  reminders looping while it is open. A reminder mover's Settings opens its look card in a panel beside it,
  so size and look are changed in place; the look cards are on no options page. A boss pull stops the samples.
- The Encounter Power Bar is the game's alternate power (`Enum.PowerType.Alternate`) shown while
  `GetUnitPowerBarInfo("player")` returns a bar in a raid instance, from `UNIT_POWER_BAR_SHOW` to
  `UNIT_POWER_BAR_HIDE`; it listens to the player's power only while that bar is up. `UnitPower` and
  `UnitPowerMax` can return secrets when unit power is restricted, so they are never compared or added:
  they go straight to the StatusBar's `SetMinMaxValues` and `SetValue` and the text's
  `SetFormattedText`, which all accept secrets. It takes the Bar Reminders' look and has its own spot in
  the HUD Editor (`powerPos`). Its switch (`powerBar`) is on by default, since it does nothing outside a raid.
- The Boss Shield Bar is the boss's damage absorb, `UnitGetTotalAbsorbs`, on `UNIT_ABSORB_AMOUNT_CHANGED`. It
  listens for that only between `ENCOUNTER_START` and `ENCOUNTER_END` in a raid instance, and takes a unit only
  when it is this fight's boss by the reminders' own boss check (`RT.Engine.IsBoss`), since Forever has no `boss1`.
  Only enemy-side tokens (target, focus, nameplates, boss) are looked at, so the raid's own absorbs cost nothing.
  One shield shows at a time, held to its boss by GUID, or by name when the GUID is hidden. A readable amount
  starts the bar full, moves the full mark up only past it (a regenerating or topped-up shield doesn't reset it),
  and hides it at zero. A secret amount can't be compared, so the first one of a fight sets the full bar, the
  amounts go straight to `SetMinMaxValues`, `SetValue` and `SetFormattedText`, and the bar stays up, emptying,
  until the fight ends; if that first amount was already a shield breaking, the bar shows empty all fight. The
  curve API that could turn the amount into an alpha takes secrets only from untainted code. Turned on or
  reloaded mid-fight, it starts listening at once (`C_InstanceEncounter.IsEncounterInProgress`). Whether Forever hides boss absorbs mid-fight is
  not known yet: the fight probe logs the shield amount of the target, focus and nameplates (at most once a second
  per unit, but always a readable zero), and whether each passed the boss check, to find out.
  It takes the Bar Reminders' look and has its own spot in the HUD Editor (`shieldPos`). Its switch
  (`shieldBar`) is off by default.
- The Raid List is saved per character (`raidTools.raidLists`, keyed by `ns.CharKey`) as up to 10 named
  lists (`lists`, with `current` the one shown); a character's first list, and each new one, is a preset for
  its class and role. A character saved with the older single `entries` list has it moved into a first list
  called Raid Night when read. Opened at a day and time, it opens once per day,
  checked every 30 seconds only while that option is picked.
- Each Raid List entry can carry `need`, how many you want (1 when unset, so old lists read as before).
  With Yellow When in Bank or Mail on, the count is bags only and the mail part is what the mailbox held the
  last time it was open on that character (`mail` on the character's record, shared by its lists): the game only lists mail while the mailbox is
  open. A list is shared with its name as `!NFRL1!` plus a serialized, deflated table, outside the profile;
  an import adds it as a new list, or replaces the list with that name after a confirmation.
- The Raid List window grows with its list up to `VISIBLE_ROWS` (15) rows and scrolls past that, so a long
  list stays on screen. `SCROLL_ROOM` (12) is the slim scroll bar's width plus its gap.
- The marker bar's buttons are secure: it is built, laid out and shown or hidden only out of combat,
  and a change in combat waits for `PLAYER_REGEN_ENABLED`. `IsRaidMarkerActive` can return a secret,
  so the placed-marker line uses `SetAlphaFromBoolean`.
- The raid cooldowns came from the separate Progress Raid Tools addon. While that addon is enabled they
  stay off here (same addon-message prefix, macros and /prt), asked by enable state as they load. Its
  saved settings do not move over. They use the `ProgressRT` prefix and the `PRT PI`, `PRT PI ME`,
  `PRT INN` and `PRT INN ME` macro names, so players on either addon share cooldowns, targets and kick
  blocks.
- The raid cooldowns start nothing until Raid Tools and one of their five switches are on; then every
  file's `CD.OnReady` runs once. Turning them all off again stops their displays and most events, and a
  reload stops the addon-message listeners.
- Their saved settings are read through `CD.Settings()`, one table per store that falls back to the
  store's defaults. A default that is a table (`off`, `order`, a colour, a position) is copied into the
  profile on first read, so changing it never changes the default.
- The cooldown list knows another player's buff without reading it: each member gets an `AuraContainer`
  filtered to the tracked spell IDs, and whether the container laid out an aura (`IsMouseOver` over its
  bounds) says the buff is there. `EvaluateColorValueFromBoolean` carries timer state the same way; the
  `/prt cd door` value check says whether this client returns those values exactly. Both still work while aura
  data is secret, and either may stop working in a client update.
- Forever has one specialization per class, and its spells are ranked: each tracked spell lists every
  rank's buff and cast ID. castOnly spells (interrupts, stuns, AOE taunts) leave no buff, so other
  members' are timed from their casts, which the game can hide in boss fights. Frost Trap shares
  Freezing Trap's cooldown.
- Combat res (Taka's ask) is castOnly too: Rebirth (30 minutes), a Soulstone use (Soulstone Resurrection
  20707 and 20762 to 20765; the 30 minutes are the stone item's cooldown) and Reincarnation (used as 21169,
  60 minutes, 10 less per rank of Improved Reincarnation 16184, 2 ranks), from wago.tools SpellCooldowns and ItemEffect,
  product wowf. Reincarnation is why `CD_MAX` is an hour. A Soulstone has no spell cooldown to read, so a
  warlock never shares it; their row is timed from the cast.
- A buff that cannot be tied to its caster (Blessing of Protection, Innervate, Power Infusion) goes to
  the player if they just cast it, else to a member who shared that target, else to the member it
  landed on if their spell was ready, else to the first member with it ready, else the closest to ready.
- Players with the addon share their own cooldowns (`C2;id:left,...`, 0 when ready), and a shared state
  replaces what their row guessed from buffs and casts. The game hides your own cooldowns in any combat,
  so in combat yours are timed from your last cast; a cast GUID names its spell when the spell ID is
  hidden. Messages wait out the chat lockdown of boss fights and go at `ENCOUNTER_END`.
- Your cooldowns are sent after a cast only when it is a tracked spell, shares a tracked spell's name,
  is hidden, or is Cold Snap (`sync.resets`, 12472), which finishes Ice Block's cooldown; a held send also
  goes at your next cast.
- The cooldown list keeps a diagnostic log, `cdLog` (600 lines) and `cdBoss` (200, boss starts, ends and
  held messages), in `raidTools` in the account settings, so testers can send their SavedVariables file.
- The request popups answer any whisper during chat lockdown, since the sender and text are secret then;
  the popup shows the sender, which can be drawn but not read. A secret cooldown read shows the request
  anyway. Macro names set from your target keep the realm so cross-realm whispers resolve. The macro
  limit is the literal 30: `Constants.MacroConsts.MAX_CHARACTER_MACROS` is nil on Forever at runtime.
- Taunt Alerts key each taunt by the caster's GUID, since names can be secret in combat. Each AOE taunt
  holds the mobs 6 seconds and has a 600 second cooldown (Forever 1.60.1); a taunt known from a shared
  cooldown is timed from the cooldown left.
- A kick block line can start with a label ending in a colon (Boss1: to Boss5:, Focus:); names never
  contain one. Lines without one go in order from boss2. A name typed with a realm matches on the name.
  The box times a cast from `UnitCastingDuration`, a duration object, since `UnitCastingInfo`'s times can
  be secret. Packed for sending, lines are joined by `/`, which no name can contain.
