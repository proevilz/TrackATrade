local _, Tracker = ...

local MIN_WIDTH = 276
local HEADER_HEIGHT, VERTICAL_PADDING = 26, 5
local ROW_HEIGHT, DEFAULT_ROWS, FOOTER_HEIGHT = 18, 7, 21
local VERTICAL_INSETS = HEADER_HEIGHT + FOOTER_HEIGHT + VERTICAL_PADDING * 2
local MIN_HEIGHT = VERTICAL_INSETS + ROW_HEIGHT
local WHEEL_STEP = 28
local LIST_INSETS, NAME_LEFT, COLUMN_GAP, AMOUNT_RIGHT = 24, 48, 7, 5
local ROW_FONT_SIZE = 11
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local LOCK = "Interface\\Buttons\\LockButton-"
local PAGE = "Interface\\Buttons\\UI-SpellbookIcon-"
local GRIP = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-"

StaticPopupDialogs.TRACKATRADE_COPY_NAME = {
    text = "Copy the player name with Cmd+C or Ctrl+C.",
    button1 = CLOSE,
    hasEditBox = true,
    editBoxWidth = 260,
    maxLetters = 128,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    OnShow = function(dialog, name)
        local editBox = dialog.editBox or dialog.EditBox
        editBox:SetText(name)
        editBox:SetFocus()
        editBox:HighlightText()
    end,
}

StaticPopupDialogs.TRACKATRADE_DELETE_TRADE = {
    text = "Delete this trade with %s?",
    button1 = DELETE,
    button2 = CANCEL,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    OnAccept = function(_, deleteTrade) deleteTrade() end,
}

