[CmdletBinding()]
param(
    [string]$Version = "0.1.16",
    [string]$WorkshopPath = ""
)

$ErrorActionPreference = "Stop"
$projectRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot ".."))
$sourceRoot = Join-Path $projectRoot "source"
$runtimeRoot = Join-Path $projectRoot "dist\PalModOptions"
$archivePath = Join-Path $projectRoot "dist\PalModOptions-v$Version.zip"
$manifestPath = Join-Path $projectRoot "dist\pal-mod-options-manifest.json"
$infoPath = Join-Path $projectRoot "package\Info.json"
$thumbnailSource = Join-Path $projectRoot "package\thumbnail.png"
$expectedWorkshopId = "3771664251"
$lockedAuthor = "Elv" + [char]0x539F + [char]0x5219

function Assert-Contains(
    [string]$Text,
    [string]$Needle,
    [string]$Message
) {
    if (-not $Text.Contains($Needle)) {
        throw $Message
    }
}

$required = @(
    (Join-Path $sourceRoot "Scripts\main.lua"),
    (Join-Path $sourceRoot "Scripts\localization.lua"),
    (Join-Path $sourceRoot "Scripts\pmo_json.lua"),
    (Join-Path $sourceRoot "Scripts\pmo_restart.lua"),
    (Join-Path $sourceRoot "Scripts\config\README.txt"),
    (Join-Path $sourceRoot "enabled.txt"),
    (Join-Path $projectRoot "sdk\PalModOptionsClient.lua"),
    (Join-Path $projectRoot "README.md"),
    (Join-Path $projectRoot "DEVELOPER_API.md"),
    (Join-Path $projectRoot "docs\WORKSHOP_DESCRIPTION.md"),
    $infoPath,
    $thumbnailSource,
    $archivePath,
    $manifestPath
)
foreach ($path in $required) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Missing framework artifact: $path"
    }
}

$info = Get-Content -LiteralPath $infoPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ($info.ModName -ne "Mod Options Framework" `
    -or $info.PackageName -ne "PalModOptions" `
    -or $info.Version -ne $Version `
    -or $info.MinRevision -ne 100619) {
    throw "Framework metadata identity, version, or minimum revision is incorrect."
}
if ($info.Author -ne $lockedAuthor) {
    throw "Framework author does not match the locked release identity."
}
if ((@($info.Dependencies) -join ",") -ne "UE4SSExperimentalPW") {
    throw "Framework dependencies must contain only UE4SSExperimentalPW."
}
if (@($info.InstallRule).Count -ne 2) {
    throw "Framework must provide one client and one server Lua install rule."
}
foreach ($rule in @($info.InstallRule)) {
    if ($rule.Type -ne "Lua" `
        -or (@($rule.Targets) -join ",") -ne "./Runtime/") {
        throw "Unexpected framework install rule."
    }
}

