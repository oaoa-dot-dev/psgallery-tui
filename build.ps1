# build.ps1
# Main build script for TUI Toolkit utilities

param(
    [string]$Tool = "All"
)

$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path

Write-Output "--- Starting Build Process ---"

# 1. Run automated tests
Write-Output "Running tests..."
$oldErrorCount = $Error.Count
& (Join-Path $scriptPath "test-eventvwr.ps1")
if ($Error.Count -gt $oldErrorCount) {
    Write-Error "Tests failed! Aborting build."
    exit 1
}

# 2. Run bundling script
Write-Output "Bundling application files for: $Tool..."
$oldErrorCount = $Error.Count
& (Join-Path $scriptPath "Bundle-App.ps1") -ToolName $Tool
if ($Error.Count -gt $oldErrorCount) {
    Write-Error "Bundling failed!"
    exit 1
}

Write-Output "--- Build Completed Successfully ---"
