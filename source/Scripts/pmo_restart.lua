-- Mod Options Framework: optional "Save & restart game" support.
--
-- Everything in this module is pure Lua with no UE4SS calls so the spec
-- runner can exercise it. main.lua owns the in-game half: it asks Palworld
-- to Return to Title (which saves), waits for the title map, then quits.
-- This module only decides whether a relaunch is possible and builds the
-- detached helper command that starts Palworld again after the process exits.
local restart = {}

restart.steam_app_id = "1623730"
restart.process_name = "Palworld-Win64-Shipping"

local SEPARATOR = "[/\\]"

local function parent(path)
    local result = path:match("^(.*)" .. SEPARATOR .. "[^/\\]+$")
    if result == nil or result == "" then
        return nil
    end
    return result
end

-- The framework lives at <Game>\Pal\Binaries\Win64\ue4ss\Mods\PalModOptions\Scripts.
-- The launcher markers sit in the Win64 directory and above it, so return
-- everything before the "ue4ss" path segment.
function restart.binaries_directory(script_directory)
    local directory = tostring(script_directory or "")
    local binaries = directory:match("^(.-)" .. SEPARATOR .. "[uU][eE]4[sS][sS]" .. SEPARATOR)
    if binaries ~= nil and binaries ~= "" then
        return binaries
    end
    -- Fallback: four levels above Scripts (Scripts, PalModOptions, Mods, loader).
    local current = directory
    for _ = 1, 4 do
        current = parent(current)
        if current == nil then
            return nil
        end
    end
    return current
end

-- <Game>\Pal\Binaries\Win64 -> <Game>
function restart.game_root(binaries_directory)
    local current = tostring(binaries_directory or "")
    for _ = 1, 3 do
        current = parent(current)
        if current == nil then
            return nil
        end
    end
    return current
end

-- Files whose presence identifies the Steam build. Palworld ships the
-- Steamworks DLL under Engine\Binaries\ThirdParty, not beside the game exe.
function restart.steam_markers(binaries_directory)
    local markers = {}
    if type(binaries_directory) ~= "string" or binaries_directory == "" then
        return markers
    end
    table.insert(markers, binaries_directory .. "\\steam_api64.dll")
    local root = restart.game_root(binaries_directory)
    if root ~= nil then
        for _, version in ipairs({ "Steamv153", "Steamv157", "Steamv162" }) do
            table.insert(
                markers,
                root .. "\\Engine\\Binaries\\ThirdParty\\Steamworks\\" .. version
                    .. "\\Win64\\steam_api64.dll"
            )
        end
    end
    return markers
end

-- Returns "steam" when the install is a Steam one, otherwise nil. Every Steam
-- library keeps games under steamapps\common, which is the most stable
-- signal; the Steamworks DLL is the fallback. Game Pass and Xbox builds match
-- neither: the framework then offers "Save & quit game" instead of a restart.
function restart.detect_launcher(binaries_directory, file_exists)
    if type(binaries_directory) ~= "string" or binaries_directory == "" then
        return nil
    end
    if binaries_directory:lower():find("[/\\]steamapps[/\\]common[/\\]") then
        return "steam"
    end
    if type(file_exists) ~= "function" then
        return nil
    end
    for _, marker in ipairs(restart.steam_markers(binaries_directory)) do
        if file_exists(marker) then
            return "steam"
        end
    end
    return nil
end

-- Builds the command handed to os.execute. It must return immediately, so
-- "start" launches a detached PowerShell that outlives the game process,
-- waits for Palworld to exit, gives Steam a moment to notice, and relaunches
-- through the Steam protocol handler. Returns nil when relaunch is unsupported.
function restart.relaunch_command(launcher, process_name, app_id)
    if launcher ~= "steam" then
        return nil
    end
    process_name = tostring(process_name or restart.process_name)
    app_id = tostring(app_id or restart.steam_app_id)
    if not process_name:match("^[%w%-_.]+$") or not app_id:match("^%d+$") then
        return nil
    end
    local script = table.concat({
        "Wait-Process -Name '" .. process_name .. "' -Timeout 600 -ErrorAction SilentlyContinue",
        "Start-Sleep -Seconds 3",
        "Start-Process 'steam://rungameid/" .. app_id .. "'",
    }, "; ")
    return 'start "" /min powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass'
        .. ' -WindowStyle Hidden -Command "' .. script .. '"'
end

-- Runs the relaunch helper. Lua 5.4 os.execute returns true on a zero exit
-- status; "start" returns as soon as the helper process exists.
function restart.spawn(command, execute)
    if type(command) ~= "string" or command == "" then
        return false
    end
    execute = execute or os.execute
    local ok, result = pcall(execute, command)
    return ok and result == true
end

return restart
