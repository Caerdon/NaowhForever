# Quality of Life

The QoL features, shipped as their own addon (`NaowhForever_QoL`): one file per feature, each
with its rules, its drawing and its settings card at the end. They share one settings store,
`ns.QoLSettings`, which stays in the core (`Core/Settings.lua`) because the core and other modules
read it too; its on/off switches come from `ns.FEATURES.qol` (`Core/Features.lua`). Turn the addon
off (Settings > Modules) and every QoL feature is gone, the Top Bar with them.

## Layout

```
NaowhForever_QoL/
  NaowhForever_QoL.toc             its metadata, and one file line: QoL.xml
  QoL.xml                          every file, in load order
  Constants.lua                    the numbers, colors and patterns several QoL features share (ns.QoLConstants)
  Glimmer/                         Glimmer, its own tab: herbs, ore, chests and quest objects light up as you walk up
    Glimmer.xml                    its files, in load order, included by QoL.xml
    Glimmer.lua                    its settings (ns.GlimmerSettings), its table (ns.Glimmer, G), its categories
    Constants.lua                  the names, game settings, timings and limits its files share (G.C)
    Data/Nodes.lua                 every herb, vein and chest by object ID, with the skill it needs (G.NODES),
                                   from Tools/build/glimmer_nodes.py
    Data/Spots.lua                 where herbs and veins grow and chests spawn, packed into one string (ns.GlimmerSpotsPacked),
                                   from Tools/build/glimmer_nodes.py
    CVars.lua                      the game settings it changes, saved first and put back (G.CVars)
    Target.lua                     what the soft interact target is, its reach and its skill-up chance (G.Target)
    Spots.lua                      where herbs, veins and chests are, unpacked on first use, and the ones gathered (G.Spots)
    View/Style.lua                 its look: skill colors, effect sizes and timings (G.Style)
    View/Effects.lua               the five effects on a frame, over the world and on the previews (G.Effects)
    UI/Conflict.lua                the question when another addon changes the same game settings (G.CheckOthers)
    UI/Highlight.lua               the effect and its line on the target's nameplate, the game's cog there
                                   at one size, and its events
    UI/Minimap.lua                 where herbs and veins grow and chests spawn, as icons on the minimap
    UI/MapPins.xml                 the Gathered pin's template, and the file that fills it
    UI/MapPins.lua                 every spot herbs and veins grow and chests spawn, and the ones you gathered, on the world map, noted as you loot them
    UI/ChestAlert.lua              Chest Alert: a toast and a sound the first time Glimmer's soft target is each chest
    UI/SettingsPage.lua            its tab, QoL > Glimmer, declared as cards, with its previews
  TopBar/                          the Top Bar, its card on QoL > Interface; its own README has its files
  Interface/
    SpellEfficiencyData.lua  each mana spell rank's healing or damage (ns.SpellEfficiencyData) and their talents (ns.SpellEfficiencyTalents), generated
    SpellEfficiency.lua Mana Efficiency on spell tooltips, its Preview Tooltip and the Tooltips card's preview; ns.SpellEfficiencyOf, the numbers both it and the report show
    SpellEfficiencyReport.lua  the Mana Efficiency window (ns.OpenSpellEfficiencyReport, /nf efficiency): every rank of your mana spells
    GlobalCopy.lua      /copy, and tooltip IDs with their copy shortcut (the card is Shared/UI/CopyCard.lua)
    HideClutter.lua     UI Clutter
    MinimapButtons.lua  Minimap Buttons: other addons' minimap buttons in one flyout beside the minimap
    UnitNames.lua       Names Over Heads: guild names, guild titles, player titles, and pet, guardian and totem names
    HDR.lua             HDR: the game's HDR and Peak Brightness
    ConsoleVariables.lua  Console Variables: every console variable with its value and default in a window
                        (ns.OpenConsoleVariables), to change, export and import (ns.ImportConsoleVariables),
                        and the pinned ones put back at login
    ChatZones.lua       Chat Zones
    WhoZonesData.lua    each subzone's zone by area ID (ns.WhoZones), generated from the game's AreaTable
    WhoZones.lua        Who Zones: the zone after a subzone in /who results, in chat and in the Who list
    TradeFilter.lua     Trade Spam Filter: hides spam in Trade chat, and the last hidden messages on a button
    MuteSoundsData.lua  the sound files each Mute Sounds toggle silences (ns.MuteSoundFiles), by file data ID
    MuteSounds.lua      Mute Sounds: the game sounds you pick, silenced with MuteSoundFile
    ScoutData.lua       Scout's creature abilities, tameable beasts and what they teach (packed), armor by level
                        and pet ability ranks, generated
    Scout.lua           Scout: abilities, armor, pet family and what a beast teaches on a creature's tooltip,
                        and the Higher Rank Alert
    TownMailboxes.lua   mailboxes by map (ns.TownMailboxes), generated
    TownSpiritHealers.lua  spirit healers by map (ns.TownSpiritHealers), generated
    TownTravel.lua      boats and zeppelins by map (ns.TownTravel), generated
    ZoneExits.lua       each zone's exits (ns.ZoneExits), generated
    TownMap.xml         TownMap.lua, the town pin templates, then MapPinsPanel.lua
    TownMap.lua         the town pins on the world map and minimap, and the Map Options and Map Pins cards on the Map & Pins tab, /naowh townaudit (ns.TownAudit)
    MapPinsPanel.lua    the Town Pins button on the world map and its drawer of which town pins show
    MapSize.lua         Map Window: the windowed world map scaled by a corner grip, moved by its title bar
    MoveWindows.lua     Game Windows: the game's windows dragged by their title bar and sized with Ctrl and the wheel
    MapOverlays.lua     each zone map's explorable areas (ns.MapOverlays), generated
    Unexplored.xml      the unexplored pin template, then Unexplored.lua
    Unexplored.lua      Unexplored Areas on the world map
    QuestAreaTint.lua   Quest Area Tint: the world map's quest objective areas in a chosen color
    ZoneLevelsData.lua  each zone's level range (ns.ZoneLevels), generated
    FishingLevelsData.lua  each zone's Fishing skill range (ns.FishingLevels)
    ZoneLevels.lua      Zone Levels and Fishing Levels on the world map
    ZoneInfo/           Model.lua (zone details), View.lua (panels), Runtime.lua (map and HUD lifecycle),
                        SettingsPage.lua (Map & Pins card), loaded by ZoneInfo.xml
    Find.lua            the Find window (/nf find): town services, mailboxes, spirit healers, quests and rares, nearest first
    SkyborneData.lua    the Skyborne spots every player starts with (ns.SkyborneSpots), MIT notice inside
    SkyborneSpots.xml   the Skyborne pin template, then SkyborneSpots.lua
    SkyborneSpots.lua   Skyborne Spots on the world map
    Waypoints.lua       the Waypoint Pin (ns.WaypointPinOn)
  Cursor/
    CursorClip.lua      Combat Cursor Clip
    Crosshair.lua       the Crosshair (ns.MeleeRangeSpell)
    MouseRing.lua       the Mouse Ring
  Combat/
    CoTank.lua          the Co-Tank Frame and its debuffs
    HealerMana.lua      Healer Mana
    CombatAlert.lua     Combat Alert
    CombatTimer.lua     Combat Timer
    CursorCooldown.lua  Cooldown at Cursor
    GcdTracker.lua      GCD Tracker (ns.GCDSpell)
    FocusCastBar.lua    the Focus Cast Bar
    DamageMeterLayout.lua the game's damage meter Bar Height, saved in the active Edit Mode layout
    DamageMeterPreview.lua the card's preview: a mock of the game's meter drawn with the card's picks
    DamageMeterSkin.lua the card Default Damage Meter: the game's meter in the theme, and its place
    StealthReminder.lua the Stealth Reminder
    PetTracker.lua      the Pet Tracker
    SpellQueue.lua      Spell Queue: the game's Spell Queue Window
  Questing/
    BuffThanks.lua      Buff Thank You Message and its line editor
    Invites.lua         the people you keep an invite button for and their editor (ns.InvitePerson,
                        ns.InviteAll, ns.ShowInviteEditor)
    GroupButtons.lua    On-Screen Buttons (Invite, your invite buttons, Invite All, Disband)
    FreeForAll.lua      Always Free for All, the party loot method while you lead
    DeclineRequests.lua Decline Requests, duels and party invites turned down before their popup
    LayerSwap.lua       Auto-Accept Layer Swap, confirming the game's layer swap prompt on joining a group
    WhisperInvite.lua   Whisper Invite, inviting players who whisper you one of your words
    AutoAccept.lua      Auto Accept: summons and resurrections accepted for you, and releasing in battlegrounds
    QuestProgress.lua   Announce Quest Progress, your quest objective updates said in party chat
    QuestLinks.lua      Quest Levels in Chat, the level on quest links said in chat
    QuestItems.lua      Quest Item Info, the quests an item is for on its tooltip, learned from your quest log
    LeftoverQuests.lua  Leftover Quest Items: quest items whose every known quest is handed in, deleted one stack a click
    FinderRoles.lua     Group Finder Roles, the Groups and Players tabs, role buttons and class picks on the Group Finder
    TalentPoints.lua    the unspent talent points reminder
    LegacyPoints.lua    the optional unspent Legacy points reminder
    ClickCasting.lua    Click Casting Button, under the spellbook
    QuestAutomation.lua accept, hand in and share quests, saved reward picks (ns.QuestRewards)
    RewardList.lua      the Saved Quest Rewards window (ns.OpenQuestRewards)
    PlayerHistory.lua   Player History (ns.PlayerHistory), read by the Naowh Inspect panel
    Disband.lua         removing everyone from your group (ns.DisbandGroup), for the Disband button
    Trainer.lua         the trainer popup and rank swaps (ns.TrainerRankCheck, ns.TrainerForgetKept),
                        and its card on the Training Planner's page
  XP/
    GroupXP.lua         Group XP
    XPTicker.lua        XP per Hour (ns.ResetXPTicker)
    XPBarFX.lua         the XP Bar's effects and hover breakdown (ns.XPBarFX)
    XPBar.lua           the XP Bar (ns.XPBarColor, ns.ResetXPBarSession, ns.ResetXPBarLayout), its look
                        (ns.XPBarLook) and the fade of Blizzard's bars (ns.HideBlizzardBar)
    RepBar.lua          the Reputation Bar: your watched faction drawn with ns.XPBarLook
    WatchList.lua       Watch List: the reputations, currencies and items you pick, in a small window
  Loot/
    LootCard.lua        the one card on Loot & Items that Looting, Vendors, Auction Prices and Mail & Alts join
    DeleteConfirm.lua   Type DELETE For You, and the Looting card
    LockboxData.lua     the Lockpicking skill each lockbox needs (ns.LockboxSkills), generated
    Lockboxes.lua       Lockpicking Skill on lockbox tooltips
    QuestSellPrice.lua  Quest Reward Sell Price on quest reward tooltips
    Durability.lua      the low durability warning
    LootConfirm.lua     Skip Bind on Pickup Confirmation
    WaylaidCratesData.lua what each Waylaid Crate can be filled with (ns.WaylaidCrates), generated
    WritRequestsData.lua the item each Craftsman's Writ asks for (ns.WritRequests), generated
    VendorSoldData.lua  the items vendors sell for copper and what one costs there (ns.VendorSold, ns.VendorSoldLimited, ns.VendorSoldSide), generated
    PriceShare.lua      Prices for Other Addons: Auctionator's price API (`Auctionator.API.v1`) answered from Auction Prices
    AuctionPrices.lua   Auction Prices (ns.AuctionPrice, ns.AuctionListed, ns.AuctionOtherPrice, ns.AuctionAge, ns.AuctionScanSummary, ns.AuctionScan), from your scans (fast, or page by page), the listings you see (ns.AuctionSeen) or the release's prices, Scan on Opening, Waylaid Crate Prices, Craftsman's Writ Prices, Sold by Vendors
    AuctionSeen.lua     Auction Prices kept as you go: the browse list, an item's listings and your own posts, read as the game sends them
    FoodBar.lua         the Food & Drink Bar (its food and potion lists are Shared/Game/Consumables.lua)
    BagSpace.lua        Bag Space (ns.BagSpaceRescan; ns.BagSpace for its ignore list)
    DestroyCheapest.lua the bags-full offer, the state the scan, the popup and the delete share (ns.DestroyCheapest)
    DestroyCheapestScan.lua which bag and loot items are safe to offer, and what they are worth
    DestroyCheapestDestroy.lua the click that picks a bag item up and deletes it
    DestroyCheapestPopup.lua the bags-full popup, its ignore list and its settings card
    BagSpaceIgnore.lua  Bag Space's Ignore List window (ns.ShowBagSpaceIgnoreList)
    Alts.lua            your characters per realm and faction (ns.AltRealm, ns.AltList, ns.OpenForgetAltMenu)
    LootFeed.lua        the Loot Feed, gold per hour and quick loot (ns.ResetLootFeedSession, ns.LootFeed)
    GoldPerHourCard.lua the Gold per Hour Box as a card: rate or session total, clock and zone, earnings in coin columns, kills, a stripe of value by quality
    LootAlert.lua       Loot Alert: a toast, a chat line and a sound when one loot is worth at least the amount set for its quality or for money (LF.Alert)
    LootZones.lua       Start in Farm Zones: the session starts as you enter a farm zone, pauses as you leave
    LootFeedSettings.lua the Loot Feed's settings card and the live preview it edits
    LootSession.lua     the Loot Session window: the session's breakdown, the mobs killed, every item gold per hour counted, the
                        farm history by day, zone and mob, Prices, Report and Reset Instances (ns.OpenLootSession)
    LootRolls.lua       Loot Rolls: the group's choices, rolls and winner for each drop, in a small window
    RollBars.lua        Roll Bars: Blizzard's Need / Greed / Pass popups restyled, with roll counts, who rolled and a BiS glow (ns.RollBars)
    RollBarsSettings.lua the Roll Bars settings card and the preview it edits
    Restock.lua         the Restock Reminder, Auto Repair and Auto Sell Junk
    RestockItems.lua    the Restock Reminder's own item list window (ns.ShowRestockItems)
    BulkBuy.lua         Bulk Buy: a Shift-click on a vendor item asks how many to buy, past one stack
    GearReminders.lua   Gear Reminders: an icon while you wear Cloak of Hermitic Bliss in Wailing Caverns or a fishing pole, the Argent Dawn Commission swap, and a missing weapon
    FishingData.lua     the Fishing spells by rank and the lures by the skill they add (ns.FishingData)
    FishingGear.lua     the fishing gear One-Key Fishing puts on first, and putting back what it replaced (ns.FishingGear)
    Fishing.lua         One-Key Fishing: the key, double right-click, the lure and gear steps
    FishingSounds.lua   Louder Splash
    FishingLoot.lua     Auto Loot While Fishing
    ScrapMarker.lua     the Junk Marker (ns.ScrapMarker), read by Bag Space and the Junk List
    BankMove.lua        moving items between your bags and the character bank, one move at a time (ns.BankMove)
    BankMarker.lua      bank marks, selective grey selling and character bank deposits (ns.BankMarker)
    BankGroups.lua      Bank by Group: rules per Market group, Restock, Empty and Restore Bags at the bank (ns.BankGroups)
    BagCleanup.lua      Bag Clean-up, the everyday Bags & Junk settings on one card, and the value cap Bag Space and Destroy Cheapest read
    ScrapList.lua       the Junk List window (ns.OpenScrapList, /nf junk)
    Mail.lua            Alts and Attach buttons at the mailbox, mail marks (ns.MailMarker), the expiring mail warning
    MailGroups.lua      Mail by Group: each Market item group's alt, and the Send Groups button at the mailbox
    Characters.lua      what each character was like when last played (ns.Characters), for the Characters window
    CharactersWindow.lua the Characters window (ns.OpenCharacters, /nf characters) and its two cards
    TaskList.lua        Task List: ready profession cooldowns, mail and the Shopping List across your characters, in a small window (ns.TaskListRefresh)
  Travel/
    FlightData.lua      each flight route's flown length (ns.FLIGHT_ROUTES), generated
    Flight.lua          the Flight Timer, Flight Games and flight times on the flight map
    FlightPoint.lua     zone-entry and nearby-town flight point reminders
    LavaJumps.lua       Lava Jumps: the countdown to the next lava tick, its jump window and each jump's grade
    TransportData.lua   each boat and zeppelin stop with its period and dwell, generated from Journeys data
    TransportRoutes.lua each timed ship: cycle, zones, docks and trigger segments (ns.TransportRoutes), generated
    TransportSchedule.lua a timing of each ship from a ride on Forever, used until it is timed in game (ns.TransportSchedule)
    TransportTimes.lua  saved per-realm server-clock sightings and ride timings (ns.TransportTimes)
    TransportRide.lua   times a ship as the player rides along one of its trigger segments (ns.TransportRide)
    TransportShare.lua  ride timings sent to and kept from your group and guild
    TransportPeers.lua  timings heard from ForeverTransport's and NauticusClassic's users, and asked of them
    TransportCalls.lua  the Dalaran skycutter timed from its dockmasters' arrival calls (ns.TransportCalls)
    Transport.lua       Boat and Zeppelin Timers: its minimap pins, their tooltips, the world map's dock times, the Zone Timer and Travel settings
    AimTrainer.lua      the Aim Trainer (/nfaim, ns.AimRules, ns.AimPlay, ns.AimOffer)
    AimBoard.lua        the Aim Trainer's leaderboard (ns.AimBoard)
    QuizData.lua        the quiz questions (ns.QUIZ_QUESTIONS)
    Quiz.lua            the Quiz (ns.ToggleQuiz, ns.QuizOffer, ns.QuizDismiss)
    DailyWordData.lua   the Daily Word's answers and accepted words, generated
    DailyWord.lua       the Daily Word (/nf word, ns.DailyWordPlay, ns.DailyWordOffer, ns.DailyWordDismiss)
    BlockDrop.lua       Block Drop, the falling-blocks game with Hold and a three-piece queue (/nf blocks, ns.BlockDropPlay, ns.BlockDropDismiss)
  Media/
    crosshair_ring.tga  the Crosshair's ring
    MouseRing/          the Mouse Ring's rings, glows and trail
    Glimmer/            Glimmer's glow, flare, ring, beam and bracket, drawn by
                        Tools/media/make_media.py
    Flight/             the Flight Timer's Land Early and game button icons, drawn by
                        Tools/media/make_media.py
    TopBar/             the Top Bar's button icons and resting glyph
    QuestArea/          Quest Area Tint's fill and edge in each color, drawn by
                        Tools/media/make_media.py
  README.md           this file
```


## Why

- Chest Spots and Chest Alert count only world chests (ns.GlimmerWorldChests): a chest whose loot is more
  than a quest item, so a quest's chest is left out. Both follow Light Up Chests, which also keeps
  Glimmer's soft target settings on.
- Chest Alert hears of a chest only through the soft interact target, so it reaches no further than
  Glimmer's Range setting. Forever's client data has two vignettes and no chest among them, so there
  is no vignette event for a chest further off, and Find Treasure's minimap dots are not readable from
  addon code.

- Glimmer records gathered nodes at LOOT_READY from known herb and ore object GUIDs in the
  loot sources. This works without a soft-interact target or Interact Key: Gamepad mode
  temporarily overrides SoftTargetInteract, so that target need not be available. Corpses,
  unknown objects and secret GUIDs do not count as gathered nodes. Reopening the same node's
  loot does not count it again; source quantities are not the number of times gathered.
  Loot can be taken without Glimmer receiving LOOT_OPENED, so waiting for the window event
  can miss a vein entirely. Only one gathered source is recorded for a loot window.

- Under Forever's Gamepad interface style (`ns.GamepadStandDown()`) the features that hook, move or
  add to the game's own windows stay off and their settings say why: Zone Info and the Town Pins
  button on the world map, the Map Window, Type DELETE For You, Auto-Accept Layer Swap, Decline Requests,
  Accept Summons, Saved Quest Rewards, Hide Blizzard Loot Window, the Alts, Quick Attach and Send Groups buttons on the
  mailbox, the Scan Prices button, Group Finder Roles, Zones in Group Finder, Land Early Button, Glow New
  Abilities and the Click Casting Button. That
  style opens and navigates those windows, popups and action bars from secure code, and our work on
  them would taint it, blocking its gamepad bindings in combat. EllesmereUI's matching features
  stand down the same way.
- The Click Casting Button is a secure macro button that runs the game's own Click Casting slash
  command (`SLASH_CLICKCASTING1`), so the game opens its window from secure code. Calling
  `ToggleClickBindingFrame` from our code would show a UI panel from tainted code and taint the
  panel layout. The button is protected, so it is hidden and unanchored from the spellbook at
  PLAYER_REGEN_DISABLED, and comes back after combat if the spellbook is still open.
  The command is registered per game mode (`SlashCmdList.CLICKCASTING`) and its text is a game string
  (`SLASH_CLICKCASTING1`); without either the macro would do nothing, so the button is never built and
  the card says Click Casting is not available.
- Minimap Buttons only gathers LibDBIcon buttons: every one is an addon's own plain button, listed by the
  library (`GetButtonList`), never a secure or Blizzard frame, and `IsProtected` is checked anyway. It never
  reparents or moves them: it hides each with the library's own `Hide` (which writes nothing to the owning
  addon's settings) and an `OnShow` hook keeps it hidden when the library or its addon shows it again; the
  flyout draws its own buttons from each data object (icon, `OnClick`, `OnTooltipShow`, `OnEnter`), which is
  how any LibDataBroker display shows a launcher. Off again, the library's `Show` puts each one back where
  it was. Only buttons showing when gathered are taken, and only those are put back: ones their addon hides,
  by `db.hide` or with its own setting, are left alone. Gathering and putting back wait for
  the end of combat.
- Many addons draw their own minimap button without LibDBIcon, so it also sweeps the children of
  `Minimap` and `MinimapBackdrop`. These have no data object to draw from, so the real button is reparented
  into the flyout, scaled to a cell, with its round border and background textures
  (`RINGS`: MiniMap-TrackingBorder and UI-Minimap-Background) hidden. It takes only a
  shown, unprotected, named `Button` at least `MIN_WIDTH` wide whose name does not end in a digit (pins
  are numbered), and only if `issecurevariable` says an addon other than ours made its global: Blizzard's
  own frames are secure. `OnShow` and `OnDragStop` hooks put it back in its cell when its addon re-anchors it to the map. A drag
  still lets the addon save a new map angle, and switching off restores the anchors from gathering, so that
  angle shows only once the addon next places its button.
  Off again, its parent, scale, anchors and textures are restored. The sweep runs at login, on entering the
  world and on every open out of combat, so a button made late joins the next time the flyout opens; one
  gathered or shown while the flyout is open is sorted in at once.
- The Damage Meter Skin never hides or re-lays out the game's meter: it recolors its textures and
  fonts after the game sets them (hooksecurefunc on each entry, a scroll box callback for new
  ones), and remembers the art, the font with its flags and shadow, and the bar's atlas to give
  them back when the switch is off and nothing is picked. It reads no damage numbers, which are secret in combat.
  Bar Texture swaps the file on the bar's own texture, which the game only ever colors. Font and
  Outline are written once per change of a setting, since the game never sets them again; the
  colors are the theme's tokens until one is picked, as in the Damage Meter module.
  The title bar fade, the scroll bar and the opacities are `SetAlpha` and `SetVertexColor` calls on the
  game's own parts, never a Hide. A tick of ours (a frame made only while one of them is on) moves the
  title parts toward the mouse state and puts the scroll bar's alpha back, since the game's own
  emphasis animation sets it again. The tick sleeps: an `OnEnter` hook on the window and its
  children (the entries as they are acquired) wakes it, and it stops one second after the mouse has
  left and the fade is done, so an idle meter runs nothing. The window border is a frame of ours
  round the window. The title bar's buttons are greyed with `SetDesaturated` and tinted with
  `SetVertexColor`, their first look remembered to give back; sizes are one setting each for the
  names, the amounts and the title, 0 keeping the game's own, which Edit Mode's Text Size still
  scales.
- Theme (`damageMeterTheme`) is only where a color that was not picked comes from (`Resolve`): the game's own
  (Blizzard), the addon's current theme (`ns.THEME`, the default), or the palette of one of the themes, read
  from `ns.ThemePalette` and kept until the next apply (`Token`, `palettes`). A color that is picked applies
  whichever it is, so every row works in all of them, and choosing a theme repaints at once with no reload,
  since the meter reads the palette as it paints. Everything that follows the theme reads it the same way
  (`Color`): Accent bars, the Accent scroll bar and the icon borders are the chosen theme's, not the current
  one's. With Blizzard a flat texture that has no color goes back to
  its atlas (`Unflat`), a text keeps the color it had, the bar's shadow and edge stay, and the spell panel's
  opacity waits for a color of its own or the Window Color (the row says so). That look has its own Font, Bar
  Color, Bar Texture and Icon Border (`damageMeterGameFont`, `damageMeterGameBars`, `damageMeterGameTexture`,
  `damageMeterGameIconEdge`), which start as the game's own, so it does not leave the text in the addon's font,
  the bars in the theme's accent or its gradient, nor the icons bordered (`FontPath` answers nothing for the game's
  face, and `Face` then writes the face the text had). Each is a row of its own that the other look hides, so the
  card's Reset and its count of changes see every one.
- The Reskin switch is the theme's colors, not the switch of the whole card. The skin runs when it is on or when a
  row of the card has been picked (`Customized`: each of `PICKS` that is not its default, read through `Raw` and
  `Default`, once and kept until a setting changes or a profile is applied, since the hooks ask at every refresh of
  every bar), so a player who wants the game's own look with a font, a hidden timer or a bar opacity does not have
  to reskin. With it off, `Blizzard()` is true and `Token` answers nothing: every color that is not picked is the
  game's own, exactly as with the Blizzard (Default) theme, and the rows are that look's. Nothing picked and the
  switch off runs nothing, as before: no hook, no tick, and the first pick starts it. Theme is the only row that
  waits for the switch. The picks of the theme look's own (`damageMeterBars`, `damageMeterTexture`,
  `damageMeterIconEdge`, `damageMeterFont`) are not in `PICKS` for that reason: they do nothing with it off.
- Picks only apply with the Reskin switch off once `damageMeterPicksLive` is true, which the first change of a
  row in `PICKS` sets. Before that release the picks only applied with the switch on, so a player who picked
  colors, turned Reskin off and kept the game's look would otherwise have them painted on it after updating.
  Their saved picks are not touched: they apply with Reskin on, as before, and with it off from the first pick
  the player makes, all together.
- The title bar's timer, session button, settings button and minimize button are each switched off with
  `SetAlpha(0)`, never a Hide, and a post-hook on each one's `SetAlpha` puts a part the game raises back to 0
  (`Title.KeepAlpha`); the title fade keeps them at 0 (`TitleAlpha`) and nothing picked, with the reskin off, gives
  them back. The
  list's button is two switches, since it is a text and an arrow: the text is `TypeName`'s own opacity, and the
  arrow is every texture of the dropdown but its texts (`Title.Inner`: a text answers to `SetVertexColor` as a
  texture does, so the object type is asked, and each is given back its own opacity, since a highlight
  starts at 0). A hidden part is also made one pixel wide (`Title.Fit`, its width kept to give back, and a
  post-hook on `SetWidth` for the game's own), so what the game anchors to its edge closes the gap instead of
  leaving the room it had; the list's button closes only when both of its switches are off. A hidden button
  still takes a click where it was, as an opacity of 0 does not turn the mouse off.
  The game hangs the list's button from the timer's right edge, so the timer is in front and the title after it,
  and `Title.Layout` leaves that order: the timer is one anchor of its own and a width of 0, so it is as wide as
  its text and the title is at the far left when there is no time, and a post-hook on the timer's `SetPoint` and
  `SetWidth`, on the dropdown's `SetPoint` and on the title's `SetText` lays it out again when the game or the
  list changes. The two X offsets move one part each: the timer's moves the timer, and the button, which hangs
  from it, is given the same offset the other way so the title stays; the title's moves the text only. Only the
  game's own anchors are added to (`Title.homes`, read once and given back when the skin goes off, and not read at
  all when an offset is secret: the part then stays where the game has it), and nothing is measured: where a
  text starts and how wide it is are numbers the game keeps secret in some states, and adding them raised
  "arithmetic on a secret number value" and cut the rest of the skin short. A timer hung after the title was
  tried and dropped: the title's frame can be as wide as the window, so the end of it is not the end of the text,
  which could not be measured. The timer's offset puts it there when it is wanted.
  The game anchors the title's text flush to the arrow (an x of 0), so while the arrow shows the text's left
  anchor, and only that one, is given `TITLE_GAP` (4) pixels more, and a hidden arrow has no gap. The gap waits
  for a pick (`Title.Spaced`: `damageMeterPicksLive`, or a title bar option that is not its default), so a
  player with Reskin on who picks nothing keeps the title where it was before. Themed buttons
  tint the art of the buttons only (`Title.Glyphs`): the list's text and the session's letter are texts with colors
  of their own, and tinting them changed the title. The parts are anchored in an
  order where no anchor depends on what depends on it (the game raises "Cannot anchor to a region dependent on
  it" otherwise). `Title.placing` keeps the layout's own `SetPoint` and `SetWidth` from laying it out again
  through the hooks; `Apply` clears it, so a layout that raised an error does not stop the next one.
- The skin's title bar parts are fields of one `Title` table, not locals: the file is close to the 200 locals
  a Lua 5.1 chunk can have.
  The right-click menu is a hook on the window's
  `OnMouseUp`, made only when Right-Click Menu is on, that opens `ns.ContextMenu` with a checkbox for
  each switch, so a part that was switched off can be switched on from the window.
- The card's preview (`DamageMeterPreview.lua`) is a mock of the meter on the card's stage (`studio`), not the
  game's own window: the game shows sample bars only inside Edit Mode (`SetIsEditing`), and calling that from an
  addon taints the meter's own refresh, which reads data that is secret in combat. The mock is drawn from
  `ns.DamageMeterLook.Describe` (what each pick makes of each part, from the same functions the skin paints with,
  so the two cannot say different things) and from the game's own settings in `DamageMeterLayout` (width, bar
  height, spacing, icons, class color, style, opacities and text size), so it follows every row at once, with no
  reload and no fight. Its art is the game's own atlases, with the buttons sized and anchored as the game's templates
  have them (the mode button `common-dropdown-a-button-shadowless`, the cog `...-settings-shadowless`, the session's
  box `common-dropdown-c-button` reaching 7 pixels past its frame). Nothing in it is read from the game's window.
  The page is drawn again for a change of the card's own settings, but not for the game's (they are saved through
  Edit Mode and `DamageMeterLayout` keeps the value on its way), and not while a slider is held, so the preview
  repaints itself: a frame after any QoL setting changes (after the skin has taken it, so it reads what the skin
  will paint) and whenever `DamageMeterLayout` changes a value (`Refresh`). It does nothing while it is not shown.
  Its stage has one height, so the page does not move under a slider: a window taller than the stage is scaled.
- The card is in sections (Game Settings, Look, Window, Bars, Text, Title Bar, Spell Panel, Reset). The game's own
  settings are first, in a section of their own, since they are written through Edit Mode and the game may only
  take them at a reload (the row says so); the skin's rows are below, and work with the Reskin switch off too.
- The game's own settings in it (`DamageMeterLayout.lua`) are the game's list for its damage
  meter, written through `C_EditMode`: it copies the manager's layout info (never writes into it),
  changes the values in the copy and saves that, so the game applies it with its own code and
  nothing of its is tainted. Each value is stored as Edit Mode stores it: the setting less the
  slider's minimum (Bar Height, Window Width and Height), less the minimum over the step (Bar
  Spacing, Text Size, Window and Background Opacity), or the enum itself (Bar Style, Numbers,
  Visibility).
  Before the first change since login it keeps every value and a backup string of the layout,
  which Restore Game Settings puts back. It refuses in combat, with Edit Mode open and on the game's
  built-in layouts, says why in a note under the row, shows the value on its way until the save
  is done, and waits half a second after a slider stops, since every save re-lays out the game's
  systems. Window Width and Height wait for Move and Resize to be off, since that anchors the
  window on its own.
- Move and Resize re-anchors the primary session window to the screen and sizes it, since the game
  leaves that window to Edit Mode (`CanMoveOrResizeSessionWindow` is false for it). Only the session
  window moves: the Edit Mode frame it hangs from is never touched, and the game's own window setup is
  followed by ours (hooksecurefunc on `SetupSessionWindow`). The drag and the grip are `HookScript`s
  beside the game's own, which return early for this window, and the game's per-window lock is
  respected. Switching it off anchors the window to its parent again exactly as the game did. Windows
  2 and 3 are the game's own to move.
