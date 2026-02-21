-- RandomMount.lua
RandomMount = {}
RandomMount.VERSION = "v0.0.1"
RandomMount.MountBagSlotNumbers = {}
RandomMount.MountNumbers = 0
RandomMount.HasSquigArmor = false
RandomMount.SquigMountSlot = -1

function RandomMount.Defaults()
	return {
		MinLevel = 16,
		BlackList = {
			[208040] = false
		}
	}
end

function RandomMount.Initialize()
	RandomMount.print("Version " .. RandomMount.VERSION .. " loading.")
	if LibSlash then
		LibSlash.RegisterSlashCmd("rm", RandomMount.SlashHandler)
	end

	RandomMount.Settings = RandomMount.Settings or RandomMount.Defaults()

	RandomMount.buildMountsInBagPack()
    RandomMount.CreateMacro(L"RandomMount", L"/script RandomMount.Mount()", 218)

	RegisterEventHandler(SystemData.Events.PLAYER_EFFECTS_UPDATED, "RandomMount.OnEvent")

	RandomMount.print("RandomMount " .. RandomMount.VERSION .. " loaded")
end

function RandomMount.OnEvent()
	if GameData.Player.career.line ~= GameData.CareerLine.SQUIG_HERDER
	then
		return
	end
	RandomMount.HasSquigArmor = false
	local curBuffs = GetBuffs(GameData.BuffTargetType.SELF)
	for _, k in ipairs(curBuffs) do
		if k["abilityId"] == 20361 or k["abilityId"] == 2178 or  k["abilityId"] == 1830 then
			RandomMount.HasSquigArmor = true
			break
		end
	end
end


function RandomMount.SlashHandler(cmd)
	local opt, args = cmd:match("([a-zA-Z0-9]+)[ ]?(.*)")
	if opt then opt = opt:lower() end
	if args then args = args:lower() end
	if opt == "minlevel" or opt == "ml" then
		RandomMount.Settings.MinLevel = tonumber(args)
		RandomMount.print("MinLevel set to " .. tostring(RandomMount.Settings.MinLevel))
	elseif opt == "bl" then
		RandomMount.addToBlackList(tonumber(args), false, false)
	elseif opt == "rbl" then
		RandomMount.removeFromBlackList(tonumber(args))
	elseif opt == "dbl" then
		RandomMount.displayBlackList()
	elseif opt == "dam" then
		RandomMount.displayAvailableMounts()
	elseif opt == "help" or true then
		RandomMount.print("[Usage] /rm ml <integer> : set the minimum level of a mount to use, preferably. level 2 mount if none of the other higher level mounts will still be selected in T1")
		RandomMount.print("[Usage] /rm dbl : display the blacklist")
		RandomMount.print("[Usage] /rm dam : display available mounts")
		RandomMount.print("[Usage] /rm bl <mount_id> : blacklist a mount")
		RandomMount.print("[Usage] /rm rbl <mount_id> : remove a mount from blacklist")
		RandomMount.print("[Usage] /rm help : display this help")
	end
end


function RandomMount.addToBlackList(mountID, bagSlot, doNotDisplay)
	RandomMount.Settings.BlackList[mountID] = bagSlot
    if doNotDisplay == false then
		RandomMount.print(tostring(mountID) .. " blacklisted (Slot: " .. tostring(bagSlot) .. ")")
	end
end

-- Function to remove an integer from the BlackList table
function RandomMount.removeFromBlackList(mountID)
    if RandomMount.Settings.BlackList[mountID] then
        RandomMount.Settings.BlackList[mountID] = nil
        RandomMount.print(tostring(mountID) .. " removed from blacklist")
    else
        RandomMount.print(tostring(mountID) .. " is not blacklisted")
    end
end

function RandomMount.displayBlackList()
    RandomMount.print("Blacklisted Mounts:")
    local inventory = GetInventoryItemData()

    for mountID, bagSlot in pairs(RandomMount.Settings.BlackList) do
		local pString = "Mount ID: " .. tostring(mountID) .. ", Bag Slot: " .. tostring(bagSlot)
        local myItemData = inventory[bagSlot]
        if myItemData then
            pString = pString .. " Mount Name: " .. tostring(myItemData.name)
        end
		RandomMount.print(pString)
    end
end

