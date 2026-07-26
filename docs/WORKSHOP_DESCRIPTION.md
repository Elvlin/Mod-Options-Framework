Mod Options Framework is a reusable in-game configuration framework for Palworld UE4SS mods.

It adds one **Mod Options** entry to Palworld's existing Esc menu. Compatible mods appear in a paged list and receive their own native-style settings pages.

## v0.1.2

- Required and optional consumer mods now register correctly regardless of whether they load before or after the framework.
- Registration remains event-driven with no polling or timers.

## Features

- One shared Esc-menu entry instead of every mod injecting another button.
- Separate namespaced page and saved values for every compatible mod.
- Boolean, integer, decimal, enum, text, and section controls.
- Apply, Restore Defaults, Back, and pagination.
- Automatic framework UI localization for all 17 Palworld interface languages.
- Explicit event, consumer-mod restart, and game-restart Apply modes.
- Invalid registrations are isolated without blocking valid mods.
- No per-frame callback, actor scan, recurring timer, or background settings poll.

The framework has no gameplay settings by itself. The list is empty until another installed mod registers a compatible schema.

## Documentation for mod authors

Complete API and integration guide:

https://github.com/Elvlin/Mod-Options-Framework/blob/main/DEVELOPER_API.md

Source repository:

https://github.com/Elvlin/Mod-Options-Framework

## Requirements

- Palworld revision 100619 or newer.
- UE4SS Experimental (Palworld).
- A compatible consumer mod.

Enable this framework before consumer mods and restart Palworld after changing the Mod Manager selection.

## For mod authors

The Workshop package includes:

- `DEVELOPER_API.md`
- `DeveloperSDK/PalModOptionsClient.lua`
- `DeveloperSDK/pmo_json.lua`

Consumer mods may use the framework as either a required or optional integration. They copy the two small SDK files, register a declarative settings schema, and read Apply generations from events they already own; the SDK creates no poll.

Mod Options Framework is UI and local settings transport only. Multiplayer consumers must perform their own server-side validation, permissions, and replication.

## Mod type

UE4SS Lua framework. It is not a PAK, LogicMod, or PalSchema mod.

## Compatibility

Windows client and Windows dedicated server package rules are included. Linux dedicated servers are not supported by the required UE4SS build.

Workshop item: 3771664251
