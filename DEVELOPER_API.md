# Mod Options Framework Developer API

API version: `1`

This document defines the complete consumer contract for Mod Options Framework
v0.1.2. A consumer is another UE4SS Lua mod that wants an in-game settings
page.

## 1. Choose required or optional integration

### Required framework

If the consumer cannot operate without its settings page, add the framework
PackageName to the consumer's `Info.json`:

```json
{
  "Dependencies": [
    "UE4SS",
    "PalModOptions"
  ]
}
```

The dependency guarantees that Mod Options Framework is installed and enabled;
it does not require or enforce a particular UE4SS runtime order. Use the same
startup registration shown below. If the consumer starts first, SDK v0.1.2
publishes one pending schema for the framework to consume when its mod list is
opened. If the framework starts first, registration is immediate.

UE4SS shared variables survive hot reload, so the framework uses a session
token for immediate registrations and clears pending entries after consuming
them. This prevents stale registrations from an earlier Lua state from
appearing.

After changing dependencies, perform a complete Palworld restart.

### Optional framework

If the consumer has safe built-in defaults and must continue operating without
Mod Options Framework, require only UE4SS:

```json
{
  "Dependencies": [
    "UE4SS"
  ]
}
```

Package the SDK files described below and call `register` during normal
startup:

```lua
local options = require("PalModOptionsClient")

local settings, registration_error = options.register(schema)
if settings ~= nil then
    apply_settings(settings)
elseif registration_error ~= "queued" then
    log(registration_error)
end
```

Runtime order is not guaranteed with either dependency pattern. If the
consumer loads first, SDK v0.1.2 publishes one pending schema; the framework
consumes and clears it when its mod list is opened. The consumer keeps its
built-in defaults until an existing consumer event sees `options.available()`
and completes its normal registration/sync. Do not add a frame callback,
recurring timer, actor scan, or settings poll. For optional integration,
framework absence or a registration failure must not block the consumer's
normal gameplay operation.

## 2. Copy the SDK

Copy these two files from `DeveloperSDK` into the consumer's `Scripts` folder:

- `PalModOptionsClient.lua`
- `pmo_json.lua`

Then load the SDK:

```lua
local options = require("PalModOptionsClient")
```

Do not copy the framework's Esc-menu injection code. Only the framework owns
the menu notification and widget hooks.

## 3. Register a schema

```lua
local settings, registration_error = options.register({
    api = 1,
    id = "MyMod",
    mod_folder = "MyMod",
    title = "My Mod",
    description = "Settings for My Mod.",
    version = 1,
    apply_mode = "event",
    options = {
        {
            key = "enabled",
            type = "boolean",
            label = "Enabled",
            default = true,
        },
        {
            key = "amount",
            type = "integer",
            label = "Amount",
            default = 10,
            minimum = 1,
            maximum = 100,
            step = 1,
        },
    },
})

if settings == nil then
    print("[MyMod] Mod Options Framework registration failed: "
        .. tostring(registration_error) .. "\n")
    return
end
```

### Required schema fields

| Field | Type | Rule |
|---|---|---|
| `api` | integer | SDK sets this to `1` automatically |
| `id` | string | 1-64 characters: `A-Z a-z 0-9 _ . -` |
| `title` | string | English/fallback display name |
| `version` | integer | Increment when schema meaning or defaults change |
| `apply_mode` | string | `event`, `restart_mod`, or `game_restart` |
| `options` | array | 1-128 option objects |

### Optional schema fields

| Field | Purpose |
|---|---|
| `mod_folder` | UE4SS folder used by `restart_mod`; defaults to `id` |
| `description` | English/fallback help text |
| `titles` | Localized title map |
| `descriptions` | Localized description map |
| `initial_values` | One-time seed used only when the namespaced settings file does not exist |
| `constraints` | Cross-field validation rules checked before Apply |

`initial_values` is intended for safe migration from a consumer's older
settings store. It does not replace each option's `default`, so **Restore
Defaults** continues to restore the released defaults. Once a framework
settings file exists, saved values win and `initial_values` is ignored.

## 4. Option schema reference

Every row requires a stable `key` and `type`. Never reuse a released key for a
different meaning or type.

### Section

```lua
{
    key = "gameplay_section",
    type = "section",
    label = "Gameplay",
}
```

A section is visual only and stores no value.

### Boolean

```lua
{
    key = "enabled",
    type = "boolean",
    label = "Enabled",
    default = true,
}
```

### Integer

```lua
{
    key = "max_count",
    type = "integer",
    label = "Maximum Count",
    default = 10,
    minimum = 1,
    maximum = 100,
    step = 1,
}
```

### Number

```lua
{
    key = "multiplier",
    type = "number",
    label = "Multiplier",
    default = 1.0,
    minimum = 0.1,
    maximum = 10.0,
    step = 0.1,
}
```

