local _, Tracker = ...

StaticPopupDialogs.TRACKATRADE_CLEAR_HISTORY = {
    text = "%s",
    button1 = DELETE,
    button2 = CANCEL,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    OnAccept = function(_, clearTrades) clearTrades() end,
}

local function Button(parent, text, width, x, y, action)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 22)
    button:SetPoint("TOPRIGHT", x, y)
    button:SetText(text)
    button:SetScript("OnClick", action)
    return button
end

local function TradeCount(count)
    return count == 1 and "1 trade" or count .. " trades"
end

function Tracker.CreateSettings(panel, savedTrades, deleteTrades, getDay, resetWindow)
    local name = "TrackATradeSettings"
    local window = CreateFrame("Frame", name, panel, "BackdropTemplate")
    window:Hide()
    window:SetSize(376, 170)
    window:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    window:SetFrameStrata("DIALOG")
    window:SetClampedToScreen(true)
    window:EnableMouse(true)
    window:SetBackdrop(panel:GetBackdrop())
    window:SetBackdropColor(0.12, 0.10, 0.09, 0.99)
    window:SetBackdropBorderColor(0.65, 0.55, 0.39, 1)
    UISpecialFrames[#UISpecialFrames + 1] = name

    local function Label(text, y, style)
        local label = window:CreateFontString(nil, "OVERLAY", style)
        label:SetPoint("TOPLEFT", 14, y)
        label:SetText(text)
        return label
    end
    Label("TrackATrade settings", -13, "GameFontNormal")
    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetSize(24, 24)
    close:SetPoint("TOPRIGHT", -5, -5)
    close:SetScript("OnClick", function() window:Hide() end)

    local dayLabel = Label("", -43, "GameFontHighlightSmall")
    local dayCount = Label("", -60, "GameFontDisableSmall")
    Label("All trades on this character", -87, "GameFontHighlightSmall")
    local totalCount = Label("", -104, "GameFontDisableSmall")

    local function ConfirmClear(all)
        local day, entries = getDay()
        local trades = all and savedTrades or entries
        if #trades == 0 then return end
        -- The confirmation covers only the records the player saw when opening it.
        local selected = {}
        for _, trade in ipairs(trades) do selected[trade] = true end
        local scope = all and " from this character’s entire history" or (" from " .. day)
        local prompt = "Permanently delete " .. TradeCount(#trades) .. scope .. "?"
        StaticPopup_Show("TRACKATRADE_CLEAR_HISTORY", prompt, nil, function()
            deleteTrades(selected)
        end)
    end
    local function ExportItems(items, direction)
        local values = {}
        for _, item in ipairs(items or {}) do
            if item.direction == direction then
                local name = item.name or item.link
                values[#values + 1] = ("%s ×%d"):format(name, item.quantity)
            end
        end
        return Tracker.CSVField(table.concat(values, "; "))
    end

    local function ExportTrades(trades)
        if #trades == 0 then return end
        local rows = { "timestamp_utc,player,received_copper,given_copper,received_items,given_items" }
        for _, trade in ipairs(trades) do
            rows[#rows + 1] = table.concat({
                date("!%Y-%m-%dT%H:%M:%SZ", trade.time), Tracker.CSVField(trade.player), trade.paid,
                trade.given or "", ExportItems(trade.items, "Received"), ExportItems(trade.items, "Gave"),
            }, ",")
        end
        Tracker.ShowExport(window, "Trade data (CSV)", table.concat(rows, "\r\n"))
    end
    local exportDay = Button(window, "Copy day CSV", 96, -106, -45, function()
        local _, entries = getDay()
        ExportTrades(entries)
    end)
    local exportAll = Button(window, "Copy all CSV", 96, -106, -89, function() ExportTrades(savedTrades) end)
    local clearDay = Button(window, "Clear day", 86, -14, -45, function() ConfirmClear(false) end)
    local clearAll = Button(window, "Clear all", 86, -14, -89, function() ConfirmClear(true) end)
    Button(window, "Reset window layout", 150, -14, -135, resetWindow)

    function window:Refresh()
        local day, entries = getDay()
        dayLabel:SetText(day)
        dayCount:SetText(TradeCount(#entries))
        totalCount:SetText(TradeCount(#savedTrades))
        exportDay:SetEnabled(#entries > 0)
        exportAll:SetEnabled(#savedTrades > 0)
        clearDay:SetEnabled(#entries > 0)
        clearAll:SetEnabled(#savedTrades > 0)
    end
    window:SetScript("OnShow", window.Refresh)
    return window
end
