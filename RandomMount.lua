-- RandomMount.lua
-- Main entry point: initialization, slash commands, macro, shutdown.
-- Core logic is in RandomMountCore.lua
-- Constants are in RandomMountConstants.lua
-- UI is in RandomMountUI.lua / RandomMountUI.xml

RandomMount = RandomMount or {}

function RandomMount.Initialize()
    RandomMount.print("Version " .. RandomMount.Constants.VERSION .. " loading.")

    if LibSlash then
        LibSlash.RegisterSlashCmd("rm", RandomMount.SlashHandler)
    end

    RandomMount.Settings = RandomMount.Settings or RandomMount.Defaults()

    -- Ensure CustomMounts table exists (upgrade from older saved settings)
    if not RandomMount.Settings.CustomMounts then
        RandomMount.Settings.CustomMounts = {}
    end

    RandomMount.buildMountsInBagPack()
    RandomMount.CreateMacro(L"RandomMount", L"/script RandomMount.Mount()", 218)

    -- Only register buff tracking for Squig Herders (Fasta Squiggy detection)
    if GameData.Player.career.line == GameData.CareerLine.SQUIG_HERDER then
        RegisterEventHandler(SystemData.Events.PLAYER_EFFECTS_UPDATED, "RandomMount.OnEvent")
    end

    RandomMount.print("RandomMount " .. RandomMount.Constants.VERSION .. " loaded. Use /rm show to open settings.")
end

function RandomMount.SlashHandler(cmd)
    local opt, args = cmd:match("([a-zA-Z0-9]+)[ ]?(.*)")
    if opt then opt = opt:lower() end
    if args then args = args:lower() end

    if opt == "show" or opt == "ui" or opt == "config" then
        RandomMountUI.Toggle()
    elseif opt == "hide" then
        RandomMountUI.Hide()
    elseif opt == "minlevel" or opt == "ml" then
        RandomMount.Settings.MinLevel = tonumber(args)
        RandomMount.print("MinLevel set to " .. tostring(RandomMount.Settings.MinLevel))
    elseif opt == "bl" then
        RandomMount.addToBlackList(tonumber(args))
    elseif opt == "rbl" then
        RandomMount.removeFromBlackList(tonumber(args))
    elseif opt == "dbl" then
        RandomMount.displayBlackList()
    elseif opt == "dam" then
        RandomMount.displayAvailableMounts()
    else
        RandomMount.print("[Usage] /rm show : open settings UI")
        RandomMount.print("[Usage] /rm hide : close settings UI")
        RandomMount.print("[Usage] /rm ml <level> : set minimum mount level")
        RandomMount.print("[Usage] /rm dbl : display the blacklist")
        RandomMount.print("[Usage] /rm dam : display available mounts")
        RandomMount.print("[Usage] /rm bl <mount_id> : blacklist a mount")
        RandomMount.print("[Usage] /rm rbl <mount_id> : remove a mount from blacklist")
        RandomMount.print("[Usage] /rm help : display this help")
    end
end

function RandomMount.Shutdown()
    if LibSlash ~= nil then
        LibSlash.UnregisterSlashCmd("rm")
    end
end

function RandomMount.GetMacroId(aWString)
    local macros = DataUtils.GetMacros()
    for slot = 1, EA_Window_Macro.NUM_MACROS do
        if macros[slot] and (macros[slot].text == aWString or macros[slot].name == aWString) then
            return slot
        end
    end
end

function RandomMount.CreateMacro(name, text, iconId)
    local slot = RandomMount.GetMacroId(name)
    if slot then return slot end
    local macros = DataUtils.GetMacros()
    for slot = 1, EA_Window_Macro.NUM_MACROS do
        if macros[slot].text == L"" then
            SetMacroData(name, text, iconId, slot)
            EA_Window_Macro.UpdateMacros()
            return slot
        end
    end
end