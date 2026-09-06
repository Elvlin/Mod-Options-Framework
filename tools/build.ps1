[CmdletBinding()]
param(
    [string]$Version = "0.1.16",
    [string]$WorkshopPath = ""
)

$ErrorActionPreference = "Stop"
$projectRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot ".."))
$sourceRoot = Join-Path $projectRoot "source"
$packageRoot = Join-Path $projectRoot "package"
$stageRoot = Join-Path $projectRoot ".build\PalModOptions"
$distRoot = Join-Path $projectRoot "dist"
$expandedPackage = Join-Path $distRoot "PalModOptions"
$archivePath = Join-Path $distRoot "PalModOptions-v$Version.zip"
$manifestPath = Join-Path $distRoot "pal-mod-options-manifest.json"
$thumbnailSource = Join-Path $packageRoot "thumbnail.png"
$expectedWorkshopId = "3771664251"
$lockedAuthor = "Elv" + [char]0x539F + [char]0x5219

$projectPrefix = $projectRoot.TrimEnd('\') + '\'
function Assert-ProjectChild([string]$Path) {
    $full = [System.IO.Path]::GetFullPath($Path)
    if (-not $full.StartsWith(
        $projectPrefix,
        [System.StringComparison]::OrdinalIgnoreCase
    )) {
        throw "Refusing to modify a path outside the framework project: $full"
    }
    return $full
}

function Remove-ProjectPath([string]$Path) {
    $safe = Assert-ProjectChild $Path
    if (Test-Path -LiteralPath $safe) {
        Remove-Item -LiteralPath $safe -Recurse -Force
    }
}

function Copy-FrameworkFile(
    [string]$Source,
    [string]$Destination
) {
    $parent = Split-Path -Parent $Destination
    if (-not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    Copy-Item -LiteralPath $Source -Destination $Destination -Force
}

$infoPath = Join-Path $packageRoot "Info.json"
$requiredSourceFiles = @($infoPath, $thumbnailSource)
foreach ($requiredSourceFile in $requiredSourceFiles) {
    if (-not (Test-Path -LiteralPath $requiredSourceFile -PathType Leaf)) {
        throw "Missing framework package source: $requiredSourceFile"
    }
}
$info = Get-Content -LiteralPath $infoPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ($info.Version -ne $Version) {
    throw "Info.json version $($info.Version) does not match build version $Version."
}
if ($info.PackageName -ne "PalModOptions" -or $info.ModName -ne "Mod Options Framework") {
    throw "Info.json does not identify Mod Options Framework."
}
if ($info.Author -ne $lockedAuthor) {
    throw "Author identity does not match the locked release identity."
}

Remove-ProjectPath $stageRoot
Remove-ProjectPath $expandedPackage
Remove-ProjectPath $archivePath
Remove-ProjectPath $manifestPath

New-Item -ItemType Directory -Path $stageRoot -Force | Out-Null
New-Item -ItemType Directory -Path $distRoot -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $sourceRoot "Scripts") -Destination $stageRoot -Recurse
Copy-Item -LiteralPath (Join-Path $sourceRoot "enabled.txt") -Destination $stageRoot
Copy-Item -LiteralPath $stageRoot -Destination $expandedPackage -Recurse
Compress-Archive `
    -Path (Join-Path $stageRoot "*") `
    -DestinationPath $archivePath `
    -CompressionLevel Optimal

$manifestFiles = Get-ChildItem -LiteralPath $expandedPackage -Recurse -File |
    Sort-Object FullName |
    ForEach-Object {
        [ordered]@{
            Path = $_.FullName.Substring($expandedPackage.Length + 1).Replace('\', '/')
            Size = $_.Length
            SHA256 = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash
        }
    }
$manifest = [ordered]@{
    Package = "PalModOptions"
    Version = $Version
    WorkshopId = $expectedWorkshopId
    GeneratedUtc = (Get-Date).ToUniversalTime().ToString("o")
    Files = @($manifestFiles)
} | ConvertTo-Json -Depth 8
[System.IO.File]::WriteAllText(
    $manifestPath,
    $manifest,
    [System.Text.UTF8Encoding]::new($false)
)

if ($WorkshopPath -ne "") {
    $workshopRoot = [System.IO.Path]::GetFullPath($WorkshopPath)
    if (-not (Test-Path -LiteralPath $workshopRoot -PathType Container)) {
        throw "Workshop creator folder does not exist: $workshopRoot"
    }
    $workshopJsonPath = Join-Path $workshopRoot ".workshop.json"
    $thumbnailPath = Join-Path $workshopRoot "thumbnail.png"
    if (-not (Test-Path -LiteralPath $workshopJsonPath -PathType Leaf)) {
        throw "Workshop creator metadata is missing: $workshopJsonPath"
    }
    if (-not (Test-Path -LiteralPath $thumbnailPath -PathType Leaf)) {
        throw "Workshop thumbnail is missing: $thumbnailPath"
    }
    $workshop = Get-Content -LiteralPath $workshopJsonPath -Raw -Encoding UTF8 |
        ConvertFrom-Json
    if ([string]$workshop.publishedfileid -ne $expectedWorkshopId) {
        throw "Refusing to stage a different Workshop item: $($workshop.publishedfileid)"
    }

    $ownedPaths = @(
        "Runtime",
        "Scripts",
        "DeveloperSDK",
        "Examples",
        "Info.json",
        "enabled.txt",
        "description.md",
        "WORKSHOP_DESCRIPTION.md",
        "README.md",
        "DEVELOPER_API.md",
        "CHANGELOG.md",
        "LICENSE"
    )
    foreach ($relativePath in $ownedPaths) {
        $target = Join-Path $workshopRoot $relativePath
        $targetFull = [System.IO.Path]::GetFullPath($target)
        $workshopPrefix = $workshopRoot.TrimEnd('\') + '\'
        if (-not $targetFull.StartsWith(
            $workshopPrefix,
            [System.StringComparison]::OrdinalIgnoreCase
        )) {
            throw "Refusing to modify a path outside the Workshop item: $targetFull"
        }
        if (Test-Path -LiteralPath $targetFull) {
            Remove-Item -LiteralPath $targetFull -Recurse -Force
        }
    }

    # The loader enumerates directory targets; an individual enabled.txt target
    # is skipped. The trailing slash installs Runtime's contents at the mod root.
    Copy-Item -LiteralPath $stageRoot `
        -Destination (Join-Path $workshopRoot "Runtime") -Recurse
    Copy-FrameworkFile $infoPath (Join-Path $workshopRoot "Info.json")
    Copy-FrameworkFile $thumbnailSource (Join-Path $workshopRoot "thumbnail.png")
    Copy-FrameworkFile `
        (Join-Path $projectRoot "README.md") `
        (Join-Path $workshopRoot "README.md")
    Copy-FrameworkFile `
        (Join-Path $projectRoot "DEVELOPER_API.md") `
        (Join-Path $workshopRoot "DEVELOPER_API.md")
    Copy-FrameworkFile `
        (Join-Path $projectRoot "CHANGELOG.md") `
        (Join-Path $workshopRoot "CHANGELOG.md")
    Copy-FrameworkFile `
        (Join-Path $projectRoot "LICENSE") `
        (Join-Path $workshopRoot "LICENSE")
    Copy-FrameworkFile `
        (Join-Path $projectRoot "docs\WORKSHOP_DESCRIPTION.md") `
        (Join-Path $workshopRoot "WORKSHOP_DESCRIPTION.md")
    Copy-FrameworkFile `
        (Join-Path $projectRoot "docs\WORKSHOP_DESCRIPTION.md") `
        (Join-Path $workshopRoot "description.md")

    $sdkRoot = Join-Path $workshopRoot "DeveloperSDK"
    Copy-FrameworkFile `
        (Join-Path $projectRoot "sdk\PalModOptionsClient.lua") `
        (Join-Path $sdkRoot "PalModOptionsClient.lua")
    Copy-FrameworkFile `
        (Join-Path $sourceRoot "Scripts\pmo_json.lua") `
        (Join-Path $sdkRoot "pmo_json.lua")

    Write-Output "Staged Workshop item $expectedWorkshopId at $workshopRoot"
}

Write-Output "Built expanded runtime: $expandedPackage"
Write-Output "Built runtime archive: $archivePath"
Write-Output "Built SHA-256 manifest: $manifestPath"
