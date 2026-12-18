-- Smart Restock uses the cart for reviewing stock, reserving crafting and confirming live quotes.
local checks = 0
local function Check(label, ok)
    assert(ok, label)
    checks = checks + 1
end
local function Idle() end
local function Clear(t) for key in pairs(t) do t[key] = nil end end
local function Identity(x) return x end
local mine = { mail = { [1] = 2 } }
local alt = { name = "Alt", bags = { [1] = 2 }, bank = { [1] = 3 }, mail = { [1] = 1 }, bound = { bank = { [1] = 1 } } }
local other = { bags = { [1] = 33 } }
local bags, bank = { [1] = 3, [2] = 2 }, { [1] = 1 }
local saved, prices, enabled = {}, { [1] = 130, [2] = 100 }, false
local apply, track, update, actions, draw, quotes, confirm, quoted, submitted
local window, menu, notes, rows = {}, {}, {}, {}
local view = {}
function window:IsShown() return self.open end
function window:HookScript(_, fn) self.onHide = fn end
function window:Update() draw(view) end
function window:Present() self.open = true; self:Update() end
function window:Hide() self.open = false; self.onHide() end
function view:Clear() Clear(notes); Clear(rows) end
function view:Note(text) notes[#notes + 1] = text end
function view:SectionLink(_, _, fn) self.toggle = fn end
function view:Add(kind, id, meta, value, _, _, tag, click)
    if kind == "metrics" then self.packed = meta; return end
    local line = { meta = meta, status = value, tag = tag, click = click, value = { SetWidth = Idle },
        name = { SetText = Idle, GetText = Idle } }
    rows[id] = line
    return line
end
view.Fit, view.Section = Idle, Idle
local function Report(_, _, _, _, render, toolbar)
    draw, actions = render, toolbar
    for _, a in ipairs(actions) do if a.selected ~= nil then a.button = {} end end
    return window
end
local root = {}
function root:CreateTitle() end
function root:CreateButton(label, callback) menu[label] = callback; return self end
local inv = {
    Mine = function() return mine end, Chars = function() return { mine, alt, other } end,
    SameRealm = function(rec) return rec ~= other end,
    Count = function(rec, place, id) return rec[place] and rec[place][id] or 0 end,
    OnChange = function(fn) update = fn end, Want = function(_, places) track = places end,
}
local m = {
    Settings = { OnChange = Idle }, PanelsOn = function() return true end, Tools = function() return enabled end,
    Pages = { shop = { Entries = function() return {} end } },
    Shopper = {
        CheckItems = function(ids) quotes = ids end, OnChange = Idle, Stop = Idle, Warning = Idle, Risk = Idle,
        State = function(id, qty) return "ready", qty, qty * (prices[id] or 1) end,
    },
    Purchase = { Busy = Idle, Quote = function(id, qty) quoted = { id, qty }; return true end,
        Confirm = function() submitted = true end, Drop = Idle },
    Decisions = { Baseline = function() return 100 end, Assess = function(_, price)
        if price > 110 then return "Overpriced", 100, nil, 3, "high" end
        return "Typical", 100
    end },
    Crafts = { Made = function(id) if id == 1 then return { made = 3, cost = 200, who = "Alt" } end end },
}
local ns = {
    Market = m, Lower = string.lower, Print = Idle, OnApply = function(fn) apply = fn end,
    AuctionPrice = function(id) return prices[id] end,
    SetButtonText = function(b, text) b.text = text end, ContextMenu = function(_, fill) fill(nil, root) end,
    Confirm = function(text, callback) confirm = callback; window.prompt = text end,
    Shared = { Parts = { Coins = tostring }, Items = { Name = tostring }, Inventory = inv,
        View = { Report = Report }, Decode = { Text = Identity }, CharacterData = function() return saved end },
}
local env = setmetatable({ NaowhForever = ns, wipe = Clear, C_Timer = { After = Idle },
    GetMoney = function() return 99999 end, C_Item = { GetItemCount = function(id, stored)
        return (bags[id] or 0) + (stored and bank[id] or 0)
    end } }, { __index = _G })
env._G = env
for _, file in ipairs({ "Restock", "SmartRestock", "UI/Cart" }) do
    setfenv(assert(loadfile("NaowhForever_Market/" .. file .. ".lua")), env)()
end
local r, smart = m.Restock, m.SmartRestock
apply()
Check("no tracking until enabled", not track)
enabled = true
apply()
Check("stock snapshots enabled", track.bags and track.bank)
m.Cart.Smart()
Check("empty source opens safely", r.plan.total == 0 and not quotes)
Check("save target profile", r.Save("First", { [1] = 18, [2] = 2, [3] = 1 }))
actions[5][2]({})
menu["Restock missing items"]()
local p = r.plan
Check("readiness only counts packed units", view.packed == "23%" and p.packed == 5 and p.total == 21)
Check("bank, mail, same-realm tradable alt items", p.collect == 8 and p.rows[1].missing == 7)
Check("compare whole batches and omit unknown prices", p.savings == 310 and p.cost == 910 and p.unknown == 1)
Check("price warning before buying", p.rows[1].alert == "Overpriced")
view.toggle()
Check("can ignore old alt records", r.plan.rows[1].missing == 12)
view.toggle()
actions[6][2]()
Check("compare does not request or purchase", smart.compare and not quotes and not quoted)
rows[1].click(1)
Check("explicit crafting excludes the item", r.plan.deferred == 7 and #r.plan.entries == 1)
rows[1].click(1)
bags[3] = 1
update()
Check("new bag contents update the plan", #r.plan.entries == 1 and r.plan.entries[1].item == 1)
actions[3][2]()
Check("prepare only missing items without spending", #quotes == 1 and quotes[1] == 1 and not quoted and not submitted)
actions[3][2]()
Check("separate quote for the shortage", quoted[1] == 1 and quoted[2] == 7)
m.Cart.onQuote(1, 7, 910)
Check("price warning retained at confirmation", confirm and window.prompt:find("Overpriced") and not submitted)
confirm()
Check("confirm required", submitted)
m.Cart.onDone(true, 7)
Check("in transit prevents repurchase", #r.Entries() == 0)
mine.mail[1] = 9
Check("arrival counted once", #r.Entries() == 0 and r.plan.rows[1].transit == 0)
m.Cart.Close()
local function Supply(id, need, warning)
    return { id = id, buy = need, need = need, bags = 0, bank = 0, mail = 0, transit = 0, warning = warning }
end
local raid = { Supply(1, 4), Supply(1, 7), Supply(3, 2, "Review"), Supply(nil, 5) }
ns.RaidTools = { RaidList = { On = function() return true end, Entries = function() return raid end },
    Settings = { Get = Idle }, Ready = { Plan = function(_, _, _, _, _, include)
        return { supplies = include and raid, count = #raid }
    end } }
m.Cart.Smart()
Check("Raid Ready takes priority over saved profiles", r.Source() == "Raid supplies")
Check("no duplicate deductions or flagged purchases", r.plan.review == 2 and #r.plan.entries == 1 and r.plan.entries[1].qty == 6)
m.Cart.Close()
print(checks .. " Smart Restock checks passed")
