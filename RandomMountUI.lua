-- RandomMountUI.lua
-- UI logic for the RandomMount settings window

RandomMountUI = {}
RandomMountUI.isInitialized = false
RandomMountUI.pendingDropItem = nil  -- item staged in the drop slot

-- Tab mapping: tab button name → content window name
RandomMountUI.TABS = {
    RandomMountWindowTabMounts    = "RandomMountWindowMountsContent",
    RandomMountWindowTabBlacklist = "RandomMountWindowBlacklistContent",
    RandomMountWindowTabSettings  = "RandomMountWindowSettingsContent",
}

----------------------------------------------------------------
-- Window lifecycle
----------------------------------------------------------------
function RandomMountUI.OnInitialize()
    -- Set title
    LabelSetText("RandomMountWindowTitleBarText", L"RandomMount " .. towstring(RandomMount.Constants.VERSION))

    -- Set tab labels
    ButtonSetText("RandomMountWindowTabMounts", L"Mounts")
    ButtonSetText("RandomMountWindowTabBlacklist", L"Blacklist")
    ButtonSetText("RandomMountWindowTabSettings", L"Settings")

    -- Set static labels in Settings tab
    LabelSetText("RandomMountWindowSettingsContentMinLevelLabel", L"Minimum mount level:")
    LabelSetText("RandomMountWindowSettingsContentDropLabel", L"Add unknown mount (drag item from bag):")
    ButtonSetText("RandomMountWindowSettingsContentAddButton", L"Add Mount")
    LabelSetText("RandomMountWindowSettingsContentCustomLabel", L"Custom Added Mounts:")
    LabelSetText("RandomMountWindowSettingsContentDropInfo", L"Drag a mount item here\nfrom your inventory.")

    -- Column headers for Mounts tab
    LabelSetText("RandomMountWindowMountsContentHeaderName", L"Name")
    LabelSetText("RandomMountWindowMountsContentHeaderID", L"ID")
    LabelSetText("RandomMountWindowMountsContentHeaderStatus", L"Status")

    -- Column headers for Blacklist tab
    LabelSetText("RandomMountWindowBlacklistContentHeaderName", L"Name")
    LabelSetText("RandomMountWindowBlacklistContentHeaderID", L"ID")

    -- Set drop slot border tint (grey border)
    WindowSetTintColor("RandomMountWindowSettingsContentDropSlotBorder", 128, 128, 128)
    WindowSetAlpha("RandomMountWindowSettingsContentDropSlotBorder", 0.6)

    -- Set separator tint
    WindowSetTintColor("RandomMountWindowSettingsContentSeparator", 128, 128, 128)
    WindowSetAlpha("RandomMountWindowSettingsContentSeparator", 0.4)
    WindowSetTintColor("RandomMountWindowSettingsContentSeparator2", 128, 128, 128)
    WindowSetAlpha("RandomMountWindowSettingsContentSeparator2", 0.4)

    -- Default to Mounts tab
    RandomMountUI.SetTab("RandomMountWindowTabMounts")

    -- Start hidden
    WindowSetShowing("RandomMountWindow", false)

    RandomMountUI.isInitialized = true
end

function RandomMountUI.OnShown()
    WindowUtils.OnShown(RandomMountUI.Hide, WindowUtils.Cascade.MODE_NONE)
    RandomMountUI.Refresh()
end

function RandomMountUI.OnHidden()
    WindowUtils.OnHidden()
end

function RandomMountUI.Show()
    if not DoesWindowExist("RandomMountWindow") then
        CreateWindow("RandomMountWindow", false)
    end
    WindowSetShowing("RandomMountWindow", true)
end

function RandomMountUI.Hide()
    WindowSetShowing("RandomMountWindow", false)
end

function RandomMountUI.Toggle()
    if DoesWindowExist("RandomMountWindow") and WindowGetShowing("RandomMountWindow") then
        RandomMountUI.Hide()
    else
        RandomMountUI.Show()
    end
end

----------------------------------------------------------------
-- Tab switching
----------------------------------------------------------------
function RandomMountUI.OnTabClick()
    local tab = SystemData.ActiveWindow.name
    RandomMountUI.SetTab(tab)
end

function RandomMountUI.SetTab(activeTab)
    for tabBtn, contentWin in pairs(RandomMountUI.TABS) do
        if tabBtn == activeTab then
            ButtonSetPressedFlag(tabBtn, true)
            WindowSetShowing(contentWin, true)
        else
            ButtonSetPressedFlag(tabBtn, false)
            WindowSetShowing(contentWin, false)
        end
    end
    RandomMountUI.Refresh()
