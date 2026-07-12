# Bundle-App.ps1
# Automates bundling TuiLibrary.psm1 and driver scripts into standalone files for PowerShell Gallery.

param(
    [string]$ToolName = "All"
)

$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path

# Configuration mapping for all tools in the toolkit
$toolConfigs = [ordered]@{
    "EventViewerTUI" = @{
        Driver      = "EventViewer.ps1"
        GUID        = "6ab35451-d419-4ba3-ab5f-40e94ffeb34e"
        Description = "A console TUI application for Windows Event Viewer log inspection."
        Synopsis    = "Provides a text user interface (TUI) inside the PowerShell console to inspect event logs."
    }
    "RecMonTUI" = @{
        Driver      = "RecMon.ps1"
        GUID        = "5b2a3cd0-8d4b-4c4f-9ef2-5bde600fa324"
        Description = "A console TUI application for real-time Resource Monitor performance telemetry."
        Synopsis    = "Provides a text user interface (TUI) inside the PowerShell console to monitor CPU, memory, disk, and network resources."
    }
    "DeviceManagerTUI" = @{
        Driver      = "DeviceManager.ps1"
        GUID        = "8c2a3921-9dfa-41e9-8a3a-bc12b84fa85c"
        Description = "A console TUI application for Windows Device Manager."
        Synopsis    = "Provides a text user interface (TUI) inside the PowerShell console to view and manage system devices, drivers, and hardware."
    }
    "DevicesPrintersTUI" = @{
        Driver      = "DevicesPrinters.ps1"
        GUID        = "a4d2c8fb-9b2f-410a-ba92-f04b1236ea2f"
        Description = "A console TUI application for Windows Devices and Printers."
        Synopsis    = "Provides a text user interface (TUI) inside the PowerShell console to view devices and printers for a selected user profile."
    }
    "ProgramsFeaturesTUI" = @{
        Driver      = "ProgramsFeatures.ps1"
        GUID        = "f2cbe678-024d-4b8a-92e1-778dfcbfa194"
        Description = "A console TUI application for Windows Programs and Features (Installed Apps)."
        Synopsis    = "Provides a text user interface (TUI) inside the PowerShell console to list, uninstall, or modify installed software."
    }
    "ServicesTUI" = @{
        Driver      = "Services.ps1"
        GUID        = "3dbf1245-8fe2-4bc2-89fa-c91823ab2efb"
        Description = "A console TUI application for Windows Services Manager."
        Synopsis    = "Provides a text user interface (TUI) inside the PowerShell console to monitor and manage Windows services."
    }
    "ExchangeMgmtTUI" = @{
        Driver      = "ExchangeMgmt.ps1"
        GUID        = "1c7d8123-5e9a-4712-ba2c-d5236f0ea3e2"
        Description = "A console TUI application for Exchange Online Management."
        Synopsis    = "Provides a text user interface (TUI) inside the PowerShell console to manage Exchange Online mailboxes and users."
    }
    "MSInfo32TUI" = @{
        Driver      = "MSInfo32.ps1"
        GUID        = "2e7a1b5d-ef3a-4db5-9e6b-0cf231ab42a3"
        Description = "A console TUI application for Windows System Information (MSInfo32)."
        Synopsis    = "Provides a text user interface (TUI) inside the PowerShell console to view hardware resources, components, and software environment."
    }
}

# Resolve target tools
$targets = @()
if ([string]::IsNullOrEmpty($ToolName) -or $ToolName -eq "All") {
    $targets = $toolConfigs.Keys
} else {
    # Allow matching with or without the TUI suffix
    $matched = $toolConfigs.Keys | Where-Object { $_ -eq $ToolName -or $_ -eq ($ToolName + "TUI") -or ($_ -replace 'TUI$', '') -eq $ToolName }
    if (-not $matched) {
        Write-Error "Unknown tool: $ToolName"
        exit 1
    }
    $targets = @($matched)
}

# Shared UI Library content
$uiContent = Get-Content (Join-Path $scriptPath "TuiLibrary.psm1") -Encoding utf8

# Remove Export-ModuleMember lines from the TUI library content
$filteredUiContent = [System.Collections.ArrayList]::new()
foreach ($line in $uiContent) {
    if ($line -like "*Export-ModuleMember*") {
        continue
    }
    $filteredUiContent.Add($line) | Out-Null
}
$uiContent = $filteredUiContent

# About Dialog content
$aboutContent = Get-Content (Join-Path $scriptPath "AboutDialog.ps1") -Encoding utf8

