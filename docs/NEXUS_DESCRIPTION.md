# Short description

Adds one shared Mod Options menu to Palworld. Compatible UE4SS mods receive localized settings pages with saved values and no duplicate Esc-menu buttons.

# Description

**Mod Options Framework** is a reusable in-game configuration framework for
Palworld UE4SS mods.

It adds one **Mod Options** entry to Palworld's Esc menu. Compatible mods receive
their own native-style settings pages with separate saved values.

## Features

- One shared Mod Options entry.
- Screen-centered Mod Options pages and full native background coverage on
  ultrawide displays.
- Separate namespaced settings page for every compatible mod.
- Boolean, integer, decimal, enum, click-to-capture keybind, text, and section controls.
- Pure-black editable-field text by default with native backgrounds unchanged.
- Optional per-mod and per-option text/input colors.
- Apply, Restore Defaults, Back, and pagination.
- Automatic support for all 17 Palworld interface languages.
- Live Apply, consumer-mod restart, and game-restart modes.
- Invalid registrations cannot block valid mods.
- No per-frame callback, actor scan, recurring timer, or settings poll.

## Important

This framework has no gameplay settings by itself. A mod appears in the list
only when it supports Mod Options Framework.

## Requirements

- Palworld revision 100619 or newer.
- UE4SS Experimental for Palworld.
- At least one compatible consumer mod.

## Installation

Install the archive with a compatible Palworld mod manager, or extract it to:

```text
Pal/Binaries/Win64/ue4ss/Mods/PalModOptions/
```

Enable the framework, restart Palworld, enter a world, and select
**Esc > Mod Options**.

## Documentation for mod authors

Complete API, schema reference, required/optional integration patterns, Apply
modes, persistence, localization, multiplayer rules, and performance guidance:

https://github.com/Elvlin/Mod-Options-Framework/blob/main/DEVELOPER_API.md

Source code:

https://github.com/Elvlin/Mod-Options-Framework

## Multiplayer

Install the framework on the server and every client when a multiplayer
consumer mod uses shared configurable settings. Each consumer remains
responsible for server authority, validation, permissions, and replication.

## Mod type

UE4SS Lua framework. This is not a PAK, LogicMod, or PalSchema mod.

**Current version:** 0.1.14

**Author:** Elv原则
