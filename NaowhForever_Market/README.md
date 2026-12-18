# The Market

With Market Tools enabled, open Smart Restock from Buy > Watch List or Shopping List.
Choose Raid Ready supplies or a saved profile to preview missing quantities. Check the
last recorded stock on alts and turn off alt counts if those supplies are unavailable.
Compare Crafting estimates whole recipe batches. Set aside items you plan to craft,
then choose Restock Missing for live quotes. Each purchase needs confirmation.
Collecting stored supplies and crafting are manual.

At the auction house The Market is a panel docked to the right of Blizzard's own window, which stays
exactly as the game draws it. The panel has four tabs, and follows Blizzard's own. Buy is your Watch List:
search your scans for an item, give it a price, and each scan tells you in chat when it is at or under it; a click on
a watched item searches for it. Its
Searches view keeps named lists of searches and the last ones you ran; a click runs one in Blizzard's own Buy tab, and
Search All runs a whole list and shows every item it found once, at its cheapest, with how many are listed. With
Cheap Upgrades on, its Upgrades view lists the gear in your scans that beats what you wear, at or under a price you set,
biggest upgrade first or by required level; a click searches for it. With Crates & Writs on, its Orders view lists every
Waylaid Crate or Craftsman's Writ, the ones in your bags first, then the least gold per Merchant's Favor or reputation
from your scans, or the cheapest to fill, with how many of the goods you hold; a box above prices the Favor or
reputation you want to earn at the best rate, and a click searches for the cheapest goods to fill one. Plan, under
it, picks the crates or writs that earn that amount, Cheapest or Fastest, lists what is left to buy with its price
against the plan's, then who takes each one, marked on your map by a click; Runs lists what each finished plan handed
in, what it cost and what each Coin Pouch paid; Route sets off round who takes them, nearest first, and names the
flight paths near them you have not learned. Under the plan, Buy checks the live price of everything left to buy and
buys it one press at a time; a price well over its usual one, up since you first saw it, or up after a buy failed, takes a second press,
and a right click checks an item's price again. With Sniper on, its Sniper view reads the whole auction house again
and again while it runs and lists what is listed at or under a share of its median price you set, or with Vendor
Flips for less than a vendor pays, in the order found; Buy buys the picked one, one press a
purchase. Accept and Hand In accepts a writ when you open it and hands writs and
sealed crates in when you talk to who takes them. Writs to Hand In, once on, is a small panel while you carry writs:
what each still needs and where its goods are, its quest's time left, your trade reputation with what they add and
the rank that brings, Open
Next (or its key) to open the next writ, and Route. Sell lists your bags most valuable first, puts the
item in front of you at a price one step under the cheapest listing that is not yours, says how it
compares, and posts it with the Post button, or with Space (post), S (skip) and Up and Down (the next
price step) once Post With Keys is on. Under the form it lists the item's listings, cheapest first, with where
your price lands among them: a click takes a listing's price, and a row's Buy or Cancel buys it or takes
yours down. My Auctions checks each of your auctions against the listings,
undercut ones first, filtered by name, searches for one you click, and cancels them one press at a time, of its button or of a key you bind. Groups,
a tab with Farm's, keeps named groups of items, each with a floor, normal and ceiling price (in gold or a share of
the market value (the median of the last full scan or the release's prices) or the two-week average), how many to keep in your bags, how many to post at most and what to do
when the cheapest listing is under the floor; Post Group puts a group's items first in Sell's Up Next at those
prices, and My Auctions offers a grouped auction for cancel only when its repost would stay at or over the floor. Shopping List, with Professions loaded, lists
what your Shopping List and your alts' still need; a row clicked there shows its listings with Buy, and what you
buy there or in Blizzard's window counts on that character's list. Farm, Price Graph, Reagents and Ledger tabs, after Blizzard's Auctions tab and drawn like it,
dock The Market's own window in the panel's place; the same tab again or the window's X brings the panel
back. Shift + drag moves the auction house with whatever is docked. Away from it, `/market` (or
`/nfmarket`) or its key binding open that window, anywhere, with four tabs along the
bottom: Farm, the zones where your Herbalism and Mining gather the most, a zone's map with every herb
and vein priced, and a loop through it you can follow by waypoint (click nodes to loop only their items); Reagents, what each reagent in your
bags goes into, in every profession, and whether crafting it beats selling it; Price Graph, any item in
your scans, found by name or picked from your bags, with its median price each day over two weeks; and
Ledger, once Record Gold is on, every character's gold over time, what it sold, bought, earned and spent,
its auctions that came back, and each item it dealt in at the auction house with what it paid and got on average,
the profit on what it resold and how much of what it put up sold. With Crates & Writs on, a Writs tab joins them: every zone with Craftsman's Writs, what
is open there today and its price from your scans, and its continent's map with a marker for each; pick zones on
either, and Plan Zones plans every open writ in them, its way round drawn on the map. A zone's arrow, or picking it,
opens it to its writs with what each costs, and a writ's switch leaves it out of every plan;
writs whose customer is not known have a zone of their own. What
you gather is recorded, and what you really gather prices Farm's nodes. Bag Worth, once on, puts what your
bags would fetch on your bags, and item tooltips gain The Market's lines: your stack's worth, the
price over the past week, disenchanting, who makes it, what it crafts into and, if you ask, the best way
to sell it. A Compact style keeps only the auction, vendor and disenchant prices.
With Full Window on (off by default), The Market's window takes the auction house's place instead, with
every page as a tab along its bottom: Buy, Sell, My Auctions, Shopping List, Farm, Price Graph, Reagents and Ledger.
Its Buy searches the auction house itself, by name and category, beside the Watch List and Searches, and
lists what it finds; a row, a watched item or a Shopping List row picked there shows its listings with Buy
on them. Scan Prices sits in its title bar beside a button to Blizzard's window, which brings back the
panel for the rest of the visit, with a The Market button above Blizzard's window to go back.
Built on [`Shared/`](../Shared/README.md).

## Layout

```
NaowhForever_Market/
  NaowhForever_Market.toc   metadata, and Market.xml
  Market.xml         every file, in load order
  Market.lua         settings (ns.MarketSettings) and the module table (ns.Market)
  Constants.lua      the numbers several files share: the cut, timeouts, durations (Market.C)
  Houses.lua         the other auction house you can reach: its name, an item's price there and what selling there gains (Market.Houses)
  Bags.lua           what in your bags the auction house takes, one entry per item (Market.Bags)
  Listings.lua       one item's live listings, cheapest first (Market.Listings)
  Post.lua           posting from a click or key press, and the game's answer (Market.Post)
  Purchase.lua       buying a listing from a click: an item at its buyout, a commodity at the game's quote (Market.Purchase)
  Groups.lua         your groups of items and each one's posting rules, for the account (Market.Groups)
  Sell.lua           the sell queue, each item's price from its listings, what you posted (Market.Sell)
  Sales.lua          what you sold, from your sold auctions, per realm and faction (Market.Sales)
  Ledger.lua         what each character earns and spends, and its gold over time, from every change in its gold, and how much of each item it posts (Market.Ledger)
  Resale.lua         each item's auction house record from the Ledger: average buy and sell price, profit on what was resold, sell rate (Market.Resale)
  Auctions.lua       your auctions, each checked against the listings, and cancelling (Market.Auctions)
  History.lua        each item's median price per day and how many were listed, from your fast scans and the release's prices, two weeks of them, and the items whose price moved most (Market.History)
  Watch.lua          the items you watch for a price, and the chat line when one is at or under it (Market.Watch)
  Results.lua        what the auction house's last browse search found, however it was sent bar a price scan's, and more as you scroll (Market.Results)
  Sniper.lua         the whole auction house read again and again while Sniper runs, what is listed under your share of its median price or a vendor's price, and buying one with a press (Market.Sniper)
  Searches.lua       your searches in named lists and the last ones you ran, run in Blizzard's Buy tab, a list as a string to share, and Search All: every search of a list into one table (Market.Searches)
  Upgrades.lua       the gear in your scans that would make you stronger than what you wear, at or under your price (Market.Upgrades)
  Orders.lua         the Waylaid Crates and Craftsman's Writs, each with what it still costs to buy and fill from your scans, what you hold, and its gold per Favor or reputation (Market.Orders)
  Plan.lua           a plan to earn an amount of reputation or Favor, what it still needs bought, the writs left out of plans, and each run's log with what it cost and what the Coin Pouches paid (Market.Plan)
  Decisions.lua      scan medians, market warnings and buy, craft or farm comparisons
  Restock.lua        saved shopping targets and raid shortages
  SmartRestock.lua   supply coverage, alt stock and whole-batch crafting comparisons for the cart
  Repost.lua         review cancelled auctions and prepare returned items for sale
  UI/Cart.lua        grouped shopping needs, price limits and reviewed commodity quotes (Market.Cart)
  UI/Insights.lua    selling advice and crafting profit comparisons (Market.Insights)
  Shopper.lua        buying a plan's shopping list: each item's live listings, the next buy within a step of the cheapest, a second press when its price looks wrong or rose after a buy failed, and the buy (Market.Shopper)
  Route.lua          the way round a plan's hand-ins, nearest first, followed as a waypoint route, and the flight paths worth learning on it (Market.Route)
  Handin.lua         accepting a writ when you open it, and handing writs and sealed crates in when you talk to who takes them (Market.Handin)
  Writs.lua          the writ zones with what is open and its price, the zones picked, the writs you carry with where their goods are and their quests' time left, and the rank they bring (Market.Writs)
  Worth.lua          what your bags would fetch, their most valuable items, and the best way to sell an item (Market.Worth)
  Bank.lua           what your bank held when you last had it open, kept for each character, and what it would fetch (Market.Bank)
  Crafts.lua         your characters' known recipes priced at their best outlet, what your bags make, any recipe's cost, and its cost each day of the price history (Market.Crafts)
  Runs.lua           your gathering runs, what each node yields on average, and the pools you fish from (Market.Runs)
  Farm.lua           zones ranked for your skills, a zone's spots priced, and its loop (Market.Farm)
  Data/
    Fishing.lua      what each zone's water catches, and the fishing pools, from Tools/build/market_gather.py
    Writs.lua        the Craftsman's Writs each profession can fill, from Tools/build/market_writs.py
    Orders.lua       the Merchant's Favor each Waylaid Crate and the reputation each Craftsman's Writ gives, their quests, Coin Pouches and sides, and who takes them and where, from Tools/build/market_orders.py
  View/
    Style.lua        The Market's own look, over Shared/Style.lua (Market.Style)
    Spark.lua        an item's last two weeks of prices as a small line, for Farm and, with no label and its craft cost beside it, the Professions recipe (Market.Spark)
    Chart.lua        an item's median price each day as a chart you can hover for the day's price and how many were listed, with its craft cost each day under Craft Cost Line, for Price Graph, and in the full window Sell, Buy and Shopping List (Market.Chart)
    Finder.lua       an item list searched by name across your scans, and the Watch price box, for Buy, Shopping List and Price Graph (Market.Finder)
    Listed.lua       the listings of the item on Sell or the full window's Buy, where your price lands, Buy and Cancel on a row, and the Favorites star (Market.Listed)
    Quantity.lua     the chips over Sell's quantity box: 1, a number and All, kept as the default for that type of item (Market.Quantity)
    Browse.lua       the full window's auction house search beside Buy and Shopping List: name, category, results, and the picked item's listings (Market.Browse)
  UI/
    Window.lua       The Market's window: title bar, scan line, the Farm, Reagents and Price Graph pages, free or docked, or every page over the auction house; and the holders the pages move between it and the panel in (Market.Window)
    Farm.lua         the Farm page: the zone list, the zone's map, its loop and the picked item
    Writs.lua        the Writs page: the writ zones to pick, each opened to its writs with their prices and a switch to leave one out, a continent's map with their markers, Plan Zones and the plan's way round
    Handin.lua       the Writs to Hand In panel: the writs you carry, their time left, your reputation, Open Next and Route (Market.HandinPanel)
    Tabs.lua         a tab bar for the window and the panel, with Buy's, Sell's and My Auctions' counts after their labels (Market.Tabs)
    Sell.lua         the panel's Sell page: the item, its price against the listings, the post line, its listings, Up Next
    Auctions.lua     the panel's My Auctions page: your auctions, undercut first, a name filter, Cancel, Cancel Undercut and its key
    Reagents.lua     the Reagents page: Professions' Reagents list under a search
    Prices.lua       the Price Graph page: any item in your scans by name, from your bags, a writ filter, the movers or your watch list, and its price chart; opened on one item from elsewhere (ns.MarketShowPrices)
    Ledger.lua       the Ledger page: gold over time and what was earned and spent, the sales, purchases, other gold and failed auctions as lists, and Items: each auction house item's prices, profit and sell rate
    Sniper.lua       the Buy page's Sniper view: Start and Stop, the listings found with their share or vendor profit, and Buy for the picked one (Market.SniperView)
    Groups.lua       the Groups page: your groups, the picked one's rules and how old their Market Value is, its items, items to add from your bags, your scans or a link, and Post Group
    Searches.lua     the Buy page's Searches view: a saved list or Recent, run with a click, kept and edited from menus, or what Search All found (Market.SearchView)
    View/PriceCard.lua  live commodity prices, history and inventory on Buy
    Buy.lua          the Buy page: your Watch List with any item in your scans to add to it, your saved searches, Cheap Upgrades' gear, or Crates & Writs' Orders with its plan and runs, and in the full window Browse beside them
    Shopping.lua     the Shopping List page: yours and your alts' materials still to buy, counted when bought, and the picked one's listings with Buy
    Move.lua         Shift + drag moving Blizzard's auction house, and keeping it there (Market.Move)
    HouseTabs.lua    the Farm, Price Graph, Reagents and Ledger tabs under Blizzard's window, drawn as its own tabs (Market.HouseTabs)
    Dock.lua         the panel docked beside Blizzard's auction house, the tabs that dock the window there instead, or with Full Window on the window over it (Market.Dock)
    BagWorth.lua     the Bag Worth card on your bags, with your bank if you ask, and the numbers on their most valuable slots
    Tooltip.lua      The Market's lines on item tooltips
    Mail.lua         what a mail's attachments would fetch at auction, one line on the inbox's own tooltip
    Collect.lua      the Collect button beside the inbox: all mail, or only sold, bought or expired auctions
    SettingsPage.lua the settings page, declared as cards
```

## Why

- With the gamepad interface style on, Blizzard's own gamepad code drives the auction house, bags and mail
  windows, so what The Market puts on them steps aside (`Market.PanelsOn`): the panel, Full Window, Shift + drag,
  Bag Worth, Collect Mail and Cheap Upgrades. The rest is on its own window or on no window and still runs
  (`Market.On`): `/market` with Farm, Reagents, Price Graph and Ledger, tooltip lines, Record Gold, sales, gathering
  runs and watch alerts.
- Blizzard's auction house window is left as the game draws it by default. The Market used to cover it with
  its own window, until players said they wanted the game's window and its flow, with The Market's extras
  beside it; others missed the one big window, so Full Window brings it back as a setting, off by default.
  The panel is anchored to the right edge of Blizzard's window, top to bottom, on its strata and
  scale, so it follows wherever the panel manager places it; Blizzard's frames are never anchored to it.
- With the panel beside it, Blizzard's window is lifted to `HIGH` (`AH_STRATA`), the strata of The Market's
  and the Shopping List's free windows, so Shift + drag over unit frames and action bars keeps it on top. It
  gets its own strata back when The Market lets go of it, and under Full Window, which covers it one up.
- Blizzard's own windows (the character pane, the spellbook) stay `MEDIUM`, so while the panel manager has one
  shown in the slot beside the auction house (`GetUIPanel("right")`), Blizzard's window, the panel and the docked
  window go back to Blizzard's strata and whichever is clicked comes to the front. Our other `HIGH` windows (Bags,
  the profession window) stay above them until it closes. They are lifted again when it hides: the slot is not
  cleared when a window is hidden without the panel manager, so its `OnHide` is hooked too. The manager puts that
  window where the panel is docked, so it is moved past Blizzard's window, the panel or docked window and the
  Professions panels at the auction house's edge (`ns.AuctionSideRight`), if it fits on the screen (`Dock.Place`,
  after each placing). One the player moved, anchored elsewhere, is left where it is, and so is a protected one in
  combat. The panel-layout attributes (`extraWidth`) would make the manager leave the room itself, but writing
  them from an addon taints the panel manager.
- Our other windows (the profession window, the Bags) share that strata, so Blizzard's window, the panel and
  The Market's docked window come to the front together: the panel is toplevel like Blizzard's window, and a
  press or release on any of the three (`GLOBAL_MOUSE_DOWN`, `GLOBAL_MOUSE_UP`, listened for only while the
  auction house is open) raises all three on the next frame, after the game's own raise of the one clicked.
- Full Window fades Blizzard's window to alpha 0 rather than hiding it (hiding frames other Blizzard code lays
  out taints it), and The Market's window covers it from its top-left corner one strata up, at least its own
  size or Blizzard's window plus `BLIZZARD_TABS` (40) for the tabs under it, in its own scale, so nothing of
  Blizzard's faded window can take a click. It is anchored to Blizzard's window, so Shift + drag on it moves both.
  Blizzard's window is faded back in whenever The Market lets go of it: the Blizzard button, Full Window or The
  Market turned off, and leaving the auctioneer, including by the window's X or Escape, which close the auction
  house (`C_AuctionHouse.CloseAuctionHouse`) as Blizzard's own X would. The Blizzard button lasts the visit.
- Each page is built once, inside a holder frame (`Window.ShowPageIn`), and the holder is moved to whichever of
  the panel or the window shows the page, so Sell, Buy, My Auctions and Shopping List are the panel's own pages
  in the window, at the window's width. Only one shows a page at a time: the panel hides before the window covers
  Blizzard's, and the window before the panel comes back.
- In the full window Buy and Shopping List keep their panel-width column on the left, and Browse fills the rest.
  Browse sends its searches through Searches, the same path as the Searches view, so a search made there is in
  Recent and a saved search run from the Searches view lists in Browse: Results reads the browse results whoever
  sent them. A picked item's commodity status comes from `C_AuctionHouse.GetItemKeyInfo`, which can be nil until
  `ITEM_KEY_ITEM_INFO_RECEIVED`, so its listings wait for that. Its listings are Sell's (`Market.Listed`), given
  the picked item instead of Sell's; with no price of yours they have no "Your price" mark and a click takes no
  price. A commodity bought there from the Shopping List counts on the list of the row it was picked from, as one
  bought in Blizzard's buy dialog does beside the panel.
- A shift-clicked item link goes into Blizzard's search bar (`AuctionHouseFrame:SetSearchText`, from the chat
  link handler), which the full window hides, so Browse post-hooks it and searches for the name itself.
- Browse builds only the rows in view and moves them as you scroll: a category can find thousands of items, and a
  row frame for each froze the game. Every item found answers with its own `ITEM_KEY_ITEM_INFO_RECEIVED`,
  hundreds in a frame, so they repaint the rows in view once on the next frame, and sort again only under the
  Item column. QoL's page by page price scan is a browse of the whole auction house, not a search of yours, so
  Results leaves it out (`ns.AuctionScanBrowsed`) and clears the list when one starts: the game's browse results
  are the scan's from then until the next search, and scrolling asks for no more of them.
- Docked, the panel and the window are raised to the top of that strata each time they dock. Left at their
  default frame level, they tied with other addons' on-screen frames on `MEDIUM` (a guide's arrow and
  quest-item button), which could draw over them.
- The panel's X closes only the panel, and nothing is left above Blizzard's window to bring it back: the next
  visit opens it again, and so does putting away a window docked by the tabs below.
- Farm, Price Graph and Reagents are tabs along the bottom of Blizzard's window, one row after its last tab
  (`AuctionsTab`, or the last tab another addon added through LibAHTab, read as QoL reads it), parented to it so
  they show and hide with it. QoL's Scan Prices follows them (`ns.MarketAuctionTabs`). They are The Market's own
  plain buttons, never made from Blizzard's tab templates: `PanelTabButtonTemplate` puts each button in its
  parent's `Tabs` list (`parentArray`) and runs Blizzard's tab code on it. Nothing of Blizzard's is written to or
  called: no `PanelTemplates_*`, no `SetScript`, no field on its frames.
