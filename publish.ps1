# publish.ps1
# Increments version, runs tests, bundles, and publishes TUI tool(s) to PowerShell Gallery

param(
    [string]$Tool = "All"
)

$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path

Write-Output "--- Starting Publication Workflow ---"

# 1. Resolve which scripts to publish
$allTools = @("EventViewerTUI", "RecMonTUI", "DeviceManagerTUI", "DevicesPrintersTUI", "ProgramsFeaturesTUI", "ServicesTUI", "MSInfo32TUI")
$publishTargets = @()

if ($Tool -eq "All" -or [string]::IsNullOrEmpty($Tool)) {
    $publishTargets = $allTools
} else {
    # Allow matching with or without the TUI suffix
    $matched = $allTools | Where-Object { $_ -eq $Tool -or $_ -eq ($Tool + "TUI") -or ($_ -replace 'TUI$', '') -eq $Tool }
    if (-not $matched) {
        Write-Error "Unknown tool: $Tool"
        exit 1
    }
    $publishTargets = @($matched)
}

# 2. Increment version for each target tool and store old versions for rollback
$oldVersions = @{}
$newVersions = @{}

foreach ($target in $publishTargets) {
    $vFile = Join-Path $scriptPath "$target.version.txt"
    if (Test-Path $vFile) {
        $version = (Get-Content $vFile -Raw).Trim()
    } else {
        $fallbackFile = Join-Path $scriptPath "version.txt"
        if (Test-Path $fallbackFile) {
            $version = (Get-Content $fallbackFile -Raw).Trim()
        } else {
            $version = "1.0.0"
        }
    }
    
    # Parse and increment patch version
    if ($version -match '^(\d+)\.(\d+)\.(\d+)$') {
        $major = [int]$Matches[1]
        $minor = [int]$Matches[2]
        $patch = [int]$Matches[3]
        $oldV = "$major.$minor.$patch"
        $patch++
        $newV = "$major.$minor.$patch"
    } else {
        $oldV = "1.0.0"
        $newV = "1.0.1"
    }
    
    $oldVersions[$target] = $oldV
    $newVersions[$target] = $newV
    
    Write-Output "Incrementing version for $target from $oldV to $newV..."
    Set-Content $vFile $newV -Encoding utf8
}

# 3. Run build script (runs tests and rebuilds the bundled scripts with the new version)
Write-Output "Running build process for: $Tool..."
$oldErrorCount = $Error.Count
& (Join-Path $scriptPath "build.ps1") -Tool $Tool

if ($Error.Count -gt $oldErrorCount -or !$?) {
    Write-Warning "Build failed! Reverting tool versions back."
    foreach ($target in $publishTargets) {
        $vFile = Join-Path $scriptPath "$target.version.txt"
        Set-Content $vFile $oldVersions[$target] -Encoding utf8
    }
    exit 1
}

# 4. Check for API key in environment variable
$apiKey = $env:PSGALLERY_API_KEY
if ([string]::IsNullOrEmpty($apiKey)) {
    Write-Error "PSGALLERY_API_KEY environment variable is not set! Publication aborted."
    Write-Output "Please set it in your current terminal session first:"
    Write-Output "  `$env:PSGALLERY_API_KEY = 'your-nu-get-api-key'"
    Write-Warning "Reverting tool versions back."
    foreach ($target in $publishTargets) {
        $vFile = Join-Path $scriptPath "$target.version.txt"
        Set-Content $vFile $oldVersions[$target] -Encoding utf8
    }
    exit 1
}

# 5. Publish to PowerShell Gallery
foreach ($target in $publishTargets) {
    $bundledScript = Join-Path $scriptPath "$target.ps1"
    if (-not (Test-Path $bundledScript)) {
        Write-Error "Bundled file not found: $bundledScript"
        continue
    }
    
    $newVersion = $newVersions[$target]
    Write-Output "Publishing $target version $newVersion to the PowerShell Gallery..."
    try {
        Publish-Script -Path $bundledScript -NuGetApiKey $apiKey -ErrorAction Stop
        Write-Output "----------------------------------------------------------------------"
        Write-Output "SUCCESS: $target v$newVersion published successfully!"
        Write-Output "Users can now install it using: Install-Script -Name $target"
        Write-Output "----------------------------------------------------------------------"
    } catch {
        Write-Error "Failed to publish ${target}: $_"
        Write-Warning "Reverting tool versions back."
        foreach ($rollbackTarget in $publishTargets) {
            $vFile = Join-Path $scriptPath "$rollbackTarget.version.txt"
            Set-Content $vFile $oldVersions[$rollbackTarget] -Encoding utf8
        }
        exit 1
    }
}