end

----------------------------------------------------------------
-- Refresh mount lists
----------------------------------------------------------------
function RandomMountUI.Refresh()
    if not RandomMountUI.isInitialized then return end

    -- Update min level edit box
    if DoesWindowExist("RandomMountWindowSettingsContentMinLevelEdit") then
        TextEditBoxSetText("RandomMountWindowSettingsContentMinLevelEdit",
            towstring(tostring(RandomMount.Settings.MinLevel)))
    end

    RandomMountUI.RefreshMountsList()
    RandomMountUI.RefreshBlacklistList()
    RandomMountUI.RefreshCustomMountsList()
end

----------------------------------------------------------------
-- Mounts tab: show all mounts in inventory
----------------------------------------------------------------
function RandomMountUI.RefreshMountsList()
    local parentWin = "RandomMountWindowMountsContentScrollArea"
    if not DoesWindowExist(parentWin) then return end

    -- Clear existing rows
    RandomMountUI.ClearRows(parentWin, "RMMount")

    local mounts = RandomMount.GetInventoryMounts()
    local prevRow = nil

    for i, mount in ipairs(mounts) do
        local rowName = "RMMount" .. i
        if CreateWindowFromTemplate(rowName, "RandomMountRowTemplate", parentWin) then
            WindowSetShowing(rowName, true)
            WindowSetId(rowName, i)

            -- Position
            WindowClearAnchors(rowName)
            if prevRow then
                WindowAddAnchor(rowName, "topleft", prevRow, "bottomleft", 0, 1)
            else
                WindowAddAnchor(rowName, "topleft", parentWin, "topleft", 0, 0)
            end

            -- Icon
            if mount.icon and mount.icon > 0 then
                local texture, x, y = GetIconData(mount.icon)
                if texture then
                    DynamicImageSetTexture(rowName .. "Icon", texture, x, y)
                end
            end

            -- Name
            local nameText = mount.name or L"Unknown"
            if type(nameText) == "string" then nameText = towstring(nameText) end
            LabelSetText(rowName .. "Name", nameText)

            -- ID
            LabelSetText(rowName .. "ID", towstring(tostring(mount.uniqueID)))

            -- Status
            local status = L"Active"
            local statusR, statusG, statusB = 100, 255, 100
            if mount.isBlackListed then
                status = L"Blacklisted"
                statusR, statusG, statusB = 255, 100, 100
            elseif mount.isFastaSquiggy then
                status = L"Squig Only"
                statusR, statusG, statusB = 255, 200, 50
            end
            LabelSetText(rowName .. "Status", status)
            LabelSetTextColor(rowName .. "Status", statusR, statusG, statusB)

            -- Alternating row color
            local rowColor = DataUtils.GetAlternatingRowColor(math.mod(i, 2))
            WindowSetTintColor(rowName .. "Background", rowColor.r, rowColor.g, rowColor.b)
            WindowSetAlpha(rowName .. "Background", 0.3)

            -- Store mount data on the row
            _G[rowName .. "_data"] = mount

            prevRow = rowName
        end
    end
end

----------------------------------------------------------------
-- Blacklist tab: show blacklisted mounts
----------------------------------------------------------------
function RandomMountUI.RefreshBlacklistList()
    local parentWin = "RandomMountWindowBlacklistContentScrollArea"
    if not DoesWindowExist(parentWin) then return end

    -- Clear existing rows
    RandomMountUI.ClearRows(parentWin, "RMBlack")

    -- Build a lookup from uniqueID -> item for display
    local inventory = GetInventoryItemData()
    local itemsByID = {}
    for _, item in pairs(inventory) do
        if item.uniqueID and item.uniqueID > 0 then
            itemsByID[item.uniqueID] = item
        end
    end

    local i = 0
    for mountID, _ in pairs(RandomMount.Settings.BlackList) do
        i = i + 1
        local rowName = "RMBlack" .. i
        if CreateWindowFromTemplate(rowName, "RandomMountRowTemplate", parentWin) then
            WindowSetShowing(rowName, true)
            WindowSetId(rowName, i)

            -- Position
            WindowClearAnchors(rowName)
            if i > 1 then
                WindowAddAnchor(rowName, "topleft", "RMBlack" .. (i - 1), "bottomleft", 0, 1)
            else
                WindowAddAnchor(rowName, "topleft", parentWin, "topleft", 0, 0)
            end

            -- Look up item info by uniqueID
            local itemName = L"(not in bag)"
            local iconNum = 0
            local invItem = itemsByID[mountID]
            if invItem then
                itemName = invItem.name or L"Unknown"
                iconNum = invItem.iconNum or 0
            end

            -- Icon
            if iconNum > 0 then
                local texture, x, y = GetIconData(iconNum)
                if texture then
                    DynamicImageSetTexture(rowName .. "Icon", texture, x, y)
                end
            end

            -- Name
            if type(itemName) == "string" then itemName = towstring(itemName) end
            LabelSetText(rowName .. "Name", itemName)

            -- ID
            LabelSetText(rowName .. "ID", towstring(tostring(mountID)))

            -- Status — hide in blacklist view
            LabelSetText(rowName .. "Status", L"")

            -- Row color
            local rowColor = DataUtils.GetAlternatingRowColor(math.mod(i, 2))
            WindowSetTintColor(rowName .. "Background", rowColor.r, rowColor.g, rowColor.b)
            WindowSetAlpha(rowName .. "Background", 0.3)

            -- Store data
            _G[rowName .. "_data"] = { uniqueID = mountID, isBlackListed = true }
        end
    end