The framework rejects values outside the range or off the declared step.
`step` is measured from `minimum`, or zero when no minimum exists.

### Enum

```lua
{
    key = "mode",
    type = "enum",
    label = "Mode",
    default = "balanced",
    choices = {
        { value = "safe", label = "Safe" },
        { value = "balanced", label = "Balanced" },
        { value = "extreme", label = "Extreme" },
    },
}
```

Enum values are stable strings. Choice values must be unique.

### Text

```lua
{
    key = "custom_label",
    type = "text",
    label = "Custom Label",
    default = "Example",
    max_length = 32,
    hint = "1-32 characters",
}
```

Text is limited to 256 characters by the framework.

### Common optional fields

```lua
{
    labels = {
        ["zh-Hans"] = "启用",
        ["zh-Hant"] = "啟用",
        ja = "有効",
    },
    description = "English help text.",
    descriptions = {
        ["zh-Hans"] = "简体中文说明。",
    },
    disabled = false,
}
```

`labels` and `descriptions` accept Palworld locale keys:

`en`, `zh-Hans`, `zh-Hant`, `ja`, `fr`, `it`, `de`, `es-ES`, `es-419`,
`pt-BR`, `ru`, `ko`, `id`, `th`, `tr`, `vi`, `pl`.

Missing translations fall back to the schema's English string.

### Cross-field constraints

Use constraints when one individually valid value depends on another:

```lua
constraints = {
    {
        type = "lte",
        left = "minimum_size",
        right = "maximum_size",
        message = "Minimum Size cannot exceed Maximum Size",
        messages = {
            ["zh-Hans"] = "最小尺寸不能大于最大尺寸",
        },
    },
}
```

Supported comparison types are `lt`, `lte`, `gt`, `gte`, and `neq`. `left`
and `right` must reference stored option keys in the same schema. Ordered
comparisons require numeric options. The framework validates constraints when
loading saved data and before writing or publishing an Apply generation.

## 5. Read and apply values

Read all current values:

```lua
local values = options.get()
```

During registration, the SDK reads the framework's saved file through the
framework-published configuration directory and validates every stored value
against the consumer schema. This makes saved settings available during normal
startup and after a full game restart; opening the Mod Options page first is
not required.

Read one value:

```lua
local enabled = options.get("enabled")
```

Read the Apply generation:

```lua
local generation = options.generation()
```

### Event-driven synchronization

For `apply_mode = "event"`, call `sync` from an event the consumer already
owns. Examples include its existing operation handler, actor construction
callback, menu open event, or server RPC handler.

```lua
local generation = options.generation()

local function on_existing_consumer_event()
    generation = select(1, options.sync(generation, function(values)
        -- Validate authority again when required.
        -- Apply the consumer's own gameplay changes here.
    end))
end
```

Do not add `LoopAsync`, a per-frame callback, an actor scan, or a recurring
timer just to watch settings.

### Apply modes

| Mode | Framework behavior | Consumer responsibility |
|---|---|---|
| `event` | Saves, publishes values, increments generation | Read from an existing event |
| `restart_mod` | Same, then calls UE4SS `RestartMod` when available | Load and apply settings during startup |
| `game_restart` | Saves and displays restart-required status | Load and apply settings after restart |

If the current UE4SS build does not expose `RestartMod`, `restart_mod` falls
back to a game-restart message.

## 6. Storage and migration

Settings are stored under:

```text
PalModOptions\Scripts\config\<id>.ini
```

The file is data only. Each value is JSON-encoded on its own namespaced line.
Writes use a temporary file and backup/replace sequence.

When changing a schema:

- Keep `id` stable.
- Keep released keys and types stable.
- Increment schema `version`.
- New keys receive their declared default.
- Removed keys are ignored.
- Invalid saved values fall back to defaults.

The framework never deletes another mod's data and never executes manifest
content.

## 7. Multiplayer contract

Mod Options Framework does not decide whether a setting is client-owned or
server-owned. A consumer must:

- Revalidate ranges and permissions on the authoritative server.
- Replicate server-owned values using its own proven transaction.
- Reject unauthorized client changes.
- Tell clients when a page is read-only or server-managed.
- Never treat the local UI file as multiplayer authority.

The framework is safe to install on a Windows dedicated server, but it has no
gameplay authority by itself.

## 8. Error handling

`register` returns `nil, message` when:

- Mod Options Framework is not loaded first.
- The schema ID is invalid.
- The schema cannot be encoded.
- Shared registration cannot be published.

The framework displays malformed registrations as a warning and excludes
them from the mod list. One invalid consumer cannot prevent valid consumers
from loading.

## 9. Integration checklist

- Required or optional dependency behavior.
- Registration.
- All six row types.
- Localized title.
- Startup settings.
- Event-driven generation synchronization.
- No polling.
