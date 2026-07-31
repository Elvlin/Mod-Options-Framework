package.path = "../sdk/?.lua;../source/Scripts/?.lua;" .. package.path

local json = require("pmo_json")
local shared = {
    ["PalModOptions.V1.ApiVersion"] = 1,
    ["PalModOptions.V1.Session"] = "spec-session",
    ["PalModOptions.V1.ConfigDirectory"] = ".",
    ["PalModOptions.V1.Registry.spec-session"] = "",
    ["PalModOptions.V1.CaptureActive"] = false,
}

ModRef = {
    GetSharedVariable = function(_, key)
        return shared[key]
    end,
    SetSharedVariable = function(_, key, value)
        shared[key] = value
    end,
}

local saved_lines = {
    "# Mod Options Framework API 1",
    "# SdkSpec schema 1",
    "enabled=false",
    "count=25",
    "ceiling=100",
    "multiplier=1.25",
    'mode="safe"',
    'label="Loaded before menu open"',
    'hotkey="F2"',
    'invalid_hotkey="NOT_A_KEY"',
    "invalid_step=1.23",
}
io.open = function(path, mode)
    assert(mode == "r")
    if path:match("InitialSpec%.ini$") then
        return nil
    end
    assert(path:match("SdkSpec%.ini$"))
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

local options = require("PalModOptionsClient")
local settings, registration_error = options.register({
    id = "SdkSpec",
    title = "SDK Specification",
    version = 1,
    apply_mode = "event",
    appearance = {
        text_color = "#e8edf2",
        button_text_color = "#ffffff",
        input_text_color = "#111111",
        input_background_color = "#f5f5f5",
    },
    initial_values = {
        count = 50,
    },
    constraints = {
        {
            type = "lte",
            left = "count",
            right = "ceiling",
            message = "Count cannot exceed ceiling",
        },
    },
    options = {
        { key = "enabled", type = "boolean", default = true },
        {
            key = "ceiling",
            type = "integer",
            default = 100,
            minimum = 0,
            maximum = 100,
            step = 5,
        },
        {
            key = "count",
            type = "integer",
            default = 10,
            minimum = 0,
            maximum = 100,
            step = 5,
        },
        {
            key = "multiplier",
            type = "number",
            default = 1,
            minimum = 0,
            maximum = 2,
            step = 0.25,
        },
        {
            key = "mode",
            type = "enum",
            default = "balanced",
            choices = {
                { value = "safe" },
                { value = "balanced" },
            },
        },
        {
            key = "label",
            type = "text",
            default = "Default",
            max_length = 32,
            appearance = {
                text_color = "#d0e8ff",
                input_text_color = "#101010",
                input_background_color = "#ffffff",
            },
        },
        { key = "hotkey", type = "keybind", default = "F1" },
        { key = "invalid_hotkey", type = "keybind", default = "F3" },
        {
            key = "invalid_step",
            type = "number",
            default = 1,
            minimum = 0,
            maximum = 2,
            step = 0.25,
        },
    },
})

assert(settings ~= nil, tostring(registration_error))
assert(settings.enabled == false)
assert(settings.count == 25)
assert(settings.ceiling == 100)
assert(settings.multiplier == 1.25)
assert(settings.mode == "safe")
assert(settings.label == "Loaded before menu open")
assert(settings.hotkey == "F2")
assert(settings.invalid_hotkey == "F3")
assert(settings.invalid_step == 1)
assert(shared["PalModOptions.V1.Registry.spec-session"] == "SdkSpec")
assert(type(shared["PalModOptions.V1.Manifest.spec-session.SdkSpec"]) == "string")
local published_schema = json.decode(
    shared["PalModOptions.V1.Manifest.spec-session.SdkSpec"]
)
assert(published_schema.appearance.text_color == "#E8EDF2")
assert(published_schema.appearance.button_text_color == "#FFFFFF")
assert(published_schema.options[6].appearance.text_color == "#D0E8FF")
assert(published_schema.options[6].appearance.input_background_color == "#FFFFFF")
assert(options.generation() == 0)
assert(options.capture_active() == false)
shared["PalModOptions.V1.CaptureActive"] = true
assert(options.capture_active() == true)
shared["PalModOptions.V1.CaptureActive"] = false

