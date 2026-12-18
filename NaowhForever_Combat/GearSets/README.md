# Gear & Trinkets

A bar of your equipment sets to swap with a click, saving new ones from what you wear, and
automatic swaps to a set while mounted, drinking, in a form or stance, in a dungeon, raid or
battleground, resting, or in the open world, that put back what you wore afterwards.
Built on the client's own equipment manager, so the sets are the ones the character sheet
shows. Also a movable bar of your two trinket slots, or your trinkets and weapons, or all your gear. Its settings are in the QoL store
(`gearSets`, `gearBarVisible`, `trinketBar` and the `gear*`/`trinket*` keys), on the
Gear & Trinkets/Settings page; the sets themselves are in the Gear Sets window (`/nfgear`, its
minimap and Top Bar button, Open Gear Sets on its settings page).

## Layout

```
NaowhForever_Combat/GearSets/
  GearSets.xml                every file, in load order, included by Combat.xml
  GearSets.lua                the rules and API (ns.GearSets, G): your sets, equipping one,
                              equipping after combat, putting back what you wore, the automatic swaps
  Constants.lua               what its files share (G.C): the settings page, the trinket slots
  Trinkets.lua                the trinket rules (G.Trinkets): each slot's queue, the trinket-ready alert
                              and what a slot takes when combat ends
  View/
    Style.lua                 its look (G.Style), on top of Shared/Style.lua
    Look.lua                  a set or trinket button's look, on the bars and previews (G.Look)
  UI/
    Dialogs.lua               new, rename, save and delete a set, and the icon picker
    Bar.lua                   the Gear Set Bar, and the events behind it and the swaps
    TrinketBar.lua            the Trinket Bar and its picker of what fits a slot from your bags
    Window.lua                the Gear Sets window, and each set's More menu (helm, cloak, bank)
    SettingsPage.lua          its settings page, declared as cards, with the bars' previews
  README.md                   this file
```

## Why

- Both bars' Growth Direction (`gearBarGrow`, `trinketGrow`) places buttons with `ItemBar.Place` in one
  line (`ItemBar.ONE_LINE`); Right is the way they always grew.
- Armor cannot change in combat, so a set asked for then waits for the fight to end
  (`G.EquipPending` on `PLAYER_REGEN_ENABLED`). Only the last set asked for waits.
- The server can have you in combat before the client hears of it (a mob's aggro as you ride into a cave),
  and then refuses a swap the client still let through. So a second (`LAND_TIME`) after a swap is sent, one
  that is not on and finds you in combat waits for the fight to end like any other.
- Swap Weapons in Combat (`gearCombatWeapons`) makes the Gear Set Bar's buttons secure: a plain left-click
  runs `/equipslot [combat]<slot> <name>` for the set's main hand, off hand and ranged (`G.CombatMacro`),
  the slots the game's own `INVSLOTS_EQUIPABLE_IN_COMBAT` lets change in combat. Addon code cannot
  equip in combat; only the secure slash command, from the player's own click, can. The whole set still
  goes on when the fight ends. A weapon the client has no name for yet is left out of the macro.
- With secure buttons the bar is protected, so in combat its layout, its showing and hiding and any
  settings change wait for `PLAYER_REGEN_ENABLED`; only the set outlines are redrawn (`Look.Edge`). The
  plain and secure buttons are separate pools, so the bar is only protected once the setting is on.
- Nothing goes on while you are dead (Feign Death is not); the set waits for `PLAYER_ALIVE` or
  `PLAYER_UNGHOST`.
- After a fight the automatic swaps are worked out before the set that waited goes on, so a set picked by
  hand in combat wins, and a form shifted in and out of during the fight does not swap twice.
- What you wore before an automatic swap is kept per character in the account settings (`gearReturn`),
  with the automatic sets put on since (`gearReturnFrom`), until it is back. So logging out in town or
  mounted still puts it back after the next login.
- Putting it back is checked every second while an item of one of those sets is still in a slot that
  should hold something else. Nothing is sent in combat, while dead, during a cast or channel, or with
  something on the cursor. A refused swap is asked again a second later, three times, then every 20
  seconds (`RETRY_TIME`), and is never given up: one dropped record left the mount set on for good,
  since every later ride found it already worn. An item to go back that is not in your bags is named once,
  for a gear set as for the items themselves, and put back when it is. A slot the set to go back to ignores
  is never changed by its swap, so it does not count.
- A dismount before the mount set is on sends nothing and waits `SETTLE_TIME` (10 seconds, for a slow
  server) for it, then takes it off. Leaving an automatic set cancels only its own refused-swap check,
  so a set picked by hand just before keeps its own. Only automatic sets that saved something to go back
  to are kept in `gearReturnFrom`.
  Once those sets' items are gone, by the swap or by your hand, the record is dropped and nothing is sent
  over what you chose. Putting a set on or taking one off by hand drops it too.
- Riding a flight path is not mounted for Wear While Mounted (`UnitOnTaxi`).
- A set picked by hand is kept when the automatic swap ends. Mounted beats drinking, then a form, then a
  dungeon, raid or battleground, then resting, then the open world.
- Wear in the Open World (`gearWorld`) is the set to go to when nothing else applies outside an instance,
  so a dismount, or a fight that held the swap back, ends in a set you chose rather than in what you wore
  before the last swap. It is your base set, not a swap to undo: nothing is kept to go back to when it
  goes on, since that record could be weeks old by the time you enter an instance, so it stays on in an
  instance without a set of its own; a swap that starts from it goes back to it. It covers most of your
  time, so a set put on by hand in the open world lasts only until the next automatic swap ends.
- When no set is worn as an automatic swap starts, every slot's item is kept instead (its link, or false
  for an empty slot) and put back slot by slot; an item in a slot that was empty goes into the bags.