- QoL is optional: the base and every other module read what they need from it behind a nil
  guard, never at load, and the data they share with it lives in the core (`Core/Settings.lua`,
  the Alerts group in `Core/AlertStack.lua`, Naowh's setups in `Core/Profiles/Setups.lua`) or in
  `Shared/` (the copy cards, the town NPCs, the food and potion lists).
  `Tools/regression/test-module-boundaries.lua` checks it.
- The Top Bar lives in `TopBar/`, loaded last, after the QoL features it sits beside. Its on/off is
  its card's switch on QoL > Interface, and it keeps its own store, `ns.TopBarSettings` (the
  profile's `topBar` table): it was a module addon of its own (NaowhForever_TopBar) before it moved
  into QoL, and the same table means every setting carried over. An old NaowhForever_TopBar folder
  is switched off at login (`RETIRED_ADDONS` in `Core/Core.lua`), with a reload offered when it
  loaded. In that one session the old addon, which loads after QoL, has the bar: `TB.On` is false
  while it is loaded, and the QoL copy declares no card while it is enabled, since the old copy
  stops on a second `topBar` card. The enable state is asked for all characters, as the player
  may not be known yet while QoL loads; a folder enabled only on other characters costs the card
  for one session.
- The Trainer Popup card is declared here, on QoL > XP with Talent Points, so it goes when QoL is
  off. The Bag Space and Food & Drink key binding names live in `Core/Commands.lua`, so the key
  bindings read right with QoL off, where the Bag Space key says so.
- QoL loads after the core now, not between the profile strings and the Badges: nothing in the core
  reads a QoL field at load.
- `Constants.lua` holds the numbers several features share: `PERCENT` (100), `ROUND` (0.5, added
  before `math.floor` to round to the nearest), the icon crops that cut the game's own border off
  an icon (`ICON_CROP` 0.08 to 0.92, or `ICON_CROP_TIGHT` 0.07 to 0.93 for a thinner cut), and
  `HINT_RGB`, the light blue of the map pins' hint lines, which a theme's lighter Accent replaces.
  It loads right after the QoL store, before every feature.
- `Constants.lua` also holds what more than one feature means the same way: the time units
  (`SECONDS_PER_MINUTE`, `SECONDS_PER_HOUR`, `SECONDS_PER_DAY`), `THOUSAND` and `MILLION` for
  short numbers, `PERMILLE` and `TENTHS` for a percent with one decimal, `PARTY_SIZE` (4 others)
  and `RAID_SIZE` (40), `PLAIN_BAG` (bag type 0, a bag of no profession), `SELL_PRICE` (11, the
  vendor price's place in `GetItemInfo`'s returns), `GUID_PATTERN` (a player's GUID), `EDGE_OUT`
  (-1, a pixel inset that puts an edge just outside its frame), `WHITE_RGB`, and the cursor
  cards' preview fit and offset (`CURSOR_PREVIEW_FIT`, `CURSOR_PREVIEW_Y`).
- A settings row's slider range is a named table at the top of its file (`WIDTH_RANGE`,
  `TEXT_RANGE` for a Look's text size, ...). The ranges two features share with the same meaning
  are in `Constants.lua`: `VOLUME_RANGE` and `SPEECH_RATE_RANGE` for Text to Speech (Combat Alert,
  Focus Cast Bar), `OPACITY_RANGE`, `DOT_RANGE` and `SOUND_REPEAT_RANGE` (Crosshair, Mouse Ring).
  Ranges every module shares (`HUD_TEXT_RANGE`, `ALPHA_RANGE`, `SCALE_RANGE`, `PIN_SIZE_RANGE`),
  the percent scale, the preview stage's note and margin, the icon crop, the black edge
  (`BORDER_RGB`) and the flat texture (`WHITE`) come from `Shared/Style.lua`.
- Combat Cursor Clip saves your own `ClipCursor` value in the account settings while it holds it
  at 1, so after a crash or a killed client mid-fight the next login puts it back, instead of
  taking the held 1 for your setting.
- Skip Bind on Pickup Confirmation saves as `lootBindConfirm`, not the retired `lootConfirm`, so a
  profile that had the old all-prompts skip on does not start skipping again by itself. It answers the
  loot and roll bind prompts only, not the disenchant roll.
- Type DELETE For You drops the second paragraph of `DELETE_GOOD_ITEM` (the "type DELETE"
  instruction), which no longer applies once the box is filled in.
- Filling the delete box from code left Yes greyed out on Forever, so the dialog's own
  `EditBoxOnTextChanged` check is run straight after, which enables Yes when the text matches.
- The delete dialog sizes itself to its text only on show, and the box sits under the text, so
  it is resized after the item link is added.
- The Alerts group (Camp Nearby, Talent Points, Legacy Points, Durability, Restock, Pet Tracker) is in the core
  (`Core/AlertStack.lua`, see Core's README), since Aura Buffs' Camp Nearby uses it too.
- Unspent Legacy Points is off by default, beside Talent Points in Leveling & Training > Spells & Talents
  (the QoL/XP page), with its own look settings. Its frame and
  event listener are built on first enable; disabling it unregisters every event. It uses the existing
  core Apply lifecycle for login and reload, with no polling or startup event frame of its own.
- Legacy's three trees share one balance. The reminder reads the Professions tree's config and finds
  `LEGACY_POINTS_TRAIT_CURRENCY_ID` in `C_Traits.GetTreeCurrencyInfo`, once per update. It includes staged
  changes so the number agrees with the Legacy window while allocating or refunding points.
- A missing Legacy config or currency row hides the reminder until a trait or world event refreshes
  it. The reward-track renown must be positive, matching the game's Legacy unlock check; renown
  changes refresh it too. Combat hides it before any trait API reads; leaving combat refreshes the balance. HUD Editor
  shows a two-point preview. `STACK_ORDER` 2.5 places it between Talent Points (2) and Durability (3).
- The Pet Tracker skips Pet Missing for a hunter with Lone Wolf. `LONE_WOLF` (415370) is the
  talent node spell in the talent data; `LONE_WOLF_TAUGHT` (409979) is the spell it teaches,
  the one seen known in the Forever client. Either counts.
- Durability is fully red at or below 15% (`FLOOR_PCT`). Its card is fitted to the text only with
  a background, so what is anchored to it keeps its spot; the Unlock Mode preview shows 20%.
- UI Clutter's Hide Red Error Text is the same switch as Blizzard's `/uierrorsoff`.
- Hide Bag Bar fades `BagsBar` with SetAlpha and turns its buttons' mouse off, never Hide: Edit Mode lays the bar out, and its Show and Hide are protected in combat.
- Remove Drunk Blur sets `ffxGlow` to 0, the only switch the client has for the drunk blur; it takes the full-screen glow with it. It is set again at every login, since the client may not keep it.
- The event toast frame is not in every client. Its own hide button stays usable while shown,
  and toasts are closed 0.05s after they display.
- `showTutorials` is the Show Tutorials box in Blizzard's options. What you had before Turn Off
  Tutorials is kept in the account store and put back when it goes off, even in a later session.
- Names Over Heads writes the game's own `UnitNamePlayerGuild`, `UnitNameGuildTitle` and
  `UnitNamePlayerPVPTitle` and keeps nothing: the game saves them. Forever's options have no box for
  them (only your own, NPC and player names), and a row shows only where the client has its setting.
  The friendly and enemy pet, guardian and totem names (`UnitNameFriendlyPetName` and its five
  siblings) go back on at every login, so a value set from the card is kept in the account store
  and put back once per session, at the first apply. A change made elsewhere in a session stands
  until the next login. Nothing is kept until a player changes one.
- In-game cinematics carry no ID, so one is known by the zone and subzone it plays in. Skipping
  one waits a frame so CinematicFrame has taken the start before it is cancelled.
- Finishing a movie shows UIParent again, which combat lockdown would block, so a movie is never
  skipped in combat.
- On-Screen Buttons: Invite is a secure button running the game's own `/invite`, which invites
  your target; run from it, the game's code reads the target's name, so it works in combat.
  Disband can't remove anyone from addon code: `UninviteUnit` is protected for addons, even out
  of combat. So the Disband dialog's Yes is covered, while the mouse is over it, by a secure
  button that runs `/uninvite <name>` for each member, the same way the Reload UI dialog runs
  `/reload`. The macro is built from the group as it is when the mouse reaches Yes. Names go in
  whole from `GetUnitName(unit, true)`: Forever names have two parts ("Lilith Gremory"), and
  `/uninvite` needs both. The dialog closes on the release, after the macro ran on the press or
  the release, and a click on Yes that the cover missed says to try again.
- Because Invite is secure, the bar is built, shown, hidden and laid out only out of combat; a
  change in combat waits for `PLAYER_REGEN_ENABLED`.
- Auto Accept answers with the same calls the game's popups make (`C_SummonInfo.ConfirmSummon`,
  `AcceptResurrect`, `RepopMe`) and hides the summon popup after.
  The resurrection and release popups are hidden by the game itself on `PLAYER_ALIVE`.
- A summon is accepted only when the game's own Accept would be enabled: out of combat and while
  `PlayerCanTeleport()`. One that arrives in combat is accepted on `PLAYER_REGEN_ENABLED` if it is still
  pending (`GetSummonConfirmTimeLeft() > 0`). A summon that skips the starting area is left to you.
- A resurrection waits out `GetCorpseRecoveryDelay()`, the delay that greys the game's Accept, then reads
  `ResurrectGetOfferer()` again, so an offer declined or expired meanwhile is not taken. A group member
  still in combat, or whose combat state comes back secret, is left to you: the resurrection would put
  you back in the fight. Players outside the group cannot be checked for combat, so From Anyone takes
  theirs as they come.
- Release in Battlegrounds holds while `HasNoReleaseAura()` or while a self-resurrection (a soulstone,
  Reincarnation) is on offer from `C_DeathInfo.GetSelfResurrectOptions()`.
- Combat Timer's Card background is the panel the old Show Background toggle drew (black, or
  the theme's Background); the old on and off are saved as Card and None.
- Combat Timer shows while fighting, while unlocked, and after a fight when Keep After the Fight
  keeps the last one up.
- Combat Alert's Game Default voice is saved as `""` and speaks in the voice the rest of the
  addon uses.
- Speech is made on the game's own thread and the client waits for it, so Combat Alert speaks a
  frame after the combat change instead of stacking on it while every other addon handles it.
- Cooldown at Cursor's time is a duration object the game counts down itself (swipe and text),
  so it works in combat, where Forever keeps cooldown numbers secret.
- The global cooldown alone brings no Cooldown at Cursor card: the game raises the same error for
  it, and its `isOnGCD` flag stays readable in combat. A press and a cooldown error within 0.3s
  (`MATCH_WINDOW`) are one.
- Buff Thank You Message: the game only names a caster who has a nameplate, is your target or
  mouseover, or is in your group; unknown casters are skipped. With whispers off, the built-in
  /thank receives the caster's unit token, without changing your current target. An addon's
  custom /emote, like /say, is blocked outside instances without a key press, but
  `C_ChatInfo.PerformEmote` is not (tested on Forever from a `C_Timer` callback).
- Its buff lists hold every rank and group version of each class buff another player can give
  you (Wowhead Forever). They are kept in the file, not read from Auras & Buffs, because that
  module can be turned off. The Blessing list is Might, Wisdom, then Kings, Salvation and Light,
  then Protection, Freedom and Sacrifice; `OTHERS` (always on the Whisper Lines) is Amplify Magic,
  Dampen Magic, Fear Ward, Power Infusion, Levitate, Innervate, Unending Breath, Detect
  Invisibility, Water Breathing and Water Walking.
- Other players decide when it speaks, so at most 3 thanks go out a minute (`SENT_MAX`,
  `SENT_WINDOW`): a crowd buffing you gets a few, not a flood.
- Thanks are kept per caster GUID, not name: Forever's first names are not unique, and two
  players called the same each get theirs. Who was thanked is kept until the feature goes off.
- The line editor's box fills the scroll area down to its buttons and grows past it with the
  lines. `Parts.ShowBeside` sets its height once, so its bottom is tied to the options window's
  too, to follow a resize.
- The Crosshair checks melee range with one ability per class, its lowest rank (Forever keeps
  every rank known). Druids depend on form: Claw in Cat Form (form 1), Maul in Bear and Dire Bear
  (5 and 8). Shamans without Stormstrike and casters have none; Melee Spell ID sets one of your
  own, and the Mouse Ring's melee check uses the same (`ns.MeleeRangeSpell`).
- The Crosshair's out-of-range sound plays on leaving range, not on picking a target already out
  of it. Range is read every 0.05s (`TICK`) only while there is an attackable target.
- Only Out of Melee Range shows the Crosshair only once a range read says out of range, so with no
  target, or with no melee ability to check (casters, shamans without Stormstrike, a druid out of
  Cat and Bear Form, no Melee Spell ID), it stays hidden.
- The crosshair ring texture is 512 texels wide; its coordinates are inset half a texel so the
  edge does not bleed, and its position is rounded to whole pixels at the UI scale.
- `ns.BestFoodAndDrink` (the bar's buttons and the Macros module's NF Food) and `ns.HEALTHSTONES`
  and `ns.HEALING_POTIONS` (NF Health and Aura Buffs' low health reminder) are in
  `Shared/Game/Consumables.lua`, so each works with QoL off.
- Conjured First (`foodBarConjuredFirst`, on by default) ranks conjured food and drink above
  everything else, or with it off below everything else. It is one setting for the bar, the
  Consumable Bar's Food & Drink buttons and NF Food / NF Drink, shown on this card and on the
  Macros page; the card's row stays usable while the bar is off or its buttons are on the
  Consumable Bar.
- The bar was on the Macros page until 0.5.24; a profile's settings for it move here once.
- The Food & Drink buttons are secure, so the bar is built, shown, hidden and pointed at items
  only out of combat. Its key bindings (Bindings.xml) work once the bar is switched on, as that is
  when the buttons exist.
- The Food & Drink Bar's card sits on the Consumable Bar's page while that module is on
  (`NaowhForever_Combat` loaded, before QoL by `OptionalDeps`, and `consumableBar` set), and on Loot &
  Items otherwise. A
  card's page is chosen at load, so switching the Consumable Bar on or off moves it at the next
  reload. Its settings keep their `foodBar*` keys either way.
- Its count, key text and anchor are the Consumable Bar's own rows and placement
  (`Shared/UI/ItemBar.lua`, `Shared/UI/Anchor.lua`); Show Count starts on, as the bar always showed it.
  It follows the Consumable Bar, or any Naowh Forever element, through the HUD Editor's Anchor.
- Its icons are cropped like the rest of the addon's (`ItemBar.CropIcon`). Before, it showed the
  full item art with the game's rounded border; for that look on this bar alone, add
  `ItemBar.CropIcon(button.icon, 0)` after `ItemBar.SecureButton` in `Build()`.
- While its Food & Drink buttons, or either one, are on the Consumable Bar
  (`ns.ConsumableBarUsesFood`), the bar steps aside and its card is held with why, its settings
  greyed (the Consumable Bar's apply). The `foodBar` setting itself is kept, so the bar comes back
  as it was once they leave the Consumable Bar.
- Those buttons on the Consumable Bar use this bar's key bindings (`ns.FoodBarBindings`), so one key
  works on either bar and shows in both places. Meanwhile this bar is still built and kept on your
  best food and drink, hidden: its buttons are what those keys click. It does not search the bags
  then: the Consumable Bar hands it what it found (`ns.FoodBarPoint`), so a bag change is one
  search.
- Alts are kept per realm and faction, because characters there can mail each other. Forever has
  been seen to return "Name-Realm" for the player, and the mail box wants the bare name, so the
  name is cut at the dash.
- An alt is kept by its whole name, surname included (`GetUnitName("player", true)`): `UnitName`
  gives only the first name on Forever, and the To box needs the whole name. A
  character saved under its first name before is moved to its whole name the next time it logs in, only
  when the class matches: with surnames two characters can share a first name. A record saved by its
  whole name is marked `full`; until every listed alt is, the Alts menu says so under the list, since
  another character's surname cannot be read.
- Forget a character exists because deleted or transferred characters otherwise stay in the
  counts and the Alts list for good.
- Characters keeps one record per character, by its GUID, in the account settings (`characters`), across
  every realm and faction. It keeps only what no other store has: experience and rested, gear, item level,
  professions and their cooldowns, the watched reputation and the Watch List's, bag and bank slots. The
  window reads the rest from the stores that already hold it: the Ledger's gold history (`marketLedger`)
  for the week's change, Mail & Alts' roster (`alts`) for mail, Your Alts' Professions (`profLinks`) to
  open another character's profession, and the Gear Score from the BiS List when it is loaded. A
  character's menu also plans its gear in the BiS List (`ns.PlanGearFor`) when the BiS List is loaded.
- A record is read a second after a burst of events settles, and only the parts the events touched; the
  logout writes the time you left at once, since nothing runs after it. A profession's cooldowns are read
  only while your own profession window lists them, from Professions' list of cooldown recipes, so they
  are kept only when Professions is loaded.
- Rested is an estimate from the experience left and the time since you logged out: 5% of a level per
  8 hours in an inn or city, a quarter of that elsewhere, at most a level and a half, as the game's
  classic rule has it. It is not shown at the top level.
- The Forever bank is the character bank tabs; a tab not bought has no slots.
- The bank is scanned while Alt Item Counts or the Loot Feed's Count Bank Items is on, the bags only for
  Alt Item Counts: the Loot Feed counts the bags itself.
- The loot session counts kills from `PARTY_KILL`, since the combat log is closed on Forever: it counts
  killing blows by you and your group, not mobs that die to others.
- Keep Farm History stores each finished session per character in `account.lootFeedHistory`: running totals,
  and the last 300 sessions for By Day and By Zone, so the saved file stays small. A session goes under
  the zone it earned most in. One ended by logout is kept at the next login, when Keep Session After
  Logout is off.
- The loot session counts every item, even ones below Lowest Quality Shown. Greys and items marked by the
  Junk Marker count at their vendor price as Vendor; everything else counts at the higher of its auction and
  vendor price as Potential AH, whatever the Price Source, which only sets the value on each feed line.
  Loot Alert judges each loot by that same value, so a grey never alerts at its auction price.
- Start in Farm Zones acts only on crossing a farm zone's edge: entering one starts the session, leaving
  for a zone not on the list pauses it. A session you start or pause yourself inside or outside the list
  stays as you left it until the next crossing. Its first check waits for `PLAYER_ENTERING_WORLD`, after
  the session saved at logout is restored.
- The bag and bank counts read each slot's item ID and stack count through one reused item location,
  not `C_Container.GetContainerItemInfo`, which builds a new table per slot on every bag change.
- The mail scan (attachments, letters waiting, the soonest expiry) waits a second for a burst of
  `MAIL_INBOX_UPDATE` to end, as Open All fires one per letter.
- Task List keeps nothing of its own: it reads the cooldowns from Characters (`characters`), the letters
  waiting from Mail & Alts' roster (`alts`) and the Shopping List from Professions (`P.Shopping.Materials`).
  While it is on, Characters and the roster record as if their own switches were on, so it has something
  to show; their cards still show their own switches. Characters and the mail scan call
  `ns.TaskListRefresh` after they write, which waits a frame and does nothing while the Task List is off.
- A cooldown is listed once it is ready, judged from the time its character last had its profession window
  open. Characters keeps when each cooldown was read (`read`) beside its ready time. Cooldowns that share a
  timer, such as the transmutes, were still counting down when read and come due at the same second: they are
  one row, the first name and how many more, with every name in its tooltip. A cooldown already ready when
  read has the read time as its ready time, as does every other one ready then, so those are a row each. One
  timer runs to the next cooldown due, and none while the window is off or in combat.
- Mail is how many letters each character had unread or with items or money attached the last time it
  opened a mailbox (`mailWaiting`). `mailCount` stays every letter, as the expiring mail warning needs a
  letter of any kind to warn about. The roster keeps no gold amount, and NF keeps no per-character auctions
  with their time left (Professions keeps only active counts, The Market reads your auctions only while the
  auction house is open, and its sales are per realm, not per character), so expiring auctions and gold
  waiting in the mail are not listed.
- The window never shows in combat (`PLAYER_REGEN_DISABLED` to `PLAYER_REGEN_ENABLED`, the only events it
  registers), hides when nothing is waiting unless Show When Empty is on, and shows in Unlock Mode to be
  moved. A row opens an NF window: Characters, Find searching for mailboxes for your own mail (the nearest
  first, a click from a waypoint), or the Shopping List; it never opens the game's own windows.
- Alt Item Counts are added to a tooltip only when some of the item is somewhere other than the
  bags you are looking at.
- Auction Prices keeps one price table per auction house (realm and faction), as prices differ;
  the key is worked out once because it is read on every item tooltip.
- Random-suffix gear ("of the Bear") also keeps a price per variant: `house.suffixes`, item ID to the
  variant's full name to its lowest buyout, with `house.suffixSeen` dating the ones seen since the last
  scan as `house.seen` does. `ns.AuctionPrice(itemID, link)` answers a link whose suffix field is not 0
  with its variant's price before anything else, TSM and Auctionator included, since theirs is the
  item's; a variant never seen falls back to the item's price, the cheapest variant. Only weapons and
  armour are checked in a fast scan, and only their rows ask for a link (`GetReplicateItemLink`).
- A price of your own under an hour old (a scan, or listings you looked at) comes before TSM's and
  Auctionator's. Neither addon says how old an item's price is (Auctionator's update callback is per
  house, not per item), and TSM's can be days stale, so a player who just scanned saw a watched item
  at TSM's old price.
- The variant is keyed by its full name, as the link's brackets and `GetItemKeyInfo`'s `itemName` both
  give it, because the link's suffix ID and the item key's `itemSuffix` are not documented to be the same
  number. Unverified in game: that `itemName` carries the suffix on Forever; if it does not, browse and
  search sightings simply never match a link and the fast scan's prices still do.
- A full or page by page scan replaces the variants with its own, as it does the prices. The release's
  prices are per item only, so they never price a variant: the feed would need a variant table of its own.
- The house is the one you are at: your faction's, or the realm's Blackwater house (`Realm-Blackwater`)
  while the auction house is open at an auctioneer of neither faction. So a scan in Booty Bay is kept as
  Blackwater's and never overwrites your faction's prices, and closing the auction house goes back to
  your faction's house. The auctioneer is the `npc` unit at `AUCTION_HOUSE_SHOW`: `UnitFactionGroup`
  names a faction only for an NPC of a faction allied with one, so a goblin auctioneer reads as neither.
  With no `npc` unit the house stays your faction's. The zone must also not be your faction's territory
  (`C_PvP.GetZonePVPInfo()` is not "friendly"), so a city auctioneer that read as neither faction would
  still be your faction's house: a Blackwater scan kept as your faction's is how it was before, the
  other way round would leave your tooltips stale. Unverified in game: both reads on Forever.
- `ns.AuctionOtherPrice(itemID)` reads the other house you can reach the same way, Blackwater's from
  your faction's and your faction's while at Blackwater: its price and when it was read, from your own
  scan or sighting there or the release's prices, by the rules your own house's price follows. So until
  a scan there finds this realm's house, it is the middle of the region's. `ns.AuctionOtherHouse()` is its tag in the
  release's prices (Alliance, Horde or Blackwater) and `ns.AuctionHouseKey()` the key of the house you
  are at. Nothing is asked of the game for it.
- The release's Blackwater houses are kept beside your faction's and decoded only when a price there is
  first asked for. Each side finds its own house and keeps its own middle (`feeds`), and letting one
  side's decoded houses go never drops the other's, or two prices on one tooltip would decode a house
  again on every hover.
- Every release carries every Forever auction house's prices of its hour (`NaowhForever_AuctionData`),
  so tooltips, Waylaid Crates and Professions have prices before you ever scan. They load at login,
  behind the loading screen, when a tooltip price, Bag Space's auction value or the Loot Feed's scanned
  price is on, and otherwise the first time something asks for a price: loading and finding your house
  is a hitch, and in the open world it landed on the first item hovered or looted. Only your region's
  houses of your faction and its Blackwater houses are kept after that.
- Blizzard's data does not say which of your faction's houses is yours, so the house is the one
  with the most items within 1% of your own last scan (at least 20). A new scan of your own looks
  again. A price then comes from your scan or that house, whichever is newer. Until a house is
  found, a price is the middle of your faction's houses, which may be other realms', so a scan of
  your own always comes first and the middle only prices what it does not list. The release works the
  middle out (`ns.AuctionFeed.middles`), so reading it decodes one string, not every house.
- A scan also keeps how many auctions listed each item with a buyout (`house.listed`), a stack
  counting once, and the release's prices carry the same count; `ns.AuctionListed` and
  `ns.AuctionPrice` share one lookup, so the count is always from where the price came from, and a thin
  market can be told apart from a liquid one. A scan from before the counts
  has none, and reads as unknown.
- A fast scan also keeps each item's median price (`house.medians`, dated by `house.medianTime`): the price
  of the middle one of everything listed with a buyout, weighted by quantity, so one cheap single does not
  move it. The release's prices carry one too, as a fourth field. A page by page scan has only each item's
  lowest, so it leaves the last medians in place. `ns.AuctionMedianList` answers with the release's or
  yours, whichever `ns.AuctionPriceList` would put first, for The Market's price history only; tooltips,
  Sell and everything else still read the lowest.
- Scans are stamped with `GetServerTime()`, as the release's prices carry Blizzard's time
  (Last-Modified), so a PC clock that is off still puts the newer one first.
- Prices are also kept as you go (`AuctionSeen.lua`): whenever the game has already sent listings, the item's
  lowest price goes into the same table a scan fills, so a price you just looked at is never hours old. It
  reads Blizzard's browse list (`AUCTION_HOUSE_BROWSE_RESULTS_UPDATED` and `_ADDED`), an item's or commodity's
  listings (`ITEM_SEARCH_RESULTS_UPDATED`, `COMMODITY_SEARCH_RESULTS_UPDATED`), whoever asked for them, so The
  Market's Sell and My Auctions searches count too, and your own posts. It never sends a query of its own.
- It is on while the Scan Prices button is on or The Market is on, and registers its five events only then;
  with both off there is no frame, no event and no hook. It has no switch of its own: it changes nothing a
  player sees except that prices are fresher, and costs nothing away from an auctioneer, where those events
  never fire.
- A price seen this way is dated on its own (`house.seen`: item ID to `GetServerTime()`), and the house's scan
  time (`house.time`) does not move. So a tooltip reads "each, 2m ago" for that item, while "Last scan ... ago",
  the Scan Prices cooldown and `ns.AuctionScanTime` still speak of the last full scan and never claim one
  happened. A price seen since the release's prices comes before them, as a newer scan would, and is written
  into the merged price list in hand, so `ns.AuctionPriceList` stays the same table. A full scan replaces the
  table and forgets the dates.
- A sighting replaces the price only when it shows the whole item: a browse row whose item key has no random
  suffix, or listings read to the end or in rising price order. Anything else only ever lowers it: one "of the
  Bear" variant, more than `SEEN_ROWS` (50) listings in another order (Blizzard's item list can be sorted by
  time left), and your own post, which is the new lowest only when it is under the one known. A listing at a
  price always proves the lowest is no higher.
- The count is written only with the whole item: a browse row's `totalQuantity`, or the quantities of listings
  read to the end. That is how many are up for sale, where a full scan counts auctions (a stack once); for
  items that do not stack the two are the same. Otherwise the last count stays.
- The lowest price is the house's, yours included, as a full scan reads it. Nothing undercuts from this
  table: The Market undercuts only live listings that are not yours and at most matches a scan price, so
  your own price here cannot chase itself down.
- One event is one batch: every row is written straight into the table, and the others hear once at its end,
  only when something changed (`ns.AuctionSeenDone`): `ns.MarketPricesSeen` with the item IDs, for The
  Market's Bag Worth, Crafts and Farm, and `ns.AuctionPricesChanged` for Prices for Other
  Addons. No window is redrawn and no Watch List line printed; those follow a full scan.
- A post is noted from post-hooks on `C_AuctionHouse.PostItem` and `PostCommodity` (the item from its
  location, the buyout or unit price), which cover Blizzard's Sell tab and The Market's alike, and written on
  `AUCTION_HOUSE_AUCTION_CREATED`. A post the game asks to confirm and you decline never gets that event,
  and the next post replaces the note.
- With neither a scan nor the release's prices for your region, a seen price still shows on its tooltip;
  what needs a scan (`ns.AuctionScanTime`: crafting profit, Disenchant Deals) still asks for one.
- Capture Other Addons' Scans hooks `C_AuctionHouse.ReplicateItems` the first time it is on, so a
  full scan another addon starts while the auction house is open is read like one from Scan Prices.
  A secure hook cannot be removed, so the hook checks the setting on each call and turning it off
  needs no reload. It works with the Scan Prices button hidden.
- A captured scan updates the last-scan time and the Scan Prices cooldown, but never prints a
  timeout, empty or closed message: we did not start it.
- Only `REPLICATE_ITEM_LIST_UPDATE` results are read as a captured scan; another addon's browse
  queries are not, though their rows are kept as any browse list is. The reader stops listening
  before it reads, so later cache updates do not repeat a scan.
- The Scan Prices button sits after The Market's Farm, Price Graph and Reagents tabs while they show
  (`ns.MarketAuctionTabs`, read only when The Market is loaded), else after the last auction house tab
  added through LibAHTab (Auctionator's Shopping, Selling, Cancelling and Auctionator), read from the
  library's `internalState.Tabs`, which is not public API; without either it sits next to Auctions.
  Those tabs can be made on the same AUCTION_HOUSE_SHOW, after us, so the button is placed again
  a frame later.
- Blizzard allows one full replication scan every 15 minutes (`SCAN_COOLDOWN` 900s). The
  listings arrive all at once and are read 1000 a frame (`CHUNK`), so a large auction house does
  not stall; bid-only listings are skipped. The profession window's crafting profit reads these
  prices, so it is refreshed after a scan.
- The game sends nothing back when it refuses a full scan, and there is no call that says whether
  one is allowed. So the fast scan's cooldown is our own: 15 minutes from its last request or
  answer (`requested` on the house), ours or one captured from another addon.
- Scan Prices never refuses. With the fast scan free it asks for one (`ReplicateItems`): one
  request, the whole house in seconds, and every auction counted. Inside its 15 minutes, or when
  the game gives no answer in `TIMEOUT` (60s, a refusal we could not foresee), it reads the house
  page by page instead and says which in chat. The fast scan stays first because it is the quicker
  and fuller of the two; the page by page scan is what makes every click end in prices. After a
  timeout the reader keeps listening, so a fast answer that arrives late is read and the pages
  dropped, and so is a fast scan another addon starts meanwhile, with capture on.
- The page by page scan sends what Blizzard's own Buy tab sends for an empty search with its
  default filters (`AuctionHouseSearchBarMixin:StartSearch`): `SendBrowseQuery` with no name, no
  category or level, the six quality filters of `AUCTION_HOUSE_DEFAULT_FILTERS` and its default
  sort, price then name. Each results event that is not the last (`HasFullBrowseResults`) asks for
  the next page with `RequestMoreBrowseResults`, as Blizzard's list does when scrolled.
- Both calls go through the auction house's message throttle, so each waits for
  `IsThrottledMessageSystemReady` and, when it is not, for `AUCTION_HOUSE_THROTTLED_SYSTEM_READY`:
  the scan sends one message at a time and shares the throttle with Blizzard's window and The
  Market's searches. A page or a turn that takes longer than `BROWSE_TIMEOUT` (30s) ends the scan
  with a reason, as `AUCTION_HOUSE_BROWSE_FAILURE` does.
- The button counts the item rows read so far ("1500 items"): the game does not say how many are
  to come. On the last page the whole list is read once from `GetBrowseResults`, 1000 rows a frame
  as the fast scan's is, each item at the lowest `minPrice` of its rows (a random-suffix item has
  one row per variant) with their `totalQuantity` added up as its count: how many are for sale,
  where the fast scan counts auctions.
- The browse list is one per client, shown in Blizzard's Buy tab. The scan fills it, so that tab
  lists every item while and after it runs. A search of your own, or a favourites search
  (post-hooks on `SendBrowseQuery` and `SearchForFavorites`, installed with the first page by page
  scan), takes the list back: the scan stops and says so rather than read your results as the
  house. Results that arrive before our query was sent are not ours and are ignored.
- A page by page scan that stops, closed auction house included, writes nothing as a scan: half a
  house would drop every price it had not reached. With prices kept as you go on, the pages it
  did read are already in the table as seen prices.
- A page by page scan does not start the fast scan's 15 minutes, which Blizzard counts on its own
  requests, and the button's line no longer says "next in": there is no wait to count down.
- Page by Page Only (`ahPagedOnly`, off) sends every scan, the button's and Scan on Opening's, straight
  to the page by page scan. It is for a player whose fast scan always goes unanswered, such as one
  another addon uses up without capture on, who otherwise waits `TIMEOUT` on every scan. With it on,
  your own scans write no new medians, so the Price Graph and Market Value lean on the release's prices.
- Scan on Opening (`ahAutoScan`, off, with `ahAutoScanMinutes`, 15) starts the same scan `AUTO_DELAY`
  (1s) after the auction house opens when the last finished scan of this house is older than its
  minutes, or there is none. The delay lets Blizzard's own favourites search, sent as its window
  shows, go first instead of cutting ours off. Off, the open event starts no timer.
- Waylaid Crate Prices (`ahCrates`) lists, on a labelled Waylaid Crate's tooltip, each bundle it takes at
  its count times the item's lowest buyout from the last scan, in the game's order, the cheapest in the
  accent and marked "cheapest". A bundle with no price gets no line, and a crate with none priced gets
  nothing, as an unpriced item gets no Auction House Price line. The lowest buyout may be a smaller stack
  than the bundle, so the total is the cheapest unit price times the count, not what the whole bundle costs.
- The bundles are `WaylaidCratesData.lua` (`ns.WaylaidCrates`: crate item ID to `{ item ID, count }`),
  generated by `Tools/build/waylaid_crates.py` from each crate's Stock Crate spell, so they are IDs and read
  the same in every client language. The unlabelled Waylaid Crate takes nothing until its label is read,
  and each Waylaid Supplies takes one fixed item, so neither is in it.
- Craftsman's Writ Prices (`ahWrits`) adds, on a Craftsman's Writ's tooltip, the item the writ asks for and the
  lowest buyout for one of it. An unpriced item gets no line. The writs are `WritRequestsData.lua`
  (`ns.WritRequests`: writ item ID to requested item ID), generated by `Tools/build/writ_requests.py` from
  `quest_entity_catalog.json`: each writ starts its quest, whose item objectives are the writ itself and the
  requested item. The catalog has no counts, so the line prices one; how many a writ asks for is only known
  once its quest is accepted, and has not been checked in game.
- A bundle's or requested item's line ends in "have N" when you hold any, your bank counted as the game last saw
  it (`GetItemCount` with the bank). The price stays the whole bundle's, so the cheapest mark still compares
  bundles as the game asks for them.
- Sold by Vendors (`ahVendor`) adds a line to the tooltip of an item a vendor sells for copper, with what one
  costs there, so an auction is not bought for more than the vendor asks. It needs no scan and shows with
  Auction House Price off. The items are `VendorSoldData.lua`, generated by `Tools/build/vendor_sold.py`:
  `ns.VendorSold` is item ID to copper for one, `ns.VendorSoldLimited` the items no vendor has without limit,
  whose line says limited stock, and `ns.VendorSoldSide` the items only one faction's vendors sell, whose line
  the other faction does not get. The price is the game's own (ItemSparse), before any reputation discount.
  The list is Wowhead Classic's vendor-sold trade goods, recipes, consumables, miscellaneous items and bags, so
  an item Forever added is not in it.
- Auction House Price, Waylaid Crate Prices and Craftsman's Writ Prices share one item tooltip post-call, so a
  crate or a writ gets one Market Price line: its own price when it has one and Auction House Price is on, else
  the prices' age, with the bundles or the requested item under it. The post-call goes on the first time any of
  them is on, at load, from a click or from a profile with one on (`ns.Apply`), and stays inert while all are off
  (TooltipDataProcessor has no removal). Sold by Vendors shares it, adding its line under theirs.
- Auction House Price leaves its line off while The Market's tooltip carries the item's price itself (its
  Compact style, or Whole Stack on a stack), asked through `ns.Market.ShowsPrice` only when The Market is
  loaded, so the price shows once. A crate then keeps its bundles, under the prices' age.
- Prices for Other Addons (`ahShare`) sets the global `Auctionator` to a table of its own whose `API.v1`
  answers Auctionator's price calls: auction price, age and exactness by item ID and link, vendor and
  disenchant price by item ID and link, and `RegisterForDBUpdate`. Nothing else of Auctionator's is there
  (no searches, no shopping lists), so an addon that calls more than the prices errors in its own code.
- It is set only while `Auctionator` is unset and Auctionator is not installed and enabled for this character
  (`C_AddOns.IsAddOnLoadable` with the player's GUID, as Blizzard's `AddOnUtil` asks). Auctionator makes its
  global anew in its first file, so even if it loads after us its own table replaces ours.
- It is set when QoL loads, not at login, because some addons look for Auctionator as they load; one that
  loads before QoL and looks only then never sees it. Turning it off clears the global only while it is ours,
  and every call answers nothing while the global is not ours, so an addon that kept the `API.v1` table
  agrees with one that looks again. With Auctionator installed the row is unavailable (`ns.PriceShareFree`):
  turned on, it would change nothing. `PriceShare.lua` loads before `AuctionPrices.lua` so the row's card
  can name that function.
- TSM Prices (`ahTsm`, off) makes `ns.AuctionPrice` ask TradeSkillMaster first, through its public
  `TSM_API.GetCustomPriceValue` with `dbminbuyout` (the source Bag Space and the Loot Feed already read), then
  `dbmarket` for an item TSM has seen but has no current listing of, and fall back to the scans and Naowh's prices for an item TSM has no price for. Every single-item price goes through
  `ns.AuctionPrice`, so tooltips, The Market and Professions follow it. `ns.AuctionPriceList` stays our own
  data: the price history records it, other addons are answered from it, and TSM has no call for a whole list.
  A TSM price has no age, so the tooltip line reads "each, TSM". The row is unavailable without TSM loaded.
- Auctionator Prices (`ahAuctionator`, off) does the same through Auctionator's public
  `Auctionator.API.v1.GetAuctionPriceByItemID`, asked after TSM (see Prices From) and before our scans, so a player who
  scans with Auctionator needs no scan of ours. It asks while any addon answers that API, so another addon's
  stand-in works too; only Prices for Other Addons' own stand-in is skipped (`ns.PriceShareOwned`), because it answers
  from `ns.AuctionPrice` and would repeat the scan with no age. The tooltip line reads "each, Auctionator". The first
  price asked, or the auction house opening, registers once with `RegisterForDBUpdate` when the provider offers it,
  and each update refreshes Professions and The Market while the setting is on.
- Guild Price Data (`ahGuild`, off) is asked after TSM and Auctionator and before scans over an hour old, from
  a guild price-sharing addon's `ValuePrice` method on its global (`GUILD_ADDON`), which already merges its guildmates'
  scans and its daily prices and caps the current price at the item's usual one. Its market is passed in (`Market`,
  neutral at Blackwater), since without one it answers for whichever market its own window shows. The addon has no published API,
  so the call goes through `pcall` and anything that is not a number is no price; a rename upstream turns the
  source off instead of erroring. The tooltip line reads "each, guild". The row is unavailable without that global.
- Prices From (`ahSource`, `tsm`) orders the two when both are on: TSM First is how it always worked, Auctionator
  First swaps them. Auto puts Auctionator first for an hour after its last scan of this house and TSM first
  otherwise. Neither addon's public API says when it last scanned: Auctionator's age is whole days per item
  and TSM_API has none, so the time is when Auctionator's `RegisterForDBUpdate` last fired (its full scan
  finishing or a search's prices processed), kept per house in `account.ahAuctionatorAt`. Auto does not
  redraw when that hour runs out; the next redraw picks TSM.
- Scan on Opening waits for Blizzard's window on screen (`ns.AuctionHouseShown`). TradeSkillMaster opens its own
  window instead and keeps Blizzard's hidden or shrunk away; a scan behind it would spend the 15-minute fast
  scan its own scans want and replace its searches.
- Age is whole days since the price's scan or the release's prices, never below 0 (the release's time can
  run a little ahead of the realm's clock), and nil past 21 days, as Auctionator's is. A link with a
  random suffix ("of the Bear") gets its variant's price when one is known; a weapon or armour link is exact
  only then, since otherwise its price is the item's cheapest variant, while any other priced item is.
- Other addons can ask for a price during their own load, before the player's faction is known, so
  `House()` remembers its key only once the faction is there; until then it uses the realm-only key, as
  before, without remembering it.
- Vendor price is what a merchant sells the item for, one item, from Professions' learned and built-in
  vendor prices (`ns.Professions.Vendors.Price`), as Auctionator's is; nil without Professions. Disenchant
  price is Professions' expected disenchant value before the auction house cut (`DisenchantValues.Expected`).
- `RegisterForDBUpdate` callbacks run when a scan finishes and its prices are saved (`ns.AuctionPricesChanged`,
  from Auction Prices), and only while the global is ours. Each runs through `xpcall` with the game's error
  handler, so another addon's broken callback is reported as its own and the rest still run. The release's prices loading is not an update: they load at login or inside the first price call.
- The GCD Tracker reads only the player's own casts, and those are never secret.
- Forever has no dedicated global cooldown spell, so the GCD Tracker watches one baseline spell
  per class with no cooldown of its own (`GCD_SPELLS`): any cooldown it shows is the global
  cooldown (`ns.GCDSpell`).
- Its blue glow and border while a cast runs is the shipped `GCD_BLUE`; `ns.ThemeTint` swaps in
  the player's Accent.
- Casts within 0.3s of each other stack in lanes (`STACK_WINDOW`). Login and loading screens fire
  casts of their own, so nothing is recorded for 5s after them (`LOGIN_QUIET`). A channel's ticks
  come back as casts of the same name, so they are skipped.
- The activity bar adds a segment per second of casting or global cooldown; the tracker redraws
  every 0.025s only while something is on it, and stops its OnUpdate once it is empty.
- Global Copy: frame text can be secret, so every read of a region's visibility and text is
  checked with `canaccessvalue` and pcalled. /copy reads the frames under the cursor, or failing
  that every visible frame the cursor is over.
- Tooltip IDs are classified (`issecretvalue`, `canaccessvalue`, `issecrettable`) before any value
  is read, compared, formatted or parsed; an ID the game keeps hidden shows as Hidden or not at
  all. NPC IDs come only from Creature and Vehicle GUIDs, never players'.
- A macro on an action bar shows the ID of what it casts or uses right now. When the action names
  no spell or item, its ID is the macro's index (as the game's own action buttons read it), never
  looked up by name: a general and a character macro can share one.
- The copy card links Wowhead's Forever database, built from the game's own client, classic
  items and all; its Classic link is for the odd page Forever's has not got yet (the game cannot
  ask Wowhead which). The card is `Shared/UI/CopyCard.lua`: `ns.ShowCopyCard` is the same card for an
  ID tooltips do not cover (the Dungeon Journal's quests); `ns.ShowCopyLine` puts any line on it.
- The tooltip ID line is added once per build: it is still there unless the game rebuilt the
  tooltip (a rebuild clears the lines but keeps the same info). It never hooks
  `OnTooltipCleared` for this (see the Badges plate).
- A tooltip the game builds from quest data (a quest link) gets its Quest ID from the post-call, as
  the other IDs do. The quest log builds its quest tooltip line by line, with no tooltip data, so no
  post-call sees it: its ID is added from the game's own `QuestMapLogTitleButton.OnEnter` callback
  (`EventRegistry`), registered only while Show Quest ID is on. The copy shortcut copies that quest
  only while its button owns the tooltip and the Quest ID line is still on it.
- The copy shortcut hint reads like the addon's other tooltip hints ("Ctrl-Shift-C: copy ID or
  Wowhead link") and is made once per key.
- While a copy card is open its edit box owns the keyboard, even if combat starts; the keyboard
  watch goes back on when it closes.
- Chat Zones: the game never sends a stranger's zone, so a name is tagged only once it shows up
  in the Group Finder results, the guild roster, the friends list, your group, a /who you ran, or
  an answer from another player running the addon (asked with an addon whisper the first time
  they speak). A message from someone not yet known goes through untagged.
- Who Zones: a /who answer names the area a player stands in, often a subzone, and no game API
  gives a subzone's zone. `WhoZonesData.lua` lists each open-world subzone's zone by area ID, from
  the client's AreaTable (ParentAreaID followed up to the top); names that belong to two zones, or
  are also a zone's name, are left out. The first /who turns the IDs into this client's names with
  `C_Map.GetAreaInfo`, so it works in every language; a name two zones share there is skipped too.
- Who Zones finds the area in a chat /who line from the end of `WHO_LIST_FORMAT` and
  `WHO_LIST_GUILD_FORMAT` (the text before their last `%s`), so a translated format needs no
  pattern of its own. On Forever the Who list is the Group Finder's (`LFGWhoListFrame`), whose
  rows copy `LFGWhoListButtonMixin` when they are made, so its `InitButton` is hooked as soon as
  that addon loads, before any row exists.
- Names are keyed as the game's `Ambiguate(name, "none")` gives them (same-realm players without
  the realm, others as Name-Realm), so every source keys alike. The chat event carries the
  speaker's GUID, which gives their class even for a stranger.
- Forever has no character friends list, only Battle.net friends.
- BN_FRIEND_INFO_CHANGED fires about once a second with a big friends list (a status, game or
  zone change), and `C_BattleNet.GetFriendAccountInfo` builds a nested table per friend, so a full
  read per event was about 75 KB of garbage. An event that names a friend (`friendIndex`) reads
  that friend alone; one without, a friend coming online (BN_FRIEND_ACCOUNT_ONLINE), the list
  changing size and FRIENDLIST_UPDATE queue one full read `FRIENDS_SETTLE` (5s) later, so a friend
  who logs in is still read. A player seen again updates their entry in place.
- A /who with one result comes back as a chat line, not `WHO_LIST_UPDATE`, so that is read too:
  the game's own format strings become patterns, `%d` the level and the last `%s` the zone.
- [Where?]: the game runs a /who only from a click or keypress, so a stranger's whisper gets a
  link to click. "addon:" links reach EventRegistry's SetItemRef inside the click itself.
- Asking: "Q <their GUID>", answered "A <own GUID> <level> <zone>". An answer is kept only for a
  question still open (30s, `ANSWER_WAIT`), from the player whose chat line carried that GUID.
  The same player is asked again after 10 minutes at most, one whisper a second, 20 queued;
  answers go out at most 10 per 10s and once a minute per player.
- Forever's addon message sender is "Name Surname" where the chat author is only "Name".
- The chat filter runs once per chat frame per message, so it only reads and queues.
- Group Finder: the leader's zone on each row, every member's zone in the tooltip.
  `Blizzard_GroupFinder_VanillaStyle` loads on demand, so its functions are hooked once it has.
  The row's role icons are shrunk to 0.75 to make room; a row's group data on the right is 160
  wide (155, 2 in). Forever's rows differ from Classic Era's, so the zone takes the activity
  line's font and stops short of the role icons, measured on screen (the icons are scaled).
  The game sends only the leader's zone; other members show one if it is known elsewhere.
- Trade Spam Filter: a chat filter runs once per chat frame that shows the channel, so the
  decision is kept for the message's line ID; otherwise a second chat tab would see every message
  as a repeat. Trade is told apart by its zone channel ID (2), with the channel's base name as a
  fallback; General (1) and LookingForGroup (26) only with Also General and LFG.
- Trade Spam Filter keywords match whole words on the message with colors and links stripped,
  so a "port" inside "report" or an item named like a keyword does not hide it. Your own words
  and repeats are matched with link names kept, so an item name can be listed. "Dark Portal" and
  "have summons" are taken out before the portal words are looked for, so a group post that has a
  warlock still shows. A guild message needs the word guild plus a word only recruiters use; words
  a player looking for a guild uses too (looking for, LF, social, join) do not count, and "sum" is
  not a summon. Tools/regression/test-trade-filter.lua holds the lines that must show. Friends,
  Battle.net friends, your guild, your group and yourself are never
  hidden. The repeat table is wiped past 500 entries rather than aged out one by one.
- Mute Sounds silences sound files by file data ID with `MuteSoundFile`, a global the Forever client has
  but Blizzard does not document, and `UnmuteSoundFile` gives back only what it muted. Every ID in
  `MuteSoundsData.lua` is in the Forever client's own SoundKitEntry table (wago.tools, product `wowf`,
  build 1.60.1), named from the community listfile: `sound/interface/auctionwindowopen.ogg` and
  `auctionwindowclose.ogg`; the five `sound/spells/fizzle/fizzle*a.ogg`; every file in
  `sound/creature/mechastrider/`, whose loop and fidget kits (4420, 4414) the mount's CreatureSoundData
  row plays, plus the six `sound/creature/gnomespidertank/gnomespidertankfootstep*.ogg` of its footstep
  kit (4321, CreatureFootstepID 117), which the gnome spider tanks share; for Ghost Wolf (form 16,
  display 4613), `sound/spells/spiritwolf.ogg` of the spell's impact kit (3089) and the
  `sound/creature/wolf/wolfstandvar4.ogg` and `wolfstandvar4b.ogg` of its fidget kit (1018), which every
  wolf on CreatureSoundData 43 shares, so their idle howl goes quiet too; and the `*chicken01.ogg` voice line of each race in `sound/character/`, with the Skyborne
  elves' three each. A new sound is added the same way: an ID that is in the Forever table, never one
  taken from a retail list.
