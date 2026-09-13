# Mod Options Framework

Mod Options Framework is a reusable UE4SS Lua configuration framework for Palworld.
It adds one **Mod Options** entry to Palworld's existing Esc menu. Compatible
mods register their own namespaced pages instead of each injecting another
button, hook, layout, language system, and settings writer.

Workshop item: `3771664251`

Developer documentation:
[DEVELOPER_API.md](https://github.com/Elvlin/Mod-Options-Framework/blob/main/DEVELOPER_API.md)

## What players receive

- One native-style **Mod Options** entry in the Esc menu.
- Screen-centered Mod Options pages on ultrawide displays, with the existing
  16:9 and 16:10 layout preserved.
- A paged list of every compatible registered mod.
- Per-mod pages with native buttons and readable numeric/text inputs.
- Pure-black editable-field text by default while preserving each native input
  background.
- Optional consumer-defined text and editable-field colors for mods that opt in.
- Optional explanatory text directly beneath individual option labels.
- Click-to-capture keyboard bindings with Escape cancellation.
- **Apply**, **Restore Defaults**, **Back**, and page navigation.
- Automatic framework UI localization for all 17 Palworld interface locales.
- Namespaced settings so two mods cannot overwrite the same key.
- Cross-field validation for related settings such as minimum and maximum.
- One-time migration seeds that do not change **Restore Defaults**.
- Explicit restart messaging supplied by each consumer mod.
- Optional one-click **Save & restart game** for mods that need a full
  restart (Steam relaunch; save-and-quit elsewhere).
- No per-frame update, actor scan, recurring timer, or background settings poll.

The framework does not add gameplay settings by itself. With no compatible
consumer installed, its list correctly shows an empty state.

## Supported option types

| Type | Purpose | Important schema fields |
|---|---|---|
| `section` | Visual group heading | `key`, `label` |
| `boolean` | On/off toggle | `default` |
| `integer` | Whole-number input | `default`, `minimum`, `maximum`, `step` |
| `number` | Decimal input | `default`, `minimum`, `maximum`, `step` |
| `enum` | Cycled list of named choices | `default`, `choices` |
| `keybind` | Click, then press the desired keyboard key | `default` |
| `text` | Short free-form text | `default`, `max_length`, `hint` |

Each mod may register up to 128 rows. The framework displays six rows per page
and supports up to 64 registered mods per session.

## Optional appearance

Existing consumers automatically receive pure-black editable-field text while
their native input backgrounds remain unchanged. A mod author may opt into
schema-wide colors, then override an individual row when needed:

```lua
appearance = {
    text_color = "#E8EDF2",
    button_text_color = "#FFFFFF",
    input_text_color = "#111111",
    input_background_color = "#F5F5F5",
}
```

Colors use opaque `#RRGGBB` values. Editable-field foreground/background colors
must be supplied together and meet the framework's 4.5:1 contrast check. See
[`DEVELOPER_API.md`](DEVELOPER_API.md#optional-appearance-colors) for the full
schema-level and per-option contract.

## Installation

1. Subscribe to and enable **UE4SS Experimental (Palworld)**.
2. Subscribe to and enable **Mod Options Framework**.
3. Enable compatible consumer mods.
4. Save the Mod Manager selection and allow Palworld to restart.
5. In a world, press Esc and select **Mod Options**.

For multiplayer, install prerequisites required by the consumer mod. Mod
Options Framework is only the UI and local settings transport; each consumer remains
responsible for server authority, validation, permissions, and replication.

## Updating

Version 0.1.16 corrects language detection and Workshop activation-file
deployment. Workshop packages install the contents of `Runtime/`, including
`Scripts/` and `enabled.txt`, into the framework's mod folder. The manual ZIP
keeps those two entries at its root. Restart Palworld after downloading the
update so its mod loader deploys the new version.

Back up `Scripts/config` before replacing a manual installation. Workshop
deployment normally maintains the managed package, but mod-manager removal or
a clean reinstall can remove its local settings files.

## For mod authors

Read [DEVELOPER_API.md](DEVELOPER_API.md). The consumer SDK is under
`DeveloperSDK`.

A consumer must:

1. Decide whether the framework is required or optional.
2. Copy `PalModOptionsClient.lua` and `pmo_json.lua` into its `Scripts` folder.
3. For a required integration, add `PalModOptions` after
   `UE4SSExperimentalPW` in
   `Info.json`; this guarantees installation/enablement, not runtime order.
   For an optional integration, require only `UE4SSExperimentalPW`. In both
   cases, call
   `register_when_ready` at startup; the SDK queues the schema once and resolves
   it after the current framework session settles.
4. Register a declarative schema and read the validated startup settings.
5. Call `sync` only from gameplay/UI events the mod already owns.
6. If the consumer owns the same configurable key, ignore its callback while
   `capture_active()` is true so choosing a key cannot trigger gameplay.

The SDK uses only a finite set of one-shot startup checks. It never creates a
recurring timer, per-frame callback, actor scan, or permanent settings poll.

## Compatibility boundaries

- This is a UE4SS Lua framework, not a PAK, LogicMod, or PalSchema mod.
- Consumer callbacks cannot cross isolated UE4SS Lua states. Apply publishes
  namespaced values plus a monotonically increasing generation number.
- A consumer using `apply_mode = "event"` reads that generation from its
  existing operation/lifecycle event.
- `restart_mod` asks UE4SS to restart only that consumer when supported.
- `game_restart` saves immediately and tells the player a full restart is
  required.
- With `offer_restart`, that page also offers a button that saves through
  Palworld's own Return to Title, quits once the title map has loaded, and
  relaunches through Steam.
- The framework never interprets executable Lua supplied by another mod.
  Registration manifests are JSON data only.

## License

Framework source and SDK: MIT. See `LICENSE`.
