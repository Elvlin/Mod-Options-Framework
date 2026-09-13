package.path = "../source/Scripts/?.lua;" .. package.path

local restart = require("pmo_restart")

local STEAM_WIN64 = [[G:\SteamLibrary\steamapps\common\Palworld\Pal\Binaries\Win64]]
local OTHER_WIN64 = [[D:\Games\Palworld\Pal\Binaries\Win64]]

-- binaries_directory: everything before the ue4ss segment, any separator/case.
assert(restart.binaries_directory(STEAM_WIN64 .. [[\ue4ss\Mods\PalModOptions\Scripts]]) == STEAM_WIN64)
assert(restart.binaries_directory(
    "C:/Games/Palworld/Pal/Binaries/Win64/UE4SS/Mods/PalModOptions/Scripts"
) == "C:/Games/Palworld/Pal/Binaries/Win64")
-- Fallback when the folder is not called ue4ss: four levels up.
assert(restart.binaries_directory(
    [[D:\Palworld\Pal\Binaries\Win64\loader\Mods\PalModOptions\Scripts]]
) == [[D:\Palworld\Pal\Binaries\Win64]])
assert(restart.binaries_directory("Scripts") == nil)
assert(restart.binaries_directory(nil) == nil)

-- game_root: Win64 -> Binaries -> Pal -> game folder.
assert(restart.game_root(STEAM_WIN64) == [[G:\SteamLibrary\steamapps\common\Palworld]])
assert(restart.game_root([[Win64]]) == nil)
assert(restart.game_root(nil) == nil)

-- steam_markers: beside the exe first, then the engine's Steamworks folders.
local markers = restart.steam_markers(OTHER_WIN64)
assert(markers[1] == OTHER_WIN64 .. [[\steam_api64.dll]])
assert(markers[2] == [[D:\Games\Palworld\Engine\Binaries\ThirdParty\Steamworks\Steamv153\Win64\steam_api64.dll]])
assert(#markers >= 3)
assert(#restart.steam_markers(nil) == 0)

-- detect_launcher: a Steam library path is enough on its own.
assert(restart.detect_launcher(STEAM_WIN64, function()
    return false
end) == "steam")
assert(restart.detect_launcher("c:/steamlibrary/STEAMAPPS/COMMON/Palworld/Pal/Binaries/Win64", nil) == "steam")
-- Outside a Steam library, the Steamworks DLL decides.
local probed = {}
local function exists_engine_dll(path)
    probed[#probed + 1] = path
    return path == markers[2]
end
assert(restart.detect_launcher(OTHER_WIN64, exists_engine_dll) == "steam")
assert(probed[1] == markers[1] and probed[2] == markers[2])
assert(restart.detect_launcher(OTHER_WIN64, function(path)
    return path == markers[1]
end) == "steam")
assert(restart.detect_launcher(OTHER_WIN64, function()
    return false
end) == nil)
assert(restart.detect_launcher([[C:\XboxGames\Palworld\Content\Pal\Binaries\WinGDK]], function()
    return false
end) == nil)
assert(restart.detect_launcher(OTHER_WIN64, nil) == nil)
assert(restart.detect_launcher(nil, exists_engine_dll) == nil)
assert(restart.detect_launcher("", exists_engine_dll) == nil)

-- relaunch_command: detached, minimized, waits for the game, relaunches via Steam.
local command = restart.relaunch_command("steam", restart.process_name, restart.steam_app_id)
assert(type(command) == "string")
assert(command:sub(1, #'start "" /min powershell') == 'start "" /min powershell')
assert(command:find("-WindowStyle Hidden", 1, true) ~= nil)
assert(command:find("Wait-Process -Name 'Palworld-Win64-Shipping'", 1, true) ~= nil)
assert(command:find("-ErrorAction SilentlyContinue", 1, true) ~= nil)
assert(command:find("Start-Sleep -Seconds 3", 1, true) ~= nil)
assert(command:find("Start-Process 'steam://rungameid/1623730'", 1, true) ~= nil)
assert(restart.relaunch_command("steam") == command)
assert(restart.relaunch_command(nil, restart.process_name, restart.steam_app_id) == nil)
assert(restart.relaunch_command("gamepass", restart.process_name, restart.steam_app_id) == nil)
-- Refuse anything that could break out of the quoted PowerShell command.
assert(restart.relaunch_command("steam", "Pal\" & calc", restart.steam_app_id) == nil)
assert(restart.relaunch_command("steam", restart.process_name, "1623730'; calc") == nil)

-- spawn: true only when the executor reports a zero exit status.
local executed = nil
assert(restart.spawn(command, function(value)
    executed = value
    return true, "exit", 0
end) == true)
assert(executed == command)
assert(restart.spawn(command, function()
    return nil, "exit", 1
end) == false)
assert(restart.spawn(command, function()
    error("no shell")
end) == false)
assert(restart.spawn(nil, function()
    error("must not run")
end) == false)
assert(restart.spawn("", function()
    error("must not run")
end) == false)

print("Mod Options Framework restart specification passed")