- Chat Zones' sources can come back secret in an instance: a chat author, a search result's
  fields, its players' names and zones, and the measurements of a row or the member tooltip once
  the game has drawn secret text or icons in it, which can outlast the data's own secrecy. Each
  is checked with `issecretvalue` before it is compared, used as a key or measured; a secret one
  is skipped, and a row or tooltip whose zone or size is secret shows none.
- Group Finder Roles splits the Group Finder into a Groups and a Players tab, each with its own role
  buttons, because the game's collapsible Groups and Players headers hid results when folded and a
  single list mixed groups with players looking for one. The open tab's matching rows are shown in a
  list of our own (a ScrollBox with its own data provider, view and selection) laid over the game's,
  built from `LFGBrowseFrame.results` after each `UpdateResults`. The game's list and scroll bar are
  only faded with SetAlpha and never read or written past that. The game's finder is a secure addon,
  and any value addon code writes into its list (data provider inserts and removes, the view's data
  callbacks, an element extent calculator) is tainted: the game's next search from its own
  `LFG_LIST_ACTIVE_ENTRY_UPDATE` was then blocked when a group was listed (ADDON_ACTION_BLOCKED on
  `C_LFGList.Search`). For the same reason the Group Finder's own `UpdateResults` is never called
  from addon code. Listings that do not match are left out rather than hidden. A pick or tab change,
  or a row that delists while shown, rebuilds our list; switching off shows the game's list again.
  Your own listing shows on both tabs, and delisted listings are left out.
- Our rows use the game's `LFGBrowseNestedSearchEntryTemplate` for its look, with the template's events
  and scripts taken off and the row filled by our own code. The game's `LFGBrowseSearchEntry_Update`
  is not called: its hover path drives the game's shared member tooltip and its frame pool, so the
  tooltip is GameTooltip, with Zones in Group Finder's member zones (`ns.ChatZonesMemberZone`).
  Chat Zones is run before a row is laid out as well as after, since it scales the counts block
  that the layout places. Listings outside the game's activity filter are dimmed as the game's rows
  are. The template's delist button is off (`showDelistButton`): its click would run the game's
  delist and search from addon code. Left-click picks a row for the Group Finder module's Picked
  Group and Apply; the pick clears on each new result list, as the game's selection does.
  Right-click opens our own menu with the leader's name and Whisper, plus, on a player, Group Invite,
  offered when you are not in a group or lead or assist it, as the game's is. Whisper asks for the line
  in our own text box (`ns.PromptText`, 255 letters) and sends it with `C_ChatInfo.SendChatMessage`,
  never through the chat box; in chat lockdown it prints instead. The game's
  row menu (`LFGBrowseFrame:CreateSearchEntryMenu`) is not used: built from addon code, its Send
  Message opens the chat box tainted, and its Report runs the report flow from addon code. The game's
  Group Invite button acts only on the game's own selection, which our list never sets, so while our
  list shows it is faded and covered by our own, which invites our pick and repaints on roster and
  leader changes. `ChatFrameUtil.SendTell` from addon code opens the chat box tainted and the game
  then blocks the next message, which is why Whisper has its own box. The game's Send Message, like
  its Group Invite, only reads the game's selection, so it is faded and covered by our own, which
  opens that same Whisper box for our pick's leader. The list ends `LIST_LIFT` (6) above the game's
  list bottom, which sits 4 into the buttons below it. Your own listing takes no clicks there (delist it from the
  Listing tab).
- EllesmereUI's Group Finder lays its own list and its own Send Message and Group Invite over the
  game's too, each acting only on its own pick. With both on, a row picked in one list met the other's
  buttons, and neither Send Message nor Group Invite did anything. So while its list is on (its
  module's `Enabled()`), Group Finder Roles stands aside as if switched off, with the reason on its
  card. Its switch only changes with a reload, so it is read at login and on our own settings
  changes. When its results go secret it shows the game's list for a while; ours stays aside then
  too.
- The Group Finder module reads our list through `ns.FinderRolesSelected` (shown, picked ID),
  `ns.FinderRolesEachRow`, and post-hooks on `ns.FinderRolesChanged`, `ns.FinderRolesRowDrawn` and
  `ns.FinderRolesMenu` (the listing a right-click menu was opened for, or our Group Invite invited)
  and `ns.FinderRolesMenuItems` (the open row menu and its listing, to add Apply or Ask to Join),
  and ends a row's playstyle left of the region `ns.FinderRolesStyleStop` returns (Group Finder's
  member squares, or its pills on a row with none),
  so neither addon needs the other loaded.