function RandomMount.displayAvailableMounts()
	local inventory = GetInventoryItemData()

	for _, item in ipairs(inventory) do
		if RandomMount.is_mount(item) then
			RandomMount.print("Mount Name: " .. tostring(item.name) .. " Mount ID: " .. item.uniqueID)
		end
	end
end

function RandomMount.Mount()
	if RandomMount.HasSquigArmor then
		SendUseItem(GameData.ItemLocs.INVENTORY, RandomMount.SquigMountSlot, 0, 0, 0)
		return
	end

	RandomMount.buildMountsInBagPack()
	if RandomMount.MountNumbers == 0 then
		RandomMount.print("no mounts available")
	end
    local i = math.random(0, RandomMount.MountNumbers - 1)
    SendUseItem(GameData.ItemLocs.INVENTORY, RandomMount.MountBagSlotNumbers[i], 0, 0, 0)
end

function RandomMount.SetMinLevel(arg)
	RandomMount.Settings.MinLevel = arg
end

function RandomMount.print(text)
	if text == nil then
		text = ""
	end
	EA_ChatWindow.Print(L"[RandomMount] " .. towstring(text))
end

function RandomMount.is_mount(item)
    local id = item.uniqueID

    -- Define mount ID ranges
    local ranges = {
        {186801, 186867},
		{186859, 186879},
		{186900, 186952},
        {208003, 208049},
        {440035, 440038},
        {15006, 15007},
        {468001, 468009},
    }

    -- Define exact single mount IDs
    local singles = {
        [440261] = true, [5869] = true, [450919] = true, [207865] = true,
        [462002] = true, [12945] = true, [450914] = true, [583] = true,
        [2589] = true, [387034] = true, [380101] = true, [207844] = true,
        -- Manticore/Griffon (from JunkDump)
        [207287] = true, [207388] = true, [207389] = true, [207390] = true,
        [207391] = true,
        -- Fasta Squiggy! (Squig Herder only, requires Squig Armor)
        [12] = true,
    }

    -- Check if in range
    for _, r in ipairs(ranges) do
        if id >= r[1] and id <= r[2] then
            return true
        end
    end

    -- Check if exact match
    return singles[id] or false
end

-- b

function RandomMount.buildMountsInBagPack()
	local inventory = GetInventoryItemData()
	local battleLevel = GameData.Player.battleLevel

	local minLevel = RandomMount.Settings.MinLevel
	if RandomMount.Settings.MinLevel > battleLevel then
		minLevel = 0
	end

    local i = 0
    for dataIdx, item in pairs(inventory) do
		if item.uniqueID == 12 then
			RandomMount.SquigMountSlot = dataIdx
		end
		if RandomMount.is_mount(item) then
			-- Fasta Squiggy can only be used by Squig Herders in Squig Armor, skip from regular pool
			if item.uniqueID == 12 then
				-- handled separately via SquigMountSlot
			elseif RandomMount.IsBlackListed(item) then
				RandomMount.addToBlackList(item.uniqueID, dataIdx, true)
			elseif battleLevel >= item.level and item.level >= minLevel then
				RandomMount.MountBagSlotNumbers[i] = dataIdx
				i = i + 1
			end
		end
    end
    RandomMount.MountNumbers = i
end

function RandomMount.IsBlackListed(item)
	for blID, v in pairs(RandomMount.Settings.BlackList) do
		if item.uniqueID == blID then
			return true
		end
	end

	return false
end

function RandomMount.Shutdown()
	if LibSlash ~= nil then
        LibSlash.UnregisterSlashCmd("rm")
    end
end

function RandomMount.GetMacroId(aWString)
	local macros = DataUtils.GetMacros()
	for slot = 1, EA_Window_Macro.NUM_MACROS do
		if macros[slot] and (macros[slot].text == aWString or macros[slot].name == aWString) then return slot end
	end
end

function RandomMount.CreateMacro(name, text, iconId)
	local slot = RandomMount.GetMacroId (name)
	if (slot) then return slot end
	local macros = DataUtils.GetMacros()
	for slot = 1, EA_Window_Macro.NUM_MACROS
	do
		if (macros[slot].text == L"")
		then
			SetMacroData (name, text, iconId, slot)
 			EA_Window_Macro.UpdateMacros ()
			return slot
		end
	end
end