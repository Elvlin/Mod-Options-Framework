local MOD_NAME = "[PalModOptions]"
local MOD_VERSION = "0.1.16"
local json = require("pmo_json")
local i18n = require("localization")
local restart = require("pmo_restart")

local PMO = {
    api_version = 1,
    visible = 0,
    collapsed = 1,
    max_mods = 64,
    max_options = 128,
    mods_per_page = 7,
    options_per_page = 6,
    states = {},
    candidates = {},
    epochs = {},
    mods = {},
    mods_by_id = {},
    construct_hook_installed = false,
    hooks_installed = false,
    capture_bindings_installed = false,
    capture_state = nil,
    registry_errors = {},
    prefix = "PalModOptions.V1.",
    esc_menu_class = "/Game/Pal/Blueprint/UI/UserInterface/ESCMenu/WBP_MenuESC.WBP_MenuESC_C",
    esc_button_asset = "/Game/Pal/Blueprint/UI/UserInterface/ESCMenu/WBP_MenuESC_Button",
    option_settings_asset = "/Game/Pal/Blueprint/UI/UserInterface/MainMenu/Option/WBP_OptionSettings",
    restart_pending = nil,
}
PMO.esc_menu_function = PMO.esc_menu_class .. ":"
PMO.esc_button_class = PMO.esc_button_asset .. ".WBP_MenuESC_Button_C"
PMO.option_settings_class = PMO.option_settings_asset .. ".WBP_OptionSettings_C"
PMO.esc_button_click = PMO.esc_button_class
    .. ":BndEvt__WBP_MenuESC_Button_WBP_PalInvisibleButton_K2Node_ComponentBoundEvent_0_CommonButtonBaseClicked__DelegateSignature"

local keybind_entries = {}
local keybind_by_name = {}

