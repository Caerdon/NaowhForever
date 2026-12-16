-- Mover.lua: moving many items at a pace the game takes: sell junk at a vendor, deposit or withdraw at the bank, attach to mail, all with the game's own item use (Bags.Mover).
local ns = _G.NaowhForever

local GetContainerNumSlots = C_Container.GetContainerNumSlots
local GetContainerItemInfo = C_Container.GetContainerItemInfo
local UseContainerItem = C_Container.UseContainerItem

local B = ns.Bags
local Items = B.Items

local BATCH = 6
local STEP_DELAY = 0.25
local MAIL_SLOTS = ATTACHMENTS_MAX_SEND or 12
local TEXT_SOLD = ns.L("Sold %d items for %s.")
local TEXT_MOVED = ns.L("Moved %d items.")

local job

local Mover = {}
B.Mover = Mover

function Mover.Where()
    if InCombatLockdown() then return nil end
    if MerchantFrame and MerchantFrame:IsShown() then return "vendor" end
    if B.BankWindow and B.BankWindow.IsOpen() then return "bank" end
    if SendMailFrame and SendMailFrame:IsVisible() then return "mail" end
    return nil
end

function Mover.Busy()
    return job ~= nil
end

local function Finish()
    local done = job
    job = nil
    if not done then return end
    if done.where == "vendor" and done.n > 0 then
        ns.Print(TEXT_SOLD:format(done.n, ns.Shared.Parts.Coins(done.value)))
    elseif done.n > 0 then
        ns.Print(TEXT_MOVED:format(done.n))
    end
    if done.onDone then done.onDone() end
end

local function MailFull()
    for i = 1, MAIL_SLOTS do
        if not HasSendMailItem(i) then return false end
    end
    return true
end

local function Step()
    if not job then return end
    if Mover.Where() ~= job.where or GetCursorInfo() then return Finish() end
    local moved = 0
    while job.i <= #job.bags do
        local bag = job.bags[job.i]
        local size = GetContainerNumSlots(bag)
        while job.slot <= size do
            local slot = job.slot
            job.slot = slot + 1
            local info = GetContainerItemInfo(bag, slot)
            local f = info and not info.isLocked and Items.Facts(bag, slot)
            if f and not f.locked and job.test(f) then
                if job.where == "mail" and MailFull() then return Finish() end
                UseContainerItem(bag, slot)
                job.n = job.n + 1
                job.value = job.value + (f.price or 0) * (f.count or 1)
                moved = moved + 1
                if moved >= BATCH then return C_Timer.After(STEP_DELAY, Step) end
            end
        end
        job.i, job.slot = job.i + 1, 1
    end
    Finish()
end

function Mover.Run(bags, test, onDone)
    local where = Mover.Where()
    if job or not where then return false end
    job = { bags = { unpack(bags) }, test = test, where = where, i = 1, slot = 1, n = 0, value = 0, onDone = onDone }
    Step()
    return true
end

function Mover.Junk(f)
    return f.junk == true and not f.noValue
end

function Mover.JunkValue(bags)
    local total = 0
    for _, bag in ipairs(bags) do
        for slot = 1, GetContainerNumSlots(bag) do
            local f = GetContainerItemInfo(bag, slot) and Items.Facts(bag, slot)
            if f and not f.locked and Mover.Junk(f) then total = total + f.price * (f.count or 1) end
        end
    end
    return total
end