local function Money(copper)
    local gold = math.floor(copper / 10000)
    local silver = math.floor(copper / 100) % 100
    local remainder = copper % 100
    local parts = {}
    if gold > 0 then parts[#parts + 1] = ("%dg"):format(gold) end
    if silver > 0 then parts[#parts + 1] = ("%ds"):format(silver) end
    if remainder > 0 or #parts == 0 then parts[#parts + 1] = ("%dc"):format(remainder) end
    return table.concat(parts, " ")
end

local function TradeMoney(received, given)
    if not given or given == 0 then return Money(received) end
    local outgoing = "-" .. Money(given)
    if received == 0 then return outgoing end
    return Money(received) .. " / " .. outgoing
end

local function Label(parent, content, x, y, width, size, align)
    local label = parent:CreateFontString(nil, "OVERLAY")
    label:SetFont(FONT, size, "OUTLINE")
    label:SetShadowColor(0, 0, 0, 1)
    label:SetShadowOffset(1, -1)
    label:SetPoint("LEFT", x, y)
    if width then label:SetWidth(width) end
    label:SetJustifyH(align or "LEFT")
    label:SetWordWrap(false)
    label:SetText(content)
    return label
end

local function DayArrow(parent, texture, point)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(17, 17)
    button:SetPoint(point)
    button:SetNormalTexture(PAGE .. texture .. "-Up")
    button:SetPushedTexture(PAGE .. texture .. "-Down")
    button:SetHighlightTexture(PAGE .. texture .. "-Up", "ADD")
    return button
end

function Tracker.CreatePanel(db, history)
    local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    frame:Hide()
    frame:SetSize(MIN_WIDTH, MIN_HEIGHT)
    frame:SetMovable(true)
    frame:SetResizable(true)
    frame:SetClampedToScreen(true)
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 11,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    frame:SetBackdropColor(0.17, 0.115, 0.074, 0.98)
    frame:SetBackdropBorderColor(0.83, 0.67, 0.42, 1)
    local function PlaceWindow()
        local position = db.position or { "TOPRIGHT", "TOPRIGHT", -250, -90 }
        frame:ClearAllPoints()
        frame:SetPoint(position[1], UIParent, position[2], position[3], position[4])
    end
    PlaceWindow()

    local header = CreateFrame("Frame", nil, frame)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(HEADER_HEIGHT - 1)
    local divider = header:CreateTexture(nil, "ARTWORK")
    divider:SetPoint("BOTTOMLEFT", 8, 0)
    divider:SetPoint("BOTTOMRIGHT", -8, 0)
    divider:SetHeight(1)
    divider:SetColorTexture(0.53, 0.37, 0.21, 0.72)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        if not db.locked then frame:StartMoving() end
    end)
    local resizing = false
    local minWidth, maxWidth = MIN_WIDTH, MIN_WIDTH
    local maxHeight, defaultHeight = MIN_HEIGHT, MIN_HEIGHT
    local function ApplySize()
        frame:SetSize(
            math.max(minWidth, math.min(maxWidth, db.width or MIN_WIDTH)),
            math.max(MIN_HEIGHT, math.min(maxHeight, db.height or defaultHeight))
        )
    end
    local function SavePosition()
        if db.locked then return end
        frame:StopMovingOrSizing()
        if resizing then
            db.width = frame:GetWidth()
            db.height = frame:GetHeight()
            resizing = false
            ApplySize()
        end
        local point, _, relativePoint, x, y = frame:GetPoint()
        db.position = { point, relativePoint, x, y }
    end
    header:SetScript("OnDragStop", SavePosition)
    local settings
    frame:SetScript("OnHide", function()
        SavePosition()
        if settings then settings:Hide() end
    end)
    local title = Label(header, "TrackATrade", 12, 0, 98, 13)
    title:SetTextColor(1, 0.82, 0)

    local grip = CreateFrame("Button", nil, frame)
    grip:SetSize(15, 15)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetNormalTexture(GRIP .. "Up")
    grip:SetHighlightTexture(GRIP .. "Highlight")
    grip:SetPushedTexture(GRIP .. "Down")
    grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart", function()
        if db.locked then return end
        resizing = true
        frame:StartSizing("BOTTOMRIGHT")
    end)
    grip:SetScript("OnDragStop", SavePosition)

    local lock = CreateFrame("Button", nil, header)
    lock:SetSize(16, 16)
    lock:SetPoint("RIGHT", -8, 0)
    local function UpdateLock()
        local state = db.locked and "Locked" or "Unlocked"
        lock:SetNormalTexture(LOCK .. state .. "-Up")
        lock:SetPushedTexture(LOCK .. state .. "-Down")
        grip:SetShown(not db.locked)
    end
    lock:SetScript("OnClick", function()
        if resizing then SavePosition() end
        db.locked = not db.locked
        UpdateLock()
    end)
    lock:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(db.locked and "Unlock to move or resize" or "Lock TrackATrade in place")
        GameTooltip:Show()
    end)
    lock:SetScript("OnLeave", function() GameTooltip:Hide() end)
    if db.locked == nil then db.locked = true end
    UpdateLock()

    local dateControl = CreateFrame("Frame", nil, header)
    dateControl:SetSize(110, 18)
    dateControl:SetPoint("RIGHT", -51, 0)
    local older = DayArrow(dateControl, "PrevPage", "LEFT")
    local newer = DayArrow(dateControl, "NextPage", "RIGHT")
    local dateLabel = Label(dateControl, "", 17, 0, 76, 10, "CENTER")
    dateLabel:SetTextColor(0.88, 0.83, 0.72)

    local footer = CreateFrame("Frame", nil, frame)
    footer:SetPoint("BOTTOMLEFT", 8, 2)
    footer:SetPoint("BOTTOMRIGHT", -(LIST_INSETS - 8), 2)
    footer:SetHeight(FOOTER_HEIGHT)
    local footerRule = footer:CreateTexture(nil, "ARTWORK")
    footerRule:SetPoint("TOPLEFT")
    footerRule:SetPoint("TOPRIGHT")
    footerRule:SetHeight(1)
    footerRule:SetColorTexture(0.53, 0.37, 0.21, 0.72)
    local footerDate = Label(footer, "", 5, 0, 125, ROW_FONT_SIZE)
    footerDate:SetTextColor(0.88, 0.83, 0.72)
    local footerPaid = Label(footer, "", 0, 0, nil, ROW_FONT_SIZE, "RIGHT")
    footerPaid:ClearAllPoints()
    footerPaid:SetPoint("RIGHT", -AMOUNT_RIGHT, 0)
    footerPaid:SetTextColor(1, 0.89, 0.66)

    local list = CreateFrame("ScrollFrame", nil, frame)
    list:SetPoint("TOPLEFT", 8, -(HEADER_HEIGHT + VERTICAL_PADDING))
    list:SetClipsChildren(true)
    list:EnableMouseWheel(true)
    local content = CreateFrame("Frame", nil, list)
    content:SetSize(MIN_WIDTH - LIST_INSETS, ROW_HEIGHT)
    list:SetScrollChild(content)
    local empty = Label(content, "No completed trades yet", 5, 0, MIN_WIDTH - LIST_INSETS - 10, ROW_FONT_SIZE)
    empty:SetTextColor(0.78, 0.75, 0.69)
    local scrollbar = CreateFrame("Slider", nil, frame)
    scrollbar:SetPoint("TOPLEFT", list, "TOPRIGHT", 3, -1)
    scrollbar:SetPoint("BOTTOMLEFT", list, "BOTTOMRIGHT", 3, 1)
    scrollbar:SetWidth(5)
    scrollbar:SetOrientation("VERTICAL")
    local track = scrollbar:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    track:SetColorTexture(0, 0, 0, 0.45)
    local thumb = scrollbar:CreateTexture(nil, "ARTWORK")
    thumb:SetSize(5, 23)
    thumb:SetColorTexture(0.76, 0.58, 0.28, 1)
    scrollbar:SetThumbTexture(thumb)

    local function DeleteTrades(selected)
        history:Remove(selected)
        if frame:IsShown() then frame:Refresh() end
    end

    local function OpenTradeMenu(row)
        local trade = row.trade
        if not trade then return end
        MenuUtil.CreateContextMenu(row, function(_, menu)
            menu:CreateTitle(trade.player)
            menu:CreateButton("Copy Name", function()
                StaticPopup_Show("TRACKATRADE_COPY_NAME", nil, nil, trade.player)
            end)
            menu:CreateButton("Whisper", function()
                ChatFrameUtil.SendTell(trade.player)
            end)
            menu:CreateButton("Delete Trade", function()
                StaticPopup_Show("TRACKATRADE_DELETE_TRADE", trade.player, nil, function() DeleteTrades({ [trade] = true }) end)
            end)
        end)
    end

    local rows = {}
    local wheelScroll
    local function CreateRow()
        local row = CreateFrame("Button", nil, content)
        row:SetHeight(ROW_HEIGHT)
        row:RegisterForClicks("RightButtonUp")
        row:SetScript("OnClick", OpenTradeMenu)
        row:EnableMouseWheel(true)
        row:SetScript("OnMouseWheel", wheelScroll)
        row.clock = Label(row, "", 5, 0, 39, ROW_FONT_SIZE)
        row.player = Label(row, "", NAME_LEFT, 0, nil, ROW_FONT_SIZE)
        row.paid = Label(row, "", 0, 0, nil, ROW_FONT_SIZE, "RIGHT")
        row.paid:ClearAllPoints()
        row.paid:SetPoint("RIGHT", -AMOUNT_RIGHT, 0)
        row.player:SetPoint("RIGHT", row.paid, "LEFT", -COLUMN_GAP, 0)
        row.paid:SetTextColor(1, 0.89, 0.66)
        row.clock:SetTextColor(0.79, 0.76, 0.70)
        row:SetScript("OnEnter", function(self)
            if self.trade and self.player:GetUnboundedStringWidth() > self.player:GetWidth() then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(self.trade.player)
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function(self)
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        return row
    end

    local measure = frame:CreateFontString(nil, "OVERLAY")
    measure:SetFont(FONT, ROW_FONT_SIZE, "OUTLINE")
    measure:Hide()
    local entries = {}
    local shownDay, selectedIndex
    local measuredEntries, measuredCount, nameWidth, paymentWidth
    local amountWidth = 0
    local ICON_SIZE, ICON_STEP = 15, 17
    local function ItemTooltip(button)
        local item = button.item
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        if item.link then
            GameTooltip:SetHyperlink(item.link)
        else
            GameTooltip:SetText(item.name)
        end
        GameTooltip:AddLine(item.direction .. " ×" .. item.quantity, 1, 1, 1)
        GameTooltip:Show()
    end

    local function ItemButton(row)
        local button = CreateFrame("Button", nil, row)
        button:SetSize(ICON_SIZE, ICON_SIZE)
        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetAllPoints()
        button.count = Label(button, "", 0, 0, nil, 8, "RIGHT")
        button.count:ClearAllPoints()
        button.count:SetPoint("BOTTOMRIGHT")
        button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        button:SetScript("OnClick", function(self, mouse)
            if mouse == "RightButton" then
                OpenTradeMenu(row)
            elseif self.item.link and IsModifiedClick("CHATLINK") then
                ChatFrameUtil.InsertLink(self.item.link)
            end
        end)
        button:SetScript("OnEnter", ItemTooltip)
        local function HideTooltip(self)
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end
        button:SetScript("OnLeave", HideTooltip)
        button:SetScript("OnHide", HideTooltip)
        button:EnableMouseWheel(true)
        button:SetScript("OnMouseWheel", wheelScroll)
        return button
    end

    local function DrawItems(row)
        local items = row.trade.items
        local n = items and #items or 0
        if n == 0 and not row.icons then return end
        row.icons = row.icons or {}
        local space = content:GetWidth() - NAME_LEFT - AMOUNT_RIGHT - COLUMN_GAP - amountWidth
        local slots = math.max(1, math.floor((space - 26) / ICON_STEP))
        local overflow = n > slots
        local capacity = math.max(1, slots - (overflow and 1 or 0))
        local pages = math.max(1, math.ceil(n / capacity))
        row.itemPage = math.min(row.itemPage or 1, pages)
        local start = (row.itemPage - 1) * capacity
        local count = math.min(capacity, n - start)
        local reserved = (count + (overflow and 1 or 0)) * ICON_STEP
        row.player:SetPoint("RIGHT", row.paid, "LEFT", -COLUMN_GAP - reserved, 0)
        local x = NAME_LEFT + math.min(row.player:GetUnboundedStringWidth(), space - reserved) + 2
        for i = 1, count do
            local button = row.icons[i] or ItemButton(row)
            row.icons[i] = button
            button.item = items[start + i]
            button:SetPoint("LEFT", x, 0)
            button.icon:SetTexture(button.item.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            button.count:SetText(button.item.quantity > 1 and button.item.quantity or "")
            button:Show()
            if GameTooltip:IsOwned(button) then ItemTooltip(button) end
            x = x + ICON_STEP
        end
        for i = count + 1, #row.icons do row.icons[i]:Hide() end
        if overflow then
            if not row.more then
                row.more = CreateFrame("Button", nil, row)
                row.more:SetSize(ICON_SIZE, ICON_SIZE)
                Label(row.more, "›", 2, 0, nil, 13)
                row.more:SetScript("OnClick", function()
                    row.itemPage = row.itemPage % row.itemPages + 1
                    DrawItems(row)
                end)
            end
            row.itemPages = pages
            row.more:SetPoint("LEFT", x, 0)
            row.more:Show()
        elseif row.more then
            row.more:Hide()
        end
    end

    local function Draw(offset)
        local first = math.floor(offset / ROW_HEIGHT) + 1
        local count = math.min(#entries - first + 1, math.ceil(list:GetHeight() / ROW_HEIGHT) + 1)
        for i = 1, count do
            local index = first + i - 1
            local trade = entries[#entries - index + 1]
            local row = rows[i] or CreateRow()
            rows[i] = row
            if row.trade ~= trade then row.itemPage = 1 end
            local y = -(index - 1) * ROW_HEIGHT
            row:SetPoint("TOPLEFT", 0, y)
            row:SetPoint("TOPRIGHT", 0, y)
            row.trade = trade
            row:SetShown(true)
            local latest = trade == history.trades[#history.trades]
            row.clock:SetText(date("%H:%M", trade.time))
            row.player:SetText(trade.player)
            row.player:SetTextColor(1, latest and 0.82 or 1, latest and 0.26 or 1)
            row.paid:SetWidth(amountWidth)
            row.paid:SetText(TradeMoney(trade.paid, trade.given))
            DrawItems(row)
        end
        for i = math.max(1, count + 1), #rows do rows[i]:Hide() end
    end

    local changingScrollbar = false
    local function ScrollTo(offset)
        offset = math.max(0, math.min(list:GetVerticalScrollRange(), offset))
        list:SetVerticalScroll(offset)
        changingScrollbar = true
        scrollbar:SetValue(offset)
        changingScrollbar = false
        Draw(offset)
    end

    local function LayoutScroll(offset)
        local width = frame:GetWidth() - LIST_INSETS
        list:SetSize(width, frame:GetHeight() - VERTICAL_INSETS)
        content:SetSize(width, math.max(1, #entries) * ROW_HEIGHT)
        list:UpdateScrollChildRect()
        local range = list:GetVerticalScrollRange()
        changingScrollbar = true
        scrollbar:SetMinMaxValues(0, math.max(1, range))
        scrollbar:SetShown(range > 0)
        changingScrollbar = false
        ScrollTo(offset)
    end

    wheelScroll = function(_, delta)
        ScrollTo(list:GetVerticalScroll() - delta * WHEEL_STEP)
    end
    list:SetScript("OnMouseWheel", wheelScroll)
    scrollbar:SetScript("OnValueChanged", function(_, value)
        if not changingScrollbar then ScrollTo(value) end
    end)
    local layingOutDay = false
    frame:HookScript("OnSizeChanged", function()
        if not layingOutDay then LayoutScroll(list:GetVerticalScroll()) end
    end)

    local function ShowDay(index, offset)
        local days = history.days
        local day = days[index]
        local group = history.groups[day]
        if not group then return end
        selectedIndex = index
        entries = group.trades
        shownDay = day
        local caption = "Today"
        if day ~= history.today then
            local format = day:sub(1, 4) == history.today:sub(1, 4) and "%d %b" or "%d %b %Y"
            caption = date(format, entries[1].time)
        end
        dateLabel:SetText(caption)
        older:SetEnabled(index < #days)
        older:SetAlpha(index < #days and 1 or 0.25)
        newer:SetEnabled(index > 1)
        newer:SetAlpha(index > 1 and 1 or 0.25)
        local totalText = TradeMoney(group.total, group.given)
        footerDate:SetText(caption .. " total")
        footerPaid:SetText(totalText)
        empty:SetText(#history.trades == 0 and "No completed trades yet" or "No trades today")
        empty:SetShown(#entries == 0)

        if measuredEntries ~= entries then
            measuredEntries, measuredCount, nameWidth, paymentWidth = entries, 0, 0, 0
        end
        for i = measuredCount + 1, #entries do
            local trade = entries[i]
            measure:SetText(trade.player)
            nameWidth = math.max(nameWidth, measure:GetUnboundedStringWidth())
            measure:SetText(TradeMoney(trade.paid, trade.given))
            paymentWidth = math.max(paymentWidth, measure:GetUnboundedStringWidth())
        end
        measuredCount = #entries
        measure:SetText(totalText)
        amountWidth = math.ceil(math.max(paymentWidth, measure:GetUnboundedStringWidth())) + 4
        local fittedWidth = LIST_INSETS + NAME_LEFT + math.max(nameWidth, 26 + 2 * ICON_STEP) + COLUMN_GAP + amountWidth + AMOUNT_RIGHT + 4
        maxWidth = math.max(MIN_WIDTH, UIParent:GetWidth() - 16)
        minWidth = math.min(maxWidth, math.max(MIN_WIDTH, math.ceil(fittedWidth)))
        maxHeight = math.max(MIN_HEIGHT, UIParent:GetHeight() - 16)
        defaultHeight = VERTICAL_INSETS + math.max(1, math.min(#entries, DEFAULT_ROWS)) * ROW_HEIGHT
        layingOutDay = true
        frame:SetResizeBounds(minWidth, MIN_HEIGHT, maxWidth, maxHeight)
        if not resizing then ApplySize() end
        layingOutDay = false
        LayoutScroll(offset or 0)
        if settings and settings:IsShown() then settings:Refresh() end
    end

    function frame:Refresh()
        local offset = list:GetVerticalScroll()
        local topTrade = offset > 0 and rows[1] and rows[1].trade
        history:UpdateDay()
        local index = 1
        if selectedIndex and selectedIndex > 1 then
            for i, day in ipairs(history.days) do
                if day == shownDay then
                    index = i
                    break
                end
            end
        end
        local day = history.days[index]
        if day ~= shownDay then
            offset = 0
        elseif topTrade then
            local trades = history.groups[day].trades
            for i = #trades, 1, -1 do
                if trades[i] == topTrade then
                    offset = (#trades - i) * ROW_HEIGHT + offset % ROW_HEIGHT
                    break
                end
            end
        end
        ShowDay(index, offset)
    end

    function frame:OpenSettings()
        if not settings then
            settings = Tracker.CreateSettings(frame, history.trades, DeleteTrades, function()
                local stamp = entries[1] and entries[1].time or time()
                return date("%d %b %Y", stamp), entries
            end, function()
                frame:StopMovingOrSizing()
                resizing = false
                db.position, db.width, db.height = nil, nil, nil
                PlaceWindow()
                ApplySize()
            end)
        end
        settings:SetShown(true)
    end

    local gear = CreateFrame("Button", nil, header)
    gear:SetSize(20, 20)
    gear:SetPoint("RIGHT", lock, "LEFT", -2, 0)
    local icon = gear:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\Buttons\\UI-OptionsButton")
    icon:SetSize(13, 13)
    icon:SetPoint("CENTER")
    icon:SetVertexColor(0.83, 0.76, 0.63)
    gear:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    gear:SetScript("OnClick", frame.OpenSettings)
    gear:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("TrackATrade settings")
        GameTooltip:Show()
    end)
    gear:SetScript("OnLeave", function() GameTooltip:Hide() end)

    older:SetScript("OnClick", function() ShowDay(selectedIndex + 1) end)
    newer:SetScript("OnClick", function() ShowDay(selectedIndex - 1) end)
    frame:SetScript("OnShow", frame.Refresh)
    C_Timer.NewTicker(15, function()
        if frame:IsShown() and history.today ~= date("%Y-%m-%d") then frame:Refresh() end
    end)
    frame:SetShown(not db.hidden)
    return frame
end
