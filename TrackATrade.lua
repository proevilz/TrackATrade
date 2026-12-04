local addonName, Tracker = ...
local events = CreateFrame("Frame")
local db, history, panel, pending
local minimapIcon = "Interface\\Icons\\INV_Misc_Note_01"

local function TogglePanel()
    if not panel then return end
    db.hidden = panel:IsShown()
    panel:SetShown(not db.hidden)
end

local function MinimapTooltip(tooltip)
    tooltip:AddLine("TrackATrade")
    tooltip:AddLine("Click to open or close the trade log.", 1, 1, 1)
end

local function CreateMinimapButton()
    local broker = LibStub and LibStub("LibDataBroker-1.1", true)
    local icons = LibStub and LibStub("LibDBIcon-1.0", true)
    if broker and icons then
        db.minimap = db.minimap or { minimapPos = 225 }
        local launcher = broker:NewDataObject("TrackATrade", {
            type = "launcher",
            label = "TrackATrade",
            icon = minimapIcon,
            OnClick = function(_, button)
                if button == "LeftButton" then TogglePanel() end
            end,
            OnTooltipShow = MinimapTooltip,
        })
        icons:Register("TrackATrade", launcher, db.minimap)
        return
    end

    local button = CreateFrame("Button", "TrackATradeMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetPoint("CENTER", Minimap, "BOTTOMLEFT", 20, 20)
    button:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(minimapIcon)
    icon:SetSize(19, 19)
    icon:SetPoint("TOPLEFT", 6, -5)
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    button:RegisterForClicks("LeftButtonUp")
    button:SetScript("OnClick", TogglePanel)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        MinimapTooltip(GameTooltip)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function TradePartner()
    local player = GetUnitName("NPC", true)
    if player ~= "" and player ~= UNKNOWNOBJECT then return player end
end

local function ReadSlots(items, direction, getInfo, getLink)
    for slot = 1, MAX_TRADABLE_ITEMS do
        local name, icon, quantity = getInfo(slot)
        local link = getLink(slot)
        if name or link then
            items[#items + 1] = {
                direction = direction, name = name, link = link,
                icon = icon, quantity = quantity or 1,
            }
        end
    end
end

local function SnapshotTrade()
    pending.player = pending.player or TradePartner()
    pending.paid = GetTargetTradeMoney() or 0
    pending.given = GetPlayerTradeMoney() or 0
    local items = {}
    ReadSlots(items, "Received", GetTradeTargetItemInfo, GetTradeTargetItemLink)
    ReadSlots(items, "Gave", GetTradePlayerItemInfo, GetTradePlayerItemLink)
    pending.items = items
end

local function Initialize()
    TrackATradeDB = TrackATradeDB or {}
    db = TrackATradeDB
    db.trades = db.trades or {}
    history = Tracker.CreateHistory(db.trades)
    panel = Tracker.CreatePanel(db, history)
    CreateMinimapButton()
end

events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("TRADE_SHOW")
events:RegisterEvent("TRADE_MONEY_CHANGED")
events:RegisterEvent("TRADE_ACCEPT_UPDATE")
events:RegisterEvent("TRADE_UPDATE")
events:RegisterEvent("TRADE_PLAYER_ITEM_CHANGED")
events:RegisterEvent("TRADE_TARGET_ITEM_CHANGED")
events:RegisterEvent("TRADE_CLOSED")
events:RegisterEvent("UI_INFO_MESSAGE")

events:SetScript("OnEvent", function(self, event, first, second)
    if event == "ADDON_LOADED" then
        if first ~= addonName then return end
        self:UnregisterEvent("ADDON_LOADED")

        if IsLoggedIn() then
            Initialize()
        else
            self:RegisterEvent("PLAYER_LOGIN")
        end
    elseif event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        Initialize()
    elseif not db then
        return
    elseif event == "TRADE_SHOW" then
        pending = {}
        SnapshotTrade()
    elseif not pending then
        return
    elseif event == "TRADE_MONEY_CHANGED" or event == "TRADE_ACCEPT_UPDATE" or event == "TRADE_UPDATE"
        or event == "TRADE_PLAYER_ITEM_CHANGED" or event == "TRADE_TARGET_ITEM_CHANGED" then
        if not pending.closed then SnapshotTrade() end
    elseif event == "TRADE_CLOSED" then
        -- The success message can arrive after the trade window clears its fields.
        pending.closed = true
    elseif event == "UI_INFO_MESSAGE" then
        local message = second or first
        if message == ERR_TRADE_COMPLETE then
            local completed = pending
            pending = nil
            if not completed.player then return end
            completed.closed = nil
            completed.time = time()
            history:Record(completed)
            if panel:IsShown() then panel:Refresh() end
        elseif message == ERR_TRADE_CANCELLED then
            pending = nil
        end
    end
end)

SLASH_TRACKATRADE1 = "/trackatrade"
SLASH_TRACKATRADE2 = "/tradetracker"
SlashCmdList.TRACKATRADE = function(input)
    if (input or ""):lower():match("^%s*settings%s*$") then
        if not panel then return end
        if not panel:IsShown() then TogglePanel() end
        panel:OpenSettings()
    else
        TogglePanel()
    end
end
