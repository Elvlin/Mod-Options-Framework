package.path = "../sdk/?.lua;../source/Scripts/?.lua;" .. package.path

local saved_lines = {
    "# Mod Options Framework API 1",
    "# StartupSpec schema 1",
    'hotkey="X"',
    "enabled=true",
}

io.open = function(path, mode)
    assert(mode == "r")
    assert(path:match("StartupSpec%.ini$"))
    return {
        lines = function()
            local index = 0
            return function()
                index = index + 1
                return saved_lines[index]
            end
        end,
        close = function()
        end,
    }
end

local function schema()
    return {
        id = "StartupSpec",
        title = "Startup specification",
        version = 1,
        apply_mode = "restart_mod",
        options = {
            {
                key = "hotkey",
                type = "keybind",
                default = "F1",
            },
            {
                key = "enabled",
                type = "boolean",
                default = false,
            },
        },
    }
end

local function load_client(shared, scheduler)
    package.loaded["PalModOptionsClient"] = nil
    ModRef = {
        GetSharedVariable = function(_, key)
            local value = shared[key]
            if type(scheduler.on_get) == "function" then
                scheduler.on_get(key, value, shared)
            end
            return value
        end,
        SetSharedVariable = function(_, key, value)
            shared[key] = value
            if type(scheduler.on_set) == "function" then
                scheduler.on_set(key, value, shared)
            end
        end,
    }
    ExecuteInGameThreadWithDelay = function(delay_ms, callback)
        scheduler.tasks[#scheduler.tasks + 1] = {
            delay_ms = delay_ms,
            callback = callback,
        }
        return #scheduler.tasks
    end
    return require("PalModOptionsClient")
end

local function ready_shared(session)
    return {
        ["PalModOptions.V1.ApiVersion"] = 1,
        ["PalModOptions.V1.Session"] = session,
        ["PalModOptions.V1.ConfigDirectory"] = ".",
        ["PalModOptions.V1.Registry." .. session] = "",
    }
end

