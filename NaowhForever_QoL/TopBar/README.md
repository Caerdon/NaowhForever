# Top Bar

`[buttons] [clock] [buttons]` across the top of the screen, with the FPS / MS readout under it.
One saved layout orders the buttons on each side: Friends, Guild and Hearthstone (secure
buttons), any addon's LibDataBroker launcher, and data texts (gold across your characters, free bag
slots, durability, XP per hour), each switched on by itself. Its card on the QoL Interface page has a live
preview that edits the layout: drag a button to move it, its x removes it, a side's + adds one.
The bar moves in the HUD Editor. `/nf lockouts` prints your saved instances. It is part of
NaowhForever_QoL, where its card is: switching QoL off takes the Top Bar with it.

## Layout

```
NaowhForever_QoL/TopBar/
  TopBar.xml            every file, in load order, included last by QoL.xml
  TopBar.lua            its settings and the module table (ns.TopBar)
  Constants.lua         the gaps, sizes, rounding, Hearthstone and broker prefix several files share (TB.C)
  Layout.lua            the saved layout, its migration from the old button keys, editing it (TB.Layout)
  Info.lua              friends and guild online, the Hearthstone's cooldown, saved instances (TB.Info)
  Readings.lua          its own data texts: gold across your characters, free bag slots, durability, XP per hour
  Texts.lua             every registered data text as a broker data source, its switch, kept current while on (TB.Texts)
  View/
    Style.lua           its glyphs, the pills, the badges, the readout's bands, the tooltips' colors (TB.Style)
    Look.lua            how the bar and its preview draw: pills, clock, rows of buttons, the readout (TB.Look)
  UI/
    Tooltips.lua        its tooltips at Tooltip Size (TB.Tooltips)
    Buttons.lua         the secure Friends, Guild and Hearthstone buttons and one per broker (TB.Buttons)
    Professions.lua     the Professions launcher: your professions' skill, their cooldowns, a click opens the main one
    Widgets.lua         the game's top-centre display moved below the bar, and back (TB.Widgets)
    Bar.lua             the bar on screen: built on first use, kept current, its events
    Preview.lua         the card's live preview, which edits the layout (TB.Preview)
    SettingsPage.lua    its card on the QoL Interface page, declared once
  README.md             this file
```

Its art is in `NaowhForever_QoL/Media/TopBar/`:

```
NaowhForever_QoL/Media/TopBar/
  icon-*.png            its button icons
  resting.blp           the resting glyph
```

Each layer uses only the ones above it. The bar hands its buttons the function that fades it
(`UpdateHover`) when it makes them.

## Why

- The clock's font is EllesmereUI's ("Gotham Narrow Ultra"), found through SharedMedia; without
  it the clock falls back to the Addon Font.
- Our own windows (Shopping List, Junk List, Aim Trainer and the rest) are offered by their broker
  launchers, which the core makes at login whether or not their minimap icon is on, so a saved one
  is on the bar after a reload.
- Our own launchers have glyphs of their own (`GLYPH`); any other launcher's icon is desaturated
  and tinted to match. On Forever the icons keep their full color and nothing tints them; the
  game's highlight shows the hover.
- On the Forever skin the bar has a Bar Style choice (`look`, `Look.Kind()`). Classic, the
  default, is the bar as it was: the theme-tinted pills, the skin's accent line and a white hover,
  so nobody's bar changes when they update (new settings start off). Framed puts every button in
  the game's micro menu button (`Parts.ForeverMicroButton`, 41/32 as tall as it is wide, its hover
  the action button's inside the rim) and the whole bar in the micro menu's container
  (`Parts.ForeverContainer`); Framed Grouped puts a container round each group and the clock
  instead. Bar Opacity fades the containers as it fades the pills. In the framed looks the bar is
  as tall as the micro buttons (`Look.BarHeight`), so a bar at the top of the screen keeps them on
  screen, and the buttons sit 20px from the clock (`MICRO_CLOCK_GAP`) so Grouped's containers do
  not touch. The FPS / MS readout sits under the clock inside the bar (`Look.PlaceClock`), and the
  clock's column is as wide as the readout's widest numbers, so the bar does not change width
  every second. With the clock off, the readout stays under the bar: in Framed the container
  reaches down round it (`ReadoutRoom()`), in Framed Grouped the clock's container moves to wrap
  it. The Naowh skin has no Bar Style row and draws as it always did.
- Friends and Guild are secure buttons that click Blizzard's own button, the first of
  `CLICK_THROUGH` that exists, so the click opens its panel even in combat. They are made out of
  combat only.
- The pills take the player's Background color through `ns.ThemeTint`; the clock's and the
  tooltips' whites and greys (`WHITE`, `LABEL_GREY`, `EMPTY_GREY`, `MORE_GREY`) stay the shade they
  always were unless the theme changed Text or Secondary Text. The AFK and DND tags keep their grey
  (`AWAY_GREY`) unless the theme changed Secondary Text.
- Show On Mouseover fades the bar instead of hiding it, as it holds secure buttons. Every enter
  and leave on the bar or its buttons fades it again, since a leave into a gap fires nothing else.
- The bar takes mouse motion only, so the gaps between its buttons still click through.
- The clock opens the calendar with `ShowUIPanel` from our click, which is forbidden while
  `ns.GamepadOwnsPanels()`, so then it only says so.
- `SYS_DROP` (2) is how far the FPS / MS readout sits under the bar, on screen and in the preview
  alike, so it lives in `Constants.lua` with `ROUND` (0.5, added before `math.floor`).
