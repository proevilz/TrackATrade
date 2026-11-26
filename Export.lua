local addonName, Addon = ...
local dialog, editor

function Addon.CSVField(value)
    -- Keep player-supplied formulas as text when the CSV is opened in a spreadsheet.
    if value:match("^%s*[=+@%-]") then value = "'" .. value end
    return '"' .. value:gsub('"', '""') .. '"'
end

-- The export is a snapshot. Copying or editing this field never changes saved data.
function Addon.ShowExport(parent, title, text)
    if CopyToClipboard then
        local ok, length = pcall(CopyToClipboard, text, false)
        if ok and length == #text then
            if dialog and dialog:IsShown() then dialog:Hide() end
            DEFAULT_CHAT_FRAME:AddMessage(addonName .. " CSV copied to clipboard.")
            return
        end
    end
    if not dialog then
        local name = addonName .. "Export"
        dialog = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
        dialog:SetSize(510, 285)
        dialog:SetPoint("CENTER")
        dialog:SetFrameStrata("FULLSCREEN_DIALOG")
        dialog:SetClampedToScreen(true)
        dialog:EnableMouse(true)
        dialog:SetBackdrop(parent:GetBackdrop())
        dialog:SetBackdropColor(0.10, 0.09, 0.10, 1)
        dialog:SetBackdropBorderColor(0.57, 0.51, 0.42, 1)
        UISpecialFrames[#UISpecialFrames + 1] = name

        dialog.title = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        dialog.title:SetPoint("TOPLEFT", 16, -14)
        local close = CreateFrame("Button", nil, dialog, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)
        close:SetScript("OnClick", function() dialog:Hide() end)
        local hint = dialog:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        hint:SetPoint("TOPLEFT", 16, -38)
        hint:SetText("Press " .. (IsMacClient() and "Cmd+C" or "Ctrl+C") .. " to copy the selected text.")

        editor = CreateFrame("Frame", nil, dialog, "ScrollingEditBoxTemplate")
        editor:SetPoint("TOPLEFT", 16, -59)
        editor:SetPoint("BOTTOMRIGHT", -16, 16)
        editor:RegisterCallback("OnEscapePressed", function() dialog:Hide() end)
        dialog:SetScript("OnHide", function()
            editor:ClearFocus()
            editor:SetText("")
        end)
    end
    dialog.title:SetText(title)
    dialog:Show()
    editor:SetText(text)
    editor:SetFocus()
    editor:SetCursorPosition(0)
    editor:GetEditBox():HighlightText()
end