- Class picks are on the Players tab only, behind a button after the role buttons that opens the nine
  classes: there is no room for a second row under the tabs without moving the game's list, which
  would be another write to its frames. A click cycles a class through show only, hide and off; a
  player must match the class picks and the role picks, and one whose class (`classFilename` from
  the leader info, then the first player's info) is not readable shows.
- A solo lister's roles are the `lfgRoles` from `GetSearchResultLeaderInfo`, then the first player's
  info, then the member counts: `GetSearchResultPlayerInfo(id, 1)` alone came back without roles for
  solo listers, which hid every one of them. Any role they listed matches, so Healer + Damage shows
  under both. Nothing readable shows the row.
- Groups need counts the members a group already has against what it can hold: a 5-player activity
  takes 1 tank, 1 healer and 3 damage, and a 10-player one (Upper Blackrock Spire) 2, 2 and 6, by the
  activity's `maxNumPlayers`. Forever's `*_REMAINING` counts still offered a tank spot to UBRS groups
  that had 2 tanks. Not the map: Lower and Upper Blackrock Spire share map 229. Other sizes use
  `*_REMAINING`.
- Rows are compact: the game's row template is 72 px with name, dungeon and playstyle stacked and the
  role counts centred on the right. Our view makes rows 42 px, and each row frame is set to that
  height too, since the view spaces rows by the extent but leaves frames at the template's height,
  so a row's hover and selection wash and its mouse area spilled onto the next.
  The playstyle sits on the name line and the counts on the dungeon line. On player rows the
  playstyle starts where the "Roles:" word does; on group rows where the tank count's digits start
  (the count's justification decides where its letters begin), so it lines up whatever the icons.
  The counts block is placed with its own scale divided out, since Zones in Group Finder scales it.
  A name gets the room left before the playstyle and after the level and icons the row really shows
  (group rows show none of them), instead of the game's fixed cap. Zones in Group Finder measures
  its zone text against the counts, so it is run again after they move (`ns.ChatZonesFinderRow`),
  or the zone was cut short.
- The search results are secret in chat messaging lockdown (`SecretInChatMessagingLockdown`), so
  while `C_ChatInfo.InChatMessagingLockdown()` is true, or `ADDON_RESTRICTION_STATE_CHANGED` says the
  chat restriction is on, our list and the tabs' filtering step aside and the game's list shows
  unfaded; they return when the restriction ends.
- A guildmate's zone may have changed since the last roster, so guild chat from one not fresh
  asks for the roster again (the game throttles that).
- The Co-Tank Frame's debuffs go through Blizzard's aura container (`CustomAuraContainerTemplate`),
  the only thing that can draw secret aura data. Button calls are denied while auras are secret,
  so a restyle waits for them to clear; `InitButton` runs once per engine button, the only time
  parenting to the button is allowed, and fonts are set before the engine is handed a font string
  because it writes text into them straight away.
- Righteous Fury is an aura, so it is read only while auras are not secret; the last answer
  stands in until they are. "Tanking" is the Threat Meter's test: tank role, Bear or Dire Bear
  Form or Defensive Stance (forms 5, 8 and 18), plus Righteous Fury for paladins. The other tank
  is the tank role or the raid's Main Tank assignment.
- Debuffs a tank carries that are no danger are left off the row (`HIDDEN_DEBUFFS`): Weakened
  Soul, Recently Bandaged, Resurrection Sickness and Forbearance, by Forever's spell IDs.
- One aura group per filter, so the icon cap is the whole row. `isBossOrRoleAura` is the engine's
  own "boss aura or role aura" test, which needs one group; the default sort has no boss
  tiebreak, so a wide group would fill with older trash debuffs first.
- The debuff row's edge that meets the bar mirrors the bar corner (a row above puts its BOTTOM on
  the bar's TOP); Centred wraps away from the bar, not back through it; the flow starts on the
  far side of its travel (RIGHT begins at a LEFT corner). A vertical row is one column, with
  0.4 of slack so the engine's rounding does not drop the last icon.
- Debuff time is formatted by the game (a debuff's time can be secret): bare seconds up to 90,
  minutes up to 90, then hours, rounded up so it never reads less than is left. The dispel-type
  ring is four plain white strips the engine shows and tints, since which aura gets them is
  secret. The bar under the icons is click-to-target, so the icons take no clicks.
- The Unlock Mode preview draws plain textures, not engine buttons: the engine only draws auras
  the unit really has.
- Dragging the Co-Tank Frame places it on the screen again. Anchored to another frame by name, it
  sits centre on centre plus the X and Y offsets; a name that matches no frame falls back to the
  screen.
- Healer Mana is read from the units themselves, so nobody else needs the addon. A healer has the
  healer role, or no role and a healing class. Each healer has a watcher frame listening to that
  unit only, so the rest of the raid's power and aura events never reach it; drinking is read
  from each aura event's own changes; a burst of roster events or mana ticks is one redraw
  (0.25s). Unit names are made once, so a roster pass makes no strings.
- Healer Mana's Growth Direction holds the top or bottom edge of the four-healer sample box placed in
  the HUD Editor, so the list starts at that edge whatever the group size. In the HUD Editor it is
  placed by its centre, as every mover saves it.
- Drink is found by the name of spell 430 (in the client's language), which is the buff's. Auras
  go secret during boss pulls; the last answer stands until they clear.
- Unit data can come back secret in restricted content, and is never compared then. While a
  share is secret, each healer keeps its place from the last plain sort and anyone new goes last;
  the share is written by the client: `UnitPowerPercent` takes the unit, power type and a 0 to 100
  curve (none of them secret) and hands back the share, secret or not, for `SetFormattedText`.
  A druid in a form keeps the last share it showed.
- Mana under 60% shows in the running-low colour and under 30% in the nearly-out colour. The cup
  icon is cropped 0.07 inside the border and dropped 1px, as the Naowh font sits low in its line.
- Group XP is fed by addon messages from every member running Naowh Forever; the setting only
  shows the bars. "2 guid level xp max" is someone's numbers and "R" asks everyone for theirs.
  Numbers are kept only for a GUID in the group, and someone who leaves keeps nothing behind.
- Forever's addon message sender is the character's full name with surname, which no unit API
  returns, so Group XP members are matched by GUID.
- Addon messages are not sent in combat, so the latest numbers go out once it ends. XP arrives
  with every kill, so sends are held to one every 2 seconds.
- Group XP's row sizes are at the default font size (12); a bigger font makes the rows taller and
  the names wider. Unit identity can come back secret in restricted content; those members are
  skipped.
- Focus casts are secret, so the Focus Cast Bar hands them only to setters that accept secrets
  (`SetTimerDuration`, `SetAlphaFromBoolean`, `C_CurveUtil.EvaluateColorFromBoolean`), and
  `interruptedBy` is never tested for truth directly. Whether your interrupt is ready is a secret
  boolean in combat; no duration object at all means no cooldown running.
- Forever cannot tell which spec you play, so your interrupt is the first you know of Pummel,
  Shield Bash (warrior), Kick, Counterspell, Earth Shock, Silence and Feral Charge.
- The interrupt-ready tick is fixed at the cast's start: summed with the cast's elapsed time only
  when both numbers are readable, otherwise the kick's remaining time alone, which is right at
  the start.
- An interrupted cast is held where it stopped, in the interrupted colour, for the fade time.
  Apply Theme takes the theme's Accent for the ready colour and its Background behind the bar.
- `ns.FLIGHT_ROUTES` (FlightData) is each Forever flight route's flown length in yards, keyed
  `fromNodeID * 10000 + toNodeID`, generated by `Tools/build/flight_routes.py` from the TaxiPath
  data of WoW Forever build 1.60.1.70959. Quest flights start and end at the same node and are left out.
- Flight Games (`flightGame`) is the one choice of what opens by itself when a flight starts: the
  buttons only, the Quiz, the Aim Trainer or the Daily Word (Off hides the game buttons). It was
  migrated once from the old `quizFlight` and `aimAutoFlight`.
- Daily Word First (`flightWordFirst`) opens the Daily Word ahead of the Quiz or Aim Trainer while
  today's word is not done. Only its close button hands over to the chosen game (`ns.FlightWordClosed`):
  a game button or landing also hides it, and that must not open a second game.
- The Flight Timer has one icon button per game (the Quiz, the Aim Trainer's Gridshot and Reflex,
  Block Drop and the Daily Word), so a game opens in one click. Hexakill gave its button to Block
  Drop and stays in the Aim Trainer's Mode switch. A game whose feature is off keeps its button, greyed out,
  with a tooltip saying where to turn it on, as the old Games menu did for the Aim Trainer.
- A game a flight opened by itself shows an eye beside its close button
  (`ns.FlightGameHideButton`, `ns.FlightGameOffered`), so a player can stop that from the game
  instead of the settings. It sets Flight Games to Buttons only, so the games stay one click away.
  The Aim Trainer hides it with its other header buttons while a round runs.
- Flight times come from the route data at 30.4 yards a second (`FLIGHT_SPEED`), fitted to
  measured Classic flight times. Mount Hyjal's paths (`HYJAL_ROUTES`) fly at 50 (`HYJAL_SPEED`),
  timed on Forever, and a flight whose first hop is one of them keeps that speed for every hop:
  Summit of Eternity to Talrendis Point flew its Everlook leg at it too. The Sepulcher to Tarren Mill
  takes 74 seconds on Forever either way, well under its route data, so that hop uses the time
  (`TIMED_ROUTES`), from flight times taken on Forever. Frequent Flier, node 110300 of the Adventure Legacy tree (1188),
  makes flight path mounts 20% faster; Legacy perks are bought per character, and a character
  without the tree has no config for it.
- A route is its stops, start first, each with the seconds to reach it. The time learned on a
  route beats the route data, whose stops are stretched to fit it; once a hop is missing from the
  route data, the time is unknown from there on and the learned time stands in for the whole
  flight. A flight shorter than 10 seconds was cut short or never left, and one landed early did
  not fly the route, so neither is learned. Nor is one under half the route data's time, and a
  learned time that short is ignored for the route data's: a player had Ironforge to Southshore
  saved as 22 seconds.
- Learned times (`flightBaseTimes`) are saved without Frequent Flier, so characters with and
  without it share them. The older `flightTimes` had it mixed in and is dropped. Each is saved under
  its flight points' names and under their numbers (`from * 10000 + to`, as the route data), so
  Journeys (`ns.FlightLearnedTimes`) finds it in any client language; the names stay for times
  learned before.
- The flight master's map shows the same time the timer starts from: the learned time, else the
  route data's, only for a destination you can fly to. It is hooked the first time the setting
  is on, never before. The classic flight map's buttons share one global OnEnter; the newer
  Flight Map's pins take theirs from a mixin that exists once `Blizzard_FlightMap` loads (pins
  made before the hook keep the old one until a reload).
- Below 50% Background Opacity (`SHADOW_BELOW`) the card's text gets a shadow and its muted labels
  go bright, so they read over the world. Background Opacity fades only the card's and its
  buttons' backgrounds and edges, never the route, the track or the text.
- The client has no landing event and boarding lags the purchase by a moment, so a 0.5s poll runs
  only between buying a flight and landing; the card itself redraws smoothly while shown.
- The flight you board is kept per character (`flightNow`, with its start on the server clock) until
  you land, so a reload or relog mid-flight picks its route up where it is. It is not learned: whether
  a flight goes on while you are logged out is not known. One past its known time, or with no saved
  flight, only counts up, as before. Logging in on the ground forgets it.
- Landing early (ours or Blizzard's own leave button) comes down at the first stop still ahead,
  so the flight then ends there.
- Blizzard's Request Stop is its vehicle leave button. It sits in the action bar's protected
  layout, so it is faded (SetAlpha) rather than hidden, and only outside combat.
- The Flight Timer's mover reports offsets in the timer's own scaled units; they are saved in
  screen units so the Scale slider resizes it in place.
- Flight Point reads `C_TaxiMap.GetTaxiNodesForMap` for the zone, and the parent maps up through
  the continent when that list is empty, never past it (Zephras Isle sits straight under Azeroth). A
  point on another instance than yours is never a reminder, nor a pin's hint: world yards repeat from
  one instance to the next, and Alterac Valley, an orphan map under Hillsbrad, reads Hillsbrad's list
  while its yards overlap Southshore's. That list keeps nodes the game has retired ("zzOLDPowderfuse
  Port"), so a name with one of the markers `Tools/build/journeys.py` drops (`RETIRED`) is never a
  reminder, nor the nearest node to a flight master's pin. It also keeps the flights no character
  discovers (`NO_DISCOVERY`, the Alliance or Horde TaxiNodes rows with CharacterBitNumber 0): the
  Alterac Valley flights, the Eastern Plaguelands towers and the druids' "Nighthaven, Moonglade",
  which named the Nighthaven subzone for everyone. `isUndiscovered` is not set for a classic
  flight path you have not spoken to. Until this character opens a flight master's map on that continent
  (`GetAllTaxiNodes` only lists the open map's continent), a friendly point in range
  asks you to open one to save the points you know, and only a node the map marks undiscovered is
  named. Talking to a flight master (a gossip option with the taxi icon) records that town's node
  as known when it is within `MASTER_REACH` (50 yards) of you, or your position is unreadable: flight
  masters stand within 11 yards of their node, and the druids' in Nighthaven is 345 yards from
  Moonglade's. So the reminder hides without opening the flight map, and does not mark the snapshot
  complete. The snapshot is this character's GUID in `flightPoints` (`TAXIMAP_OPENED`). A node the map
  shows unreachable is saved as unknown only if it is not known already: a point you learned reads
  unreachable from any master with no way to it through the points you know, and replacing it made
  the point's own town remind you again. A name cannot tell two characters apart.
- Opening a flight map saves both its taxi map ID and the player's real continent in
  `seenMaps`. Classic and Forever use separate taxi maps: 1463 for Eastern Kingdoms (1415)
  and 1464 for Kalimdor (1414). `TAXI_MAPS` lets both the screen reminder and pin hint recognize
  older saves containing only those taxi map IDs after a reload, without another visit.
- A zone under no continent counts as its own: Zephras Isle (2521) sits straight under Azeroth and
  its second map (2665) has no parent, so with only continents counted, opening a flight map there
  never marked it seen and the reminder kept asking for one.
- The learn sentence drops a leading `The ` from the place name so The Sepulcher reads
  "Learn the Sepulcher flight point". The original name still matches the town's subzone.
- A node is reminded only when it is unlearned and its faction is neutral or the player's.
  An Alliance character in Undercity sees nothing, because that flight point is Horde.
- A capital (`ns.TownCapitals`) reminds you only of that city's own flight point, and only while
  it is still unlearned, anywhere in the city. The place name is the city's when the two are equal,
  or one contains the other as a whole word: Stormwind matches Stormwind City, and Darkshire does
  not. Once that point is known, another town does not take its place. Anywhere else the player has to
  be within 400 yards, or standing in the subzone of that flight point, which is how the Auberdine
  inn counts. The Crossroads and Ratchet are about 1,200 yards apart, so one town does not
  light the next. An empty subzone matches nothing.
- Entering a zone also shows one reminder through `ns.AlertStack`, anywhere in that zone.
  `ZONE_HOLD` is ten seconds so the entry alert clears while you keep questing. Stops, subzone
  changes and restyling do not restart it. Combat and flying defer the alert until they end.
  Leaving the zone or disabling the reminder cancels its timer. Returning to the zone allows
  another entry alert. Nearby-town reminders still stay up until the node is learned or you leave.
- The entry alert counts a node only when the continent's map puts it in the current zone: its
  world position goes onto the continent with `C_Map.GetMapPosFromWorldPos`, and
  `C_Map.GetMapInfoAtPosition` names the zone under it, the lookup the continent map's zone
  highlight uses. A zone's map is a rectangle that takes in its neighbours' edges: The Barrens' holds
  Brackenwall Village, Thunder Bluff, Sun Rock Retreat and Camp Mojache, so entering The Barrens
  named Brackenwall Village. Zephras Isle, under no continent, still counts the inside of its own map.
- Existing `TownMap.lua` flight-master pins add the learn reminder to their tooltip when the
  closest friendly taxi node within `TOWN_RANGE` is unlearned. Known nodes get no reminder,
  even if another unlearned node is nearby. The Town Pins and Flight Masters switches still
  control those pins; Flight Point Reminder controls the extra tooltip line. Gossip still uses the
  nearby-town scan, so a distant entry alert cannot record that node as learned.
- Color Flight Masters on the Map recolors Blizzard's own world map flight points instead of adding
  pins of ours, so nothing doubles up. Forever's `GetTaxiNodesForMap` lists every flight point as
  discovered, learned or not, so Blizzard's pins all look alike. The pins are recolored with the
  flight map's own `Taxi_Frame_Green` (learned) and `Taxi_Frame_Gray` (unlearned) in a post-hook
  on `WorldMapFrame:AcquirePin`, because the pin's `SetTexture` resets its atlas on every acquire.
  A point is learned or unlearned exactly as the reminder decides; one the reminder would ask
  about (no flight map opened on that continent yet) and the `NO_DISCOVERY` flights keep
  Blizzard's look. A Town Pins flight master is desaturated when its tooltip names it to learn.
  The hook is installed the first time the setting is on and does nothing while it is off. The
  map is never refreshed from here: a change shows the next time the map redraws its pins.
- It checks on a zone change, when you stop, when you talk to a flight master, when the flight map
  opens or closes, when a flight takes or returns control, and when combat starts or ends. While the
  switch is off, none of those events are registered and the frame is not built.
- A stop or a subzone change reuses the zone's flight points until you enter another zone
  (`ZONE_CHANGED_NEW_AREA`, a loading screen), the flight map opens or closes, or a point's status
  changes (`TAXI_NODE_STATUS_CHANGED`). Reading them builds a position, a map position and map info
  per node, about 40 KB of garbage for a continent's worth, which every subzone change used to pay.
  Up to `CACHED_ZONES` (3) zones are kept, so a town pin in another zone does not push yours out;
  a zone with no flight points is not kept, so one that shows up later is found. A point learned by
  talking to its master is marked in the character's own list, which is checked on every read.
- The Aim Trainer's leaderboard sends your best in each mode to your group and guild while Share
  My Scores is on, once you have one (nothing is registered before your first best), and keeps
  the bests others send account-wide in `aimBoard[mode][GUID]` (Forever names are not unique) for
  the leaderboard view and the results card's rank.
- Leaderboard messages on "NaowhAim": "2 B guid mode score accuracy class day" is a best ("-"
  for no accuracy) and "2 R guid" asks for everyone's. They are sent after login (10s to settle),
  on joining a group, on a new best and in answer to a request (spread over up to 3s, at most
  every 10s a group channel and 30s the guild), never in combat. What arrives is checked, rate
  limited (12 a minute per sender, 400 senders) and capped (200 entries a mode, the weakest and
  oldest dropped first). A best is kept only from the player its GUID names, found in your group
  or guild (`ns.SenderIs`), and an entry saved under one name is not replaced from another.
- The Aim Trainer opens from /nfaim, the Flight Timer's mode buttons or a flight starting (Flight
  Games). A miss costs 50 points and pops a "-50" where it landed. Every round is the same for
  everyone (fixed 30s length, target size and play area), so bests compare on the leaderboard;
  `ns.AimRules.Ceiling` caps a believable score (20 clicks a second at most) so a forged one is
  dropped.
- The Aim Trainer file sits close to Lua 5.1's limit of 200 locals in one chunk, so its words
  are one `TEXT` table and its drawing helpers hang off `Look`.
- An item the Bags module locks (`ns.ItemLocked`, set only when that module is loaded) is never junk,
  never offered by Bag Space and never picked by Destroy Cheapest. The read is guarded, so with Bags not
  loaded nothing changes.
- Bag Space shows the cheapest things in your bags as icons on a small card under your free
  slots, to delete, sell or ignore. Its Background is the card, a soft fade or none
  (`Parts.HudBackdrop`); the icons keep their own edges in each. Its Font Size is the header's
  (12 is the size its other measures are drawn for); the bag, the header line and the prices
  scale with it. The card is the house panel at the Flight Timer's fill (0.85) round a slim
  header (the bag, free slots out of your total, Junk Marker's "+N", the Stack button) over a
  cell per item (its icon, its marks, its price under it).
- Bag Space's cells and gap shrink with the Icon Size below 36 (the size the rest is drawn for):
  the gap, the price column and the price font follow it, to a floor, so a small row stays
  compact. At 36 and above nothing changes. Reverse Order only swaps which end the cheapest
  cell takes: the cells fill the same spots, so the card and its anchor do not move.
- Bag Space's Larger Cheapest Icon draws the cheapest cell about `BIG_SCALE` (1.25) times the Icon
  Size, the step up Drjay asked for to spot it at a glance. The growth is rounded to an even number,
  so the centred cell and the card keep whole-pixel edges. Its near edge stays where a plain cell's would be,
  the cells after it move over by the difference, and the card grows by it across the row. Count
  Filled Slots shows used out of total, its colour still from the free slots left, and Junk Marker's
  count as "-N" since selling lowers it. Slot Count on the Right swaps the count and the Stack button.
- Bag Space's scan reads every bag slot, so its container and item APIs are aliased once and the
  settings a scan reads for every slot are read once at its start. Scan entries are pooled and
  reused; a scan runs after every loot and must not leave tables behind. The row's buttons point
  into those pooled entries, so a scan always redraws the row too.
- Bag Space reads each slot through one reused item location (`C_Item.IsLocked`, `GetStackCount`,
  `GetItemQuality`, `GetItemIcon`) into one reused table, not `C_Container.GetContainerItemInfo`, which
  builds a new table per slot: with full bags, the scan after every craft made about 50 KB of garbage.
- Bag Space prices each item once per scan, not once per stack: a bag of one item in many stacks
  asked Auction Prices the same question for each. The prices it keeps last the frame of the scan
  (`GetTime()`), so they never outlive it, and live in a `do` block because the file is at Lua 5.1's
  limit of 200 locals in one chunk.
- Never offered, whatever they are worth: reagents (class reagents such as Flash Powder and
  candles), projectiles, quivers, quest items and keys (item classes 5, 6, 11, 12 and 13), items
  in an equipment set, BiS items, fishing poles (weapon subclass 20) and profession tools. You need
  them, or they free no bag space. The game has no call that says an item is a tool, so `TOOLS`
  lists the items with a `TotemCategoryID` in Forever's ItemSparse (build 70888): picks, skinning
  knives, blacksmith hammers, engineering tools, runed rods and the alchemy stones; the shaman
  totems sell for nothing and are never offered anyway. Tiif asked for this after nearly
  deleting a Mining Pick. Enchanting materials (trade goods subclass 12: dusts, essences, shards,
  Nexus Crystals, rods and wizard oils) are kept too, after a row filled with nothing else.
- An item's worth is its vendor price, or its auction price when higher (the last Scan Prices,
  else TradeSkillMaster), so an item worth listing sorts behind ones only a vendor wants.
  Anything an unfinished quest in your log still asks for goes last, matched by item name from
  the quest objectives ("Okra: 1/3", or "1/3 Okra" in clients that put the count first), rebuilt
  only when the quest log changes. That is on most kills and loots while questing, so the log is
  read by quest ID (`C_QuestLog.GetQuestIDForLogIndex`, `GetTitleForQuestID`) and its objectives
  with `GetQuestObjectiveInfo`, not `C_QuestLog.GetInfo` and `GetQuestObjectives`, which build new
  tables per entry and per objective: about 50 KB of garbage per rebuild with a 25-entry log.
- Food, drink and potions 10 or more levels below you (`OUTLEVEL`) are flagged as outlevelled:
  classic junk that is not grey.
- Stacking only counts plain bags: a quiver, soul bag or profession bag holds its own kind of
  item, and emptying one frees nothing for the rest of your loot. Protected items count too,
  since stacking loses nothing. Stacking is one move per bag update: the server locks both slots
  until a move lands, so the next waits for `BAG_UPDATE_DELAYED`; smallest into the fullest one
  that still has room, at most 60 moves, the first off a fresh scan, and anything left on the
  cursor goes back where it came from.
- Deleting: the slot is read again right before acting, as bags shift under a row drawn a moment
  ago. `DeleteCursorItem` is protected on Forever: it works only straight from a click on the
  icon, and is blocked from a confirmation button or a key binding, which only pick the item up.
  It also skips the game's own delete confirmation, so only Poor and Common are deleted directly;
  Uncommon and better go on the cursor, where dropping them brings up the game's prompt (type
  DELETE for Rare and up). A quest item takes a second Ctrl-click within 5 seconds: a warning,
  not a popup, since the delete must come straight from the click.
- The ignore list keeps the time each item was ignored, so it shows the newest first (an entry
  without a time sorts last). An item dropped or clicked onto its drop zone is ignored and goes
  straight back to its bag; the zone lights up while an item is held over it. Its rows' X shows
  while the row is hovered, and moving onto the X still counts as the row. Names not cached yet
  fill in once the item data arrives. The list is sized off the panel, as the scroll frame reads
  0 wide until a layout pass has run.
- Linking an item uses `ChatFrameUtil`, not `ChatEdit_InsertLink`: that is a deprecated shim
  Forever does not load.
- Bag Space's tooltip lines can each be turned off; the quest warning always shows, since it is
  what stops a needed item going by mistake. A stack's total is what is lost, and the split says
  how it adds up.
- The free count turns orange under a tenth of your slots free and red when full. An "Inventory
  is full" error brings the row up for 20 seconds whatever the threshold says; the threshold's
  events are needed only while it can hide the row.
- Unlock Mode moves the first icon's place, so a place saved before the card existed keeps the
  icons where they were; the card is drawn round the icons from it and kept on screen whole. Unlock
  Mode shows your own items, with samples in the empty slots so the whole row can be placed, and
  clicks do nothing while unlocked.
- Item data arrives in the background on first sight; a rescan waits for it only while something
  is still missing.
- The settings preview draws the same card with the same code on plain frames, from the addon's
  own samples (an item of each quality from Poor to Rare, a stack, an outlevelled one and one a
  quest needs): no bags are read and no click acts. Hovering a sample shows its tooltip lines.
- Bag Space's Ignore List window is its own file, loaded right after Bag Space, which keeps both
  under Lua 5.1's limit of 200 locals in one chunk. It reads the list and asks for a rescan
  through `ns.BagSpace`. Its search box is `ns.NewSearchBox` and its list scrolls in
  `UI.SlimScroll`, like the options window.

### Destroy Cheapest Item
- The switch is off until turned on. While it is off, nothing is registered and the popup is not
  built. While it is on, the only standing event is `UI_ERROR_MESSAGE`. Bag, loot and item-data
  events are registered only while the popup is open or a delete is waiting on the game.
- A full-bag error opens the popup while the loot window is open and every plain bag has no free
  slot. Bank, mail, trade, vendor and quest-reward transfers do the same only when Bank and Other
  Transfers is on, so loot detection stays on by itself. A full profession bag does not open it,
  and neither does a loot that still fits. It does not hook looting, so auto-loot is left alone.
- The offer is the cheapest stack by vendor price times count, from plain bags. Market Prices,
  off until turned on, also shows the auction house price from the last scan or the release's
  prices. No price shows it as unavailable. Rank by Market Value, also off, sorts by auction price
  times the stack, cheapest first. A missing auction price stays on the vendor total, and that
  total orders the list, picks the item, and decides the not-worth warning. Ignore Old Scans
  starts off. While it is on, a price older than Older Than is shown muted and left out of that
  order, and Older Than starts at seven days. With it off, an old price is still used. Turning
  the rank or the age on or off rebuilds the list at once.
  The Destroy and Incoming cards show the vendor price for one item and the whole stack. With
  Market Prices on, they show the auction estimate the same way, with the age of its scan. The
  row below them shows the vendor and auction profit or deficit for one item and for the two
  stacks being compared, regardless of Rank Quantity. The worth check always compares those
  actual stacks; Rank Quantity changes ordering only. The auction comparison shows the age
  of the scans it uses, Destroy first and Incoming second when the ages differ. Quest loot the client identifies uses
  Make Room for Quest without a price comparison. Other loot with no usable positive price
  shows the two-click Destroy Anyway action even when its setting is off, and does not show a
  comparison. With Rank by
  Market Value on, the auction line uses the fresh auction price or the vendor fallback, and the row is left off while
  Market Prices is off. An item name is held to two lines,
  which fit beside its icon, so the prices start at the same height on every card. The popup is
  kept on screen.
  Destroy Anyway, off until turned on, adds a smaller button when incoming loot with a known
  price is worth less. Loot with no known positive value shows the same button regardless, so
  default settings can still make room for it. It still takes a click,
  and the same second click and delete
  window as Destroy. A bag that reports
  no family is treated as plain, which is how the backpack is counted when that return is missing.
  Each quality has its own switch: Poor through Rare start on, and Epic, Legendary, Artifact and
  Heirloom start off. Several can be on at once. Left out, whatever the quality: quest items and
  keys, recipes, quivers and ammo, soulbound armor and weapons, item-set pieces,
  equipment-set items, BiS items, library books (item IDs supplied by Discovery), profession
  tools and the Hearthstone, anything with no vendor price other than a consumable while
  Consumables is on, and everything on this feature's ignore list. Profession tools and the
  Hearthstone are left out by the scan itself, not the Ignore List, so they stay out whatever
  the list holds, even with All Items or Include Zero-Vendor-Value Items on.
  Bags, consumables, reagents, trade goods,
  miscellaneous items and unbound gear are offered when their quality is on and they have a
  vendor price. Consumables
  starts on and also offers ones a vendor will not buy. All Items starts off. While it is on, the
  quality switches and the vendor-price rule are skipped. A profession bag is scanned only if
  the selected incoming item can use the slot; transfers without a selected loot item use plain
  bags. Every
  other item left out above stays left out, and so does anything on this ignore list. Keep Items
  Worth More Than, on the Bag Clean-up card, also keeps a stack whose value, the one the list is
  sorted by, is above it. All Items skips that limit too. An item whose price is not
  loaded yet is asked for once and added when it arrives. Bag Space does not have to be on.
  Nothing is destroyed on its own.
- Include Zero-Vendor-Value Items and Include Bound Armor and Weapons start off. Each lifts only
  its named vendor or bound-gear rule; quest items, tools, set pieces, BiS items and the other
  protections stay. Estimate Worn Vendor Price starts off and scales damaged armor and weapons by
  their remaining durability, with the result labelled Vendor est. Rank Quantity keeps Batch
  (stack) as its default and can rank by one item instead. Keep Items Worth More Than always checks
  the whole stack, even when the list ranks individual items.
- Reagent Bag When Full starts off. When both the ordinary bags and reagent bag are full, and the
  selected incoming item is available and marked `isCraftingReagent` by `C_Item.GetItemInfo`,
  it adds eligible reagents from the reagent bag to the same cheapest-first list. All Items still
  requires those reagent-bag conditions. The second click checks free slots and both reagent
  classifications again before picking up the item.
- Every quality, including poor and common, asks for a second click on that same button. The
  first click prepares the delete and the button names that item ("Click again to destroy"
  plus its link). That confirmation is for that slot, item, stack size and link, against the loot
  shown, on that button. A different item, paging either card, a stack or link that changed, or
  the other button (Destroy Anyway after Destroy, or the reverse) clears it. Locked loot cannot
  be confirmed, even with Destroy Anyway. After a delete the retry checks the original loot's
  slot, item link and quantity again. The
  second click is the one the game accepts: on this
  client `DeleteCursorItem` only runs from that hardware click, and a later confirm button cannot
  run it. If the game still opens its own delete window, it is left for the player and never
  accepted or typed for here. If the delete does not take and no window is open, the item is put
  back in its slot, so it is not left on the cursor. The addon says it was destroyed only after a
  bag update shows that stack gone and the count dropped by that stack. At the second click the
  slot is read again with live settings: the item, its link and stack, the bag type and whether
  the incoming loot still fits it, every item left out above, the quality and vendor-price rules, the vendor price
  shown, and Keep Items Worth More Than. If any of it changed, nothing is deleted and the list is
  rebuilt.
- After the stack is gone, the loot is taken only when its window is still open, the slot still
  has the item, and the player is out of combat. Otherwise the message says to loot it again. A
  bank, mail, trade, vendor or quest window says "Loot it again after making room." on the
  popup, because that item has to be clicked again. A loot window that closed before the delete
  finished has nothing left to loot; the message says room was made. A bag change while the
  popup is open rebuilds the list.
- Closing the loot window closes the popup and drops the loot it was holding, unless a delete is
  still waiting on the game or a transfer window is still open. The Incoming card is drawn only
  when an item is waiting in that window, so it is never an empty section. Closing the bank,
  mail, trade, vendor or quest window closes the popup when loot is not open and no delete is
  waiting. Those closes are the frames' own hide events, not a timer.
- Ignore Item is the red pass icon in the corner of the Destroy card. It stores that item ID
  on this feature's own list and refreshes the candidates. Under Ignore List, enter an item
  name the client can resolve, an item ID, or a link and select Add (or press Enter). You can
  also drop an item onto the list's drop button: check its name and icon, then choose Accept
  to add it or Decline to leave the list unchanged. Remove applies to one entry, and Clear All
  empties the list after confirmation. The list holds only your own entries.
  The popup anchors to the
  chosen side of the loot window (Top, Right, Bottom or Left) with a gap, and moves when that
  window moves. Dragging is off until Movable is on. A dragged place is kept with the profile
  until Reset Position, and it wins over the side until then. While a transfer or a delete keeps
  an undragged popup up with no loot window, it sits in the middle of the screen.

### Trainer
- Closing a non-profession trainer checks the current spellbook for lower ranks even without a learned-ability notification. The trainer type is captured while its window is open. A fresh visit drops the previous popup list; kept-only rank offers stay silent automatically but remain available through Check Bars. Combat deferral is unchanged.
- The new-ability glow is LibCustomGlow's on the action buttons, never Blizzard's own new-ability highlight: that marks table is read from secure code, and a write from an addon taints it.
- Blizzard's, EllesmereUI's and the controller bars' buttons all inherit ActionBarButtonTemplate, which lists them in ActionBarButtonEventsFrame.frames, so the glow finds every bar there.
- Paging and slot events arrive before the buttons pick up their new action, so the glow waits a frame, and a burst of events costs one pass.
- An uncached spell has no subtext yet; read as rank 0 it would pass for a downrank, so it is skipped.
- A lower rank beside the highest one on your bars stays, for downranking (a healer's Rank 1 heal next to the main one); only the highest copy is swapped. Kept spells are still listed, flagged.
- A macro on the bars that names a lower rank, `Heal(Rank 1)`, is listed under the spells by the macro's name and never swapped: placing the spell would replace the macro. Only spells in bar slots set the highest copy, so a macro below one of them is a downrank and stays, and the bar slots are judged as before. A macro that also casts the spell with no rank casts the best one, so it is never listed; only cast lines are read (the game's localized /cast, /use, /castsequence and /castrandom), so #showtooltip and chat lines do not count.
- New abilities stay lit per character in the account store, so a reload does not drop the glow. Forever
  reports "Unknown" for the player's name early in loading; until the name is known, new abilities are
  kept in a table that is never saved, since an `Unknown-<realm>` entry would be shared by every character.
- The popup never opens in combat (rank swaps cannot happen there); it waits for combat to end and keeps the list it had.
- Away from a trainer (a tome, a quest reward) the popup opens `SHOW_DELAY` (2 s) after the last new ability, instead of waiting for TRAINER_CLOSED.
- Casts and bar changes are listened to only while a new ability is waiting to be used or still lit.
- A new ability stops waiting `NEW_EXPIRY` (a day, by the server clock) after it was learned, cast or not: one never cast, or cast only at another rank, would otherwise keep the bar events on for good. One saved before learn times were kept starts its day at the next glow pass.
- `KEYBOARD_SLOTS` is 180, the keyboard action slots; the controller's slots follow them.

### Quest Automation
- Saved rewards live in the profile, kept per class (`questRewards[CLASS]`, quest ID to item ID), so a shared profile carries its picks and characters of different classes on one profile never take each other's reward. The Saved Quest Rewards window shows and clears only the current class's list, and redraws on a profile switch.
- Picks from before they were kept per class sit at the top of `questRewards` with no class. The first class to read the picks takes them all, once; nothing is deleted, and a class's own pick wins over an old one for the same quest.
- An old pick may be another class's, so it is taken as the negative item ID: not confirmed. It shows in the Saved Quest Rewards window as Not confirmed and is never selected or handed in for you; Alt-clicking that reward again confirms it. The window's Confirm All, shown only while the class has a pick not confirmed, asks first and then confirms every one of them for this class at once, for players who know the old picks are theirs.
- The Saved Quest Rewards window is `WIDTH` 620 wide so its English subtitle, with the Alt-click hint, fits on
  its one line before the close button; it ran out of the window at 460. A longer translation is cut short.
- A reward's item ID comes with it before the item is cached; its link may not.
- Every layout of the rewards ends by clearing the choice (the reward panel's OnShow, then QUEST_ITEM_UPDATE as uncached items arrive), so the saved pick is selected after QuestInfo_ShowRewards.
- A quest a player shared with you is not shared again when you accept it: the group already has it.
- Sharing makes the same call as Blizzard's Share button (QuestLogPushQuest). It is blocked in combat, so a quest accepted mid-fight is not shared.
- A quest that asks for gold to hand in (`GetQuestMoneyToGet`) is left on its reward step for the player: the gold is taken by `GetQuestReward`, and Blizzard's Complete button asks to confirm the payment first (`CONFIRM_COMPLETE_EXPENSIVE_QUEST`), which handing it in for them would skip. The progress step before it still continues.
- An NPC with several quests: the first finished one is handed in, else the first on offer is opened. A choice of rewards waits for the player unless this class has a pick for it.
- Skip Grey Quests reads the same grey flag the game's quest windows grey a title by: `isTrivial` on a gossip quest, `GetAvailableQuestInfo`'s first answer in a quest greeting, and `C_QuestLog.IsQuestTrivial` as a quest's text opens. A grey quest is neither opened nor accepted for you, the first one on offer that is not grey is opened instead, and hand-ins are not changed. Accept Shared Dungeon Quests leaves a quest to Accept Quests while that is on, so a grey one shared with you is left too.
- The quest Modifier key keeps its saved key `questSkipModifier`; `questModifierMode` says whether holding it skips the quest steps (the default) or is what triggers them.
- Auto Gossip picks a lone option only when its icon is one of `GOSSIP_ICON_PATHS` (vendor, trainer, banker, auctioneer, stable master), resolved with GetFileIDFromPath on first use. The binder (hearthstone), the generic gossip icon and the rest are never picked, so nothing that costs money or moves you. A lone taxi option is picked only at a flight master: some lone flight options fly you straight off, so it needs a flight point within `MASTER_REACH` (50 yards) of you, the reach FlightPoint already takes as having spoken to that point's master (`ns.AtFlightMaster`, in `Travel/FlightPoint.lua`, read with the Flight Point Reminder off too). Quest Path and retired nodes do not count. Without GetFileIDFromPath it does nothing.
- Auto Gossip leaves a flagged `selectOptionWhenOnlyOption` option to Blizzard's gossip frame, which selects it before GOSSIP_SHOW reaches the addon unless the game forces the window open (`ForceGossip`). It does pick in a forced window, flagged or not: Forever forces a banker's, whose lone option is the deposit box, so leaving forced windows meant bankers were never picked. It never acts with a quest listed (that is the quest automation's), with more than one option, with an option that is not Available, or in combat, and selects once until GOSSIP_CLOSED or PLAYER_INTERACTION_MANAGER_FRAME_HIDE (any NPC window closing), so a missed GOSSIP_CLOSED cannot stop it for the session.
- Auto Gossip has its own Modifier and Modifier Does, as the quests do. `SelectOptionByIndex` is not hardware-gated in the API documentation (its secret-argument rule only allows untainted callers), and Blizzard's gossip frame makes the same call on show.

### Pet Tracker
- Demonic Sacrifice leaves one of `SACRIFICE_BUFFS` on the warlock in place of the demon, so a warlock who sacrificed theirs is left alone.
- Demonic Pact (`DEMONIC_PACT`, 425464) keeps that buff while a different demon is out, so with it known the buff skips nothing: Pet Missing still shows with no demon out. 425464 is the talent node's spell, from the in-game tooltip; whether the client reports it known is untested (for Lone Wolf it reported the taught spell instead).
- The pet's health is secret in combat, so a step curve (`UnitHealthPercent` with `curve`) turns it straight into the warning's alpha. `STEP_EDGE` puts the step just under the threshold.
- The low health warning stays shown at alpha 0, as a secret value cannot hide it, so it sits on top of the alert stack (`STACK_ORDER` 5), where it leaves no gap between the others.
- The client hides the player's own auras in combat and for a whole battleground or arena. Each sacrifice buff is still read when `C_Secrets.ShouldSpellAuraBeSecret` lets it through; otherwise the last answer stands. Finrodi saw Pet Missing after sacrificing in Alterac Valley, since the buff was never seen there. The Demonic Sacrifice cast (`DEMONIC_SACRIFICE`, 18788) counts as sacrificed when its spell ID is not secret, and dying or a demon coming out clears it, as both take the buff. After a reload inside a battleground nothing is known until the buff can be read or the cast seen. Assuming a sacrifice from the talent alone would silence Soul Link builds, which have it but keep their demon out.
- A pet can take a few seconds to come back after dismounting: `DISMOUNT_DELAY` (5 s) keeps the warning away meanwhile.
- The warning is fitted to its text only with a background, so elements anchored to it keep their spot.
- Warn While Unhappy (`petUnhappy`, off) reads `C_PetInfo.GetPetHappiness`, refreshed on the pet's `UNIT_HAPPINESS`
  (registered only for a hunter with it on). `UNHAPPY` (1) is the lowest of its three levels, as the game's own
  happiness icon reads them (`PetHappiness.lua`); content (2) does not warn. Its docs mark no secret return, so it
  is read in combat too. It sits after the passive warning and before low health, whose warning is always
  returned and left to its alpha curve.

### Scout
- The game gives addons no list of what a creature casts or how it is built, so Scout's data is
  built by Tools/build/scout.py from the CMaNGOS classic database (GPL-3.0, credited on the Credits
  page): what a creature's scripts and spell list cast (not the casts when it spawns, is out of combat,
  evades, reaches home, or for a quest or an emote), its Armor, its six Resistance columns, its
  immunity masks and whether it can be tamed. Wowhead Forever's creature pages fill in the creatures
  the database has no spells for: most raid bosses, whose abilities are in the server's code, and
  Forever's new creatures.
- Spells are cleaned with the game's own SpellName table: one the client has no name for, a
  creature's spell to summon itself, spells the scripts put on creatures that never cast them
  (Meathook, Dazed, the campfire's Camp Benefits and Boosted Rest) are dropped, and of each spell
  name only the newest is kept (older ranks are another creature's version). Names, icons, range,
  cast time and descriptions are read from the game for each spell, so they are the client's own
  text; there is no cooldown to read for a creature's spell.
- Armor is the creature's own where the database has it (Ragnaros has 4691, more than a level 63's
  3731); the game's ExpectedStat for its level, shown with a `~`, where it does not. The cut of your
  physical damage is classic's: armor / (armor + 400 + 85 x your level), at most 75%
  (ExpectedStat's ArmorConstant is that 400 + 85 x level). A `??` creature counts as level 63 if it
  is a world boss, else as ten levels above you, the furthest a level shows.
- Immunities are the creature's two masks: the schools (bit 1 physical, 2 holy, 4 fire, 8 nature,
  16 frost, 32 shadow, 64 arcane) and the mechanics (bit n - 1 for MECHANIC n: stun 12, fear 5,
  root 7, snare 11, silence 9, sleep 10, charm 1, polymorph 17, banish 18, disorient 2, interrupt
  26, bleed 15, shackle 20, disarm 3). Only those a player can cast are listed. A negative
  resistance is left out.
- The database is classic 1.12, so a creature Forever has changed may differ from it.
- Hunters can tame a beast of their level or lower, so a tameable one above it reads
  "Untameable until level N" in red, and one whose level shows as `??` "Untameable at your level".
  The family is the game's (UnitCreatureFamily); whether it can be tamed at all is the database's.
- What a beast teaches is Classic Era's CreatureSpellData row for the beast's PetSpellDataId in
  the database: Forever's client has no such table. Each spell's rank is Forever's own Spell table
  ("Rank 2"), shipped as numbers (`ns.ScoutPetRanks`) so no translated "Rank" text is parsed.
  Forever renamed Screech to Demoralizing Screech; the IDs are the same.
- Forever's new pet abilities and ranks (Savage Rend, Swipe, Web, Thunderstomp 4) are in no
  CreatureSpellData row: their ranks are the pet families' skill lines in Forever's own tables
  (CreatureFamily, SkillLineAbility), and the beasts that teach them are the ones Wowhead Forever's
  page of each spell lists under Taught by. Such a beast counts as tameable.
- An ability's ranks include the ones no beast teaches, so a pet that learned a rank elsewhere is
  read at its real rank and gets no alert for a lower one.
- Your pet's rank of an ability is the highest rank in its spellbook
  (`C_SpellBook.IsSpellKnown(spell, Enum.SpellBookSpellBank.Pet)`), read again after UNIT_PET or
  PET_BAR_UPDATE. A taught rank above it is green; an ability your pet has no rank of is not
  "higher", so a cat sees no alert for a boar's Charge.
- The Higher Rank Alert checks nameplates, your target and mouseover (only those carry a unit to
  read), for a beast you can tame at your level. It shows once per spell a session, in the shared
  toast.
- The data is packed like Glimmer's spots and unpacked when Scout is first on, out of combat;
  turned on in combat it waits for combat to end. A creature whose ID is hidden gets nothing
  added; one whose level is hidden gets its abilities but no armor or pet family. A spell the
  client has no data for is left out.
- The details are Scout's own tooltips (GameTooltip copies), shown while the details key is held
  (MODIFIER_STATE_CHANGED, that key only) and hidden with the creature's tooltip: under it for In
  the Tooltip, or the game's own spell tooltips beside it, on the side with more screen. A tooltip
  in the lower half of the screen (the game's default spot, bottom right) gets them above it, the
  spell tooltips stacked upward from its bottom, still in the list's order: grown down, the screen
  clamp pushed them up over the tooltip and each other. Where it sits is read in screen units
  (GetEffectiveScale) for a scaled tooltip, and its centre is secret while its anchoring is
  (`SecretWhenAnchoringSecret`), so then they go under it, on its right. The creature's tooltip is
  never redrawn: refreshing Blizzard's tooltip from addon code would re-run its unit code under
  taint, where combat's secret values break it.
- A spell whose description is empty is asked of the client once (Spell:ContinueOnSpellLoad); some
  creature spells have none, so asking again would never end.

### HDR
- HDR and Peak Brightness set the game's own `HDRFactor` and `HDRPeakBrightness`, which have no place in the game's options. Peak Brightness also turns on `useHDRPeakBrightness`, without which the game ignores it. The card shows only where the client has `HDRFactor`. HDR Settings (`hdr`, off by default) is the opt-in: until it is on, the card leaves both alone.

### Console Variables
- Its switch (`consoleVariables`, off by default) only lets the card's Open button work: the window is built on its first open, and nothing is listened to before then or while it is closed. Turning the switch off closes it.
- The list is the game's own: the entries of `ConsoleGetAllCommands` that are console variables (`Enum.ConsoleCommandType.Cvar`; its commands, macros and scripts are left out), read once, the first time they are needed. Each one's value and default are read with `C_CVar.GetCVarInfo` once as the window opens and kept: `CVAR_UPDATE` names the one that changed (its first payload), so only that one is read again, and the search and the tabs filter what is kept. Another addon setting console variables as combat starts and ends would otherwise cost a read of every one per change while the window is open. One that is secure, read-only or locked from the player is left out: `C_CVar.SetCVar` refuses it.
- At most `SHOWN_MAX` (150) rows are drawn: the row engine makes a frame for each row and there are thousands of console variables, so the footer says how many matched and the search narrows them.
- A value counts as its default when both read as the same number: the game writes defaults like `0.080000`.
- Nothing is changed in combat, as with HDR: the game protects some console variables then, so an edit, a reset or an import says to try again after the fight. A value the game does not take (`C_CVar.SetCVar` answers false) is named in chat. The window listens to `CVAR_UPDATE` only while it is shown, and reads every one again on its next open.
- A string is `!NFCV1!` and `{ v = 1, cvars = { [name] = value } }`, written by `Shared.Encode` and read by `Shared.Decode.String` with its size and bomb caps, one level deep and at most `MAX_CVARS` (1000) of them. A name that is not one word of at most 64 letters, a value that is not a string of at most 255, or a control character or `|` in either refuses the whole string. A name that is not a console variable this client lets you change is left out and counted in the confirmation. Nothing in a string is run: its names and values only ever reach `C_CVar.SetCVar`.
- The console variables that name this account, client or computer (`NOT_SHARED`) are never exported or imported, and an import counts them as left out; the window still lists them to change by hand. They are the character picked at login (`lastCharacterIndex`), the realm and Battle.net portal (`plunderstormRealm`, `portal`), the client's languages (`locale`, `textLocale`, `audioLocale`), and this computer's devices: the monitor, graphics card and API and resolutions (`GxMonitor`, `GxAdapter`, `GxApi`, `GxWindowedResolution`, `GxFullscreenResolution`, `GxNewResolution`) and the sound and voice chat devices (`Sound_OutputDriverName`, `Sound_OutputDriverIndex` and their `Sound_VoiceChat` output and input pairs). A shared string is for settings; these would point another player's client at a realm, language or device of the sharer's. Matched in any case, as the game names console variables. Forever has no `accountName`, `accountList`, `realmName` or `realmList`, and a name the client does not list is left out anyway. Graphics quality and camera settings are shared as before.
- Export writes what the list holds, its tab and search included, leaving out a value a string could not carry; past 1000 it asks for a search first. The import's confirmation lists the first `LISTED_MAX` (8) changes, from what to what, and counts the rest and what is left out.
- Pinned Console Variables (`pinnedCVars`, off by default) adds a pin to each row and a Pinned tab. A pin keeps the value the console variable had when pinned, or the one last set for it in the window; a change made anywhere else is put back. The pins are in the account store (`pinnedCVars` there), not the profile: most console variables are per install or account, a profile switch should not change them, and a profile string must not carry them.
- They are put back once a session, from `ns.Apply` after login, only where the value differs, and only while both switches are on: nothing is registered for it otherwise. In combat it waits for `PLAYER_REGEN_ENABLED`, as the window's own edits refuse combat. One chat line counts what was put back, only when something was; a value the game refuses is named. A pin whose console variable this client does not have, or no longer lets you change, is skipped and kept.
- `VARIABLES_LOADED` has no fixed order against `PLAYER_LOGIN`; console variables stored on the server could load after the put-back. The controller's camera speeds (`GamePadCameraYawSpeed`, `GamePadCameraPitchSpeed`) are stored with the install, so they are read before any addon loads.
- Console variables stay out of profile strings: the game saves them itself, per install, account or character, not per profile, so a profile switch or import would change graphics, sound and camera settings with no list of what changes.

### Stealth Reminder
- The form IDs are `GetShapeshiftFormID` values, the same ones the Threat Meter reads.
- A reminder is fitted to its text only with a background, so elements anchored to it keep their spot.

### Lava Jumps
- The combat log is closed to addons on Forever, so a tick is a `UNIT_COMBAT` fire wound on the player inside a dungeon or raid. Nature is not counted: poison ticks look the same as slime. Out in the world, fire casters and poisons started the bar while questing (Thanleros, 2.2.0). Its amount is secret and is never read; only the time it lands is used.
- Nothing says the player is standing in lava, so the bar starts on the third tick: two gaps `MIN_GAP` to `MAX_GAP` long within `SAME_GAP` of each other set the interval, so a caster's uneven hits do not. Once running, a gap that differs by more than `SAME_GAP` changes it only when the next gap agrees, so one stray spell hit does not.
- Every tick restarts the countdown from when it landed, whichever way the server keeps its clock after a jump. A hit less than `MIN_GAP` after the last tick is a stray spell and is passed over, unless that tick was counted as dodged: then it is the dodged tick landing late, and the grade becomes MISS.
- A tick that has not come `TICK_GRACE` after it was due was dodged if you jumped since the last one, and graded; with no jump, or a jump nowhere near the window, it means you left the lava, and the bar goes: only a jump in the window can clear a tick.
- The jump has to reach the server while the tick is still ahead of it, so the window ends one world latency before the tick and is one jump long. A jump's length is measured on each landing (`MIN_AIRTIME` to `MAX_AIRTIME`, `AIRTIME` until then). PERFECT is the middle `PERFECT_SHARE` of the window.
- `OnUpdate` runs only while the bar is counting: there is no jump event, so `IsFalling` is read each frame then.

### Quiz
- The Quiz and Flight Timer use HIGH strata, like the Aim Trainer, so reminder text stays behind their controls.
- `CAMPFIRE_SEATED` (1229739) is Forever's "Welcoming Campfire" aura, present only while seated at a campfire (probed 2026-09-24). "Campfire Nearby" (1283391) is an area aura from simply walking past one, so it is not used.
- Auras cannot be read in combat, so the camp check pauses there rather than reading a missing aura as having walked away.
- A dismiss with no reason is the close button; one with a reason closes only what that reason opened, so landing never shuts a quiz opened by hand.
- In `QuizData.lua` the first answer is the right one; the quiz shuffles them before showing.
- Asked questions are kept per account by their text (`quizSeen`), so none comes back until the whole bank has been asked, across sessions, and new questions join the unasked ones.

### Daily Word
- Everyone gets the same word on the same day without any server: the day is the one the next
  daily reset falls on, less one (`GetServerTime` plus `C_DateAndTime.GetSecondsUntilDailyReset`,
  in days), so the word changes at the daily reset, and `FIRST_DAY` (20741, 15 October 2026 UTC)
  is #1. Day N's answer is the Nth in `ns.DailyWordAnswers`, starting over after the last.
- `Tools/build/daily_word.py` shuffles the answers with a fixed seed, so a run gives the same
  order. Rebuilding with other sources, words left out or seed changes the words of days already
  played, and players comparing a day's result would have had different words.
- The words are public domain: the answers are the five-letter words of 12dicts' 2of12 also in its
  3esl learners' list, less plurals and past tenses and a hand-picked list of slurs and crude
  words; every answer and every five-letter word of ENABLE is accepted as a guess. 12dicts asks
  for acknowledgment, which is on the Credits page.
- The words are two strings of five-letter words, not tables: the accepted ones are sorted, so a
  guess is a binary search, and nothing is built when the file loads.
- The letters are typed into an invisible edit box over the grid, which keeps the keyboard while
  it has focus: Play and the game buttons focus it, a flight opening it by itself does not, and
  Escape, a finished game and closing it all let go.
- A result is saved for the account, so every character shares the day's game, streak and best.
  A streak counts consecutive days won; a day skipped breaks it.
- Shared results mark each letter with raid target icons, `{rt4}` (green triangle) in place,
  `{rt1}` (yellow star) elsewhere in the word and `{rt5}` (moon) not in it: chat cannot color text
  or show the colored squares other word games share.

### Block Drop
- Its keys reach the game only while a round runs: OnKeyDown stops a game key going on to the
  player's bindings with `SetPropagateKeyboardInput(false)` and lets every other key through. That
  call is refused in combat, so the window closes when combat starts and never opens in it.
- A held move or soft drop repeats from the OnUpdate that already runs the fall (`REPEAT_DELAY`,
  `REPEAT_EVERY`) until OnKeyUp; a repeated OnKeyDown for a key already held is ignored, so the
  speed does not depend on the client's key repeat.
- The seven pieces take the item quality colours (`ITEM_QUALITY_COLORS`), and each comes from a
  shuffled bag of all seven, so no piece is missing for long.
- Each block's light top and dark bottom edge (`EDGE_ALPHA`) are hairlines, so they stay one pixel
  at any UI scale; the ghost and a used Hold piece leave them off, so they read as not solid.
- A piece that cannot fall locks at once; a turn tries the piece in place, then one and two
  columns either side (`KICKS`), so it turns against a wall.
- Hold swaps the falling piece once per piece (`canHold`, reset when a piece locks), and the
  Next column shows the three pieces after it (`QUEUE`).
- A clear scores its lines' points, plus `COMBO_POINTS` for each clear in a row before it, half
  as much again for a four-line clear right after another (`B2B_RATE`, which other clears end and
  a lock without a clear does not), and `ALL_CLEAR_POINTS` when it empties the board, all times
  the level. A short callout on the board names the best of these.
- Enter starts or carries on a game but is never held back while a round runs, so chat keeps it.
- The best score is the account's (`blockDropBest`). Closing the window mid-round, as landing
  does, still keeps a new best.

### Boat and Zeppelin Timers
- The game draws nothing for a boat or zeppelin on the minimap: no tracking type, area POI or
  vignette covers them, and the minimap's own mouseover tooltip comes from the engine
  (`GameTooltip:SetMinimapMouseover`) with nothing an addon can read or extend. So each stop gets
  its own minimap pin, placed by `Parts.MinimapLayer` (Shared/UI/MinimapPins.lua) like Glimmer's.
- A pin sits where the ship waits at its stop (Journeys' stop point, the taxi path node with a
  delay), not at the town map's dock pin: the Horde towers each hold two zeppelins about 50 to 60
  yards apart, so one pin per tower could not tell which ship a click recorded. `PIN_SIZE` (16)
  keeps the two pins of a tower apart at the default zoom; `MAX_PINS` (3) is the most stops one
  map has (Auberdine's).
- A left click on a pin records an arrival and a right click a departure, against `GetServerTime`.
  Click at the actual arrival or departure, rather than partway through its stop. Another click
  corrects the phase.
- The tooltip's countdown is redrawn every `UPDATE_EVERY` (1 s) only while the pointer is on a
  pin. The pins are placed only on a zone or loading event; the layer moves them while you move.
- `TransportData.lua` is generated by `lua5.1 Tools/build/transport.lua` from Journeys' ships, one
  entry per ship stop. A ship with a published cycle time uses it: warcraft.wiki.gg's "Travel
  guide to zeppelins and boats" gives Undercity-Orgrimmar every 3:59 and Undercity-Grom'gol every
  5:15, with every ship docked 60 seconds (the Feathermoon Ferry 30). Journeys' path-length
  estimate (each dock's wait plus each leg's yards over its flat speed) had those two at 6:44 and
  6:08, outside the refine band, so a second sighting could never correct them.
- A ship `TransportRoutes.lua` does not hold keeps Journeys' estimate until it is timed in game;
  every ship has route data today. The flat speed ignores acceleration, so the estimate can be well
  off. Rebuild after Journeys' network or speeds change.
- A second sighting of the same kind (arrival after arrival, departure after departure) at the
  same stop measures the period: the time between them divided by the whole cycles in it. It is
  kept only when exactly one cycle count puts it within `REFINE_BAND` (15%) of the data's
  period; otherwise the sighting just re-anchors the phase. The measured period is saved with it.
- An estimate more than `STALE_CYCLES` (6) cycles past its last sighting shows as out of date
  instead of a countdown: by then a small period error has added up to a large phase error.
- The three-stop Southshore boat is one pin at each of its docks, naming both places it sails
  on to.
- Sightings are saved in the account settings per realm (`transportSightings`), keyed by stop, not
  the profile: a realm's transports run on the server's clock whichever character watches them.
  Turning the feature or QoL off keeps them.
- Each login and enable drops sightings older than the last weekly reset (from
  `C_DateAndTime.GetSecondsUntilWeeklyReset`), since the weekly restart restarts the
  transports, and sightings of stops no longer in the data. An unscheduled restart is not
  detectable; only a new sighting fixes that phase. Enabling prunes only once `IsLoggedIn`; at
  login, PLAYER_ENTERING_WORLD prunes.
- A backwards server clock suspends an estimate until a fresh sighting.
- Every ship is timed as one instead, from a ride or a click at any of its docks. `TransportRoutes.lua`
  holds each one's round trip, when in it the ship reaches and leaves each dock, and the trigger
  segments on the way. It is generated by `python Tools/build/transport_routes.py` from
  the transport data (the notice is in LICENSE.md), with the Forever ships
  measured on Forever, including the Bravery's call at Southshore. Its seven classic ships are
  unchanged.
- The Forever ships (the Bravery, Stormwind Harbor-Auberdine, both Zephras Isle skycutters and
  Powderfuse Port-Steamwheedle Port) used to be click-only on Journeys' estimates, which ran 12 to 23%
  long; the Bravery's, Stormwind Harbor's and the Dalaran skycutter's were outside `REFINE_BAND`, so
  a second sighting could never correct them.
- The Forever ships are unnamed in the data, so each is named by its docks.
- The data keeps places on the whole-world map, so the generator fits world yards per continent
  on the docks both share and stops if one is 20 yards or more from ours; all twenty-five are within
  14. The fit uses every dock: on the classic docks alone, Powderfuse Port is 26 yards out. Points
  tagged `rawp` (the Zephras Isle side) are already world yards on Zephras Isle's own continent, with
  x and y swapped.
- A trigger segment is a piece of the recorded path, not a point: the path for `WINDOW` (4 s) either
  side of each of the data's trigger points, in `CHORD` (2 s) pieces. A single point misses
  rides: polled every 0.8 s at about 30 yards a second, a rider standing 15 yards off the recorded line
  has about one sample inside a point's 20 yards, and often none. That is the likely reason two
  Alliance boats never timed for a player who rode them all; the data's single point on the
  Stormwind Harbor boat timed no rides live, and its Forever triggers are runs of five points.
- The Zephras Isle skycutters have no trigger points in the data, so each of their legs gets one at its middle, on
  the longest stretch of it on one continent.
- The Dalaran skycutter is also timed from its dockmasters' arrival calls (`TransportCalls.lua`):
  Arcanist Laurain (256306) at Dalaran and the High Order Dockmaster
  (275269) on Zephras Isle, NPC IDs from warcraft.wiki.gg. A call is matched by the speaker's NPC ID
  from its GUID, not its text, so it works in every language. The game sends the line as monster
  chat (`CHAT_MSG_MONSTER_SAY`, YELL, EMOTE or the raid boss emote, all four heard), and it is the
  ship's arrival: three calls in a row were measured exactly 347.0 s apart.
  - Laurain says a second, unrelated line 5 s after the call, so a dockmaster's lines after one are
    ignored until the ship has left and `QUIET` (5 s) more; a departure line would be ignored too.
    Someone who comes within earshot between her two lines takes the second as the arrival, 5 s late,
    until their next ride or call corrects it.
  - The chat's GUID is secret in chat messaging lockdown (`SecretInChatMessagingLockdown`), which
    the docks are never in; a secret one is skipped.
  - The events are registered only on the two dockmasters' maps (`Calls.Watch`, from the same zone
    refresh as the ride watch), so the rest of the world's NPC chatter costs nothing.
  - The Windshapers Dockmaster, who calls the Mulgore skycutter, is not in it: no source gives its
    NPC ID yet. Targeting it and `/run print(UnitGUID("target"))` gives the ID to add to `CALLERS`.
- A piece within `CLEARANCE` (40 yards) of another ship's piece is dropped, so a ride past one cannot
  time the wrong ship; none is that close today. A piece slower than `MIN_SPEED` (8 yards a second)
  stops the generator: the ship is docked there.
- Their round trips replace Journeys' estimate for those ships, and the wiki's 3:59 for Undercity-
  Orgrimmar: a player's tooltip from the game had the Thundercaller about 2:10 in the air, as a
  356 second cycle gives and a 239 second one cannot.
- No event says where the player is, so while the feature is on in a zone a ship passes through, or
  out at sea, `TransportRide.lua` reads `UnitPosition` every `POLL` (0.8 s) and stops in any other zone.
  The zones are the data's for each ship (`zones`): every dock's, the cities beside the
  zeppelin towers, and Hillsbrad Foothills and Silverpine Forest under the Dalaran skycutter. A map
  goes through `SameMap` first, so Zephras Isle's second map (2665) counts as the island.
- A ride counts when the player is within `TRIGGER_RADIUS` (20 yards) of a trigger segment, between
  its ends, moved within `SPEED_BAND` (35%) of the ship's speed on that segment and heading its way
  (`HEADING_MATCH`), and is not on a flight path or swimming: walking, flying or swimming past it times
  nothing. Where along the segment the player is gives the moment in the ship's cycle; standing at
  the bow or the stern of a 40 yard deck is under a second either way. A ship is timed at most once
  every `LOCKOUT` (30 s).
- Rides are kept per realm in the account settings (`transportRides`), as one cycle start. A ride
  within `RIDE_MISS` (3 s) of a whole number of cycles from the first one keeps it and measures the
  cycle from all of them, when that lands within `RIDE_BAND` (2%) of the data's; one that does not fit
  starts over. A click at either dock times the whole ship the same way.
- Rides are not dropped at the weekly reset: the ships keep the realm's clock through
  maintenance. If Forever's restart does move them, the next ride starts over.
- A timed ship's tooltip is its name, then each dock with its departure (yellow, red under
  `LEAVING_SOON`, 30 s) or arrival (green), the colors at the top of `Transport.lua`.
- Each stop's map position is worked out once, with `C_Map.GetMapPosFromWorldPos`, the first time
  its map is shown. Disable unregisters the events and hides the pins; nothing is built until the
  feature is first on in a zone with a stop.
- Forever is one world, and a ship stands at the same place on every shard, so one timing of a ship
  holds for every player. `TransportSchedule.lua` keeps one cycle start per ship (server clock),
  from a ride on Forever, and `TransportTimes.Dock` uses it when no ride or shared timing is saved:
  those ships count down from the first login. A timing of your own, or one shared with you,
  replaces it, and the schedule is never sent on as yours.
- The schedule uses the ships' cycles from `TransportRoutes.lua`. It holds the Horde zeppelins,
  timed on 2026-10-21; a ship is added once it has been ridden on Forever. Whether a server restart
  moves the ships is not known yet: if it does, the schedule is off until the next ride corrects it.
  A cycle 0.1 s off adds about 25 s a day, so a ride a day or more after its timing checks it.
- A schedule row is used for `SCHEDULE_CYCLES` (300) cycles after its timing, about a day, and then
  shows as out of date: past that, a cycle 0.1 s off has drifted by 30 s, the yellow-to-red warning
  window. A row can carry its own measured `period`, used in place of the route's. A ride or shared
  timing has no such limit, because each new one corrects it.
- The world map's dock pins are the town map's Boats & Zeppelins (`TownMap.lua`), so the times show
  there only with both switched on and need no switch of their own. Each pin finds its stops by its
  map and labels (`<map>:<label>`, the key `TransportData.lua` uses); a label with no stop of its own
  (the Southshore boat's second destination) is skipped, so that pin shows its one ship.
- `ns.TransportTimer` and `ns.TransportTimerTip` are how the town map reads the times: it loads
  before the transport files, so it looks them up at draw time. They return nothing while the
  timers are off, which leaves the pin as it was.
- A dock pin's countdown under it is the same countdown its tooltip shows, in the same colors; a
  tower's two zeppelins are left click's then right click's, split by ` / `, and one nobody has
  timed is `-:--`. A pin with no timed ship has no countdown.
- The countdowns and an open dock tooltip are redrawn every `TIME_EVERY` (1 s) by one frame made
  on the map the first time a dock is timed. It is a child of the map, so it runs only while the
  map is open, and it is hidden when the map shows no timed dock.
- Each ride timing (from a ride or a click at a dock) goes to your group and guild on the
  `NaowhShips` prefix as its cycle start and measured cycle, and one heard there is kept the same
  way a ride is (`TransportTimes.Shared`): only when it is newer than yours, never from the future,
  and only with a cycle within `RIDE_BAND` of the ship's. A shared timing is never sent on, so a
  bad one cannot spread past its first hop: it is saved in the same ride row, marked `shared`, which
  the countdown reads but `TransportTimes.Latest` (what is sent and answered) skips, and your own
  next ride of that ship clears the mark.
- Share Timings (`transportShare`) is on by default under the timers, as Share My Score is under the
  Gear Score. Off, nothing is sent or answered, and the `NaowhShips` prefix and its events are not
  registered, so others' timings are not received either: hearing them needs the prefix.
- The message carries the sender's GUID, checked with `ns.SenderIs` (Core/Senders.lua) as Naowh
  Score does. Forever is one world: the ships stand at the same place on every shard, so a timing
  from any shard is good, and the GUID's server number (which can differ between shards) is not
  compared.
- Joining a group, and the first login in a guild, asks for the others' timings. An ask is
  answered after a random wait of up to `ANSWER_SPREAD` (3 s), leaving out each ship someone else
  answered with as fresh a timing in the meantime, and the guild at most once every
  `GUILD_ANSWER_GAP` (30 s), so a big guild does not all answer at once.
- With Share Timings on, `TransportPeers.lua` also keeps the timings ForeverTransport's and
  NauticusClassic's users send, the same way as a shared one (`TransportTimes.Shared`). Both addons
  are common on Forever and send what their users ride, so a ship is often timed before you ride it.
  Both use NauticusClassic's ids for the ships (`nauticus` in `TransportRoutes.lua`). Nothing of ours
  is sent to them; only the asks are.
  - ForeverTransport (`FTrans2`): `A|ship|dock|arrival|seen|quality`, one dock's arrival on the server
    clock. The cycle start is that arrival less the dock's `arrive`, moved to the last one before it
    was seen, so a newer timing still counts as newer.
  - NauticusClassic (`NauticSync`): `KWN4 4 id:since,... hash`, `since` in milliseconds from a cycle
    start, which is ours too (both come from its paths), plus its own lag, and the receiver adds its
    lag (`GetNetStats`), as NauticusClassic does. The hash must match (its StringHash) and each field
    is its base-88 codec (`NautComms.lua`; the notice is in LICENSE.md). The Bravery's
    id is not taken: the original NauticusClassic, still in use on Forever, sends its two-dock
    classic cycle under that id.
  - Asks: ForeverTransport's `Q|5` and NauticusClassic's `KWN4` list of every id but the Bravery's,
    to the guild at login, the party or raid on joining a group, and those nearby (`YELL`) at login
    and on entering a zone with a dock outside an instance, each channel at most once every
    `ASK_GAP` (120 s). ForeverTransport answers with whispers, so whispers are heard too.
  - Like theirs, these carry no proof of who sent them, so a player could send a wrong one; your own
    next ride corrects it.
- The Zone Timer (`transportZone`) lists every stop of your side in the zone you are in, each with
  the same countdown and colors as the world map's tooltip. It is off by default: an always-shown
  timer window was replaced by the minimap pins, so the list on screen is for players who want it.
- Orgrimmar, Thunder Bluff, Darnassus and Undercity have no stop of their own, so they list the
  zone their docks are in (`CITY_ZONES`): Durotar, Mulgore, Teldrassil and Tirisfal Glades.
- A stop the three-stop Southshore boat calls at names every place it sails on to, split by ` / `.
- Its stops are listed on the zone events the pins already use. Its times are redrawn every
  `UPDATE_EVERY` (1 s) by its own OnUpdate, which runs only while it is shown: in a zone with a
  stop, or in Unlock Mode, where a zone without one shows a sample line so it can be placed.
- The redraw only ever widens the card: the digits are not all one width, and resizing it each
  second would twitch it and queue an Unlock Mode size update every time. A zone change or a Look
  change fits it again.
- A profile switch reapplies one frame later (`ns.QueueReapply`), so a redraw that lands in that
  frame with the timers off in the new profile draws nothing.
- It is built the first time the Zone Timer is on, so its mover is there when Unlock Mode opens.
  Its default place, `transportZonePos`, is where the old timer window sat.

### Mail
- Quick Attach puts in one stack at a time, from a scan made at the click: each is checked in its bag slot and on the cursor before it goes in, and the next goes only once the last has landed (MAIL_SEND_INFO_UPDATE).
- Its one `C_Container.PickupContainerItem` runs only from a click at the open mailbox (an Attach menu row, a Send Groups press, or the Send tab for mail marks), which is why the taint scan allows it.
- Mark Items for the Mail (`mailMarker`, off) adds Mail to the Junk Marker's modifier-click cycle: Unmarked, Junk,
  Bank, Mail, Unmarked, skipping whichever of the three is off. Marks are item IDs for this character only, by GUID
  (`mailMarks`), so a bank alt that receives them never attaches them back; they stay until cleared. A soulbound item
  can't be marked. Marking Mail removes junk and bank marks the way Bank does, and marking Junk or Bank removes it.
- A click on the Send tab (a post-hook on `MailFrameTab_OnClick` with a tab and tab 2) runs Quick Attach's queue on the
  marked stacks of any kind, and the Attach menu offers them again as Marked for the mail. Not `SendMailFrame`'s
  OnShow: the mailbox reopens on the last tab before switching to Inbox, and Reply opens the Send tab with no tab.
- Mail by Group reads The Market's item groups (`ns.Market.Groups`) only when it runs, so with The Market off it says to make groups there and sends nothing.
- Its rules (`account.mailGroups`) are kept per realm and faction, as the alts are: a name is a different character on another realm, and the items would go to them.
- A rule is keyed by the group's name, and `Groups.OnChange` does not say which group was renamed, so a renamed group needs its rule set again. While the mailbox is open, that callback redraws the summary.
- A press fills one letter from a scan made at the click, for the first recipient by name, through Quick Attach's chain (`ns.MailAttach`), and `SendMail` goes once the last stack has landed. `SendMail` is not hardware-protected (only blocked from /run), so it can go from that event. One press is one letter, so the player chooses each one.
- C.O.D. and gold are set to 0 before each send, whatever the Send tab's money box holds.
- Stacks are never split, so Keep keeps whole stacks: at least that many of each item, the first stacks in bag order.
- A letter is sent only into empty attachment slots, so nothing the player put there goes with it, and never to the character you are on, whatever a rule set on another character says.

### Junk Marker and Junk List
- Players see Junk Marker and Junk List; the code, setting keys (`scrap*`), saved marks, the `NFSCRAP:1:` share
  string and Baganator's plugin id (`NaowhForeverScrap`) keep the old Scrap name, so saved settings, marks and
  shared lists carry over. `/nf scrap` still opens the list.
- Items are marked by ID, never by name: for the account (`scrapItems`) or for one character by its GUID (`scrapChars`).
- With Save Marks off (the default) a mark lasts only while you hold the item: on `BAG_UPDATE_DELAYED`, a marked ID
  this character has had in its bags this session and no longer has loses its mark. Only IDs seen in the bags this
  session are dropped, so a login before the bags are read, another character's account mark, or a mark added from
  the Junk List for an item you do not carry are all kept.
- The Junk Marker sells `BATCH` (6) items at a time, `STEP_DELAY` (0.25 s) apart, and each sale checks again that you are still at the vendor, out of combat, with the same item in that slot. That is why the taint scan allows its one `C_Container.UseContainerItem`; keep that check right before the call.
- A generation number drops a step left over from an earlier sale, so closing the vendor or entering combat ends a sale cleanly.
- The X on a rule match keeps it (`scrapKeep`), so the rule leaves it alone until you mark it yourself.
- `QUEST_GEAR` is gear a quest takes but the game files as a weapon or armour, not a quest item, so a rule
  would sell it: the Razormane wand, dagger and shield (5092-5094) for Weapons of Choice in the Barrens.
  It is never junk, even with an old mark, and can't be marked.
- Bag buttons, the game's, EllesmereUI's and Baganator's, are hooked once with HookScript, and only out of combat.
- Marking Modifier is Alt or Ctrl. The game's own modified click still runs after the hook, so with Ctrl a click on gear also opens the dressing room (DRESSUP is Ctrl by default); the setting's help says so instead of blocking the game's handler.
- Baganator gets the mark as a corner widget and the marks as a junk plugin, through `Baganator.API`. Neither can be taken back, so both are registered once, the first time the Junk Marker is on, and answer nothing while it is off.
- Baganator pools its item buttons and moves them between slots, so a marking click reads the button's bag and slot when it lands, not at the last paint. Its buttons for other characters' bags have no bag, so they get no click and no mark.
- Baganator's junk plugin takes over its junk detection, so ours counts grey items with a sell price as junk too, as Baganator's own Poor quality does, and adds marked junk on top.
- `MAX_ITEM_ID` caps an imported ID at the largest 32-bit signed number, so a pasted list cannot ask for an impossible item.

### Bank Marker
- Bank Marker starts off. It shares Junk Marker's marking modifier and bag integrations: with both on,
  clicks cycle Unmarked, Junk, Bank, Unmarked. If an item cannot be marked Junk, chat explains why
  before confirming its Bank mark. With either feature alone, clicks toggle that mark. Bank shows
  the shared bag icon and its own tooltip line.
- Bank marks use item IDs, account-wide (`bankItems`) or per character GUID (`bankChars`). Marking Bank
  removes explicit junk marks and keeps automatic junk rules from selecting the item. Clearing Bank
  preserves that keep exception. Marking Junk explicitly removes a saved bank mark even while Bank is off.
- Save Marks starts off. A mark is removed only after every carried copy leaves this character's bags,
  and only for IDs seen this session. Clear Bank Marks clears account marks and this character's marks.
- At the Bank starts at Ask First. The shared side panel lists carried marked items and their counts;
  Deposit approves only those item IDs and at most those quantities. Move Automatically skips the panel.
  Nothing keeps the marks without moving anything. There are no withdrawals or account-bank deposits.
- Opening the bank schedules one offer after `OPEN_DELAY` to let its inventory arrive. A deposit explicitly
  passes `Enum.BankType.Character` to `C_Container.UseContainerItem` and checks `C_Bank.CanUseBank`, combat,
  cursor and the live source immediately before requesting it. No Blizzard bank UI functions are driven.
- Ask First docks beside Ellesmere's visible `EUI_BankFrame`, falling back to Blizzard's bank. The local
  variable inside Ellesmere is named EUI_Bank, but that is not its global frame name.
- Each deposit checks for a compatible empty slot or enough unlocked matching stack space first. A full
  bank stops the session with a chat message before calling the move API. Specialty bag families count
  only for matching items. The result separates source stacks from the individual items they contain.
- Deposits go through `BankMove.lua`, which Bank by Group shares. Only one move is in flight; a deposit that finds a
  Bank by Group run moving waits for it (`Move.Wait`) instead of being lost for the visit. Under Move
  Automatically it waits without a chat line and counts the marked items in your bags again when it runs; an
  Ask First confirmation that waits keeps the counts its panel showed. Inventory and
  lock events advance it after both carried count decreases and character bank count increases.
  `MOVE_TIMEOUT` stops a stalled operation, including a full bank or a rejected item, without removing the
  remaining marks. The timeout is a watchdog, not a polling loop. Bank Marker never splits a stack: a stack
  that grew past the approved count ends the deposit.
- A bank visit starts one session. Inventory changes alone never start another, so withdrawing a saved
  bank item does not immediately put it back. Closing the bank, combat, a mode change or disabling ends it.
- While Bank Marker is enabled, Restock delegates grey selling to a selective pass that skips bank marks;
  Blizzard's bulk junk call cannot express that exclusion. Each sale rechecks merchant, combat and cursor.
  Disabling Bank Marker makes its marks inactive and restores the existing bulk grey selling behavior.
- Bank API arguments follow the generated Container and Bank documentation. The Forever client remains
  the runtime authority; offline tests do not establish absence of taint or successful server transfers.

### Bank by Group
- Bank by Group starts off. At the bank a side panel lists The Market's item groups (`ns.Market.Groups`, read
  only when The Market is loaded) with each group's rule, and Restock Bags, Empty Bags and Restore Bags. With
  The Market off the panel says so and Empty and Restore still work. It follows `Groups.OnChange` once it has
  seen The Market, so a group made or renamed while the panel is open shows at once.
- A rule is Keep N (withdraw up to N of each item in the group) and Store (deposit everything of it past N).
  Rules are QoL's own, not The Market's posting rules: they live in `bankGroupRules` (the account's default,
  by group name) and `bankGroupChars[guid]` (this character's own), because each character's bank holds
  different things. A character's own rule wins. Rule Changes (`bankGroupsScope`) picks where an edit goes;
  an Every Character edit also drops this character's own rule for that group, so the default shows.
- Restock deposits first, then withdraws, so the deposits free the bag space the withdrawals need. What the
  bank does not have is listed in chat after the counts of what moved.
- Empty Bags deposits every bag item but bound items (the Hearthstone among them), ammo
  (`Enum.ItemClass.Projectile`) and profession tools, and adds what moved to `bankEmptied[guid]`. On Forever the
  unbound tools are weapons of the Generic subclass (Mining Pick, Blacksmith Hammer, Skinning Knife, Arclight
  Spanner) or Fishing Poles, read with `GetItemInfoInstant`; enchanting rods are bound. Restore Bags withdraws
  those counts and forgets what came back or is no longer in the bank. What a full bag left behind stays listed
  for the next Restore.
- It moves through `BankMove.lua`, one move at a time, as Bank Marker does: the first move runs from the
  button's click and the rest from `BAG_UPDATE_DELAYED` and `ITEM_LOCK_CHANGED`. When only part of a stack is
  wanted it splits that part (`SplitContainerItem`) straight onto an empty slot or a matching stack with room
  (`PickupContainerItem`) in the same call; if the cursor still holds anything it is put back with
  `ClearCursor` and the run stops, so nothing is left on the cursor or locked. A whole stack goes by
  `UseContainerItem`: with `Enum.BankType.Character` into the bank, with no bank type out of it, as
  Blizzard's own bank buttons do.
- One run moves at a time. A press while Bank Marker or another button's run is moving says so in chat and starts
  when that run ends, planned then, so a Restore pressed during an Empty brings back what the Empty just stored.
  Closing the bank, combat, or a run ending because the bank can no longer be used drops what waits. A start
  the mover refuses says why: combat, an item on the cursor, or a bank that cannot be used.
- Room is checked before each move, and a full bank or full bags stops the run with a chat line. Withdrawals
  count only the backpack and bags up to `NUM_BAG_SLOTS` as room: the reagent bag takes only reagents, and
  what its family reports on Forever is unverified.
- Forever's character bank is `Enum.BagIndex.CharacterBankTab_1` to `_9`; it has no reagent bank or bank bag
  slots. An item the server refuses (one that cannot be banked) stops the run by `MOVE_TIMEOUT`.
- Bank Marker's Ask First panel and this one are both side panels, and showing one hides the other; when Ask
  First closes at the bank, this panel comes back.

### Skyborne Spots
- The game marks neither ley lines nor Elemental Convergences, so the spots come from two places: the list every player starts with (`SkyborneData.lua`, tr0tsky's data under its MIT licence, whose notice stays in that file) and the ones this account finds. Casting the racial on a spot gives its buff, and where it was cast is saved.
- The shipped list is tr0tsky's v0.4.0 data, 76 ley lines and 56 convergences, after Forever added spawn spots in most Eastern Kingdoms and Kalimdor zones. A spot this account found before it shipped is dropped from the found list on the first map draw of a session (`PruneFound`), so it is not pinned twice.
- `SAME_SPOT` is 40 yards: a find this close to a known spot is that spot. `MIN_BUFF` is 60 s: the spot's buff lasts minutes, not a moment.
- The game applies the buff a moment after the cast, so it is looked for `FIRST_LOOK` after and then up to `MAX_TRIES` times, `RETRY_DELAY` apart. `CAST_SLACK` lets a buff that started just before the cast's own time count.
- Auras are secret in combat: the buff is read only while readable, and through pcall all the same. A cast in combat waits for combat to end.
- `MAP_CONTINENT` is the `Enum.UIMapType` of a continent: on it or anything larger the pins are drawn smaller.
- The map calls `CheckMouseButtonPassthrough` on every acquired pin, and its SetPassThroughButtons is protected: from our refresh it is blocked in combat. These pins want their clicks, so the method is left empty, and a redraw asked for in combat waits for combat to end. A resize only changes sizes, so it is safe in combat.
- The world map may load after this file, so switching on waits for Blizzard_WorldMap. The pin mixin is a global so the XML template can name it, made the first time it is switched on.

### Town Map
- The service NPCs (`Shared/Game/Towns.lua`, which the Training Planner and Professions read too) come from Classic Era data: `[uiMapID] = { { x, y, category, name, title, class token (class trainers), factions ("A", "H" or "AH"), NPC ID } }`, x and y in map percent. NPCs Forever added sit last in each map's list. Forever redrew Stormwind, Mulgore, Redridge and the Eastern Plaguelands, so Classic positions there went through world coordinates.
- Every service NPC has its NPC ID, but for the two flight points named after their place: the game names an NPC in your language only once you have met it, so `NaowhForever_Locales/Towns/<code>.lua` (from `Tools/build/town_names.py`) carries each one's name and title by ID, and Find, the town pins, Zone Info and the Training Planner show them through `ns.TownName` and `ns.TownTitle`. The rest of the addon still finds an NPC by its English name. A row with no ID (a mailbox, a spirit healer) goes through `ns.L`.
- `ns.TownCapitals` lists the capitals' maps: the game reports them as zones, so this is the only way to tell.
- The town pins, the Boat and Zeppelin Timers, the Flight Point Reminder, Glimmer's spots and the Waypoint Pin read a map's data through `Places.SameMap`, so Zephras Isle's second map (2665) shows 2521's (Shared/README.md, Why).
- `/naowh townaudit` checks that data against Forever by standing at each NPC: opening their window records where you are next to where the data puts them, in the account store (`townAudit[mapID][name]`).
- The hint lines' light blue (`HINT`) goes through `SoftBlue`: the shade it always was, or the theme's lighter Accent once a theme changes the Accent.
- The map calls `CheckMouseButtonPassthrough` on every acquired pin, and its SetPassThroughButtons is protected: from our refresh it is blocked in combat. Town pins take no clicks, so clicks reach the map anyway; zone exits and docks are separate clickable pins, so the vendor and trainer pins stay click-through. A zeppelin tower's pin has a second destination on right click. Their click opens the map with `C_Map.OpenWorldMap`, out of combat only (it cannot be called in combat), never the map's `SetMapID`: written from addon code, the map's `mapID` stays tainted for the session, and the next map opened in combat blocks the quest pins' SetPassThroughButtons. The click does nothing while `ns.GamepadOwnsPanels()`, as `Places.ShowMap`: `C_Map.OpenWorldMap` from addon code opens the map from tainted code, which the gamepad UI tracks, and gamepad players saw the gamepad action bar's `SetPreferredGamepadInteractTarget` blocked when the map closed.
- Forever has no map links of its own (`GetMapLinksForMap` returns nothing), so the exits come from `ZoneExits.lua`. `EXIT_SHRINK` (0.6) makes an exit arrow 40% smaller than a pin, so it stands no bigger than the others, and `EXIT_LENGTH` is its length in its own widths.
- Vendors & Trainers Only in Cities (`townCapitalsOnly`) keeps vendors, trainers and the bank off questing maps. Flight masters, innkeepers and stable masters (`EVERYWHERE`) are what a traveller looks for in any town, so they show on every map with it on, except stable masters, which only a hunter (`STABLE_CLASS`) sees; so do mailboxes and spirit healers, which are what you look for out in the world.
- `townMinimap` is the minimap's mailboxes and `townMinimapSpirit` its spirit healers: `townMinimap` once held both, so existing profiles keep their mailboxes. `townMinimapNPCs` adds the service NPCs the Show in Town rows pick, with the world map's faction and class rules but not Vendors & Trainers Only in Cities: the minimap only reaches the town you stand in.
- Reagents, Ammunition and Food & Drink were one switch (`townSupplies`) before each had its own: a player who set it keeps it on all three until they set theirs, once (`SplitSupplies`, on `ns.Apply`, so an imported profile carries over too).
- Bowyers, gunsmiths and bow and gun merchants are `ammo` pins in `Towns.lua`, not `repair`, since arrows and shot are what a player looks for there. One who is a town's only repairer for a faction (Mu'uta, Synge, Starn, Brinna Valanaar) stays `repair`: a pin has one category, and a missing repair pin costs more than a missing ammo pin.
- On OpenMap's seamless map the town pins of the zones beside the map underneath show too (Shared/README.md, Why), but its zone exits only the map underneath's: on one seamless map the neighbours' exits only doubled the arrows at every border. A town pin keeps its own map, which its flight-master tooltip asks about.
- Which town pins show is chosen on the map itself, from the Town Pins button (`MapPinsPanel.lua`), and only there: the long list of town pin types is what you pick while looking at the map. Everything else is on QoL's Map & Pins tab and only there: a Map Options card (id `mapOptions`) and a Map Pins card (id `townMap`: Town Pin Size, then each module's pins under its title). No setting is in both places but Town Pin Size. The Map Pins card's search words include every town pin's name, so the options search still leads there. The keys stay in the QoL store, so saved settings carry over. The button shows whenever QoL is on, since the drawer is also where a switch that is off is turned back on.
- With UnrealWorld the Town Pins button stands in the map's left column, not the top right: UnrealWorld puts its Search box in that corner and keeps the left column for other addons' buttons. The column is laid out by `Krowi_WorldMapButtons-1.4` when another addon has loaded it (it is not ours to ship); without it the button hangs under the game's map pin button. On a maximized map the drawer then opens to the button's right, over the map, so it is on the DIALOG strata.
- Map & Pins is the home of every map pin and map option: the town pins, QoL's own Unexplored Areas, Zone Levels, Fishing Levels and Skyborne Spots, Discovery's quests, rares, library books and Sleeping Bag steps, and the Dungeon Journal's entrances. Each of the last adds a section to `ns.Shared.MapPins` (`{ title, order, store, switch, rows, map }`), and `ns.Shared.MapPinSections()` hands them back by `order` (10 to 14 the map options, then the sections with no `order`, which count as 50, in load order, and Skyborne last at 60). A section's `title` is its group; one with no title continues the group above. Sections marked `map` (Unexplored Areas, Zone Levels, Fishing Levels, Quest Area Tint) are the Map Options card's rows, the rest follow Town Pin Size on Map Pins under their titles. Rows of another module's store are `lent`, so a card's Reset and changed count leave them to their module. A module that is not loaded adds nothing, and a section whose `hidden` says so is left off (Skyborne Spots for anyone not Skyborne). Drawer rows dim and lock while their `needs` fails: the town rows while Town Pins is off. A town row with a `class` shows only for that class (Stable Masters, hunters). The drawer has its own Town Pins switch, so the town pins can be turned back on from the map.
- The Town Pins button sits in the map's top right corner, left of the buttons the map keeps there and at their size, so they read as one row. Those are found by where they sit, not by name, so a map with more, fewer or none of them still gets a free spot.
- The drawer is the options window's look: a header strip in the panel color, small accent group titles and ruled rows with the switch on the right. It is the map's child, so it opens, closes and scales with the map, `PANEL_LEVEL` over the map's pins as the Dungeon Journal's drawer.
- The drawer sits against the map window's left side (the Dungeon Journal takes the right), `GAP` -1 putting its border on the map's so the two read as one window; with no room there, the right. It is the map's height, as wide as the quest log beside the map (`PANEL_W` where there is none), and its rows shrink to fit a small map, down to `ROW_MIN_H`; past that they scroll, so the drawer never runs off the map. The scroll bar sits inside the rows' right margin, raised over them so its grip takes the mouse.
- The maximized map letterboxes its picture on a wide screen, so there the drawer goes in the black bar left of the picture, as wide as the bar allows; with no bar `BAR_MIN_W` wide it hangs under the Map Pins button, which stays free to close it. Either way it is no taller than the picture and its rows scroll. The map's Maximize and Minimize place it again.
- On the minimap, the game says when you start and stop moving but not where you are, so the pins are placed every `MINI_INTERVAL` (0.05 s) while you move, or always with a rotating minimap, for turning. The zone's map is kept in world coordinates (its continent, top left corner and the steps for one whole map across and down): `UnitPosition` makes no table each tick, `GetPlayerMapPosition` does.
- Minimap pins follow Town Pin Size too, at `MINI_SCALE` (0.9) of it: Town Pin Size 20 makes them 18, the size of the game's own tracking icons beside them.
- Pins draw the game's own map art, not square spell icons with a border: `MAP_ART` lists each kind's art in order, the redesigned atlases of the minimap's object icon sheet (`Interface/Minimap/ObjectIconsAtlas`) first, then the older `Interface/Minimap/Tracking` and gossip files. A kind whose art the client lacks keeps its square icon. A missing file makes SetTexture return false, so a file is only kept where it loaded.
- Flight masters are the flight map's green spot (`Taxi_Frame_Green`): its yellow one is lost on the Barrens' yellow. Vendors and trade goods are the sheet's bags, which is its `Banker` art, so the bank shares it.
- Spirit healers are the sheet's blue spirit ghost. Where the client lacks it, the Spirit Healer's angel cut round (`ROUND_ART`, `ROUND_MASK`), as the Skyborne pins are, reads better than a tombstone. Pins are pooled across kinds, so the mask goes on and comes off again.
- `TRAVEL_ART` picks a dock's art by the first word of its label. Boats are the flight map's ferry (`FlightMasterFerry`). Forever has no zeppelin map art (no atlas names one), so zeppelin towers are the flight map's globe for travel to another continent, which is what a zeppelin does. An item icon there (`ICON_FOLDER`) is cut round. The cyan ball is left for a client with none of them.
- Checked in game: Forever lacks `Vehicle-AllianceShip` and `Vehicle-HordeShip`, `ShipMissionIcon-*-Map` are badges, not ships, and `Vehicle-Air-Horde` reads as a warship. Wowpedia's small icon numbers ("obj220") are cells of the object icon sheet, not `GetPOITextureCoords` indices; townlong-yak's AtlasInfo.lua names them.
- Pins scale with `ns.Shared.ScalePin`: 1.5 times their size on screen whatever the canvas scale, so they keep one size as the map zooms, in the window and full screen. Town pins take `TOWN_PIN_SCALE` (0.5625) of that, so Town Pin Size 20, the default every map pin shares (`PIN_SIZE_DEFAULT`, in `PIN_SIZE_RANGE`), is the size that reads best beside the other pins: one number sizes every kind of pin alike.
- The drawer ends on Town Pin Size, a copy of the card's slider in smaller text (`FOOT_SIZE`), so the pins can be sized while looking at them.
- `MapOverlays.lua`, `TownMailboxes.lua`, `TownSpiritHealers.lua`, `TownTravel.lua` and `ZoneExits.lua` are generated (`Tools/build/map_overlays.py`, `mailboxes.py`, `spirit_healers.py`, `travel.py`, `zone_exits.py`): change the builder and run it, never the file.

### Find
- No switch and no saved data of its own: it is built the first time it opens, and nothing runs while it is closed. Open, it redraws on entering a zone and when you stop moving, so the distances keep up.
- It searches the town map's data (`ns.TownNPCs`, `ns.TownMailboxes`, `ns.TownSpiritHealers`) by the town map's rules: your faction's, your class's trainers, stable masters for hunters. `TownMap.lua` shares its `CATEGORIES` as `ns.TownCategories` for each service's label and icon, so typing a service finds every one of it.
- A name is the town data's, in English; a service's label is translated.
- Distances are straight lines on your continent, from `UnitPosition` and each map's world corners, worked out once per map as `Parts.MinimapLayer` does. The other continent's come last, with no distance. In an instance there is nowhere to measure from, so nothing typed shows only the hint.
- Quests and rares are Discovery's (`ns.FindQuestsAndRares`, in its `QuestList/Find.lua`), less the quests you have done: the same matches as the Quest List's search box, so the first search loads `NaowhForever_DiscoveryData` as opening the Quest List does. With Discovery off, it offers to turn it on.
- A click is `ns.PlaceWaypoint`, so with Journeys on it is a route there.

### Map Window
- Always on while QoL is: no switch and no Map Scale slider, the grip is the setting. A map you can size and move is how the addon's map works, not an option; `mapSizePercent` and `mapSizePos` keep what the grip and title bar set.
- Only the map frame's scale changes, so its pins, the Town Pins drawer and the quest log scale with it. An anchor's offsets are in the frame's own scale, so they are corrected to keep its top left corner where it was on screen.
- The grip is the options window's own (`UI-ChatIM-SizeGrabber`). Dragged away from the map's top left corner the map grows, towards it it shrinks, by how far the cursor is from that corner in screen pixels, so the distance does not change as the map's own scale does. It snaps to `STEP_PCT` between `MIN_PCT` and `MAX_PCT`; right click puts it back to 100%. A drag the map's hiding cuts short keeps the size it got to.
- The full screen map is drawn at the game's size: its Maximize sets the scale back to 1 and hides the grip, Minimize puts ours back.
- The title bar moves the map: an invisible handle over it, short of `TITLE_BUTTONS` on the right so the map's own buttons still work. It places the map by hand while the cursor moves, never with StartMoving, so the game does not save it as a user-placed frame. The spot (`mapSizePos`, the top left corner in UIParent units) is kept at least `KEEP_ON_SCREEN` on screen.
- The game puts its panels back in place when one opens or closes (`UpdateUIPanelPositions`), so after it does, a saved spot is put back. That hook also notes where the game put the windowed map (`home`), even with a saved spot and after a /reload, so right-click on the title bar, or turning QoL off, puts it back there. Only a TOPLEFT-to-TOPLEFT anchor is noted, the game's left panel slot: Minimize lays the panels out once while the map still has the full screen map's TOP anchor, and keeping that as home put the window at the top of the screen. The game then puts the map in its left slot through the panel manager's own method, which the hook does not see, so every Apply on the shown, windowed map notes it too; our own spot is TOPLEFT to BOTTOMLEFT and is never noted. Opening the map places it before showing it, so the hook takes the map's spot while it is shown or is the panel being placed, never a hidden map's stale one. Addon code never calls `UpdateUIPanelPositions` itself: that would taint the secure `FramePositionDelegate`.
- With QoL off, the hooks return straight away and the map is left where the game, or another map mover, puts it. Turning QoL off puts the scale and the game's spot back once (`applied`). Turned on with the map open, the spot it is in is noted as `home` first.
- Works in combat: Forever's world map has no secure frames (nothing in Blizzard_WorldMap or Blizzard_MapCanvas inherits a secure template, and the game itself resizes it in combat), so a full screen map opened in a fight is drawn at the game's size straight away.
- Stands down while `ns.GamepadOwnsPanels()`: the map is left where the game puts it and the grip and handle are hidden. The gamepad UI focuses the map inside `ShowUIPanel`, after its OnShow, and builds its footer bindings from there; our scale and anchor in that OnShow tainted that path, which tainted Blizzard's binding-group counter (`nextBindingGroupId`) for the rest of the session, so every gamepad binding change was blocked in combat.

### Game Windows
- Off by default (`moveWindows`). Character, Spellbook & Talents (`PlayerSpellsFrame`), Merchant, combined Bags, Mail, Trainer, the quest and gossip dialogs, Friends, Bank, Dressing Room and Macros (`WINDOWS`). The world map and its quest log are the Map Window's, the Professions window the Professions module's and the auction house the Market's, so they are left out.
- A strip of ours over each title bar, short of the close button (`CLOSE_ROOM`; `room` for the spellbook's maximize button) and, on the bags, after the portrait button (`PORTRAIT_ROOM`) so its settings dropdown stays clickable, takes the drag and, with Ctrl held, the mouse wheel. The strip only takes the wheel while Ctrl is down over it (`MODIFIER_STATE_CHANGED` while hovered), so a wheel without Ctrl still reaches the window. The game's frames get no scripts: they are moved with `StartMoving`, sized with `SetScale`, and `SetUserPlaced(false)` keeps the game's layout cache out of it, as the Character Panel's mover does.
- The spot is kept per account (`blizzardWindows`: the top left corner in UIParent units and the scale), as the game puts its panels back on every show and whenever another opens or closes: the spot is put back after `ShowUIPanel`, `HideUIPanel`, `UpdateUIPanelPositions`, and `UpdateContainerFrameAnchors` for the bags, which also set their own scale. Sizing keeps the top left corner where it was.
- A window the game marks protected is left alone, never given a strip, so nothing here moves or sizes a secure frame, in combat or out. Load-on-demand windows (spellbook, trainer, macros) get their strip when their addon loads.
- The character window is the Character Panel's to move while that panel is on, so its strip is hidden then.
- EllesmereUI's Shifter moves and sizes every one of these windows. While it is on (`EllesmereUIDB.shifterEnabled`, as the Map Window checks) this stands down entirely, so the two never fight over a window.
- Stands down while `ns.GamepadOwnsPanels()`, for the reason the Map Window does.
- Turned off, the hooks stay (they cannot be removed) but return at once, the strips hide and moved windows go back to their usual size, except the bags (`ownScale`), whose size the game's container layout sets again next time it runs; each goes back to its usual place the next time the game lays it out. `/nf windows reset` and the card's Reset forget every spot.

### Restock
- `FAMILIES` are the class spells that use a vendor reagent on Forever, from its SpellReagents data (build 1.60.1.69913). Each family lists its ranks from lowest; the highest rank you know sets the reagent, so a rank 2 Prayer of Fortitude asks for Sacred Candles, not Holy Candles.
- `TARGETS` is how many of each reagent to carry unless the player sets their own.
- Forever reports an empty ammo slot as item 0, not nil.
- Equipped thrown weapons are restocked only when their maximum stack size exceeds one;
  permanent single weapons are not ammunition. Uncached item data is requested once and the
  existing GET_ITEM_INFO_RECEIVED path checks again, without guessing a restock target.
- Food and drink are Consumable: Food & Drink (`FOOD_CLASS`, `FOOD_SUBCLASS`). Drink is told apart by its spell: `DRINK_ITEM` (159, Refreshing Spring Water) carries the localized Drink spell, so its data is asked for up front. Forever's teas and smoothies cast Nutritious Drink instead (`NUTRITIOUS_DRINK`, Peace Tea's spell), which counts as drink too.
- Forever files some of its own cooking under Consumable: Other (`OTHER_SUBCLASS`): Prowler Steak, Sunrise Omelette, Darkclaw Bisque and Smoked Redgill among them (Item table, build 1.60.1.70862). An Other item counts only when its spell is the localized Food (`FOOD_SPELL`, 433) or Drink spell, so the rest of Other stays out.
- Items that restore health and mana in one (`ns.IsFoodAndDrink`, the Enriched Manna Biscuit among them) count as food and as drink, by ID: their spell name says at most one of the two.
- The Installer's Naowh profile shipped Food Maximum Required Level at 0 until November 2026. No food or drink passes that, so the reminder said Food 0 left in every rested area. `MigrateFoodLevel` puts a saved 0 back to the default once per profile (`restockFoodLevelMigrated`); a 0 chosen after that stays.
- Away from a rested area (out in the world or in an instance) and out of combat, the reminder lists only what
  matters there (`FieldLines`): the hunter's equipped ammo at its own amount with Also Outside Towns on
  (`restockHunterAmmoAnywhere`, off), and a warlock's Soul Shards (item 6265) at or below Remind Me When Shards
  Fall To with Soul Shard Reminder on (`restockSoulShards`, off). Soul Shards are made in the field, not bought,
  so they remind everywhere. The shard's item data is asked for on Apply while that is on, so its line is named. Ammo and shards are spent in combat, where the alert is hidden;
  `PLAYER_REGEN_ENABLED` checks again. With neither on, nothing shows away from towns, as before.
- Quivers, ammo pouches and soul bags do not count as room: only plain bags (`PLAIN_BAG`) add free slots.
- The bag scan runs after every bag change while resting, so it reads each slot's item ID and, through one reused item location, its count and quality, not `C_Container.GetContainerItemInfo`, which builds a new table per slot: about 66 KB of garbage per scan with 96 full slots. A grey counts as junk by its sell price (`C_Item.GetItemInfo`); only a grey whose item data is not loaded yet reads that table, for `hasNoValue`. With Junk & Full Bags off, greys are not looked at.
- The reminder pulses `FLASH_LOOPS` times when it appears, then stays solid until it is dealt with; refreshed as bags change, only a new appearance pulses.
- It shows on reaching a rested area, and again `SETTLE_DELAY` after a vendor closes if anything is still short: bags settle a moment after the last purchase or sale. Restocked from the bank, mail or a trade, the list follows while it is up.
- A purchase returns what it spent because GetMoney() does not drop until the server answers. A vendor that sells in bundles (arrows by 200) only takes whole bundles, so the amount rounds up to one.
- Your Items is kept per character, in the account store (`restockItems`, keyed by `ns.CharKey`), since what one
  character keeps (a hunter's pet food, a rogue's poison vials) means nothing to the next. Each item is wanted like a
  reagent: it joins the reminder's list and Buy at Vendors tops it up, under the same gold check. An item that is
  also a reagent or the ammo you carry is wanted at the larger of the two amounts. A new item starts at one stack.
- Shift-clicks add an item only while the list window is open: the `HandleModifiedItemClick` hook is installed the
  first time it opens and returns at once while it is closed, so the bags and chat links work as always.
- Auto Repair and Auto Sell Junk work at the vendor whether or not the reminder is on. Reagents are cached at switch-on so the reminder can name ones the client has not seen this session.

### Bulk Buy
- It takes over only when the game opened its own split popup (`StackSplitFrame`) on the clicked button during that same click, so a Shift-click that put a link in chat, a buyback, and an item sold one at a time are left alone, even with a popup still up from an earlier click. It hides that popup and asks with `ns.PromptText` instead.
- The popup is left up while a key is still held in it (`StackSplitFrame.down`): its OnHide replays those key releases through RunBinding, which must not run from addon code.
- Items paid in tokens, items or currency (`hasExtendedCost`, `currencyID`) keep the game's popup and its own confirmation, and so does an item where one purchase already buys all you can afford, carry or the vendor has.
- The most it offers is the least of what fits in bags that take the item (a quiver takes only ammo), what you can afford and the vendor's stock, in whole bundles. It buys in purchases of at most `GetMerchantItemMaxStack`, all sent at once, as Restock and the Professions Shopping List do.
- Off with the Gamepad interface style: the game's popup is part of the controller navigation there.

### Lockpicking Skill
- `LockboxData.lua` comes from Forever's own tables (`Tools/build/lockboxes.py`, wago.tools): an item's ItemSparse
  `LockID` names its Lock, and the Lock's Pick Lock entry (a skill entry, type 2, on lock type 1) the Lockpicking
  it needs. Items the game flags as deprecated (ItemSparse `Flags_0` bit 0x10) and locks above 300, more than a
  level 60 rogue has, are left out: those are test items (Deprecated Test Strongbox, [DNT] Super Strong Lockbox,
  Rogue's Diary at 5000). Change the builder and run it, never the file.
- Your Lockpicking is skill line 633's rank plus its modifier (`C_SkillInfo.GetSkillLineInfoByID`), read when the
  switch goes on and on `SKILL_LINES_CHANGED` while it is on. It returns nothing for a skill the character lacks
  (the game's own callers check for that), so that line is yellow; red is below the lock's skill, green at or
  above it, the colours Zone Info gives Fishing.
- The line is the game's own `ITEM_MIN_SKILL` ("Requires %s (%d)"). The skill's name is the one your own skill
  line gives, else `C_TradeSkillUI.GetTradeSkillDisplayName`'s, else the catalog's "Lockpicking": Lockpicking is
  a class skill line, not a profession, and that call may give it an empty name. It is read with the skill,
  never per tooltip.
- The tooltip post-call is added the first time the switch is on and returns at once while it is off: a post-call
  cannot be taken back.
- A lockbox already picked keeps its item ID, so it still shows the line.
- Not yet checked in the client: that Forever still ranks Lockpicking as a skill rogues raise by picking locks,
  not by level.

### Quest Item Info
- No table in the game or the addon says which quest an item is for, so the links are learned while the quest is in
  your log: its item objectives (an objective's text holds the item's name), its usable item
  (`GetQuestLogSpecialItemInfo`), the quest an item starts (`C_Container.GetContainerItemQuestInfo`), and the
  items that land in your bags within a few seconds of `QUEST_ACCEPTED` (the items a quest hands you). They are
  kept account-wide in `questItemLinks`, so an item left in your bags after the hand-in still names its quest.
- Each linked quest is a line: in your log, handed in, or not in your log. Once every linked quest is handed in,
  a green line says so.
- An item with no learned quest gets no line at all. The game abandons a quest whose given item is destroyed, so
  a "not needed" guess for an unknown quest item is never shown.
- The tooltip post-call is added the first time the switch is on and returns at once while it is off: a post-call
  cannot be taken back.
- `QUEST_LOG_UPDATE` fires on every bit of objective progress, so it is heard only for the log's first fill and
  the one after an accept; bag changes and accepts cover the rest. A pass reads bags and the log by ID
  (`GetContainerItemID`, `GetQuestIDForLogIndex`, `GetQuestObjectiveInfo`), never a table per slot or entry, and
  asks whether an item starts a quest once per item a session.

### Leftover Quest Items
- It reads the links Quest Item Info learned (`ns.QuestItems.Store`), so it needs that switch on, and works only
  when the Find button opens it: nothing is registered until then, and its bag listener goes with the window.
- An item is listed only when all of these hold: it is a Quest-class item (`Enum.ItemClass.Questitem`) that binds as
  a quest item (`Enum.ItemBind.Quest`, read from `C_Item.GetItemInfo`); it has at least one learned quest; every
  learned quest, and the quest it starts, is flagged completed and not in your log; the bag slot does not start a
  quest that is not done; and, when the Quest List's quest data is there (`ns.CompletoQuestData.Items`), no quest
  that data says needs the item is undone. Anything else stays off the list: deleting an item a quest gave you
  can abandon that quest, so an unsure item is never offered.
- A quest that is only gone from your log (abandoned, not handed in) does not count as done: you may take it again.
- The quest-bound check keeps out items that bind when picked up and still matter after their quest, such as
  attunement keys and amulets, and trade goods a quest asked for. An item whose data is not loaded is left out.
- Reading the quest data loads the Discovery Data addon the first time, as the Quest List does.
- Delete takes a second click on the same row within `CONFIRM_WINDOW` seconds, one stack a click; the first prints
  what it will delete. A warning, not a popup: `DeleteCursorItem` runs only straight from a click on Forever and is
  blocked from a confirmation button (see Bag Space). At the second click the slot and its quests are read again;
  if the item moved or a quest it is for is no longer handed in, nothing is picked up and the list is rebuilt. If
  the delete does not take, the item stays on the cursor with a message to drop it outside the bags, where the
  game asks as usual.

### Quest Reward Sell Price
- Forever's quest reward tooltips (`C_TooltipInfo.GetQuestLogItem` in the quest log, `GetQuestItem` at the quest
  giver) come without the Sell Price line a bag item's tooltip has. The line is added from `C_Item.GetItemInfo`'s
  sell price times the reward's count, through the game's own `GameTooltip_OnTooltipAddMoney`, so it reads like
  the bag tooltip's.
- It is left out when the tooltip already has a Sell Price line, so a server fix never shows it twice, and on
  items with no sell price.
- The tooltip post-call is added the first time the switch is on and returns at once while it is off: a post-call
  cannot be taken back.

### Gear Reminders
- Worn Gear Reminder and Fishing Pole Reminder were part of AuraBuffs' Buffs & Consumables row until they
  moved here, with their own icons and mover, so they work with AuraBuffs off. The setting keys are the same
  (`wornReminders`, `fishingPoleReminder`, `fishingPoleWhere`): a profile's values in the `auraBuffs` table move
  to the QoL store on `Apply` (which also runs on a profile switch or import) and leave `auraBuffs`. A value
  already in the QoL store is never replaced, and a false moves as false.
- Cloak of Hermitic Bliss (273084, a Kresh drop, new in Forever) slows you 25% and speeds swimming 33%, so it
  gets worn for Wailing Caverns' water and forgotten. Wailing Caverns is instance ID 43 (`GetInstanceInfo`'s
  eighth value). Item and effects from Wowhead's Forever tooltip, 2026-10-14; not yet checked in the client.
- A fishing pole in the main hand reminds anywhere by default (Robin asked for it), or only in dungeons and
  raids (`fishingPoleWhere`). It is matched by its weapon subclass, `Enum.ItemWeaponSubclass.Fishingpole`, not
  by item ID or name, so every pole counts in every locale; `GetItemInfoInstant` needs no cached item.
- An icon stays up while you fish, so Ctrl-click hides it for that item (`dismissed`, per slot, not saved): a
  different item there, or `PLAYER_EQUIPMENT_CHANGED` taking it off, shows it again. The icons are plain
  frames, not secure buttons, so they also update in combat.
- It reads on `PLAYER_EQUIPMENT_CHANGED`, `ZONE_CHANGED_NEW_AREA` and `PLAYER_ENTERING_WORLD`, registered only
  while a switch is on. Unlock Mode shows a sample of each reminder that is on (the cloak, and a Fishing Pole,
  6256).
- Missing Weapon Reminder (`missingWeaponReminder`, off) shows the empty slot's own art
  (`C_PaperDollInfo.GetInventorySlotInfo`) while the main hand is empty, and for a hunter the ranged slot too.
  An empty slot counts whether it reads nil or 0, since Forever reports an empty ammo slot as 0. Equipment
  reads are not secret, so it follows `PLAYER_EQUIPMENT_CHANGED` in combat too.
- Argent Dawn Commission (12846, Robin asked for it) gathers Scourgestones only in Western and Eastern
  Plaguelands (maps 1422, 1423, from `C_Map.GetBestMapForUnit`) and Scholomance and Stratholme (instances 289,
  329). There it shows while the trinket is in your bags, elsewhere while you wear it. Its switch also adds
  `BAG_UPDATE_DELAYED`, so buying or looting one there shows it.
- Clicking it swaps the trinket, out of combat only (`InCombatLockdown`), with `C_Item.EquipItemByName`. It goes
  into an empty trinket slot, else the second one (14). Taking it off puts back the trinket last seen in that
  slot: every update stores each trinket slot's item, unless it is the Commission, in
  `account.commissionReturn[guid]`, so it survives a logout in the Plaguelands. Without one in your bags the
  click does nothing.
- Ctrl-click hides the bags icon until you leave the Plaguelands (`skipped`), and the worn icon like the others.

### Waypoint Pin
- Quest Objectives and Downward Arrows are independent switches, initially off. Objectives come from the tracked quest or guide context and refresh on quest-log changes, which do not bring back a pin that went inside the quest's area. The three chevrons use the existing shared arrow art and disappear in off-screen and arrival modes.
- Follow RestedXP is initially off and uses the shared guide waypoint feed. Guide destinations skip our manual-pin auto-clear; if native navigation ends at arrival, the pin waits for the next guide destination. RestedXP's own arrow stays shown throughout. A manual pin temporarily takes priority until the next guide destination.
- Follow Polestar is initially off and uses the same feed, from Polestar's public `Polestar.Nav.API` (Core/Integrations/Polestar/README.md). Polestar's Next Stop, on with it, pins the end of the leg Polestar's arrow is on (the flight master, then the landing) rather than the end of the trip.
- Follow Zygor starts off and pins the destination shown by Zygor Forever's arrow, including its current travel stop.
  Hide the arrow or clear its target to clear the guide pin. A manual pin takes priority until the next Zygor destination.
- One guide feeds the pin at a time. Follow Polestar, Follow RestedXP and Follow Zygor grey out when another loaded guide
  is following, or when their own guide is unavailable. An enabled switch can always be turned off. Turning one on
  turns the others off, including guides that are currently unloaded.
- The Navigator Bar's clear button lets go of a guide's destination through `ns.DismissGuideWaypoint`, so the feed that placed it can tell its guide (Polestar hides that goal until it moves on); any other waypoint clears as before.
- On a route's stop with another after it (`ns.WaypointRouteCanSkip`), the Navigator Bar shows a skip button beside the clear, which places the next stop (`ns.WaypointRouteSkip`). It is read when the target changes, so it goes on the last stop, except on a route that goes round (Farm's loop), where the next is its first.
- The card's rows are in two groups, Guides and Display, so the two-column layout pairs Polestar's Next Stop with Follow Polestar.
- It follows the game's navigation frame (`C_Navigation`), so quests, your corpse and map pins get it as well as `ns.PlaceWaypoint`'s spots, which it names. A user waypoint counts as ours when it lies within `SAME_SPOT` (map percent) of `ns.placedWaypoint`.
- A map pin's or corpse's navigation point is the spot on the ground: the ring at the line's foot goes there and the pin stands above it. A quest giver's is over their head, where the pin goes as it is, with no line down.
- The game clears a map pin on arrival, but it keeps tracking a quest, and Forever reports a quest reached only right on its point. So for a tracked quest the pin and cue go within `QUEST_NEAR` (40 yards) of its point, the quest's area or the quest giver, and come back past `QUEST_LEAVE` (55), so walking about the area does not make them flicker. The game has no call that says you are inside a quest's area (Forever's QuestLog and Navigation docs: only map points, `IsOnMap` and a display state), so the distance stands in for it. Other targets use Arrival Distance (`waypointArrive`, 5 yards by default) and come back `LEAVE_MARGIN` (2) yards past it. The navigator stays.
- The walking time comes from how fast the distance shrinks, sampled every `SAMPLE_EVERY` second and smoothed by `SMOOTH`. Your speed reads secret at times (on a mount too), and the last readable one was often the run on foot, so a mounted time came out about double. A sample under `MIN_CLOSING` (stopped, turned away) or over `MAX_CLOSING` (the spot moved) drops the pace, and so does a new target; without one, the time uses your last readable speed, or `RUN_SPEED` (7 yards a second) standing still. A time of a `DAY` or more shows nothing: one frame on 1.2.9 read about 7e22 seconds, from the distance or the speed, and `%d` raises on a number that size.
- The card and navigator are repainted only when the mode, side, whole yards or whole seconds change; the place and arrows move every frame, and nothing is built per frame.
- The pin stands on its spot only inside an oval around the middle of the screen, `EDGE_RING` (0.3) of its width and height out from the centre. Past it, on screen or off, it rides the oval with its arrow: the minimap, quest tracker, buffs and bars sit at the edges and corners, and a pin and card clamped there landed on top of them. One boundary for both cases means no jump when the game starts clamping the spot, which it does right at the screen's edge. With Edge Arrow Off Screen off, a spot on screen keeps its pin wherever it is. Once past the oval it holds there until the spot is back inside `EDGE_BACK` (0.9) of it, so a spot sitting on the line does not flicker between the two looks. Within `EDGE_NEAR` (40 yards) a spot on screen keeps its pin, beam and fade wherever it is: walking up to it, it is often low on screen.
- The pin sits on BACKGROUND strata, as the game's own marker does, so where it does reach the minimap or a bar it goes under it. On LOW it shared the minimap's strata, and the card's border, a frame one level above the card, drew over the map while the card went under it.
- Behind you is the game's clamped spot within `BEHIND` of straight down, not the oval's: a spot low on screen past the oval is in front of you.
- `BEHIND` is the angle either side of straight down that counts as behind you. `FAR` is the distance at which the pin is smallest (`FAR_SCALE`), and `FADE_FLOOR` its alpha at your feet with Fade Up Close on.
- The game places a waypoint you click on the map without tracking it (its map code calls `SetSuperTrackedUserWaypoint(false)` right after `SetUserWaypoint`), and the pin only follows what is tracked, so on `USER_WAYPOINT_UPDATED` it tracks the new waypoint itself: one frame later with the map closed (the game's own untracking has run by then), or one frame after the map closes (`trackOnMapClose`), since setting one with the map open taints it. Not inside the map's OnHide: in the Gamepad interface style the controller's Back closes the map from secure code, which then removes the map's gamepad bindings, so tracking from Naowh's hook there got that secure code blocked (`SetPreferredGamepadInteractTarget`, then again at the next radial). Already tracked, it leaves it.
- A waypoint you set has no held arrival: reaching it plays the sound and the pin, cue and bar go at once. A quest, the corpse and a route's stop hold the arrival where the pin last stood for `ARRIVED_HOLD` (a route's names the next stop). The game clears a waypoint you set as you reach it, its navigation frame going too, before or after NAVIGATION_DESTINATION_REACHED; that event's `isWaypoint` is a stop on the way (a zone's exit), not the spot itself. A waypoint you set does not wait for it: on the waypoint's map or one inside it (a waypoint placed on a continent still counts in its zones; the game routes a waypoint on another map through stops on the way, such as a zone's exit, which are not the spot), within Arrival Distance of its spot once the pin has seen you more than `LEAVE_MARGIN` past it, or within `REACHED` (5 yards) once it has seen you more than `LEAVE_MARGIN` past that, since the waypoint was attached or placed (a new waypoint can report no distance at first, and one placed under you has nothing to reach; other tracking changes on the way do not reset it), the pin shows the arrival and clears the waypoint itself, so it goes even when the game sends no arrival, or sends it as a stop. The game's event, when it does come first, clears it before the pin does. It does this once per waypoint (`selfCleared`: with the world map open the clear is held, and the pin must not arrive again every hold), and never on a route's stop, which it tells the route about instead (`ns.WaypointRouteReached`): clearing it would end the route. The `REACHED` fallback keeps a waypoint placed inside a long Arrival Distance from clearing at once.
- Nothing tracked means cleared or reached. A clear can leave the navigation frame up with no NAVIGATION_FRAME_DESTROYED, which used to leave the navigator showing.
- The game's own marker keeps setting its frame's alpha, so Hide the Game's Marker fades its parts (`GAME_PARTS`) instead.
- With no waypoint, Unlock Mode still shows the navigator on a sample, to place it by.
- Pin Style (Forever skin only, Classic by default) draws the game's own waypoint art by atlas name
  (`GAME.ART`, `GAME.ARROW`): the map's waypoint pin for Diamond, the tracked quest blob for Dot,
  and `Navigation-Tracked-Arrow` for every arrow. None has a `-c60` twin, so plain `SetAtlas`
  works, and they stay out of `FOREVER_ART_FILES`, which is pinned to one build. The game has no
  hex marker, so Hex is drawn like Forever's frames instead: a dark rim, a bronze bevel lit from
  above, a near-black body and a gold gem (the body turns gold on arrival). The art keeps its own
  proportions and is never tinted (a vertex color would muddy its gold). The game's arrow points
  up and our chevron right, so it turns a quarter less (`GAME.QUARTER`). Each piece is its own
  texture, made the first time Forever is used, so Classic builds none of it and switching back
  leaves no atlas on a drawn texture. A client without the arrow atlas keeps the drawn pin.

### Player History
- `ns.PlayerHistory.Of(guid)` is nil or `{ name, classFile, firstSeen, lastSeen, groups, dungeons, raids, sessions = { { at, seconds, kind, place, instance } }, chats = { { at, mine, channel, text } } }`, lists newest first; `Note(guid)` is nil or `{ text, tag, at, name }`; also `On()`, `Forget(guid)`, `SetNote(guid, text, tag, name)` and `TAGS`. What they return is the saved data itself: read it, never change it. The Naowh Inspect panel reads it.
- Everything is keyed by GUID, in the account's saved data: first names are not unique on Forever.
- Group members, names, chat lines and instance info can be secret; each is checked with `issecretvalue` before it is read, and a secret one is skipped.
- A save written by a newer version (`VERSION`) is left frozen, never rewritten.
- A group shorter than `MIN_SESSION` (60 s) is not kept. A reload or relog within `RESUME` (5 min) carries the open groups on, from what was saved at logout.
- Text is capped at a UTF-8 character boundary, so a cut never leaves half a letter.

### Mouse Ring
- The sweep is two half rings, each masked by a half disc that rotates. `RING_TEXEL` and `TRAIL_TEXEL` inset each texture by half a texel so its edge never bleeds.
- The player's own casts are never secret; the global cooldown is read only while the client hands it over readable.
- On Forever the global cooldown starts with UNIT_SPELLCAST_SENT, and UNIT_SPELLCAST_START follows a round trip later. A hard cast's own global cooldown still runs, unseen, to time the ready ring, so the cast sweep is the only one showing.
- A pushback moves the end of a cast already showing; only a new cast waits for Sweep Delay again.
- The idle fade applies to the whole ring and trail, on top of its opacity.
- Out of melee range uses the crosshair's melee ability (`ns.MeleeRangeSpell`), checked every `MELEE_TICK` while a hostile target is up; a secret answer is skipped.
- The settings preview is drawn by the same `Look` functions as the ring itself.

### Loot Feed
- Forever never loads Blizzard_Deprecated*, so item and coin calls go through C_Item and C_CurrencyInfo.
- With a theme, the dark style's fill follows Background, the light style's fill and edge follow Panels and Borders & Lines at the same opacity, and the glow follows Accent; `ns.ThemeTint` returns the shipped literals while the theme leaves that color alone.
- The loot patterns are built once from the game's own LOOT_ITEM_* strings; the Pushed ones cover quest rewards and anything handed straight to the bags.
- TradeSkillMaster is optional, and its price call errors on a source it cannot resolve: that is the one reason it runs under pcall.
- CHAT_MSG_LOOT can arrive before the item is in the bags, which showed the count from before the loot, so item lines read their count again once the bags settle.
- Coin loot adds to the coin line still on screen and holds it another display time, rather than stacking a line per corpse; its fade-in is skipped so the update does not blink.
- Looting an item that already has a line on screen adds to that line's count and value and holds it another display time, the same as coins. Items match by link, so two variants of one item stay apart.
- CHAT_MSG_MONEY carries your own looted coins and a group share, and only those, so vendor sales and mail never reach the feed.
- A quest turn-in also sends its experience as a combat XP message with no source named. The quest line already shows it, so that one is skipped while quest lines are on. A kill's message names the kill, and its first number is the total gained, rested bonus included.
- Chat payloads can be secret; nothing in one is worth recovering, so a secret one is dropped.
- Count Bank Items adds the bank Alts.lua saved (`ns.BankCount`) to the bags: on Forever, `C_Item.GetItemCount`'s bank flag left the bank out (reported in game). The bank is saved when it opens, so a character's bank counts from its first visit to the bank.
- Hide Blizzard Loot Window takes every slot on LOOT_READY, one every `LOOT_STEP` (0.05 s). The window still opens and closes as normal, as hiding it would close the loot: it is shrunk to `SHRUNK` scale instead. Its open and close animations both drive alpha, so alpha cannot hide it, and it is clamped to the screen, so it cannot be moved off it. The taint scan allows its two `LootFrame:SetScale` calls.
- The window stays full size whenever something would be left for the player: a group roll, a locked item, a Bind on Pickup item with Leave Bind on Pickup Items on, or bags too full. An item that tops up a stack already in the bags needs no free slot, so full bags alone do not bring the window back. Still open `LOOT_GRACE` (1 s) after the last slot, something could not be taken, so the window comes back. Only a full-bags error during a loot matters, so errors are listened to only while one is open.
- Leave Bind on Pickup Items reads the bind type from `C_Item.GetItemInfo`, which is nil for an item the client has not cached yet. That item is left too, so a Bind on Pickup item is never taken by mistake.
- The window gets its size back after its close animation finishes, so it never flashes on the way out.
- A Spacing of -1 lets neighbouring lines share one border.
- Quest Item Border uses the bag slot's `C_Container.GetContainerItemQuestInfo`, as the bags do: a quest it starts and you have not taken gets the !, any other quest item the border. The item may not be in the bags yet when its loot line arrives, so lines read it again once the bags settle; an item not found in the bags is marked from its Quest item class alone. The quest mark takes the quality border's place, as in the bags.
- The gold per hour session is saved per character at logout while Gold per Hour or its box is on (`lootFeedSessions` in the account settings, by `ns.CharKey`), which also fires on a reload. A reload always picks it back up, its clock counting the reload, since `GetTime` carries on. After a real logout it comes back only with Keep Session After Logout, with its clock stopped until the next loot, so the time logged out is not counted.
- Start and stop (Shift+Right-click on the box, or the Loot Session window's button) start the clock at once, rather than at the next loot, so a manual start times the farm from the click. With Start Manually on, a new or reset session counts nothing until started, and one brought back after a logout comes back stopped.
- A price you set, or an ignored item, is kept per item ID across the account. Setting either one revalues that item in the current session at once; past sessions in the farm history keep the value they had. An ignored item still shows in the feed, without a value. Dropping an item on the Prices tab opens the same menu as right-clicking one on the Session tab, so an item can be priced before it drops.
- Report sends one chat line, kept within the 255-character limit: the session's totals, then as many of the most valuable items as fit. Reset Instances calls the game's reset; the game itself refuses when someone is inside or you are not the leader, and Instance Tracker announces the reset as it does any other.
- The Loot Session window lists items by item ID, as every shared item row does, so two random-suffix versions of one item show under the same name, each with its own count and worth.
- Quest Border Color desaturates the mark before tinting it, so any color comes out true rather than mixed with the gold. Brightness over 100% shows an additive (ADD blend) copy of the mark at the extra alpha.

### Loot Rolls
- Everything comes from the game's loot history (`LOOT_HISTORY_UPDATE_DROP`, `C_LootHistory.GetSortedInfoForDrop`): it already sorts the rolls (Need, then Greed, then Pass, then those still choosing) and names the leader and the winner. The combat log is closed on Forever and chat roll lines are worded per language, so neither is read.
- It is its own window, not a part of the game's roll frames: those close the moment you click Need, Greed or Pass, before anyone else has rolled.
- Under Master Loot the master looter hands items out and no one rolls on them, so their drops in the history never settle and kept the window up. A drop is left out under Master Loot until someone in it picks Need, Greed or Pass (`Rolled`); Blizzard's own loot history likewise skips its roll tip under Master Loot.
- A drop stays `KEEP_SETTLED` (60 s) after it is won or everyone passed, and at most `KEEP_OPEN` (5 min) while it never settles (you left the group). Past `MAX_DROPS` (8) the oldest settled drops go first; one still being rolled on stays until it settles or times out, so it never drops out and comes back.
- The drop's IDs, its link and every player's name and class are checked with `issecretvalue` first, as the Dungeon Journal reads the same history; a drop or a player the game keeps secret is left out.
- Close hides the drops on screen for good, even while they are still rolled on; the next new drop brings the window back.
- Each shown drop sets a timer for `KEEP_OPEN` when it first shows and another for `KEEP_SETTLED` when it settles; a timer that finds nothing old enough does nothing.

### Roll Bars
- It restyles Blizzard's own GroupLootFrame1-4 in place (hooks on `GroupLootFrame_SetupItemDisplay` and `GroupLootContainer_Update`) rather than drawing its own, so the roll buttons stay Blizzard's. `GroupLootContainer` is a managed bottom frame and is never moved: the frames are anchored to Roll Bars' own anchor instead, which sits on the container until the player moves it. Blizzard places the container only once it first shows a roll, so until then the anchor uses `DEFAULT_Y`.
- Everything Roll Bars changes on a frame is put back when it is turned off: the regions it moves are snapshotted the first time it styles a frame.
- The roll counts and who rolled come from the loot history (`LOOT_HISTORY_UPDATE_DROP`, `C_LootHistory.GetSortedInfoForDrop`), matched to a popup by its link the first time it shows, as picks made before it showed are already in the history. Every ID, link and name is checked with `issecretvalue` first.
- The hover lists a button's picks by roll, highest first, with main-spec Need above off-spec Need as the game ranks them; the history's `isWinner` gets Blizzard's own loot history checkmark (`lootroll-icon-checkmark`). A pick the history has no roll for yet keeps its blank or "off spec".
- Blizzard hides its popup as soon as you pick, or when the roll ends. With Show Winner on, a copy of it stays in the stack until the history names a winner, then shows "Won by" for Winner Time. A popup hidden only because the whole UI was (Alt+Z, a cinematic) is still shown, so it is left alone.
- Under Master Loot the leader hands the item out and the history never names a winner, so a copy waited out the roll's whole timer (up to 3 minutes). The game's "receives loot" line for the copy's item (`CHAT_MSG_LOOT`, read with the game's own `LOOT_ITEM` / `LOOT_ITEM_SELF` strings so it works in every language, the item matched by its ID) now finishes it with "Given to" that player, or the history's "Won by" if it has a winner by then; a winner the history names later still replaces "Given to". Korean's line has a grammar code in it and is not matched, so there a copy you picked waits out the roll's timer. The game cancelling the copy's roll (`CANCEL_LOOT_ROLL`) cuts its wait to `GRACE`, but only for a roll you never picked: picking closes the popup with that same cancel, so the cut would end every result row 5 s after your pick. A post-hook on `RollOnLoot` records your picks.
- Under someone else's Master Loot (`C_PartyInfo.GetLootMethod()`, you not the looter by party or raid index) no copy is kept after you pick: only the master looter sees the rolls, so the copy only waited with nothing to show (Robin, 12-03). The master looter keeps the copy, finished by the loot line above.
- A copy still waiting for its winner is dropped when the player leaves the group (`GROUP_LEFT`, checked a frame later with `IsInGroup`): hearthing or leaving before the roll ends means the history never names one, and the copy stayed up until a reload. Its wait is also capped at `MAX_WAIT` seconds, so a bad timer value can never keep a copy up for good. Blizzard's own popup is left to Blizzard.
- Forever has no global `GetDetailedItemLevelInfo`, only `C_Item.GetDetailedItemLevelInfo`.
- On the bar, Item Name is a copy of the name on the bar's own layer, as the bar covers Blizzard's.
- The BiS Flash plays once per roll (its `rollID`). Samples have none, so the preview and Test Rolls flash again on every repaint.
- EllesmereUI's Blizzard Skin restyles the same popups a frame later, and the two looks mix. Its switch (Blizzard Skin > Loot Roll Popups) is the saved key `EllesmereUIDB.reskinLootRoll`, read when it loads, false being off. Turn Off EllesmereUI's Popup Skin writes false and keeps the value it had in `lootRollBarsEuiWas` to put back; either change needs a reload.

### XP Bar
- Its colors: Naowh's blue for the fill, his logo's gold for quest XP, a darker blue for rested. A color the player picked wins; an unset one follows the theme, and the shipped one while the theme leaves the accent alone. `FILL_DARK` is how dark the fill's left end is against its color, `RESTED_DARK` how dark rested is against a theme's changed accent. A theme turns quest XP to its lighter accent, which reads apart from the fill, and the black border to its line color. Incomplete quests, unpicked, are the completed quests color faded over the background (`OPEN_ALPHA`), as its swatch shows it.
- `MIN_WIDTH` (400): narrower, the texts around the bar no longer fit even at their smallest size. The Width slider starts there, and a width saved before it did is raised to it.
- XP is counted only while the bar is on, so the session clock starts with it. The session is kept per character in the account store, so a /reload carries it on unless Reset Session on Reload is ticked; a fresh login always starts a new one.
- `UnitXPMax` reports 0 for a moment after login or a reload, before the character's data has loaded, so the maximum is never taken below 1.
- The quest XP scan runs after every QUEST_LOG_UPDATE, which fires on most kills and loots while questing, so it reads each quest by ID (`C_QuestLog.GetQuestIDForLogIndex`, nothing for headers), not `C_QuestLog.GetInfo`, which builds a new table per log entry: about 33 KB of garbage per scan with a 25-entry log. `GetInfo` is read once per quest only for `isHidden`, which never changes for a quest, and kept in `hiddenQuests`.
- `SLOTS` is in reading order, which is also the order that keeps a text shown twice: the first keeps it. Each text shows in one spot at most, inside the bar and around it alike, the level's three forms counting as one; picking one for a spot clears whichever spot had it.
- `OLD_TEXTS` are the switches the spots replaced, with their old defaults (Played and Leveling on, Session and Completed off). A profile that changed them gets the same texts in the spots, once; with both Completed Quests and Rested on there is one spot left, so Rested is dropped.
- Blizzard's experience bar is faded with SetAlpha, never hidden or unregistered: Edit Mode stacks the bottom action bars on these containers, and a Show/Hide from addon code taints that layout, so the next re-layout in combat (the pet or stance bar changing) is blocked. Retail-engine clients keep XP in the status tracking containers, older ones in MainMenuExpBar. Each container fades only while it shows a bar that is replaced (`ns.HideBlizzardBar`): the XP Bar replaces experience, the Reputation Bar reputation, and at max level the experience container carries the watched reputation.
- The container swaps bars without hiding when XP comes back on at max level (the ApplyPendingBarToShow hook), and its own fade-in animation runs after those hooks and ends at full alpha, which is how the bar came back after a /reload. Animations do not go through SetAlpha, so an OnUpdate hook catches it, only while it is shown and only once its alpha has crept back up.
- The texts are measured and placed only when one of them, or the bar, changed. `TEXT_GAP` sits between two texts in a row and `SLOT_FONT_MIN` is the smallest they shrink to before they cut off; a text is measured with a pixel spare so rounding never cuts it. Side texts start at the bar's ends; the middle one is centred while it has room and slides away from a long side text when not; when a row does not fit even at its smallest, it is split evenly and long texts cut off. The rows above and below shrink only as far as their own texts need; the texts beside the bar keep the full size. The texts inside follow the bar's height (`INSIDE_SHARE`).
- Rested runs from the end of your XP, like Blizzard's, the full height of the bar and over the incomplete quests, so a bar full of quest XP cannot push it off the end; at least `RESTED_MIN_W` (3 px), so a sliver of rest still reads.
- Hunter Pet XP and the Pet XP text read `GetPetExperience` only while `HasPetUI` says the pet is a hunter's: other pets have no experience. A pet at max level (`GetMaxLevelForPlayerExpansion`) has nothing left to earn, so the line and the text go; so does a pet that reports nothing to go. The text shows at max level too, since a max-level hunter levelling a new pet is the case it is for. The line is `Pet.LINE` (3 px) along the bottom of the bar over a strip of the background color, so it reads apart from the fill. UNIT_PET_EXPERIENCE and UNIT_PET are registered only while the line or the text is in use, and the bar's one-second clock catches anything they miss. Its numbers and functions share the `Pet` table because XPBar.lua is at Lua 5.1's 200-local cap.
- In a battleground or an arena (`PVP_INSTANCES`, from IsInInstance) the bar hides, like Blizzard's stays faded: the instance type only changes behind a loading screen, so it is read on PLAYER_ENTERING_WORLD and when the bar turns on, never per update. The HUD Editor still shows it there, to place it.
- The bar takes clicks only while Ctrl is down, for its reset click; otherwise a click or a camera drag that starts over it goes through to the world. It follows the mouse without taking clicks (SetMouseMotionEnabled) while Show Texts On Mouseover or Hover Breakdown is on; its hover area then reaches the texts around it (SetHitRectInsets), so moving onto a text keeps them up.
- Replace XP Bar at Max Level (on the Reputation Bar's card) is a level test, not a profile switch, so one profile serves a leveling character and a max-level one: below max level the Reputation Bar hides, at max level it sits at `xpBarPos`, and while it shows there the XP Bar hides, whatever Show at Max Level says (`ns.RepBarAtMaxLevel`). With no faction watched, or hidden in combat, it leaves the spot to the XP Bar; it hides in a battleground or arena as the XP Bar does. It calls `ns.XPBarRefresh` whenever it shows or hides, so the two never wait on the XP Bar's one-second clock to swap. The Reputation Bar reads the new level from PLAYER_LEVEL_UP's payload rather than `UnitLevel` inside that event (unverified in game whether `UnitLevel` has caught up by then). In the HUD Editor it hides and leaves the spot to the XP Bar's mover.
- Leveling Pace is Time to Level and XP/h in one text. Time to Level, XP/h and Leveling Pace stay blank until XP comes in this session, never `--` or `0`.
- The effects (`XPBarFX.lua`, its own file because XPBar.lua sits near the 200-local cap) each have a switch: Shine and Notches are on, as the bar's look; Rested Stripes, Quest XP Pulse, Ready to Level, Level-Up Flash and Hover Breakdown start off. They use the game's own animations (AnimationGroup), so nothing runs per frame: the quest pulse plays once per hand-in, the Ready to Level glow loops only while completed quests cover the rest of the level, and the level-up flash plays once on PLAYER_LEVEL_UP. The quest pulse comes from QUEST_TURNED_IN's XP reward, so kills never pulse. That event and PLAYER_XP_UPDATE come in either order, so the pulse waits for the fill to move, or `PULSE.WAIT` at most (a redraw follows `FX.SETTLE` after the hand-in), and the slice is the reward's width back from where the fill ends: right in either order, and cut at the bar's start when the reward levels you. Hand-ins between two draws add up into one pulse.
- Hover Breakdown's kills are of your own level, `5 x level + 45` XP each (Classic's formula for a normal mob of your level), counted double while rested XP lasts, so it says "About".
- The texts are picked on the preview, so their rows are not drawn on the page; they are still declared for the search, the changed count and the card's Reset.
- The card's preview draws the bar at its real size, never enlarged, and shrinks it only when it does not fit. Its Quest Hand-In, Ready and Level Up states play the effects, each while its switch is on. An empty spot is a small + that shows only while the mouse is over the stage, placed after the texts so it never covers one. The two Resets live in the preview's right-click menu, as on the Campfire card, which keeps the rows to the settings themselves.

### Unexplored Areas
- The overlays (`MapOverlays.lua`, generated by `Tools/build/map_overlays.py` from the game's tables) are `[uiMapID] = { { width, height, offsetX, offsetY, fileDataID, ... } }`: an area's size and place on the map art in its pixels, then its `TILE` (256 px) tiles row by row (`AREA_FIELDS` before them).
- A tile's drawn size and its texture file's size differ along one side: the last tile of a row or column holds what is left, in a file rounded up to a power of two (from `SMALLEST_FILE`).
- The pin is one for the whole map, holding every unexplored area's tiles. Its `CheckMouseButtonPassthrough` is left empty: the map calls it on every acquired pin, its SetPassThroughButtons is protected in combat, and this pin takes no clicks.
- On OpenMap's seamless map (`ns.Shared.OpenMap.On()`) nothing is drawn: OpenMap's art covers the map's exploration layer, where the pin sits, so its tiles could not show. OpenMap has its own choice for unexplored areas (shown as they are, its default, dimmed or hidden).

### Quest Area Tint
- The quest objective areas are one pin of the world map's `QuestBlobDataProviderMixin` (template `QuestBlobPinTemplate`, Blizzard_SharedMapDataProviders). Forever's blob frame has no color setter, only `SetFillTexture`, `SetBorderTexture`, `SetFillAlpha` and `SetBorderAlpha` (0 to 255), so each color is its own pair of textures in `Media/QuestArea`: a flat fill, and an edge that fades from a whitened line like the game's `UI-QuestBlob-Outside`. That is why the color is a list and not a picker.
- Only those four methods are called on the pin, from our own settings change, `ns.Apply` and PLAYER_LOGIN. Nothing is written into the pin's table and none of its Blizzard functions is called or replaced: the pin redraws itself, so a change shows the next time the map draws the area (opening the map, changing zone or zoom, hovering a quest).
- Turning it off puts back the game's own textures and alphas from its `QuestBlobPinMixin:OnLoad` (fill 128, edge 192), with no reload. A player who never turns it on has the pin left untouched.

### Zone Levels and Fishing Levels
- Forever's client tables give no outdoor zone a level range (no ContentTuningID on UiMap or AreaTable), so `C_Map.GetMapLevels` has nothing and the game's own map label never shows one. The ranges come from Wowhead's Forever world map instead, written to `ZoneLevelsData.lua` by `Tools/build/zone_levels.py`; Moonglade, Mount Hyjal and Shen'dralas have none there.
- The range is our own text under the game's area label (its Description), so nothing is written into Blizzard's label. The colour follows the game's rule for a range: the low end's colour below it, the high end less `BELOW_RANGE` above it, yellow inside.
- Fishing Levels is a second line of our own under the range (under the game's Description when the range is off or the zone has none), on its own switch, from the same hovered zone. A zone's pair in `FishingLevelsData.lua` is the lowest skill that fishes there and the skill no fish gets away from, 95 apart, the low end never under 1. Neither the client tables nor Wowhead's Forever pages carry it, so the numbers are entered by hand from Classic and cross-checked against warcraft.wiki.gg and Classic fishing guides; zones with no water to fish and Forever's own zones are left out.
- The colour is against your Fishing skill with gear and lures: red under the low end, yellow until the high end, green from it, grey without Fishing. Your skill is `GetProfessions()`'s fourth slot (`FISHING_SLOT`), read when the hovered zone changes.
- On OpenMap's seamless map (`ns.Shared.OpenMap.On()`) both stand down: OpenMap replaces the game's area label and adds the hovered zone's level range and Fishing skill to it itself (its zone levels option, on by default), so ours would show them twice. Zone Info's hover takes OpenMap's zone under the cursor instead (`ns.Shared.OpenMap.MapAtCursor()`), and the game's lookup where OpenMap has no zone there.

### Mana Efficiency
- Its amounts come from `SpellEfficiencyData.lua`, generated by `Tools/build/spell_efficiency.py` from the game's own spell tables (wago.tools, the build in its header), keyed by spell ID. They are the fallback for the amount the client's own description gives (below).
- An entry is `school, level, maxLevel, area`, then one part per kind of amount the spell has on its target: `kind, direct, directPerLevel, directCoefficient, tick, tickPerLevel, tickCoefficient, ticks, seconds`. A spell that heals and damages the same target has two parts and gets two lines (none does in this build). `area` is 1 for a spell whose first amount reaches everyone in an area or cone, or on an aura on everyone near (Frost Nova, Arcane Explosion, Prayer of Healing, Tranquility, Hellfire): its numbers are for one target and every number on its line ends with `/ target`.
- Each entry is one string of those numbers joined by commas, not a table, so the data stays small while the feature is off: 482 tables held about 120 KB after login, the strings hold about 42 KB (measured in Lua 5.1, 32-bit; the 64-bit client holds more of both).
- A spell's string is split into its table (string.find and tonumber, never loadstring) the first time its tooltip needs it, and kept in `decoded`: later hovers of that spell allocate nothing.
- An entry that does not split into whole parts of plain numbers, each part a heal or damage, counts as no data: no line, no error.
- The direct amount is the middle of the client's roll (`EffectBasePointsF`, rolled plus or minus half its `Variance`), plus `EffectRealPointsPerLevel` for each level you are above the spell's level, up to its max level.
- Spell power counts through each effect's own `EffectBonusCoefficient` from the tables, per tick for healing and damage over time.
- A spell learned below level 20 gets 3.75% less of its coefficient per level under 20 (`LOW_LEVEL_CAP`, `LOW_LEVEL_STEP`): the classic level 20 penalty, `1 - ((20 - sLvl) * 0.0375)`, from warcraft.wiki.gg/wiki/Downranking. It is the one rule not in the tables. Vanilla had no downranking penalty above level 20, so none is applied there. Forever's own penalty is harder on low ranks (Healing Wave 1 at level 60 with about 500 healing: the game shows 80 to 95, this works out about 140), which is why the description wins when it can be read.
- Mana is the game's own cost (`C_Spell.GetSpellPowerCost`), so talents and gear that change it count. A spell with no mana cost (rage, energy, Bear and Cat Form abilities) gets no line, with no class checks.
- With Include My Spell Power and Include My Talents both on, a spell with one part takes its amount from `C_Spell.GetSpellDescription`, which the client works out with your spell power, talents and its downranking penalty. Only the numbers are read, never the words, so every language reads the same: thousands separators (`1,407`, `1.407`, `1 407` with a plain, non-breaking or narrow space) are dropped first and a decimal comma becomes a point. A direct part is the middle of its two numbers (or its one number); a part over time drops the number that is its duration (`seconds`) and the one left is the total; a part with both drops the duration and has to leave a range and a total, the range being the pair in rising order next to each other, in either order. Anything else (other numbers such as yards or percents, a per-tick amount, a duration in minutes, two parts, or an amount under 90% of the spell's base or over twice the worked-out amount) keeps the worked-out amount. So do a secret or unloaded description. A description's amount is kept with its text, so later hovers read it again only when the text changes. The talents' percents are not applied again to a read amount; their mana refunds still are.
- Per second is over the cast time (`C_Spell.GetSpellInfo`), at least the 1.5 second global cooldown, read only when its info is a readable, non-secret table. An instant or channeled spell counts the time its periodic part runs instead; an instant spell with nothing periodic shows no per second.
- Per second is a whole number; Decimals sets the per mana numbers only (Per Mana, Per Mana per Second).
- Your bonus healing, or spell damage of the spell's school, is read only with Include My Spell Power on. While `C_Secrets.ShouldUnitStatsBeSecret()` says stats are secret, or any value read is secret, the line is left off rather than guessed.
- Include My Talents (on by default) counts the talents that change what a spell does or costs, at your rank in each (`C_ClassTalents.GetActiveConfigID` with `C_Traits.GetNodeInfo`, the same read the Training builds use). `SpellEfficiencyData.lua` also holds `ns.SpellEfficiencyTalents`, spell ID to a string of mods joined by `;`, each `node, op, value at rank 1, 2, ...`, where op 0 is the direct part, 1 the ticks, 2 a crit refund and 3 a free cast. The builder writes a mod for every passive class talent whose percent aura (spell mod 0, damage and healing, or 22, over time) has the spell in its class mask; a talent's value at each rank is a curve in the tables (`TraitDefinitionEffectPoints`, `CurvePoint`), since Forever has no spell per rank. An effect with no curve of its own grows like the talent's effect that has one (Piercing Ice's periodic percent), and a talent whose direct percent names a spell with ticks, with no periodic percent for it, counts on the ticks too (Gift of Nature on Tranquility, Arcane Instability on Frostfire Bolt). Percents multiply each other, as the client's do (10% and 25% make 37.5%), and the whole amount, spell power included: Healing Light, Spiritual Healing, Improved Renew, Fire Power.
- Two talents that spare mana have no numbers in the tables and are written from the game's description: Illumination (op 2: a crit heal gives back half its base cost, at the chance the tables give the rank; your cost is cut by that times your spell crit chance, `GetSpellCritChance` for the spell's school, left uncounted while stats are secret) and Elemental Focus (op 3: a 10% chance the next damage spell is free, for shaman fire, frost and nature spells). The cost they cut is the game's own shown cost, so talents that already lower the cost (Convection, Improved Healing) are counted by the game, not twice.
- Not counted: buffs, crits' extra damage, hit, resists and target conditions, and talents with a dummy or script effect, an on-use talent (Arcane Power, Presence of Mind, Divine Favor), Arcane Concentration and the ones that change the cast time or duration (the cast time is the game's own). A chain spell (Chain Heal, Chain Lightning) counts its first target; an area spell counts one target of the area, with the same ticks per target. Nothing in this build splits one amount between the targets.
- Left out, with no line, because part of their amount is somewhere the client's tables do not say (better no line than a wrong number): weapon damage (Aimed Shot, Multi-Shot), a triggered spell or proc (seals, Judgement), a dummy or script effect (Swiftmend, and Immolate, whose ranks carry a script effect in this build), and a direct base of 1 with no bonus (a scripted amount's placeholder).
- A spell whose amount is in a spell its own description names is read from that spell, the same pointer the game's tooltip follows (`Spell.Description_lang`, like `$1279976s1`). An area trigger (Blizzard, Rain of Fire, Flamestrike's burn, Consecration, Hurricane, Volley) is the named spell's amount once a period (the periodic dummy aura 226) for the aura's duration, as the ticks of one target; a count in the description ("*8") has to equal the ticks, or the spell is left out. Consecration's second amount, for the first enemies in the area, is added: one target is always among them. A dummy spell naming a damage spell and a heal spell that are not over time (Holy Shock, Fire Nova) gets a part for each, and is an area spell when the named spell's targets are. Healing Rain (its amount is a percent of healing power in the description), Penance (several hits) and Light's Vigil (a buff) are still left out.
- A periodic trigger is counted (Arcane Missiles): the missile spell is named in the effect itself, not chosen by a seal or a proc.
- What a spell does is what it does to its target: a heal on the caster from a damage spell (Drain Life, Death Coil) is not counted.
- The separator is written `||`, which the game draws as one `|`.
- A macro on an action bar has its own tooltip type (`Enum.TooltipDataType.Macro`, 25), so it gets its own post-call. The macro's tooltip data is not documented, so the spell comes from the hovered button instead: the tooltip owner's `action` slot (or its `action` attribute, for bar addons' secure buttons) through `GetActionInfo`, which returns `"macro", spellID, "spell"` while the macro shows a spell (Blizzard's glow and assisted-combat code compare that id to a spell ID) and `"macro", macroID` otherwise, resolved by `GetMacroSpell`. A `#showtooltip` macro follows its conditionals because the game resolves the spell. With no readable action there is no line: `data.id` is not a reliable macro index. A macro with no spell, or whose spell has no entry, gets no line, and the line is added once per tooltip build as for spells.
- The spell post-call goes on the first time the switch is on, and stays inert after it goes off (TooltipDataProcessor has no removal). The line is added once per tooltip build, as the ID line is.
- Preview Tooltip opens Lesser Heal rank 3 (`PREVIEW_SPELL`) with the line, even with the switch off. The card's preview draws two sample spells from fixed numbers (`SAMPLES`, `SAMPLE_POWER`), never a real spell.
- `ns.SpellEfficiencyOf(spellID, out)` is the one place a rank's numbers are worked out: its mana (after talents), cast time, level, area flag and, for each kind it shows, the amount, per mana, per second and per mana per second. The tooltip line and the Mana Efficiency window both read it, so they cannot disagree. The tooltip passes one table it keeps, so a hover allocates nothing.
- The Mana Efficiency window lists the spells in the data you know (`C_SpellBook.IsSpellKnown` on each rank's ID; Forever keeps every rank known), grouped by name, one group per kind for a spell that both heals and deals damage. Ranks are separate spell IDs, matched by name (`C_Spell.GetSpellName`); no two classes share a name in the data. The ranks above your highest known one are listed greyed, one per rank text (`C_Spell.GetSpellSubtext`), so a rank the data holds under two IDs (Renew, Drain Life and Fire Blast have a second set at the same levels) shows once when both carry the same text, and an ID with no rank text is left out; a rank whose text is not loaded yet is asked for (`C_Spell.RequestLoadSpellData`) and shows on the redraw.
- The star marks the known rank with the most per mana in its group. A column header sorts the ranks inside each spell (numbers start highest first, Rank lowest first); the spells stay in name order. The window follows the Tooltips card's Per Mana, Per Second, Per Mana per Second, Style, Decimals, Show On, Include My Spell Power and Include My Talents, and works with the tooltip line off. It is built on first open, and redraws on SPELLS_CHANGED, PLAYER_LEVEL_UP, TRAIT_CONFIG_UPDATED and SPELL_DATA_LOAD_RESULT only while shown.
- The line's default color is the theme's soft accent as shipped. A saved color whose r, g or b is missing or not a number (a profile import checks only that it is a table) draws in the default from the QoL store (`S.Default`), on the tooltip and in the card's preview. Both of Naowh's setups set the switch off (`Tools/data/preset_*.lua`).

### XP per Hour
- Played time comes from `Shared.Played`. Level times are kept per character by GUID, with the played time each level was reached at (shown beside each past level), which Compare Characters reads for every character on the account to mark your pace and color past levels against the fastest. A character's first login after the GUID change takes over the old entry under its first name and realm, once, if no one else has and its level fits.
- Its Background is the card, a soft fade or none (`Parts.HudBackdrop`). The old on/off setting is read as Card for on and Soft for off, and saved that way on the next Apply, as is the old Outlined Text toggle as Outline or Shadow.
- A split row is named by the level it reached: "Level 14" is the time from the ding to 13 to the ding to 14, beside the played time 14 came at. The saved table keeps it under the level it was played in (`levels[13]`), and `FORMAT.REACHED` adds one for the label, so saved splits did not move. The level in progress is named by the level it is heading for, and is not shown at the level cap.
- The outline goes through `Parts.HudFlags`: the HUD's None is saved as "NONE", which the game's SetFont rejects as a flag (the window then failed to draw at all), so it becomes no flag and no shadow; Shadow is no flag with the shadow.
- The pace arrow sits a share of the text size lower (`DROP_SHARE`), level with the letters: the Naowh font leaves room above capitals.
- The file sits close to Lua 5.1's 200-local cap for one chunk, so new constants are grouped into tables (`FORMAT`, `DEFAULT_POS`); the XP Bar folds its texts into `TEXT` for the same reason.

### Watch List
- What is watched is one list in the QoL store (`watchListItems`), each entry `f:<factionID>`, `c:<currencyID>` or `i:<itemID>`, in the order shown. It is saved with the profile. Every change saves a new copy of the list, never the stored default.
- Reputations and currencies are picked from the game's own lists (`C_Reputation.GetFactionDataByIndex`, `C_CurrencyInfo.GetCurrencyListInfo`), which leave out what sits under a collapsed header. The picker says so on that header rather than expanding it: expanding changes the game's Reputation and Currency windows for the player.
- Items count your bags plus the bank Alts.lua saves (`ns.BankCount`), as the Loot Feed does: `C_Item.GetItemCount`'s bank flag leaves the bank out on Forever. The Watch List turns that bank scan on while it is on, and listens to bag changes only while an item is watched.
- `UPDATE_FACTION`, `CURRENCY_DISPLAY_UPDATE` and the bag events are folded into one redraw on the next frame. A kill can send several of them at once.
- An item the client has not loaded shows the shared unloaded name until its data arrives (`Items.OnLoaded`), then redraws.
- Close hides the window until the next login or reload, or until the switch is turned off and on again. Unlock Mode still shows it.
- Lock Window (`watchListLock`) stops the title and body drags; Unlock Mode's mover still moves it, so a locked window can be placed without turning the lock off.
- Progress Bars (`watchListBars`, off by default) puts a bar under each reputation (the standing's progress in its colour, full at Exalted) and under each currency with a cap. Items and uncapped currencies have no bar.
- The standing colours are the Dungeon Journal's, moved into `Shared/Style.lua` (`STANDING_RGB`) so both read one copy.

### Always Free for All
- Raids are left alone: a raid usually sets its own loot rules.
- The method is set again whenever it changes, so a leader who wants another one turns the switch off.
- `C_PartyInfo.SetLootMethod` is marked HasRestrictions in the Forever API docs; it is called only out
  of combat, from an event handler, never from a secure path.

### Announce Quest Progress
- The line said is the game's own objective message (`UI_INFO_MESSAGE`), in your client's language. Its
  type is matched by name through `GetGameMessageInfo` (`PROGRESS`), never by its text.
- "Objective Complete." (`ERR_QUEST_UNKNOWN_COMPLETE`) is left out: it does not say which objective.
- Only Finished Objectives reads the count from the line itself: the last two numbers, equal once the
  objective is done, in whatever order the language puts them. `UI_INFO_MESSAGE` carries no quest ID to look
  the objective up with. A named objective's "(Complete)" line (`ERR_QUEST_OBJECTIVE_COMPLETE_S`) has no
  count and is always said.
- Raids are left alone: party chat there reaches only your subgroup.
- Nothing is said while `C_ChatInfo.InChatMessagingLockdown()` is true.
- The type and the line are checked with `issecretvalue` before anything reads them: `GetGameMessageInfo`
  and `SendChatMessage` refuse a secret from addon code. The API docs do not mark the event secret, but the
  Journal's quest sharing guards the same event.

### Quest Levels in Chat
- Forever's quest log, tracker and map tooltips put the level before a quest's title already (the Camelot
  `QuestUtilsOverrides.GetQuestTitlePrefix`, "[12] " or "[12+] " for an elite quest); only a quest link said in
  chat does not, so that is all this adds. A link's level is its second field (`|Hquest:id:level|h`); one of 0 or
  less (a scaling quest) is left as it is, as is a title that has a level already.
- It filters through `ChatFrameUtil.AddMessageEventFilter`: `ChatFrame_AddMessageEventFilter` is a deprecated
  shim Forever does not load. The filters are added only while it is on, and a secret message passes unread.

### Invite Buttons
- The list is in `ns.PROFILE_OWN`: a shared profile never carries your friends' BattleTags.
- A Battle.net friend is kept by BattleTag: the game account ID to invite changes every session, so it
  is looked up on each click, the first of their game accounts online on Forever.
- Battle.net friends are invited with `C_BattleNet.InviteFriend`, as the game's Friends list does: the
  legacy friend list is off on Forever, so a name invite only reaches characters the game can find.
- A game account with realm ID 0 is skipped, as the Friends list does: it is still at character
  select. Since build 71037 Forever gives addons 0 for every realm ID, so while `GetRealmID()` is 0 too
  that test is dropped.
- Invite All stops at a full party (`MAX_PARTY_MEMBERS`) and does not turn the party into a raid;
  people already in the group are skipped.
- The invite buttons are plain buttons: invites are not protected, so they work in combat. Adding or
  removing one moves the bar, which waits for the fight to end, as the bar's other changes do.

### Glimmer
- Herbs, ore, quest objects, chests, your fishing bobber and corpses with loot light up as you walk up to them, in one of
  five effects: dim while out of reach, a flash and full brightness once you can use them. Its tab is
  QoL > Glimmer, its on/off the Glimmer card's switch there. It keeps its own settings store,
  `ns.GlimmerSettings` (the profile's `glimmer` table, defaults from `ns.FEATURES.glimmer`), not
  `ns.QoLSettings`: it was a module addon of its own (NaowhForever_Glimmer) before it moved into QoL,
  and the same table means every setting carried over with no migration.
- Herbs and ore take the color of your chance of a skill-up and get a line under their name saying so; a
  node your skill is too low for, or of a gathering profession you do not have, lights grey and dim
  with the skill it needs, and On Nodes Your Skill Is Too Low For hides both. Quest objects are
  found three ways: the game marking them quest related, a quest objective in their tooltip, or the
  quest pick-up or turn-in cursor the game shows on them; that cursor is also what lights an NPC with a
  quest to pick up or hand in, the only living NPCs Glimmer lights. Quest objects get the line of the
  quest objective they count for. Quest Item Sparkle keeps the game's loot sparkle on quest items
  through graphics presets. Minimap Icons shows every spot herbs and ore grow near you, ringed in their
  skill-up color, and Gathered on the Map every herb and vein you gather, and every spot they grow.
- Quest Givers were part of Quest Objects until they got their own category, and turning Quest Objects
  off was the only way to keep the nameplate off quest NPCs. A profile with no `giver` setting yet
  takes `quest`, `questStyle` and `questColor` for it on `ns.Apply`, which also runs on a profile
  switch; once `giver` is set it never runs again for that profile.
- Its spots (25,177 on 44 maps) used to be the load-on-demand NaowhForever_GlimmerData; they are now one string in
  QoL, CBOR deflated in Base64 (about 130 KB), which Spots.Load unpacks with the client's own C_EncodingUtil
  the first time Minimap Icons or Every Spawn Point needs them (about 1.2 MB as a table, measured in Lua 5.1),
  then lets the string go. A player who never turns those on holds only the string, and there is one addon
  fewer in the list. It never unpacks in combat. An old NaowhForever_GlimmerData folder is switched off at
  login with a note to delete it.
- The game always picks one object to interact with, the `softinteract` unit, and gives it a
  nameplate when `SoftTargetNameplateInteract` is on. Glimmer hangs its effect on that nameplate,
  so only that one object lights up and the effect follows it on screen with no work of ours.
- `SoftTargetInteract` 3 keeps the soft target on, and `SoftTargetInteractOnlyInRange` 0 lets it pick
  objects beyond reach, so they can light up dim before you get there. The range is capped at 15
  yards on the page because the client drops the soft target near there whatever is asked.
- `SoftTargetInteract` is the game's Enable Interact Key checkbox (3 checked, 1 gamepad only).
  Nothing lights up without it, so while Glimmer is on with at least one Light Up row ticked it is set
  again at every login and whenever Glimmer applies its settings. A player who unchecks it mid-session
  keeps it off until then, and the Glimmer card says nothing will light up.
- With every Light Up row off, none of the soft target settings are written and the saved ones are put
  back, as if Glimmer were off; Quest Item Sparkle still works, since it needs none of them. Players who
  only want the sparkle keep their own Enable Interact Key.
- `SoftTargetIconGameObject` 1 is needed too: with it at 0 the game picks the object as the soft
  target but never makes its nameplate, so nothing lights up. A setting Glimmer adds later is saved
  into the old values the first time it is written, so turning Glimmer off puts it back as well.
- The game's own Interact Key Icons option (Accessibility) writes `SoftTargetIconGameObject` 0 for
  both Default and None, which would stop Glimmer with no word why. So while Glimmer is on,
  `CVAR_UPDATE` on `SoftTargetIconGameObject` or `SoftTargetInteractOnlyInRange` keeps the player's
  new value as the one to put back and writes Glimmer's again (after combat, if in it). Turning
  Glimmer off then puts back the player's last choice; Enable Interact Key is not watched this way.
- With those settings the game puts its interact icon, the cog, on the soft target's nameplate
  (`UnitFrame.SoftTargetFrame`, 24 wide in the nameplate's space), so its size follows each player's
  nameplate scale: huge for some, small for others. On Forever `SoftTargetNameplateSize` only turns
  it on or off. While Glimmer is on, the cog ignores its nameplate's scale and is drawn `COG_SIZE`
  wide at the UI's scale, and is given back when the soft target or its nameplate changes or Glimmer
  is turned off. A scale on an unprotected frame is allowed in combat, so it holds there too.
- While Glimmer is on, the icon is always faded on an NPC. Enable Interact Key at 3 soft-targets NPCs
  too, and the game puts its speech bubble over each one the player walks past (reported after 1.8.3,
  when the key started being set at every login). `SoftTargetIconInteract` 0 is not the fix: on
  Forever the nameplate code checks it for every `softinteract` icon, objects included.
- Hide Icon Above Objects fades the cog's `SoftTargetFrame` to alpha 0 instead of turning
  `SoftTargetIconGameObject` off, which would take the nameplate and the effect with it. The game
  only shows and hides the frame's `Icon`, never the frame's alpha, so the fade holds; the alpha is
  given back with the scale, since nameplate frames are reused.
- The nameplate is only opened for an object Glimmer lights (`onlyHighlighted`), so NPCs, mailboxes
  and doors do not grow a nameplate. Whether to open it does not need the nameplate: the object is
  read from the unit token, then the nameplate arrives with `NAME_PLATE_UNIT_ADDED`.
- In combat the game will not change these settings, and an open soft target nameplate would sit
  on every lootable corpse with 0% health. The nameplate is closed on `PLAYER_REGEN_DISABLED`, just
  before the lockdown, and Glimmer rests until combat ends; a setting changed in combat is applied
  after it.
- What an object is comes from the object ID in its GUID, looked up in `G.NODES`; the bobber is
  object 35591. IDs work in every language. A herb or vein the data does not know is still found by
  the cursor the game would show on it (`SetUnitCursorTexture`): Mine or GatherHerbs, with an Unable
  variant when the game would refuse it.
- The game gives an NPC's quest cursor only as a low priority one: `SetUnitCursorTexture` answers false for a
  quest giver unless its fourth argument, `includeLowPriority`, is true, so the giver check passes it and the
  object check does not. The texture comes back as a name (`Cursor Crosshair_QuestTurnIn_64`), matched by its
  words like the other cursors. Forever's quest cursors also come as Important, Recurring and Wrapper (each with
  a turn-in and an Unable version, in its UiTextureAtlasMember table), so those words count as quest too.
- Quest objects come from `C_QuestLog.UnitIsRelatedToActiveQuest`, and their line is the quest
  objective line of the object's own tooltip, as the game words it.
- Gathering gives a point every time up to 25 skill over the node's (orange), usually up to 50
  (yellow), rarely up to 100 (green), and never past that (grey): `SKILL_ORANGE`, `SKILL_YELLOW`,
  `SKILL_GREEN`. The node's skill comes from the data, so a node your skill is too low for is red
  from as far as it is picked, not only once in reach.
- `UnitIsInInteractRange` is not in the 12.1 API docs but answers on Forever; without it every
  object counts as in reach. Its answer is read every `STATE_CHECK` while an object is lit, and a
  change must hold for `STATE_HOLD` before it shows, so the edge of reach does not flicker. That
  check runs only while something is lit; nothing runs while no object is.
- A quest giver's nameplate is the game's friendly one, with its health bar and level. Hide Health Bar and Level
  (`giverHideBar`, off by default) sets the alpha of the plate's `HealthBarsContainer`, `LevelFrame` and `PlayerLevelDiffFrame` to 0 while
  Glimmer lights a giver, leaving the name. Forever's plate shows the level in `PlayerLevelDiffFrame`, the boxed
  number beside the bar; `LevelFrame` is the retail one it keeps hidden. The plate's unit frame is pooled by the game, so all three are set back to 1
  when the effect is released. Effect Height (`giverOffset`, pixels, 0 by default) moves a giver's effect from the
  same anchor an object's uses, since a plate over a creature's head sits at a different height than one over an
  object. Both apply on the next frame, like the other settings.
- Corpses with Loot (`corpse`, off by default) lights a corpse that still has loot for you: the soft target is
  dead (`UnitIsDead`) and `CanLootUnit` on its GUID says it has loot and that you may take it. Loot that is
  someone else's leaves it dark. With the option off, no unit is read as a corpse.
- `CanLootUnit` takes a secret GUID only from untainted code, so a GUID that is not plain is passed over.
  Glimmer rests in combat, so a corpse lights once the fight is over.
- A dead creature's plate shows a 0% health bar and its level, which say nothing about the loot, so on a corpse
  they are faded: the same three parts Hide Health Bar and Level fades on a quest giver. Glimmer leaves the
  name, the game's elite or rare mark (`ClassificationFrame`) and any raid mark as the game shows them.
- A corpse's loot can arrive after Glimmer reads it and go before the soft target moves (someone else loots it,
  or you do and it stays the soft target). `UNIT_LOOT` names the unit whose loot changed; when it is the soft
  target, Glimmer reads it again. It is registered only while Corpses with Loot is on. The game's own loot
  tutorial uses the same event with `CanLootUnit`.
- An object, a quest giver and a corpse each place the effect and the plate's bar their own way (`Placement`).
  When the lit target changes between them on the same nameplate (a quest giver that dies with loot for you),
  the effect is attached again so both follow. Any other change of category on the plate, such as a quest
  object that is a plain chest once its quest is done, only repaints it, so the effect does not start over.
- The effect is parented to the nameplate, one frame level under it so the game's name stays on
  top, and ignores the nameplate's alpha so it does not fade with it.
- The game settings Glimmer changes are saved in the account settings before the first change and
  written back when Glimmer or the Quest Item Sparkle is turned off, or by Restore. A graphics
  preset turns the quest sparkle settings back; `CVAR_UPDATE` on a preset or one of those settings
  puts them back `SPARKLE_AGAIN` seconds later, after the preset has finished writing.
- Taking the quest sparkle off only shows after a full restart of the game, so the card says so.
- There used to be a Behind My Character cut-out, a mask at a guessed spot near the middle of the
  screen, since the game does not tell an addon where your character is. It took three settings to fit
  and testers did not understand it, so it was removed.
- Other addons that change the same soft target settings (`OTHER_ADDONS`) undo Glimmer's and it
  undoes theirs; with one on as well, Glimmer asks once per session to disable it.
- A slider drag sets its key on every step, so settings apply once on the next frame.
- The game does not tell an addon where its tracking dots are, and it cannot switch tracking for you:
  Find Herbs and Find Minerals are casts, which only a click may start. So the minimap icons come from
  where Wowhead Forever has each herb and vein growing (`ns.GlimmerSpots`, unpacked from
  Data/Spots.lua on first use), and herbs and ore show together whatever you track. The icons draw over
  the game's tracking dot, so while Find Herbs or Find Minerals tracks (`MINIMAP_UPDATE_TRACKING`),
  that kind's icon moves onto its ring and the dot shows inside the ring when the node is up.
- The skill a node is compared with is the profession's rank plus its bonus (`GetProfessionInfo`'s
  modifier): gear, enchant and racial bonuses count toward a node's requirement, and the game's own rank
  bar shows them as part of the skill. Professions' Minimap Node Tooltips compares the same.
- The minimap shows at most `MINIMAP_MAX` icons, the spots inside its view. Placing them is
  `Parts.MinimapLayer` (Shared/UI/MinimapPins.lua): it moves them only while you move or the minimap
  turns.
- The spot data loads the first time Minimap Icons is on, out of combat: loading an addon in combat is
  not something to rely on, so it waits for the fight to end, and only then does `PLAYER_REGEN_ENABLED`
  redraw the icons. A skill-up repaints their rings, and redraws them only when it changes whether
  herbs or ore show. Gathered Herbs and Ore alone never loads the data.
- Every Spawn Point draws a zone's spots on the world map (up to about 1,400 in the busiest zone, fewer
  with Only My Professions), on the zone maps only, since the spots are kept by zone. A spot with a
  gathered pin of the same node within `SNAP` is left to that pin: gathers noted while the data was not
  loaded sit where the player stood, not on the spot. Each refresh works out a node's ring color once,
  since its skill-up tier asks the game for your professions. The open map redraws when your skills
  change, and after combat if it was opened in combat before the data was unpacked.
- Only My Professions shows herbs to an herbalist and ore to a miner, and nothing to a character with
  neither (the spot data is not even unpacked); players read a character with no gathering showing both
  as the setting not working. It applies to the minimap icons and Every Spawn Point: Gathered Herbs and
  Ore shows the account's gathers on any character.
- A gather is noted when the loot window opens while the soft target is a herb or vein in reach and
  the loot came from it (`GetLootSourceInfo`), so it needs no spell IDs and a corpse looted beside a
  node does not count. One node counts once per loot window, even if it is opened again. Where it is
  noted is a pin already there for that node within `SNAP` (tenths of a map percent) of where you
  stand, else the data's own spot for it when the data is loaded, else where you stand, so gathering
  a node again when it grows back counts on the same pin. Each
  map keeps at most `MAX_GATHERED` nodes, dropping the one gathered longest ago. They are kept in the
  account settings, so every character's gathering shows.
- Check it offline: `lua Tools/regression/test-glimmer.lua`: reading the target, skill-up colors, the game settings
  saved and put back, combat, the nameplate it opens, the minimap icons and the gathered pins, against
  stubs of the game's API.

### Fishing
- One-Key Fishing is a secure button (`NaowhForeverFish`) on its key binding. Its PreClick picks what this
  press does, out of combat: your fishing gear if it is not on, then a lure if the pole has none, then Fishing.
  One press does one thing, as the game's addon rules ask. While you cast or channel anything it does nothing,
  so a press can never recast over a line that is out.
- The press acts on the key going down (`AnyDown`, `useOnKeyDown`), so letting go is not a second press.
- Reeling in is the game's own Interact With Target (`INTERACTTARGET`). While your Fishing channel runs and
  the soft interact target is a bobber (object 35591, Glimmer's `BOBBER`), the fishing key's keys are
  overridden to it. With any other soft target, or none, the key does nothing, so it never talks to or
  attacks your hard target. Every bobber is object 35591, so another player's bobber close in front of you
  can be picked instead of yours; nothing in its GUID says whose it is.
- To find the bobber, the soft target settings are raised for the channel only, with `C_CVar.SetTempCVar`:
  the range to 20 yards and the arc to in front of you (1), as the game's gamepad mode sets them, and Enable
  Interact Key to 3, since the gamepad's 1 leaves mouse and keyboard out. A temp value is never saved, and
  only the ones raised are removed when the channel ends. Under the Gamepad interface style none are touched:
  the game sets its own there, and removing ours would remove those.
- The temp values set are noted in the account settings (`fishingReelTemps`, `fishingLoudTemps`), so a
  /reload during a cast still removes them.
- Fishing is the channel of spells 7620, 7731, 7732 and 18248, Apprentice to Artisan (7620 is Professions'
  `skillSpell`); the key casts the highest one known. That the channel carries the cast's spell ID is not yet
  checked in the client.
- The lures are Shiny Bauble, Nightcrawlers, Aquadynamic Fish Lens, Bright Baubles, Flesh Eating Worm and
  Aquadynamic Fish Attractor, their names checked on Wowhead Forever 2026-11-06. Their bonuses are the
  Classic ones, not yet read in the client. The best one you have and can use (`C_Item.IsUsableItem`) goes on.
- A lure is the secure item action with `target-slot` 16: using the lure starts the item targeting, and the
  button then uses the main hand. The pole counts as lured when `C_Item.GetWeaponEnchantInfo(0)` lists a
  `Temporary` enchant; an `Imbue` there is a class spell, not a lure. The enchant shows a moment after the
  lure's cast succeeds, so the key waits `LURE_SETTLE` seconds from then before it offers another.
- A lure whose cast failed, or that is still missing from the pole on the next press, is a miss; after
  `LURE_TRIES` misses in a row it is not offered again until you reload, since `C_Item.IsUsableItem` is not
  known to cover the Fishing skill a lure needs. An interrupted cast (you moved) is not a miss.
- Fishing gear is one of your gear sets (the game's equipment manager, as Gear Sets uses) or your best
  fishing pole: the highest item level in your bags that your level can equip. What it replaces is noted per
  character (`fishingReturn`, by GUID, since surnames let two characters share a first name): only the slots
  the set changes, and both hands for a pole. It is kept through a logout. Gear Sets renames
  `fishingGearSet` with the set, as it does its own picks.
- The gear is asked for once until your equipment or bags change, so gear the game will not put on (a full
  bag, a missing piece) never holds the key: the next press goes on to the lure and the cast. A set with a
  piece missing never counts as worn, so once a pole is in your hand with gear noted, it counts as on.
- A noted slot is let go once its item is back on (`PLAYER_EQUIPMENT_CHANGED`). Taking the pole out of your
  main hand yourself ends it all: what you put on then is yours, and nothing old is put back over it later.
  An item no longer in your bags is let go with a line in chat, and one the game would not put on stays
  noted for the next try.
- Combat puts the weapons back as it starts, on `PLAYER_REGEN_DISABLED` before the lockdown, since weapons
  can change in combat and armor cannot; the rest goes back when combat ends. Nothing is equipped during the
  lockdown, as Gear Sets does: Put Gear Back pressed in a fight waits for it to end. A slot that was empty
  before stays filled.
- Double Right-Click to Cast reads `GLOBAL_MOUSE_DOWN`, registered only while it is on. A second right-click
  on the world within `DOUBLE_CLICK` seconds, with a fishing pole in your main hand, binds the right button to
  a second secure button (`NaowhForeverFishClick`, acting on the release) for that release. The binding goes
  after `CLICK_HOLD` seconds whether or not the release came, so a release lost to alt-tab cannot keep it.
- A unit under the mouse, or the game's tooltip showing for something there (a mailbox, a herb, a chest),
  leaves the click to the game. That the tooltip shows for every object is not yet checked in the client,
  nor is the double-click itself. While the line is out it does nothing: right-click the bobber as usual.
- In combat both buttons are emptied and the reel binding cleared (`PLAYER_REGEN_DISABLED`, before the
  lockdown), so the keys do nothing until the fight ends.
- Louder Splash turns game sound volume up to full and music and ambience to 0 while the channel runs, with
  temp values as well, so your own volume settings are never rewritten. Master volume and the sound
  switches are left as you set them: a muted game stays muted.
- Auto Loot While Fishing turns `autoLootDefault` on with a temp value as the channel starts, so your own
  setting is never rewritten. It stays on past the channel's end until the catch's loot window closes, so the
  loot that follows the bobber click is covered whichever event comes first. A channel that ends with nothing
  to loot (the fish got away, you moved) puts it back after `LOOT_WAIT` seconds. Your auto loot key still
  loots by hand while it is on.
- Check it offline: `lua Tools/regression/test-fishing.lua`.

### QoL defaults (Core/Settings.lua)
- Every on/off switch default in the QoL store is read from `ns.FEATURES.qol`; the values are unchanged.
- The supporter badges are on by default so everyone sees them, except the group banner, which Naowh asked to start off.
- The Character Panel's slot marks are on by default, an exception to off by default: they are marks on the game's own panel, with no restyle.


### Zone Info

- QoL > Map & Pins > Zone Info adds a compact map hover and a pinned details panel.
  Apply beside Recommended Details enables the master switch and dungeon, fishing and travel content; the HUD and
  gathering tab stay optional. Every new feature switch is off by default in Core/Features.lua.
- The existing zone-level and fishing labels stand aside while Zone Info is enabled, without
  changing their saved switches, and return when it is disabled.
- Map hover queries run only while the map is visible and the cursor moves, at most once per
  0.08 seconds. Closing the map clears the ticker; disabling removes the provider and unregisters
  every feature event. No event frame, provider or HUD is constructed while the feature is off.
- Pin details holds one zone through unrelated hovers and map changes. The saved map ID belongs
  to the current profile. The map button pins the hovered zone, the displayed zone, or the player's
  zone. Current Zone Details opens our own panel when the map is closed, without opening Blizzard UI.
- The current-zone HUD belongs to the shared HUD Editor, with position and scale in QoL settings.
  The editor reports offsets in the HUD's own scaled units; they are saved in screen units so
  Panel Scale and the window scale keep its spot on screen. Zone, skill and level events refresh it,
  not a per-frame ticker. Combat hides it when requested; otherwise it keeps its last checked
  character information until combat ends.
- Profession skill includes GetProfessionInfo's eighth return (rankModifier). Levels, skills and
  map fields are checked before use; unavailable skills are not treated as missing or ready.
  Difficulty colors use the checked cached level and static house colors, not a helper which
  reads UnitEffectiveLevel again. PLAYER_LEVEL_UP's level payload refreshes the cached level.
- Dungeon entries reuse the enabled Journal's registry, entrances and level ranges. No Journal
  means an explanation, not an assumed dependency. Journal settings repaint a visible zone panel.
  Opening a dungeon is an explicit click on our own Journal UI. Waypoint actions use PlaceWaypoint
  and are unavailable during combat; they never open or modify Blizzard's own frames.
- Travel reuses TownNPCs flight masters, TownTravel stops and ZoneExits roads, filtering faction
  stops against the checked character faction. SameMap resolves equivalent map IDs as it does
  for existing map pins. Missing data is labeled rather than guessed.
- Gathering reuses Glimmer's node definitions and compressed location data. It decodes only
  when the gathering tab is requested outside combat and indexes unique node names per map.
  Glimmer itself need not be enabled and none of its switches change. A waypoint is a known
  historical location, not a claim that the object is currently spawned or the nearest node.
- Fishing distinguishes the minimum skill from the reliable threshold and displays the player's
  checked skill. Territory text is shown only for the current zone, from the client's PvP API;
  territory for a different hovered zone is omitted because the existing registries do not supply it.
- Details use shared panels, tabs, buttons, fonts and pooled row drawing. The preview uses the
  same HUD drawing with sample Westfall data; it does not activate the feature or register a mover.

- Map panels use an opaque theme fill, with their layer set above the canvas after parenting,
  so the map cannot cover their background, title or metadata. Parts.Panel accepts an optional
  flat-fill opacity; other callers retain their existing opacity.
- Pinned map details dock outside the whole Map and Quest Log window on its right, with
  width fitted to the available screen space. If only the left side has room, they dock there.
- The compact hover card uses the same external dock; visible pinned details stack below it.
  The map button sits above the two coordinate lines rather than covering their text.
- On-map Summary is an off-by-default alternative to docked cards: centered outlined text
  shows the selected zone, or the hovered/current zone on continent maps. Map Text Only > Apply
  enables all content, disables the HUD, clears the pinned selection and selects this layout.
  Recommended Details > Apply returns to the docked layout. Content switches still apply.
- Map text is pooled, mouse-transparent and refreshed by the existing map provider and zone,
  profession and level events. It has no additional ticker. Gathering remains known static
  data; a short list ends with a count when there are more entries. Missing data is omitted.
- The built-in area-label frame is faded while our map summary is visible, then restored to
  its original alpha when the map closes or this layout is disabled; no Blizzard script,
  label content or layout is replaced. This avoids duplicate zone names at the top of the map.
- A hover selection stays available across empty map space, the canvas boundary, same-map
  redraws and character refreshes so its Pin Details action remains reachable. Another valid
  zone replaces it; closing or changing the map, disabling the feature or combat clears it.
