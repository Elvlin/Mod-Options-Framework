# Changelog

## Unreleased

- Added the optional `offer_restart` schema flag: after an Apply that needs a
  game restart, a **Save & restart game** button saves through Palworld's own
  Return to Title, quits once the title map has loaded, and relaunches through
  Steam (**Save & quit game** on non-Steam installs).
- The button is never automatic, disappears when a change is staged, and the
  request expires if the title screen never arrives. No polling was added.
- Added `pmo_restart.lua` (pure helpers), `tests/restart_spec.lua`, and five
  new framework strings in all 17 locales.

## 0.1.16

- Fixed framework chrome and consumer localization maps falling back to English
  when UE4SS returns `GetCurrentLanguage()` as reflected FString userdata.
- Fixed Workshop activation-file deployment by installing a complete runtime
  directory containing both `Scripts` and `enabled.txt`; the loader skipped
  the previous standalone file target.
- Bumped the package version so existing v0.1.15 installations receive these
  fixes when Palworld next deploys the updated Workshop package.

## 0.1.15

- Fixed the Mod Options button sometimes never appearing after startup by
  registering the existing Esc-menu construction recovery hook immediately.
- Fixed an injected button becoming unresponsive after a map transition by
  retaining its live menu state until Palworld actually destroys that menu.
- Kept recovery event-driven with no polling, object scan, or consumer changes.

## 0.1.14

- Centered Mod Options pages on ultrawide displays by mirroring Palworld's
  native centered menu-content slot.
- Kept the v0.1.13 full-viewport ultrawide background and preserved the
  existing full-fill page layout at 16:9, 16:10, and narrower aspect ratios.
- Compatible consumer mods require no changes, and no polling was added.

## 0.1.13

- Fixed the native Options background not filling ultrawide screens.
- Kept the framework page and all controls in their original positions.

## 0.1.12

- Removed the v0.1.11 menu-content slot mirroring change.
- Restored the framework page and all controls to their original layout.

## 0.1.10

- Fixed default and consumer input colors failing at runtime because the
  framework attempted to call an unavailable Lua `FLinearColor` constructor.
- Colors now use UE4SS's supported struct-table argument form, allowing pure
  black input text to reach the actual editable widget.
- Native input backgrounds remain unchanged unless a consumer overrides them.
- The Esc-menu entry now validates its cached widgets whenever the menu is
  constructed and automatically reinjects if Palworld rebuilt or detached them.
- Exhausting the bounded menu-injection retries now emits a diagnostic instead
  of failing silently.
- Menu lifecycle hooks install before child-widget readiness checks, allowing a
  later menu construction to recover after the initial retry budget expires.

## 0.1.8

- Editable numeric and text fields now use pure-black text by default in
  normal, focused, and read-only states.
- Default input backgrounds remain unchanged.
- Consumer-defined text/background pairs continue to override the defaults.

## 0.1.7

- Added optional schema-level and per-option `appearance` colors for framework
  page/button text plus editable-field text and backgrounds.
- Existing consumer mods retain the native framework defaults unless they opt
  in to custom colors.
- Custom editable-field colors must be paired `#RRGGBB` values with at least
  4.5:1 contrast and apply consistently to normal, focused, and read-only text.

## 0.1.6

- Corrected the Workshop dependency identifier to the installed package name
  `UE4SSExperimentalPW`.
- Updated required and optional consumer examples to use the same exact
  dependency identifier.

## 0.1.5

- Option-level `description` and localized `descriptions` text now appears
  directly beneath the corresponding option label.
- Rows without help text retain their previous label position and layout.
- Descriptions wrap inside the label column and do not change stored values,
  Apply behavior, or consumer gameplay logic.

## 0.1.4

- Added `register_when_ready()` to the consumer SDK so saved values are applied
  after a consumer loads before the framework.
- Uses five sequential one-shot game-thread checks over a finite startup window;
  it adds no tick hook, actor scan, or permanent settings poll.
- Rejects synchronous retained hot-reload state; a replacement session is
  accepted immediately, while an unchanged session is quarantined for the full
  3.85-second startup window.
- Adds one bounded recovery check when a Session changes during final
  registration.
- Guarantees one completion callback for every call with a valid callback,
  including invalid-schema and duplicate-registration errors.
- Publishes the framework session only after the configuration directory and
  session registry are ready, preventing consumers from observing partial
  startup state.

## 0.1.3

- Added a real click-then-press `keybind` control instead of representing
  keyboard bindings as long cycling enums.
- Added Escape cancellation and localized key-capture prompts.
- Added the event-only `capture_active()` consumer guard so selecting a key
  cannot also trigger the configured gameplay action.

## 0.1.2

- Added one-time pending registration so required and optional consumer mods
  appear regardless of whether they load before or after the framework.
- Pending schemas are consumed and cleared without polling or timers.

## 0.1.1

- Added optional cross-field constraints for related settings.
- Added one-time `initial_values` seeds without changing Restore Defaults.
- Added Pal Size Surgery and Pal Size Surgery - Passive consumer integration.

## 0.1.0

- Added one native-style Esc-menu **Mod Options** entry.
- Added a paged compatible-mod registry.
- Added section, boolean, integer, number, enum, and text controls.
- Added namespaced validation, defaults, atomic local storage, and Apply generations.
- Added automatic framework localization for all 17 Palworld interface locales.
- Added event, consumer-mod restart, and game-restart Apply modes.
- Added the consumer SDK, complete API reference, and example mod.
- Added map-travel/reconnect lifecycle cleanup with no recurring poll.
