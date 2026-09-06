Mod Options Framework is a reusable in-game configuration framework for Palworld UE4SS mods.

It adds one **Mod Options** entry to Palworld's existing Esc menu. Compatible mods appear in a paged list and receive their own native-style settings pages.

## v0.1.16

- Fixed the menu and compatible mod translations remaining in English.
- Fixed installation of the activation file required by UE4SS.
- Existing installations update when Palworld restarts after downloading this version.

## v0.1.15

- Fixed the Mod Options button sometimes not appearing after startup.
- Fixed the button becoming unresponsive after some map transitions.
- Recovery remains event-driven with no polling or consumer-mod changes.

## v0.1.14

- Centered Mod Options pages on the physical screen on ultrawide displays.
- Retained the full-screen native Options background introduced in v0.1.13.
- Preserved the existing 16:9 and 16:10 layout with no consumer-mod changes.

## v0.1.13

- Fixed the native Options background not filling ultrawide screens.
- Kept the framework page and all controls in their original positions.

## v0.1.12

- Removed the v0.1.11 menu-content slot mirroring change.
- Restored the framework page and all controls to their original layout.

## v0.1.10

- Fixed numeric/text colors failing before they reached the editable widget.
- Default input values now receive the intended pure-black foreground.
- Native input backgrounds remain unchanged.
- The Mod Options entry now repairs itself if Palworld rebuilds or detaches its
  cached Esc-menu widgets.
- Menu reconstruction checks work through the menu lifecycle regardless of
  keyboard binding or controller input.
- Exhausted menu-injection retries now produce a UE4SS diagnostic.

## v0.1.8

- Numeric and text input values now use pure-black text by default.
- The native input background remains unchanged.
- Custom consumer colors still override the default when supplied.

## v0.1.7

- Mod authors may optionally customize page text and editable-field colors.
- Existing integrations keep the current native colors unless they opt in.
- Input text/background pairs are validated for readable contrast across
  normal, focused, and read-only states.

## v0.1.6

- Corrected the Workshop dependency identifier to `UE4SSExperimentalPW`.
- Updated the developer examples so consumer mods do not trigger a false
  missing-UE4SS warning.

## v0.1.5

- Consumer mods can now display concise explanatory text beneath individual
  option labels.
- Options without help text keep their previous layout.
- Description rendering does not change settings storage, Apply behavior,
  startup synchronization, or gameplay logic.

## Features

- One shared Esc-menu entry instead of every mod injecting another button.
- Separate namespaced page and saved values for every compatible mod.
- Boolean, integer, decimal, enum, keybind, text, and section controls.
- Optional per-option explanatory text with localization fallback.
- Optional per-mod and per-option text/input colors with safe defaults.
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

Consumer mods may use the framework as either a required or optional integration. They copy the two small SDK files, register a declarative settings schema, and read Apply generations from events they already own; the SDK creates no recurring or permanent poll.

Mod Options Framework is UI and local settings transport only. Multiplayer consumers must perform their own server-side validation, permissions, and replication.

## Mod type

UE4SS Lua framework. It is not a PAK, LogicMod, or PalSchema mod.

## Compatibility

Windows client and Windows dedicated server package rules are included. Linux dedicated servers are not supported by the required UE4SS build.

Workshop item: 3771664251
