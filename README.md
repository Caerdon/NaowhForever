<div align="center">

<img src=".github/assets/logo.png" width="140" alt="Naowh Forever logo">

# Naowh Forever

**Naowh's companion addon for World of Warcraft Forever**

Your BiS list, a dungeon journal, professions, a training planner, gear swaps
and a lot of quality of life, all in one window.

[![Discord](https://img.shields.io/badge/Discord-Join-5865f2?style=for-the-badge&logo=discord&logoColor=white&labelColor=0b1a24)](https://discord.gg/naowh)
[![naowh.gg](https://img.shields.io/badge/naowh.gg-Website-c8a46a?style=for-the-badge&labelColor=0b1a24)](https://naowh.gg/)
[![Download](https://img.shields.io/badge/Download-Releases-36c5d8?style=for-the-badge&logo=github&logoColor=white&labelColor=0b1a24)](https://github.com/naowh-gaming/NaowhForever/releases)
[![WoW Forever](https://img.shields.io/badge/WoW-Forever-1f7fe0?style=for-the-badge&logo=battledotnet&logoColor=white&labelColor=0b1a24)](https://www.wowhead.com/forever)

[Install](#install) &nbsp;|&nbsp; [What's inside](#whats-inside) &nbsp;|&nbsp; [Commands](#commands) &nbsp;|&nbsp; [Changelog](CHANGELOG.md) &nbsp;|&nbsp; [Contributing](.github/CONTRIBUTING.md)

</div>

---

## Home shortcuts

Use the star beside a window to pin it to Quick access. The three spots are shared across
characters. Adding a fourth replaces the oldest pin. Click a row or a pinned tile to open it.
Search windows filters the list as you type. Enter opens the first match and Escape clears the filter.
The sidebar search still finds settings across the addon. When a feature is off, its planning shortcut
opens the relevant settings.

## Resizing windows

Drag the bottom-right grip. Planning reports let you adjust width and height separately.
Fixed layouts such as Bags scale their contents together. The new grips remember each
window's size across characters. Right-click a new grip to restore its default size.
Undock the profession shopping list before resizing it. HUD bars and trackers keep
their own sizing controls in the editor or their settings.

## Planning your next session

- **Alt Dashboard** (`/nf alts` or the Characters window). Enable Characters in Quality of Life.
  Visit each character to refresh their snapshot. Open their professions to record known cooldowns.
  Realm filters totals and Sort changes the order. Refresh requests lockouts for the current character.
  Best item level starts with the first equipped snapshot recorded by this build.
- **Upgrade Planner** (`/nf upgrades` or the BiS list menu). Compares positive whole-gear gains for
  your active list using the current stat weights. Rank by gain, estimated gain per hour or per gold,
  ownership, or availability. All / Missing toggles items already owned. Farming time divides your
  average recorded time to the boss by the recorded drop probability. This assumes one chance per
  run and excludes competition, travel and reset delays. Missing history and prices remain unranked
  for those estimates. Availability is a heuristic based on level, ownership, quotes and drop sources.

## Preparing for a raid

Enable Raid Tools and Raid List. Use `/nf raidlist` to pick a named list and set quantities.
The list menu also opens both preparation views.

- **Raid Ready** (`/nf ready`) counts fully packed lines using your bags. Check the lowest durability,
  missing core gear, enchantable slots, Fortitude, Mark of the Wild, Intellect for mana users,
  your kick rotation and the raid attunements in Discovery. Missing requirements appear first.
  Choose **General**, **Hyjal Summit**, **The Barrow Deeps** or **Onyxia's Lair** per character.
  Only Onyxia checks for a carried Drakefire Amulet. A banked amulet needs collecting.
  Click a labeled row to open its tool. **Hide passed** folds completed checks.
  Raid Ready, Combat Prep and Character Command Center score known requirements equally.
  Missing supplies, empty core slots and durability below 50% need fixing. Durability from 50%
  through 80% and missing enchants are recommendations. Interrupt rotations are optional.
  Raid buffs count in a group. Intellect alone is a recommendation for tanks and physical DPS.
  Unavailable requirements are excluded from the percentage and prevent **Ready to Raid** until verified.
- **Smart Shopping** (`/nf raidshop`) reserves specific requests before categories, then uses list
  order. Hover a row for bank and mail pickups. Enable Yellow When in Bank or Mail to include the last
  inbox snapshot. Revisit the mailbox if it has changed. The estimate uses saved unit prices and
  flags unpriced lines separately. For built-in groups, NF favors food and flasks for the current
  role and matches stones to the main hand. It ranks other eligible options by required level,
  then item level, using price to break ties. These are estimates of usefulness. Missing item data
  or a level restriction can leave a category without a match. Existing stock still counts against
  the saved list. Custom groups keep their lowest known price. The four cards count packed lines,
  remaining lines, estimated spending on priced items and lines without a price.
  - **Balanced** starts selected and favors priced options within ten required levels of the top
    choice. **Best Performance** keeps the top choice even without a price. **Budget** prioritizes
    price across eligible tiers. Automatic modes prefer role-matched food and flasks when available.
  - The subtitle shows the detected tree and role. Use the role button to override either for
    shopping. Choosing a tree clears any role override. These choices and the profile are saved per
    character. They leave the raid list and game talents unchanged.
  - **Optimize for My Spec** previews changes for the selected specialization and role.
    If your list already matches, a green check confirms it. The summary shows what's packed,
    what to collect or buy, and the estimated cost of the remaining purchases.
    Compare current and proposed shopping costs side by side. If prices are missing, the preview
    shows priced subtotals and unpriced counts. The optimizer keeps common supplies and custom
    entries, replaces recognized role groups and carries quantities across comparable swaps.
    New groups without a matching line start at one. Hover either item for its tooltip.
    Uncheck any change to keep the original choice. The estimate updates as you select changes,
    with savings in green and extra cost in red. **Save new list** asks for a unique name
    and switches to a copy containing only the accepted changes. Select the original again from **Raid List** at any time.
  - Hover for alternatives, estimated savings and warnings about duplicate items, overlapping
    preset categories or supplies outside the selected role. Review these before buying.
    Right-click a row to override the profile with a specific item or the lowest known price.
    Those temporary picks clear when you close the window or change lists.
  - At the auction house with The Market open, use **Search next** or select a purchase row.
    The commodity quantity prompt suggests the outstanding quantity up to the available amount.
    You confirm each purchase. After opening Smart Shopping, NF tracks purchases confirmed by
    The Market for the active list during this UI session. In-transit items reduce what remains
    to buy. Only bagged items count as packed. Collect your mail before reloading the UI.
- **Performance** (`/nf perf`) shows recent CPU time as a share of client frame time, memory, peak
  times and counts over 5 ms. Run it outside combat after comparable pulls to compare results.

## What's inside

| Module | What it does |
| --- | --- |
| **BiS List** | Your best-in-slot list in its own window: your gear on a paperdoll, every pick per slot ranked with stars, where each drops and where to run next. Marked on tooltips and called out when it drops. Open it with its own key too. |
| **Stat Weights** | What each stat is worth to your spec, with your own changes: a line on gear tooltips ("Fire: +9% upgrade" and what it is weighed against), and the BiS List's upgrades and enchants. On BiS List's Stat Weights tab. |
| **Dungeon Journal** | Every dungeon on Forever, the new ones included, and the raids: its bosses in order and what they drop, your BiS marked, your quests there with what to do first, a tip from Naowh for each boss and how many times you have killed it. A map of each classic dungeon with every boss on it, and in a dungeon the world map (M) shows it, with the Journal beside it. Open it with its own key too. |
| **Discovery** | Library books to find around Azeroth and who to hand them to, the Cozy Sleeping Bag's chain step by step, dungeon key and attunement quest chains, and your class's own quest chains. Its Quest List tab has every quest of every zone for your character, your progress per zone, and every quest chain with the step you are on; its Rares tab every rare of every zone on the map, with an alert when you see one. Open the Quest List with `/nfquests`. |
| **Training Planner** | What you can train now, what each level brings and what it costs, with the way to your nearest trainer. |
| **Professions** | Recipes, reagents and crafting in one window, including the recipes you have not learned yet. |
| **The Market** | A panel beside Blizzard's auction house: your bags most valuable first, each priced a step under the live listings and posted with a click, and your undercut auctions cancelled one press at a time. Its own window has Farm, Reagents and every item's price over two weeks. |
| **Gear & Trinkets** | Swap equipment sets from a bar, or automatically while you ride or rest. |
| **Blessings** | Paladin blessings by class and player, shared with your group's paladins. |
| **Macros** | Class, consumable and focus macros, written and kept up to date for you. |
| **Action Bars** | Your action bars saved by name and put back whenever you want them. |
| **Buffs & Reminders** | Buff, consumable and campfire reminders, and a low health warning. |
| **Threat Meter** | Threat on your target for the whole group, and a warning before you pull. |
| **Group Inspect** | Everyone in your party or raid in one window: their Gear Score, item level, gear, talents and stats, and who runs Naowh Forever. |
| **PvP** | What your target is doing in a fight: their short buffs and the crowd control on them, and battleground displays. |
| **Swing Timer** | Your swings from the game's own timer, with marks for timing around them. |
| **Druid Mana** | A druid's mana while shapeshifted, with the five second rule, the cost of shifting back and how many shifts you have left. |
| **Raid Debuffs** | The raid debuffs you pick on your target, Sunder Armor to the warlock curses, with the missing ones easy to spot, in combat too. |
| **Quality of Life** | Questing, loot and bag space, alerts, casting, tooltips, trainer ranks, flight and camp, mail and more, and the Top Bar: friends, guild, the clock and your addon buttons across the top of the screen. |
| **Supporter Badges** | The Naowh Forever N next to the name of Naowh, the devs, the mods and our Legendary and Epic patrons. See [Supporter badges](#supporter-badges). |

> [!TIP]
> Every module starts **off**. Turn on only what you want; anything you leave off costs
> nothing, not even a registered event. Supporter badges are the exception: they start on so
> everyone sees them, and each part can be turned off.

Settings live in **Profiles**, so you can switch between them, copy them to another
character or share them with a friend.

## Install

1. Download the newest `NaowhForever-<version>.zip` from
   [Releases](https://github.com/naowh-gaming/NaowhForever/releases).
2. Extract it into your Forever `Interface\AddOns` folder, so that you end up with
   `Interface\AddOns\NaowhForever\NaowhForever.toc` and each module's
   `Interface\AddOns\NaowhForever_<Module>` folder beside it.
3. Log in, or type `/reload` if you are already in game, then open it with `/nf`.

## Planning and personalization

At max level the checklist surfaces available crafts, an actionable raid attunement and BiS progress
when those modules have data. Session Summary tracks quest turn-ins in place of XP. Reset stats
starts a fresh session after confirmation and preserves Loot Feed and daily and weekly counts.
Combat Prep scores passed checks as a percentage of known checks, with each check weighted equally.
Expand Passed checks to review completed items.

Right-click a Quick access card to move it to the first spot without dragging.

- Run `/nf checklist` for daily and weekly quest turn-ins since tracking began, current raid progress and supplies. Checks update automatically while open. Click a check or supply bar to open the relevant tool.
- Run `/nf session` for net gold, XP and changes to the faction watched at login or UI reload. Loot follows the separate Loot Feed timer. Each timer needs one minute of data before showing hourly rates.
- Use `/nf materials Iron Ore` to search saved inventories with Bags enabled. Visit banks and mailboxes to update their contents.
- Use `/nf prep` to open Smart Shopping for the selected raid list. Purchases remain manual.
- Use `/nf combatprep` outside combat for raid checks, interrupt settings, group tools and HUD placement.

Smart notifications can flag an owned upgrade with a known level requirement and positive stat-weight gain. Craft reminders use the next cooldown recorded by Characters.


Open **Experience Editor** on Home or type `/nf experience`. Smart Home, recent windows,
raid reminders, Loot Intelligence, compact launcher rows and reduced hover motion are
account preferences. Each starts off. Use the existing color controls on Settings for
the accent and the stars on Home to change your three favorites. Drag a favorite onto another to reorder them. Turning recent windows
off clears the list.

- **Smart Home** prioritizes repairs, missing supplies, ready crafts and upgrades.
  Smart notifications warn about durability at 25% or less and missing supplies in a raid.
  They pause in combat. Loot Intelligence uses the active BiS and Professions modules.
- **Universal Search** runs when submitted. It returns up to eight results per category
  across settings, windows, bosses, dungeons, recipes and cached bag, journal, crafting and
  BiS items. Try a numeric item ID if the name is missing.
- **Upgrade Roadmap** groups upgrades by source. Click a heading to collapse it. Select
  All, Available, Locked or Owned to filter the list. Available means NF found no known
  blocker. Check the listed source before traveling. Show reveals completed one-time
  rewards under All or Locked. Recipe estimates use saved prices for all materials per
  output, before subtracting materials you own. Missing prices suppress the estimate.
- **What Should I Do Next?** prioritizes owned gear, then weighted gains. It shows
  reputation progress, relevant keys and raid attunements. Visit Vendor sets a waypoint
  when the quartermaster's location is known.
- **Dungeon Optimizer** ranks missing, level-eligible BiS targets. The default ranking
  weights gain by drop chance. The time ranking uses recorded boss splits where available.
  These are estimates that exclude competition, travel and lockouts.
- **Weekly Reset Planner** compares saved lockouts and watched reputations. A missing
  lockout does not establish eligibility. Log in on each character with Characters enabled
  for fresh data. Reports show a snapshot and close in combat.
- **Gold Dashboard** uses the existing Market ledger for 7 or 30 days of transactions
  and the loot session for estimated farming rates. Account Analytics compares recorded
  balances by realm and character. Unrecorded characters are excluded.

## Commands

| Command | Opens |
| --- | --- |
| `/nf` | The main window (also `/naowh` and `/nao`) |
| `/nf search [text]` | Universal Search |
| `/nf center` | Character Command Center |
| `/nf next` | What Should I Do Next? Prioritizes owned upgrades and checks known requirements and saved lockouts. |
| `/nf roadmap` | Upgrade Roadmap groups gains from the active BiS list by source. Click an item for its source. |
| `/nf gaps` | Gear Gap Analysis pairs each target with the equipped item, ordered by weighted gain. |
| `/nf rep` | Reputation Planner lists faction rewards and remaining standing, with BiS upgrades first. |
| `/nf attune` | Attunement Tracker shows raid and key quest progress, with waypoints where available. |
| `/nf optimize` | Dungeon Optimizer |
| `/nf weekly` | Weekly Reset Planner |
| `/nf gold` | Gold Dashboard |
| `/nf analytics` | Account Analytics |
| `/nf experience` | Experience Editor in Settings |
| `/nfbis` | Your BiS list |
| `/nfjournal` | Dungeon Journal (also `/nfdj`) |
| `/nfquests` | Quest List: your quests and rares per zone, and quest chains (`/nfcompleto` too) |
| `/nfdiscovery` | Discovery |
| `/nftraining` | Training Planner |
| `/nfgear` | Gear Sets |
| `/nfbless` | Blessings |
| `/nfmacros` | Macros |
| `/nfbars` | Action Bars |
| `/nf ab <name>` | Imports a saved action bar set; `/nf ab` alone lists them |
| `/nfbuffs` | Buffs & Reminders |
| `/nfthreat` | Threat Meter |
| `/nfgroup` | Group Inspect (also `/nf group`) |
| `/nfpvp` | PvP |
| `/nf setup` | The onboarding, to pick your profile, skin and modules again |
| `/nf quiz` | A WoW quiz for flights and campfires |
| `/nfaim` | The Aim Trainer |
| `/nf junk` | Your Junk List (Junk Marker, QoL > Loot & Items); `/nf scrap` still works |
| `/nf shopping` | Your Shopping List window (Professions > Shopping List) |
| `/copy` | The text under your mouse, ready to copy (turn on Global Copy in QoL > Interface) |
| `/nf badges id` | Your badge code, for all your characters (see [Supporter badges](#supporter-badges)) |

You can also open the window from the addon compartment next to the minimap.

## Supporter badges

Naowh, the developers, the moderators and the Legendary and Epic patrons on Naowh's Patreon get the
Naowh Forever N next to their name in chat. Hover the name for their card. If you turn it
on, a banner also shows when they join your group.

Everyone with Naowh Forever sees them. You can turn each part off in **QoL > Interface >
Supporter Badges**: chat badges, the hover card and the tooltip line start on, the group
banner starts off, and there's an option to skip the banner for your own guild.

| Badge | Who |
| --- | --- |
| Naowh, the Floorpov (gold) | Naowh |
| Developer (blue) | The people building Naowh Forever |
| Moderator (red) | The people keeping the community running |
| Staff Member (rainbow) | The rest of the team behind Naowh |
| Legendary Patron (orange) | Legendary tier on Naowh's Patreon |
| Epic Patron (purple) | Epic tier on Naowh's Patreon |

### Getting your badge

The badge is tied to your characters, not your name, so we need their IDs. You only do this
once.

1. Log into every character you want the badge on, once. The addon remembers them.
2. Type `/nf badges id`. A box opens with one code for all of them, like
   `90:Player-4613-006EB819,Player-4613-00ABCDEF`.
3. Press **Ctrl+C** to copy it.
4. Send it:
   - **Legendary and Epic patrons:** send it in a support request on
     [Discord](https://discord.com/invite/naowh) to be added.
   - **Developers, moderators and staff:** send it to Glyalith.

Your badge shows up with the next release. Made a new alt? Log into it, run `/nf badges id`
again and send the new code.

**Don't have the addon yet?** This line prints the same code for the character you're on:

```
/run print(GetCurrentRegion()..":"..UnitGUID("player"))
```

Run it on each character. To send several at once, keep the number before the `:` once and
join the rest with commas: `90:Player-4613-006EB819,Player-4613-00ABCDEF`. The first time,
the game may ask you to allow scripts.

The code only has your region and your characters' IDs. No names, nothing else.

### Adding staff (maintainers)

Staff are in `Core/Badges/Staff.lua`, by region and then character ID. The
number before the `:` in the code is the region. Forever has its own region numbers, not
retail's 1 to 5, so always copy it from the code. For `90:Player-4613-006EB819`:

```lua
[90] = {
    ["Player-4613-006EB819"] = { tier = "developer", title = "Lead Developer" },
},
```

Tiers are `naowh`, `developer`, `moderator` and `staff`; `title` is optional. Add one line per
character in the code. Don't edit `Core/Badges/Patrons.lua`: the patron sync
writes it. Staff can check a badge with
`/nf badges preview [naowh|developer|moderator|staff|legendary|epic]` and `/nf badges toast`.

## Contributing

Bug fixes and ideas are welcome. Read the [contributing guide](.github/CONTRIBUTING.md)
before you start: it has the rules every change is reviewed against, how to set up the
checks, and how commits and pull requests are named. All UI is built from the shared
components in [`Shared/`](Shared/README.md): use them, extend them, or add a new one there,
never a copy inside a module. For anything bigger than a fix,
message Glyalith on [Discord](https://discord.gg/naowh) first.

By submitting a contribution you confirm it is your own work, or that you have the right
to submit it, and you take responsibility for it: nothing may be copied from another
addon, site or tool against its license or terms. See
[Your responsibility for what you submit](.github/CONTRIBUTING.md#your-responsibility-for-what-you-submit).

## Releasing a new version

For maintainers. A release is one click:

1. Check that everything for the release is merged into `main`. On an up-to-date `main`,
   `GH_REPO=naowh-gaming/NaowhForever python Tools/release/release.py pending` (needs `gh`) prints
   `## Unreleased` as the release will write it, with the `## Changelog` lines from the
   merged PRs' descriptions; fix a line by editing that PR's description.
2. Open **Actions > Release > Run workflow** and keep the branch on `main`.
3. Pick the **Bump** and click **Run workflow**:

   | Bump | From `1.0.6` |
   | --- | --- |
   | patch (default) | `1.0.7` |
   | minor | `1.1.0` |
   | major | `2.0.0` |

   **Version** takes an exact version instead, for anything the bumps can't express.

The workflow then:

- adds the merged PRs' changelog lines to `## Unreleased` and renames it to the version,
  sets every TOC's `## Version` (the core's and each module addon's) and `ns.CODE_BUILD`,
  and pushes that as `chore(release): <version>` to `main`;
- tags the commit, and the tag starts a second Release run that builds the zip,
  publishes the GitHub release with the player notes and every commit since the last
  tag, uploads to CurseForge and Wago, and posts the notes to Discord;
- puts an empty `## Unreleased` back at the top of the changelog on `main`.

The push uses the `RELEASE_DEPLOY_KEY` secret: a deploy key with write access, on Protect
main's bypass list. Without it, `main` rejects the release commit and nothing is published.

It stops before changing anything if there is nothing for `## Unreleased`, it is not the
newest section, a merged PR's changelog line does not start with `Added:`, `Changed:` or
`Fixed:` (the error names the PR), the tag already exists, or the version is not like
`1.0.7`. Pushing a tag by hand still releases, but only with what `CHANGELOG.md`
already says: the PRs' lines are added by the workflow.

### On a schedule

- **Every day at 15:30 UTC**, after the US realms' daily reset, the same release runs by itself,
  as a patch. On a day with nothing for players since the last release, its one changelog line
  is the day's Daily Word (`Changed: Daily Word #N is out`). A release whose notes are only that
  line uploads to CurseForge and GitHub but posts nothing to Discord or the website; a day with
  changes for players releases them as usual, with the Discord post.
- **Every night at 22:00 UTC** a beta: main's version is stamped on a commit of its own and
  tagged `<next>-beta.<n>` (after `1.0.6`: `1.0.7-beta.1`, `1.0.7-beta.2`, ...). That commit is
  never pushed to `main`. CurseForge publishes it on the beta channel, and the GitHub release's
  notes are `## Unreleased` as `pending` prints it. Betas post nothing to Discord, and a night
  with nothing new on `main` since the last release or beta tags nothing.
- **Run workflow** with **beta** ticked tags tonight's beta at once.
- **At 20:30 UTC** a price release: the newest release again, tagged
  `<release>-prices.<n>` (after `1.0.6`: `1.0.6-prices.1`, `1.0.6-prices.2`, ...) on an empty
  commit of its own on top of the release, not `main`, so nothing merged since goes out with it. Every tagged
  release builds the auction prices of its hour before packaging (`NaowhForever_AuctionData`,
  from Blizzard's auction data with the repository's `BLIZZARD_CLIENT_ID` and
  `BLIZZARD_CLIENT_SECRET`), so the release channel gets new prices at 15:30 and 20:30, and the
  beta channel at 22:00. It runs only between the daily release and the beta: CurseForge's beta
  channel takes whichever file is newest, so a price release after a beta would take beta players
  back to the release, and none goes out while a beta of a later version is out (a daily release
  that failed). A price release goes to CurseForge only: on GitHub it would become the latest
  release, which the desktop app and naowh.gg install and show. It adds no changelog line, so it
  posts nothing to Discord or the website. It tags nothing if Blizzard sends no prices; a daily
  release or beta that gets none ships the newest release's, with a warning.
- **Run workflow** with **prices** ticked makes a price release at once.

Betas and price releases never move the release's number: the next release counts from the
newest version without a suffix.

## License

Copyright 2026 the Naowh Forever authors, all rights reserved. The bundled libraries keep
their own licenses, listed in [LICENSE.md](LICENSE.md).