- Each slider range on the card is a named table at the top of `UI/SettingsPage.lua`; Bar Opacity
  and Faded Opacity share `ALPHA_RANGE`, the house 0 to 100 opacity range from `Shared/Style.lua`.
- The FPS / MS readout is a sibling on `UIParent`, not a child of the bar, so Hide In Combat leaves
  it up: it sits under the bar while the bar shows, and where the bar was once it is hidden.
- Hide In Combat uses a state driver: hiding a frame that holds secure buttons is protected in
  combat. Everything `Apply` does moves or shows secure buttons, so in combat it waits for
  `PLAYER_REGEN_ENABLED`, and so does fitting the bar's width.
- `PLAYER_ENTERING_WORLD` comes after every addon's login, so late launchers exist by then: the
  bar is applied again there. Like the bar's other events it is registered only while the bar is on:
  the Top Bar ships inside QoL, so a Top Bar switched off must cost nothing, not even the saved
  instances request it makes on every loading screen.
- `GetSavedInstanceInfo`'s reset counts down from the last `UPDATE_INSTANCE_INFO`, not from now.
- A data text is a table given to `ns.RegisterDataText` (in the core, so a module that loads before QoL
  can register one): `id`, `name`, `icon`, `events`, `text()` and optionally `lines(tooltip)`, `every`
  (seconds between refreshes), `idle()` (true stops that ticker), `start()` (when it is switched on) and `help`. Its switch is `text<id>` in
  the Top Bar's settings, with its default in `Core/Features.lua` and `TopBar.lua`; the card lists a
  toggle for each. A data text is a LibDataBroker data source named `NaowhForeverText<id>`, made the first
  time it is switched on, so other broker displays can show it too. It reads and listens only while its
  switch and the Top Bar are on. Switching it on adds it to the right side of the bar, off takes it away.
- Broker objects cannot be removed, so a data text switched off keeps its broker until a reload, its
  text blanked so other broker displays show no stale value; the bar and the preview's + leave it out
  while it is off (`Texts.Off`).
- The data texts were once named `NaowhForever<id>`, the name our module launchers use, so Bag Slots
  clashed with the Bags launcher: LibDataBroker refuses a name that is taken. Once per profile, after
  login (`textKeysMoved`), a text that is switched on takes its old key's place in the layout; where a
  launcher owns the old name, the key is left to it and the text joins the right side.
- Only our own data texts show their text on the bar; another addon's broker stays an icon, as before.
- A data text whose width changes moves the buttons beside it, which are secure, so in combat the text
  changes at once and the bar is laid out again when combat ends.
- Gold adds up your characters on this realm and faction: yours from `GetMoney`, the others from the
  Characters record (`ns.Characters.List()`, read when the text is drawn), so alts count only with
  Characters on, and a character forgotten there drops out. Bag slots count plain bags only, not
  quivers, ammo pouches or profession bags.
- XP per Hour counts from when it is switched on or from login, and refreshes every `XP_EVERY` (5)
  seconds so the rate falls while you earn nothing; at the level cap it shows a dash and the ticker stops.
- `ROSTER_CAP` (40) keeps a big guild's tooltip on the screen.
- Professions is a registered launcher (`ns.RegisterMinimapFeature`), so it is on the bar only once added
  with a side's +, like the Shopping List. Its cooldowns come from Buff Reminders' own list and saved
  ready times (`Buffs.EachProfessionCooldown`), read only when the tooltip shows; without the Combat addon
  it lists the professions alone. Its click calls `C_TradeSkillUI.OpenTradeSkill` with the first
  primary profession's skill line, as Blizzard's own profession alerts do.
- Roster names and zones can come back secret in combat, so the friends and guild lists wait for
  combat to end.
- `GuildRoster()` answers later and is rate limited, so the guild list may be a request behind: the
  tooltip asks at most every 10 seconds, the badges every 15.
- The tooltips are shown at Tooltip Size; `GameTooltip`'s own scale comes back when it hides. That
  hook is made with the bar's first tooltip, not at load.
- The addon memory scan is a frame spike, so it runs at most every 30 seconds; a click on the
  readout runs it again.
- The resting "zzz" is an 8-frame flipbook, 16 columns across the top half of its texture.
- The game's top-centre display (battleground scores, capture bars) hangs from the top of the
  screen (`WIDGETS_Y`, -15), under a Top Bar left there. It goes below the bar and its FPS / MS,
  `WIDGETS_GAP` (4) under, and back once the bar is off or moved away; `WIDGETS_ROOM` (60) is how
  far down the bar may reach and still be in its way. One another addon has placed is left where
  it is.
- The preview's edit layer sets an `OnKeyDown` script, which turns keyboard input on; it is turned
  off again until a drag starts. With no drag, Escape still reaches the options window. A drag
  that ends in combat cannot turn the keyboard off.
- The old button keys (`showFriends`, `showGuild`, `showHearth`, `brokers`, `brokerSide`) become
  the saved layout once, and Dungeon Quests (`NaowhForeverDQ`) became the Dungeon Journal.

## Checking

- `luacheck NaowhForever_QoL/TopBar` from the repo root.
- `lua Tools/regression/test-topbar-layout.lua`: the layout, its migration, the drawing order and
  the preview's remove, move and add.
- `lua Tools/regression/test-topbar-texts.lua`: the data texts' switches, brokers, layout and readings.
- `lua Tools/regression/test-topbar-look.lua`, `test-topbar-readout.lua`,
  `test-topbar-mouseover.lua`, `test-topbar-widgets.lua` and `test-lockouts.lua`: the look, the
  readout, the fade, the top-centre display and the saved instances, on stubs.
