local _, Tracker = ...

-- Only the chronological trades array is saved. Keep the day index in memory.
local History = {}
History.__index = History

local function AddToDay(history, key, trade)
    local group = history.groups[key]
    if not group then
        group = { trades = {}, total = 0, given = 0 }
        history.groups[key] = group
        history.days[#history.days + 1] = key
    end
    group.trades[#group.trades + 1] = trade
    group.total = group.total + trade.paid
    group.given = group.given + (trade.given or 0)
end

function History:Rebuild(today)
    self.today = today
    self.groups = { [today] = { trades = {}, total = 0, given = 0 } }
    self.days = {}
    for _, trade in ipairs(self.trades) do
        AddToDay(self, date("%Y-%m-%d", trade.time), trade)
    end
    table.sort(self.days, function(a, b) return a > b end)
    table.insert(self.days, 1, today)
end

function History:UpdateDay(stamp)
    local today = date("%Y-%m-%d", stamp)
    if self.today ~= today then self:Rebuild(today) end
end

function History:Record(trade)
    self:UpdateDay(trade.time)
    self.trades[#self.trades + 1] = trade
    AddToDay(self, self.today, trade)
end

function History:Remove(selected)
    -- Compact the saved array in place. A trade received after confirmation
    -- opened has a different record identity, even if all its fields match.
    local keep = 0
    for _, trade in ipairs(self.trades) do
        if not selected[trade] then
            keep = keep + 1
            self.trades[keep] = trade
        end
    end
    for i = #self.trades, keep + 1, -1 do self.trades[i] = nil end
    self:Rebuild(date("%Y-%m-%d"))
end

function Tracker.CreateHistory(trades)
    local history = setmetatable({ trades = trades }, History)
    history:UpdateDay()
    return history
end