end

----------------------------------------------------------------
-- Custom mounts list (Settings tab)
----------------------------------------------------------------
function RandomMountUI.RefreshCustomMountsList()
    local parentWin = "RandomMountWindowSettingsContentCustomScrollArea"
    if not DoesWindowExist(parentWin) then return end

    RandomMountUI.ClearRows(parentWin, "RMCustom")

    if not RandomMount.Settings.CustomMounts then return end

    local i = 0
    for mountID, _ in pairs(RandomMount.Settings.CustomMounts) do
        i = i + 1
        local rowName = "RMCustom" .. i
        if CreateWindowFromTemplate(rowName, "RandomMountRowTemplate", parentWin) then
            WindowSetShowing(rowName, true)
            WindowSetId(rowName, i)

            WindowClearAnchors(rowName)
            if i > 1 then
                WindowAddAnchor(rowName, "topleft", "RMCustom" .. (i - 1), "bottomleft", 0, 1)
            else
                WindowAddAnchor(rowName, "topleft", parentWin, "topleft", 0, 0)
            end

            LabelSetText(rowName .. "Name", L"Custom Mount")
            LabelSetText(rowName .. "ID", towstring(tostring(mountID)))
            LabelSetText(rowName .. "Status", L"")

            local rowColor = DataUtils.GetAlternatingRowColor(math.mod(i, 2))
            WindowSetTintColor(rowName .. "Background", rowColor.r, rowColor.g, rowColor.b)
            WindowSetAlpha(rowName .. "Background", 0.3)

            _G[rowName .. "_data"] = { uniqueID = mountID, isCustom = true }
        end
    end
end

----------------------------------------------------------------
-- Helper: clear dynamically created rows
----------------------------------------------------------------
function RandomMountUI.ClearRows(parentWin, prefix)
    local idx = 1
    while DoesWindowExist(prefix .. idx) do
        DestroyWindow(prefix .. idx)
        _G[prefix .. idx .. "_data"] = nil
        idx = idx + 1
    end
end

----------------------------------------------------------------
-- Row events
----------------------------------------------------------------
function RandomMountUI.OnRowClick()
    -- Left click does nothing for now (could select)
end

function RandomMountUI.OnRowRightClick()
    local rowName = SystemData.ActiveWindow.name
    -- Walk up to the row root if clicking a child element
    local data = RandomMountUI.GetRowData(rowName)
    if not data then return end

    EA_Window_ContextMenu.CreateContextMenu(rowName)

    if data.isCustom then
        EA_Window_ContextMenu.AddMenuItem(L"Remove Custom Mount",
            function() RandomMount.RemoveCustomMount(data.uniqueID); RandomMountUI.Refresh() end,
            false, true)
    elseif data.isBlackListed then
        EA_Window_ContextMenu.AddMenuItem(L"Remove from Blacklist",
            function() RandomMount.removeFromBlackList(data.uniqueID); RandomMountUI.Refresh() end,
            false, true)
    else
        EA_Window_ContextMenu.AddMenuItem(L"Blacklist",
            function()
                RandomMount.addToBlackList(data.uniqueID)
                RandomMountUI.Refresh()
            end,
            false, true)
    end

    EA_Window_ContextMenu.Finalize()
end

function RandomMountUI.GetRowData(windowName)
    -- Try the window itself first
    if _G[windowName .. "_data"] then
        return _G[windowName .. "_data"]
    end
    -- Walk up the parent chain until we find a window with _data
    local current = windowName
    for attempt = 1, 5 do
        local parent = WindowGetParent(current)
        if not parent or parent == "" or parent == "Root" then
            break
        end
        if _G[parent .. "_data"] then
            return _G[parent .. "_data"]
        end
        current = parent
    end
    return nil