local function add_keybind(name, label)
    local entry = {
        name = name,
        label = label or name,
    }
    keybind_entries[#keybind_entries + 1] = entry
    keybind_by_name[name] = entry
end

for index = 1, 24 do
    add_keybind("F" .. tostring(index))
end
for code = string.byte("A"), string.byte("Z") do
    add_keybind(string.char(code))
end
for _, entry in ipairs({
    { "ZERO", "0" }, { "ONE", "1" }, { "TWO", "2" }, { "THREE", "3" },
    { "FOUR", "4" }, { "FIVE", "5" }, { "SIX", "6" }, { "SEVEN", "7" },
    { "EIGHT", "8" }, { "NINE", "9" },
    { "NUM_ZERO", "Numpad 0" }, { "NUM_ONE", "Numpad 1" },
    { "NUM_TWO", "Numpad 2" }, { "NUM_THREE", "Numpad 3" },
    { "NUM_FOUR", "Numpad 4" }, { "NUM_FIVE", "Numpad 5" },
    { "NUM_SIX", "Numpad 6" }, { "NUM_SEVEN", "Numpad 7" },
    { "NUM_EIGHT", "Numpad 8" }, { "NUM_NINE", "Numpad 9" },
    { "BACKSPACE", "Backspace" }, { "TAB", "Tab" }, { "RETURN", "Enter" },
    { "PAUSE", "Pause" }, { "CAPS_LOCK", "Caps Lock" }, { "SPACE", "Space" },
    { "PAGE_UP", "Page Up" }, { "PAGE_DOWN", "Page Down" },
    { "END", "End" }, { "HOME", "Home" },
    { "LEFT_ARROW", "Left Arrow" }, { "UP_ARROW", "Up Arrow" },
    { "RIGHT_ARROW", "Right Arrow" }, { "DOWN_ARROW", "Down Arrow" },
    { "PRINT_SCREEN", "Print Screen" }, { "INS", "Insert" }, { "DEL", "Delete" },
    { "MULTIPLY", "Numpad *" }, { "ADD", "Numpad +" },
    { "SUBTRACT", "Numpad -" }, { "DECIMAL", "Numpad ." },
    { "DIVIDE", "Numpad /" }, { "NUM_LOCK", "Num Lock" },
    { "SCROLL_LOCK", "Scroll Lock" },
}) do
    add_keybind(entry[1], entry[2])
end

local function valid_keybind_name(value)
    return type(value) == "string"
        and keybind_by_name[value] ~= nil
        and type(Key) == "table"
        and type(Key[value]) == "number"
end

local function keybind_label(value)
    local entry = keybind_by_name[value]
    return entry ~= nil and entry.label or tostring(value or "")
end

local function log(message)
    print(string.format("%s %s\n", MOD_NAME, tostring(message)))
end

local function valid(object)
    if object == nil then
        return false
    end
    local ok, result = pcall(function()
        return object:IsValid()
    end)
    return ok and result
end

local function callback_value(parameter)
    if parameter == nil or type(parameter) ~= "userdata" then
        return parameter
    end
    local type_ok, unreal_type = pcall(function()
        return parameter:type()
    end)
    if not type_ok
        or (unreal_type ~= "RemoteUnrealParam" and unreal_type ~= "LocalUnrealParam") then
        return parameter
    end
    local get_ok, value = pcall(function()
        return parameter:get()
    end)
    return get_ok and value or nil
end

local function raw_address(object)
    if object == nil or type(object) ~= "userdata" then
        return nil
    end
    local ok, address = pcall(function()
        return object:GetAddress()
    end)
    return ok and address ~= nil and address ~= 0 and address or nil
end

local function object_address(object)
    return valid(object) and raw_address(object) or nil
end

local function shared_get(key)
    if ModRef == nil then
        return nil
    end
    local ok, value = pcall(function()
        return ModRef:GetSharedVariable(key)
    end)
    return ok and value or nil
end

local function shared_set(key, value)
    if ModRef == nil then
        return false
    end
    return pcall(function()
        ModRef:SetSharedVariable(key, value)
    end)
end

local function script_directory()
    local source = debug.getinfo(1, "S").source or ""
    source = source:sub(1, 1) == "@" and source:sub(2) or source
    return source:match("^(.*)[/\\][^/\\]+$") or "."
end

PMO.script_directory = script_directory()
PMO.config_directory = PMO.script_directory .. "\\config"
PMO.binaries_directory = restart.binaries_directory(PMO.script_directory)
PMO.launcher = restart.detect_launcher(PMO.binaries_directory, function(path)
    local file = io.open(path, "r")
    if file == nil then
        return false
    end
    file:close()
    return true
end)
PMO.relaunch_command = restart.relaunch_command(
    PMO.launcher,
    restart.process_name,
    restart.steam_app_id
)
log("Restart button relaunch: " .. (PMO.launcher or "unsupported (save & quit only)")
    .. " from " .. tostring(PMO.binaries_directory))
PMO.session = string.format(
    "%d_%s",
    os.time(),
    tostring({}):gsub("[^%w]", "")
)
shared_set(PMO.prefix .. "Session", "")
shared_set(PMO.prefix .. "FrameworkVersion", MOD_VERSION)
shared_set(PMO.prefix .. "ApiVersion", PMO.api_version)
shared_set(PMO.prefix .. "ConfigDirectory", PMO.config_directory)
shared_set(PMO.prefix .. "Registry." .. PMO.session, "")
shared_set(PMO.prefix .. "CaptureActive", false)
shared_set(PMO.prefix .. "Session", PMO.session)

local function deep_copy(value, seen)
    if type(value) ~= "table" then
        return value
    end
    seen = seen or {}
    if seen[value] ~= nil then
        return seen[value]
    end
    local copy = {}
    seen[value] = copy
    for key, child in pairs(value) do
        copy[deep_copy(key, seen)] = deep_copy(child, seen)
    end
    return copy
end

local function localized(value, fallback)
    local selected = i18n.localized(value)
    if selected ~= "" then
        return selected
    end
    return tostring(fallback or "")
end

local function schema_label(schema)
    return localized(schema.titles, schema.title or schema.id)
end

local function option_label(option)
    return localized(option.labels, option.label or option.key)
end

local function option_description(option)
    return localized(option.descriptions, option.description or "")
end

local function choice_label(choice)
    return localized(choice.labels, choice.label or choice.value)
end

local function constraint_label(constraint)
    return localized(
        constraint.messages,
        constraint.message or "Related option values are not valid."
    )
end

local function safe_identifier(value)
    return type(value) == "string"
        and #value >= 1
        and #value <= 64
        and value:match("^[A-Za-z0-9_.-]+$") ~= nil
end

local appearance_fields = {
    text_color = true,
    button_text_color = true,
    input_text_color = true,
    input_background_color = true,
}

local function normalize_hex_color(value)
    if type(value) ~= "string" or not value:match("^#%x%x%x%x%x%x$") then
        return nil
    end
    return value:upper()
end

local function color_luminance(value)
    local luminance = 0
    local weights = { 0.2126, 0.7152, 0.0722 }
    for index = 1, 3 do
        local channel = tonumber(value:sub(index * 2, index * 2 + 1), 16) / 255
        channel = channel <= 0.04045 and channel / 12.92
            or ((channel + 0.055) / 1.055) ^ 2.4
        luminance = luminance + channel * weights[index]
    end
    return luminance
end

local function color_contrast(left, right)
    local left_luminance = color_luminance(left)
    local right_luminance = color_luminance(right)
    local lighter = math.max(left_luminance, right_luminance)
    local darker = math.min(left_luminance, right_luminance)
    return (lighter + 0.05) / (darker + 0.05)
end

local function normalize_appearance(raw, context)
    if raw == nil then
        return nil
    end
    if type(raw) ~= "table" then
        return nil, context .. " appearance must be an object"
    end
    for key, _ in pairs(raw) do
        if not appearance_fields[key] then
            return nil, context .. " appearance field " .. tostring(key)
                .. " is unsupported"
        end
    end
    local appearance = {}
    for key, _ in pairs(appearance_fields) do
        if raw[key] ~= nil then
            local color = normalize_hex_color(raw[key])
            if color == nil then
                return nil, context .. " appearance " .. key
                    .. " must use #RRGGBB"
            end
            appearance[key] = color
        end
    end
    local has_input_text = appearance.input_text_color ~= nil
    local has_input_background = appearance.input_background_color ~= nil
    if has_input_text ~= has_input_background then
        return nil, context .. " appearance must provide input_text_color and "
            .. "input_background_color together"
    end
    if has_input_text and color_contrast(
            appearance.input_text_color,
            appearance.input_background_color
        ) < 4.5 then
        return nil, context .. " input colors must have at least 4.5:1 contrast"
    end
    return next(appearance) ~= nil and appearance or nil
end

local function normalize_number(option, value)
    local number = tonumber(value)
    if number == nil or number ~= number or number == math.huge or number == -math.huge then
        return nil
    end
    if option.type == "integer" then
        if math.abs(number - math.floor(number + 0.5)) > 0.0000001 then
            return nil
        end
        number = math.floor(number + 0.5)
    end
    if option.minimum ~= nil and number < option.minimum - 0.0000001 then
        return nil
    end
    if option.maximum ~= nil and number > option.maximum + 0.0000001 then
        return nil
    end
    if option.step ~= nil and option.step > 0 then
        local origin = option.minimum or 0
        local ticks = (number - origin) / option.step
        if math.abs(ticks - math.floor(ticks + 0.5)) > 0.000001 then
            return nil
        end
        number = origin + math.floor(ticks + 0.5) * option.step
        if option.type == "integer" then
            number = math.floor(number + 0.5)
        end
    end
    return number
end

local function normalize_value(option, value)
    if option.type == "boolean" then
        if type(value) == "boolean" then
            return value
        end
        return nil
    elseif option.type == "integer" or option.type == "number" then
        return normalize_number(option, value)
    elseif option.type == "text" then
        if type(value) ~= "string" or #value > option.max_length then
            return nil
        end
        return value
    elseif option.type == "enum" then
        if type(value) ~= "string" then
            return nil
        end
        for _, choice in ipairs(option.choices) do
            if choice.value == value then
                return value
            end
        end
    elseif option.type == "keybind" then
        return valid_keybind_name(value) and value or nil
    elseif option.type == "section" then
        return true
    end
    return nil
end

local function normalize_option(raw, used_keys, index)
    if type(raw) ~= "table" then
        return nil, "option " .. index .. " is not an object"
    end
    local option_type = raw.type
    if option_type ~= "boolean" and option_type ~= "integer"
        and option_type ~= "number" and option_type ~= "enum"
        and option_type ~= "text" and option_type ~= "keybind"
        and option_type ~= "section" then
        return nil, "option " .. index .. " has an unsupported type"
    end
    local key = raw.key
    if option_type == "section" and not safe_identifier(key) then
        key = "section_" .. index
    end
    if not safe_identifier(key) or used_keys[key] then
        return nil, "option " .. index .. " has an invalid or duplicate key"
    end
    used_keys[key] = true
    local option = {
        key = key,
        type = option_type,
        label = type(raw.label) == "string" and raw.label or key,
        labels = type(raw.labels) == "table" and raw.labels or nil,
        description = type(raw.description) == "string" and raw.description or "",
        descriptions = type(raw.descriptions) == "table" and raw.descriptions or nil,
        disabled = raw.disabled == true,
    }
    local appearance, appearance_error = normalize_appearance(
        raw.appearance,
        "option " .. key
    )
    if appearance_error ~= nil then
        return nil, appearance_error
    end
    option.appearance = appearance
    if option_type == "integer" or option_type == "number" then
        option.minimum = tonumber(raw.minimum)
        option.maximum = tonumber(raw.maximum)
        option.step = tonumber(raw.step)
        if option.minimum ~= nil and option.maximum ~= nil
            and option.minimum > option.maximum then
            return nil, key .. " minimum exceeds maximum"
        end
        if option.step ~= nil and option.step <= 0 then
            return nil, key .. " step must be positive"
        end
    elseif option_type == "text" then
        option.max_length = math.max(1, math.min(256, math.floor(tonumber(raw.max_length) or 128)))
        option.hint = type(raw.hint) == "string" and raw.hint or ""
    elseif option_type == "enum" then
        if type(raw.choices) ~= "table" or #raw.choices < 1 or #raw.choices > 64 then
            return nil, key .. " must define 1-64 choices"
        end
        option.choices = {}
        local used_values = {}
        for choice_index, raw_choice in ipairs(raw.choices) do
            local choice = type(raw_choice) == "table" and raw_choice or {
                value = tostring(raw_choice),
                label = tostring(raw_choice),
            }
            if type(choice.value) ~= "string" or choice.value == ""
                or #choice.value > 128 or used_values[choice.value] then
                return nil, key .. " has an invalid choice at " .. choice_index
            end
            used_values[choice.value] = true
            table.insert(option.choices, {
                value = choice.value,
                label = type(choice.label) == "string" and choice.label or choice.value,
                labels = type(choice.labels) == "table" and choice.labels or nil,
            })
        end
    end
    if option_type ~= "section" then
        option.default = normalize_value(option, raw.default)
        if option.default == nil then
            return nil, key .. " has an invalid default"
        end
    end
    return option
end

local function normalize_schema(raw, registry_id)
    if type(raw) ~= "table" or tonumber(raw.api) ~= PMO.api_version then
        return nil, "API version must be " .. PMO.api_version
    end
    if not safe_identifier(raw.id) or raw.id ~= registry_id then
        return nil, "schema ID does not match the registry"
    end
    if type(raw.options) ~= "table" or #raw.options < 1
        or #raw.options > PMO.max_options then
        return nil, "options must contain 1-" .. PMO.max_options .. " entries"
    end
    local apply_mode = raw.apply_mode or "event"
    if apply_mode ~= "event" and apply_mode ~= "restart_mod"
        and apply_mode ~= "game_restart" then
        return nil, "apply_mode must be event, restart_mod, or game_restart"
    end
    if raw.offer_restart ~= nil and type(raw.offer_restart) ~= "boolean" then
        return nil, "offer_restart must be a boolean"
    end
    if raw.offer_restart == true and apply_mode == "event" then
        return nil, "offer_restart requires apply_mode restart_mod or game_restart"
    end
    local appearance, appearance_error = normalize_appearance(
        raw.appearance,
        "schema " .. registry_id
    )
    if appearance_error ~= nil then
        return nil, appearance_error
    end
    local schema = {
        api = PMO.api_version,
        id = raw.id,
        title = type(raw.title) == "string" and raw.title or raw.id,
        titles = type(raw.titles) == "table" and raw.titles or nil,
        description = type(raw.description) == "string" and raw.description or "",
        descriptions = type(raw.descriptions) == "table" and raw.descriptions or nil,
        version = math.max(1, math.floor(tonumber(raw.version) or 1)),
        apply_mode = apply_mode,
        mod_folder = safe_identifier(raw.mod_folder) and raw.mod_folder or raw.id,
        offer_restart = raw.offer_restart == true,
        appearance = appearance,
        options = {},
        constraints = {},
        initial_values = {},
    }
    local used_keys = {}
    local option_by_key = {}
    for index, raw_option in ipairs(raw.options) do
        local option, option_error = normalize_option(raw_option, used_keys, index)
        if option == nil then
            return nil, option_error
        end
        table.insert(schema.options, option)
        option_by_key[option.key] = option
    end
    if type(raw.initial_values) == "table" then
        for key, value in pairs(raw.initial_values) do
            local option = option_by_key[key]
            local normalized = nil
            if option ~= nil and option.type ~= "section" then
                normalized = normalize_value(option, value)
            end
            if normalized == nil then
                return nil, "initial_values." .. tostring(key) .. " is invalid"
            end
            schema.initial_values[key] = normalized
        end
    end
    if raw.constraints ~= nil then
        if type(raw.constraints) ~= "table" or #raw.constraints > 32 then
            return nil, "constraints must contain 0-32 entries"
        end
        local ordered = { lt = true, lte = true, gt = true, gte = true }
        local supported = { lt = true, lte = true, gt = true, gte = true, neq = true }
        for index, raw_constraint in ipairs(raw.constraints) do
            local operator = type(raw_constraint) == "table"
                and raw_constraint.type or nil
            local left = type(raw_constraint) == "table"
                and raw_constraint.left or nil
            local right = type(raw_constraint) == "table"
                and raw_constraint.right or nil
            if not supported[operator] or option_by_key[left] == nil
                or option_by_key[right] == nil
                or option_by_key[left].type == "section"
                or option_by_key[right].type == "section" then
                return nil, "constraint " .. index .. " is invalid"
            end
            if ordered[operator]
                and (not tonumber(option_by_key[left].default)
                    or not tonumber(option_by_key[right].default)) then
                return nil, "constraint " .. index .. " requires numeric options"
            end
            table.insert(schema.constraints, {
                type = operator,
                left = left,
                right = right,
                message = type(raw_constraint.message) == "string"
                    and raw_constraint.message or "Related option values are not valid.",
                messages = type(raw_constraint.messages) == "table"
                    and raw_constraint.messages or nil,
            })
        end
    end
    return schema
end

local function default_values(schema)
    local values = {}
    for _, option in ipairs(schema.options) do
        if option.type ~= "section" then
            values[option.key] = deep_copy(option.default)
        end
    end
    return values
end

local function initial_values(schema)
    local values = default_values(schema)
    for key, value in pairs(schema.initial_values or {}) do
        values[key] = deep_copy(value)
    end
    return values
end

local function validate_constraints(schema, values)
    for _, constraint in ipairs(schema.constraints or {}) do
        local left = values[constraint.left]
        local right = values[constraint.right]
        local valid = constraint.type == "lt" and left < right
            or constraint.type == "lte" and left <= right
            or constraint.type == "gt" and left > right
            or constraint.type == "gte" and left >= right
            or constraint.type == "neq" and left ~= right
        if not valid then
            return false, constraint_label(constraint)
        end
    end
    return true
end

local function config_path(schema)
    return PMO.config_directory .. "\\" .. schema.id .. ".ini"
end

local function load_values(schema)
    local file = io.open(config_path(schema), "r")
    if file == nil then
        return initial_values(schema)
    end
    local values = default_values(schema)
    local option_by_key = {}
    for _, option in ipairs(schema.options) do
        option_by_key[option.key] = option
    end
    for line in file:lines() do
        local key, encoded = line:match("^([A-Za-z0-9_.-]+)=(.*)$")
        local option = key ~= nil and option_by_key[key] or nil
        if option ~= nil and option.type ~= "section" then
            local ok, decoded = pcall(json.decode, encoded)
            local normalized = nil
            if ok then
                normalized = normalize_value(option, decoded)
            end
            if normalized ~= nil then
                values[key] = normalized
            end
        end
    end
    file:close()
    if not validate_constraints(schema, values) then
        return default_values(schema)
    end
    return values
end

local function save_values(schema, values)
    local path = config_path(schema)
    local temporary = path .. ".tmp"
    local backup = path .. ".bak"
    local file, open_error = io.open(temporary, "w")
    if file == nil then
        return false, tostring(open_error or i18n.text("settings_unavailable"))
    end
    file:write("# Mod Options Framework API 1\n")
    file:write("# ", schema.id, " schema ", schema.version, "\n")
    for _, option in ipairs(schema.options) do
        if option.type ~= "section" then
            file:write(option.key, "=", json.encode(values[option.key]), "\n")
        end
    end
    file:flush()
    file:close()
    os.remove(backup)
    local existing = io.open(path, "r")
    if existing ~= nil then
        existing:close()
        if not os.rename(path, backup) then
            os.remove(temporary)
            return false, "could not preserve the previous settings file"
        end
    end
    if not os.rename(temporary, path) then
        os.rename(backup, path)
        os.remove(temporary)
        return false, "could not replace the settings file"
    end
    os.remove(backup)
    return true
end

local function publish_values(schema, values, increment)
    local encoded_ok, encoded = pcall(json.encode, values)
    if not encoded_ok then
        return false, encoded
    end
    if not shared_set(
        PMO.prefix .. "Values." .. PMO.session .. "." .. schema.id,
        encoded
    ) then
        return false, "could not publish shared settings"
    end
    local generation_key = PMO.prefix
        .. "Generation." .. PMO.session .. "." .. schema.id
    local generation = math.max(0, math.floor(tonumber(shared_get(generation_key)) or 0))
    if increment then
        generation = generation + 1
    end
    shared_set(generation_key, generation)
    return true, generation
end

local function discover_mods()
    PMO.registry_errors = {}
    local registry = shared_get(PMO.prefix .. "Registry." .. PMO.session)
    registry = type(registry) == "string" and registry or ""
    local pending_registry = shared_get(PMO.prefix .. "PendingRegistry")
    pending_registry = type(pending_registry) == "string" and pending_registry or ""
    for id in pending_registry:gmatch("[^\r\n]+") do
        if safe_identifier(id) then
            local pending_key = PMO.prefix .. "PendingManifest." .. id
            local pending_source = shared_get(pending_key)
            if type(pending_source) == "string" and pending_source ~= "" then
                local already_registered = false
                for registered in registry:gmatch("[^\r\n]+") do
                    if registered == id then
                        already_registered = true
                        break
                    end
                end
                if not already_registered then
                    registry = registry .. (registry == "" and "" or "\n") .. id
                end
                shared_set(PMO.prefix .. "Manifest." .. PMO.session .. "." .. id, pending_source)
            end
            shared_set(pending_key, "")
        end
    end
    shared_set(PMO.prefix .. "PendingRegistry", "")
    shared_set(PMO.prefix .. "Registry." .. PMO.session, registry)
    local seen = {}
    local discovered = {}
    for id in registry:gmatch("[^\r\n]+") do
        if #discovered >= PMO.max_mods then
            table.insert(PMO.registry_errors, "registration limit reached")
            break
        end
        if not seen[id] and safe_identifier(id) then
            seen[id] = true
            local source = shared_get(PMO.prefix .. "Manifest." .. PMO.session .. "." .. id)
            local decoded_ok, raw = pcall(json.decode, type(source) == "string" and source or "")
            local schema = nil
            local schema_error = nil
            if decoded_ok then
                schema, schema_error = normalize_schema(raw, id)
            else
                schema_error = tostring(raw)
            end
            if schema ~= nil then
                local existing = PMO.mods_by_id[id]
                local values = existing ~= nil and existing.values or load_values(schema)
                local normalized_values = default_values(schema)
                for _, option in ipairs(schema.options) do
                    if option.type ~= "section" then
                        local normalized = normalize_value(option, values[option.key])
                        if normalized ~= nil then
                            normalized_values[option.key] = normalized
                        end
                    end
                end
                if not validate_constraints(schema, normalized_values) then
                    normalized_values = default_values(schema)
                end
                schema.values = normalized_values
                PMO.mods_by_id[id] = schema
                publish_values(schema, normalized_values, false)
                table.insert(discovered, schema)
            else
                table.insert(PMO.registry_errors, id .. ": " .. tostring(schema_error))
            end
        end
    end
    table.sort(discovered, function(left, right)
        return schema_label(left):lower() < schema_label(right):lower()
    end)
    PMO.mods = discovered
    return discovered
end

local function find_widget(widget, name)
    if not valid(widget) then
        return nil
    end
    local visited = {}
    local function visit(node)
        if not valid(node) then
            return nil
        end
        local address = object_address(node)
        if address ~= nil and visited[address] then
            return nil
        end
        if address ~= nil then
            visited[address] = true
        end
        local node_name = nil
        pcall(function()
            node_name = node:GetFName():ToString()
        end)
        if node_name == name then
            return node
        end
        local count = nil
        pcall(function()
            count = node:GetChildrenCount()
        end)
        if count ~= nil then
            for index = 0, count - 1 do
                local child = nil
                pcall(function()
                    child = node:GetChildAt(index)
                end)
                local result = visit(child)
                if result ~= nil then
                    return result
                end
            end
        end
        local nested = nil
        pcall(function()
            nested = node.WidgetTree.RootWidget
        end)
        return valid(nested) and visit(nested) or nil
    end
    local root = nil
    pcall(function()
        root = widget.WidgetTree.RootWidget
    end)
    return valid(root) and visit(root) or visit(widget)
end

local function construct_widget(class_path, outer)
    local class = StaticFindObject(class_path)
    if not valid(class) or not valid(outer) then
        return nil
    end
    local ok, widget = pcall(function()
        return StaticConstructObject(class, outer, 0, 0, 0, nil, false, false, nil)
    end)
    return ok and valid(widget) and widget or nil
end

local function create_user_widget(world_context, class_path, asset_path)
    local library = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    local class = StaticFindObject(class_path)
    if not valid(class) and asset_path ~= nil then
        pcall(function()
            LoadAsset(asset_path)
        end)
        class = StaticFindObject(class_path)
    end
    if not valid(library) or not valid(class) or not valid(world_context) then
        return nil
    end
    local owner = nil
    pcall(function()
        owner = world_context:GetOwningPlayer()
    end)
    local ok, widget = pcall(function()
        return library:Create(world_context, class, owner)
    end)
    return ok and valid(widget) and widget or nil
end

local function is_ultrawide(world_context)
    local layout_library = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")
    if not valid(layout_library) or not valid(world_context) then
        return false
    end
    local width = nil
    local height = nil
    pcall(function()
        local size = layout_library:GetViewportSize(world_context)
        width = tonumber(size.X)
        height = tonumber(size.Y)
    end)
    return width ~= nil and height ~= nil and height > 0
        and (width / height) > ((16.0 / 9.0) + 0.01)
end

local function add_canvas_child(panel, widget, x, y, width, height, z_order)
    if not valid(panel) or not valid(widget) then
        return nil
    end
    local slot = nil
    pcall(function()
        slot = panel:AddChildToCanvas(widget)
    end)
    if not valid(slot) then
        return nil
    end
    pcall(function()
        slot:SetAnchors({
            Minimum = { X = 0.0, Y = 0.0 },
            Maximum = { X = 0.0, Y = 0.0 },
        })
        slot:SetAlignment({ X = 0.0, Y = 0.0 })
        slot:SetPosition({ X = x, Y = y })
        slot:SetSize({ X = width, Y = height })
        slot:SetZOrder(z_order or 0)
    end)
    return slot
end

local function add_canvas_fill(panel, widget, z_order)
    if not valid(panel) or not valid(widget) then
        return nil
    end
    local slot = nil
    pcall(function()
        slot = panel:AddChildToCanvas(widget)
    end)
    if not valid(slot) then
        return nil
    end
    pcall(function()
        slot:SetAnchors({
            Minimum = { X = 0.0, Y = 0.0 },
            Maximum = { X = 1.0, Y = 1.0 },
        })
        slot:SetAlignment({ X = 0.0, Y = 0.0 })
        slot:SetOffsets({ Left = 0.0, Top = 0.0, Right = 0.0, Bottom = 0.0 })
        slot:SetZOrder(z_order or 0)
    end)
    return slot
end

local function add_canvas_like(panel, widget, template_widget, z_order)
    if not valid(panel) or not valid(widget) or not valid(template_widget) then
        return nil
    end
    local slot = nil
    local template_slot = nil
    pcall(function()
        slot = panel:AddChildToCanvas(widget)
    end)
    if not valid(slot) then
        return nil
    end
    pcall(function()
        template_slot = template_widget.Slot
    end)
    if not valid(template_slot) then
        pcall(function()
            widget:RemoveFromParent()
        end)
        return nil
    end
    local copied = false
    pcall(function()
        slot:SetLayout(template_slot:GetLayout())
        slot:SetAutoSize(template_slot:GetAutoSize())
        slot:SetZOrder(z_order or 0)
        copied = true
    end)
    if not copied then
        pcall(function()
            widget:RemoveFromParent()
        end)
        return nil
    end
    return slot
end

local function set_visibility(widget, visibility)
    if valid(widget) then
        pcall(function()
            widget:SetVisibility(visibility)
        end)
        pcall(function()
            widget.Visibility = visibility
        end)
    end
end

local function set_text(widget, text)
    if valid(widget) then
        pcall(function()
            widget:SetText(FText(tostring(text or "")))
        end)
    end
end

local function appearance_color(state, override, key)
    if type(override) == "table" and override[key] ~= nil then
        return override[key]
    end
    return type(state.appearance) == "table" and state.appearance[key] or nil
end

local function srgb_color(value)
    local channels = {}
    for index = 1, 3 do
        local channel = tonumber(value:sub(index * 2, index * 2 + 1), 16) / 255
        channels[index] = channel <= 0.04045 and channel / 12.92
            or ((channel + 0.055) / 1.055) ^ 2.4
    end
    return { R = channels[1], G = channels[2], B = channels[3], A = 1.0 }
end

local function specified_slate_color(current, value)
    current.SpecifiedColor = srgb_color(value)
    current.ColorUseRule = 0
    return current
end

local function apply_text_color(widget, value)
    return pcall(function()
        widget:SetColorAndOpacity(specified_slate_color(widget.ColorAndOpacity, value))
    end)
end

local function create_text(
    state,
    text,
    x,
    y,
    width,
    height,
    size,
    wrap,
    justification,
    appearance
)
    local widget = construct_widget("/Script/UMG.TextBlock", state.widget_tree)
    if not valid(widget) then
        return nil
    end
    pcall(function()
        widget:SetText(FText(tostring(text or "")))
        widget:SetAutoWrapText(wrap == true)
        widget:SetJustification(justification or 0)
    end)
    if valid(state.text_template) then
        pcall(function()
            widget:SetFont(state.text_template.Font)
        end)
        pcall(function()
            widget:SetColorAndOpacity(state.text_template.ColorAndOpacity)
        end)
        pcall(function()
            widget:SetShadowColorAndOpacity(state.text_template.ShadowColorAndOpacity)
        end)
        pcall(function()
            widget:SetShadowOffset(state.text_template.ShadowOffset)
        end)
    end
    local text_color = appearance_color(state, appearance, "text_color")
    if text_color ~= nil and not apply_text_color(widget, text_color) then
        log("Could not apply consumer text color")
    end
    pcall(function()
        local font = widget.Font
        font.Size = size
        widget:SetFont(font)
    end)
    if not valid(add_canvas_child(state.page, widget, x, y, width, height, 1)) then
        return nil
    end
    table.insert(state.dynamic_widgets, widget)
    return widget
end

local function apply_input_appearance(input, text_color, background_color)
    local style_ok = pcall(function()
        local style = input.WidgetStyle
        style.ForegroundColor = specified_slate_color(
            style.ForegroundColor,
            text_color
        )
        style.FocusedForegroundColor = specified_slate_color(
            style.FocusedForegroundColor,
            text_color
        )
        style.ReadOnlyForegroundColor = specified_slate_color(
            style.ReadOnlyForegroundColor,
            text_color
        )
        if background_color ~= nil then
            style.BackgroundColor = specified_slate_color(
                style.BackgroundColor,
                background_color
            )
        end
        local text_style = style.TextStyle
        text_style.ColorAndOpacity = specified_slate_color(
            text_style.ColorAndOpacity,
            text_color
        )
        style.TextStyle = text_style
        input:SetWidgetStyle(style)
    end)
    local foreground_ok = pcall(function()
        input:SetForegroundColor(srgb_color(text_color))
    end)
    return style_ok and foreground_ok
end

local function set_button_text(button, text)
    if valid(button) then
        pcall(function()
            button.Text_Main:SetText(FText(tostring(text or "")))
        end)
    end
end

local function set_widget_enabled(widget, enabled)
    if valid(widget) then
        pcall(function()
            widget:SetIsEnabled(enabled == true)
        end)
    end
end

local function focus_button(button)
    if not valid(button) then
        return
    end
    local target = nil
    pcall(function()
        target = button.WBP_PalInvisibleButton
    end)
    if valid(target) then
        pcall(function()
            target:SetFocus()
        end)
    end
end

local function create_button(
    state,
    text,
    x,
    y,
    width,
    height,
    action,
    appearance
)
    local button = create_user_widget(state.menu, PMO.esc_button_class, PMO.esc_button_asset)
    local address = object_address(button)
    if not valid(button) or address == nil
        or not valid(add_canvas_child(state.page, button, x, y, width, height, 2)) then
        return nil
    end
    set_button_text(button, text)
    local button_text_color = appearance_color(
        state,
        appearance,
        "button_text_color"
    )
    if button_text_color ~= nil then
        local text_widget = nil
        pcall(function()
            text_widget = button.Text_Main
        end)
        if not valid(text_widget)
            or not apply_text_color(text_widget, button_text_color) then
            log("Could not apply consumer button text color")
        end
    end
    state.actions[address] = action
    table.insert(state.dynamic_widgets, button)
    if state.first_focus == nil then
        state.first_focus = button
    end
    return button
end

local function create_input(state, option, value, x, y, width, height)
    local input = construct_widget("/Script/Pal.PalEditableTextBox", state.widget_tree)
        or construct_widget("/Script/UMG.EditableTextBox", state.widget_tree)
    if not valid(input)
        or not valid(add_canvas_child(state.page, input, x, y, width, height, 2)) then
        return nil
    end
    local text = option.type == "integer" and string.format("%d", value)
        or option.type == "number" and string.format("%.10g", value)
        or tostring(value)
    pcall(function()
        input.IsReadOnly = option.disabled
        input.SelectAllTextWhenFocused = true
        input.RevertTextOnEscape = true
        input.ClearKeyboardFocusOnCommit = true
        input.SelectAllTextOnCommit = true
        input.AllowContextMenu = true
        input.MinimumDesiredWidth = width
        input.Justification = 2
        input:SetHintText(FText(option.hint or ""))
        input:SetText(FText(text))
    end)
    local input_text_color = appearance_color(
        state,
        option.appearance,
        "input_text_color"
    )
    local input_background_color = appearance_color(
        state,
        option.appearance,
        "input_background_color"
    )
    if input_text_color ~= nil and input_background_color ~= nil then
        if not apply_input_appearance(
                input,
                input_text_color,
                input_background_color
            ) then
            log("Could not apply consumer input colors for " .. option.key)
        end
    else
        if not apply_input_appearance(input, "#000000", nil) then
            log("Could not apply default black input text for " .. option.key)
        end
    end
    pcall(function()
        local font = input.WidgetStyle.Font
        font.Size = 18
        input:SetFont(font)
    end)
    state.inputs[option.key] = { widget = input, option = option }
    table.insert(state.dynamic_widgets, input)
    return input
end

local function insert_vertical_after(panel, anchor, widget)
    if not valid(panel) or not valid(anchor) or not valid(widget) then
        return nil
    end
    local anchor_index = nil
    local child_count = nil
    pcall(function()
        anchor_index = panel:GetChildIndex(anchor)
        child_count = panel:GetChildrenCount()
    end)
    if anchor_index == nil or anchor_index < 0 or child_count == nil then
        return nil
    end
    local trailing = {}
    for index = child_count - 1, anchor_index + 1, -1 do
        local child = nil
        pcall(function()
            child = panel:GetChildAt(index)
            panel:RemoveChildAt(index)
        end)
        if valid(child) then
            table.insert(trailing, 1, child)
        end
    end
    local slot = nil
    pcall(function()
        slot = panel:AddChildToVerticalBox(widget)
    end)
    for _, child in ipairs(trailing) do
        pcall(function()
            panel:AddChildToVerticalBox(child)
        end)
    end
    return slot
end

local function clear_dynamic(state)
    if PMO.capture_state == state then
        PMO.capture_state = nil
        shared_set(PMO.prefix .. "CaptureActive", false)
    end
    state.capturing_key = nil
    state.capture_status = nil
    for _, widget in ipairs(state.dynamic_widgets or {}) do
        if valid(widget) then
            pcall(function()
                widget:RemoveFromParent()
            end)
        end
    end
    state.dynamic_widgets = {}
    state.actions = {}
    state.inputs = {}
    state.control_buttons = {}
    state.first_focus = nil
    state.status_text = nil
    state.restart_button = nil
end

-- Any staged change invalidates the offer: a restart would load the saved
-- values, not the ones now on screen, so the button goes away until Apply.
local function clear_restart_offer(state)
    state.restart_offer = nil
    local button = state.restart_button
    state.restart_button = nil
    if valid(button) then
        local address = object_address(button)
        if address ~= nil then
            state.actions[address] = nil
        end
        pcall(function()
            button:RemoveFromParent()
        end)
    end
end

local function state_status(state, message)
    set_text(state.status_text, message)
end

local find_option

local function cancel_key_capture(state)
    if state == nil or state.capturing_key == nil then
        return false
    end
    local key = state.capturing_key
    state.capturing_key = nil
    if PMO.capture_state == state then
        PMO.capture_state = nil
    end
    shared_set(PMO.prefix .. "CaptureActive", false)
    set_button_text(state.control_buttons[key], keybind_label(state.pending[key]))
    set_widget_enabled(state.control_buttons[key], true)
    state_status(state, state.capture_status or state.pending_status or "")
    state.capture_status = nil
    return true
end

local function begin_key_capture(state, key)
    cancel_key_capture(state)
    state.capturing_key = key
    state.capture_status = state.pending_status or ""
    PMO.capture_state = state
    shared_set(PMO.prefix .. "CaptureActive", true)
    set_button_text(state.control_buttons[key], i18n.text("press_key"))
    set_widget_enabled(state.control_buttons[key], false)
    state_status(state, i18n.text("press_key"))
end

local function finish_key_capture(state, key_name)
    if state == nil or state.disposed or not state.page_open
        or state.view ~= "options" or state.capturing_key == nil
        or PMO.capture_state ~= state or not valid_keybind_name(key_name) then
        return
    end
    local key = state.capturing_key
    local option = state.selected ~= nil and find_option(state.selected, key) or nil
    if option == nil or option.type ~= "keybind" or option.disabled then
        cancel_key_capture(state)
        return
    end
    state.pending[key] = key_name
    state.capturing_key = nil
    state.capture_status = nil
    PMO.capture_state = nil
    shared_set(PMO.prefix .. "CaptureActive", false)
    state.pending_status = i18n.text("staged")
    clear_restart_offer(state)
    set_button_text(state.control_buttons[key], keybind_label(key_name))
    state_status(state, state.pending_status)
    local button = state.control_buttons[key]
    ExecuteInGameThreadWithDelay(50, function()
        set_widget_enabled(button, true)
    end)
end

find_option = function(schema, key)
    for _, option in ipairs(schema.options) do
        if option.key == key then
            return option
        end
    end
    return nil
end

local function collect_visible_inputs(state)
    if state.selected == nil then
        return true
    end
    for key, record in pairs(state.inputs) do
        local text = nil
        pcall(function()
            text = record.widget:GetText():ToString()
        end)
        local value = normalize_value(record.option, text)
        if value == nil then
            return false, i18n.text("invalid_value", option_label(record.option))
        end
        state.pending[key] = value
    end
    return true
end

local function all_option_rows(schema)
    return schema.options
end

local render_mod_list
local render_option_page

local function render_header(state, title, help)
    create_text(state, title, 180, 120, 1060, 34, 20, false, 0)
    create_text(state, help, 180, 158, 1060, 42, 13, true, 0)
end

render_mod_list = function(state)
    clear_dynamic(state)
    state.appearance = nil
    state.view = "list"
    state.selected = nil
    state.pending = nil
    discover_mods()
    local total_pages = math.max(1, math.ceil(#PMO.mods / PMO.mods_per_page))
    state.list_page = math.max(1, math.min(state.list_page or 1, total_pages))
    render_header(
        state,
        i18n.text("title"),
        #PMO.mods > 0
            and (i18n.text("choose_mod") .. "  " .. i18n.text("registered", #PMO.mods))
            or i18n.text("empty_help")
    )
    local start_index = (state.list_page - 1) * PMO.mods_per_page + 1
    local end_index = math.min(#PMO.mods, start_index + PMO.mods_per_page - 1)
    local row = 0
    for index = start_index, end_index do
        local schema = PMO.mods[index]
        create_button(
            state,
            schema_label(schema),
            240,
            214 + row * 62,
            820,
            52,
            { kind = "select_mod", id = schema.id }
        )
        row = row + 1
    end
    if #PMO.mods == 0 then
        create_text(state, i18n.text("no_mods"), 240, 270, 820, 42, 18, true, 1)
    end
    state.status_text = create_text(
        state,
        #PMO.registry_errors > 0 and i18n.text("invalid_schema", PMO.registry_errors[1]) or "",
        200,
        650,
        1060,
        42,
        13,
        true,
        0
    )
    if total_pages > 1 then
        create_button(
            state,
            i18n.text("previous"),
            200,
            704,
            240,
            52,
            { kind = "list_previous" }
        )
        create_text(
            state,
            i18n.text("page", state.list_page, total_pages),
            520,
            670,
            400,
            30,
            15,
            false,
            1
        )
        create_button(
            state,
            i18n.text("back"),
            560,
            704,
            320,
            52,
            { kind = "close" }
        )
        create_button(
            state,
            i18n.text("next"),
            1000,
            704,
            240,
            52,
            { kind = "list_next" }
        )
    else
        create_button(
            state,
            i18n.text("back"),
            520,
            704,
            400,
            52,
            { kind = "close" }
        )
    end
    focus_button(state.first_focus)
end

local function current_choice(option, value)
    for index, choice in ipairs(option.choices or {}) do
        if choice.value == value then
            return index, choice
        end
    end
    return 1, option.choices[1]
end

render_option_page = function(state, preserve_status)
    local schema = state.selected
    if schema == nil then
        render_mod_list(state)
        return
    end
    local old_status = preserve_status and state.pending_status or nil
    if not preserve_status then
        state.restart_offer = nil
    end
    clear_dynamic(state)
    state.appearance = schema.appearance
    state.view = "options"
    local rows = all_option_rows(schema)
    local total_pages = math.max(1, math.ceil(#rows / PMO.options_per_page))
    state.option_page = math.max(1, math.min(state.option_page or 1, total_pages))
    local description = localized(schema.descriptions, schema.description)
    render_header(
        state,
        schema_label(schema),
        (description ~= "" and description .. "  " or "")
            .. i18n.text("page", state.option_page, total_pages)
    )
    local start_index = (state.option_page - 1) * PMO.options_per_page + 1
    local end_index = math.min(#rows, start_index + PMO.options_per_page - 1)
    local visual_row = 0
    for index = start_index, end_index do
        local option = rows[index]
        local y = 214 + visual_row * 66
        if option.type == "section" then
            create_text(
                state,
                option_label(option),
                220,
                y + 8,
                840,
                34,
                18,
                false,
                0,
                option.appearance
            )
        else
            local help = option_description(option)
            create_text(
                state,
                option_label(option),
                220,
                y + (help ~= "" and 0 or 10),
                500,
                34,
                16,
                false,
                0,
                option.appearance
            )
            if help ~= "" then
                create_text(
                    state,
                    help,
                    220,
                    y + 28,
                    500,
                    32,
                    11,
                    true,
                    0,
                    option.appearance
                )
            end
            local value = state.pending[option.key]
            if option.type == "boolean" then
                local button = create_button(
                    state,
                    value and i18n.text("on") or i18n.text("off"),
                    800,
                    y,
                    240,
                    50,
                    option.disabled and { kind = "disabled" }
                        or { kind = "toggle", key = option.key },
                    option.appearance
                )
                state.control_buttons[option.key] = button
            elseif option.type == "enum" then
                local _, choice = current_choice(option, value)
                local button = create_button(
                    state,
                    choice_label(choice),
                    760,
                    y,
                    320,
                    50,
                    option.disabled and { kind = "disabled" }
                        or { kind = "cycle", key = option.key },
                    option.appearance
                )
                state.control_buttons[option.key] = button
            elseif option.type == "keybind" then
                local button = create_button(
                    state,
                    keybind_label(value),
                    760,
                    y,
                    320,
                    50,
                    option.disabled and { kind = "disabled" }
                        or { kind = "capture_key", key = option.key },
                    option.appearance
                )
                state.control_buttons[option.key] = button
            else
                create_input(state, option, value, 800, y + 2, 240, 44)
            end
        end
        visual_row = visual_row + 1
    end
    state.status_text = create_text(
        state,
        old_status or "",
        200,
        618,
        state.restart_offer ~= nil and 700 or 1060,
        72,
        13,
        true,
        0
    )
    create_button(
        state,
        i18n.text("apply"),
        200,
        704,
        230,
        52,
        { kind = "apply" }
    )
    create_button(
        state,
        i18n.text("defaults"),
        455,
        704,
        260,
        52,
        { kind = "defaults" }
    )
    create_button(
        state,
        i18n.text("back"),
        740,
        704,
        200,
        52,
        { kind = "mod_back" }
    )
    if total_pages > 1 then
        create_button(
            state,
            "<",
            970,
            704,
            120,
            52,
            { kind = "option_previous" }
        )
        create_button(
            state,
            ">",
            1110,
            704,
            120,
            52,
            { kind = "option_next" }
        )
    end
    -- Created after Apply so Apply keeps first focus; a controller user
    -- never lands on the restart button by pressing confirm twice.
    if state.restart_offer ~= nil then
        state.restart_button = create_button(
            state,
            i18n.text(state.restart_offer.relaunch and "restart_now" or "quit_now"),
            920,
            628,
            340,
            50,
            { kind = "restart_game" }
        )
        if PMO.restart_pending ~= nil then
            set_widget_enabled(state.restart_button, false)
        end
    end
    focus_button(state.first_focus)
end

local function open_page(state)
    if state == nil or state.disposed or not valid(state.page) then
        return
    end
    i18n.refresh()
    state.page_open = true
    set_visibility(state.menu_buttons, PMO.collapsed)
    set_visibility(state.menu_content, PMO.collapsed)
    set_visibility(state.world_options, PMO.collapsed)
    set_visibility(state.background, PMO.visible)
    set_visibility(state.page, PMO.visible)
    render_mod_list(state)
end

local function close_page(state)
    if state == nil or state.disposed or not state.page_open then
        return
    end
    state.page_open = false
    clear_dynamic(state)
    set_visibility(state.page, PMO.collapsed)
    set_visibility(state.background, PMO.collapsed)
    set_visibility(state.menu_buttons, PMO.visible)
    set_visibility(state.menu_content, PMO.visible)
    set_visibility(
        state.world_options,
        state.world_options_was_visible and PMO.visible or PMO.collapsed
    )
    focus_button(state.entry_button)
end

local function panel_contains(panel, widget)
    if not valid(panel) or not valid(widget) then
        return false
    end
    local index = nil
    local ok = pcall(function()
        index = panel:GetChildIndex(widget)
    end)
    return ok and type(index) == "number" and index >= 0
end

local function same_object(left, right)
    local left_address = object_address(left)
    return left_address ~= nil and left_address == object_address(right)
end

local function menu_state_healthy(
    state,
    menu,
    first_group,
    root,
    menu_buttons,
    menu_content
)
    return state ~= nil
        and not state.disposed
        and same_object(state.menu, menu)
        and same_object(state.first_group, first_group)
        and same_object(state.root, root)
        and same_object(state.menu_buttons, menu_buttons)
        and same_object(state.menu_content, menu_content)
        and panel_contains(state.first_group, state.entry_button)
        and (not state.ultrawide or panel_contains(state.root, state.background))
        and panel_contains(state.root, state.page)
end

local function retire_menu_state(state)
    if state == nil or state.disposed then
        return
    end
    if state.page_open then
        close_page(state)
    else
        clear_dynamic(state)
    end
    state.disposed = true
    state.page_open = false
    for _, widget in ipairs({ state.page, state.background, state.entry_button }) do
        if valid(widget) then
            pcall(function()
                widget:RemoveFromParent()
            end)
        end
    end
end

local function select_mod(state, id)
    local schema = PMO.mods_by_id[id]
    if schema == nil then
        render_mod_list(state)
        return
    end
    state.selected = schema
    state.pending = deep_copy(schema.values)
    state.option_page = 1
    state.pending_status = ""
    state.restart_offer = nil
    render_option_page(state)
end

local function apply_mod_settings(state)
    local schema = state.selected
    if schema == nil then
        return
    end
    local collected, collect_error = collect_visible_inputs(state)
    if not collected then
        state_status(state, collect_error)
        return
    end
    for _, option in ipairs(schema.options) do
        if option.type ~= "section" then
            local normalized = normalize_value(option, state.pending[option.key])
            if normalized == nil then
                state_status(state, i18n.text("invalid_value", option_label(option)))
                return
            end
            state.pending[option.key] = normalized
        end
    end
    local constraints_ok, constraint_error = validate_constraints(schema, state.pending)
    if not constraints_ok then
        state_status(state, constraint_error)
        return
    end
    local saved, save_error = save_values(schema, state.pending)
    if not saved then
        state_status(state, tostring(save_error))
        return
    end
    schema.values = deep_copy(state.pending)
    local published, publish_error = publish_values(schema, schema.values, true)
    if not published then
        state_status(state, tostring(publish_error))
        return
    end
    local message = i18n.text("applied")
    local needs_game_restart = false
    if schema.apply_mode == "restart_mod" then
        message = i18n.text("restart_mod")
        if type(RestartMod) == "function" then
            local folder = schema.mod_folder
            ExecuteInGameThreadWithDelay(100, function()
                pcall(function()
                    RestartMod(folder)
                end)
            end)
        else
            message = i18n.text("restart_game")
            needs_game_restart = true
        end
    elseif schema.apply_mode == "game_restart" then
        message = i18n.text("restart_game")
        needs_game_restart = true
    end
    state.restart_offer = nil
    if needs_game_restart and schema.offer_restart then
        state.restart_offer = { relaunch = PMO.relaunch_command ~= nil }
    end
    state.pending_status = message
    render_option_page(state, true)
end

-- Same exit Palworld's own title-screen Quit button takes.
local function quit_game()
    local controller = nil
    pcall(function()
        controller = FindFirstOf("PlayerController")
    end)
    local library = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
    local ok = false
    if valid(library) and valid(controller) then
        ok = pcall(function()
            library:QuitGame(controller, controller, 0, false)
        end)
    end
    if not ok and valid(controller) then
        ok = pcall(function()
            controller:ConsoleCommand("quit")
        end)
    end
    if not ok then
        log("Could not quit Palworld for the requested restart; quit manually")
    end
    return ok
end

-- Fires from the engine map-load event once Return to Title has finished
-- saving and travelling to the title map. Idempotent, and the grace delay
-- mirrors a player reaching for Quit.
local function finish_game_restart(reason)
    local pending = PMO.restart_pending
    if pending == nil or pending.done then
        return
    end
    pending.done = true
    log("Title reached (" .. tostring(reason) .. "); quitting Palworld"
        .. (pending.relaunch and " for relaunch" or ""))
    ExecuteInGameThreadWithDelay(3000, function()
        if PMO.restart_pending == pending then
            PMO.restart_pending = nil
            quit_game()
        end
    end)
end

-- Player pressed the restart button: run Palworld's own Return to Title
-- (it saves the world first), then spawn the relaunch helper. Nothing is
-- forced: if the title never arrives the request simply expires.
local function begin_game_restart(state)
    if state == nil or state.disposed or state.selected == nil
        or state.restart_offer == nil or PMO.restart_pending ~= nil then
        return
    end
    local relaunch = state.restart_offer.relaunch == true
    if not valid(state.menu) then
        state_status(state, i18n.text("restart_failed"))
        return
    end
    local pending = { relaunch = relaunch, done = false }
    PMO.restart_pending = pending
    set_widget_enabled(state.restart_button, false)
    state.pending_status = i18n.text(relaunch and "restarting" or "quitting")
    state_status(state, state.pending_status)
    local menu = state.menu
    -- Deferred off the button-click hook, like RestartMod above, so the
    -- menu's own Return to Title graph does not run inside our click handler.
    ExecuteInGameThreadWithDelay(50, function()
        if PMO.restart_pending ~= pending then
            return
        end
        local ok, call_error = pcall(function()
            menu:ConfirmReturnTitle(true)
        end)
        if not ok then
            log("Return to Title request failed: " .. tostring(call_error))
            PMO.restart_pending = nil
            set_widget_enabled(state.restart_button, true)
            state_status(state, i18n.text("restart_failed"))
            return
        end
        if relaunch and not restart.spawn(PMO.relaunch_command) then
            -- The game is already heading to the title screen; without a
            -- helper there is nothing to relaunch it, so do not quit.
            log("Relaunch helper failed to start; leaving Palworld at the title screen")
            PMO.restart_pending = nil
            return
        end
        -- One-shot expiry, no polling: if Return to Title never completes
        -- (dialog cancelled, disconnect, error) the request is dropped.
        ExecuteInGameThreadWithDelay(120000, function()
            if PMO.restart_pending == pending and not pending.done then
                PMO.restart_pending = nil
                log("Restart request expired before the title screen appeared")
            end
        end)
    end)
end

local function handle_action(state, action)
    if state == nil or state.disposed or type(action) ~= "table" then
        return
    end
    local kind = action.kind
    if kind ~= "capture_key" then
        cancel_key_capture(state)
    end
    if kind == "open" then
        open_page(state)
    elseif kind == "close" then
        close_page(state)
    elseif kind == "select_mod" then
        select_mod(state, action.id)
    elseif kind == "list_previous" then
        state.list_page = math.max(1, (state.list_page or 1) - 1)
        render_mod_list(state)
    elseif kind == "list_next" then
        state.list_page = (state.list_page or 1) + 1
        render_mod_list(state)
    elseif kind == "mod_back" then
        render_mod_list(state)
    elseif kind == "option_previous" or kind == "option_next" then
        local collected, collect_error = collect_visible_inputs(state)
        if not collected then
            state_status(state, collect_error)
            return
        end
        state.option_page = math.max(
            1,
            (state.option_page or 1) + (kind == "option_next" and 1 or -1)
        )
        state.pending_status = i18n.text("staged")
        state.restart_offer = nil
        render_option_page(state, true)
    elseif kind == "toggle" then
        clear_restart_offer(state)
        state.pending[action.key] = state.pending[action.key] ~= true
        set_button_text(
            state.control_buttons[action.key],
            state.pending[action.key] and i18n.text("on") or i18n.text("off")
        )
        state_status(state, i18n.text("staged"))
    elseif kind == "cycle" then
        clear_restart_offer(state)
        local option = find_option(state.selected, action.key)
        if option ~= nil then
            local index = current_choice(option, state.pending[action.key])
            index = index % #option.choices + 1
            state.pending[action.key] = option.choices[index].value
            set_button_text(state.control_buttons[action.key], choice_label(option.choices[index]))
            state_status(state, i18n.text("staged"))
        end
    elseif kind == "capture_key" then
        local option = find_option(state.selected, action.key)
        if option ~= nil and option.type == "keybind" and not option.disabled then
            begin_key_capture(state, action.key)
        end
    elseif kind == "defaults" then
        state.restart_offer = nil
        state.pending = default_values(state.selected)
        state.pending_status = i18n.text("defaults_staged")
        render_option_page(state, true)
    elseif kind == "apply" then
        apply_mod_settings(state)
    elseif kind == "restart_game" then
        begin_game_restart(state)
    end
end

local function find_state_action(widget)
    local address = raw_address(widget)
    if address == nil then
        return nil, nil
    end
    for _, state in pairs(PMO.states) do
        if not state.disposed then
            if raw_address(state.entry_button) == address then
                return state, { kind = "open" }
            end
            if state.actions[address] ~= nil then
                return state, state.actions[address]
            end
        end
    end
    return nil, nil
end

local function install_construct_hook()
    if PMO.construct_hook_installed then
        return true
    end
    local ok, hook_error = pcall(function()
        RegisterHook(PMO.esc_menu_function .. "Construct", function(Context)
            local menu = callback_value(Context)
            local address = raw_address(menu)
            if address ~= nil then
                PMO.queue_injection(menu)
            end
        end)
    end)
    if not ok then
        log("Escape-menu construction hook deferred: " .. tostring(hook_error))
        return false
    end
    PMO.construct_hook_installed = true
    return true
end

local function install_hooks()
    if PMO.hooks_installed then
        return true
    end
    if not install_construct_hook() then
        return false
    end
    local ok, hook_error = pcall(function()
        RegisterHook(PMO.esc_button_click, function(Context)
            local state, action = find_state_action(callback_value(Context))
            if state ~= nil then
                handle_action(state, action)
            end
        end)
        RegisterHook("/Script/Pal.PalUserWidgetStackableUI:Close", function(Context)
            local address = raw_address(callback_value(Context))
            local state = address ~= nil and PMO.states[address] or nil
            if state ~= nil and state.page_open then
                if cancel_key_capture(state) then
                    return false
                elseif state.view == "options" then
                    render_mod_list(state)
                else
                    close_page(state)
                end
                return false
            end
        end)
        RegisterHook(PMO.esc_menu_function .. "Destruct", function(Context)
            local address = raw_address(callback_value(Context))
            if address ~= nil then
                local state = PMO.states[address]
                if state ~= nil then
                    cancel_key_capture(state)
                    state.disposed = true
                    state.page_open = false
                end
                PMO.states[address] = nil
                PMO.candidates[address] = nil
                PMO.epochs[address] = (PMO.epochs[address] or 0) + 1
            end
        end)
    end)
    if not ok then
        log("Escape-menu hook registration deferred: " .. tostring(hook_error))
        return false
    end
    PMO.hooks_installed = true
    return true
end

local function install_capture_bindings()
    if PMO.capture_bindings_installed then
        return
    end
    local installed = 0
    for _, entry in ipairs(keybind_entries) do
        local key_code = type(Key) == "table" and Key[entry.name] or nil
        if type(key_code) == "number" then
            local key_name = entry.name
            local ok = pcall(function()
                RegisterKeyBind(key_code, function()
                    if PMO.capture_state == nil then
                        return
                    end
                    ExecuteInGameThread(function()
                        finish_key_capture(PMO.capture_state, key_name)
                    end)
                end)
            end)
            if ok then
                installed = installed + 1
            end
        end
    end
    PMO.capture_bindings_installed = true
    log("Installed " .. installed .. " event-driven key-capture bindings")
end

local function inject(menu)
    if not valid(menu) then
        return false
    end
    local address = object_address(menu)
    if address == nil then
        return false
    end
    if not install_hooks() then
        return false
    end
    local first_group = find_widget(menu, "VerticalBox_91")
    local root = find_widget(menu, "CanvasPanel_0")
    local option_button = nil
    local menu_buttons = nil
    local menu_content = nil
    local world_options = nil
    pcall(function()
        option_button = menu.WBP_MenuESC_Button_Option
        menu_buttons = menu.Canvas_Buttons
        menu_content = menu.Canvas_Content
        world_options = menu.WorldOptionCanvas
    end)
    local existing = PMO.states[address]
    if existing ~= nil then
        if menu_state_healthy(
            existing,
            menu,
            first_group,
            root,
            menu_buttons,
            menu_content
        ) then
            PMO.candidates[address] = nil
            return true
        end
        retire_menu_state(existing)
        PMO.states[address] = nil
        log("Discarded stale Mod Options menu state; reinjecting")
    end
    if not valid(first_group) or not valid(root) or not valid(option_button)
        or not valid(menu_buttons) or not valid(menu_content) then
        return false
    end
    local state = {
        address = address,
        menu = menu,
        first_group = first_group,
        root = root,
        menu_buttons = menu_buttons,
        menu_content = menu_content,
        world_options = world_options,
        widget_tree = menu.WidgetTree,
        actions = {},
        inputs = {},
        control_buttons = {},
        dynamic_widgets = {},
        background = false,
        ultrawide = is_ultrawide(menu),
        page_open = false,
        disposed = false,
        view = "list",
        list_page = 1,
    }
    if valid(world_options) then
        pcall(function()
            state.world_options_was_visible = tonumber(world_options.Visibility) == PMO.visible
        end)
    end
    state.entry_button = create_user_widget(menu, PMO.esc_button_class, PMO.esc_button_asset)
    if not valid(state.entry_button) then
        return false
    end
    set_button_text(state.entry_button, i18n.text("mod_options"))
    if not valid(insert_vertical_after(first_group, option_button, state.entry_button)) then
        pcall(function()
            state.entry_button:RemoveFromParent()
        end)
        return false
    end
    if state.ultrawide then
        pcall(function()
            LoadAsset(PMO.option_settings_asset)
        end)
        local native_background = StaticFindObject(
            PMO.option_settings_class .. ":WidgetTree.Image_238"
        )
        state.background = construct_widget("/Script/UMG.Image", state.widget_tree)
        if not valid(native_background) or not valid(state.background)
            or not valid(add_canvas_fill(root, state.background, 49)) then
            for _, widget in ipairs({ state.background, state.entry_button }) do
                if valid(widget) then
                    pcall(function()
                        widget:RemoveFromParent()
                    end)
                end
            end
            return false
        end
        local background_style_copied = false
        pcall(function()
            state.background:SetBrush(native_background.Brush)
            state.background:SetColorAndOpacity(native_background.ColorAndOpacity)
            background_style_copied = true
        end)
        if not background_style_copied then
            for _, widget in ipairs({ state.background, state.entry_button }) do
                pcall(function()
                    widget:RemoveFromParent()
                end)
            end
            return false
        end
        set_visibility(state.background, PMO.collapsed)
    end
    state.page = construct_widget("/Script/UMG.CanvasPanel", state.widget_tree)
    local page_slot = nil
    if valid(state.page) then
        if state.ultrawide then
            page_slot = add_canvas_like(root, state.page, menu_content, 50)
        else
            page_slot = add_canvas_fill(root, state.page, 50)
        end
    end
    if not valid(state.page) or not valid(page_slot) then
        for _, widget in ipairs({ state.background, state.entry_button }) do
            pcall(function()
                widget:RemoveFromParent()
            end)
        end
        return false
    end
    state.text_template = find_widget(menu, "BPPalTextBlock_WorldName")
        or find_widget(menu, "Text_InviteCode")
    set_visibility(state.page, PMO.collapsed)
    PMO.states[address] = state
    PMO.candidates[address] = nil
    log("Injected reusable Mod Options entry")
    return true
end

PMO.queue_injection = function(menu, attempt)
    local address = raw_address(menu)
    if address == nil then
        return
    end
    attempt = attempt or 0
    PMO.candidates[address] = menu
    local epoch = (PMO.epochs[address] or 0) + 1
    PMO.epochs[address] = epoch
    ExecuteInGameThreadWithDelay(attempt == 0 and 50 or 200, function()
        if PMO.epochs[address] ~= epoch then
            return
        end
        local candidate = PMO.candidates[address]
        if valid(candidate) and raw_address(candidate) == address then
            if not inject(candidate) then
                if attempt < 4 then
                    PMO.queue_injection(candidate, attempt + 1)
                else
                    PMO.candidates[address] = nil
                    log("Menu injection failed after 5 attempts")
                end
            end
        end
    end)
end

RegisterLoadMapPreHook(function()
    PMO.capture_state = nil
    shared_set(PMO.prefix .. "CaptureActive", false)
    for address, _ in pairs(PMO.epochs) do
        PMO.epochs[address] = PMO.epochs[address] + 1
    end
    PMO.candidates = {}
end)

-- One engine event, registered once: the post-load hook fires after the
-- title map that Return to Title travels to has finished loading.
local function install_restart_hooks()
    local map_ok, map_error = pcall(function()
        RegisterLoadMapPostHook(function()
            if PMO.restart_pending ~= nil then
                finish_game_restart("map loaded")
            end
        end)
    end)
    if not map_ok then
        log("Restart map hook unavailable: " .. tostring(map_error))
    end
end

install_capture_bindings()
install_construct_hook()
install_restart_hooks()

NotifyOnNewObject(PMO.esc_menu_class, function(menu)
    PMO.queue_injection(menu)
    return false
end)

log("Loaded v" .. MOD_VERSION .. "; waiting for compatible mod registrations")