foreach ($target in $targets) {
    $config = $toolConfigs[$target]
    $driverFile = Join-Path $scriptPath $config.Driver
    $outputFile = Join-Path $scriptPath "$target.ps1"
    
    # Read tool-specific version, defaulting to 1.0.0 (or fallback to global version.txt)
    $vFile = Join-Path $scriptPath "$target.version.txt"
    if (Test-Path $vFile) {
        $targetVersion = (Get-Content $vFile -Raw).Trim()
    } else {
        $fallbackFile = Join-Path $scriptPath "version.txt"
        if (Test-Path $fallbackFile) {
            $targetVersion = (Get-Content $fallbackFile -Raw).Trim()
        } else {
            $targetVersion = "1.0.0"
        }
        Set-Content $vFile $targetVersion -Encoding utf8
    }
    
    Write-Output "Bundling $target application (v$targetVersion) into single file: $outputFile"
    
    if (-not (Test-Path $driverFile)) {
        Write-Error "Driver file not found: $driverFile"
        continue
    }
    
    $driverContent = Get-Content $driverFile -Encoding utf8
    
    # Remove the Import-Module lines, dot-sourcing of AboutDialog, and extract param() block
    $filteredDriver = [System.Collections.ArrayList]::new()
    $paramBlock = $null
    $inParam = $false
    $paramText = [System.Collections.ArrayList]::new()
    $hasExtractedParam = $false
    $seenCode = $false
    
    foreach ($line in $driverContent) {
        if ($line -like "*Import-Module*TuiLibrary.psm1*" -or $line -like "*Import-Module*EventViewerUI.psm1*" -or $line -like "*AboutDialog.ps1*") {
            # Skip importing/dot-sourcing since we are bundling them
            continue
        }
        
        $trimmed = $line.Trim()
        
        # Check for start of param block
        if (-not $hasExtractedParam -and -not $seenCode -and $trimmed.StartsWith("param(")) {
            if ($trimmed.Contains(")")) {
                $paramText.Add($line) | Out-Null
                $paramBlock = $paramText -join "`r`n"
                $hasExtractedParam = $true
            } else {
                $inParam = $true
                $paramText.Add($line) | Out-Null
            }
            continue
        }
        
        if ($inParam) {
            $paramText.Add($line) | Out-Null
            if ($trimmed -eq ")") {
                $inParam = $false
                $paramBlock = $paramText -join "`r`n"
                $hasExtractedParam = $true
            }
            continue
        }
        
        if ($trimmed -ne "" -and -not $trimmed.StartsWith("#")) {
            $seenCode = $true
        }
        
        $filteredDriver.Add($line) | Out-Null
    }
    
    # Prepare header metadata
    $metadata = @"
<#PSScriptInfo
    .VERSION $targetVersion
    .GUID $($config.GUID)
    .AUTHOR Robert
    .COMPANYNAME OAOA-DEV
    .COPYRIGHT
    .TAGS Big TUI Tools PowerShellToolkit
    .LICENSEURI
    .PROJECTURI https://github.com/oaoa-dot-dev/psgallery-tui
    .ICONURI
    .EXTERNALMODULEDEPENDENCIES
    .REQUIREDMODULES
    .EXTERNALSCRIPTDEPENDENCIES
    .RELEASENOTES
    .PRIVATEDATA
    .DESCRIPTION $($config.Description)
#>

<#
.SYNOPSIS
    $($config.Synopsis)
.DESCRIPTION
    $($config.Description)
.PARAMETER
    None
.EXAMPLE
    $target
#>
"@
    
    # Combine them
    $finalContent = [System.Collections.ArrayList]::new()
    $finalContent.Add($metadata) | Out-Null
    if ($null -ne $paramBlock) {
        $finalContent.Add("") | Out-Null
        $finalContent.Add($paramBlock) | Out-Null
    }
    $finalContent.Add("") | Out-Null
    $finalContent.Add("# --- TUI LAYOUT ENGINE MODULE FUNCTIONS ---") | Out-Null
    foreach ($line in $uiContent) {
        $finalContent.Add($line) | Out-Null
    }
    $finalContent.Add("") | Out-Null
    $finalContent.Add("# --- ABOUT / DISCLAIMER DIALOG ---") | Out-Null
    foreach ($line in $aboutContent) {
        $finalContent.Add($line) | Out-Null
    }
    $finalContent.Add("") | Out-Null
    $finalContent.Add("# --- MAIN UTILITY DRIVER EXECUTION ---") | Out-Null
    foreach ($line in $filteredDriver) {
        $finalContent.Add($line) | Out-Null
    }
    
    # Write output with UTF-8 BOM
    $utf8BOM = New-Object System.Text.UTF8Encoding $true
    [System.IO.File]::WriteAllLines($outputFile, $finalContent, $utf8BOM)
    
    Write-Output "SUCCESS: Single script $target.ps1 generated with UTF-8 BOM."
}
