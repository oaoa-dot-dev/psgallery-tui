# Build-ExchangeMgmt.ps1
# Combines all modular files in ExchangeMgmt_Src into the unified ExchangeMgmt.ps1

$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
$srcDir = Join-Path $scriptPath "ExchangeMgmt_Src"
$outputFile = Join-Path $scriptPath "ExchangeMgmt.ps1"

$buildOrder = @(
    "core/connection.ps1",
    "core/imports.ps1",
    "core/helpers.ps1",
    "core/wizards.ps1",
    "core/data_mailbox.ps1",
    "core/data_group.ps1",
    "core/data_resources.ps1",
    "core/data_contacts.ps1",
    "core/data_mailflow.ps1",
    "mailbox/contact_info.ps1",
    "mailbox/org_info.ps1",
    "mailbox/delegation.ps1",
    "mailbox/mailbox_features.ps1",
    "mailbox/email_addresses.ps1",
    "mailbox/others.ps1",
    "mailbox/new.ps1",
    "mailbox/sidebar.ps1",
    "mailbox/page.ps1",
    "group/general.ps1",
    "group/members.ps1",
    "group/settings.ps1",
    "group/rules.ps1",
    "group/new.ps1",
    "group/sidebar.ps1",
    "group/page.ps1",
    "resources/general.ps1",
    "resources/booking.ps1",
    "resources/new.ps1",
    "resources/sidebar.ps1",
    "resources/page.ps1",
    "contacts/general.ps1",
    "contacts/contact_info.ps1",
    "contacts/new.ps1",
    "contacts/sidebar.ps1",
    "contacts/page.ps1",
    "mailflow/editors.ps1",
    "mailflow/sidebar.ps1",
    "mailflow/page.ps1",
    "main.ps1"
)

Write-Host "Building ExchangeMgmt.ps1 from modular files..." -ForegroundColor Cyan

$finalContent = [System.Collections.ArrayList]::new()
$finalContent.Add("# --- AUTOMATICALLY GENERATED FILE - DO NOT EDIT DIRECTLY ---") | Out-Null
$finalContent.Add("# Source directory: ExchangeMgmt_Src/") | Out-Null
$finalContent.Add("# Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')") | Out-Null
$finalContent.Add("") | Out-Null

foreach ($relPath in $buildOrder) {
    $filePath = Join-Path $srcDir $relPath
    if (-not (Test-Path $filePath)) {
        Write-Error "Required source file not found: $filePath"
        exit 1
    }
    
    Write-Host "  Processing: $relPath" -ForegroundColor Gray
    $finalContent.Add("# --- START OF FILE: $relPath ---") | Out-Null
    
    $fileLines = Get-Content $filePath -Encoding utf8
    foreach ($line in $fileLines) {
        $finalContent.Add($line) | Out-Null
    }
    
    $finalContent.Add("# --- END OF FILE: $relPath ---") | Out-Null
    $finalContent.Add("") | Out-Null
}

$utf8BOM = New-Object System.Text.UTF8Encoding $true
[System.IO.File]::WriteAllLines($outputFile, $finalContent, $utf8BOM)
Write-Host "SUCCESS: Generated unified driver $outputFile" -ForegroundColor Green

# Trigger bundling for ExchangeMgmtTUI
$bundleScript = Join-Path $scriptPath "Bundle-App.ps1"
if (Test-Path $bundleScript) {
    Write-Host "Triggering Bundle-App.ps1..." -ForegroundColor Cyan
    powershell -ExecutionPolicy Bypass -File $bundleScript ExchangeMgmtTUI
}