- An addon with its own auction window can keep Blizzard's shown but shrunk away (TradeSkillMaster's TSM tab;
  see `Shared/README.md`). The panel, a docked window and Full Window step aside while `ns.AuctionHouseShown` is
  false and come back a frame after it is true again, once the other addon has put Blizzard's window back where it
  was, so the panel's width is measured beside it. TSM's tab is made through LibAHTab, so the tabs follow it.
- They look like Blizzard's tabs beside them by copying, each time the auction house shows and again a frame
  later (a skin restyles on the same show), what Blizzard's last tab reads back: its height and frame level, the
  seam between its tabs, its idle and picked label offsets, and its font objects (normal, highlight on hover,
  disabled for the picked tab, as `PanelTemplates_SelectTab` sets it). When its art is the stock art, each of its
  nine pieces (idle, active and highlight left, middle and right) is copied with its atlas, alpha, blend mode,
  tiling and anchors. When a skin has emptied that art (EllesmereUI's flat tabs), the skin's own label is found
  as the tab's other font string with the same text, and its font, idle and picked colours and shadow are
  copied; the block under it and the line under the picked tab are drawn, since a texture cannot hand its
  colour back (there is no getter for `SetColorTexture`): `SKIN_FILL_RGB` is EllesmereUI's dark tab fill and the
  line is the house accent. A skin's hover wash is left out, as EllesmereUI has none on these tabs.
- A tab is `MIN_W` (70) wide or its label plus `TEXT_PAD` (40), as Blizzard sizes the auction house tabs
  (`TAB_SIDES_PADDING` 20 plus its own padding 20, at least 70).
- The picked tab is the page docked; with the panel showing none is picked. Clicking a tab docks The Market's
  window right of Blizzard's on that page (`Window.DockTo`) and hides the panel; the picked tab again, or the
  window's X, closes it and the panel comes back, even after its own X. Which tab was docked is not kept: each
  visit opens on the panel. Docked, the window's own tabs move the picked tab.
- Docked, the window runs from the top to the bottom of Blizzard's window, on its strata, and is as wide as the
  screen leaves to the right of it, worked out in screen pixels from both frames' effective scales, never wider
  than its page's width and never narrower than `DOCK_MIN_W` (700), the width its pages still lay out in.
  Below that (a 16:9 screen at the default scale leaves about 540) it stays 700 and, clamped to the screen,
  overlaps Blizzard's window rather than running off the edge: while docked its clamp insets are zero, as
  a free window's let most of it leave the screen. With the Forever look the window's frame draws its
  title bar and sides outside it (`FOREVER_TITLE_H`, `FOREVER_SIDE`), so the window is set in by them and the frame
  stays within Blizzard's window's height. The width is worked out again after a Shift +
  drag and each time the panel manager places Blizzard's window (`Window.FitDock`), and the page redraws when it
  changes. Put away, the window goes back to its own spot, size and strata, so `/market`, the key binding and the
  options menu open it free as before; opening it that way while it is docked puts it back free.
- A page's width is its `WIDTH`, or `WINDOW_W` (1144) without one, set again on each tab. Farm's is its zone list
  plus `STRIP_FULL_W` (680) of map pane, so the strip keeps its full layout without empty space either side of a
  map that its height limits. Full Window keeps one size for every page.
- At 700 wide Farm's picked-item strip has no room for its two weeks of prices: below `STRIP_FULL_W` (680) of map
  pane it drops that line and the "at your last scan" note, narrows its numbers to `KV_NARROW_W` (130) and cuts the
  item's name short. Price Graph's list is `LIST_W` (280) and its buttons `BUTTON_W` (100), so its Watch row, with
  Stop Watching, fits beside it; Reagents' description wraps beside its search.
- Shift + left-drag on Blizzard's window, the panel or the docked window moves Blizzard's window (`StartMoving`),
  and what is docked with it, since it is anchored to it. Blizzard's window has no drag or mouse scripts of its
  own: The Market registers its left-button drag and adds `OnDragStart` and `OnDragStop` with `HookScript`.
  After a drag `SetUserPlaced(false)` keeps the game's layout cache out of it, and the spot is kept account-wide
  (`marketAuctionHouse`: point, relative point, x and y on UIParent). Blizzard's window is clamped to the
  screen from then on, so a spot saved at another resolution or scale cannot lose it.
- The panel manager anchors the doublewide auction house again on every pass, inside `ShowUIPanel`,
  `HideUIPanel` and `UpdateUIPanelPositions` (each sets an attribute on its delegate, whose handler places the
  panels before the call returns), so a post-hook on each puts it back on the kept spot. Blizzard's window holds
  no secure templates, so placing it is not blocked in combat. Leaving the auctioneer mid-drag ends the drag.
  With The Market off the hooks return at once; they and the drag registration stay until a reload.
- The Market's window opens where you last dragged it (`marketWindow`, placed by the shared
  `Parts.Place`), one strata up (`HIGH`), at an auctioneer or away from one. A scan finishing redraws
  the page shown in it and in the panel.
- While the panel or the docked window shows, `ns.MarketAuctionWindow` hands it to Professions, whose panels at
  the auction house (Search Favorites AH, Disenchant Deals, the Shopping List) then sit to its right instead of on
  top of it; The Market tells it each time either shows or hides (`ns.AuctionWindowChanged`).
- Buy, Sell, My Auctions and Shopping List belong at the auction house, so they live only in the panel; the window
  has the pages that work anywhere.
- The panel's tab counts follow their labels (an optional `note` of `Parts.Tabs`), measured with them: four tabs
  in 360 pixels leave no room for a count at a tab's edge. With one-digit counts on Buy and My Auctions and two on
  Sell the four still fit whole on both looks; a longer count shortens the widest label first.
- Sell and My Auctions both read one item's listings at a time (`Market.Listings`), so only the tab shown
  searches; the other stops when you leave it.
- The panel is `DOCK_W` (380) wide: Blizzard's window is 800 wide and sits at the left of the screen, so
  the panel fits beside it on a 16:9 screen at the default UI scale. Its pages drop the old full-size
  Sell page's chart for that; the chart moved to Price Graph. The listings ladder came back as the short
  list under Sell's form (below).
- Full Window has the height the panel lacks, so the chart is back there: on Sell under the listings, to the
  bottom of the left column, and on Buy and Shopping List `CHART_W` (280) wide beside the picked item's
  listings. Sell shows it only in the full window, not whenever the page is tall enough: at the widened
  panel's height it would come and go between items as Starting Bid and Last post rows show.
- With the Forever look, only about 27 of a rail row's 36 pixels of art are visible. A page name in the
  heading font with that note under it is as tall as that and sat high, so the name ran over the top
  edge. Those rows are `FOREVER_ROW_H` (48) tall, and the two lines sit `FOREVER_DROP` (3) lower.
- Post With Keys and Bag Worth start off: Space posted an item without meaning to, and Bag Worth's numbers
  on their slots puzzled them. With Post With Keys off the panel takes no keys at all.
- A right-click on a bag item at the auction house goes to Blizzard's `SetPostItem`. The Market hooks
  it and picks that item on the panel's Sell page; Blizzard's own Sell tab takes it too. Blizzard's tab
  locks the item with `C_Item.LockItem`, and Sell passes over locked slots, so the hook unlocks it.
  Blizzard's auction house code never reads that lock.
  With the Sell tab showing, Blizzard's bag click sends empty slots to `SetPostItem` too, so the hook passes
  over a location with no item in it.
- A left-click on an Up Next row, with the panel showing, goes to `SetPostItem` the same way, so Blizzard's Sell tab
  shows the item and its listings beside the panel (Robin asked for this), and a click on the same row again searches
  both again. Blizzard's tab sends its own search inside `SetPostItem`, before the hook; The Market's follows on
  `AUCTION_HOUSE_THROTTLED_SYSTEM_READY` as usual, and is kept: it asks for your own listings apart
  (`separateOwnerItems`), which Blizzard's sell search does not. Being for the same item, its answer fills Blizzard's
  list too. With Full Window on Blizzard's window is faded and covered, so a click only picks the item on Sell.
- Blizzard's Sell tab doesn't watch the bags. Once The Market posts from the stack it holds, its quantity
  can be more than is left, `CalculateCommodityDeposit` returns nil, and its `CanPostItem` errors comparing
  it. So a post clears Blizzard's tab with `ClearPostItem` when it holds the same item, as Blizzard does
  after its own post.
- `PostCommodity`, `PostItem` and their Confirm calls need a hardware event, so a post only ever runs
  from the Post button or from Space in the panel's OnKeyDown. The key is claimed with
  `SetPropagateKeyboardInput(false)` only for that press, out of combat, as the Dungeon Journal does.
- Ask Before a Bad Post starts on, unlike other new settings: it is a safety net that acts only on a post
  that loses gold, and a mistyped price cannot be taken back once someone buys it. A post at or over the
  price The Market suggests is not asked about for being under the going price, unless Undercut is One
  Silver or Fixed Amount: those can take most of a cheap item's price, where a step, a match or a percent
  you chose cannot.
- It asks when the price for one, after the cut, is no more than a vendor pays (the For a Vendor rule), or
  when a price under The Market's suggestion is under a share of the going price: the cheapest listing that
  is not yours, or your last scan's price when nobody is selling. The share is `ASK_SHARE_CHEAP` (70%) of a
  going price under `ASK_CHEAP` (1 gold), `ASK_SHARE_MID` (50%) up to `ASK_DEAR` (50 gold) and
  `ASK_SHARE_DEAR` (30%) over it. Cheap items have many listings close together, so a price well under
  them is a slip; an expensive item often has one or two listings far apart and is undercut hard on
  purpose. A dropped digit is a tenth of the price, under every share.
- It asks with `ns.Confirm`, whose Yes runs the post inside its own click, so `PostItem` and
  `PostCommodity` still have their hardware event. The post runs before the confirm hides (its `acceptFirst`),
  for Enter too: Forever blocks a restricted call once the clicked button is hidden, as the Buy prompt found
  with `StartCommoditiesPurchase`, and a blocked post sat on Posting until `POST_TIMEOUT`. It posts the item,
  count and price it asked about, even if the form changed behind it. With Post With Keys on, Space opens it
  and Enter accepts it from the panel's OnKeyDown: the confirm passes keys on, and the panel claims Enter for
  that press. Space, S, Up and Down are claimed and do nothing while it asks. Escape, Cancel or leaving Sell
  closes it unposted.
- A post's duration is the index `PostItem` and `PostCommodity` take, 1 to 3, labelled with the game's
  own `AUCTION_DURATION_ONE` to `_THREE` as Blizzard's sell frame does. On Forever they read 2, 8 and
  24 Hours, not retail's 12, 24 and 48. Until you pick one it is the default of Blizzard's own
  `auctionHouseDurationDropdown` CVar (2, 8 Hours, on Forever).
- When the game asks to confirm a post (`needsConfirmation`), it shows Blizzard's own
  `AUCTION_HOUSE_POST_WARNING`, whose Accept confirms only Blizzard's pending post. The Market hooks
  that dialog's OnAccept with `hooksecurefunc`: the hook runs inside the same click, so it can confirm
  ours. Closing the dialog without Accept counts as not posted, and so does `AUCTION_HOUSE_POST_ERROR` while
  it waits: the confirm has no timeout, so an error left unanswered would hold Posting.
- A commodity searches with `SendSearchQuery` sorted by price, an item by buyout then bid, as
  Blizzard's sell frame does; equipment searches with `SendSellSearchQuery` and its item level and
  suffix cleared, so similar items compare.
- Searches and posts wait for `IsThrottledMessageSystemReady`; a search that waited goes on
  `AUCTION_HOUSE_THROTTLED_SYSTEM_READY`. The Post button follows the throttle as Blizzard's sell frame
  does, checked again on that event and `AUCTION_HOUSE_THROTTLED_MESSAGE_SENT`: the listings can arrive
  before the throttle frees, and nothing else redraws the page then.
  A search with no answer in `SEARCH_TIMEOUT` seconds, or a
  post in `POST_TIMEOUT`, frees the page instead of holding it. A post of several items restarts
  `POST_TIMEOUT` with each auction the game makes, so a long one is not given up while it posts.
- When a scan finishes, the Sell page reads your bags again (`Page.Refresh`), so Up Next takes the new
  prices and order.
- A right-click on an Up Next row opens a menu (`ns.ContextMenu`) with Favourite and Hide from Sell; a
  left-click still picks the item, and a right-click on a bag item still goes to Blizzard's `SetPostItem`.
  Both marks are the account's, by item ID (`marketSellFavourites`, `marketSellHidden`), so an alt's bags
  sort the same and every suffix of a piece of gear is marked at once. An item has one mark at most:
  hiding a favourite, or making a hidden item a favourite, drops the other.
- A favourite lists before every other item to post, with a gold star on its icon; one a vendor pays more
  for stays under For a Vendor. A hidden item is left out of Up Next, Skip, the first item picked, the tab's
  count and the totals, and is listed under Hidden at the bottom, folded until its head is clicked (each
  visit starts folded); its row's menu shows it again. A hidden item can still be picked there, or by a
  right-click in your bags, and posted. Bag Worth and tooltips never read the marks.
- The price steps a copper, or a silver where `C_AuctionHouse.SupportsCopperValues()` is false, and is
  never under one step. Your own cheapest listing is matched, never undercut.
- Items take copper as commodities do. From 2026-11-09 (#1009) to 2026-11-20 items were kept to whole
  silver after a report of "Internal auction error" on gear, but that cause was never reproduced: Blizzard's
  Forever item sell frame shows copper and posts the price as typed, and gear is listed at prices like
  2s 55c (Rokun, 2026-11-19). Blizzard's "AH prices must be in silver increments" comment is only on its
  default price. Without copper on the auction house everything still steps a silver.
- Selling's Undercut sets how far under the cheapest listing that is not yours the price goes: nothing
  (Match the Cheapest, the default), a step (Smallest Step), a silver (One Silver: 100 copper, the same
  as a step where the auction house takes no copper), a percent or a fixed amount. Up and Down step to the same distance under each
  listing; one that is all yours is matched. A price that lands on the cheapest listing, chosen or
  because a step under it would go under one step, says it matches.
- Where the auction house takes no copper, Match the Cheapest on a listing that is not on whole silver
  (2s 15c) goes down to the silver (2s), the nearest price that can post and is not over it, and the line
  under the price says items post in whole silver rather than calling it an undercut (Blaksheep, 2026-11-16).
- Match the Cheapest became the default on 2026-11-18, as undercutting is heard not to matter on Forever's
  auction house (totkeks). Smallest Step was the default before; a choice you saved is kept.
- The price The Market suggests passes over a few listings far under the rest, as people often list one
  item well under everyone else: listings of others that come before a jump to a price they are under
  `OUTLIER_SHARE` (70%) of, as long as together they are no more than `OUTLIER_QUANTITY` (a tenth) of the
  others' quantity listed, or one item. The line under the price says how many it passed over. Ask Before a
  Bad Post weighs a price against that listing too. Up, Down and a click on a listing still reach the ones
  passed over. Robin asked for this.
- Percent goes Undercut Percent (`undercutPercent`, 1 to 50, 5 until changed) of each listing's own price
  under it, rounded down, and never less than one step; Fixed Amount goes Undercut Amount
  (`undercutAmount`, saved in copper, set in whole silver from 1 to 500) under it. Both go through the same
  rounding as the other choices, down to the item's step, so no price goes under one step; your own
  cheapest listing is still matched.
- Starting Bid (`startingBid`, off) adds a bid box to Sell for an item that is not a commodity, with
  copper when its price box has it. It is the bid for one item, `PostItem`'s fourth argument, before the
  buyout, and the same bid answers the game's own confirm (`ConfirmPostItem`). Blank or zero posts a buyout
  only, as before; a commodity has no bid (`PostCommodity` takes none). The bid has to be under the price:
  Blizzard's sell frame refuses a buyout at or under the bid, so Post is greyed and the line under it reads
  the game's own `AUCTION_HOUSE_SELL_FRAME_ERROR_BUYOUT`. A bid is kept for one post of the item, and
  Ask Before a Bad Post does not weigh it: a bid is meant to start low.
- A post is kept when the game answers that it made the auction (`Post.onDone` with `ok`), never when it
  is sent: a refused or unanswered post is no past post. `Post` hands back the item ID and duration it
  sent, since the bag entry can be gone by then.
- Past posts are the account's, per realm and faction as sales are (`marketPosts`, through
  `Market.HouseData`), by item ID: `POSTS_KEEP` (10) an item, newest first, and `POSTS_ITEMS` (500) items,
  the item posted longest ago going first, checked only when an item gets its first line. A post with the
  same price, quantity and duration as a kept one is that line again, dated now and moved to the top, so
  reposting the same stack every day does not push the others out. A line is one string,
  "price:quantity:duration:time", read with one `match` for the item in front of you.
- Sell shows the last one under the post line as a link, "Last post: 2g 10s x20 (3 days ago)", and a click
  takes its price as a price set by hand, so Ask Before a Bad Post still weighs it. With more than one,
  All N on the right opens a menu (`ns.ContextMenu`) of every line with its duration, and picking one
  takes that price. One line and a menu, not a list of ten: every row added to Sell's top part is a row
  less of Up Next. The row shows only for an item with a past post, and the top part grows by it.
- The bid box is a row of its own between the price and the duration, shown only while it applies, and
  Sell's top part grows by that row: beside the price, the quantity and its "of N" there are under 100 of
  the panel's 360 pixels left, and the box is 160 wide.
- With no listings and no scan price, an item is priced at its vendor price times
  `DEFAULT_AUCTION_PRICE_MULTIPLIER`, to the copper. Blizzard's sell frame rounds that up to a silver; no
  price of ours is rounded up.
- Prices and totals on Sell, My Auctions and Bag Worth are shown to the copper. Only Farm's "about ... an
  hour" rates, which are estimates, are rounded to their largest coin.
- An item is the vendor's when a vendor pays at least what it makes on the auction house after the 5%
  cut (`AH_CUT`).
- The scan prices that order the queue come from QoL's Auction Prices (`ns.AuctionPrice`). Its Scan
  Prices button is on Blizzard's window, and a scan finishing redraws The Market (`ns.MarketRefresh`).
- Items the client has not loaded have an unknown commodity status; they are asked for and the queue
  is read again when they arrive.
- My Auctions asks for your auctions (`QueryOwnedAuctions`) each time it opens and after each cancel
  (`AUCTION_CANCELED`), then checks one item at a time through the same listings search as Sell, so the
  throttle is never flooded. A commodity is checked once by item ID for all your auctions of it; any
  other item by its own item key, item level and suffix included. An auction's price is
  `buyoutAmount`, read as the price for one, as Blizzard's auctions list shows it.
- An auction is undercut when the cheapest listing that is not yours is under its price. Under
  `UNDERCUT_SMALL` (3%) it shows the amount in warning orange, more in red as a percent. An item
  (not a commodity) that someone else lists at exactly your price shows as Last in green when yours was
  posted after every one of theirs at that price, and as Matched in orange when one of theirs came after
  yours. Matched is cancelled with the undercut ones (Cancel Undercut, its count, the key and the tab's
  orange count), so you can post again; Last is not. Which was posted later is read from the auction IDs:
  a higher `auctionID` is taken as posted later. Neither Blizzard's API documentation nor its UI says
  so, and nothing else tells: other sellers' item results have only a time-left band, which also depends
  on the duration they chose, and equal buyouts come back in no stated order. Each price row of an item's
  listings keeps the highest `auctionID` of the auctions at that price that are not yours (`newest`).
  A commodity is never Last or Matched: its listings are one row per price, with no single auction to
  compare, and others at your price already count as ahead of you.