local function run_next(scheduler, expected_delay)
    assert(#scheduler.tasks == 1)
    local task = scheduler.tasks[1]
    scheduler.tasks = {}
    assert(task.delay_ms == expected_delay)
    task.callback()
    return task.callback
end

do
    local scheduler = { tasks = {} }
    local shared = ready_shared("immediate")
    local client = load_client(shared, scheduler)
    local callback_count = 0
    local callback_settings = nil
    local started, registration_error = client.register_when_ready(
        schema(),
        function(settings, callback_error)
            callback_count = callback_count + 1
            assert(callback_error == nil)
            callback_settings = settings
        end
    )
    assert(started == true)
    assert(registration_error == "queued")
    assert(callback_count == 0)
    assert(shared["PalModOptions.V1.PendingRegistry"] == "StartupSpec")

    for _, expected_delay in ipairs({ 100, 250, 500, 1000, 2000 }) do
        run_next(scheduler, expected_delay)
        if expected_delay ~= 2000 then
            assert(callback_count == 0)
        end
    end
    assert(callback_count == 1)
    assert(callback_settings.hotkey == "X")
    assert(callback_settings.enabled == true)
    assert(client.session == "immediate")
    assert(#scheduler.tasks == 0)
    assert(shared["PalModOptions.V1.Registry.immediate"] == "StartupSpec")
    assert(shared["PalModOptions.V1.PendingRegistry"] == "StartupSpec")
    assert(
        type(shared["PalModOptions.V1.PendingManifest.StartupSpec"])
            == "string"
    )
end

do
    local shared = {}
    local scheduler = { tasks = {} }
    local client = load_client(shared, scheduler)
    local callback_count = 0
    local callback_settings = nil
    local started, registration_error = client.register_when_ready(
        schema(),
        function(settings, callback_error)
            callback_count = callback_count + 1
            assert(callback_error == nil)
            callback_settings = settings
        end
    )
    assert(started == true)
    assert(registration_error == "queued")
    assert(callback_count == 0)
    assert(#scheduler.tasks == 1 and scheduler.tasks[1].delay_ms == 100)
    assert(shared["PalModOptions.V1.PendingRegistry"] == "StartupSpec")
    assert(
        type(shared["PalModOptions.V1.PendingManifest.StartupSpec"])
            == "string"
    )

    shared["PalModOptions.V1.ApiVersion"] = 1
    shared["PalModOptions.V1.Session"] = "late"
    shared["PalModOptions.V1.ConfigDirectory"] = "."
    shared["PalModOptions.V1.Registry.late"] = ""
    local first_retry = run_next(scheduler, 100)

    assert(callback_count == 1)
    assert(callback_settings.hotkey == "X")
    assert(callback_settings.enabled == true)
    assert(client.session == "late")
    assert(#scheduler.tasks == 0)
    assert(shared["PalModOptions.V1.Registry.late"] == "StartupSpec")
    first_retry()
    assert(callback_count == 1)
end

do
    local shared = {}
    local scheduler = { tasks = {} }
    local client = load_client(shared, scheduler)
    local callback_count = 0
    local callback_settings = "not-called"
    local callback_error = nil
    local started, registration_error = client.register_when_ready(
        schema(),
        function(settings, error_value)
            callback_count = callback_count + 1
            callback_settings = settings
            callback_error = error_value
        end
    )
    assert(started == true)
    assert(registration_error == "queued")

    local expected_delays = { 100, 250, 500, 1000, 2000 }
    local last_retry = nil
    for _, expected_delay in ipairs(expected_delays) do
        last_retry = run_next(scheduler, expected_delay)
    end

    assert(#scheduler.tasks == 0)
    assert(callback_count == 1)
    assert(callback_settings == nil)
    assert(callback_error == "framework unavailable after startup retry window")
    last_retry()
    assert(callback_count == 1)
end

do
    local shared = {}
    local scheduler = { tasks = {} }
    local client = load_client(shared, scheduler)
    ExecuteInGameThreadWithDelay = nil
    local callback_count = 0
    local callback_error = nil
    local started, registration_error = client.register_when_ready(
        schema(),
        function(settings, error_value)
            callback_count = callback_count + 1
            assert(settings == nil)
            callback_error = error_value
        end
    )
    assert(started == false)
    assert(registration_error == "delayed-action API unavailable")
    assert(callback_count == 1)
    assert(callback_error == registration_error)
end

do
    local scheduler = { tasks = {} }
    local client = load_client({}, scheduler)
    local callback_count = 0
    local callback_error = nil
    local started, registration_error = client.register_when_ready(
        { id = "invalid id", options = {} },
        function(settings, error_value)
            callback_count = callback_count + 1
            assert(settings == nil)
            callback_error = error_value
        end
    )
    assert(started == false)
    assert(registration_error:match("schema%.id"))
    assert(callback_count == 1)
    assert(callback_error == registration_error)
    assert(#scheduler.tasks == 0)
end

do
    local scheduler = { tasks = {} }
    local client = load_client({}, scheduler)
    local callback_count = 0
    local callback_error = nil
    local started, registration_error = client.register_when_ready(
        { id = "ValidId", options = {} },
        function(settings, error_value)
            callback_count = callback_count + 1
            assert(settings == nil)
            callback_error = error_value
        end
    )
    assert(started == false)
    assert(registration_error == "schema.options must contain at least one option")
    assert(callback_count == 1)
    assert(callback_error == registration_error)
    assert(#scheduler.tasks == 0)
end

do
    local shared = {}
    local scheduler = { tasks = {} }
    local client = load_client(shared, scheduler)
    local first_callback_count = 0
    local second_callback_count = 0
    local second_callback_error = nil

    local first_started, first_error = client.register_when_ready(
        schema(),
        function(settings, error_value)
            first_callback_count = first_callback_count + 1
            assert(settings ~= nil)
            assert(error_value == nil)
        end
    )
    assert(first_started == true)
    assert(first_error == "queued")

    local second_started, second_error = client.register_when_ready(
        schema(),
        function(settings, error_value)
            second_callback_count = second_callback_count + 1
            assert(settings == nil)
            second_callback_error = error_value
        end
    )
    assert(second_started == false)
    assert(second_error == "registration is already pending for StartupSpec")
    assert(second_callback_count == 1)
    assert(second_callback_error == second_error)

    shared["PalModOptions.V1.ApiVersion"] = 1
    shared["PalModOptions.V1.Session"] = "duplicate-late"
    shared["PalModOptions.V1.ConfigDirectory"] = "."
    shared["PalModOptions.V1.Registry.duplicate-late"] = ""
    run_next(scheduler, 100)
    assert(first_callback_count == 1)
    assert(second_callback_count == 1)
end

do
    local shared = ready_shared("race-old")
    local scheduler = { tasks = {} }
    local client = load_client(shared, scheduler)
    local callback_count = 0
    local callback_settings = nil

    local started, registration_error = client.register_when_ready(
        schema(),
        function(settings, error_value)
            callback_count = callback_count + 1
            assert(error_value == nil)
            callback_settings = settings
        end
    )
    assert(started == true)
    assert(registration_error == "queued")
    for _, expected_delay in ipairs({ 100, 250, 500, 1000 }) do
        run_next(scheduler, expected_delay)
        assert(callback_count == 0)
    end

    scheduler.on_set = function(key)
        if key == "PalModOptions.V1.Manifest.race-old.StartupSpec" then
            scheduler.on_set = nil
            shared["PalModOptions.V1.Session"] = "race-new"
            shared["PalModOptions.V1.Registry.race-new"] = ""
        end
    end
    run_next(scheduler, 2000)
    assert(callback_count == 0)
    assert(shared["PalModOptions.V1.Session"] == "race-new")

    run_next(scheduler, 100)
    assert(callback_count == 1)
    assert(callback_settings.hotkey == "X")
    assert(callback_settings.enabled == true)
    assert(client.session == "race-new")
    assert(shared["PalModOptions.V1.Registry.race-new"] == "StartupSpec")
    assert(#scheduler.tasks == 0)
end

do
    local shared = ready_shared("read-race-old")
    local scheduler = { tasks = {} }
    local client = load_client(shared, scheduler)
    local callback_count = 0
    local callback_settings = nil

    local started, registration_error = client.register_when_ready(
        schema(),
        function(settings, error_value)
            callback_count = callback_count + 1
            assert(error_value == nil)
            callback_settings = settings
        end
    )
    assert(started == true)
    assert(registration_error == "queued")
    for _, expected_delay in ipairs({ 100, 250, 500, 1000 }) do
        run_next(scheduler, expected_delay)
        assert(callback_count == 0)
    end

    local session_reads = 0
    scheduler.on_get = function(key)
        if key == "PalModOptions.V1.Session" then
            session_reads = session_reads + 1
            if session_reads == 2 then
                scheduler.on_get = nil
                shared["PalModOptions.V1.Session"] = "read-race-new"
                shared["PalModOptions.V1.Registry.read-race-new"] = ""
            end
        end
    end
    run_next(scheduler, 2000)
    assert(callback_count == 0)
    assert(shared["PalModOptions.V1.Session"] == "read-race-new")

    run_next(scheduler, 100)
    assert(callback_count == 1)
    assert(callback_settings.hotkey == "X")
    assert(callback_settings.enabled == true)
    assert(client.session == "read-race-new")
    assert(
        shared["PalModOptions.V1.Registry.read-race-new"]
            == "StartupSpec"
    )
    assert(#scheduler.tasks == 0)
end

do
    local shared = ready_shared("retained-old-session")
    local scheduler = { tasks = {} }
    local client = load_client(shared, scheduler)
    local callback_count = 0
    local callback_settings = nil

    local started, registration_error = client.register_when_ready(
        schema(),
        function(settings, error_value)
            callback_count = callback_count + 1
            assert(error_value == nil)
            callback_settings = settings
        end
    )
    assert(started == true)
    assert(registration_error == "queued")
    assert(callback_count == 0)
    assert(shared["PalModOptions.V1.PendingRegistry"] == "StartupSpec")
    assert(shared["PalModOptions.V1.Registry.retained-old-session"] == "")

    shared["PalModOptions.V1.Session"] = ""
    shared["PalModOptions.V1.ApiVersion"] = 1
    shared["PalModOptions.V1.ConfigDirectory"] = "."
    shared["PalModOptions.V1.Registry.current-session"] = ""
    shared["PalModOptions.V1.Session"] = "current-session"

    local first_retry = run_next(scheduler, 100)
    assert(callback_count == 1)
    assert(callback_settings.hotkey == "X")
    assert(callback_settings.enabled == true)
    assert(client.session == "current-session")
    assert(shared["PalModOptions.V1.Registry.current-session"] == "StartupSpec")
    assert(shared["PalModOptions.V1.Registry.retained-old-session"] == "")
    assert(shared["PalModOptions.V1.PendingRegistry"] == "StartupSpec")
    assert(
        type(shared["PalModOptions.V1.PendingManifest.StartupSpec"])
            == "string"
    )
    assert(#scheduler.tasks == 0)

    first_retry()
    assert(callback_count == 1)
end

print("Mod Options Framework SDK startup specification passed")
return true