local invalid_colors, invalid_colors_error = options.register({
    id = "InvalidColors",
    title = "Invalid Colors",
    version = 1,
    apply_mode = "event",
    appearance = {
        input_text_color = "#FFFFFF",
        input_background_color = "#FFFFFF",
    },
    options = {
        { key = "enabled", type = "boolean", default = true },
    },
})
assert(invalid_colors == nil)
assert(invalid_colors_error:match("4%.5:1 contrast"))
assert(shared["PalModOptions.V1.Manifest.spec-session.InvalidColors"] == nil)

local incomplete_colors, incomplete_colors_error = options.register({
    id = "IncompleteColors",
    title = "Incomplete Colors",
    version = 1,
    apply_mode = "event",
    appearance = {
        input_text_color = "#111111",
    },
    options = {
        { key = "enabled", type = "boolean", default = true },
    },
})
assert(incomplete_colors == nil)
assert(incomplete_colors_error:match("must provide input_text_color"))
assert(shared["PalModOptions.V1.Manifest.spec-session.IncompleteColors"] == nil)

local malformed_color, malformed_color_error = options.register({
    id = "MalformedColor",
    title = "Malformed Color",
    version = 1,
    apply_mode = "event",
    appearance = {
        text_color = "#FFF",
    },
    options = {
        { key = "enabled", type = "boolean", default = true },
    },
})
assert(malformed_color == nil)
assert(malformed_color_error:match("must use #RRGGBB"))
assert(shared["PalModOptions.V1.Manifest.spec-session.MalformedColor"] == nil)

local initial_settings, initial_error = options.register({
    id = "InitialSpec",
    title = "Initial Values Specification",
    version = 1,
    apply_mode = "event",
    initial_values = {
        enabled = false,
        amount = 15,
    },
    constraints = {
        {
            type = "lte",
            left = "amount",
            right = "ceiling",
        },
    },
    options = {
        { key = "enabled", type = "boolean", default = true },
        {
            key = "amount",
            type = "integer",
            default = 10,
            minimum = 0,
            maximum = 100,
            step = 5,
        },
        {
            key = "ceiling",
            type = "integer",
            default = 20,
            minimum = 0,
            maximum = 100,
            step = 5,
        },
    },
})
assert(initial_settings ~= nil, tostring(initial_error))
assert(initial_settings.enabled == false)
assert(initial_settings.amount == 15)
assert(initial_settings.ceiling == 20)

shared["PalModOptions.V1.Values.spec-session.InitialSpec"] = json.encode({
    enabled = true,
    amount = 20,
    ceiling = 20,
})
shared["PalModOptions.V1.Generation.spec-session.InitialSpec"] = 1

local callback_values = nil
local generation, changed = options.sync(0, function(values)
    callback_values = values
end)
assert(generation == 1)
assert(changed == true)
assert(callback_values.amount == 20)
assert(options.get("enabled") == true)

local unchanged_generation, unchanged = options.sync(generation)
assert(unchanged_generation == 1)
assert(unchanged == false)

shared["PalModOptions.V1.Session"] = nil
shared["PalModOptions.V1.ApiVersion"] = nil
local pending_settings, pending_error = options.register({
    id = "PendingBeforeFramework",
    title = "Pending Before Framework",
    version = 1,
    apply_mode = "event",
    options = {
        { key = "enabled", type = "boolean", default = true },
    },
})
assert(pending_settings == nil)
assert(pending_error == "queued")
assert(shared["PalModOptions.V1.PendingRegistry"] == "PendingBeforeFramework")
assert(type(shared["PalModOptions.V1.PendingManifest.PendingBeforeFramework"]) == "string")

print("Mod Options Framework SDK specification passed")
