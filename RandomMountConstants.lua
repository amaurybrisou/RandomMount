-- RandomMountConstants.lua
-- All mount ID definitions and constants for RandomMount

RandomMount = RandomMount or {}
RandomMount.Constants = {}

RandomMount.Constants.VERSION = "v0.2.0"

-- Squig Armor ability ID (buff check)
RandomMount.Constants.SQUIG_ARMOR_ABILITY_ID = 1830

-- Fasta Squiggy item unique ID
RandomMount.Constants.FASTA_SQUIGGY_ID = 12

-- Mount ID ranges: {min, max}
RandomMount.Constants.MountRanges = {
    {186801, 186867},   -- Copters, Wolves, Boars, Horses (Order/Destro basic)
    {186859, 186879},   -- Additional basic mounts
    {186900, 186952},   -- Additional mounts
    {208003, 208049},   -- Advanced mounts (Copters, Wolves, Boars, Horses, Chaos, Cold Ones, Hoverboards)
    {440035, 440038},   -- Special mounts
    {15006, 15007},     -- Special mounts
    {468001, 468009},   -- Special mounts
}

-- Individual mount IDs (not covered by ranges)
RandomMount.Constants.MountSingles = {
    [440261] = true,
    [5869]   = true,
    [450919] = true,
    [207865] = true,
    [462002] = true,
    [12945]  = true,
    [450914] = true,
    [583]    = true,
    [2589]   = true,
    [387034] = true,
    [380101] = true,
    [207844] = true,
    -- Manticore/Griffon (from JunkDump)
    [207287] = true,
    [207388] = true,
    [207389] = true,
    [207390] = true,
    [207391] = true,
    -- Fasta Squiggy! (Squig Herder only, requires Squig Armor)
    [12]     = true,
}