- `CancelAuction` needs a hardware event: each Cancel and each Cancel Undercut press cancels one
  auction. A row's Cancel asks first with `ns.Confirm`, whose Yes is the click that cancels. Cancel
  Undercut does not ask: its label says what it does and it cancels one per press. An auction once
  cancelled is not offered again until your auctions are read back, so a quick second press moves on.
  A check's answer is kept under the item it was asked for, since the auctions are read again (and
  their tables reused) whenever the game sends them. Cancelled items come
  back by mail, so a cancelled auction cannot be posted again from here.
- Groups are the account's, in two tables of `ns.AccountSettings()`, so mailing and banking by group can
  read the same ones later. `marketGroups` is keyed by group name, each a rule:
  `{ floor, floorFrom, normal, normalFrom, ceiling, ceilingFrom, keep, most, under }`. A price's `From` is
  `"gold"` (the price is copper) or `"market"` or `"average"` (the price is a percent of QoL's median,
  `ns.AuctionMedianList()`, or of `History.Average` over `HISTORY_DAYS`); 0 is no price. `Price` returns nil and
  true for a percent whose source has no price yet. The market value is the median, not `ns.AuctionPrice`: that
  is the lowest buyout seen, which every search lowers, Sell's own listings search and your own posts
  included, so a floor or ceiling taken from it was a share of the very listing it was checked against and
  never fired. The median comes only from a full scan or the release's prices. `keep` and `most` are counts, 0 for none; `under` is `"skip"`, `"floor"` or `"normal"`.
  `marketGroupItems` maps item ID to group name, so an item is in one group at most and a rename moves
  every item with it. Names are the keys.
- Other files use `Market.Groups`: `List()` (a new array of names, sorted as the page lists them), `Of(itemID)`
  (its group name or nil), `Items(name)` (a new array of item IDs, empty for none; a table passed second is
  wiped and filled instead), `Get(name)` (the rule table), `MarketAge(name, itemID)` (seconds since the median a
  percent of the market value reads, nil for a rule with none or an item with no median; the Groups page leaves out
  the item), `Stale(name, itemID)` (that age in whole days once it is past `STALE_DAYS`), and `OnChange(fn)`, The Market's own listener list
  as `Plan.OnChange` and `Shopper.OnChange` have it, called when a group is made, renamed or deleted or an
  item is added or removed. Rule edits do not call it: they change no membership. A rename passes the old
  and new names and a delete the old one, so Sell's Post Group follows the group or ends with it.
- A grouped item on Sell is priced as any other (one step under the cheapest that is not yours, or matching
  it), then held to its rules: under the floor it posts at the floor, at the normal price or not at all, as
  `under` says; over the ceiling at the normal price, or the ceiling with none; with nobody selling, at the
  normal price, or your last scan's price with none. No path posts under the floor: a normal price, ceiling or
  scan price under it posts at the floor instead. A floor that is a percent of a source with no price for the
  item (Auction Prices off, never scanned, no history) holds the item rather than posting it with no floor,
  until a price is typed by hand. So does any percent of the market value when the median is over a week old
  (`STALE_DAYS`): nothing caps its age, since a page by page scan never refreshes it and Scan on Opening is off
  by default, and a market that has moved since would put the floor, ceiling and normal price in the wrong
  place. Its age is `ns.AuctionMedianList()`'s time: your fast scan's, or the release's prices', which is
  when Blizzard last updated them. Rules in gold alone ignore it. The floor rounds up to the next price that can post, so it is never undercut. Keep in Bags and
  Post at Most cap its quantity, Post at Most counting what this visit already posted (`Sell.Posted`); an item
  with nothing left to post is held. The rules apply whenever a grouped item is posted, not only from Post Group.
- Post Group checks a group's items one at a time as Up Next reaches them, through Sell's own listings search,
  rather than searching them all first: Sell already searches one item at a time and Blizzard throttles
  searches. An item its floor says not to post is held the moment its listings come back and Up Next moves
  on; held items list under Held by Group Rules, and one picked from there stays, with Post off, until a price
  is typed by hand. The group and what it held last until you leave the auction house (`Sell.Reset`), except
  holds for a missing or stale Market Value, which a fast scan that writes new medians releases
  (`Sell.PricesChanged`, through `ns.MarketMediansChanged`). Not in `Sell.Read` or `ns.MarketRefresh`: those run
  on every bag update and every update of another price source, which Sell's own searches can cause, so the
  item would be released, searched and held again, spending the auction house's search budget.
- My Auctions shows a grouped auction that is undercut or Matched as Below floor, and leaves it out of Cancel
  Undercut, when the price Sell would repost it at (`Sell.Repost`, the cheapest that is not yours less your
  Undercut) is under the group's floor: cancelling it would only post it lower than you allow. A floor with no
  price to work from leaves it out of Cancel Undercut too, as No price for its floor.
- The Groups page adds an item by link through a post-hook on `ChatFrameUtil.InsertLink`, as Professions'
  shopping window does, installed the first time the page shows: a shift-click while its box has focus fills it.
- An owned auction's item key info (`GetItemKeyInfo`) can be missing until
  `ITEM_KEY_ITEM_INFO_RECEIVED`; until then it shows as Checking and is checked when it arrives.
- Price history keeps each item's median price per day from QoL's medians (`ns.AuctionMedianList`), for
  `HISTORY_DAYS` (14) days per realm and faction, in the account's `marketHistory`. The median is weighted
  by quantity over every buyout listed, so one cheap single listed for an hour no longer sets the day, as
  the lowest price did. Only a fast scan and the release's prices see every listing, so only they have one;
  a page by page scan and the prices QoL keeps as you go (`ns.MarketPricesSeen`) leave the history alone,
  and the latter only tell Bag Worth, Crafts and Farm to read again, with nothing redrawn, since the Sell
  page's own listings are among them. It is written when a scan finishes (`ns.MarketRefresh`) and at
  login, so a scan taken while The Market was off is kept the next time it is on. A scan or the release's
  prices are recorded once each (`house.recorded`), into the day they are from, and the day's last one
  wins. History saved before this holds lowest prices, which age out with their days. A day is a UTC day.
  Today is a table, since each scan replaces its prices; a past
  day is packed into one string (",id:price,id:price,"), read with one `match` per lookup, which
  roughly halves what thousands of items take in saved data and loads far faster than a table.
- Each day also keeps how many of the item were listed, where QoL knows it (`ns.AuctionListed`): the count
  QoL had when the day's last median was recorded, since it says what was up for sale. Today's
  counts are a table beside today's prices (`listed`, by day); a past day's go into its string as a third
  field (",id:price:count,"), left out where there was none. One `match` still reads a day, with or without
  the count, so history saved before the counts reads as before, with no counts, and nothing is rewritten.
  It adds about three characters an item a day to the saved data. A count is the items for sale after a page
  by page scan or a sighting, and the auctions after a fast scan or from the release's prices, as QoL keeps it.
- A price change compares today's median with the oldest day within `CHANGE_DAYS` (7) that has one, and
  says how many days back that is: with a scan only yesterday it reads "Since yesterday", never "7 days".
- The price chart on Price Graph draws that history: a point for each day with a price, joined across
  days without one, between the lowest and highest price of the two weeks, with the same change the
  tooltip shows. A price that never moved is one line across the middle. It keeps a point a day, not one
  a scan: a full scan prices thousands of items, and one allowed every 15 minutes would fill the saved
  data. Its right edge is the day of the last scan or release prices, so each day is named from the real
  today back and a last scan two days old never reads "Today". An axis price of a gold or more drops its
  copper to fit `PLOT_LEFT`. The hover runs an OnUpdate only while the mouse is over the plot, and names
  the nearest day that has a price, with "N listed" under the price on a day whose count is known. The
  count is on the hover alone: a second line under the prices needs a scale of its own, on a chart that is
  about price.
- Craft Cost Line (`chartCost`, off) draws, beside an item's price, what it cost to craft each day
  (`Crafts.CostSeries`): each reagent at its median that day from the price history, or a vendor's price
  where one is known and cheaper, as `Shopping.BuyPrice` picks today; the sum is per item made, so it
  sits on the same scale as the price. A day missing any auction reagent's price has no cost: a guess
  from another day would draw a margin that never was. The recipe is the first in the game data that
  makes the item, as Craft Costs' tooltip uses; Professions passes the chosen recipe's spell instead.
  Reagents you make yourself are priced as bought, since the history has no day's craft of them. The
  line is light blue (`COST_RGB`), not the theme's accent, which is orange in one theme, next to the gold
  price. The hover adds the day's cost and the profit after the cut, from that day's price.
- `ns.MarketShowPrices(itemID)` opens the window on Price Graph with that item, for Professions' Alt-click:
  back on Items and All Items, its name typed in the search, so the item is picked in the list it is in,
  and its chart drawn even when it is not in your scans. It does nothing while The Market is off.
- Price Graph finds an item by name among the items in your scans (`ns.AuctionPriceList`), from
  `MIN_LETTERS` (2) letters typed, and only among the items the client already holds data for
  (`C_Item.IsItemDataCachedByID`): asking for thousands of names at once would flood the game with
  item loads. It lists at most `MAX_RESULTS` (50). With nothing typed it lists the items in your bags
  that have a scan price, most valuable first. With Include Bank on it adds the bank as Bank last kept it
  (`Bank.Items()`, unbound items only, each counted with what the bags hold of it) under "In your bags or
  bank"; with it off no bank is kept, so there is none to list.
- Price Graph's filter beside the search lists only Craftsman's Writs: every one in your scans, or the ones a
  profession fills, named by the client (`GetTradeSkillDisplayName`). A writ's profession is the one that
  crafts what it asks for: `Tools/build/market_writs.py` reads each writ quest's asked-for item from the
  quest catalog and finds the recipe that makes it in Professions' recipe data, so the addon reads IDs
  only. An item two professions craft (the Gordok Ogre Suit) lists its writ under both. Typing searches
  within the filter. The writs' item data is asked for when a filter is first picked, about 150 items
  rather than thousands, and the list redraws as it arrives. The filter is not saved.
- Bag Worth counts an item at what it makes on the auction house after the cut when that beats its
  vendor price, and at the vendor price otherwise; bound items count at the vendor price. Its card sits
  above the combined bags or EllesmereUI's bags, and left of the backpack when bags open one by one,
  so it never covers a bag. It is parented to the bag it sits on, so it shows and hides with it.
- The numbers go on the first slot holding each of the `WORTH_TOP` (5) most valuable items, through
  `Shared/Game/Bags.lua` as Scrap Marker's marks do: after the game's `UpdateItems`, and EllesmereUI's
  overlay icons.
- Crafts reads the recipes Professions saves for each character (`profMakes`, through
  `Shopping.Makes` and `Shopping.MakesOf`) when its window opens, so a profession shows once it has been
  opened on that character. Alts come from The Market's own list (`marketCharacters`), noted at login
  with The Market on, and only those on this realm and faction, who could be mailed the materials.
  A recipe two characters know is listed once, as yours.
- A craft sells for what its output fetches at its best outlet, times what it makes. Its gain is that less
  what its materials would fetch sold as they are (their auction price after the cut or their vendor
  price, whichever is more); its profit is that less what they cost to buy (`Shopping.BuyPrice`).
  Materials a vendor sells (`Shopping.VendorPrice`) count at their price and never limit how many your
  bags make. Outputs with neither a scan price nor a disenchant value are left out.
- An output has three outlets: the auction house (its scan price after the cut), disenchanting and a
  vendor (its sell price). `Crafts.Outlet` takes the one that pays most. A vendor wins a tie with the
  auction house, as on Sell; the auction house wins a tie with disenchanting, which is an average and
  needs an enchanter.
- Disenchanting is priced as the tooltip's Disenchant line is: Professions' `DisenchantValues` expected
  value after the cut, for the equipment it takes, read only when Professions is loaded and a full price
  list is there (`ns.AuctionPriceList`). It does not check anyone's Enchanting skill, as Disenchant
  Deals' Profit does not by default.
- A vendor price alone does not list a craft: every item has one, so every recipe would list before a
  scan.
- The Disenchant view lists the crafts best disenchanted, by profit, since a shuffle buys its
  materials. The tooltip's Made by and Crafts into lines name the outlet when it is not the auction
  house, so a profit from disenchanting is not read as a sale.
- Each row's From Bags is what that recipe alone could make. The total on top shares your bags out:
  recipes are taken best gain a craft first, each using up the materials it makes from, so two
  recipes that need the same cloth never count it twice.
- Crafts reads its recipes when the page shows after a scan or a bag change (`Crafts.Changed`), not on
  every draw.
- Add to Queue goes to Professions' Craft Queue with `CraftQueue.AddWithShopping`, as its own Add does,
  only for your own recipes and while its Craft Queue is on.
- An alt's row has Add to List instead, while Professions' Shopping List is on: the Craft Queue is for
  crafting, which the alt does, but a bank character can buy the alt's materials. It goes through
  `Shopping.Add`, one craft a click as the profession window's Add to List starts at. It reads the recipe's
  materials live first, as the Craft Queue does, and falls back to the ones the alt saved (`need`) when this
  character cannot read a recipe it does not know. The button shows only when the craft leaves something to
  buy (`Shopping.HasNeeds`). Away from an auctioneer it opens the Shopping List; at one the list already
  shows beside the auction house.
- The Reagents page is Professions' own Reagents list (`P.ReagentList`), so both say the same; without
  Professions loaded and on, it says to turn it on. It names an alt from The Market's list
  (`marketCharacters`) when that alt is on this realm and faction.
