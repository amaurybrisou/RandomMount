-- RandomMountCore.lua
-- Core mount logic: detection, building mount pool, mounting

RandomMount = RandomMount or {}
RandomMount.MountBagSlotNumbers = {}
RandomMount.MountNumbers = 0
RandomMount.SquigMountSlot = -1

----------------------------------------------------------------
-- Settings defaults
----------------------------------------------------------------
function RandomMount.Defaults()
    return {
        MinLevel = 16,
        BlackList = {},
        CustomMounts = {},  -- user-added mount IDs via drag-drop {[uniqueID] = true}
    }
end

----------------------------------------------------------------
-- Mount identification
----------------------------------------------------------------
function RandomMount.is_mount(item)
    local id = item.uniqueID

    -- Check built-in ranges
    for _, r in ipairs(RandomMount.Constants.MountRanges) do
        if id >= r[1] and id <= r[2] then
            return true
        end
    end

    -- Check built-in singles
    if RandomMount.Constants.MountSingles[id] then
        return true
    end

    -- Check user-added custom mounts
    if RandomMount.Settings and RandomMount.Settings.CustomMounts and RandomMount.Settings.CustomMounts[id] then
        return true
    end

    return false
end

----------------------------------------------------------------
-- Blacklist management
-- BlackList is a simple set: {[uniqueID] = true}
----------------------------------------------------------------
function RandomMount.IsBlackListed(item)
    if not RandomMount.Settings or not RandomMount.Settings.BlackList then
        return false
    end
    return RandomMount.Settings.BlackList[item.uniqueID] == true
end

function RandomMount.addToBlackList(mountID, silent)
    RandomMount.Settings.BlackList[mountID] = true
    if not silent then
        RandomMount.print(tostring(mountID) .. " blacklisted")
    end
end

function RandomMount.removeFromBlackList(mountID)
    if RandomMount.Settings.BlackList[mountID] then
        RandomMount.Settings.BlackList[mountID] = nil
        RandomMount.print(tostring(mountID) .. " removed from blacklist")
    else
        RandomMount.print(tostring(mountID) .. " is not blacklisted")
    end
end

----------------------------------------------------------------
-- Custom mount management (user-added via UI drag-drop)
----------------------------------------------------------------
function RandomMount.AddCustomMount(uniqueID)
    if not RandomMount.Settings.CustomMounts then
        RandomMount.Settings.CustomMounts = {}
    end
    RandomMount.Settings.CustomMounts[uniqueID] = true
    RandomMount.print("Custom mount added: " .. tostring(uniqueID))
end

function RandomMount.RemoveCustomMount(uniqueID)
    if RandomMount.Settings.CustomMounts and RandomMount.Settings.CustomMounts[uniqueID] then
        RandomMount.Settings.CustomMounts[uniqueID] = nil
        RandomMount.print("Custom mount removed: " .. tostring(uniqueID))
    end
end

----------------------------------------------------------------
-- Display helpers
----------------------------------------------------------------
function RandomMount.displayBlackList()
    RandomMount.print("Blacklisted Mounts:")
    -- Build a lookup from uniqueID -> item for display purposes
    local inventory = GetInventoryItemData()
    local itemsByID = {}
    for _, item in pairs(inventory) do
        if item.uniqueID and item.uniqueID > 0 then
            itemsByID[item.uniqueID] = item
        end
    end
    for mountID, _ in pairs(RandomMount.Settings.BlackList) do
        local pString = "Mount ID: " .. tostring(mountID)
        local item = itemsByID[mountID]
        if item then
            pString = pString .. " - " .. tostring(item.name)
        else
            pString = pString .. " (not in bag)"
        end
        RandomMount.print(pString)
    end
end

function RandomMount.displayAvailableMounts()
    local inventory = GetInventoryItemData()
    for _, item in pairs(inventory) do
        if RandomMount.is_mount(item) then
            RandomMount.print("Mount Name: " .. tostring(item.name) .. " Mount ID: " .. item.uniqueID)
        end
    end
end

----------------------------------------------------------------
-- Get all mounts currently in inventory (for UI)
----------------------------------------------------------------
function RandomMount.GetInventoryMounts()
    local mounts = {}
    local inventory = GetInventoryItemData()
    for dataIdx, item in pairs(inventory) do
        if RandomMount.is_mount(item) then
            table.insert(mounts, {
                uniqueID = item.uniqueID,
                name = item.name,
                level = item.level,
                icon = item.iconNum,
                bagSlot = dataIdx,
                isBlackListed = RandomMount.IsBlackListed(item),
                isFastaSquiggy = (item.uniqueID == RandomMount.Constants.FASTA_SQUIGGY_ID),
            })
        end
    end
    return mounts
end

----------------------------------------------------------------
-- Squig Armor buff detection
----------------------------------------------------------------
function RandomMount.CheckSquigArmor()
    if GameData.Player.career.line ~= GameData.CareerLine.SQUIG_HERDER then
        return false
    end
    local curBuffs = GetBuffs(GameData.BuffTargetType.SELF)
    for _, k in pairs(curBuffs) do
        if k.abilityId == RandomMount.Constants.SQUIG_ARMOR_ABILITY_ID
           or k.name == L"Squig Armor" then
            return true
        end
    end
    return false
end

----------------------------------------------------------------
-- Build mount pool from bag
----------------------------------------------------------------
function RandomMount.buildMountsInBagPack()
    local inventory = GetInventoryItemData()
    local battleLevel = GameData.Player.battleLevel

    local minLevel = RandomMount.Settings.MinLevel
    if RandomMount.Settings.MinLevel > battleLevel then
        minLevel = 0
    end

    -- Clear stale mount pool data
    RandomMount.MountBagSlotNumbers = {}
    RandomMount.SquigMountSlot = -1

    local i = 0
    for dataIdx, item in pairs(inventory) do
        if item.uniqueID == RandomMount.Constants.FASTA_SQUIGGY_ID then
            RandomMount.SquigMountSlot = dataIdx
        end
        if RandomMount.is_mount(item) then
            -- Fasta Squiggy can only be used by Squig Herders in Squig Armor, skip from regular pool
            if item.uniqueID == RandomMount.Constants.FASTA_SQUIGGY_ID then
                -- handled separately via SquigMountSlot
            elseif not RandomMount.IsBlackListed(item)
                   and battleLevel >= item.level
                   and item.level >= minLevel then
                RandomMount.MountBagSlotNumbers[i] = dataIdx
                i = i + 1
            end
        end
    end
    RandomMount.MountNumbers = i
end

----------------------------------------------------------------
-- Mount action
----------------------------------------------------------------
function RandomMount.Mount()
    RandomMount.buildMountsInBagPack()

    if RandomMount.CheckSquigArmor() and RandomMount.SquigMountSlot >= 0 then
        SendUseItem(GameData.ItemLocs.INVENTORY, RandomMount.SquigMountSlot, 0, 0, 0)
        return
    end

    if RandomMount.MountNumbers == 0 then
        RandomMount.print("no mounts available")
        return
    end
    local i = math.random(0, RandomMount.MountNumbers - 1)
    SendUseItem(GameData.ItemLocs.INVENTORY, RandomMount.MountBagSlotNumbers[i], 0, 0, 0)
end

----------------------------------------------------------------
-- Utility
----------------------------------------------------------------
function RandomMount.print(text)
    if text == nil then
        text = ""
    end
    EA_ChatWindow.Print(L"[RandomMount] " .. towstring(text))
end

function RandomMount.SetMinLevel(arg)
    RandomMount.Settings.MinLevel = arg
end