$expectedRuntimeEntries = @(
    "Scripts/config/README.txt",
    "Scripts/localization.lua",
    "Scripts/main.lua",
    "Scripts/pmo_json.lua",
    "Scripts/pmo_restart.lua",
    "enabled.txt"
) | Sort-Object
$runtimePrefix = $runtimeRoot.TrimEnd('\') + '\'
$actualRuntimeEntries = Get-ChildItem -LiteralPath $runtimeRoot -Recurse -File -Force |
    ForEach-Object {
        $_.FullName.Substring($runtimePrefix.Length).Replace('\', '/')
    } |
    Sort-Object
if (($expectedRuntimeEntries -join ",") -ne ($actualRuntimeEntries -join ",")) {
    throw "Expanded runtime has unexpected files: $($actualRuntimeEntries -join ', ')"
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [System.IO.Compression.ZipFile]::OpenRead($archivePath)
try {
    $archiveEntries = @(
        $archive.Entries |
            Where-Object { $_.Name -ne "" } |
            ForEach-Object { $_.FullName.Replace('\', '/') } |
            Sort-Object
    )
    if (($expectedRuntimeEntries -join ",") -ne ($archiveEntries -join ",")) {
        throw "Runtime ZIP differs from the expanded runtime: $($archiveEntries -join ', ')"
    }
} finally {
    $archive.Dispose()
}

$luaFiles = @(
    (Join-Path $sourceRoot "Scripts\main.lua"),
    (Join-Path $sourceRoot "Scripts\localization.lua"),
    (Join-Path $sourceRoot "Scripts\pmo_json.lua"),
    (Join-Path $sourceRoot "Scripts\pmo_restart.lua"),
    (Join-Path $projectRoot "sdk\PalModOptionsClient.lua")
)
foreach ($luaPath in $luaFiles) {
    & npx --yes luaparse@0.3.1 --scope $luaPath | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "Lua parse failed: $luaPath"
    }
}

Push-Location (Join-Path $projectRoot "tests")
try {
    foreach ($spec in @(
        "json_spec.lua",
        "sdk_spec.lua",
        "sdk_startup_spec.lua",
        "localization_spec.lua",
        "restart_spec.lua"
    )) {
        $specOutput = @(& npx --yes --package=fengari-node-cli fengari $spec 2>&1)
        $specOutput | Write-Output
        if ($LASTEXITCODE -ne 0 `
            -or (($specOutput | Out-String) -match "stack traceback|node\.exe :")) {
            throw "$spec failed with exit $LASTEXITCODE."
        }
    }
} finally {
    Pop-Location
}

$main = Get-Content -LiteralPath (Join-Path $sourceRoot "Scripts\main.lua") `
    -Raw -Encoding UTF8
$localization = Get-Content -LiteralPath `
    (Join-Path $sourceRoot "Scripts\localization.lua") -Raw -Encoding UTF8
$sdk = Get-Content -LiteralPath (Join-Path $projectRoot "sdk\PalModOptionsClient.lua") `
    -Raw -Encoding UTF8
$developerDocs = Get-Content -LiteralPath (Join-Path $projectRoot "DEVELOPER_API.md") `
    -Raw -Encoding UTF8
$readme = Get-Content -LiteralPath (Join-Path $projectRoot "README.md") `
    -Raw -Encoding UTF8

if (($main | Select-String -Pattern "NotifyOnNewObject\(" -AllMatches).Matches.Count -ne 1) {
    throw "The framework must own exactly one new-object notification."
}
if ($main.Contains("LoopAsync(") -or $main.Contains("ForEachUObject(") `
    -or $sdk.Contains("LoopAsync(") -or $sdk.Contains("ForEachUObject(")) {
    throw "The framework and SDK must not poll or scan actors."
}
Assert-Contains $main 'attempt < 4' "Menu injection retry is not bounded."
Assert-Contains $main 'RegisterLoadMapPreHook' "Map lifecycle cleanup is missing."
Assert-Contains $main 'local function install_construct_hook()' `
    "Startup menu-construction recovery is missing."
Assert-Contains $main 'install_capture_bindings()' `
    "Key-capture setup is missing."
$startupConstructHook = $main.LastIndexOf('install_construct_hook()')
$newObjectNotification = $main.LastIndexOf('NotifyOnNewObject(PMO.esc_menu_class')
if ($startupConstructHook -lt 0 -or $newObjectNotification -lt 0 `
    -or $startupConstructHook -gt $newObjectNotification) {
    throw "The menu-construction recovery hook must install during framework startup."
}
$loadMapStart = $main.IndexOf('RegisterLoadMapPreHook(function()')
$loadMapEnd = $main.IndexOf('end)', $loadMapStart)
if ($loadMapStart -lt 0 -or $loadMapEnd -lt $loadMapStart) {
    throw "Map lifecycle cleanup block is malformed."
}
$loadMapBlock = $main.Substring($loadMapStart, $loadMapEnd - $loadMapStart)
if ($loadMapBlock.Contains('PMO.states = {}')) {
    throw "Map loading must not orphan an injected button by erasing its live state."
}
Assert-Contains $main 'local function menu_state_healthy' `
    "Menu injection health validation is missing."
Assert-Contains $main 'panel_contains(state.first_group, state.entry_button)' `
    "Menu entry attachment validation is missing."
Assert-Contains $main 'panel_contains(state.root, state.page)' `
    "Mod Options page attachment validation is missing."
Assert-Contains $main 'retire_menu_state(existing)' `
    "Stale menu-state cleanup is missing."
Assert-Contains $main 'Menu injection failed after 5 attempts' `
    "Menu injection retry exhaustion is not logged."
if ($main.Contains('if address ~= nil and PMO.states[address] == nil then')) {
    throw "Menu construction must health-check cached injection state."
}
$injectStart = $main.IndexOf('local function inject(menu)')
$hookInstall = $main.IndexOf('if not install_hooks() then', $injectStart)
$widgetLookup = $main.IndexOf('local first_group = find_widget', $injectStart)
if ($injectStart -lt 0 -or $hookInstall -lt $injectStart `
    -or $widgetLookup -lt $injectStart -or $hookInstall -gt $widgetLookup) {
    throw "Menu lifecycle hooks must install before child-widget readiness checks."
}
Assert-Contains $main 'type(RestartMod) == "function"' "restart_mod support is missing."
Assert-Contains $main '"boolean"' "Boolean controls are missing."
Assert-Contains $main '"integer"' "Integer controls are missing."
Assert-Contains $main '"number"' "Number controls are missing."
Assert-Contains $main '"enum"' "Enum controls are missing."
Assert-Contains $main '"keybind"' "Key-capture controls are missing."
Assert-Contains $main '"text"' "Text controls are missing."
Assert-Contains $main '"section"' "Section controls are missing."
Assert-Contains $main 'local function option_description(option)' `
    "Option-description localization is missing."
Assert-Contains $localization 'local function language_string(value)' `
    "Reflected language values are not normalized through a dedicated converter."
Assert-Contains $localization 'return value:ToString()' `
    "Reflected FString language values are not converted to native Lua strings."
if ($localization.Contains('language = tostring(language or "")')) {
    throw "Language normalization must not stringify reflected FString wrapper addresses."
}
Assert-Contains $main 'y + (help ~= "" and 0 or 10)' `
    "Rows without descriptions no longer preserve their original label position."
Assert-Contains $main 'option.appearance' `
    "Per-option appearance rendering is missing."
Assert-Contains $main 'local function normalize_appearance' `
    "Runtime appearance validation is missing."
Assert-Contains $main 'style.FocusedForegroundColor' `
    "Focused editable-field text color coverage is missing."
Assert-Contains $main 'style.ReadOnlyForegroundColor' `
    "Read-only editable-field text color coverage is missing."
Assert-Contains $main 'if background_color ~= nil then' `
    "Input background styling is no longer optional."
Assert-Contains $main 'apply_input_appearance(input, "#000000", nil)' `
    "Default editable-field text is not pure black across all states."
Assert-Contains $main 'local function add_canvas_like' `
    "Native menu-content layout mirroring is missing."
Assert-Contains $main 'slot:SetLayout(template_slot:GetLayout())' `
    "Framework page does not copy Palworld's menu-content slot layout."
Assert-Contains $main 'add_canvas_fill(root, state.background, 49)' `
    "Ultrawide background no longer fills the whole viewport."
$pageCreateStart = $main.IndexOf('state.page = construct_widget')
$pageCreateEnd = $main.IndexOf('state.text_template', $pageCreateStart)
if ($pageCreateStart -lt 0 -or $pageCreateEnd -le $pageCreateStart) {
    throw "Framework page-construction block is missing."
}
$pageCreateBlock = $main.Substring(
    $pageCreateStart,
    $pageCreateEnd - $pageCreateStart
)
Assert-Contains $pageCreateBlock 'if state.ultrawide then' `
    "Framework page layout is not selected by ultrawide state."
Assert-Contains $pageCreateBlock `
    'page_slot = add_canvas_like(root, state.page, menu_content, 50)' `
    "Ultrawide framework page is not centered on Palworld's content slot."
Assert-Contains $pageCreateBlock `
    'page_slot = add_canvas_fill(root, state.page, 50)' `
    "Standard-aspect framework page no longer preserves its full-fill layout."
Assert-Contains $main 'R = channels[1], G = channels[2], B = channels[3], A = 1.0' `
    "Linear colors are not passed through UE4SS's supported struct-table form."
if ($main.Contains('FLinearColor(')) {
    throw "Unsupported FLinearColor Lua constructor remains."
}
Assert-Contains $main 'style.BackgroundColor' `
    "Editable-field background color support is missing."
Assert-Contains $main '"button_text_color"' `
    "Native button text color support is missing."
Assert-Contains $main 'validate_constraints' "Cross-field constraint validation is missing."
Assert-Contains $main 'initial_values' "One-time initial-value support is missing."
Assert-Contains $sdk 'PalModOptions.V1.' "SDK namespace is missing."
Assert-Contains $sdk 'function client.register' "SDK registration API is missing."
Assert-Contains $sdk 'function client.register_when_ready' `
    "SDK cold-start registration resolver is missing."
Assert-Contains $sdk 'READY_RETRY_DELAYS_MS' `
    "SDK startup retry budget is missing."
Assert-Contains $sdk 'function client.sync' "SDK synchronization API is missing."
Assert-Contains $sdk 'function client.capture_active' "SDK key-capture guard API is missing."
Assert-Contains $sdk 'local function normalize_appearance' `
    "SDK appearance validation is missing."
Assert-Contains $sdk '4.5:1 contrast' `
    "SDK readable-input contrast validation is missing."
Assert-Contains $sdk 'PendingRegistry' "Load-order-safe pending registration is missing from the SDK."
Assert-Contains $main 'RegisterKeyBind(key_code' "Event-driven key capture is missing."
Assert-Contains $main 'i18n.text("press_key")' "Key-capture prompt is missing."
Assert-Contains $main 'cancel_key_capture(state)' "Escape key-capture cancellation is missing."
Assert-Contains $main 'PendingRegistry' "The framework does not consume pending registrations."
Assert-Contains $main 'shared_set(pending_key, "")' "Pending manifests are not cleared after consumption."
if ($main.IndexOf('shared_set(PMO.prefix .. "Session", "")') -lt 0 `
    -or $main.IndexOf('shared_set(PMO.prefix .. "ConfigDirectory", PMO.config_directory)') -lt 0 `
    -or $main.LastIndexOf('shared_set(PMO.prefix .. "Session", PMO.session)') `
        -lt $main.IndexOf('shared_set(PMO.prefix .. "ConfigDirectory", PMO.config_directory)')) {
    throw "Framework Session must be invalidated first and published after configuration readiness."
}
Assert-Contains $developerDocs '## 4. Option schema reference' `
    "Developer option schema reference is missing."
Assert-Contains $developerDocs '## 7. Multiplayer contract' `
    "Developer multiplayer contract is missing."
Assert-Contains $developerDocs '### Cross-field constraints' `
    "Developer constraint documentation is missing."
Assert-Contains $developerDocs '`initial_values`' `
    "Developer migration-seed documentation is missing."
Assert-Contains $developerDocs '`keybind`' `
    "Developer keybind documentation is missing."
Assert-Contains $developerDocs '`capture_active()`' `
    "Developer capture-guard documentation is missing."
Assert-Contains $developerDocs 'displayed beneath that option' `
    "Developer option-description rendering guidance is missing."
Assert-Contains $developerDocs '### Optional appearance colors' `
    "Developer appearance documentation is missing."
Assert-Contains $developerDocs 'omits `appearance` keeps' `
    "Developer appearance defaults are not documented."
Assert-Contains $developerDocs 'register_when_ready' `
    "Developer cold-start registration guidance is missing."
Assert-Contains $developerDocs 'No recurring or permanent polling' `
    "Developer performance guidance is missing."
Assert-Contains $readme 'all 17 Palworld interface locales' `
    "Player documentation does not disclose localization coverage."
Assert-Contains $readme '## Optional appearance' `
    "README does not expose optional consumer appearance support."
Assert-Contains $readme 'input_background_color' `
    "README appearance example is incomplete."

$forbiddenDataExecution = @("load" + "(", "loadstring" + "(", "dofile" + "(")
foreach ($needle in $forbiddenDataExecution) {
    if ($main.Contains($needle) `
        -or (Get-Content -LiteralPath (Join-Path $sourceRoot "Scripts\pmo_json.lua") `
            -Raw -Encoding UTF8).Contains($needle)) {
        throw "Executable manifest/data loading is forbidden: $needle"
    }
}

$manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 |
    ConvertFrom-Json
if ($manifest.Package -ne "PalModOptions" `
    -or $manifest.Version -ne $Version `
    -or [string]$manifest.WorkshopId -ne $expectedWorkshopId) {
    throw "Release manifest identity is incorrect."
}
foreach ($entry in @($manifest.Files)) {
    $path = Join-Path $runtimeRoot ($entry.Path.Replace('/', '\'))
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Manifest references a missing runtime file: $($entry.Path)"
    }
    $hash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
    if ($hash -ne $entry.SHA256 -or (Get-Item -LiteralPath $path).Length -ne $entry.Size) {
        throw "Manifest mismatch for $($entry.Path)"
    }
}

if ($WorkshopPath -ne "") {
    $workshopRoot = [System.IO.Path]::GetFullPath($WorkshopPath)
    $workshopJsonPath = Join-Path $workshopRoot ".workshop.json"
    $workshop = Get-Content -LiteralPath $workshopJsonPath -Raw -Encoding UTF8 |
        ConvertFrom-Json
    if ([string]$workshop.publishedfileid -ne $expectedWorkshopId) {
        throw "Staged Workshop item ID is incorrect."
    }
    $stagedInfo = Get-Content -LiteralPath (Join-Path $workshopRoot "Info.json") `
        -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($stagedInfo.PackageName -ne "PalModOptions" `
        -or $stagedInfo.Version -ne $Version `
        -or $stagedInfo.Author -ne $lockedAuthor) {
        throw "Staged Workshop metadata is incorrect."
    }
    $stagedRequired = @(
        ".workshop.json",
        "thumbnail.png",
        "Info.json",
        "Runtime\enabled.txt",
        "Runtime\Scripts\main.lua",
        "Runtime\Scripts\localization.lua",
        "Runtime\Scripts\pmo_json.lua",
        "README.md",
        "DEVELOPER_API.md",
        "WORKSHOP_DESCRIPTION.md",
        "description.md",
        "CHANGELOG.md",
        "LICENSE",
        "DeveloperSDK\PalModOptionsClient.lua",
        "DeveloperSDK\pmo_json.lua"
    )
    foreach ($relativePath in $stagedRequired) {
        if (-not (Test-Path -LiteralPath (Join-Path $workshopRoot $relativePath) `
            -PathType Leaf)) {
            throw "Staged Workshop file is missing: $relativePath"
        }
    }
    $nestedInfo = @(
        Get-ChildItem -LiteralPath $workshopRoot -Recurse -Filter "Info.json" -File |
            Where-Object {
                $_.FullName -ne (Join-Path $workshopRoot "Info.json")
            }
    )
    if ($nestedInfo.Count -ne 0) {
        throw "Workshop staging must not contain nested mod packages: $($nestedInfo.FullName -join ', ')"
    }
    # Resolve the actual directory payload, rather than checking for a marker
    # somewhere in the upload folder. Both client and server must deploy it.
    foreach ($rule in @($stagedInfo.InstallRule)) {
        if ($rule.Type -ne "Lua" -or (@($rule.Targets) -join ",") -ne "./Runtime/") {
            throw "Staged install rule must deploy the complete Runtime directory contents."
        }
        $payloadRoot = Join-Path $workshopRoot $rule.Targets[0]
        if (-not (Test-Path -LiteralPath $payloadRoot -PathType Container)) {
            throw "Install target must be a directory: $payloadRoot"
        }
        $payloadEntries = @(Get-ChildItem -LiteralPath $payloadRoot -File -Recurse -Force |
            ForEach-Object { [System.IO.Path]::GetRelativePath($payloadRoot, $_.FullName).Replace('\', '/') } |
            Sort-Object)
        if (($payloadEntries -join ",") -ne ($expectedRuntimeEntries -join ",")) {
            throw "Install target must contain exactly the runtime files, including enabled.txt."
        }
    }
    foreach ($relativePath in @(
        "Scripts\main.lua",
        "Scripts\localization.lua",
        "Scripts\pmo_json.lua",
        "enabled.txt"
    )) {
        $stagedHash = (Get-FileHash `
            -LiteralPath (Join-Path $workshopRoot "Runtime\$relativePath") `
            -Algorithm SHA256).Hash
        $sourceHash = (Get-FileHash `
            -LiteralPath (Join-Path $sourceRoot $relativePath) `
            -Algorithm SHA256).Hash
        if ($stagedHash -ne $sourceHash) {
            throw "Staged runtime differs from source: $relativePath"
        }
    }

    Add-Type -AssemblyName System.Drawing
    $thumbnail = [System.Drawing.Image]::FromFile(
        (Join-Path $workshopRoot "thumbnail.png")
    )
    try {
        if ($thumbnail.RawFormat.Guid `
            -ne [System.Drawing.Imaging.ImageFormat]::Png.Guid `
            -or $thumbnail.Width -ne $thumbnail.Height `
            -or $thumbnail.Width -lt 512) {
            throw "Workshop thumbnail must be a square PNG at least 512px wide."
        }
    } finally {
        $thumbnail.Dispose()
    }
    if ((Get-FileHash -LiteralPath (Join-Path $workshopRoot "thumbnail.png") `
            -Algorithm SHA256).Hash `
        -ne (Get-FileHash -LiteralPath $thumbnailSource -Algorithm SHA256).Hash) {
        throw "Staged Workshop thumbnail differs from package/thumbnail.png."
    }
}

Write-Output "Mod Options Framework v$Version verification passed."
