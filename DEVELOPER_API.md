# Mod Options Framework Developer API

API version: `1`

This document defines the complete consumer contract for Mod Options Framework
v0.1.16. A consumer is another UE4SS Lua mod that wants an in-game settings
page.

## 1. Choose required or optional integration

### Required framework

If the consumer cannot operate without its settings page, add the framework
PackageName to the consumer's `Info.json`:

```json
{
  "Dependencies": [
    "UE4SSExperimentalPW",
    "PalModOptions"
  ]
}
```

The dependency guarantees that Mod Options Framework is installed and enabled;
it does not require or enforce a particular UE4SS runtime order. Use the same
startup registration shown below. SDK v1 always publishes one pending
schema, then resolves it after the current framework session settles.

UE4SS shared variables survive hot reload. For that reason,
`register_when_ready` never accepts a previously published session
synchronously. If the session changes during the finite startup window, the SDK
registers against the replacement session. Otherwise, it quarantines the
retained session for the entire 3.85-second startup window before accepting it.
This bounded fence covers UE4SS's normal queued startup and hot-reload ordering
without creating permanent background work. A separate framework reload that
begins after this startup window requires the consumer mod to restart as well;
the client SDK does not run a permanent liveness monitor.

After changing dependencies, perform a complete Palworld restart.

### Optional framework

If the consumer has safe built-in defaults and must continue operating without
Mod Options Framework, require only `UE4SSExperimentalPW`:

```json
{
  "Dependencies": [
    "UE4SSExperimentalPW"
  ]
}
```

Package the SDK files described below and call `register_when_ready` during
normal startup:

```lua
local options = require("PalModOptionsClient")

options.register_when_ready(schema, function(settings, registration_error)
    if settings ~= nil then
        apply_settings(settings)
    else
        log(registration_error)
        use_built_in_defaults()
    end
end)
```

Runtime order is not guaranteed with either dependency pattern. SDK v1
publishes one pending schema and performs five sequential one-shot readiness
checks over a finite startup window. If the Session changes during the final
registration write, one additional 100 ms recovery check is allowed. For every
call with a valid callback, the SDK delivers that callback exactly
once—including schema validation, duplicate registration, scheduling,
readiness, and timeout failures. It does not add a frame callback, recurring
timer, actor scan, or permanent settings poll. For optional integration,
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
local schema = {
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
}

options.register_when_ready(schema, function(settings, registration_error)
    if settings ~= nil then
        apply_settings(settings)
        return
    end
    print("[MyMod] Mod Options Framework unavailable: "
        .. tostring(registration_error) .. "\n")
    use_built_in_defaults()
end)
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
| `offer_restart` | `true` adds a **Save & restart game** button after an Apply that needs a game restart; see Apply modes |
| `description` | English/fallback help text |
| `titles` | Localized title map |
| `descriptions` | Localized description map |
| `initial_values` | One-time seed used only when the namespaced settings file does not exist |
| `constraints` | Cross-field validation rules checked before Apply |
| `appearance` | Optional colors for this mod's page; omitted means native framework defaults |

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

### Keybind

```lua
{
    key = "toggle_binding",
    type = "keybind",
    label = "Toggle Key",
    default = "F1",
}
```

A `keybind` row displays its current key. The player clicks the row and presses
the desired keyboard key; Escape cancels without changing the staged value.
Apply saves the selected UE4SS key name. Supported inputs are F1-F24, A-Z,
0-9, numpad digits/operators, and common keyboard navigation/editing keys.
Escape is reserved for cancellation.

If the consumer registers a gameplay callback for this same key, guard that
callback while the framework is listening:

```lua
RegisterKeyBind(Key[selected_key], function()
    if options.capture_active() then
        return
    end
    ExecuteInGameThread(toggle_feature)
end)
```

`capture_active()` performs one shared-variable read when the key event fires;
it creates no timer, frame callback, or poll.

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
Option `description` text is displayed beneath that option's label. Options
without a description keep the original single-line row layout.

### Optional appearance colors

Appearance is opt-in. A mod that omits `appearance` keeps the framework
defaults: editable-field text is pure black in normal, focused, and read-only
states, while the native input background is unchanged. Set `appearance` on
the schema to theme the whole options page, or on one option to override only
that option's label/help and editable field:

```lua
appearance = {
    text_color = "#E8EDF2",
    button_text_color = "#FFFFFF",
    input_text_color = "#111111",
    input_background_color = "#F5F5F5",
}
```

All values use opaque `#RRGGBB` hexadecimal colors. `text_color` applies to
framework-created headers, labels, help, and status text. `button_text_color`
applies to the text inside native framework buttons while preserving their
artwork and focus/hover behavior. The two input colors apply to `integer`,
`number`, and `text` boxes in normal, focused, and read-only states.
`input_text_color` and `input_background_color` must be supplied together and
must have at least 4.5:1 contrast; invalid appearance data rejects the consumer
schema instead of publishing an unreadable page. Mod authors should also keep
custom page and button text readable against Palworld's native backgrounds.

Per-option appearance uses the same fields and overrides schema appearance for
that row. For example:

```lua
{
    key = "player_name",
    type = "text",
    label = "Player Name",
    default = "Pal Tamer",
    appearance = {
        text_color = "#D0E8FF",
        input_text_color = "#101010",
        input_background_color = "#FFFFFF",
    },
}
```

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

### Optional restart button

Set `offer_restart = true` on a schema whose `apply_mode` is `game_restart`
(or `restart_mod`, for builds where the UE4SS `RestartMod` fallback applies).
After an Apply that ends in the restart-required status, the framework adds a
**Save & restart game** button beside that status. Nothing happens until the
player presses it:

1. The framework calls Palworld's own Return to Title, which saves the world
   and travels to the title map exactly as the Esc-menu button does.
2. On a Steam install it starts a detached helper (`start /min powershell`)
   that waits for the game process to exit and relaunches Palworld through
   `steam://rungameid/1623730`.
3. Once the title map has loaded (the engine's post-load map hook), the
   framework waits three seconds and quits through
   `KismetSystemLibrary.QuitGame`, the same path as the title-screen Quit.

A Steam install is recognised by its `steamapps\common` library path or by
the engine's Steamworks DLL. Elsewhere (Game Pass, Xbox) the button reads
**Save & quit game** and step 2 is skipped; the framework logs which case
applies at startup. Any staged change removes the
button until the next Apply, because a restart loads the saved values rather
than the ones on screen. If Return to Title never reaches the title map, the
request expires after two minutes and the game is left running. The feature
adds no polling: one deferred call, one expiry timer, and existing engine
events.

Schemas with `apply_mode = "event"` are rejected when they set
`offer_restart`.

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
- All seven row types.
- Localized title.
- Startup settings.
- Event-driven generation synchronization.
- No recurring or permanent polling.