end

function RandomMountUI.OnRowMouseOver()
    local rowName = SystemData.ActiveWindow.name
    local data = RandomMountUI.GetRowData(rowName)
    if not data then return end

    Tooltips.CreateTextOnlyTooltip(SystemData.ActiveWindow.name, nil)
    Tooltips.SetTooltipText(1, 1, L"ID: " .. towstring(tostring(data.uniqueID)))
    Tooltips.SetTooltipColorDef(1, 1, Tooltips.COLOR_HEADING)
    if data.name then
        Tooltips.AddLineToTooltip(nil)
        local nameStr = data.name
        if type(nameStr) == "string" then nameStr = towstring(nameStr) end
        Tooltips.SetTooltipText(2, 1, nameStr)
    end
    Tooltips.Finalize()
    Tooltips.AnchorTooltip(Tooltips.ANCHOR_WINDOW_RIGHT)
end

function RandomMountUI.OnRowMouseOverEnd()
    Tooltips.ClearTooltip()
end

----------------------------------------------------------------
-- Settings tab: Min Level
----------------------------------------------------------------
function RandomMountUI.OnMinLevelChanged()
    local text = TextEditBoxGetText("RandomMountWindowSettingsContentMinLevelEdit")
    local val = tonumber(tostring(text))
    if val and val >= 0 then
        RandomMount.Settings.MinLevel = val
        RandomMount.print("MinLevel set to " .. tostring(val))
    else
        RandomMount.print("Invalid level value.")
    end
end

----------------------------------------------------------------
-- Settings tab: Drop zone for adding unknown mounts
----------------------------------------------------------------
function RandomMountUI.OnDropSlotLButtonUp()
    if Cursor.IconOnCursor() then
        if Cursor.Data.Source == Cursor.SOURCE_INVENTORY then
            local items = DataUtils.GetItems()
            local itemData = items[Cursor.Data.SourceSlot]
            if itemData then
                RandomMountUI.pendingDropItem = {
                    uniqueID = itemData.uniqueID,
                    name = itemData.name,
                    iconNum = itemData.iconNum,
                    bagSlot = Cursor.Data.SourceSlot,
                }
                -- Update the drop slot icon
                if itemData.iconNum and itemData.iconNum > 0 then
                    local texture, x, y = GetIconData(itemData.iconNum)
                    if texture then
                        DynamicImageSetTexture("RandomMountWindowSettingsContentDropSlotIcon", texture, x, y)
                    end
                end
                -- Update info label
                local nameText = itemData.name or L"Unknown"
                if type(nameText) == "string" then nameText = towstring(nameText) end
                LabelSetText("RandomMountWindowSettingsContentDropInfo",
                    nameText .. L"\nID: " .. towstring(tostring(itemData.uniqueID)))
            end
            Cursor.Clear()
        else
            Cursor.Clear()
            RandomMount.print("Please drag an item from your inventory.")
        end
        return
    end
end

function RandomMountUI.OnDropSlotMouseOver()
    Tooltips.CreateTextOnlyTooltip(SystemData.ActiveWindow.name, nil)
    Tooltips.SetTooltipText(1, 1, L"Drop a mount item here")
    Tooltips.SetTooltipColorDef(1, 1, Tooltips.COLOR_HEADING)
    Tooltips.Finalize()
    Tooltips.AnchorTooltip(Tooltips.ANCHOR_WINDOW_RIGHT)
end

function RandomMountUI.OnDropSlotMouseOverEnd()
    Tooltips.ClearTooltip()
end

function RandomMountUI.OnAddCustomMount()
    if not RandomMountUI.pendingDropItem then
        RandomMount.print("Drag a mount item to the slot first.")
        return
    end

    local id = RandomMountUI.pendingDropItem.uniqueID
    if RandomMount.is_mount({ uniqueID = id }) then
        RandomMount.print("Item " .. tostring(id) .. " is already a known mount.")
    else
        RandomMount.AddCustomMount(id)
    end

    -- Clear the drop slot
    RandomMountUI.pendingDropItem = nil
    DynamicImageSetTexture("RandomMountWindowSettingsContentDropSlotIcon", "", 0, 0)
    LabelSetText("RandomMountWindowSettingsContentDropInfo", L"Drag a mount item here\nfrom your inventory.")

    RandomMountUI.Refresh()
end