- Free bag slots are counted once per putting back and used up as items go in, since the bags' counts
  change only when the server answers.
- Putting back a two-hander leaves the off hand alone: equipping a two-hander moves the off hand into
  the bags by itself.
- A form or stance is kept by its spell ID (`gearForms`), since a druid's form numbers shift as forms
  are learned. Its rows are the forms you have, so a class without any shows none.
- Drinking is the Drink buff on you by the Drink spell's own name (`ns.IsDrinking`), as `ns.IsDrink`
  reads drinks. In combat or while auras are secret the last answer holds.
- `UNIT_AURA` and `UPDATE_SHAPESHIFT_FORM` are listened to only while a set is picked for drinking or
  a form, and they redraw nothing.
- The automatic swap choices hold the set's name, so renaming a set updates them, and One-Key Fishing's
  Fishing Gear (`fishingGearSet`, QoL) with them.
- Putting a set on by hand (the bar, the window, `/nfgear equip`) keeps what you wore before it per
  character (`gearBefore`: the set, or the items as above), which Click Again to Take Off (`gearClickOff`)
  and `/nfgear off` put back. The window's Equip only puts a set on, so a click there never takes one off.
- `/nfgear equip <set>`, `/nfgear toggle <set>[, <other set>]` and `/nfgear off` go through `ns.GearSetsCommand`
  (Core's `MODULE_ARGS`), so a macro can bind them to a key; `/nfgear` alone still opens the window.
- A set swap fires `PLAYER_EQUIPMENT_CHANGED` once per slot; one redraw on the next frame covers
  the burst.
- The bar's Show (Always, In Combat, Out of Combat) is ignored in the HUD Editor, which always
  shows it; it listens to `PLAYER_REGEN_DISABLED` only when Show is not Always.
- The icon picker uses the client's own icon list, the one its equipment manager offers, with
  the icons of what you wear first. The list holds every macro icon while open, so it is
  released on close. Hiding the UI (Alt-Z, a cinematic) hides the dialog too, which releases
  the icons, so it stays closed when the UI comes back. The grid is built once; what changes
  per open (the icon list, the action) is kept on it.
- The bar shows only the slots that wear something, and hides when none does (Robin's ask): an empty
  slot's question mark read as broken. Unlock Mode shows every slot, so the bar can be placed with
  nothing worn; there `EMPTY_ICON` (134400), the game's question mark, marks an empty one. The bar
  keeps the size of all its slots, so the worn ones pack from its start edge and stay where it was
  placed instead of shifting around its centre. Layout
  waits for combat, so a weapon taken off in a fight keeps its slot until the fight ends.
- The trinket slots are secure item buttons: a change to them waits for combat to end, and a
  right-click opens the picker of what fits the slot. The bags are checked again on the click,
  since they may have changed since the picker opened.
- The bar's Slots (`trinketSlots`) are lists in `C.BAR_SLOTS`. The trinkets keep their names
  (`NaowhForeverTrinket1`, `2`) for their key bindings; the other slots are `NaowhForeverGearSlot<slot>`.
  A slot's button is made the first time it is shown and only hidden after.
- Addon code cannot equip in combat, so a pick in combat (weapons included) waits in `G.Trinkets`
  and shows its icon in the slot's corner; it goes on once the fight ends and you are alive, before the
  Trinket Queue's own pass. Picking it again, or what the slot wears, calls it off. A weapon swapped
  in combat by the Gear Set Bar shows on its slot at once; the rest of the bar's layout waits for the
  fight to end.
- The secure item action errors on an empty slot (a nil link into `C_Item.IsEquippableItem`), so
  an empty slot gets no `type1`.
- The window listens only while it is open.
- A set's helm and cloak (`gearLooks`, by set name like the swaps: Leave As It Is, Show or Hide) are
  shown or hidden on `EQUIPMENT_SWAP_FINISHED`, so a set put on from the character sheet gets them too.
- A set's spec (`gearSpecs`, by set name like the looks; More > Spec) tells Stat Weights to weigh that
  spec's tooltip line against the set (`G.SpecGear`), so it needs the BiS List loaded to offer the specs.
  With Weigh by the Set's Spec (`gearSetSpec`, off) a set put on with a spec picks it as the spec Stat
  Weights uses, on `EQUIPMENT_SWAP_FINISHED`, so a set put on from the character sheet does it too. It picks
  nothing while gear is planned for another character, and never a spec of another class (the looks and
  specs are kept per profile, which several classes can share).
- Get From Bank takes out only what the set still needs: one of each item for each slot it is not worn
  in, less what is already in the bags. It needs the bank open and usable (`C_Bank.CanUseBank`), as the
  Bank Marker does, and moves each item with a use on it, the game's own right-click.
- The Trinket Queue (`trinketQueue`) keeps each slot's trinkets per character in the account settings
  (`gearTrinketQueue`), best first. The first one that is ready and in your bags, or already in the slot,
  goes on; a trinket in the slot that is not in its queue is left on.
- "Ready" is 30 seconds or less to go (`READY_WITHIN`): a trinket just put on cannot be used for 30
  seconds, so one that is nearly ready loses nothing by going on now.
- A trinket whose buff is still on you stays on until the buff ends, in case taking it off ends the buff.
  The buff is found by its use spell's name, since a trinket's buff can have a different spell ID.
  While auras are secret the queue waits.
- The queue swaps only out of combat and while alive, and waits a second (`RETRY`) while you cast or
  hold an item on the cursor, since an equip cancels a cast. It runs on events, and a timer only for
  the next trinket due to be ready; one trinket goes into one slot per pass.
- The Trinket Ready Alert (`trinketReady`) arms a timer for a worn trinket's cooldown, longer than the
  global cooldown, and says so when it ends if the same trinket is still on. A cooldown the game keeps
  secret arms nothing.

## Checking

- `lua Tools/regression/test-gear-swaps.lua`: the automatic swaps, putting back what you wore until it
  is on, combat, death and casts, a swap the server refused, a quick dismount, Click Again to Take Off
  and `/nfgear`, a set's spec gear and Weigh by the Set's Spec.
- `lua Tools/regression/test-trinket-queue.lua`: the Trinket Queue, the Trinket Ready Alert and picks
  made in combat.
- `lua Tools/regression/test-robin-final.lua`: the trinket bar (secure buttons, the picker, combat
  deferral, its events only while on) and the gear bar's Show choices.