- Farm reads where herbs and veins grow from Glimmer's map (`ns.GlimmerSpots`, unpacked by
  `Glimmer.Spots.Load`, which waits out combat), its nodes (`Glimmer.NODES`) and the ones you gathered
  (`Glimmer.Spots.Gathered`); a node's item is Professions' (`GatherNodes`, by the node's English name,
  as Glimmer's names are). Both are read only when loaded: QoL's files load with Glimmer switched off,
  so Farm works without Glimmer's own pins.
- A node is priced at its item's scan price after the cut, times `YIELD` (2 for a herb, 1.5 for a vein).
  Your skill is Glimmer's (`Target.Skill`): a node you cannot gather yet is drawn faded behind a filter
  and left off the loop. Plan at max skill (`farmPlan`) ranks and loops every node as if each skill
  were maxed, so a player can compare professions before learning one; its nodes stay faded and marked
  Requires, since you still cannot gather them.
- Right-clicking a herb or vein pin hides its item (`marketFarmHidden`, account-wide like Sell's
  hidden list): its spots leave the map, the loop and the zone's estimate. A zone with a recorded run
  keeps ranking by what you made there. Hidden (n) under the filters lists them to show again. Camps
  and pools cannot be hidden: a camp's item is its most valuable drop at the last scan, which moves
  with prices, and a pool's is only the zone's best catch.
- The loop is a nearest-neighbour tour of the zone's spots you can gather, starting at the one nearest
  you when you are in the zone, on its own map ID or one `Shared.Places.SameMap` reads as it. Its time is its length at `TRAVEL_SPEED` (10 yards a second, riding)
  plus `GATHER_SECONDS` a node, and its worth assumes `OCCUPANCY` (a third) of spots hold a node at a
  time, so the hourly figure is an estimate and says so.
- A zone you can fish is a row of its own, beside its gathering row, once your Fishing reaches the
  lowest skill that fishes there (QoL's `ns.FishingLevels`). A catch is worth each of the zone's
  catches (`FISH_CATCHES`) at its chance, after the cut. Below the zone's top skill some fish get away,
  so the catch rate climbs from `FISH_LOW_CATCH` (a half) at the lowest to every catch at the top, and
  the hour is `CATCHES_PER_HOUR` (200, a catch every 18 seconds) times that rate times a catch.
- No source places fishing pools, so Farm learns them: a fishing loot window (`IsFishingLoot`) whose
  source GUID is one of `FISH_POOLS` marks a pool where you stand, account-wide (`marketPools`), at most
  `POOLS_PER_MAP` (60) a map, the one seen longest ago going first. One within `POOL_MERGE` (1.5 map
  percent) of a known pool is that pool again. A fish row's loop runs through its pools, `POOL_SECONDS`
  (72, about four catches) at each; with none learned, its map has no pins and says to fish anywhere.
- The zone list rates each zone on the same loop its map gets: its richest `LOOP_STOPS` (25) toured
  nearest-neighbour from the richest, in straight lines. An estimate from the
  zone's area alone read the richest spots as spread over the whole map, when they bunch together, and
  put the hour at a third of the loop's. At 25 stops a tour is a few hundred distances, cheap enough
  for every zone. The map's loop is then turned to start at the stop nearest you, which keeps its length.
- Loop every spot (`farmLoopAll`, off) lifts `LOOP_STOPS` from the map's loop only, so it runs every
  spot left after the filters; the zone list keeps rating each zone on its richest 25. Clicking pins
  picks a set of items to loop (`picked.only`), so a player can loop two ores and leave out a third.
- Dragging across the zone's map (from empty map or a pin) draws an area, and the loop keeps only the
  spots inside it; right-clicking empty map clears it. Areas are kept by map ID, account-wide
  (`marketFarmAreas`), as map fractions. The zone list ignores areas: it rates the whole zone. A drag
  under `DRAG_MIN` (8) pixels either way keeps the old area, so a click on a pin stays a click.
- With Journeys on, the map's loop is then ordered by walking yards over Journeys' walking maps
  (`Journeys.Walk`), so it goes round mountains rather than over them, and each leg is drawn along its
  walk. Straight-line order put Mount Hyjal's 78 veins at 13 km drawn and 48 km walked; by walk, then
  untangled (2-opt: a stretch is reversed when that walks at least `UNTANGLE_MIN`, a yard, shorter), 31 km. Each stop's search stops `LOOP_WALK_SEARCH` (3) zone diagonals out, which
  cut those 78 searches from 1.3 s to under half a second offline. It runs a few milliseconds a frame,
  so the straight loop shows first and the walked one replaces it; the result is kept for the same set of
  stops; one that cannot be worked out (a map with no world position) is not tried again on every draw.
  Leaving the page or turning Journeys off stops it. A leg the walking maps cannot walk, or walk within
  the search, counts and draws as the straight line, as Journeys then guides it; for ordering it costs
  the search's reach on top, so walkable neighbours come first. Every search is kept until the paths
  are traced, so a loop of more than `LOOP_WALK_STOPS` (150) stops stays straight: about 60 KB a stop
  on Hyjal. The loop's time and hour use the walked yards, so they can sit below the zone's row,
  which is still rated in straight lines: walking every zone's loop would cost seconds.
- A loop shorter than `LOOP_MIN_SECONDS` (two minutes), a zone with a stop or two, would only wait on
  respawns, so its hour is rated as if it took that long.
- Start Loop hands the loop to the shared waypoint route (`ns.PlaceWaypointRoute`), which places the
  next stop as you reach each, so the loop is followed by the game's own waypoint arrow. The loop goes
  round (the route's `again`): after its last stop it starts over at its first, until you clear it.
  Open Map opens the world map on the zone (`Shared.Places.ShowMap`).
- A stop counts as reached within `LOOP_ARRIVE` (15) yards, as a Journeys stop does: a node's spot is
  where it spawns, and you gather it from beside it or mounted. A gather or a pool catch within
  `LOOP_GATHER_NEAR` (30) yards of the stop counts too (`Farm.Gathered`, only on the loop Start Loop
  placed): once the node is picked there is nothing left to wait there for. Pools are learned where
  you stood to fish, so a pool's stop is the shore. With Journeys on the loop is a journey, which
  moves on at its own `ARRIVED` reach; gathers and the radius are for the plain route.
- The zone map is drawn from the map's own art (`C_Map.GetMapArtLayers` and
  `GetMapArtLayerTextures`, laid out in tiles as Blizzard's map canvas does), scaled to fit and
  clipped. A spot gathered in the last `PICKED_FADE` (10) minutes is faded, its node likely gone.
- A gather is a loot window whose items come from a herb or vein: `GetLootSourceInfo` gives each
  slot's source GUID, and Glimmer's `GUID_OBJECT` pattern its object ID, looked up in `Glimmer.NODES`.
  An item counts when its slot is taken (`LOOT_SLOT_CLEARED`), and the window's haul is recorded when
  it closes, so items left behind with full bags count once, when you come back for them.
  Nothing is read from the soft target or tooltips, so it works on every client language. A vein
  mined again keeps its GUID, so its loot adds to the same node; a secret GUID is skipped.
- A run starts with your first gather and ends after `RUN_IDLE` (10) minutes without one. Each
  character keeps its last `RUN_KEEP` (10) runs (`marketRuns`), each up to `RUN_EVENTS` (400) events
  with where they were. Values are worked out from your current scan, not frozen at the time, so the
  chart, the haul and the total agree.
- What every node gives is kept account-wide (`marketYields`): after `YIELD_MIN` (3) nodes of a kind,
  Farm prices that node from its average loot, stones and gems included, instead of `YIELD`. A zone
  with a run of at least `RUN_MIN` (5) minutes is ranked by what you made an hour there, and says so.
  Each gather tells Farm to rank again (`Farm.Changed`), and a run is kept under the zone's own map ID
  (`Shared.Places.SameMap`), so it counts for the zone Farm lists.
- The chart's hover runs an OnUpdate only while the mouse is over it.
- Sales are noted from your own sold auctions (`Enum.AuctionStatus.Sold` in `GetOwnedAuctionInfo`):
  The Market asks for your auctions each time the auction house opens and reads every
  `OWNED_AUCTIONS_UPDATED` while it is open, whoever asked, so a sale is caught without opening My
  Auctions. Mail is never read: a sold auction carries its own ID, a mail does not, so nothing is
  counted twice. A sold row stays only until its gold is mailed, about an hour (`SALE_DELIVERY`), so a
  sale whose gold arrived while you were away from the auction house is not seen.
- A sale is kept once per auction ID and quantity (`seen`), so part of a commodity auction selling
  later is its own sale; seen keys are forgotten after `SALE_SEEN_SECONDS` (2 days), long after a sold
  row is gone. Sales are kept for `SALES_DAYS` (30) days, at most `SALES_KEEP` (2000) per realm and
  faction (`marketSales`), with each item's last sale kept on its own for tooltips (`latest`).
- A sale is worth its buyout, or its bid when it has no buyout, after the cut. On a sold row that
  amount is the whole sale, not one item: saved sales read 194 for one Silk Cloth, 776 for four and
  1552 for eight. So it is summed as it is, and the tooltip's price each is it over the quantity;
  multiplied by the quantity, a week of stacks read many times what was made. It is dated by the
  time its gold still has to arrive (`timeLeftSeconds` within `SALE_DELIVERY`), else when it was read.
  My Auctions sums the
  last `SALES_WINDOW_DAYS` (7) on its own line under the summary, which grows the header only while
  there is a sale to show: added to the end of the summary, a large amount ran off its edge.
  Tooltips show your last sale of the item.
- The Ledger records only with Record Gold on (off by default), into `marketLedger`, account-wide and keyed
  by each character's GUID, so its page shows every character on the account. A character's rows are
  columns, one list each (`at`, `kind`, `item`, `qty`, `amount`, `who`), not a table per row: a player
  who vendors everything makes thousands of rows a month. At most `LEDGER_KEEP` (25000) are kept per
  character; the oldest are dropped when it logs in.
- A name the client hands over as a secret (a vendor's or trainer's `UnitName("npc")` on Forever) is kept
  as "": SavedVariables writes a secret as nil, and the hole broke the name filter (Vector, 2026-11-24).
  Rows already saved with a nil `who` are filled with "" at login before the oldest are dropped, since
  dropping shifts each column by its own length.
- Every change in gold (`PLAYER_MONEY`) is recorded. Hooks on the game's own calls say what it was for: a
  sale to a vendor (`C_Container.UseContainerItem` with a merchant open, `C_MerchantFrame.SellAllJunkItems`),
  a vendor purchase or buyback (`BuyMerchantItem`, `BuybackItem`), an auction house purchase
  (`C_AuctionHouse.PlaceBid`, `C_AuctionHouse.ConfirmCommoditiesPurchase`) and gold taken from mail
  (`TakeInboxMoney`, `AutoLootMailItem`) or sent (`SendMail`). Each leaves an amount expected, and only gold that then changes
  the same way within `LEDGER_PENDING` (10) seconds records it, so an item the vendor refused is never
  counted. An expected amount larger than the change, or one not known (a commodity's final price), takes
  the change as it came.
- Gold no hook explains is named by the window open: at a merchant it is repairs or a vendor sale, at the
  auction house its fees, at the mailbox postage, at a flight master a flight, at a trainer training, in a
  loot window loot, at a quest's reward its quest, else Other. A window still counts for `LEDGER_GRACE`
  (3) seconds after it closes, since the gold can land just after.
- An auction sale is recorded when its gold is taken from the mail, from the mail's invoice (item, buyer,
  count) or, without one, its subject (`AUCTION_SOLD_MAIL_SUBJECT`). An item whose name the client has not
  cached is kept by name. This is apart from Sales.lua, which sees a sale only until its gold is mailed.
  A mail's gold is expected once (by sender, subject and amount) until it arrives, so a second click before
  the server answers is not counted twice, and a second mail just like it, taken after, still is.
- Auctions back by mail (`AUCTION_EXPIRED_MAIL_SUBJECT`, `AUCTION_REMOVED_MAIL_SUBJECT`) are Failed, and an
  auction won on a bid (a buyer's invoice whose bid is under its buyout) is a purchase at the bid, both only
  once the item has left the mail: taking it notes how many of that item the inbox holds from that sender and
  subject, and the row is added on the `MAIL_INBOX_UPDATE` where there are fewer. With full bags the item
  stays, and nothing is added; what is still waiting is dropped when the mailbox closes.
- A bid under an auction's buyout, or on one with none, is not a purchase: its gold leaving is left out, and so
  is the refund when you are outbid (`AUCTION_OUTBID_MAIL_SUBJECT`). Paying the buyout is a purchase when
  bought, so a buyout's mail is not counted again.
- Auction house purchases are recorded when bought, in any window: the hooks sit on Blizzard's API, as
  QoL's AuctionSeen does, so Blizzard's window, The Market's and another addon's all count. They are
  installed on the first enable and do nothing while Record Gold is off: `hooksecurefunc` cannot be undone.
- The gold line keeps samples at least `LEDGER_GOLD_STEP` (10 minutes) apart: a newer change inside that
  replaces the last. The chart adds every picked character's gold at each of a range's points, and its
  series holds false, not nil, where none had gold yet, so `ipairs` walks it whole.
- A list row is one number, its character's place in the list times `LEDGER_ROW_SHIFT` plus its index, so
  filtering and sorting thousands of rows makes no tables. The list builds only the rows in view, as
  Browse does.
- Each list tab keeps its own Type (`ledgerKindSales` and the like, "" for All Types). The pass that
  collects the rows notes every type that passes the name filter, so the Type list offers only those,
  plus the picked one, and needs no second pass.
- What a character posts is counted per item (`posted`, with `postedAt` for when it last posted it) in its
  `marketLedger` entry, from the hooks on `C_AuctionHouse.PostItem`, `PostCommodity` and their `ConfirmPost` calls, so
  Blizzard's window and The Market's both count. A post counts only once the game makes it: a commodity's whole
  quantity on `AUCTION_HOUSE_AUCTION_CREATED`, an item put up several at once (one auction each) by each
  `AUCTION_MULTISELL_UPDATE`, nothing after `AUCTION_HOUSE_POST_ERROR` or `AUCTION_MULTISELL_FAILURE`. Only the
  latest call waits: a post waiting on Blizzard's warning is replaced by the next one. A count, not a row a post, so
  posting all day never crowds the Ledger's rows; at most `LEDGER_POSTED_ITEMS` (1000) items are kept per character,
  the one posted longest ago going first, checked only when an item gets its first count. Posts are counted from
  this version on and are not dated, so Items' Posted is every post kept, whatever the range.
- A sold auction's mail pays its price less the cut plus the deposit back (Blizzard's `MailFrame.lua` shows
  `bid + deposit - consignment`). The sale row is that less the deposit (the invoice's sixth return), and the deposit
  is its own Auction Fees row with no item, so the earned total is unchanged and the fee it paid when posted nets
  out. A sale mail with no invoice has no deposit to read and stays one row.
- Items, and the tooltip lines, read the Ledger's own rows (`Market.Resale`): bought is what auction house
  purchases cost (vendor purchases and what you crafted or looted never count), sold is what auction sales paid
  after the cut, and expired and cancelled are the Failed rows. All are counts of items, not auctions, since a
  commodity auction sells a part at a time. Profit is the gap between the average sell and buy price times as many
  as were both bought and sold (the fewer of the two), so selling what you looted or crafted adds nothing to it;
  shown only for an item both bought and sold. The sell rate is sold over sold, expired and cancelled.
  A row kept by name (an item not cached when it sold) counts for its item once the client knows the name.
- Items follows the page's characters and range like the lists, and its name filter is theirs. Below
  `COMPACT_W` it drops Posted, Expired and Cancelled; Sell Rate stays. Its rows are the items, not the Ledger's
  rows, so it keeps its own sort (`sortLedgerItems`), most profit first.
- The tooltip's Your Buy Price, Your Sell Rate and Your Sold and Expired are off by default, like the other
  tooltip lines past the prices, and show on both styles. They add up every character's rows once, into an index
  built again only after an auction row or a post is added or a character is forgotten (`Ledger.version`), since a
  tooltip is built five times a second. They show what the Ledger kept even after Record Gold is turned off.
- The first Buy page, with its Favourites and saved searches, is gone: Blizzard's own Buy tab is
  what players buy in. Its saved data (`marketFavourites`, `marketSearches`, `sortBuy`) and the old Open at
  the Auctioneer setting (`openAtAuctioneer`) are left as they were, unread; the Searches view below keeps
  its own (`marketSearchLists`).
- The tooltip lines are added at PLAYER_LOGIN, after QoL's Auction Price line, so they follow it.
  A stack's size is read from the bag slot the tooltip is over; elsewhere it counts one, and the line
  is left out. Disenchanting is priced with Professions' `DisenchantValues`, read only when Professions
  is loaded.
- Tooltip Style's Compact keeps one line each for Auction, Vendor and Disenchant (when the item takes it),
  and the verdict when Best Way to Sell is on: the three prices are what deciding where an item goes
  takes. The price change, sales and craft lines stay Detailed's, and so does the header: the labels
  name themselves, so a header would be a fourth line over three. Compact leaves out the price's age;
  the Scan Prices button and the Auction Prices card say it. Detailed with its defaults draws exactly
  what it drew before these settings.
- Stack Prices reads a stack in your bags for each item, the whole stack, or both; away from your bags an
  item counts one. Both is the old split: Auction Prices' line per item, The Market's Stack of N under
  it. Each Item drops Stack of N; Whole Stack keeps it and Auction Prices leaves its line off on that
  stack. Compact puts the two on one line ("Auction x20", "10s each, 2g") and a single item plain. The
  count sits beside the label, so the prices line up on the right for a glance; Each Item has no count,
  since its price is for one.
- Shift Swaps Stack Prices (`tooltipShift`, off) reads Stack Prices the other way while Shift is held: Each
  Item as Whole Stack and Whole Stack as Each Item, in both styles, with Auction Prices' own line and the
  verdict's lead following (`StackPrices` is the one place the choice is read). Both already shows the two,
  and a single item has one price, so neither changes. It starts off: Shift over a bag item already shows
  the compare tooltips, and a tooltip that changes under a held Shift would surprise a player who never
  asked for it.
- It registers nothing. The game builds a bag item's tooltip again every `TOOLTIP_UPDATE_TIME` (0.2 seconds):
  `GameTooltip_OnUpdate` calls its owner's `UpdateTooltip`, which for a bag button, Blizzard's and
  EllesmereUI's, is the `SetBagItem` its OnEnter runs. The Market's post-call runs on each build and reads
  `IsShiftKeyDown()` there, so the lines follow Shift within that fifth of a second, with no
  `MODIFIER_STATE_CHANGED` listener, no OnUpdate of ours and nothing written to the tooltip. Only bag
  stacks have a stack to swap, and they are the tooltips the game rebuilds. Shift-click links and the
  compare tooltips are the game's own and are not touched.
- A price shows once: whenever The Market's lines carry the auction price (Compact, or Whole Stack on a
  stack), `Market.ShowsPrice` tells QoL's Auction Prices to leave its own line off. QoL reads it only
  when The Market is loaded, and it answers no until The Market's post-call is in, so Auction Prices
  alone works as before. The Market keeps the choice since its lines are the ones that change, and the
  settings stay on one card.
- The Disenchant Deals card holds Professions' Disenchant Deals rows, bound to Professions' own store
  (`store =`), so a change here is the same change there and both pages keep them. Its rows are built
  when the page opens (`rows = PriceRows`): The Market loads before Professions, and a card's rows
  cannot be shared, since each row keeps its card. The rows show only while Professions is loaded.
- Best Way to Sell weighs what each way puts in your bags, per item (`Worth.Best`): the auction price
  after the 5% cut, the vendor price, and disenchanting's materials after the cut. A vendor wins a tie
  with the auction house, as in Bag Worth, and the auction house a tie with disenchanting: the surer
  gold first. Its line leads the block and says how much more the winner pays than the next way, for
  the whole stack unless Stack Prices is Each Item.
- Auction Margin (`tooltipBestMargin`, saved in copper, set in whole silver) is how much more per item,
  after the cut, the auction house must pay than a vendor before the verdict says Auction. A lead of
  exactly the margin stays the vendor's, so 0 is the tie rule above and today's verdict. An auction
  held under the margin ranks just under the vendor, so disenchanting can still beat both, and the
  line reads "Auction only +..." with what the auction house would have added. It weighs only the
  verdict: Bag Worth and Crafts still count an item at the most it fetches.
- Disenchanting counts only when Professions is loaded, the item takes it, and this character's
  Enchanting can disenchant it now (`DisenchantDeals.MeetsSkill`): a way you cannot take is no advice, so
  a character without Enchanting is told to sell even when the Disenchant line is higher. A bound item
  (`isBound` on its bag slot) has no auction house.
- A way that applies but has no price (no scan price for an item that can be auctioned, or a material
  with none) makes the line read "Better:" and name only what it beat, never "Best:", as the unpriced
  way could pay more. With fewer than two priced ways there is no line.
- The Auction line shows the listing price, as the auction house and Auction Prices do; Disenchant and
  the verdict count what you keep after the cut, so near a tie the verdict can pick a way whose line
  reads a little lower than Auction's.

- The Watch List is the account's (`marketWatch`, item ID to a price in copper), so your alts watch the same items,
  and it holds at most `MAX_ITEMS` (100). It reads the lowest price of the realm and faction you are on from your
  scans (`ns.AuctionPrice`), so it only knows a price after a scan there.
- A new price the auction house sends for a watched item, from any search including another addon's, redraws the
  panel (`ns.MarketPricesSeen`), so the list shows it at once; a page-by-page scan redraws at most once a page.
  Other prices seen that way do not redraw, since such a scan sends hundreds.
- The Watch List lives on the panel's Buy tab, beside Blizzard's Buy, because you watch an item to buy it. Price
  Graph keeps a Watch box for the item it shows; both use `Market.Finder`, the one search list and price box.
- A price refresh (`ns.MarketRefresh`) prints one chat line for a watched item at or under your price, while Watch
  Alerts is on, once for each price: a later refresh says it again only at a new price, or after the price went back
  over yours. With Auctionator Prices on, Auctionator's update callback runs for every page of results it reads, about
  once a second during a scan, and each run used to print the line again. A listing search on the panel tells you too,
  once for each price it sees, from the same record (`told`). A chat line cannot open anything, since the addon has no
  clickable chat links.
- A click on a Watch List row searches for it as an Upgrades row does: a name search in Blizzard's Buy tab in the
  panel, its listings with Buy in the full window. Without it the panel's list could only be bought from by typing
  the name into Blizzard's search box.
- Sniper (`sniper`, off by default) is a view of the Buy page, as Upgrades and Orders are, shown only while it is on.
  It reads only after Start is pressed and stops on Stop, on leaving the view, the panel or the auction house, and when
  it is turned off: nothing is registered, hooked or built before the first Start. Stop keeps what it found to buy
  from; leaving the view or the auction house forgets it, since those listings may be gone by the next look.
- Forever's auction house has no way to ask for the newest listings: a browse query sorts by price, name, level, bid,
  buyout or time left (`Enum.AuctionHouseSortOrder`), and a browse result is one row per item with its lowest price
  (`minPrice`), not one per auction. `ReplicateItems` gives every auction but only once every 15 minutes. So Sniper
  sends the same browse as QoL's page by page scan (every item, every quality), asks for each page until
  `HasFullBrowseResults`, then checks what it found and starts over after `ROUND_DELAY` (2 seconds). A cheap listing
  is seen once the round reaches it, not the moment it is posted: a round takes as many queries as the house has
  pages, so a big house takes longer. Unverified in game: how long a round takes on a real realm, and how often
  Forever's server lets the browse be sent again.
- Every query waits for `IsThrottledMessageSystemReady` and goes on `AUCTION_HOUSE_THROTTLED_SYSTEM_READY`, and none
  is sent while a purchase is out (`Purchase.Busy`), so a buy never queues behind a search. A purchase from Browse in
  the full window does not tell the Sniper when it ends, and the system can say it is ready before it does, so a
  query held for a purchase is tried again after `SEARCH_RETRY` (1 second) until it goes, and a newer send or Stop
  drops the retry (`gen`). A query with no answer in `SEARCH_TIMEOUT` seconds moves on: a check is given up until the
  next round, and a page ends the round's reading.
- A browse that fails (`AUCTION_HOUSE_BROWSE_FAILURE`) or times out checks what it read so far, so a house too big to
  read in one go still gets checked, but keeps every find: finds are only compared with a whole read
  (`HasFullBrowseResults`), since a part read would drop every find it had not reached yet.
- While Blizzard's own item or commodity buy frame is up (`AuctionHouseFrame:GetDisplayMode()` is `ItemBuy` or
  `CommoditiesBuy`), the Sniper holds its queries as it does for a purchase, so its listing searches do not replace the
  ones that frame is showing. Behind the full window Blizzard's frame is shown at alpha 0 and can still be in a buy
  mode, so it only holds while that frame can be seen. Unverified in game: that the buy frames are left alone with it.
- The share is of the item's median price (`ns.AuctionMedianList`, from the fast scan or the release's prices), not
  the lowest price tooltips show (`ns.AuctionPrice`): every browse result, the Sniper's too, is written into the
  lowest prices as it arrives (QoL's `AuctionSeen.lua`), so a cheap listing would read as 100% of itself. An item with
  no median is only found by Vendor Flips. Without QoL there are no medians.
- Vendor Flips compares the price for one with the item's vendor sell price (`GetItemInfo`'s eleventh return), and
  the profit shown is that price less what you pay. Buying to sell to a vendor pays no deposit and no cut; those are
  only paid when you post. An item the client has not loaded has no sell price until it has, so it can be missed on
  the first round.
- An item found by the browse is then searched for its listings (`SendSearchQuery`, your own apart), since a browse
  row has no auction to buy and its lowest price may be yours: for a commodity every unit others sell at or under
  the limit, for anything else the auction with the lowest price for one, a stack's buyout over its quantity. At most
  `MAX_CHECKS` (10) items are searched a round and `MAX_HITS` (50) are kept. An item whose kind
  (`GetItemKeyInfo`) is not known yet waits for the next round.
- `SendSearchQuery` is limited to 100 calls a minute (its API documentation on Forever), and a round with nothing new
  to read is short. A search that found nothing to buy (the cheapest is yours, or everything under the limit is) is
  remembered at its browse price (`skip`) and not searched again until that price changes or a setting does, since
  the limit may have moved. A find left out once `MAX_HITS` are kept is not remembered, so it is found once a place
  frees. On top of that the Sniper sends at most `SEARCH_BUDGET` (60) listing searches in any
  `SEARCH_WINDOW` (60 seconds), each counted back down by a timer a window after it was sent, and rests the round when
  they are spent: well under the limit, leaving room for the panel's own listing searches.
- A find stays while the next round's browse shows the same lowest price for it; a different price searches it again
  and no longer listed drops it. The browse is per item key, so gear of two item levels are two finds.
- Buy buys the picked find through `Market.Purchase`, one press a purchase: an auction at its buyout (`PlaceBid`),
  a commodity at the game's quote for all of it, confirmed at once when it is no dearer than found, as the plan's Buy
  does; a dearer quote is let go and the find dropped. A bought, failed or let go find leaves the list, and comes back
  next round if it is still there. Unverified in game: that Forever lets a quote be confirmed from the price event,
  which the plan's Buy relies on too.
- Another browse (Blizzard's Search, a saved search, the price scan, Favorites) stops the Sniper and says so: it pages
  the game's one browse list, so it cannot share it. While the Sniper runs, Blizzard's Buy tab shows its pages, and
  Browse in the full window and Results leave them out (`Sniper.Running`), as they do the price scan's. Its own
  browse stops a page by page price scan already running.
- Watch List Only (`sniperWatchOnly`) still reads the whole house and keeps only watched items: a browse of only some
  items (`SearchForItemKeys`) takes item keys, and a watched item is an item ID with no item level.
- Sound on a Find (`sniperSound`, off) plays the raid warning sound on the Master channel for each new find.
- Cheap Upgrades (`cheapUpgrades`, off by default) reads your scans (`ns.AuctionPriceList`), not the auction
  house: it sends no searches, so the query throttle never comes into it, and it works before a scan from the price
  feed. Each piece is weighed by Stat Weights' `SW.BestGain`, the same gain as the upgrade line on tooltips, against
  what you wear, and only for your class and your level. Without the BiS List loaded there are no weights, so the
  view says to turn it on. With Stat Weights' Plan for Other Characters on, the button beside Up to This Price
  picks another character, and the list is weighed against its gear, class and level instead
  (`SW.PlanButton`, `SW.Level`).
- Cheap Upgrades lists the biggest upgrade first, not the most per gold: your price already caps what it costs, and
  per gold a one-copper trinket of a tenth of a percent would top the list.
- Its Level and Gain labels sort the list by required level (`Upgrades.ByLevel`, highest first, then the biggest
  upgrade) or by gain; a second click turns it round. The choice is kept in `sortUpgrades`.
- Its price, `upgradesMax`, is in copper (default 10 gold), set in the view's own box. The list is worked out again
  only when it goes stale: the view shown, the price changed, gear changed (`PLAYER_EQUIPMENT_CHANGED`, registered
  only while the view is shown), a scan's refresh, or item data arriving. Typing filters the last result.
- Crates & Writs (`cratesWrits`, off by default) reads the crate fillings (`ns.WaylaidCrates`) and the item each
  writ asks for (`ns.WritRequests`) from QoL's Auction Prices data, so without QoL loaded the Orders view says to
  turn it on. A crate costs its cheapest filling once what you hold is taken off; a filling you already hold in full
    costs nothing and shows Ready. A writ is priced for one of its item, as on its tooltip. Crates and writs are not
  bound, so one you do not carry adds its own auction price, and has no cost while it is not in your scans. What you hold counts your
  bank as the game last saw it (`GetItemCount` with the bank), and the crates and writs you carry, from your bags
  alone, come first.
- The Orders view has its own search (`finder.own`): typing filters its crates and writs by name instead of searching
  your scans for any item. It redraws on
  `BAG_UPDATE_DELAYED` and `CURRENCY_DISPLAY_UPDATE`, registered only while the view is shown.
- What a turn-in gives is set on the server and is in neither the game's files nor its quest data, so
  `Data/Orders.lua` is built from Wowhead: a crate's Merchant's Favor (currency 3402) is its tier's on the gathering
  or crafted "A Sealed Crate" quest, and a writ's reputation is its quest's, the same amount to Azeroth Commerce
  Authority and Durotar Supply and Logistics, of which you earn your side's. The writ's Coin Pouch is left out of
  the rate: its money is what players reported and grows with your level. Who takes each one comes from the quest's
  Wowhead page and where they stand from theirs (`ORDER_NPC`, `ORDER_NPCS`); a writ some side cannot take is in
  `WRIT_SIDE`, from the game's quest data. Some writs go in a trunk or a tombstone, an object, kept under its ID
  negated. Wowhead names no one for five writ quests; one customer seen in game is filled in by the build, and the
  other four are left out of `ORDER_NPC`.
- A plan (`Plan.Make`, kept per character in `marketPlan`) takes every writ or crate you carry first, then adds
  the least gold per Favor or rep until the amount is reached; an amount of 0 plans only what you carry. Each one is
  priced with what you still hold after the ones before it, so goods you hold count once. Each writ quest is its own
  daily, so a plan leaves out a writ handed in today (`C_QuestLog.IsQuestFlaggedCompleted` on its quest) and any of
  the other side; a customer with several writs takes them all the same day. 1.8.2 took one writ a customer, which
  left most of the open writs out. Crates have no
  such limit, so the best one repeats, up to `MAX_ORDERS` (40) in a plan (a zone plan has no cap), which keeps a six-figure amount from
  planning thousands of crates. Fastest (`planMode`) takes a writ in a zone the plan already visits when it
  costs no more than `FASTEST_LIMIT` (1.5) times the best one anywhere; the plan is made before any route, so zones
  are what it can weigh.
- Plan Zones (`Plan.ZONES`) plans every open writ whose customer stands in a picked zone, plus any you carry, with no
  amount; a writ with nothing of it in your scans is left out and counted (`plan.unpriced`), so the plan says how
  many it could not price. A zone (`Writs.Zones`) is the map its customers stand on, placed on its continent
  (`C_Map.GetMapRectOnMap`) at their average spot; the zones are ordered with open ones first, then priced before
  unpriced, then the least gold per rep. The picks are kept per character in `marketWritZones`. The page draws the
  plan's stops in their route order (`Route.Path`), and a stop on another continent breaks the line.
- A writ left out (`Plan.Skip`, kept per character in `marketWritSkip`) is not planned, by zone or to an amount,
  unless you carry it: you already have it, so it is handed in. Its zone lists it but counts only the open writs
  still in, and a zone whose open writs are all left out can still be picked to put them back. Leaving one out does
  not change a plan already made; Plan Zones again does.
- Writs with no customer in `ORDER_NPC` gather in a zone of their own (`Plan.UNKNOWN`, 0), always last and on no
  map, so they can be planned and bought; Route leaves them out, as it has nowhere to send you.
- The plan's Buy button (`Market.Shopper`) searches the live listings of what is left to buy, one item at a time:
  the auction house takes one query at a time (`AUCTION_HOUSE_THROTTLED_SYSTEM_READY`), an unanswered one is asked
  again up to `TRIES` (3) times and then left unchecked rather than read as none listed, and an item whose kind (`GetItemKeyInfo`) is not known yet waits for
  `ITEM_KEY_ITEM_INFO_RECEIVED`. It keeps its own listings, apart from Listings', because it holds every item on the
  list at once. It listens only once its first check starts and stops when the plan ends, Buy closes or the auction
  house does, forgetting every price.
- A buy takes commodity units cheapest first, or the cheapest auction no bigger than what is still needed, never a
  listing more than `shopperStep` (20%) over the cheapest one it could buy; a commodity is bought at the game's quote
  (`Purchase.Quote` with its own callbacks, so the Listings pane's dialog stays out of it), confirmed at once when
  it is no dearer than the listings said. A price over your scans' (`ns.AuctionPrice`) by more than `shopperLimit`
  (50%, 0 for never), one more than the step over the price first seen there this visit, or a dearer quote, takes a
  second press after `ARM_DELAY` (1 second), so a double click cannot buy it. A price said yes to is not asked
  about again this visit. What it buys counts for the plan through `Purchase.OnBought`; a failed buy is checked again.
  A buy confirmed but unanswered by `BUY_TIMEOUT` may still go through, so it is held back ("not confirmed")
  until a right click checks it again, instead of being offered a second time. The Buy button shows only at the
  auction house; an auction item listed only in stacks bigger than the need says so and is not counted unlisted.
- In a writs plan Buy holds a writ's goods back while the writ is not listed, only in bigger stacks or still being
  checked, and a writ while its goods are (`Shopper.Held`): either alone hands nothing in. Goods two writs share are
  held only for the writ that waits, and only as many as the plan buys for it (`buyGoods` and `buyID`, set when the
  plan is made, after what you held went to the first orders), so the other writ's share is still bought; held in
  your bags, either side counts as there. Held goods are left out of the row's price and the total. The row says "waits for its writ" or "waits for its goods".
- Route (`Route.Start`) only orders the stops: one a taker (crates all at your side's collector, a writ with no
  known customer left out), nearest first from where you stand by straight-line yards, then any stretch turned
  round (2-opt) while that shortens it; another continent counts as `OTHER_CONTINENT` away, so each is finished
  before the next. The way between them is Journeys' (`ns.PlaceWaypointRoute`), with its flights, boats and
  replanning; with Journeys off it is the plain waypoint route. A hand-in routes again, quietly, from where you
  stand while that route is the one followed, and the plan's end, or a reroute with nowhere to go, clears it;
  another route is left alone. Followed means the route's title on the waypoint route, or its last stop as the
  journey's destination or the user waypoint: a one-stop route with Journeys off is a plain waypoint, and a journey
  between plans has no step, so neither carries the title. A new plan routes again even at the same size. The
  flight paths named are your side's within `LEARN_NEAR` (500 yards) of a stop that you have not learned
  (`ns.JourneyNetwork`, `ns.JourneyKnownFlights`), none while no flight point is known (the store fills when a
  flight master's map opens), so none are named with Journeys' data not loaded.
- What is left to buy is what the plan bought minus the most you have held of it since (`Plan.Left`), so filling a
  crate or handing a writ in does not put it back on the list. What The Market's own Buy bought counts as held too
  (`Purchase.OnBought`, `plan.bought`), since a purchase waits in the mailbox until you take it; until then its
  writs read "goods in the mailbox". A commodity's quantity on Buy starts at what the plan still needs. Its price is coloured against the plan's: at or under,
  within `PRICE_SLACK` (10%) over, or more. The gold left to buy ends in "+" while some of it is not in your scans.
- Writs to Hand In carries a secure Open Next (`NaowhForeverOpenWrit`, type item), so the panel is protected: in
  combat it changes only its text, and it shows, hides, resizes and sets Open Next's writ after combat
  (`PLAYER_REGEN_ENABLED`). Its reputation is your side's trade faction, Azeroth Commerce Authority (2586) or Durotar
  Supply and Logistics (2587). The rank the writs bring (`Writs.RankAfter`) counts past the next threshold with the
  standard ones, which Blizzard's trade factions use: Friendly 3000, Honored 9000, Revered 21000, Exalted 42000. A quest's time left is `C_QuestLog.GetTimeAllowed`, ticking once a second only while
  one is timed. Closed, it stays shut until you carry more writs than when you closed it, and it hides while the
  auction house is open. Open Next's key works while the panel is hidden, once the panel has been built for writs
  you carry. Its Route always goes round the writs it lists, the ones you carry, even with a writs plan: a plan can
  hold writs you never bought, and following it sent handsupdb to a taker they had nothing for. That route is not
  rerouted by plan changes; the plan's own route is on the Writs page.
- A hand-in (`QUEST_TURNED_IN` on an order's quest) takes that order off; crates of one tier and kind share their
  quest and the event does not say which went in, so it takes the first planned one of them, and the run logs that
  one's cost. Handing in the last one, or Clear Plan with any
  handed in, ends the plan and logs the run, the last `RUNS_KEPT` (20). Gold that leaves while the auction house is
  open during a plan counts as spent there, deposits included. A Coin Pouch opened from your bags
  (`C_Container.UseContainerItem`, post-hooked once Crates & Writs is on) records the gold that came with it, on
  the oldest hand-in of that pouch not yet paid and in the pouch's average, which prices a later plan's pouches:
  the first gain within `POUCH_WAIT` (5 seconds) of opening it, past any gold that leaves meanwhile.
- A character has one plan at a time: a new one, of either kind, ends the old one and logs what it handed in. A
  writ or crate you carry whose missing goods are not in your scans is left out, as it cannot be priced.
- Accept and Hand In (`ordersHandIn`, off by default) answers only the writ and sealed crate quests
  (`WRIT_QUEST`, `CRATE_QUEST`), on the gossip and the older quest greeting frames alike, so it works without QoL's
  quest automation and leaves every other quest to it. The one exception is the camp's You're Hired! (100360
  Alliance, 100361 Horde): it counts the stocked crates delivered while it is in the log, so it is accepted
  before any crate quest is handed in or picked, and handed in when done. Special Deliveries, after it, offers a
  choice of writ, so it is left to the player.
- Its sort (`sortOrders`) is gold per Favor or rep by default (`Orders.each`, cost over reward), least first; Cost
  sorts by what is left to buy. A crate or writ with no reward known has no rate and goes last by it.
- The goal (`goalCrates`, `goalWrits`) is the Favor or reputation to earn, not a total to reach: reputation has no
  number a player knows, and the Favor you hold is shown in its label. It is priced at the best rate in the list
  above nothing (`Orders.Best`), so a crate you can already fill does not make the goal free.
- Pieces arriving from the server are gathered for `LOADED_DELAY` before one redraw: each redraw weighs every
  piece in your scans, and a cold list brings hundreds of item loads in a few seconds.
- The scans say which pieces are on the auction house; each piece's price is `ns.AuctionPrice`, the one its tooltip
  shows, so TSM Prices and Auctionator Prices count here too. A player who only scans with TSM otherwise saw
  Naowh's prices from the release, days old. A row shows the price the list was filtered by (`Upgrades.Price`).
- A random-enchantment piece ("of the Bear") is listed, priced and weighed as its base item: the price list is one
  price per item ID, and scans keep a variant's price by its name with no link to weigh, so such pieces rarely show.
- In the panel a click runs a name search in Blizzard's Buy tab through `Searches.Run`, the Searches view's path,
  not an exact one: a random-enchantment piece's listing name carries its suffix. In the full window it shows the
  item's listings with Buy, as a watched item does.
- The panel's line counts the watched items at or under your price at the last scan, and opens the Buy tab on the
  Watch List. It hides on Buy, where the list and the tab's green count already show them.
- The panel follows Blizzard's tabs through a post-hook on `AuctionHouseFrame:SetDisplayMode`, reading
  `GetDisplayMode` against `AuctionHouseFrameDisplayMode`: Buy (and an item's or commodity's buy page) to Buy, Sell
  to Sell, Auctions to My Auctions. It moves only when Blizzard's tab changes, so a tab you pick on the panel
  stays; each visit starts over, on the tab Blizzard's window opens on.
- The Shopping List tab shows only while Professions is loaded (`ns.Professions.Shopping`). It lists what
  Professions' Shopping List still needs from the auction house (`Shopping.Materials`), then each alt's on this
  realm and faction from The Market's list (`marketCharacters`), by name, as that alt would plan it
  (`Shopping.MaterialsOf`). An alt shows only with a list (`Shopping.HasList`), and never one with your name, so a
  character remade under it is not listed twice. It is always on: the lists are already kept, and reading them
  costs nothing until the tab opens.
- It is the Watch List's search list and Watch box (`Market.Finder`); a row says "N more" or "N more for <alt>"
  where a scan price would be. The same item can be on two lists, so a row is picked by its place in the list
  (`finder.at`) as well as its item.
- Docked, a clicked row shows its listings under the list in the page's own `Market.Listed`, as Sell's docked page
  does, so Buy there is The Market's purchase (`Market.Purchase`), counted on the row's list. It searches with
  `C_AuctionHouse` alone, never through Blizzard's window (its search bar, `SendBrowseQuery`,
  `SelectBrowseResult`), whose state an addon's call would taint for Blizzard's own Buy Now after it.
- A post-hook on Blizzard's buy dialog's `BuyNow` notes the item and amount when it is the
  picked row's, and `COMMODITY_PURCHASE_SUCCEEDED`, listened to only while that purchase waits, counts it on that
  row's list: yours with `Shopping.Bought`, an alt's with `Shopping.BoughtFor`. Professions' own Buy All buys
  without that dialog and counts its own, so nothing is counted twice. A purchase that fails, of another item, or
  with the page closed counts on no list.
- Saved searches are a view of the Buy page, not a fifth tab: four tabs with their counts already fill the panel's
  360 pixels, and a search is something you buy with, as the Watch List is. Buy's two views are a switch under the
  panel's tabs, and the one you left is the one you come back to until a reload. Nothing of the Searches view is
  built until it is picked.
- Lists are the account's (`marketSearchLists`: `lists`, each a name and its searches, and `recent`): at most
  `MAX_LISTS` (20) of `MAX_SEARCHES` (100) each, with a name of `MAX_NAME` (24) bytes so it fits the list button. The
  old Buy page's `marketSearches` is another shape and stays unread.
- A search is its `text` (up to 63 bytes, what Blizzard's box takes), `exact`, `cat` (the path into Blizzard's
  `AuctionCategories` by index: category, subcategory, sub-subcategory), `min` and `max` level (1 to 999, Blizzard's
  three-digit boxes), `quality` (the item qualities left on, 0 to 5, absent when all are) and `price`. Blizzard's
  Usable Only and Uncollected Only are not kept: a saved search runs the same whatever its Filter button is on.
- Running one drives Blizzard's window as Professions' `P.AH.Search` does; The Market shows no results and never
  buys. `SetDisplayMode(Buy)` comes first, since the search bar empties its box each time it shows; then the
  category through the categories list's own `SetSelectedCategory`, the text with `SearchBar:SetSearchText`, and
  `AuctionHouseFrame:SendBrowseQuery(text, min, max, filters)`, the call Blizzard's Search button ends in. The level
  range and filters go as its arguments, so Blizzard's saved Filter choices (`g_auctionHouseFilters`) are never
  written. The filter list is made new each run: Blizzard keeps the one it is given for its sort headers.
- Exact Name is `Enum.AuctionHouseFilter.ExactMatch` added to that filter list. Forever's Filter menu has no tick for
  it, so it is set from a saved search's right-click menu. Unverified in game: that Forever's server honours it.
- A category is kept as its indexes: they are the same in every client language and are what `SetSelectedCategory`
  takes. Its name is read from `AuctionCategories` when drawn. One whose path is no longer there is left out of the
  run and the row.
- Max Price is a note on the row when a search runs in Blizzard's window: a browse query has no price field. Search All
  has a result list of its own, so there it leaves out an item whose cheapest listing is over the term's max price.
- Search All (`Searches.RunAll`) sends each term with `C_AuctionHouse.SendBrowseQuery` itself, the way QoL's price scan
  does, not through Blizzard's window: driving the window once per term would flash every term's results there and
  note each in Recent. A term goes only when `IsThrottledMessageSystemReady` says so (or on
  `AUCTION_HOUSE_THROTTLED_SYSTEM_READY`, checked again then), the next only after its answer, and one unanswered in
  `SEARCH_TIMEOUT` is passed over. A browse answer carries nothing that names its query, so one that comes after its
  timeout is read as the next term's: dropping one answer after each timeout would instead lose every answer after
  one that never comes. The query is built as Blizzard's own `SendBrowseQueryInternal` builds it: the category node's
  `filters` as `itemClassFilters` and its `implicitFilter` added to the filters. Blizzard's results list shows each
  term's answer as it comes, as it does during a price scan.
- Search All reads the first page of each answer (`GetBrowseResults`), not more: a broad term would otherwise take
  many queries, and the table is for the cheapest of each item. An item is keyed by its whole item key, so gear of
  another item level or suffix is its own row; found by two terms it is one row at the lower `minPrice` (which can be
  your own auction). The table holds at most `MAX_FOUND` (200) items: each is a row frame, and a long list of broad
  terms could find thousands. Any other browse (Blizzard's Search button, a saved search clicked, QoL's scan) stops it,
  seen by post-hooks on `C_AuctionHouse.SendBrowseQuery`, `SearchForFavorites` and `SearchForItemKeys` (all three
  answer with `AUCTION_HOUSE_BROWSE_RESULTS_UPDATED`), put on at the first Search All, since its answer would take
  the next term's place; what was found so far stays. Leaving the page stops it too; Back forgets the table.
- A Search All row's click runs an exact-name search for the item in Blizzard's Buy tab, where it is bought, or its
  term when the item's name is not loaded yet.
- A browse sent while the auction house is busy is dropped (Professions' Why), so a run waits for
  `AUCTION_HOUSE_THROTTLED_SYSTEM_READY`, listened to only while one waits. A newer click replaces it and leaving the
  page drops it.
- Recent is the last `MAX_RECENT` (30) searches, newest first, each once, noted by a post-hook on
  `AuctionHouseFrame:SendBrowseQuery`: the Search button's call and The Market's own, not the sort headers' query
  again (`SendBrowseQueryInternal`) or QoL's scan (`ReplicateItems`). Its category is read back with
  `GetSelectedCategory`. The hook goes on when the Buy page is first built and returns at once with The Market off.
  A browse with no text and no category is not noted.
- Save Search reads Blizzard's window as it stands (`SearchBox:GetSearchString`, `GetLevelFilterRange`,
  `FilterButton:CalculateFiltersArray`, `GetSelectedCategory`), searched yet or not. On Recent it asks which list.
- A list is shared as `!NFMS1!` and its data, serialized, deflated and printable, written by `Shared.Encode` and
  read by `Shared.Decode` within its size, depth and bomb caps, as Console Variables' string is. An import is taken
  whole or not at all: an unknown field, a wrong type, or a level, quality or category out of range refuses it.
  Names lose colour codes and control characters, a search listed twice comes in once, and it always makes a new
  list. A name or search text cut at its byte limit ends on a whole character: the prompts count letters, and
  half a Cyrillic or Korean letter would go to Blizzard's box and the browse query.
- A row's + (Recent) and x (a list) are one button and the rest is in a saved search's right-click menu, so a row
  keeps its width for its name and filters; its tooltip has both in full when a long one is cut. The max price is
  typed in gold in the house prompt, with a decimal point or comma.
- My Auctions' filter lists the auctions with what you type anywhere in their name. Cancel Undercut, its count and
  the key work on the auctions listed, so a filter picks what a run of presses cancels; the line above keeps the
  totals of all your auctions, and so does the tab's count.
- Cancel Next Undercut Auction is a key binding (`NAOWHFOREVER_MARKET_CANCEL` in `Bindings.xml`, set on the Key
  Binding card or in the game's Key Bindings), unbound until you set it. `CancelAuction` needs a hardware event and
  a binding's press is one, so each press cancels one auction, the one Cancel Undercut would. It was chosen over an
  override binding put on while the page shows: `SetOverrideBinding` is refused in combat, so opening or leaving the
  page in combat would leave the key wrong until combat ends, and it would need a second place to pick the key.
  Away from My Auctions the key does nothing; with The Market not loaded it says so (`Core/Commands.lua`).
- Items Ahead Allowed (`aheadAllowed`, 0 to 200) is how many items may be listed for less before an auction counts
  as undercut. The items ahead of an auction are the listed quantities, less your own, of every listing under its
  price, from the same check that finds the lowest (`Market.Listings`' rows, kept per item as price and quantity
  pairs until the page is opened again). At 0 any cheaper item is an undercut, as before the setting. With some
  ahead but no more than allowed, the row's pill reads "N ahead" in green, it sorts just before Lowest, and Cancel
  Undercut and the key pass it by.
- The listings read stop at `MAX_ROWS` (50) price rows, so the items ahead of an auction far down a long ladder are
  at least the number shown.
- An undercut row is a line taller (`ROW_TALL_H`): "Yours ..., lowest ..." and under it "N ahead" with its time
  left, which do not fit one line at 380 wide. The other rows keep two lines.
- Sell's listings are `Market.Listings`' rows for the item in front of you, the search Sell already sends: no
  query is added. They are a pane of their own between the form and Up Next (`View/Listed.lua`), under a head
  that folds them, "Listings (N)" with N the price rows. Open is the default, since the listings are what
  the price is set against; the fold is the account's (`marketListingsFolded`).
- A star after "Listings (N)" adds the item to, or takes it off, Blizzard's own auction house Favorites
  (`C_AuctionHouse.SetFavoriteItem`), so it shows in Blizzard's Favorites search; it keeps no list of its own
  and is apart from Up Next's Favourite (`marketSellFavourites`). It is on every listings pane: Sell, Shopping List and the full window's Buy. The key is the one the
  listings were asked for (`Listings.FavouriteKey`): a picked search result's or a commodity's, and for a bag
  item its whole key from `GetItemKeyFromItem`, not the level-free key Sell's gear search sends. As in
  Blizzard's window, with the Favorites full a star that is off is dimmed and does nothing, and with
  `FavoritesAreAvailable` false it is hidden. `AUCTION_HOUSE_FAVORITES_UPDATED` repaints it, so a change made
  in Blizzard's window shows; it calls `Listings.onFavourites`, not `onChange`, which My Auctions' checks read
  as a search answered.
- Blizzard's window is 538 tall, which leaves the Sell page about 458: the form takes 212 of it, so the list
  shows `ROWS` (4) rows of `ROW_H` (18) and the marker, and scrolls for the rest. A fifth row would leave Up
  Next one row once an item has a past post. Folded, the pane is its head, `HEAD_H` (22).
- While an item's listings are asked for, the pane keeps the height it had and reads Checking, so Up Next does
  not jump with every item; with nobody selling it is one line saying yours would be the only one.
- Under the form and the listings, Up Next had room for two rows. On Sell the panel widens to the page's
  `DOCK_W` (668) when the screen has that room right of Blizzard's window, and Up Next is a column of its own
  (`QUEUE.W`, 280) the page's full height beside them; the form keeps the narrow panel's 360. The other tabs stay
  380, and the tab bar stays 360 on Sell too, so the tabs never move under the cursor.
- Without that room the panel stays 380: it is clamped to the screen, so a wider one would slide over
  Blizzard's window. Up Next stays under the form with one-line rows (`QUEUE.COMPACT_ROW_H`, 22) and its count
  beside its title, and a row's price each moves to its tooltip. The room is looked at again whenever Blizzard's
  window is placed or moved (`Dock.Fit`, from `Move`).
- Sell picks its layout from its own width (`Page.Fit`, on every resize), so in the full window it has the
  column too. Its new sizes are fields of one table, `QUEUE`, and `Fit` is on the page table: the file's main
  chunk is at Lua 5.1's limit of 200 locals.
- A row is its price for one, to the copper, its quantity, and a green Yours pill when some of it is yours.
  The cheapest row that is not yours has the accent price: it is the one Sell prices against.
- The Your price marker is a thin row put before the first listing dearer than the price in the price box,
  so a price equal to a listing's lands after it, as the auction house sells the older auction first. It
  moves with every price typed, stepped or taken.
- A click on a row takes its price as a price set by hand (`Sell.TakePrice`), so Ask Before a Bad Post
  weighs it.
- Buy and Cancel are small buttons shown on the row under the mouse, made the first time a row is hovered:
  nothing is hidden behind a right-click, and the row's tooltip says what each does. A row of a price you
  share with others shows both.
- Buying is `Market.Purchase`, which listens to the game's answers only while a purchase waits.
  `PlaceBid`, `StartCommoditiesPurchase` and `ConfirmCommoditiesPurchase` need a hardware event each
  (Professions' Why: a commodity purchase started on its own was blocked), so nothing is bought outside a
  click.
- An item's Buy asks first (`ns.Confirm`, naming that auction's own item (`row.link`), since a piece of
  gear's listings hold every suffix of it, and the buyout), and the confirm's Buy is the click
  that calls `PlaceBid` with the buyout, as Blizzard's own `BUYOUT_AUCTION` popup does. It is done on
  `AUCTION_HOUSE_PURCHASE_COMPLETED` for that auction, and failed on `AUCTION_HOUSE_SHOW_ERROR`.
- A commodity takes the two clicks Blizzard's own buy dialog takes. The row's Buy, or the Buy of the
  how-many prompt below when the row holds more than one, is the first: it calls
  `StartCommoditiesPurchase` and the head reads Getting the price. The game's quote
  (`COMMODITY_PRICE_UPDATED`) opens the confirm with the total the game quoted, not The Market's sum, and
  the confirm's Buy is the second click, `ConfirmCommoditiesPurchase`. A quote that changes while the
  confirm is up asks again with the new total. Closing the confirm, leaving Sell, a refused purchase or
  `BUY_TIMEOUT` (15) seconds without a quote calls `CancelCommoditiesPurchase`, as Blizzard's dialog does when
  it hides. A purchase that succeeded, or one confirmed that the game has not yet answered, is never cancelled:
  the server answers that with "Internal auction error".
- The game sells a commodity cheapest first, so a row's Buy is for every item listed up to that row's price
  that is not yours (`Listings.Others`), and the tooltip says how many and about how much.
- With more than one to buy, the row's Buy asks how many first (`ns.PromptText`, filled in with them all),
  so part of a row can be bought: a number over the row's count buys the row's count, and one that costs
  more than you carry says so and asks the game nothing. The quote is then for the number typed.
- While it asks, the line under the box gives the total for the number typed and the price each, from the
  listings shown (`CostOf`), and the rows that number buys from are lit with the picked fill. Closing the
  prompt puts them back. The game's quote, not this total, is what the confirm then names.
- Cancel is My Auctions' confirm and `Auctions.Cancel`: one auction a click, never twice. The auction is the
  search result's own `auctionID` on a row that holds yours, which is what Blizzard's Auctions tab cancels
  from the same rows, offered only while `CanCancelAuction` says so.
- After a purchase or `AUCTION_CANCELED` the same search is sent again (`Listings.Again`).
- Sell offers all you carry of an item, as it always has, until a chip over the quantity box says otherwise:
  1, a number or All. A chip sets the quantity now and is kept as the default for that type of item: Trade
  Goods, Consumables, Recipes (`Enum.ItemClass`, read with `GetItemInfoInstant`) and everything else. The
  default is where the player is, on the form, because that is where it is wanted; no setting has to be found
  first.
- A default is a number, `sellQuantityTrade`, `sellQuantityConsumable`, `sellQuantityRecipe` and
  `sellQuantityOther`: 0 is all you carry, which every type starts at. The number chip's number is kept by type
  too (`sellNumberTrade` and the others, 20 until changed); a right-click on it asks for another with
  `ns.PromptText`, from `NUMBER_MIN` (2), since 1 has a chip of its own. Its tooltip says so, and names the type
  with the game's own class name (`C_Item.GetItemClassInfo`), so no class name is written or translated here.
- A quantity typed in the box is for that post only: the default stays, no chip is lit, and the next post of
  the item is back on the default. No quantity is ever more than you carry. Up Next's worth and the totals
  still count all of an item, since what is left stays in the queue.
- The chips sit on the form's label line, over the quantity box and right-aligned to the form, as
  `Parts.Pill`s. Beside the box they do not fit: the price boxes, the quantity box and "of N" leave under 130
  of the panel's 360 pixels, and a row of their own would cost Up Next a row.
- The Selling card has one Default Quantity row: each type's default beside a Reset button that puts them all
  back to All. A row for each type would need the game's class names as row labels, and a settings row's label
  is read by the search index when the game is not running.
- Blackwater Price (`tooltipOther`, off) adds one line under the auction price with the price at the other
  house you can reach: the realm's Blackwater house, or your faction's while you stand at a Blackwater
  auctioneer, then named with the game's own name for your faction. It reads `ns.AuctionOtherPrice` (QoL's
  Auction Prices), never a price table, and sends no query: the price is the release's, or your own scan or
  sighting made there. It reads as the stack prices do, to the copper.
- Until a scan at Blackwater tells which of the region's Blackwater houses is this realm's, that price is
  the middle of them, as your faction's is before your first scan.
  Price Graph's line on which house pays more waits for that scan (or a price seen there): a middle of
  other realms' houses is no reason to make the trip.
- Price Graph says the same under the picked item's header, with the price's age, and adds a second line
  when one house clearly pays more: what one item makes after the 5% cut at each house (`Market.AfterCut`),
  one less the other. Clearly is `CLEARLY_HIGHER`, a tenth of the lower of the two: closer than that is not
  worth the trip. They are two lines, not one, so each fits the header at the window's narrowest (about 376
  pixels beside the list) in every language; the header grows by `LINE_H` for each, and the Watch row and
  the chart move down with it.
- What The Market keeps per house (price history, sales, past posts) follows the house you are at
  (`ns.AuctionHouseKey`), so prices seen at Blackwater never draw into your faction's chart. Your characters
  are still told apart by realm and faction (`Market.HouseKey`).
- Movers are a switch over Price Graph's list, Items, Dropped and Rose (`Parts.Tabs`, as Buy's Watch List and
  Searches are): the same search list (`Market.Finder`) filled another way, so a row is picked and charted
  as any other. A row's price column carries today's price and the change, red for a drop and green for a
  rise, through the list's own `side` note, so the list has no second kind of row. A long name is cut as on
  every list, and the row's tooltip is the item's.
- `History.Movers` compares the last two days that have prices, whatever lies between them: each item's
  lowest on the last day against its lowest on the one before. That day is unpacked once with one `gmatch`,
  never with one `match` an item, which would read the whole day's string thousands of times.
- Thin markets are left out. An item needs `MOVERS_MIN_LISTED` (5) listed on both days where the count is
  known (an unknown count still counts, or history from before the counts would list nothing), and a price
  of at least `MOVERS_MIN_PRICE` (a silver) on both, so 1c to 2c is not +100%. Each list is its
  `MOVERS_TOP` (20) biggest moves of Uncommon or better items, biggest first. An item whose quality is not
  loaded yet is kept until it loads.
- They are worked out when the list is drawn and the history has changed since (`house.at`): after a scan,
  a sighting, or on opening the view, never per frame. They are worked out again when a kept item loads as
  Poor or Common. Only the listed items' prices and changes are kept.
- While Dropped or Rose shows, the writ filter is put away and the search takes its room; typing still
  searches every scan by name. The view you left is the one you come back to until a reload, as on Buy.
- The switch's labels are `Dropped (price)` and `Rose (price)` in the catalog: Dropped already means loot
  that dropped.
- Include Bank (`bagWorthBank`, off) adds the bank to Bag Worth. The bank can be read only while it is open,
  so each character keeps what it held (`marketBank`, by GUID through `Shared.CharacterData`): item ID to
  count, with bound items in a list of their own, since a bound item counts at its vendor price as in the
  bags, and items with no value (`hasNoValue`) left out, as the bag reader leaves them.
- It is read when the bank opens (`BANKFRAME_OPENED`) and a frame after a change while it is open:
  `PLAYERBANKSLOTS_CHANGED`, which a sort sends once a slot, and `BAG_UPDATE_DELAYED`, which is what QoL's
  Alt Item Counts reads the bank tabs on. Those two are listened for only between opening and closing.
  Closing dates what is kept and reads nothing: a change still waiting then is dropped, because a closed
  bank may read as empty and would wipe it. `BANKFRAME_CLOSED` can come twice, and the second does nothing.
- The tabs are `Enum.BagIndex.CharacterBankTab_1` to `_9`, the character's own bank. The account's bank is
  not counted: it is no one character's.
- It keeps at most `MAX_ITEMS` (500) different items a character. It is priced when the card is, from the
  current scan (`Worth.Each`, the bags' own rule), so a new scan reprices the bank too. An item the client
  has not loaded yet counts at its auction price alone until it has.
- The card says how old it is on a line of its own, "Bank as of 2 h ago" with what the bank would fetch, and
  Bags and bank under it; a bank not seen yet says to open it once. Beside Most Valuable there is no room
  for a longer total in the card's 260 pixels, so each is a row, a label left and coins right. The card's
  own total and its five items stay the bags': a click on one sells it from your bags, and Sell's queue
  never reads the bank.
- `Bank.Items()` gives the kept items and bound items, with a count of looks at the bank this session,
  for the Stat Weights' partner for the other hand; it gives nothing while Include Bank is off, so a
  bank no longer watched is not offered.
- With Include Bank off no bank event is registered and no frame is made. Turned on with the bank already
  open, it is read at the next visit.
- Mailbox Total (`tooltipMail`, off, under Tooltip Lines) adds one line to the tooltip of a mail in the inbox:
  what its attachments would fetch at auction, each at the price its own tooltip shows (`ns.AuctionPrice`)
  times its count, to the copper. A line an attachment would run to sixteen lines, so it is one total; a
  mail whose attachments have no auction price gets no line.
- Blizzard's inbox buttons build that tooltip in `InboxFrameItem_OnEnter`, a global their OnEnter, OnEvent
  and OnUpdate call by name, so a `hooksecurefunc` on it runs after each build and adds the line to the
  tooltip Blizzard already made. Nothing is set or hooked on the buttons, and the button is only read
  (`index`, `hasItem`). The hook goes in the first time the setting is on, and returns at once while it is off.
- The buttons' OnUpdate builds the tooltip again every frame while it is up. The total is therefore kept
  for `TOTAL_KEEP` (half a second) for the mail under the mouse: its `ATTACHMENTS_MAX_RECEIVE` (16)
  attachments are read twice a second, not sixty times, and a mail that changed is right half a second on.
- Collect Mail (`mailCollect`, off, on My Auctions) puts a Collect button beside the inbox, where the Alts
  button sits beside Send. Its menu takes All Mail, Sold Auctions, Bought Auctions, or Expired and Cancelled,
  each with how many mails it would open. All Mail is what Blizzard's Open All takes; the others match a
  mail as the Ledger does (`Ledger.MailKind`): the invoice type first, then the auction mail subjects.
- It takes one thing at a time, gold first, then each attachment, every `TAKE_DELAY` (0.15 s) and only while
  `C_Mail.IsCommandPending` is false, the pace Open All keeps. Each take scans the inbox from the top, as a
  mail emptied of its last attachment is deleted and the ones under it move up. Taking goes through the
  global `TakeInboxMoney` and `TakeInboxItem`, so the Ledger's hooks record each sale and failed auction.
- C.O.D. and GM mail are never taken, as Open All leaves them to the player. With full bags it still takes
  gold, so Sold works with no free slot, and says once that items stayed in the mail. An item that fails
  (`MAIL_FAILED` with its ID, such as a unique one you hold) is skipped; a failure with no item stops.
- Its OnUpdate runs only while collecting. Clicking Stop, the Send tab or closing the mailbox ends it, as Open All stops when its button hides.
- Average Price (`tooltipAverage`, off) adds "7-day average": the mean of the item's median price on each
  day that has one among the last `CHANGE_DAYS` (7) days of history, the window the change line looks back
  over, counted back from the last day with prices. It needs `AVERAGE_MIN_DAYS` (3) of them: two days are
  the change line's business, and a mean of two says less than either. It is the price for one, rounded to
  the nearest copper and shown to the copper, in both tooltip styles: under the change line in Detailed,
  under the Auction line in Compact.
- A bag tooltip is built again five times a second and a past day is one `match` over that day's string,
  so `History.Average` keeps its last answer, for that item and window, until the history changes.
- Craft Costs (`tooltipCrafts`, off, under Tooltip Lines) prices any recipe in the game, not only the ones your
  characters know: Professions' `RecipeData` names the item a recipe makes and the recipe item that teaches it,
  and `RecipeReagents` its materials. A recipe item shows what it makes and sells for, by its best outlet, then
  its materials and the profit for one craft. A crafted item nobody on the account makes shows Made by with its
  profession and the same line; one a character knows keeps its own Made by line, in Detailed. Both styles show it.
- Its materials are priced as Crafts' are, by Professions' `Shopping.BuyPrice`; one with no price leaves the
  cost out and says so, rather than reading a profit from part of a craft. With neither the materials nor the
  item priced there is no line. It needs Professions loaded, which holds the recipe data.
- The index of recipe items and crafted items is built once, on the first hover with Craft Costs on, and each
  hover prices one recipe into one reused table, since a bag tooltip is built again five times a second.
- Fills Crates and Writs (`tooltipOrders`, off, under Tooltip Lines) names the Waylaid Crates and Craftsman's Writs a
  material fills, from QoL's `WaylaidCrates` and `WritRequests`, crates with how many they take; writs only the other
  side can take are left out (`WRIT_SIDE`). The reverse index is built once, on the first hover with it on and that
  data loaded (nothing while QoL is off), and a tooltip lists the first `MAX_FILLS` (3) by item ID, then how many
  more: a cloth or bar can fill a dozen.
- A modified click on an item row (Finder's lists, Browse and the Ledger) goes to Blizzard's
  `HandleModifiedItemClick`, so Shift links it in chat and Ctrl opens the Dressing Room, and the row is not
  picked. Browse links the auction's sample link, which keeps a suffix. Ledger rows are Frames, so their
  `OnMouseUp` checks the mouse is still over the row, as a Button's click would.

## Checking

`lua5.1 Tools/regression/test-market-sell.lua` covers the queue, the prices and posting offline,
`test-market-auctions.lua` My Auctions and the items ahead, `test-market-auctions-page.lua` its page, filter and
key, `test-market-worth.lua` the price history, Bag Worth and Best
Way to Sell's verdict, `test-market-tooltip.lua` the tooltip lines and Shift swapping their stack prices, `test-market-chart.lua` the price
chart, `test-market-crafts.lua` Crafts, `test-market-farm.lua` Farm, `test-market-runs.lua` gathering
runs, `test-market-extras.lua` sales, `test-market-ledger.lua` the Ledger's recording,
`test-market-resale.lua` the posts it counts, each item's resale and sell rate and their tooltip lines, and
`test-market-ledger-page.lua` its page; all load the rules through `Tools/regression/market_world.lua`.
`test-market-dock.lua` checks the panel and the tabs beside Blizzard's window, `test-market-house-tabs.lua`
those tabs' look, `test-market-window.lua` the window free and docked, `test-market-move.lua` Shift + drag
and the spot kept, `test-market-shopping.lua` the
Shopping List page, `test-market-tabs.lua` the tab bars, `test-market-searches.lua` the saved searches, running them
and their share string, `test-market-search-view.lua` Buy's Watch List and Searches views, and
`test-market-sniper.lua` the Sniper's rounds, finds, buying and pacing.
`test-market-sell-listings.lua` covers the listings under Sell's form, buying and cancelling from them,
`test-market-favourite.lua` the Favorites star on their head, and
`test-market-sell-quantity.lua` the quantity chips and each type's default.
`test-market-houses.lua` covers the other auction house's price and what is kept per house,
`test-market-movers.lua` the movers, and `test-market-buy-watch.lua` Price Graph's list, its views and its header.
`test-market-bank.lua` covers Include Bank: what is kept of the bank, its worth and its lines on the card,
`test-market-mail.lua` Mailbox Total and `test-market-collect.lua` Collect Mail.
`test-market-sell-ask.lua` builds the Sell page on stub frames (`market_sell_page.lua`) for Ask Before a Bad Post,
`test-market-sell-marks.lua` for favourites and hidden items, `test-market-sell-undercut.lua` for Undercut's Percent
and Fixed Amount and the Starting Bid, `test-market-sell-past.lua` for your past posts, and
`test-market-sell-chart.lua` for the price chart under the listings in the full window.
In game, at an auctioneer, with The Market on:

1. Blizzard's window opens as the game draws it, with The Market's panel docked to its right, top to
   bottom, on Sell with your bags in Up Next, most valuable first. Blizzard's Buy, Sell and Auctions
   tabs all work as without The Market.
2. The panel's tabs read Buy, Sell, My Auctions and Shopping List, every label whole, with counts after
   Sell's and My Auctions'. With Professions off, Shopping List is not there.
3. Farm, Price Graph and Reagents follow Blizzard's Auctions tab in one row, as tall as its tabs, in
   their font and art, none picked; Scan Prices follows them. With EllesmereUI's skin on, they are the
   same flat dark tabs as Blizzard's, the same height and font, and a picked one has the line under it.
4. The first item's listing count fills in top right, and its price is one step under the cheapest that
   is not yours; the line under the item says how far under, or that yours is already the cheapest.
5. Post posts it, the next item comes up, and the bar's total counts up. With Post With Keys on, Space
   does the same; with it off, Space does nothing in the panel.
6. With Post With Keys on, Up and Down step the price to just under the next listing; typing a price
   makes it yours.
7. Right-clicking a bag item picks it on the panel's Sell, and Blizzard's Sell tab takes it too. Post on the
   panel posts it.
8. The panel's X closes it, and nothing appears above Blizzard's window. Leaving the auctioneer and coming
   back opens the panel again.
9. Professions' Shopping List (and Search Favorites AH, Disenchant Deals) sits to the right of the
   panel, never on top of it; with the panel closed, beside Blizzard's window.
10. My Auctions lists your auctions, undercut first, checks each item, and marks the undercut ones; a
    commodity auction's price is the price for one (check against Blizzard's Auctions tab).
11. Cancel asks first and cancels; Cancel Undercut cancels one per press; the list reads again.
12. Sell and My Auctions show their counts on their tabs; My Auctions turns orange when one is undercut. Buy shows,
    in green, how many watched items are at or under your price.
13. A piece of gear on Sell, with someone else's listed at 2s 55c, has a copper box and, on Match the
    Cheapest, is priced at 2s 55c; it posts, and Blizzard's Auctions tab lists it at 2s 55c.
14. Set Selling's Undercut to Match the Cheapest: Sell prices at the cheapest listing that is not yours
    and says it matches it. One Silver puts a commodity a silver under, and gear a silver under as before.
15. The panel fits the auction house's height at your UI scale, with Up Next showing several items.
16. Farm docks The Market's window right of Blizzard's, top to bottom, ending at the screen's right edge, and
    the panel goes; Farm shows as picked. The map, the zone list and the picked item's strip lay out without
    overlap; at 700 wide the strip drops its 14-day line. Price Graph and Reagents do the same: Price Graph's
    list, chart and Watch row with Stop Watching fit, Reagents' list and description fit beside its search.
17. Search Favorites AH, Disenchant Deals and the Shopping List sit to the right of the docked window.
18. Clicking the picked tab again, or the window's X, closes it and the panel comes back; so does a Bag
    Worth row or Farm's Sell button, on Sell with that item. The window's own tabs move the picked tab.
19. Dock Farm, leave the auctioneer and come back: the panel opens, not Farm. Away from it, `/market` opens
    the window free, at its own spot and size.
20. Shift + drag on Blizzard's window, the panel or the docked window moves Blizzard's window with them;
    a drag without Shift does nothing. Opening and closing your bags, the character window or the map
    keeps it there, and so does leaving and coming back. Dragged right, the docked window narrows to stay
    on screen. With The Market off, it opens where the game puts it.
21. On Shopping List, with a Shopping List on this character and on an alt on the same realm and faction:
    your materials come first, then the alt's, each reading "N more for <alt>". Buying the alt's row's
    item in Blizzard's buy dialog lowers the alt's row, yours does not; on the alt, its list shows what
    was bought. Buying with your own row picked lowers your row.
22. With The Market off, Blizzard's window has no tabs of The Market's, no panel and Scan Prices sits
    after its Auctions tab.

Away from the auction house:

23. With Bag Worth on, opening your bags shows it above them: the total, and the five most valuable
    items; the same five are numbered on their slots, in Blizzard's bags and in EllesmereUI's.
24. Selling or looting changes the card and the numbers.
25. At the auction house, clicking a Bag Worth row picks it on the panel's Sell page.
26. A stack's tooltip shows Stack of N with its worth; after scans on two days, the change line shows.
27. A green or blue weapon or armour shows a Disenchant line with Professions loaded.
28. `/market`, `/nfmarket` and the key binding open The Market's window on Farm, with Farm, Reagents and
    Price Graph along the bottom. It drags, and opens where you left it.
29. Log in on an alt with The Market on and open its profession: its recipes show under its name.
30. A crafted item's tooltip shows Made by and its materials' cost; a material's shows Crafts into.
31. Farm lists the zones for your Herbalism and Mining, richest first, each with its best items.
32. Picking a zone draws its map with every herb and vein: bigger pins for more gold, a gold line for
    the loop, faded pins for nodes you gathered in the last ten minutes.
33. Herbs, Veins and Nodes I Can't Gather Yet change the map, the loop and the list.
34. Start Loop places a waypoint at the nearest stop and the next as you reach each: within 15 yards
    of it, or when you gather a node near it. The Waypoint Pin's navigator skips to the next stop, as
    does the Skip to Next Stop key binding. After the last stop the first is placed again.
35. Clicking a pin shows its item in the strip: price, the last 14 days, what you hold. With Farm docked
    at an auctioneer, Sell picks it on the panel's Sell page.
36. Gather a few herbs or veins: Farm's picked item shows what you hold of it.
37. Farm's list head reads your Herbalism, Mining, Skinning and Fishing skill.
38. Ten minutes without gathering, then another gather, starts a new run that counts toward Farm's
    learned yields.
39. After three of a node, its pins on Farm are priced from what you gathered; after a five-minute run
    the zone reads "you made ... an hour".
40. After an auction sells, My Auctions shows what you sold in the last 7 days on a line of its own, and the item's
    tooltip shows "You sold N" with the price and when.
41. Farm's strip draws the item's last 14 days once two days have scans.
42. With Fishing learned, Farm lists fishing rows (the Fishing icon first, then the best catches) beside
    the gathering rows, and the Fishing filter takes them out. A fish row's map says to fish anywhere
    until a pool is learned; its strip shows the best catch and what A catch is worth.
43. Fish from a school (Oily Blackmouth, Firefin Snapper, Floating Wreckage): a pool pin appears where
    you stood. Unverified: that a pool's catch names the pool as its loot source (`GetLootSourceInfo`).
    If it names the bobber instead, no pool is ever recorded.
44. Reagents, away from an auctioneer too: each reagent in your bags, with Craft beside the ones worth
    crafting; a click opens every recipe it goes into, and an unlearned one's click sets a waypoint to
    where you learn it.
45. Typing in Reagents' search finds any reagent by name, carried or not.
46. With Professions on and a scan taken, each Crafts row shows Sell, Disenchant or Vendor under Sells
    for. A green your characters craft that disenchants for more than it sells shows Disenchant, at its
    tooltip's Disenchant line times what it makes, and sorts by that profit; the Disenchant tab lists
    only those, and the green's tooltip reads "profit ... (Disenchant)".
47. Tooltip Style on Compact: a stack of cloth in your bags shows Auction and Vendor, one line each, with
    no The Market header and no Market Price line above them; a green adds Disenchant. Back on
    Detailed, the tooltip is as it was.
48. Stack Prices on the same stack: Each Item, Whole Stack and Both change Compact's Auction and Vendor
    lines. Whole Stack and Both read "Auction x20" on the left with the stack's price on the right; Each
    Item reads "Auction" with no count. On Detailed, Whole Stack shows Stack of N and no Market Price
    line, Each Item the Market Price line and no Stack of N, and Both the two.
49. Best Way to Sell on: the cloth reads Best: Auction (or Vendor, when a vendor pays more after the cut)
    and by how much. A green reads Best: Disenchant on an enchanter who can disenchant it when its
    materials fetch more, never on a character without Enchanting; an item with no scan price reads
    Better: and names only what it beat.
50. The Market's settings page has Disenchant Deals: Professions' Disenchant Deals rows (with Professions
    loaded). Turning one on there turns it on in Professions too.
51. The Market's settings page has Key Binding: set a key there and it shows the same in the game's Key
    Bindings menu (Open The Market). The key opens The Market's window and a second press closes it.
52. Price Graph lists the items in your bags that have a scan price, most valuable first, and draws the first
    one's median price each day once two days have scans: its highest and lowest price on the left, the
    change over the week top right. Hovering it names the day and its price.
53. Typing two letters or more in Price Graph's search lists the items in your scans with that in their name;
    picking one draws its chart. Clearing the search lists your bags again.

Back at an auctioneer:

54. The panel opens on Buy as Blizzard's window does. Clicking Blizzard's Sell or Auctions tab moves the panel to
    Sell or My Auctions, and Buy back to Buy; a tab picked on the panel stays until Blizzard's tab changes.
55. On Buy, type two letters of an item in your scans, pick it, set a price and press Watch: it joins the list,
    marked in blue. With the search empty, the list shows only watched items, at or under your price first in green.
56. A watched row's x and the Stop Watching button take it off the list.
57. With a watched item at or under your price, on Sell the panel shows the green line; clicking it opens Buy.

Away from it again:

58. Price Graph still has the Watch box for the item it shows, and its list is your bags, not the Watch List.
59. Best Way to Sell on, Auction Margin at 1s: a stack of cloth whose auction price beats its vendor price
    by under a silver each after the cut reads Best: Vendor and "Auction only +..."; at 0 it reads Best:
    Auction again. With Best Way to Sell off, Auction Margin is dimmed and says it needs it.
60. Price Graph's filter: All Writs lists the Craftsman's Writs in your scans, by name; a profession, named in
    your client's language, lists only its own; typing searches within it; All Items goes back to your bags.
61. On a character without Mining, tick Veins and Plan at max skill: Farm lists the vein zones, and a
    zone's map shows its veins faded with a loop through them. Untick it and the list empties again.

Back at an auctioneer, on Sell:

62. Type a price a tenth of the cheapest listing and press Post: a confirm names the item, your price and
    the cheapest listing, and nothing is posted. Cancel or Escape posts nothing; Post Anyway posts it. An
    item under For a Vendor asks against the vendor's price. A post at the suggested price never asks.
63. With Post With Keys on, Space opens the same confirm and Enter posts it. With Ask Before a Bad Post
    off, the low price posts at once.
64. Right-click an Up Next row and pick Favourite: it moves to the top with a gold star on its icon, and
    is still there after a /reload and on an alt. Remove Favourite puts it back.
65. Right-click a row and pick Hide from Sell: it leaves Up Next, the Sell tab's count drops by one and
    Hidden (1) appears at the bottom. Clicking Hidden lists it; its right-click has Show in Sell, which
    puts it back. Bag Worth and the item's tooltip read the same as before it was hidden.
66. Set Selling's Undercut to Percent: Undercut Percent lights up (Undercut Amount stays dimmed and says
    what it needs), and at 10 a commodity with a cheapest listing of 1g is priced at 90s, and gear 10% under
    to the copper. With your own listing the cheapest, it still matches yours.
67. Fixed Amount with Undercut Amount at 5s: the same commodity is priced at 95s, gear 5s under.
68. Turn on Starting Bid: a piece of gear on Sell shows a Starting Bid row between the price and the
    duration, with gold, silver and copper, and every control still fits the panel; a commodity shows no
    such row. Post with a bid of half the price: Blizzard's Auctions tab lists the auction with that bid
    and your buyout, and no "Internal auction error". A bid at or over the price greys Post and says the
    buyout must be higher. Left blank, the post is a buyout only.
69. Post an item, then bring the same item up on Sell again (another stack, or after cancelling it):
    under the post line it reads "Last post:" with the price each, the quantity and Today. Clicking it
    puts that price in the price box. A post the auction house refuses adds nothing.
70. Post the same item at a second price: All 2 appears on the right of that line, and its menu lists both
    with their durations; picking one takes its price. The lines are still there after a /reload and on
    an alt on the same realm and faction, and the line fits the panel beside All.

At an auctioneer, on the panel's Buy tab:

71. Watch List and Searches switch the page, both labels whole. Searches opens on Recent, or on your first list.
72. Search in Blizzard's Buy tab with a category picked, a level range and a quality unticked: the search shows at
    the top of Recent with those under its name. Clicking it runs it again in Blizzard's window, with the category
    picked in Blizzard's list and the name in its search box.
73. The + on a recent search offers your lists and New List. With a list shown, Save Search keeps what Blizzard's
    window has now, and says so when it is already there.
74. A saved search's right-click menu has Rename, Exact Name, Max Price, Move Up, Move Down and Delete; its x deletes
    it. A max price shows on the row as "Up to ...". Unverified: with Exact Name ticked, the results are only items
    of exactly that name.
75. The list button's menu has New List, Rename List, Delete List (it asks first), Import List and Export List. An
    exported string pasted into Import List makes a new list with the same searches; a cut or changed string says
    it is not a search list.
76. After running a saved search with a category, buy an item and a commodity in Blizzard's window: no blocked
    action, no Lua error.
77. Click a saved search while Blizzard's results are still loading: it runs once the auction house is ready.
78. On an alt, the lists and Recent are the same.

On My Auctions, with several auctions up and some undercut:

79. The filter box under the totals lists only the auctions with what you type in their name, and Cancel Undercut's
    count follows it; a name nothing matches says so. Clearing it lists them all.
80. An undercut row is taller than the others: "Yours ..., lowest ..." and under it "N ahead" with its time
    left. N is the items listed under your price that are not yours (check against Blizzard's listings).
81. The Market's settings, Key Binding: set Cancel Next Undercut Auction to a key. On My Auctions each press cancels
    one undercut auction, the next one listed, with no blocked action; with a filter typed, only auctions it lists.
    On another tab, or away from the auction house, the key does nothing.
82. The Market's settings, My Auctions: set Items Ahead Allowed above an undercut row's N. The row turns to a green
    "N ahead", drops out of Cancel Undercut's count and the tab's orange count, and the key passes it by. Back at
    0, it is undercut again.

Prices kept as you go, at an auctioneer, with QoL's Scan Prices Button or The Market on:

83. Search Blizzard's Buy tab for an item and hover one in your bags: its Market Price is the row's price
    and reads "1m ago", while Scan Prices still says when the last scan was. `/dump
    NaowhForever.AuctionListed(itemID)` is the row's Available.
84. Unverified: what a browse row's price is for an item with bids only. If such an item gets a Market
    Price, `minPrice` is a bid there and rows without a buyout need leaving out.
85. Pick an item on the panel's Sell page: once its listings show, its tooltip price is the cheapest listing.
    Post it under that: the tooltip price is your post's.
86. Search "of the Monkey" on a green with random suffixes whose scan price is lower than every row: its
    Market Price does not go up.
87. Price Graph, on an item just seen at a lower price than today's scan: today's point is the lower price.
88. With the Scan Prices Button and The Market both off, browsing changes no tooltip price.

Scan Prices, at an auctioneer:

89. Press Scan Prices: chat says to wait, the button counts up in percent, and chat ends with "Last scan
    1m ago: N items priced".
90. Press it again inside 15 minutes: chat says the fast scan is free again in Nm and that this one reads
    page by page, the button counts items ("1500 items"), Blizzard's Buy tab fills with every item, and
    it ends with the same "Last scan" line. Unverified offline: that an empty browse query returns every
    item on Forever, how many rows a page holds and how long a whole house takes; if it returns nothing
    the scan says "The auction house returned no listings" and the old prices stay.
91. Compare a few items' Market Price after a page by page scan with Blizzard's Buy tab: the same lowest
    price, and `/dump NaowhForever.AuctionListed(itemID)` is the row's Available.
92. During a page by page scan, search for something in Blizzard's Buy tab: chat says the scan stopped
    because another search took its place, and your results show. Leave the auctioneer during one: chat
    says the scan stopped because the auction house closed.
93. With The Market's Sell page open and searching, a page by page scan still finishes, and Sell still
    prices its items.
94. Scan on Opening on, older than 15 min: opening the auction house a second later starts a scan by
    itself and says so; opening it again a minute later starts none. Off (the default), opening scans
    nothing. With favourites set, Blizzard's favourites show first and the scan follows.

Listed counts in the price history:

95. After a scan, hover today's point on Price Graph: the day, its price and "N listed", the number
    Blizzard's Buy tab shows as Available after a page by page scan.
96. A day scanned before this version shows its price and no "listed" line, and its chart is unchanged.
97. After the next day's first scan, yesterday's point still shows its count (`/reload` first, so it is read
    from the saved data).

The listings on Sell, at an auctioneer:

98. Pick a commodity several people sell: under the form, Listings (N) lists each price with its quantity,
    cheapest first, four rows and a scroll bar for the rest, and Up Next still shows items under it. Nothing
    is cut off at the panel's right edge, in the Naowh look and the Forever look.
99. The cheapest listing that is not yours has a blue price. A thin Your price row sits where the price in
    the price box lands; typing a price, or Up and Down with Post With Keys, moves it.
100. Click a listing: its price is in the price box and the line under the item reads set by hand. Click one
     far under the others and press Post: Ask Before a Bad Post asks.
101. Post one of the item, then pick it again: its row has a green Yours pill. Hovering it swaps the pill for
     Cancel; Cancel asks as My Auctions does, Yes takes the auction down with no blocked action, and the
     list reads again without it.
102. Hover a row that is not yours: Buy shows at its right edge and the tooltip says it asks how many, up to
     how many are listed at that price or less. Press Buy on a commodity's second row and accept how many (step 116): the head reads
     Getting the price, then a confirm names the quantity, the item and the total. Cancel buys nothing. Buy
     buys it, with no blocked action and no Lua error, the head reads Bought N and the list reads again.
103. On a piece of gear someone else sells, Buy asks with its buyout, and the confirm's Buy buys that auction.
104. With less gold than a row costs, Buy says you do not have enough money and asks nothing.
105. Click the Listings head: the rows fold away and Up Next takes the room. It is still folded after a
     /reload and on an alt. An item nobody sells reads "No listings: yours would be the only one."
106. Unverified in game: that a commodity row holding your items and another seller's carries your auction's
     ID. If Cancel does nothing there, the row's ID is the other seller's and `CanCancelAuction` should have
     hidden it.

The quantity chips on Sell:

107. Over the quantity box, right-aligned to the form, are three chips: 1, 20 and All, with All lit, and the
     quantity box reads all you carry. Nothing overlaps the Quantity label or "of N", in both looks.
108. Pick a stack of ore and click 20: the quantity is 20 (or all you carry, if fewer), 20 is lit and Post
     reads Post 20. Pick another trade good: it offers 20 too. A potion still offers all.
109. Hover a chip on a trade good: it reads Default for Trade Goods, in your client's language; on a piece
     of gear, Default for other items.
110. Right-click the number chip, type 40 and Save: the chip reads 40 and the quantity is 40. A potion's
     number chip still reads 20.
111. Type 7 in the quantity box and post: 7 are posted, no chip is lit while it is typed, and the next ore
     offers the default again.
112. The Market's settings, Selling: Default Quantity lists each type's default, and Reset puts them all back
     to All.

Shift on a stack's tooltip, away from the auction house too:

113. With Shift Swaps Stack Prices off (the default), holding Shift over a stack in your bags changes none of
     The Market's lines.
114. Turn it on with Stack Prices on Each Item and hover a stack: holding Shift shows Stack of N (Compact:
     "Auction x20" with the stack's price) and letting go puts each item's price back, while the tooltip
     stays up. On Whole Stack it is the other way round, and the Market Price line comes and goes with it.
     On Both nothing changes.
115. With it on: Shift-click a bag item into chat still links it, Shift over a piece of gear still shows the
     compare tooltips, and no error or blocked action shows in or out of combat. In EllesmereUI's bags the
     lines follow Shift the same way.

Buying part of a commodity row, on Sell at an auctioneer:

116. Buy on a commodity row with several listed asks how many, up to all of them to that row, filled in with 1.
     Typing a number and pressing Buy gets the price for that many, and the confirm names that
     number and its total; a number over the row's count buys the row's count. With one listed, it goes
     straight to the price.

The other auction house's price:

117. With Blackwater Price off (the default), tooltips are as before. On, an item the release's prices or
     your scans price at Blackwater shows a Blackwater line under its auction price, in both tooltip styles.
118. Price Graph: the picked item's header has a muted line, "Blackwater: ... each, ... ago", and a second
     line when one house clearly pays more, saying how much after the cut. The Watch row and the chart sit
     under them with nothing overlapping, in both looks, and docked at 700 wide.
119. At a Blackwater auctioneer (Booty Bay), `/dump NaowhForever.AuctionHouseKey()` ends in Blackwater, a
     tooltip's Market Price is Blackwater's and the extra line is named for your faction. Scan there, leave,
     and hover an item: Market Price is your faction's again and the Blackwater line reads the scan's price.
120. Unverified in game: at a city auctioneer, `/dump UnitFactionGroup("npc"), C_PvP.GetZonePVPInfo()` is
     your faction and "friendly", and `NaowhForever.AuctionHouseKey()` ends in your faction. In Booty Bay
     the first is nil, the second is not "friendly", and the key ends in Blackwater.

Movers on Price Graph:

121. Over Price Graph's list are Items, Dropped and Rose, every label whole, in both looks. With prices on
     one day only, Dropped and Rose say they need prices on two days.
122. After scans on two days, Dropped lists up to twenty items, the biggest drop first, each with its icon,
     name, today's price and the percent in red; Rose the same in green. The first is picked and its chart
     drawn; clicking another draws that one's.
123. No row reads +100% for an item worth coppers, and an item with one or two listed is not there.
124. On Dropped or Rose the filter button is gone and the search is as wide as the list; typing finds any
     item in your scans. Items brings your bags and the filter back.

Include Bank, with Bag Worth on:

125. With Include Bank off (the default), the Bag Worth card is as before. On, before visiting a bank, the
     card has a line "Bank not seen yet: open it once", inside the card.
126. Open the bank and close it: the card reads "Bank as of just now" with what the bank would fetch, and
     Bags and bank under it with the sum, both inside the card in both looks. An hour later it reads "Bank
     as of 1 h ago". The total top right and the five items are still your bags'.
127. Move a stack from your bags into the bank and close it: the bank's line goes up by it and the bags'
     total down. Unverified in game: that a move within or into a bank tab sends `PLAYERBANKSLOTS_CHANGED`
     or `BAG_UPDATE_DELAYED`; if neither comes, what is kept is the bank as it opened.
128. A soulbound item in the bank counts at its vendor price, and a quest item with no sell price not at all.
129. On another character the card reads not seen yet until that character opens its own bank. Sell's Up
     Next lists no bank item.

Mailbox Total, at a mailbox:

130. With Mailbox Total off (the default), a mail's tooltip in the inbox is Blizzard's own. On, a mail with
     several attachments reads "Attachments: ... at auction" under Blizzard's lines, the sum of each
     attachment's Market Price times its count; a mail with one stack shows the item's tooltip and the line
     for the whole stack.
131. A mail with money or a C.O.D. charge keeps Blizzard's money line, with the Attachments line under it. A
     mail with no attachments, or only items with no Market Price, has no line.
132. Take one item out of a mail with several while hovering it: the line drops by it within a moment. Open
     and take mail, and send mail with attachments: no blocked action and no Lua error, in or out of combat.
133. With Tooltip Lines off, the line is gone.

Average Price on tooltips:

134. With Average Price off (the default), tooltips are as before. On, an item with prices on three or more
     of the last seven days reads "7-day average" with a price to the copper, under the change line; an
     item with one or two days of prices has no such line.
135. The average is between the lowest and highest points of the item's last week on Price Graph. On
     Compact it sits under the Auction line.

Which house pays more, on Price Graph:

136. Before any scan at Blackwater, Price Graph shows Blackwater's price for an item but no "After the cut"
     line. After a scan there, the line appears for items whose prices differ by a tenth or more.

Full Window:

137. With Full Window off (the default), the auction house is as before: Blizzard's window with the panel.
     Turn it on at an auctioneer: Blizzard's window disappears and The Market's window covers its place, on
     Buy, with Buy, Sell, My Auctions, Shopping List (with Professions), Farm, Price Graph and Reagents tabs.
     Nothing of Blizzard's window shows or takes a click around it, its tabs and Scan Prices included.
138. On Buy, type a name and press Enter: the results list cheapest first, by name, lowest price and how many
     are listed, and the search is in the Searches view's Recent. Pick a category from the menu: the search
     runs in it. Scroll near the end of a long list: more come in. The column headers sort.
139. Click a result: its name and listings show under the list. A commodity's Buy asks how many, then the
     game's price, then buys; the listings refresh. A gear piece's Buy asks and buys that auction. Clicking a
     listing takes no price and there is no "Your price" line. Your own listing offers Cancel.
140. Pick a Watch List item, and a saved search from the Searches view: the item's listings, and the search's
     results, show beside them.
141. On Shopping List, pick a row and buy some of a commodity there: the row's count drops, on your list or on
     the alt's whose row it was.
142. Sell, My Auctions, Farm, Price Graph and Reagents work as in the panel and window, at the window's width.
     With Post With Keys on, Space posts on Sell. Right-click a bag item: Sell opens with it.
143. Scan Prices in the title bar scans, and the scan line beside it updates. Shift + drag the window: the
     auction house moves with it and is there next visit.
144. Click the Blizzard button: Blizzard's window is back with the panel, its tabs and a The Market button above
     its top right. That button brings the full window back. Leave and come back: the full window again.
145. The window's X, and Escape, close the auction house. Turn Full Window off at the auctioneer, and The Market
     off: Blizzard's window comes back each time, with the panel or alone. No Lua error, taint or blocked action
     at any step, in or out of combat.

Sell's Up Next column:

146. With room right of Blizzard's window, open Sell: the panel widens and Up Next is a column on its right,
     top to bottom, with ten or more items. The form and listings on the left look as on the narrow panel.
     Buy, My Auctions and Shopping List are the narrow panel, and the tabs stay where they were.
147. Shift + drag Blizzard's window to the screen's right edge: the panel goes narrow, with Up Next under the
     form in one-line rows, its count beside "Up Next", and a row's price each in its tooltip. Drag it back: the
     column returns. The panel never covers Blizzard's window.
148. With Full Window on, Sell has the column on the right, at the window's width.
149. With TradeSkillMaster on, open the auction house: TSM's window opens and none of The Market's panel, tabs
     or window shows over it. Scan on Opening does not scan.
150. Click TSM's Switch to Default UI: Blizzard's window shows with the panel beside it, and Farm, Price Graph
     and Reagents after TSM's tab. Dock Farm, then click the TSM tab: the docked window and the panel go, and
     TSM's window shows alone. Switch back: the panel returns at its full width.
151. Turn on TSM Prices: an item TSM has priced shows its TSM lowest buyout on its tooltip as "each, TSM", and
     The Market's Sell and Bag Worth use it. An item TSM has not priced shows our scan's price and age.
     Run Scan Prices: for the next hour every item shows the scan's price and age instead of TSM's, Watch List
     included.

The price chart in the full window:

152. With Full Window on, open Sell: the item's price chart fills the left column under its listings, down to
     the posted bar. Skip: the chart shows the next item. Fold and open the listings: the chart grows and
     shrinks with them. An item with Starting Bid and Last post rows still has a readable chart.
153. On Buy, pick a search result: its price chart is beside its listings, and the listings' buttons still fit.
     Hover the chart: the day and price. Do the same on Shopping List.
154. Turn Full Window off: the panel's Sell, widened or narrow, has no chart, and Price Graph is as before.
155. With Full Window on, on Buy, press Scan Prices inside the fast scan's 15 minutes: the list goes back to its
     hint and stays there while the scan reads its pages, with no freeze and no Lua warning. Search a category
     with thousands of items and scroll to its end: more rows load and the game stays smooth.
156. With Full Window off, on Shopping List, pick a row: its listings show under the list, and the list
     shortens to make room. Buy some of a commodity there: it is bought, the row's count drops on your list
     or on the alt's, and no Lua error, taint or blocked action. Then buy in Blizzard's own window: its Buy
     Now still works. Pick another row: the listings follow it. Switch tabs and back: no listings until you
     click a row again, and opening the tab sends no search.

The Ledger:

157. Turn on Record Gold in The Market's settings. Sell a stack and a single item to a vendor, use Sell All Junk,
     buy something and buy one back: open `/market`, Ledger, Sales and Purchases list each with the merchant's
     name, the right count and price, and no Lua error.
158. Repair at the merchant, fly somewhere, train a spell, send a mail, loot coins and hand in a quest that pays
     gold: Other lists each as Repair, Flight, Training, Postage, Loot and Quest, with spending in red.
159. Buy an item and a commodity in Blizzard's auction house window: Purchases lists both with their price.
     Post an auction: its deposit shows in Other as Auction Fees.
160. After an auction sells, take its gold from the mailbox, by its mail and by Open All: Sales lists it once,
     with the buyer and the gold you got less the deposit, and Other lists the deposit back as Auction Fees. Take
     an expired auction's item back: Failed lists it; with full bags, click it: nothing is listed until it really
     comes out of the mail, then once.
     Bid on an auction under its buyout: nothing in Purchases. Outbid: the refund is not in Other. Win it: it is in
     Purchases at your bid once you take it from the mail.
161. Summary: the gold line runs over the picked range, hovering a point shows its time and gold, the cards
     match the lists, and "Last day" is today's change. Pick another character and All Characters: the line
     and the cards add up the picked ones.
162. Sort each column both ways and filter by name: the list and its foot line follow. Scroll a long list: smooth.
     Pick Auction in Sales' Type: only auction sales, the foot line their total; the Type list offers only types the
     tab has. Switch to Other and back: Other is on All Types, Sales still on Auction, after a reload too.
163. Turn Record Gold off: the Ledger keeps what it has, says it is off, and nothing more is recorded.
164. With Auctionator loaded, run its scan and turn on Auctionator Prices: an item Auctionator has priced shows
     Auctionator's price on its tooltip as "each, Auctionator", and The Market's Sell, Bag Worth and Professions'
     costs use it. An item Auctionator has not priced shows our price and age. Run Scan Prices: for the next hour
     every item shows the scan's price and age instead of Auctionator's. Disable Auctionator and reload:
     the row is unavailable and prices are our own again.
165. On a commodity with several listings, hover the third row and click Buy: under the box it reads the total and
     the price each for 1, with the cheapest row lit. Type 0, a word, a number inside the second row and one past
     the third: no line and no rows lit, then the first two lit, then all three, totalled only up to the third.
     Type more than you can pay: it says so. Cancel: the rows go back. Buy: the confirm's total matches the line.

Collect Mail, at a mailbox:

166. With Collect Mail off (the default), the inbox is Blizzard's own. On, a Collect button sits beside the
     inbox. Its menu lists All Mail, Sold Auctions, Bought Auctions and Expired and Cancelled, each with a count.
167. With sold, expired, cancelled and won auction mail and a mail from another character, pick Sold Auctions:
     only the sold mails' gold comes out, the button reads Stop meanwhile, and the Ledger's Sales lists each once.
     Bought Auctions and Expired and Cancelled take only theirs; All Mail takes the rest.
168. A C.O.D. mail stays. With full bags, Sold still takes gold, and Expired says items stayed in the mail.
169. Click Stop, the Send tab, or close the mailbox, part way: it stops. No Lua error and no blocked action, in or out of combat.

Craft Costs on tooltips:

170. With Craft Costs off (the default), tooltips are as before. Turn it on and scan prices. Hover a pattern
     nobody on the account knows (a Leatherworking pattern from a vendor): it shows the item it makes and what
     it sells for, then Materials and the profit, green, or the loss, red. A recipe that makes more than one
     names the count.
171. Hover the item that pattern makes: Made by names Leatherworking, then the same Materials line. Hover an item
     your character crafts: Made by names you, as before, with no second line.
172. A pattern whose materials were not all scanned reads Materials not all scanned. An enchanting formula shows
     only its materials. Switch to Compact: the lines follow the prices. No Lua error, in or out of combat.
173. On Farm, right-click a herb pin: every pin of that herb leaves the map and the loop, the zone's line
     and estimate change to match, and Hidden (1) under the filters turns white. Clicking it lists the
     herb; clicking that puts it back. After a /reload and on an alt it is still hidden.
174. On Sell, click the star after Listings for a commodity: it lights, and Blizzard's Favorites search on its Buy
     tab lists the item. Unfavourite it there: the star goes off. Do the same for a piece of gear, for a
     Shopping List row, and in the full window's Buy for a search result: Blizzard's Favorites search lists
     each one. No Lua error and no blocked action, and Blizzard's own Buy Now still works after it.
175. On My Auctions, post an item (not a commodity) at the cheapest price that is not yours: its row reads Last in
     green, sorts just before Lowest, and Cancel Undercut's count leaves it out. When someone else then lists the
     same item at that price, opening the page again reads Matched in orange; Cancel Undercut's count and the
     tab's orange count include it, and a press of Cancel Undercut or the key cancels it.
176. With chat open, shift-click a row on Items, Buy's Watch List, the full window's Buy results and the Ledger:
     each puts the item's link in chat and the row is not picked; Ctrl-click opens the Dressing Room.

Resale and sell rate, with Record Gold on:

177. Post a commodity from Blizzard's window and another from Sell, an item several at once, and one through
     Blizzard's warning: Ledger, Items lists each with Posted counting every item made. Decline the warning:
     Posted does not change.
178. Buy a stack of an item at the auction house, post it higher and let part sell, part expire, and cancel the
     rest. After taking the mail: Items reads Bought and Avg Buy, Sold and Avg Sell after the cut, the profit in
     green, Expired, Cancelled and the Sell Rate. Buy the same item from a vendor: Bought does not change.
179. Sort each Items column both ways; filter by name; pick another character and range: the list and the foot's
     profit follow. Narrow the window: Posted, Expired and Cancelled go, Sell Rate stays.
180. Turn on Your Buy Price, Your Sell Rate and Your Sold and Expired: that item's tooltip shows what you paid each,
     its sell rate and how many sold and expired, in Detailed and Compact; an item you never dealt in shows none.
     No Lua error, in or out of combat.
181. Turn on Fills Crates and Writs under Tooltip Lines, with QoL on. Hover Linen Cloth: Fills names the crates and
     writs it fills, crates with a count, then how many more past three, in Detailed and Compact. A writ only the
     other side takes is not named. Off (the default), tooltips are as before. No Lua error.
182. Plan writs where one writ is not on the auction house but its goods are. Check Prices: the goods' row reads
     waits for its writ and Buy never offers them; the other writs and their goods buy as before. With that writ in
     your bags, Buy offers its goods. With a writ listed and its goods not, the writ reads waits
     for its goods.
183. Make a list with a few searches, one with a max price. Search All: the button reads Stop and the note counts the
     searches as they go, then one table lists each item found once with its price and how many are listed, none
     over its search's max price. A click on a row searches Blizzard's Buy tab for it by name. Back shows the list's
     searches. Click Blizzard's Search during a Search All: it stops, keeping what it found. No Lua error.
184. On Farm, pick a zone with more than 25 veins and tick Loop every spot: the loop line runs through every
     vein and the map's line counts them; the zone's row in the list does not change. Click a vein pin, then a
     pin of another ore: the loop runs through both ores and the rest fade. Click one again: it leaves the loop.
     Start Loop follows it. No Lua error.
185. On Farm, drag across part of a zone's map: a blue box stays, pins outside it fade and the loop runs only
     inside it, with its stop count in the line above. Start a drag on a pin too: no click toggles it. Reload:
     the box is still there. Right-click empty map: the box goes and the loop covers the zone again. No Lua error.
186. With Journeys on, pick Mount Hyjal on Farm with Veins and Loop every spot: a moment after the map shows,
     the loop line bends round the mountains instead of crossing them, and the line above shows a longer
     time than before. Start Loop: the arrow follows the drawn walk. Walk the leg from about 77,68 to 71,52
     and the one from 60,67 to 54,57: say whether their long way round is real. Turn Journeys off: straight
     lines again. No Lua error.
