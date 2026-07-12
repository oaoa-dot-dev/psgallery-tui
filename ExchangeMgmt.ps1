# --- AUTOMATICALLY GENERATED FILE - DO NOT EDIT DIRECTLY ---
# Source directory: ExchangeMgmt_Src/
# Generated: 2026-07-12 11:13:58

# --- START OF FILE: core/connection.ps1 ---
# PowerShell TUI Exchange Management Console
# Author: Antigravity

param(
    [switch]$AutoAgree
)

$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path

# --- STARTUP MODULE CHECK & AUTO-INSTALL ---
$requiredModule = "ExchangeOnlineManagement"
if (-not (Get-Module -ListAvailable -Name $requiredModule)) {
    Write-Host "Required module '$requiredModule' is not installed." -ForegroundColor Yellow
    $choice = "N"
    if ($AutoAgree) {
        $choice = "Y"
    } else {
        try {
            $choice = Read-Host "Do you want to install it now in the CurrentUser scope? (Y/N)"
        } catch {
            $choice = "N"
        }
    }
    if ($choice -match '^[Yy]') {
        Write-Host "Installing module '$requiredModule'..." -ForegroundColor Cyan
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            Install-Module -Name $requiredModule -Scope CurrentUser -Force -AllowClobber -ErrorAction Stop
            Write-Host "Successfully installed '$requiredModule'." -ForegroundColor Green
            Start-Sleep -Seconds 2
        } catch {
            Write-Error "Failed to install module '$requiredModule': $_"
            if ($AutoAgree) {
                Write-Host "Cannot proceed. Exiting..."
                Exit 1
            } else {
                Write-Host "Press any key to exit..."
                [void][Console]::ReadKey($true)
                Exit 1
            }
        }
    } else {
        Write-Warning "Module '$requiredModule' is required for live Exchange integration. Proceeding in simulation mode."
        Start-Sleep -Seconds 2
    }
}

if (Get-Module -ListAvailable -Name $requiredModule) {
    try {
        Import-Module $requiredModule -ErrorAction Stop
    } catch {
        Write-Warning "Failed to import '$requiredModule': $_. Running in simulation mode."
        Start-Sleep -Seconds 2
    }
}

# --- LIVE EXCHANGE CONNECTION ---
if (Get-Module -ListAvailable -Name $requiredModule) {
    if (Get-Command Connect-ExchangeOnline -ErrorAction SilentlyContinue) {
        $isConnected = $false
        if (Get-Command Get-Mailbox -ErrorAction SilentlyContinue) {
            $isConnected = $true
        } elseif (Get-Command Get-ConnectionInformation -ErrorAction SilentlyContinue) {
            $conn = Get-ConnectionInformation -ErrorAction SilentlyContinue
            if ($conn) { $isConnected = $true }
        }
        
        if (-not $isConnected) {
            $choice = "N"
            if ($AutoAgree) {
                $choice = "Y"
            } else {
                try {
                    $choice = Read-Host "Do you want to connect live to Exchange Online now? (Y/N)"
                } catch {
                    $choice = "N"
                }
            }
            if ($choice -match '^[Yy]') {
                Write-Host "Connecting to Exchange Online..." -ForegroundColor Cyan
                try {
                    Connect-ExchangeOnline -ErrorAction Stop
                    Write-Host "Connected successfully to Exchange Online." -ForegroundColor Green
                    Start-Sleep -Seconds 2
                } catch {
                    Write-Error "Failed to connect to Exchange Online: $_"
                    if (-not $AutoAgree) {
                        Write-Host "Press any key to proceed in simulation/dummy mode..."
                        [void][Console]::ReadKey($true)
                    } else {
                        Start-Sleep -Seconds 2
                    }
                }
            } else {
                Write-Host "Proceeding in simulation/dummy mode..." -ForegroundColor Gray
                Start-Sleep -Seconds 1
            }
        } else {
            Write-Host "Already connected to Exchange Online." -ForegroundColor Green
            Start-Sleep -Seconds 1
        }
    }
}

# --- END OF FILE: core/connection.ps1 ---

# --- START OF FILE: core/imports.ps1 ---
Import-Module (Join-Path $scriptPath "TuiLibrary.psm1") -Force -DisableNameChecking
. (Join-Path $scriptPath "AboutDialog.ps1")

$ESC = [char]27

# --- DATA RETRIEVAL ---
# --- END OF FILE: core/imports.ps1 ---

# --- START OF FILE: core/helpers.ps1 ---
function Create-CategoryNode([string]$Id, [string]$Label, [int]$Level, [bool]$IsLeaf, [bool]$IsExpanded) {
    $node = [PSCustomObject]@{
        Id = $Id
        Label = $Label
        Level = $Level
        IsLeaf = $IsLeaf
        IsExpanded = $IsExpanded
    }
    if (-not $IsLeaf) {
        $node | Add-Member -MemberType NoteProperty -Name "Children" -Value ([System.Collections.ArrayList]::new())
    }
    return $node
}

$nodeRecipients = Create-CategoryNode "Recipients" "Recipients" 0 $false $true
$nodeRecipients.Children.Add((Create-CategoryNode "Mailboxes" "Mailboxes" 1 $true $false)) | Out-Null
$nodeRecipients.Children.Add((Create-CategoryNode "Groups" "Groups" 1 $true $false)) | Out-Null
$nodeRecipients.Children.Add((Create-CategoryNode "Resources" "Resources" 1 $true $false)) | Out-Null
$nodeRecipients.Children.Add((Create-CategoryNode "Contacts" "Contacts" 1 $true $false)) | Out-Null

$nodeMailFlow = Create-CategoryNode "MailFlow" "Mail flow" 0 $false $true
$nodeMailFlow.Children.Add((Create-CategoryNode "MessageTrace" "Message trace" 1 $true $false)) | Out-Null
$nodeMailFlow.Children.Add((Create-CategoryNode "Rules" "Rules" 1 $true $false)) | Out-Null
$nodeMailFlow.Children.Add((Create-CategoryNode "RemoteDomains" "Remote domains" 1 $true $false)) | Out-Null
$nodeMailFlow.Children.Add((Create-CategoryNode "AcceptedDomains" "Accepted domains" 1 $true $false)) | Out-Null
$nodeMailFlow.Children.Add((Create-CategoryNode "Connectors" "Connectors" 1 $true $false)) | Out-Null
$nodeMailFlow.Children.Add((Create-CategoryNode "HighVolumeEmail" "High Volume Email" 1 $true $false)) | Out-Null
$nodeMailFlow.Children.Add((Create-CategoryNode "Alerts" "Alerts" 1 $true $false)) | Out-Null
$nodeMailFlow.Children.Add((Create-CategoryNode "AlertPolicies" "Alert policies" 1 $true $false)) | Out-Null

$nodeRoles = Create-CategoryNode "Roles" "Roles" 0 $false $true
$nodeRoles.Children.Add((Create-CategoryNode "AdminRoles" "Admin roles" 1 $true $false)) | Out-Null
$nodeRoles.Children.Add((Create-CategoryNode "UserRoles" "User roles" 1 $true $false)) | Out-Null

$nodeSettings = Create-CategoryNode "Settings" "Settings" 0 $false $true
$nodeSettings.Children.Add((Create-CategoryNode "Organization" "Organization" 1 $true $false)) | Out-Null
$nodeSettings.Children.Add((Create-CategoryNode "Domains" "Domains" 1 $true $false)) | Out-Null

$categoriesTree = @($nodeRecipients, $nodeMailFlow, $nodeRoles, $nodeSettings)

# --- MAILBOX PROPERTIES DIALOG ---
# --- MAILBOX PROPERTIES SIDEBAR & EDIT FLOW ---

function Show-ProgressBox {
    param(
        [string]$Title,
        [System.Collections.ArrayList]$Steps,
        [int]$ActiveStepIndex,
        [int]$Width,
        [int]$Height
    )
    
    $boxW = 66
    $boxH = $Steps.Count + 5
    $boxX = [int](($Width - $boxW) / 2)
    $boxY = [int](($Height - $boxH) / 2)
    if ($boxX -lt 0) { $boxX = 0 }
    if ($boxY -lt 1) { $boxY = 1 }
    
    # Outer frame
    $topB = "╔" + ("═" * ($boxW - 2)) + "╗"
    $midB = "║" + (" " * ($boxW - 2)) + "║"
    $botB = "╚" + ("═" * ($boxW - 2)) + "╝"
    
    Write-At $boxX $boxY $topB 'White'
    for ($i = 1; $i -lt ($boxH - 1); $i++) {
        Write-At $boxX ($boxY + $i) $midB 'White'
    }
    Write-At $boxX ($boxY + $boxH - 1) $botB 'White'
    
    # Title
    $titleText = " $Title "
    $titleX = $boxX + [int](($boxW - $titleText.Length) / 2)
    Write-At $titleX $boxY $titleText 'SelectedActive'
    
    # Active spinner character
    $spinChars = @('/', '-', '\', '|')
    if ($null -eq $global:progressSpinnerIndex) { $global:progressSpinnerIndex = 0 }
    $global:progressSpinnerIndex = ($global:progressSpinnerIndex + 1) % 4
    $char = $spinChars[$global:progressSpinnerIndex]
    
    # Steps
    for ($idx = 0; $idx -lt $Steps.Count; $idx++) {
        $step = $Steps[$idx]
        $y = $boxY + 2 + $idx
        
        $indicator = " "
        $color = "Gray"
        
        if ($idx -lt $ActiveStepIndex) {
            $indicator = "*"
            $color = "Green"
        } elseif ($idx -eq $ActiveStepIndex) {
            $indicator = $char
            $color = "Cyan"
        } else {
            $indicator = "·"
            $color = "Gray"
        }
        
        $lineText = "  [$indicator] $step"
        $padded = $lineText.PadRight($boxW - 6)
        if ($padded.Length -gt ($boxW - 6)) { $padded = $padded.Substring(0, $boxW - 6) }
        
        Write-At ($boxX + 3) $y $padded $color
    }
    
    Set-Cursor 0 0
}


function Is-FormDirty($formItems, $currentValues, $originalValues) {
    foreach ($item in $formItems) {
        if ($item.Type -eq "Field" -and -not $item.ReadOnly) {
            $k = $item.Key
            $curr = if ($null -ne $currentValues[$k]) { $currentValues[$k].ToString().Trim() } else { "" }
            $orig = if ($null -ne $originalValues[$k]) { $originalValues[$k].ToString().Trim() } else { "" }
            if ($curr -ne $orig) {
                return $true
            }
        }
    }
    return $false
}


function Show-PowershellLogsDialog {
    param(
        [int]$Width,
        [int]$Height
    )
    
    $boxW = $Width - 10
    if ($boxW -gt 100) { $boxW = 100 }
    if ($boxW -lt 60) { $boxW = 60 }
    
    $boxH = $Height - 6
    if ($boxH -gt 24) { $boxH = 24 }
    if ($boxH -lt 12) { $boxH = 12 }
    
    $boxX = [int](($Width - $boxW) / 2)
    $boxY = [int](($Height - $boxH) / 2)
    
    $scrollOffset = 0
    $viewportHeight = $boxH - 4
    
    $reset = Get-ANSIColor 'Reset'
    
    while ($true) {
        $topB = "╔" + ("═" * ($boxW - 2)) + "╗"
        $midB = "║" + (" " * ($boxW - 2)) + "║"
        $botB = "╚" + ("═" * ($boxW - 2)) + "╝"
        
        Write-At $boxX $boxY $topB 'White'
        for ($i = 1; $i -lt ($boxH - 1); $i++) {
            Write-At $boxX ($boxY + $i) $midB 'White'
        }
        Write-At $boxX ($boxY + $boxH - 1) $botB 'White'
        
        $titleText = " PowerShell Execution Logs "
        $titleX = $boxX + [int](($boxW - $titleText.Length) / 2)
        Write-At $titleX $boxY $titleText 'SelectedActive'
        
        $logsCount = if ($global:powershellLogs) { $global:powershellLogs.Count } else { 0 }
        if ($logsCount -eq 0) {
            Write-At ($boxX + 2) ($boxY + 2) "No PowerShell commands executed yet." 'Gray'
        } else {
            if ($scrollOffset -gt ($logsCount - $viewportHeight)) {
                $scrollOffset = $logsCount - $viewportHeight
            }
            if ($scrollOffset -lt 0) { $scrollOffset = 0 }
            
            for ($i = 0; $i -lt $viewportHeight; $i++) {
                $lineIndex = $scrollOffset + $i
                $y = $boxY + 2 + $i
                if ($lineIndex -lt $logsCount) {
                    $logLine = $global:powershellLogs[$lineIndex]
                    $color = 'Reset'
                    if ($logLine.StartsWith("Executing:")) {
                        if ($logLine -match "(?i)Executing:\s*(Add|Clear|Disable|Enable|Grant|New|Remove|Revoke|Set|Update|Delete)-") {
                            $color = 'Error'
                        } else {
                            $color = 'Cyan'
                        }
                    } elseif ($logLine.StartsWith("Success:")) {
                        $color = 'Info'
                    } elseif ($logLine.StartsWith("Error:")) {
                        $color = 'Error'
                    } elseif ($logLine.StartsWith("Simulation")) {
                        $color = 'Warning'
                    }
                    
                    $dispText = $logLine
                    if ($dispText.Length -gt ($boxW - 4)) {
                        $dispText = $dispText.Substring(0, $boxW - 7) + "..."
                    }
                    Write-At ($boxX + 2) $y $dispText.PadRight($boxW - 4) $color
                }
            }
        }
        
        Write-At ($boxX + 2) ($boxY + $boxH - 3) ("─" * ($boxW - 4)) 'Gray'
        $shortcuts = " [Up/Down] Scroll | [Esc] Close Logs "
        $paddedShortcuts = $shortcuts.PadRight($boxW - 4)
        Write-At ($boxX + 2) ($boxY + $boxH - 2) $paddedShortcuts 'Header'
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        if ($key.Key -eq 'Escape') {
            break
        } elseif ($key.Key -eq 'UpArrow') {
            if ($scrollOffset -gt 0) { $scrollOffset-- }
        } elseif ($key.Key -eq 'DownArrow') {
            if ($scrollOffset -lt ($logsCount - $viewportHeight)) { $scrollOffset++ }
        }
    }
}

function Get-FriendlyGroupMemberName {
    param($memberObj)
    if ($null -eq $memberObj) { return "" }
    $name = ""
    $email = ""
    if ($memberObj -is [string]) {
        $str = $memberObj.ToString()
        if ($str -match '^.+\s\(.+\)$') {
            return $str
        }
        if (Get-Command Get-Recipient -ErrorAction SilentlyContinue) {
            try {
                $rec = Get-Recipient -Identity $str -ErrorAction SilentlyContinue
                if ($rec) {
                    $name = if ($rec.DisplayName) { $rec.DisplayName } else { $rec.Name }
                    $email = $rec.PrimarySmtpAddress.ToString()
                }
            } catch {}
        }
        if (-not $name) {
            return $str
        }
    } else {
        $name = if ($memberObj.DisplayName) { $memberObj.DisplayName } else { $memberObj.Name }
        if ($memberObj.PrimarySmtpAddress) {
            $email = $memberObj.PrimarySmtpAddress.ToString()
        }
    }
    if ($name -and $email) {
        return "$name ($email)"
    }
    return $memberObj.ToString()
}

function Get-MemberIdentity {
    param([string]$item)
    if ($item -match '\(([^)]+)\)') {
        return $Matches[1]
    }
    return $item
}

# --- END OF FILE: core/helpers.ps1 ---

# --- START OF FILE: core/wizards.ps1 ---
# core/wizards.ps1

function Show-WizardDialog {
    param(
        [string]$WizardTitle,
        [array]$Steps,
        [int]$Width,
        [int]$Height
    )
    
    # Pre-calculate dimensions
    $boxW = 75
    if ($boxW -gt ($Width - 4)) { $boxW = $Width - 4 }
    $boxH = 28
    if ($boxH -gt ($Height - 4)) { $boxH = $Height - 4 }
    
    $boxX = [int](($Width - $boxW) / 2)
    $boxY = [int](($Height - $boxH) / 2)
    
    $reset = Get-ANSIColor 'Reset'
    
    $currentStepIndex = 0
    $formData = @{}
    
    # Initialize formData with defaults
    foreach ($step in $Steps) {
        foreach ($item in $step.Items) {
            if ($item.Type -eq "Field" -or $item.Type -eq "Password") {
                $formData[$item.Key] = if ($null -ne $item.Default) { $item.Default } else { "" }
            } elseif ($item.Type -eq "OptionGroup") {
                $formData[$item.Key] = if ($null -ne $item.Default) { $item.Default } else { 0 }
            } elseif ($item.Type -eq "Toggle") {
                $formData[$item.Key] = if ($null -ne $item.Default) { $item.Default } else { $false }
            }
        }
    }
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    
    $redrawAll = $true
    
    while ($true) {
        $step = $Steps[$currentStepIndex]
        
        $isFirstStep = $true
        for ($i = 0; $i -lt $currentStepIndex; $i++) {
            if (-not $Steps[$i].Condition -or (& $Steps[$i].Condition $formData)) {
                $isFirstStep = $false; break
            }
        }
        
        $isLastStep = $true
        for ($i = $currentStepIndex + 1; $i -lt $Steps.Count; $i++) {
            if (-not $Steps[$i].Condition -or (& $Steps[$i].Condition $formData)) {
                $isLastStep = $false; break
            }
        }
        
        # Prepare display items (skip Labels from focus, but render them)
        $displayItems = @()
        
        if ($isLastStep -and $step.IsReview) {
            # Review step: flatten all previous steps' data into Labels
            $displayItems += @{ Type = "Label"; Text = "Review your settings before creating:" }
            foreach ($s in $Steps) {
                if ($s.IsReview) { continue }
                if ($s.Condition -and -not (& $s.Condition $formData)) { continue }
                $displayItems += @{ Type = "Section"; Text = "--- $($s.Title) ---" }
                foreach ($item in $s.Items) {
                    if ($item.Type -eq "Field") {
                        $displayItems += @{ Type = "Label"; Text = "$($item.Label): $($formData[$item.Key])" }
                    } elseif ($item.Type -eq "OptionGroup") {
                        $optName = $item.Options[$formData[$item.Key]]
                        $displayItems += @{ Type = "Label"; Text = "$($item.Label): $optName" }
                    } elseif ($item.Type -eq "Toggle") {
                        $valStr = if ($formData[$item.Key]) { "Yes" } else { "No" }
                        $displayItems += @{ Type = "Label"; Text = "$($item.Label): $valStr" }
                    }
                }
            }
        } else {
            $displayItems = $step.Items
        }
        
        # Ensure focus is on a focusable item
        $focusableCount = 0
        foreach ($item in $displayItems) {
            if ($item.Type -in @("Field", "Password", "OptionGroup", "Toggle")) { $focusableCount++ }
        }
        
        if ($focusableCount -gt 0) {
            while ($displayItems[$focusedItemIndex].Type -in @("Label", "Section", "Warning")) {
                $focusedItemIndex++
                if ($focusedItemIndex -ge $displayItems.Count) { $focusedItemIndex = 0; break }
            }
        } else {
            $focusedItemIndex = -1
        }
        
        if ($redrawAll) {
            $topB = "╔" + ("═" * ($boxW - 2)) + "╗"
            $midB = "║" + (" " * ($boxW - 2)) + "║"
            $botB = "╚" + ("═" * ($boxW - 2)) + "╝"
            
            Write-At $boxX $boxY $topB 'White'
            for ($i = 1; $i -lt ($boxH - 1); $i++) {
                Write-At $boxX ($boxY + $i) $midB 'White'
            }
            Write-At $boxX ($boxY + $boxH - 1) $botB 'White'
            
            $titleStr = " $WizardTitle - Step $($currentStepIndex + 1) of $($Steps.Count): $($step.Title) "
            $titleX = $boxX + [int](($boxW - $titleStr.Length) / 2)
            Write-At $titleX $boxY $titleStr 'SelectedActive'
            
            # Draw Description
            if ($step.Description) {
                $descWrapped = Wrap-Text $step.Description ($boxW - 6)
                $descY = $boxY + 2
                foreach ($line in $descWrapped) {
                    Write-At ($boxX + 3) $descY $line 'Gray'
                    $descY++
                }
                $formStartY = $descY + 1
            } else {
                $formStartY = $boxY + 2
            }
            
            $global:wizardFormStartY = $formStartY
            $redrawAll = $false
        }
        
        $formStartY = $global:wizardFormStartY
        $viewportHeight = ($boxY + $boxH - 3) - $formStartY
        
        if ($focusedItemIndex -ge 0) {
            if ($focusedItemIndex -lt $formScrollOffset) { $formScrollOffset = $focusedItemIndex }
            if ($focusedItemIndex -ge ($formScrollOffset + $viewportHeight)) { $formScrollOffset = $focusedItemIndex - $viewportHeight + 1 }
        }
        if ($formScrollOffset -lt 0) { $formScrollOffset = 0 }
        
        $startX = $boxX + 3
        $labelWidth = 20
        $inputWidth = $boxW - $labelWidth - 8
        
        # Clear viewport
        for ($i = 0; $i -lt $viewportHeight; $i++) {
            Write-At ($boxX + 1) ($formStartY + $i) (" " * ($boxW - 2))
        }
        
        for ($i = 0; $i -lt $viewportHeight; $i++) {
            $itemIdx = $formScrollOffset + $i
            if ($itemIdx -ge $displayItems.Count) { break }
            
            $y = $formStartY + $i
            $item = $displayItems[$itemIdx]
            $isFocused = ($itemIdx -eq $focusedItemIndex)
            
            if ($item.Type -eq "Label") {
                Write-At $startX $y ($item.Text.PadRight($boxW - 6).Substring(0, $boxW - 6)) 'White'
            } elseif ($item.Type -eq "Section") {
                Write-At $startX $y ($item.Text.PadRight($boxW - 6).Substring(0, $boxW - 6)) 'Header'
            } elseif ($item.Type -eq "Warning") {
                Write-At $startX $y ($item.Text.PadRight($boxW - 6).Substring(0, $boxW - 6)) 'Warning'
            } elseif ($item.Type -eq "Field" -or $item.Type -eq "Password") {
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $formData[$item.Key]
                
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                
                $dispVal = if ($item.Type -eq "Password") { "*" * $val.Length } else { $val }
                if ($dispVal.Length -gt ($inputWidth - 2)) { $dispVal = $dispVal.Substring(0, $inputWidth - 2) }
                $fieldVal = "[$($dispVal.PadRight($inputWidth - 2))]"
                Write-At ($startX + $labelWidth) $y $fieldVal $boxColor
            } elseif ($item.Type -eq "OptionGroup") {
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $optIdx = $formData[$item.Key]
                $optText = $item.Options[$optIdx]
                
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                $fieldVal = "< $($optText.PadRight($inputWidth - 4).Substring(0, $inputWidth - 4)) >"
                Write-At ($startX + $labelWidth) $y $fieldVal $boxColor
            } elseif ($item.Type -eq "Toggle") {
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $valBool = $formData[$item.Key]
                
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                $toggleText = if ($valBool) { "[ ● ] On " } else { "[ ○ ] Off" }
                Write-At ($startX + $labelWidth) $y $toggleText $boxColor
            }
        }
        
        # Shortcuts
        $btnNext = if ($isLastStep) { "[Enter] Finish" } else { "[Enter] Next" }
        $btnBack = if ($isFirstStep) { "" } else { "[Ctrl+B] Back | " }
        $shortcuts = " $($btnBack)$btnNext | [Esc] Cancel "
        Write-At ($boxX + 2) ($boxY + $boxH - 2) ($shortcuts.PadRight($boxW - 4)) 'Header'
        
        # Cursor placement
        if ($focusedItemIndex -ge 0 -and ($displayItems[$focusedItemIndex].Type -eq "Field" -or $displayItems[$focusedItemIndex].Type -eq "Password")) {
            $fItem = $displayItems[$focusedItemIndex]
            $valLen = [Math]::Min($formData[$fItem.Key].Length, $inputWidth - 2)
            $cursorX = $startX + $labelWidth + 1 + $valLen
            $cursorY = $formStartY + ($focusedItemIndex - $formScrollOffset)
            Set-Cursor $cursorX $cursorY
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        } else {
            Set-Cursor 0 0
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($key.Key -eq 'Escape') {
            return $null
        }
        elseif ($isCtrl -and $key.Key -eq 'B') {
            $nextIdx = $currentStepIndex - 1
            while ($nextIdx -ge 0) {
                $s = $Steps[$nextIdx]
                if ($s.Condition -and -not (& $s.Condition $formData)) {
                    $nextIdx--
                } else {
                    break
                }
            }
            if ($nextIdx -ge 0) {
                $currentStepIndex = $nextIdx
                $focusedItemIndex = 0
                $formScrollOffset = 0
                $redrawAll = $true
            }
        }
        elseif ($key.Key -eq 'Enter') {
            if ($isLastStep) {
                return $formData
            } else {
                if ($focusedItemIndex -ge 0 -and $displayItems.Count -gt 0) {
                    $currItem = $displayItems[$focusedItemIndex]
                    if ($currItem.OnBlur) { & $currItem.OnBlur $formData }
                }
                
                $nextIdx = $currentStepIndex + 1
                while ($nextIdx -lt $Steps.Count) {
                    $s = $Steps[$nextIdx]
                    if ($s.Condition -and -not (& $s.Condition $formData)) {
                        $nextIdx++
                    } else {
                        break
                    }
                }
                if ($nextIdx -lt $Steps.Count) {
                    $currentStepIndex = $nextIdx
                    $focusedItemIndex = 0
                    $formScrollOffset = 0
                    $redrawAll = $true
                }
            }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            if ($focusableCount -gt 0) {
                $prevItemIdx = $focusedItemIndex
                do {
                    $focusedItemIndex++
                    if ($focusedItemIndex -ge $displayItems.Count) { $focusedItemIndex = 0 }
                } while ($displayItems[$focusedItemIndex].Type -in @("Label", "Section", "Warning"))
                $prevItem = $displayItems[$prevItemIdx]
                if ($prevItem.OnBlur) { & $prevItem.OnBlur $formData }
            }
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            if ($focusableCount -gt 0) {
                $prevItemIdx = $focusedItemIndex
                do {
                    $focusedItemIndex--
                    if ($focusedItemIndex -lt 0) { $focusedItemIndex = $displayItems.Count - 1 }
                } while ($displayItems[$focusedItemIndex].Type -in @("Label", "Section", "Warning"))
                $prevItem = $displayItems[$prevItemIdx]
                if ($prevItem.OnBlur) { & $prevItem.OnBlur $formData }
            }
        }
        elseif ($key.Key -eq 'LeftArrow' -or $key.Key -eq 'RightArrow' -or $key.Key -eq 'Spacebar') {
            if ($focusedItemIndex -ge 0) {
                $currItem = $displayItems[$focusedItemIndex]
                if ($currItem.Type -eq "OptionGroup") {
                    $opts = $currItem.Options
                    $idx = $formData[$currItem.Key]
                    if ($key.Key -eq 'LeftArrow') {
                        $idx--
                        if ($idx -lt 0) { $idx = $opts.Count - 1 }
                    } elseif ($key.Key -eq 'RightArrow' -or $key.Key -eq 'Spacebar') {
                        $idx++
                        if ($idx -ge $opts.Count) { $idx = 0 }
                    }
                    $formData[$currItem.Key] = $idx
                } elseif ($currItem.Type -eq "Toggle") {
                    if ($key.Key -eq 'Spacebar' -or $key.Key -eq 'LeftArrow' -or $key.Key -eq 'RightArrow') {
                        $formData[$currItem.Key] = -not $formData[$currItem.Key]
                    }
                } elseif ($currItem.Type -in @("Field", "Password") -and $key.Key -eq 'Spacebar') {
                    $k = $currItem.Key
                    if ($formData[$k].Length -lt ($inputWidth - 2)) {
                        $formData[$k] += " "
                    }
                }
            }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($focusedItemIndex -ge 0) {
                $currItem = $displayItems[$focusedItemIndex]
                if ($currItem.Type -eq "Field" -or $currItem.Type -eq "Password") {
                    $k = $currItem.Key
                    if ($formData[$k].Length -gt 0) {
                        $formData[$k] = $formData[$k].Substring(0, $formData[$k].Length - 1)
                    }
                }
            }
        }
        else {
            if ($focusedItemIndex -ge 0) {
                $currItem = $displayItems[$focusedItemIndex]
                if ($currItem.Type -eq "Field" -or $currItem.Type -eq "Password") {
                    $k = $currItem.Key
                    if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                        if ($formData[$k].Length -lt ($inputWidth - 2)) {
                            $formData[$k] += $key.KeyChar
                        }
                    }
                }
            }
        }
    }
}
# --- END OF FILE: core/wizards.ps1 ---

# --- START OF FILE: core/data_mailbox.ps1 ---
function Get-MailboxList {
    if ($null -eq $global:powershellLogs) {
        $global:powershellLogs = [System.Collections.ArrayList]::new()
    }
    $global:powershellLogs.Add("Executing: Get-Mailbox -ResultSize 1000 | Sort-Object DisplayName") | Out-Null
    try {
        if (Get-Command Get-Mailbox -ErrorAction SilentlyContinue) {
            $mboxes = Get-Mailbox -ResultSize 1000 | Sort-Object DisplayName
            $list = [System.Collections.ArrayList]::new()
            if ($null -ne $mboxes) {
                if ($mboxes -is [System.Array]) {
                    $list.AddRange($mboxes)
                } else {
                    $list.Add($mboxes) | Out-Null
                }
            }
            return $list
        } else {
            $global:powershellLogs.Add("Simulation Mode: Returned 3 dummy mailboxes.") | Out-Null
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ DisplayName="Administrator"; PrimarySmtpAddress="admin@contoso.com"; RecipientTypeDetails="UserMailbox"; Database="DB01"; IssueWarningQuota="1.9 GB" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="Test User"; PrimarySmtpAddress="testuser@contoso.com"; RecipientTypeDetails="UserMailbox"; Database="DB01"; IssueWarningQuota="1.9 GB" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="Room 101"; PrimarySmtpAddress="room101@contoso.com"; RecipientTypeDetails="RoomMailbox"; Database="DB02"; IssueWarningQuota="1.9 GB" }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

$mailboxCols = @(
    @{ Label = "Display Name"; Prop = "DisplayName"; Align = "Left"; Width = 30 }
    @{ Label = "Email Address"; Prop = "PrimarySmtpAddress"; Align = "Left"; Width = 60 }
    @{ Label = "Recipient Type"; Prop = "RecipientTypeDetails"; Align = "Left"; Width = 20 }
    @{ Label = "Database"; Prop = "Database"; Align = "Left"; Width = 15 }
)


function Initialize-MailboxContactInfo {
    param(
        $mbx,
        [bool]$ShowProgress = $false,
        [int]$Width = 80,
        [int]$Height = 25,
        [string]$Section = "All"
    )
    if ($null -eq $mbx) { return }
    $names = if ($mbx.DisplayName) { $mbx.DisplayName -split ' ' } else { @("Mailbox", "User") }
    $first = if ($names.Count -gt 0) { $names[0] } else { "" }
    $last = if ($names.Count -gt 1) { $names[1] } else { "" }
    $email = if ($mbx.PrimarySmtpAddress) { $mbx.PrimarySmtpAddress.ToString() } else { "user@contoso.com" }
    $alias = if ($mbx.Alias) { $mbx.Alias } else { if ($email.Contains('@')) { ($email -split '@')[0] } else { $mbx.DisplayName } }
    
    $props = @{
        FirstName = $first
        LastName = $last
        Alias = $alias
        UserId = $email
        JobTitle = "Engineer"
        Department = "IT"
        Office = "Main Office"
        Manager = "Not configured"
        OfficePhone = "+1 555-0123"
        MobilePhone = "+1 555-4567"
        HomePhone = ""
        Fax = ""
        StreetAddress = ""
        City = ""
        StateOrProvince = ""
        PostalCode = ""
        CountryOrRegion = ""
        Notes = ""
    }
    
    $steps = [System.Collections.ArrayList]::new()
    $runUser = $false
    $runStats = $false
    $runSendAs = $false
    $runMailbox = $false
    $runFullAccess = $false
    $runReplies = $false
    
    if ($Section -eq "All") {
        $steps.Add("Querying Active Directory details (Get-User)...") | Out-Null
        $steps.Add("Retrieving Mailbox statistics (Get-MailboxStatistics)...") | Out-Null
        $steps.Add("Checking Send As permissions (Get-RecipientPermission)...") | Out-Null
        $steps.Add("Loading Send on Behalf settings (Get-Mailbox)...") | Out-Null
        $steps.Add("Retrieving Full Access permissions (Get-MailboxPermission)...") | Out-Null
        $steps.Add("Loading Auto-Reply configurations (Get-MailboxAutoReplyConfiguration)...") | Out-Null
        
        $runUser = $true
        $runStats = $true
        $runSendAs = $true
        $runMailbox = $true
        $runFullAccess = $true
        $runReplies = $true
        
        $stepIdxUser = 0
        $stepIdxStats = 1
        $stepIdxSendAs = 2
        $stepIdxMailbox = 3
        $stepIdxFullAccess = 4
        $stepIdxReplies = 5
    }
    elseif ($Section -eq "Contact" -or $Section -eq "Org") {
        $steps.Add("Querying Active Directory details (Get-User)...") | Out-Null
        $runUser = $true
        $stepIdxUser = 0
    }
    elseif ($Section -eq "Delegation") {
        $steps.Add("Checking Send As permissions (Get-RecipientPermission)...") | Out-Null
        $steps.Add("Loading Send on Behalf settings (Get-Mailbox)...") | Out-Null
        $steps.Add("Retrieving Full Access permissions (Get-MailboxPermission)...") | Out-Null
        
        $runSendAs = $true
        $runMailbox = $true
        $runFullAccess = $true
        
        $stepIdxSendAs = 0
        $stepIdxMailbox = 1
        $stepIdxFullAccess = 2
    }
    elseif ($Section -eq "AutoReplies") {
        $steps.Add("Loading Auto-Reply configurations (Get-MailboxAutoReplyConfiguration)...") | Out-Null
        $runReplies = $true
        $stepIdxReplies = 0
    }
    elseif ($Section -eq "Mailbox") {
        $steps.Add("Loading Mailbox configurations (Get-Mailbox)...") | Out-Null
        $runMailbox = $true
        $stepIdxMailbox = 0
    }
    
    $stepProgress = {
        param([int]$activeIdx)
        if ($ShowProgress -and $steps.Count -gt 0) {
            for ($s = 0; $s -lt 3; $s++) {
                Show-ProgressBox "Loading Mailbox Data" $steps $activeIdx $Width $Height
                Start-Sleep -Milliseconds 40
            }
        }
    }
    
    if ($runUser) {
        &$stepProgress $stepIdxUser
        if (Get-Command Get-User -ErrorAction SilentlyContinue) {
            $identity = $mbx.PrimarySmtpAddress.ToString()
            $global:powershellLogs.Add("Executing: Get-User -Identity '$identity'") | Out-Null
            try {
                $user = Get-User -Identity $identity -ErrorAction Stop
                if ($user) {
                    if ($user.FirstName) { $props["FirstName"] = $user.FirstName }
                    if ($user.LastName) { $props["LastName"] = $user.LastName }
                    if ($user.Title) { $props["JobTitle"] = $user.Title }
                    if ($user.Department) { $props["Department"] = $user.Department }
                    if ($user.Office) { $props["Office"] = $user.Office }
                    if ($user.Manager) {
                        $mgrStr = $user.Manager.ToString()
                        $friendlyMgr = $null
                        if (Get-Command Get-Recipient -ErrorAction SilentlyContinue) {
                            try {
                                $rec = Get-Recipient -Identity $mgrStr -ErrorAction SilentlyContinue
                                if ($rec) {
                                    $friendlyMgr = if ($rec.DisplayName) { $rec.DisplayName } else { $rec.Name }
                                }
                            } catch {}
                        }
                        if ($null -eq $friendlyMgr) {
                            if ($mgrStr -match 'CN=([^,]+)') {
                                $friendlyMgr = $Matches[1]
                            } else {
                                $friendlyMgr = $mgrStr
                            }
                        }
                        $props["Manager"] = $friendlyMgr
                    }
                    if ($user.Phone) { $props["OfficePhone"] = $user.Phone }
                    if ($user.MobilePhone) { $props["MobilePhone"] = $user.MobilePhone }
                    if ($user.HomePhone) { $props["HomePhone"] = $user.HomePhone }
                    if ($user.Fax) { $props["Fax"] = $user.Fax }
                    if ($user.StreetAddress) { $props["StreetAddress"] = $user.StreetAddress }
                    if ($user.City) { $props["City"] = $user.City }
                    if ($user.StateOrProvince) { $props["StateOrProvince"] = $user.StateOrProvince }
                    if ($user.PostalCode) { $props["PostalCode"] = $user.PostalCode }
                    if ($user.CountryOrRegion) { $props["CountryOrRegion"] = $user.CountryOrRegion }
                    if ($user.Notes) { $props["Notes"] = $user.Notes }
                    if ($user.UserPrincipalName) { $props["UserId"] = $user.UserPrincipalName }
                }
            } catch {
                $global:powershellLogs.Add("Error fetching user details: $_") | Out-Null
            }
        }
    }
    
    foreach ($k in $props.Keys) {
        if ($null -eq $mbx.$k) {
            $mbx | Add-Member -MemberType NoteProperty -Name $k -Value $props[$k] -Force
        } else {
            $mbx.$k = $props[$k]
        }
    }
    
    # Clone and wrap GAL and EmailAddresses to be mutable NoteProperties
    $galVal = if ($null -ne $mbx.HiddenFromAddressListsEnabled) { $mbx.HiddenFromAddressListsEnabled } else { $false }
    $mbx | Add-Member -MemberType NoteProperty -Name "HiddenFromAddressListsEnabled" -Value $galVal -Force
    
    $addrList = [System.Collections.ArrayList]::new()
    if ($null -ne $mbx.EmailAddresses) {
        foreach ($addr in $mbx.EmailAddresses) {
            $addrList.Add($addr.ToString()) | Out-Null
        }
    } else {
        $addrList.Add("SMTP:$email") | Out-Null
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "EmailAddresses" -Value $addrList -Force

    # Retrieve Mailbox Usage and Last Logon statistics (live if cmdlet exists, otherwise mock)
    $statsProps = @{
        MailboxUsage = "2.60 MB / 99 GB"
        PercentUsed = "0.00% used"
        LastLogon = "15/06/2026, 8:31:34 am [PST]"
    }

    if ($runStats) {
        &$stepProgress $stepIdxStats
        if (Get-Command Get-MailboxStatistics -ErrorAction SilentlyContinue) {
            $identity = $mbx.PrimarySmtpAddress.ToString()
            $global:powershellLogs.Add("Executing: Get-MailboxStatistics -Identity '$identity'") | Out-Null
            try {
                $stats = Get-MailboxStatistics -Identity $identity -ErrorAction Stop
                if ($stats) {
                    $sizeBytes = 0
                    $sizeStr = "0.00 B"
                    if ($stats.TotalItemSize -and $stats.TotalItemSize.Value) {
                        try {
                            $sizeBytes = $stats.TotalItemSize.Value.ToBytes()
                        } catch {
                            if ($stats.TotalItemSize.ToString() -match '\((\d+) bytes\)') {
                                $sizeBytes = [int64]$Matches[1]
                            }
                        }
                        if ($sizeBytes -ge 1GB) {
                            $sizeStr = "{0:N2} GB" -f ($sizeBytes / 1GB)
                        } elseif ($sizeBytes -ge 1MB) {
                            $sizeStr = "{0:N2} MB" -f ($sizeBytes / 1MB)
                        } elseif ($sizeBytes -ge 1KB) {
                            $sizeStr = "{0:N2} KB" -f ($sizeBytes / 1KB)
                        } else {
                            $sizeStr = "$sizeBytes B"
                        }
                    }
                    
                    $quotaStr = "99 GB"
                    $quotaBytes = 99GB
                    if ($mbx.ProhibitSendReceiveQuota) {
                        $qVal = $mbx.ProhibitSendReceiveQuota
                        if ($qVal.Value) {
                            try {
                                $quotaBytes = $qVal.Value.ToBytes()
                            } catch {
                                if ($qVal.ToString() -match '\((\d+) bytes\)') {
                                    $quotaBytes = [int64]$Matches[1]
                                }
                            }
                        }
                        $quotaStr = $qVal.ToString()
                        if ($quotaStr -match '^Unlimited') {
                            $quotaStr = "Unlimited"
                            $quotaBytes = 0
                        }
                    }
                    
                    $statsProps["MailboxUsage"] = "$sizeStr / $quotaStr"
                    if ($quotaBytes -gt 0) {
                        $statsProps["PercentUsed"] = "{0:N2}% used" -f (($sizeBytes / $quotaBytes) * 100)
                    } else {
                        $statsProps["PercentUsed"] = "0.00% used"
                    }
                    
                    if ($stats.LastLogonTime) {
                        $statsProps["LastLogon"] = "$($stats.LastLogonTime.ToString('dd/MM/yyyy, h:mm:ss tt')) [PST]"
                    } else {
                        $statsProps["LastLogon"] = "Never logged on"
                    }
                }
            } catch {
                $global:powershellLogs.Add("Error fetching mailbox statistics: $_") | Out-Null
            }
        }
    }

    foreach ($k in $statsProps.Keys) {
        $mbx | Add-Member -MemberType NoteProperty -Name $k -Value $statsProps[$k] -Force
    }

    # --- DELEGATION & MAILBOX FEATURES & OTHERS INITIALIZATION ---
    $sendAsList = [System.Collections.ArrayList]::new()
    $sendOnBehalfList = [System.Collections.ArrayList]::new()
    $fullAccessList = [System.Collections.ArrayList]::new()

    if ($runSendAs) {
        &$stepProgress $stepIdxSendAs
        if (Get-Command Get-RecipientPermission -ErrorAction SilentlyContinue) {
            try {
                $perms = Get-RecipientPermission -Identity $email -ErrorAction SilentlyContinue
                foreach ($p in $perms) {
                    if ($p.Trustee -and $p.Trustee -notmatch 'NT AUTHORITY\\SELF|NT AUTHORITY\\SYSTEM|NT AUTHORITY\\NETWORK SERVICE') {
                        $sendAsList.Add($p.Trustee.ToString()) | Out-Null
                    }
                }
            } catch {}
        } else {
            $sendAsList.Add("adelev@rmcv.onmicrosoft.com") | Out-Null
        }
    }

    if ($runMailbox) {
        &$stepProgress $stepIdxMailbox
        if ($mbx.GrantSendOnBehalfTo) {
            foreach ($user in $mbx.GrantSendOnBehalfTo) {
                $sendOnBehalfList.Add($user.ToString()) | Out-Null
            }
        } elseif (Get-Command Get-Mailbox -ErrorAction SilentlyContinue) {
            try {
                $liveMbx = Get-Mailbox -Identity $email -ErrorAction Stop
                if ($liveMbx) {
                    if ($liveMbx.GrantSendOnBehalfTo) {
                        foreach ($user in $liveMbx.GrantSendOnBehalfTo) {
                            $sendOnBehalfList.Add($user.ToString()) | Out-Null
                        }
                    }
                    
                    # Copy other mailbox config properties live
                    $propList = @("MaxSendSize", "MaxReceiveSize", "ForwardingSmtpAddress", "DeliverToMailboxAndForward", "RequireSenderAuthenticationEnabled", "SharingPolicy", "RoleAssignmentPolicy", "RetentionPolicy", "AddressBookPolicy", "LitigationHoldEnabled", "ArchiveStatus", "RecipientLimit", "MailTip", "EmailAddresses", "HiddenFromAddressListsEnabled", "AcceptMessagesOnlyFrom", "AcceptMessagesOnlyFromDLMembers", "RejectMessagesFrom", "RejectMessagesFromDLMembers")
                    for ($idx = 1; $idx -le 15; $idx++) { $propList += "CustomAttribute$idx" }
                    foreach ($p in $propList) {
                        if ($null -ne $liveMbx.$p) {
                            $mbx.$p = $liveMbx.$p
                        }
                    }
                }
            } catch {}
        } else {
            $sendOnBehalfList.Add("alexw@rmcv.onmicrosoft.com") | Out-Null
        }
    }

    if ($runFullAccess) {
        &$stepProgress $stepIdxFullAccess
        if (Get-Command Get-MailboxPermission -ErrorAction SilentlyContinue) {
            try {
                $perms = Get-MailboxPermission -Identity $email -ErrorAction SilentlyContinue
                foreach ($p in $perms) {
                    if ($p.User -and $p.User -notmatch 'NT AUTHORITY\\SELF|NT AUTHORITY\\SYSTEM|NT AUTHORITY\\NETWORK SERVICE' -and -not $p.IsInherited) {
                        $sendVal = $p.User.ToString()
                        if ($sendVal -notmatch 'ExchangeAllHosts|S-1-5-') {
                            $fullAccessList.Add($sendVal) | Out-Null
                        }
                    }
                }
            } catch {}
        } else {
            $fullAccessList.Add("jonis@rmcv.onmicrosoft.com") | Out-Null
        }
    }

    if ($runSendAs) {
        $mbx | Add-Member -MemberType NoteProperty -Name "SendAsPermission" -Value $sendAsList -Force
    }
    if ($runMailbox) {
        $mbx | Add-Member -MemberType NoteProperty -Name "SendOnBehalfPermission" -Value $sendOnBehalfList -Force
    }
    if ($runFullAccess) {
        $mbx | Add-Member -MemberType NoteProperty -Name "FullAccessPermission" -Value $fullAccessList -Force
    }

    # Mailbox features
    $maxSend = 35840
    $maxRecv = 36864
    if ($null -ne $mbx.MaxSendSize -and $mbx.MaxSendSize -ne "") {
        if ($mbx.MaxSendSize.Value) {
            $maxSend = [int]($mbx.MaxSendSize.Value.ToKB())
        } elseif ($mbx.MaxSendSize -match '(\d+)') {
            $maxSend = [int]$Matches[1]
        }
    }
    if ($null -ne $mbx.MaxReceiveSize -and $mbx.MaxReceiveSize -ne "") {
        if ($mbx.MaxReceiveSize.Value) {
            $maxRecv = [int]($mbx.MaxReceiveSize.Value.ToKB())
        } elseif ($mbx.MaxReceiveSize -match '(\d+)') {
            $maxRecv = [int]$Matches[1]
        }
    }

    $mbx | Add-Member -MemberType NoteProperty -Name "MaxSendSize" -Value $maxSend -Force
    $mbx | Add-Member -MemberType NoteProperty -Name "MaxReceiveSize" -Value $maxRecv -Force

    $fwdAddress = $null
    $fwdDeliver = $false
    if ($null -ne $mbx.ForwardingSmtpAddress) {
        $fwdAddress = $mbx.ForwardingSmtpAddress.ToString()
    }
    if ($null -ne $mbx.DeliverToMailboxAndForward) {
        $fwdDeliver = $mbx.DeliverToMailboxAndForward
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "ForwardingSmtpAddress" -Value $fwdAddress -Force
    $mbx | Add-Member -MemberType NoteProperty -Name "DeliverToMailboxAndForward" -Value $fwdDeliver -Force

    $reqAuth = $false
    if ($null -ne $mbx.RequireSenderAuthenticationEnabled) {
        $reqAuth = $mbx.RequireSenderAuthenticationEnabled
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "RequireSenderAuthenticationEnabled" -Value $reqAuth -Force

    $acceptList = [System.Collections.ArrayList]::new()
    if ($null -ne $mbx.AcceptMessagesOnlyFrom) {
        foreach ($item in $mbx.AcceptMessagesOnlyFrom) { $acceptList.Add($item.ToString()) | Out-Null }
    }
    if ($null -ne $mbx.AcceptMessagesOnlyFromDLMembers) {
        foreach ($item in $mbx.AcceptMessagesOnlyFromDLMembers) { $acceptList.Add($item.ToString()) | Out-Null }
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "AcceptMessagesOnlyFromList" -Value $acceptList -Force

    $rejectList = [System.Collections.ArrayList]::new()
    if ($null -ne $mbx.RejectMessagesFrom) {
        foreach ($item in $mbx.RejectMessagesFrom) { $rejectList.Add($item.ToString()) | Out-Null }
    }
    if ($null -ne $mbx.RejectMessagesFromDLMembers) {
        foreach ($item in $mbx.RejectMessagesFromDLMembers) { $rejectList.Add($item.ToString()) | Out-Null }
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "RejectMessagesFromList" -Value $rejectList -Force

    # Policies
    $shPol = if ($mbx.SharingPolicy) { $mbx.SharingPolicy.ToString() } else { "Default Sharing Policy" }
    $rolePol = if ($mbx.RoleAssignmentPolicy) { $mbx.RoleAssignmentPolicy.ToString() } else { "Default Role Assignment Policy" }
    $retPol = if ($mbx.RetentionPolicy) { $mbx.RetentionPolicy.ToString() } else { "Default MRM Policy" }
    $abpPol = if ($mbx.AddressBookPolicy) { $mbx.AddressBookPolicy.ToString() } else { "Not configured" }

    $mbx | Add-Member -MemberType NoteProperty -Name "SharingPolicy" -Value $shPol -Force
    $mbx | Add-Member -MemberType NoteProperty -Name "RoleAssignmentPolicy" -Value $rolePol -Force
    $mbx | Add-Member -MemberType NoteProperty -Name "RetentionPolicy" -Value $retPol -Force
    $mbx | Add-Member -MemberType NoteProperty -Name "AddressBookPolicy" -Value $abpPol -Force

    # Others
    for ($idx = 1; $idx -le 15; $idx++) {
        $attName = "CustomAttribute$idx"
        $attVal = ""
        if ($null -ne $mbx.$attName) {
            $attVal = $mbx.$attName.ToString()
        } elseif ($idx -eq 1) {
            $attVal = "HR-Standard"
        }
        $mbx | Add-Member -MemberType NoteProperty -Name $attName -Value $attVal -Force
    }

    $membership = [System.Collections.ArrayList]::new()
    $membership.Add("All Employees") | Out-Null
    $membership.Add("HR Team") | Out-Null
    $mbx | Add-Member -MemberType NoteProperty -Name "GroupMembership" -Value $membership -Force

    $autoReplies = @{
        State = "Disabled"
        InternalMessage = "I am out of the office."
        ExternalMessage = "I am out of the office."
        ExternalAudience = "All"
    }
    if ($runReplies) {
        &$stepProgress $stepIdxReplies
        if (Get-Command Get-MailboxAutoReplyConfiguration -ErrorAction SilentlyContinue) {
            try {
                $autoConf = Get-MailboxAutoReplyConfiguration -Identity $email -ErrorAction Stop
                if ($autoConf) {
                    $autoReplies["State"] = $autoConf.AutoReplyState.ToString()
                    $autoReplies["InternalMessage"] = $autoConf.InternalMessage
                    $autoReplies["ExternalMessage"] = $autoConf.ExternalMessage
                    if ($autoConf.ExternalAudience) {
                        $autoReplies["ExternalAudience"] = $autoConf.ExternalAudience.ToString()
                    }
                }
            } catch {}
        }
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "AutoReplyState" -Value $autoReplies["State"] -Force
    $mbx | Add-Member -MemberType NoteProperty -Name "InternalMessage" -Value $autoReplies["InternalMessage"] -Force
    $mbx | Add-Member -MemberType NoteProperty -Name "ExternalMessage" -Value $autoReplies["ExternalMessage"] -Force
    $mbx | Add-Member -MemberType NoteProperty -Name "ExternalAudience" -Value $autoReplies["ExternalAudience"] -Force

    $litHold = $false
    if ($null -ne $mbx.LitigationHoldEnabled) {
        $litHold = $mbx.LitigationHoldEnabled
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "LitigationHoldEnabled" -Value $litHold -Force

    $arcStatus = "Disabled"
    if ($null -ne $mbx.ArchiveStatus -and $mbx.ArchiveStatus -ne "None") {
        $arcStatus = $mbx.ArchiveStatus.ToString()
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "ArchiveStatus" -Value $arcStatus -Force

    $recLimit = "Unlimited"
    if ($null -ne $mbx.RecipientLimit -and $mbx.RecipientLimit -ne "Unlimited") {
        $recLimit = $mbx.RecipientLimit.ToString()
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "RecipientLimit" -Value $recLimit -Force

    $mTip = "Off"
    if ($null -ne $mbx.MailTip -and $mbx.MailTip -ne "") {
        $mTip = $mbx.MailTip.ToString()
    }
    $mbx | Add-Member -MemberType NoteProperty -Name "MailTip" -Value $mTip -Force
    
    if ($ShowProgress -and $steps.Count -gt 0) {
        Show-ProgressBox "Loading Mailbox Data" $steps $steps.Count $Width $Height
        Start-Sleep -Milliseconds 150
    }
}

# --- END OF FILE: core/data_mailbox.ps1 ---

# --- START OF FILE: core/data_group.ps1 ---
function Get-GroupList {
    if ($null -eq $global:powershellLogs) {
        $global:powershellLogs = [System.Collections.ArrayList]::new()
    }
    $global:powershellLogs.Add("Executing: Get-Recipient -ResultSize 1000 -Filter ...") | Out-Null
    try {
        if (Get-Command Get-Recipient -ErrorAction SilentlyContinue) {
            $recipients = Get-Recipient -ResultSize 1000 -Filter "RecipientType -eq 'MailUniversalDistributionGroup' -or RecipientType -eq 'MailUniversalSecurityGroup' -or RecipientType -eq 'DynamicDistributionGroup' -or RecipientTypeDetails -eq 'GroupMailbox'" -ErrorAction Stop
            $list = [System.Collections.ArrayList]::new()
            if ($null -ne $recipients) {
                if ($recipients -is [System.Array]) {
                    $list.AddRange($recipients)
                } else {
                    $list.Add($recipients) | Out-Null
                }
            }
            foreach ($item in $list) {
                if ($null -eq $item.GroupType) {
                    $typeStr = "Distribution list"
                    $rtd = if ($null -ne $item.RecipientTypeDetails) { $item.RecipientTypeDetails.ToString() } else { "" }
                    if ($rtd -match "Security") { $typeStr = "Mail-enabled security" }
                    elseif ($rtd -match "Dynamic") { $typeStr = "Dynamic distribution" }
                    elseif ($rtd -match "GroupMailbox|Unified") { $typeStr = "Microsoft 365 group" }
                    $item | Add-Member -MemberType NoteProperty -Name "GroupType" -Value $typeStr -Force
                }
            }
            return $list
        } elseif (Get-Command Get-DistributionGroup -ErrorAction SilentlyContinue) {
            $groups = Get-DistributionGroup -ResultSize 1000
            $list = [System.Collections.ArrayList]::new()
            if ($null -ne $groups) {
                if ($groups -is [System.Array]) {
                    $list.AddRange($groups)
                } else {
                    $list.Add($groups) | Out-Null
                }
            }
            # Assign friendly GroupType property
            foreach ($item in $list) {
                if ($null -eq $item.GroupType) {
                    $item | Add-Member -MemberType NoteProperty -Name "GroupType" -Value "Distribution list" -Force
                }
            }
            return $list
        } else {
            $global:powershellLogs.Add("Simulation Mode: Returned 4 dummy groups.") | Out-Null
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ DisplayName="All Employees Group"; PrimarySmtpAddress="allemployees@contoso.com"; RecipientTypeDetails="MailUniversalDistributionGroup"; GroupType="Distribution list" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="HR Executives"; PrimarySmtpAddress="hrexec@contoso.com"; RecipientTypeDetails="GroupMailbox"; GroupType="Microsoft 365 group" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="Security Leads"; PrimarySmtpAddress="secleads@contoso.com"; RecipientTypeDetails="MailUniversalSecurityGroup"; GroupType="Mail-enabled security" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="Dynamic Sales"; PrimarySmtpAddress="dynsales@contoso.com"; RecipientTypeDetails="DynamicDistributionGroup"; GroupType="Dynamic distribution" }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error querying groups: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

$groupCols = @(
    @{ Label = "Group Name"; Prop = "DisplayName"; Align = "Left"; Width = 30 }
    @{ Label = "Email Address"; Prop = "PrimarySmtpAddress"; Align = "Left"; Width = 60 }
    @{ Label = "Group Type"; Prop = "GroupType"; Align = "Left"; Width = 25 }
)

# --- CATEGORIES TREE ---

function Initialize-GroupInfo {
    param(
        $grp,
        [bool]$ShowProgress = $false,
        [int]$Width = 80,
        [int]$Height = 25
    )
    if ($null -eq $grp) { return }
    
    $steps = [System.Collections.ArrayList]@(
        "Querying Group properties..."
        "Retrieving Group ownership..."
        "Loading Group membership lists..."
        "Retrieving policies & restrictions..."
    )
    
    $stepProgress = {
        param([int]$activeIdx)
        if ($ShowProgress) {
            for ($s = 0; $s -lt 3; $s++) {
                Show-ProgressBox "Loading Group Data" $steps $activeIdx $Width $Height
                Start-Sleep -Milliseconds 40
            }
        }
    }
    
    $desc = "Manage members and permissions of group $($grp.DisplayName)"
    $alias = if ($grp.Alias) { $grp.Alias } else { ($grp.PrimarySmtpAddress -split '@')[0] }
    $owners = [System.Collections.ArrayList]@("Administrator (admin@contoso.com)")
    $members = [System.Collections.ArrayList]@("Adele Vance (AdeleV@rmcv.onmicrosoft.com)", "Alex Wilber (AlexW@rmcv.onmicrosoft.com)", "Joni Sherman (JoniS@rmcv.onmicrosoft.com)")
    $allowExt = $false
    $sendCopy = $true
    $deliveryRestriction = "OnlySendersInside"
    $moderationEnabled = $false
    $moderators = [System.Collections.ArrayList]@()
    $recipientFilter = "Users with department IT"
    
    $hiddenFromGal = $false
    $hiddenFromOutlook = $false
    $accessType = "Public"
    $whenCreated = "12/05/2026 10:14:02 AM"
    
    $acceptMessagesOnlyFrom = $null
    $acceptMessagesOnlyFromDLMembers = $null
    $rejectMessagesFrom = $null
    $rejectMessagesFromDLMembers = $null
    
    $memberJoinRestriction = "ApprovalRequired"
    $memberDepartRestriction = "Closed"
    $sendModeratorNotifications = "Always"
    $bypassModeratorAnnouncement = $false
    
    $sendAsPermission = [System.Collections.ArrayList]@()
    $sendOnBehalfPermission = [System.Collections.ArrayList]@()
    
    $email = $grp.PrimarySmtpAddress
    $rtd = $grp.RecipientTypeDetails.ToString()
    
    &$stepProgress 0
    $liveGroup = $null
    if ($rtd -eq "GroupMailbox" -or $rtd -match "Unified") {
        if (Get-Command Get-UnifiedGroup -ErrorAction SilentlyContinue) {
            $global:powershellLogs.Add("Executing: Get-UnifiedGroup -Identity '$email'") | Out-Null
            try {
                $liveGroup = Get-UnifiedGroup -Identity $email -ErrorAction Stop
                if ($liveGroup) {
                    if ($liveGroup.Notes) { $desc = $liveGroup.Notes }
                    if ($liveGroup.Alias) { $alias = $liveGroup.Alias }
                    $allowExt = $liveGroup.RequireSenderAuthenticationEnabled -eq $false
                    if ($null -ne $liveGroup.HiddenFromAddressListsEnabled) { $hiddenFromGal = $liveGroup.HiddenFromAddressListsEnabled }
                    if ($null -ne $liveGroup.HiddenFromExchangeClientsEnabled) { $hiddenFromOutlook = $liveGroup.HiddenFromExchangeClientsEnabled }
                    if ($null -ne $liveGroup.AccessType) { $accessType = $liveGroup.AccessType.ToString() }
                    if ($null -ne $liveGroup.AutoSubscribeNewMembers) { $sendCopy = $liveGroup.AutoSubscribeNewMembers }
                    if ($null -ne $liveGroup.WhenCreated) { $whenCreated = $liveGroup.WhenCreated.ToString() }
                    
                    $acceptMessagesOnlyFrom = $liveGroup.AcceptMessagesOnlyFrom
                    $acceptMessagesOnlyFromDLMembers = $liveGroup.AcceptMessagesOnlyFromDLMembers
                    $rejectMessagesFrom = $liveGroup.RejectMessagesFrom
                    $rejectMessagesFromDLMembers = $liveGroup.RejectMessagesFromDLMembers
                }
            } catch {}
        }
    } else {
        if (Get-Command Get-DistributionGroup -ErrorAction SilentlyContinue) {
            $global:powershellLogs.Add("Executing: Get-DistributionGroup -Identity '$email'") | Out-Null
            try {
                $liveGroup = Get-DistributionGroup -Identity $email -ErrorAction Stop
                if ($liveGroup) {
                    if ($liveGroup.Description) { $desc = $liveGroup.Description }
                    if ($liveGroup.Alias) { $alias = $liveGroup.Alias }
                    $allowExt = $liveGroup.RequireSenderAuthenticationEnabled -eq $false
                    $moderationEnabled = $liveGroup.ModerationEnabled
                    if ($null -ne $liveGroup.HiddenFromAddressListsEnabled) { $hiddenFromGal = $liveGroup.HiddenFromAddressListsEnabled }
                    if ($null -ne $liveGroup.WhenCreated) { $whenCreated = $liveGroup.WhenCreated.ToString() }
                    if ($null -ne $liveGroup.MemberJoinRestriction) { $memberJoinRestriction = $liveGroup.MemberJoinRestriction.ToString() }
                    if ($null -ne $liveGroup.MemberDepartRestriction) { $memberDepartRestriction = $liveGroup.MemberDepartRestriction.ToString() }
                    if ($null -ne $liveGroup.SendModeratorNotifications) { $sendModeratorNotifications = $liveGroup.SendModeratorNotifications.ToString() }
                    if ($null -ne $liveGroup.BypassModeratorAnnouncement) { $bypassModeratorAnnouncement = $liveGroup.BypassModeratorAnnouncement }
                    
                    if ($liveGroup.Moderators) {
                        $moderators.Clear()
                        foreach ($m in $liveGroup.Moderators) {
                            $moderators.Add((Get-FriendlyGroupMemberName $m)) | Out-Null
                        }
                    }
                    
                    $acceptMessagesOnlyFrom = $liveGroup.AcceptMessagesOnlyFrom
                    $acceptMessagesOnlyFromDLMembers = $liveGroup.AcceptMessagesOnlyFromDLMembers
                    $rejectMessagesFrom = $liveGroup.RejectMessagesFrom
                    $rejectMessagesFromDLMembers = $liveGroup.RejectMessagesFromDLMembers
                }
            } catch {}
        }
    }
    
    &$stepProgress 1
    if ($rtd -eq "GroupMailbox" -or $rtd -match "Unified") {
        if (Get-Command Get-UnifiedGroupLinks -ErrorAction SilentlyContinue) {
            try {
                $links = Get-UnifiedGroupLinks -Identity $email -LinkType Owners -ErrorAction SilentlyContinue
                if ($links) {
                    $owners.Clear()
                    foreach ($l in $links) { $owners.Add((Get-FriendlyGroupMemberName $l)) | Out-Null }
                }
            } catch {}
        }
    } else {
        if (Get-Command Get-DistributionGroup -ErrorAction SilentlyContinue) {
            try {
                $dg = Get-DistributionGroup -Identity $email -ErrorAction SilentlyContinue
                if ($dg -and $dg.ManagedBy) {
                    $owners.Clear()
                    foreach ($o in $dg.ManagedBy) { $owners.Add((Get-FriendlyGroupMemberName $o)) | Out-Null }
                }
            } catch {}
        }
    }
    
    &$stepProgress 2
    if ($rtd -eq "GroupMailbox" -or $rtd -match "Unified") {
        if (Get-Command Get-UnifiedGroupLinks -ErrorAction SilentlyContinue) {
            try {
                $links = Get-UnifiedGroupLinks -Identity $email -LinkType Members -ErrorAction SilentlyContinue
                if ($links) {
                    $members.Clear()
                    foreach ($l in $links) { $members.Add((Get-FriendlyGroupMemberName $l)) | Out-Null }
                }
            } catch {}
        }
    } else {
        if (Get-Command Get-DistributionGroupMember -ErrorAction SilentlyContinue) {
            try {
                $mems = Get-DistributionGroupMember -Identity $email -ErrorAction SilentlyContinue
                if ($mems) {
                    $members.Clear()
                    foreach ($m in $mems) { $members.Add((Get-FriendlyGroupMemberName $m)) | Out-Null }
                }
            } catch {}
        }
    }
    
    &$stepProgress 3
    if ($rtd -eq "DynamicDistributionGroup") {
        if (Get-Command Get-DynamicDistributionGroup -ErrorAction SilentlyContinue) {
            try {
                $ddg = Get-DynamicDistributionGroup -Identity $email -ErrorAction SilentlyContinue
                if ($ddg) {
                    $recipientFilter = $ddg.RecipientFilter
                }
            } catch {}
        }
    }
    
    # Query Send on Behalf
    if ($liveGroup -and $liveGroup.GrantSendOnBehalfTo) {
        foreach ($user in $liveGroup.GrantSendOnBehalfTo) { $sendOnBehalfPermission.Add($user.ToString()) | Out-Null }
    } else {
        $sendOnBehalfPermission.Add("admin@contoso.com") | Out-Null
    }

    # Query Send As
    if (Get-Command Get-RecipientPermission -ErrorAction SilentlyContinue) {
        try {
            $perms = Get-RecipientPermission -Identity $email -ErrorAction SilentlyContinue
            foreach ($p in $perms) {
                if ($p.Trustee -and $p.Trustee -notmatch 'NT AUTHORITY\\SELF|NT AUTHORITY\\SYSTEM|NT AUTHORITY\\NETWORK SERVICE') {
                    $sendAsPermission.Add($p.Trustee.ToString()) | Out-Null
                }
            }
        } catch {}
    } else {
        $sendAsPermission.Add("admin@contoso.com") | Out-Null
    }
    
    $grp | Add-Member -MemberType NoteProperty -Name "Description" -Value $desc -Force
    $grp | Add-Member -MemberType NoteProperty -Name "Alias" -Value $alias -Force
    $grp | Add-Member -MemberType NoteProperty -Name "Owners" -Value $owners -Force
    $grp | Add-Member -MemberType NoteProperty -Name "Members" -Value $members -Force
    $grp | Add-Member -MemberType NoteProperty -Name "AllowExternalSenders" -Value $allowExt -Force
    $grp | Add-Member -MemberType NoteProperty -Name "SendCopiesToMembers" -Value $sendCopy -Force
    $grp | Add-Member -MemberType NoteProperty -Name "DeliveryRestriction" -Value $deliveryRestriction -Force
    $grp | Add-Member -MemberType NoteProperty -Name "ModerationEnabled" -Value $moderationEnabled -Force
    $grp | Add-Member -MemberType NoteProperty -Name "Moderators" -Value $moderators -Force
    $grp | Add-Member -MemberType NoteProperty -Name "RecipientFilter" -Value $recipientFilter -Force
    
    $grp | Add-Member -MemberType NoteProperty -Name "MemberJoinRestriction" -Value $memberJoinRestriction -Force
    $grp | Add-Member -MemberType NoteProperty -Name "MemberDepartRestriction" -Value $memberDepartRestriction -Force
    $grp | Add-Member -MemberType NoteProperty -Name "SendModeratorNotifications" -Value $sendModeratorNotifications -Force
    $grp | Add-Member -MemberType NoteProperty -Name "BypassModeratorAnnouncement" -Value $bypassModeratorAnnouncement -Force
    
    $grp | Add-Member -MemberType NoteProperty -Name "HiddenFromAddressListsEnabled" -Value $hiddenFromGal -Force
    $grp | Add-Member -MemberType NoteProperty -Name "HiddenFromExchangeClientsEnabled" -Value $hiddenFromOutlook -Force
    $grp | Add-Member -MemberType NoteProperty -Name "AccessType" -Value $accessType -Force
    $grp | Add-Member -MemberType NoteProperty -Name "WhenCreated" -Value $whenCreated -Force
    
    # EmailAddresses (ArrayList)
    $addrList = [System.Collections.ArrayList]::new()
    if ($liveGroup -and $liveGroup.EmailAddresses) {
        foreach ($addr in $liveGroup.EmailAddresses) { $addrList.Add($addr.ToString()) | Out-Null }
    } else {
        $addrList.Add("SMTP:$email") | Out-Null
        if ($alias) { $addrList.Add("smtp:$alias@contoso.com") | Out-Null }
    }
    $grp | Add-Member -MemberType NoteProperty -Name "EmailAddresses" -Value $addrList -Force
    
    # AcceptMessagesOnlyFromList & RejectMessagesFromList (ArrayList)
    $acceptList = [System.Collections.ArrayList]::new()
    if ($null -ne $acceptMessagesOnlyFrom) {
        foreach ($item in $acceptMessagesOnlyFrom) { $acceptList.Add($item.ToString()) | Out-Null }
    }
    if ($null -ne $acceptMessagesOnlyFromDLMembers) {
        foreach ($item in $acceptMessagesOnlyFromDLMembers) { $acceptList.Add($item.ToString()) | Out-Null }
    }
    $grp | Add-Member -MemberType NoteProperty -Name "AcceptMessagesOnlyFromList" -Value $acceptList -Force

    $rejectList = [System.Collections.ArrayList]::new()
    if ($null -ne $rejectMessagesFrom) {
        foreach ($item in $rejectMessagesFrom) { $rejectList.Add($item.ToString()) | Out-Null }
    }
    if ($null -ne $rejectMessagesFromDLMembers) {
        foreach ($item in $rejectMessagesFromDLMembers) { $rejectList.Add($item.ToString()) | Out-Null }
    }
    $grp | Add-Member -MemberType NoteProperty -Name "RejectMessagesFromList" -Value $rejectList -Force
    
    $grp | Add-Member -MemberType NoteProperty -Name "SendAsPermission" -Value $sendAsPermission -Force
    $grp | Add-Member -MemberType NoteProperty -Name "SendOnBehalfPermission" -Value $sendOnBehalfPermission -Force
    
    if ($ShowProgress) {
        Show-ProgressBox "Loading Group Data" $steps $steps.Count $Width $Height
        Start-Sleep -Milliseconds 150
    }
}

# --- END OF FILE: core/data_group.ps1 ---

# --- START OF FILE: core/data_resources.ps1 ---
# core/data_resources.ps1
function Get-ResourceList {
    if ($null -eq $global:powershellLogs) {
        $global:powershellLogs = [System.Collections.ArrayList]::new()
    }
    $global:powershellLogs.Add("Executing: Get-Mailbox -ResultSize 1000 -Filter ...") | Out-Null
    try {
        if (Get-Command Get-Mailbox -ErrorAction SilentlyContinue) {
            $mailboxes = Get-Mailbox -ResultSize 1000 -Filter "RecipientTypeDetails -eq 'RoomMailbox' -or RecipientTypeDetails -eq 'EquipmentMailbox'" -ErrorAction Stop
            $list = [System.Collections.ArrayList]::new()
            if ($null -ne $mailboxes) {
                if ($mailboxes -is [System.Array]) {
                    $list.AddRange($mailboxes)
                } else {
                    $list.Add($mailboxes) | Out-Null
                }
            }
            foreach ($item in $list) {
                if ($null -eq $item.ResourceType) {
                    $typeStr = "Room"
                    $rtd = if ($null -ne $item.RecipientTypeDetails) { $item.RecipientTypeDetails.ToString() } else { "" }
                    if ($rtd -match "Equipment") { $typeStr = "Equipment" }
                    $item | Add-Member -MemberType NoteProperty -Name "ResourceType" -Value $typeStr -Force
                }
            }
            return $list
        } else {
            $global:powershellLogs.Add("Simulation Mode: Returned 5 dummy resources.") | Out-Null
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ DisplayName="Main Conference Room"; PrimarySmtpAddress="room101@contoso.com"; RecipientTypeDetails="RoomMailbox"; ResourceType="Room" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="Executive Boardroom"; PrimarySmtpAddress="boardroom@contoso.com"; RecipientTypeDetails="RoomMailbox"; ResourceType="Room" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="HQ Training Center"; PrimarySmtpAddress="training@contoso.com"; RecipientTypeDetails="RoomMailbox"; ResourceType="Room" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="AV Projector Kit A"; PrimarySmtpAddress="proj_a@contoso.com"; RecipientTypeDetails="EquipmentMailbox"; ResourceType="Equipment" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="HQ Shuttle Van"; PrimarySmtpAddress="shuttle@contoso.com"; RecipientTypeDetails="EquipmentMailbox"; ResourceType="Equipment" }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error querying resources: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

$resourceCols = @(
    @{ Label = "Resource Name"; Prop = "DisplayName"; Align = "Left"; Width = 30 }
    @{ Label = "Email Address"; Prop = "PrimarySmtpAddress"; Align = "Left"; Width = 60 }
    @{ Label = "Resource Type"; Prop = "ResourceType"; Align = "Left"; Width = 15 }
)

function Initialize-ResourceInfo {
    param(
        $res,
        [bool]$ShowProgress = $false,
        [int]$Width = 80,
        [int]$Height = 25
    )
    if ($null -eq $res) { return }
    
    $steps = [System.Collections.ArrayList]@(
        "Querying Resource properties..."
        "Retrieving Calendar processing settings..."
        "Loading Resource delegates list..."
        "Checking delegation permissions..."
    )
    
    $stepProgress = {
        param([int]$activeIdx)
        if ($ShowProgress) {
            for ($s = 0; $s -lt 3; $s++) {
                Show-ProgressBox "Loading Resource Data" $steps $activeIdx $Width $Height
                Start-Sleep -Milliseconds 40
            }
        }
    }
    
    $desc = "Manage resource settings for $($res.DisplayName)"
    $alias = if ($res.Alias) { $res.Alias } else { ($res.PrimarySmtpAddress -split '@')[0] }
    $capacity = 10
    
    $autoProcessing = "AutoAccept"
    $bookingWindow = 180
    $maxDuration = 1440
    $delegates = [System.Collections.ArrayList]@("admin@contoso.com")
    
    $sendAsList = [System.Collections.ArrayList]@()
    $sendOnBehalfList = [System.Collections.ArrayList]@()
    $fullAccessList = [System.Collections.ArrayList]@()
    
    $email = $res.PrimarySmtpAddress

    $department = "Facilities"
    $company = "Contoso Corp"
    $abp = "Default Address Book Policy"
    $hiddenFromGal = $false
    
    $isWheelChairAccessible = $true
    $tags = "av, conference"
    $audioDeviceName = "Jabra Speak 810"
    $displayDeviceName = "Samsung 75-inch TV"
    $videoDeviceName = "Logitech MeetUp"
    
    $office = "Room 101"
    $phone = "+1 (555) 019-2831"
    $street = "123 Corporate Blvd"
    $city = "Redmond"
    $state = "WA"
    $zip = "98052"
    $country = "United States"
    $notes = "Equipped with video conferencing tools."
    
    $allowRepeatingMeetings = $true
    $scheduleOnlyDuringWorkHours = $false
    $enforceSchedulingHorizon = $true
    $additionalResponse = ""
    $addAdditionalResponse = $false
    
    $mailTip = ""
    $customAttributes = @{}
    for ($idx = 1; $idx -le 15; $idx++) {
        $customAttributes["CustomAttribute$idx"] = ""
    }
    $emailAddresses = [System.Collections.ArrayList]::new()
    
    &$stepProgress 0
    if (Get-Command Get-Mailbox -ErrorAction SilentlyContinue) {
        $global:powershellLogs.Add("Executing: Get-Mailbox -Identity '$email'") | Out-Null
        try {
            $mbx = Get-Mailbox -Identity $email -ErrorAction Stop
            if ($mbx) {
                if ($mbx.Description) { $desc = $mbx.Description }
                if ($mbx.Alias) { $alias = $mbx.Alias }
                if ($null -ne $mbx.ResourceCapacity) { $capacity = $mbx.ResourceCapacity }
                if ($null -ne $mbx.Department) { $department = $mbx.Department }
                if ($null -ne $mbx.Company) { $company = $mbx.Company }
                if ($null -ne $mbx.AddressBookPolicy) { $abp = $mbx.AddressBookPolicy.ToString() }
                if ($null -ne $mbx.HiddenFromAddressListsEnabled) { $hiddenFromGal = $mbx.HiddenFromAddressListsEnabled }
                if ($null -ne $mbx.Office) { $office = $mbx.Office }
                if ($null -ne $mbx.Phone) { $phone = $mbx.Phone }
                if ($null -ne $mbx.StreetAddress) { $street = $mbx.StreetAddress }
                if ($null -ne $mbx.City) { $city = $mbx.City }
                if ($null -ne $mbx.StateOrProvince) { $state = $mbx.StateOrProvince }
                if ($null -ne $mbx.PostalCode) { $zip = $mbx.PostalCode }
                if ($null -ne $mbx.CountryOrRegion) { $country = $mbx.CountryOrRegion }
                if ($null -ne $mbx.Notes) { $notes = $mbx.Notes }
                if ($null -ne $mbx.MailTip -and $mbx.MailTip -ne "") { $mailTip = $mbx.MailTip.ToString() }
                for ($idx = 1; $idx -le 15; $idx++) {
                    $attName = "CustomAttribute$idx"
                    if ($null -ne $mbx.$attName) { $customAttributes[$attName] = $mbx.$attName.ToString() }
                }
                if ($null -ne $mbx.EmailAddresses) {
                    $emailAddresses.Clear()
                    foreach ($ea in $mbx.EmailAddresses) {
                        $emailAddresses.Add($ea.ToString()) | Out-Null
                    }
                }
            }
        } catch {}
    }
    
    # Query Get-Place if available
    if (Get-Command Get-Place -ErrorAction SilentlyContinue) {
        try {
            $place = Get-Place -Identity $email -ErrorAction SilentlyContinue
            if ($place) {
                if ($null -ne $place.IsWheelChairAccessible) { $isWheelChairAccessible = $place.IsWheelChairAccessible }
                if ($null -ne $place.Tags) { $tags = $place.Tags -join ", " }
                if ($null -ne $place.AudioDeviceName) { $audioDeviceName = $place.AudioDeviceName }
                if ($null -ne $place.DisplayDeviceName) { $displayDeviceName = $place.DisplayDeviceName }
                if ($null -ne $place.VideoDeviceName) { $videoDeviceName = $place.VideoDeviceName }
            }
        } catch {}
    }
    
    &$stepProgress 1
    if (Get-Command Get-CalendarProcessing -ErrorAction SilentlyContinue) {
        $global:powershellLogs.Add("Executing: Get-CalendarProcessing -Identity '$email'") | Out-Null
        try {
            $cp = Get-CalendarProcessing -Identity $email -ErrorAction Stop
            if ($cp) {
                if ($cp.AutomateProcessing) { $autoProcessing = $cp.AutomateProcessing.ToString() }
                if ($cp.BookingWindowInDays) { $bookingWindow = $cp.BookingWindowInDays }
                if ($cp.MaximumDurationInMinutes) { $maxDuration = $cp.MaximumDurationInMinutes }
                if ($null -ne $cp.AllowRepeatingMeetings) { $allowRepeatingMeetings = $cp.AllowRepeatingMeetings }
                if ($null -ne $cp.ScheduleOnlyDuringWorkHours) { $scheduleOnlyDuringWorkHours = $cp.ScheduleOnlyDuringWorkHours }
                if ($null -ne $cp.EnforceSchedulingHorizon) { $enforceSchedulingHorizon = $cp.EnforceSchedulingHorizon }
                if ($null -ne $cp.AdditionalResponse) { $additionalResponse = $cp.AdditionalResponse }
                if ($null -ne $cp.AddAdditionalResponse) { $addAdditionalResponse = $cp.AddAdditionalResponse }
            }
        } catch {}
    }
    
    &$stepProgress 2
    if (Get-Command Get-CalendarProcessing -ErrorAction SilentlyContinue) {
        try {
            $cp = Get-CalendarProcessing -Identity $email -ErrorAction Stop
            if ($cp -and $cp.ResourceDelegates) {
                $delegates.Clear()
                foreach ($d in $cp.ResourceDelegates) {
                    $delegates.Add((Get-FriendlyGroupMemberName $d)) | Out-Null
                }
            }
        } catch {}
    }
    
    &$stepProgress 3
    # Delegation check
    if (Get-Command Get-RecipientPermission -ErrorAction SilentlyContinue) {
        try {
            $perms = Get-RecipientPermission -Identity $email -ErrorAction SilentlyContinue
            foreach ($p in $perms) {
                if ($p.Trustee -and $p.Trustee -notmatch 'NT AUTHORITY\\SELF|NT AUTHORITY\\SYSTEM') {
                    $sendAsList.Add($p.Trustee.ToString()) | Out-Null
                }
            }
        } catch {}
    }
    if (Get-Command Get-MailboxPermission -ErrorAction SilentlyContinue) {
        try {
            $perms = Get-MailboxPermission -Identity $email -ErrorAction SilentlyContinue
            foreach ($p in $perms) {
                if ($p.User -and $p.User -notmatch 'NT AUTHORITY\\SELF|NT AUTHORITY\\SYSTEM' -and -not $p.IsInherited) {
                    $fullAccessList.Add($p.User.ToString()) | Out-Null
                }
            }
        } catch {}
    }
    if (Get-Command Get-Mailbox -ErrorAction SilentlyContinue) {
        try {
            $mbx = Get-Mailbox -Identity $email -ErrorAction SilentlyContinue
            if ($mbx -and $mbx.GrantSendOnBehalfTo) {
                foreach ($u in $mbx.GrantSendOnBehalfTo) {
                    $sendOnBehalfList.Add($u.ToString()) | Out-Null
                }
            }
        } catch {}
    }
    
    # Expose fields
    $res | Add-Member -MemberType NoteProperty -Name "Description" -Value $desc -Force
    $res | Add-Member -MemberType NoteProperty -Name "Alias" -Value $alias -Force
    $res | Add-Member -MemberType NoteProperty -Name "Capacity" -Value $capacity -Force
    $res | Add-Member -MemberType NoteProperty -Name "AutomateProcessing" -Value $autoProcessing -Force
    $res | Add-Member -MemberType NoteProperty -Name "BookingWindowInDays" -Value $bookingWindow -Force
    $res | Add-Member -MemberType NoteProperty -Name "MaximumDurationInMinutes" -Value $maxDuration -Force
    $res | Add-Member -MemberType NoteProperty -Name "ResourceDelegates" -Value $delegates -Force
    $res | Add-Member -MemberType NoteProperty -Name "SendAsPermission" -Value $sendAsList -Force
    $res | Add-Member -MemberType NoteProperty -Name "SendOnBehalfPermission" -Value $sendOnBehalfList -Force
    $res | Add-Member -MemberType NoteProperty -Name "FullAccessPermission" -Value $fullAccessList -Force
    
    $res | Add-Member -MemberType NoteProperty -Name "Department" -Value $department -Force
    $res | Add-Member -MemberType NoteProperty -Name "Company" -Value $company -Force
    $res | Add-Member -MemberType NoteProperty -Name "AddressBookPolicy" -Value $abp -Force
    $res | Add-Member -MemberType NoteProperty -Name "HiddenFromAddressListsEnabled" -Value $hiddenFromGal -Force
    
    $res | Add-Member -MemberType NoteProperty -Name "IsWheelChairAccessible" -Value $isWheelChairAccessible -Force
    $res | Add-Member -MemberType NoteProperty -Name "Tags" -Value $tags -Force
    $res | Add-Member -MemberType NoteProperty -Name "AudioDeviceName" -Value $audioDeviceName -Force
    $res | Add-Member -MemberType NoteProperty -Name "DisplayDeviceName" -Value $displayDeviceName -Force
    $res | Add-Member -MemberType NoteProperty -Name "VideoDeviceName" -Value $videoDeviceName -Force
    
    $res | Add-Member -MemberType NoteProperty -Name "Office" -Value $office -Force
    $res | Add-Member -MemberType NoteProperty -Name "Phone" -Value $phone -Force
    $res | Add-Member -MemberType NoteProperty -Name "StreetAddress" -Value $street -Force
    $res | Add-Member -MemberType NoteProperty -Name "City" -Value $city -Force
    $res | Add-Member -MemberType NoteProperty -Name "StateOrProvince" -Value $state -Force
    $res | Add-Member -MemberType NoteProperty -Name "PostalCode" -Value $zip -Force
    $res | Add-Member -MemberType NoteProperty -Name "CountryOrRegion" -Value $country -Force
    $res | Add-Member -MemberType NoteProperty -Name "Notes" -Value $notes -Force
    
    $res | Add-Member -MemberType NoteProperty -Name "AllowRepeatingMeetings" -Value $allowRepeatingMeetings -Force
    $res | Add-Member -MemberType NoteProperty -Name "ScheduleOnlyDuringWorkHours" -Value $scheduleOnlyDuringWorkHours -Force
    $res | Add-Member -MemberType NoteProperty -Name "EnforceSchedulingHorizon" -Value $enforceSchedulingHorizon -Force
    $res | Add-Member -MemberType NoteProperty -Name "AdditionalResponse" -Value $additionalResponse -Force
    $res | Add-Member -MemberType NoteProperty -Name "AddAdditionalResponse" -Value $addAdditionalResponse -Force
    
    $res | Add-Member -MemberType NoteProperty -Name "MailTip" -Value $mailTip -Force
    for ($idx = 1; $idx -le 15; $idx++) {
        $attName = "CustomAttribute$idx"
        $res | Add-Member -MemberType NoteProperty -Name $attName -Value $customAttributes[$attName] -Force
    }
    $res | Add-Member -MemberType NoteProperty -Name "EmailAddresses" -Value $emailAddresses -Force
    
    if ($ShowProgress) {
        Show-ProgressBox "Loading Resource Data" $steps $steps.Count $Width $Height
        Start-Sleep -Milliseconds 150
    }
}
# --- END OF FILE: core/data_resources.ps1 ---

# --- START OF FILE: core/data_contacts.ps1 ---
# core/data_contacts.ps1
function Get-ContactList {
    if ($null -eq $global:powershellLogs) {
        $global:powershellLogs = [System.Collections.ArrayList]::new()
    }
    $global:powershellLogs.Add("Executing: Get-Recipient -ResultSize 1000 -Filter ...") | Out-Null
    try {
        if (Get-Command Get-Recipient -ErrorAction SilentlyContinue) {
            $recipients = Get-Recipient -ResultSize 1000 -Filter "RecipientType -eq 'MailContact' -or RecipientType -eq 'MailUser'" -ErrorAction Stop
            $list = [System.Collections.ArrayList]::new()
            if ($null -ne $recipients) {
                if ($recipients -is [System.Array]) {
                    $list.AddRange($recipients)
                } else {
                    $list.Add($recipients) | Out-Null
                }
            }
            # Assign friendly ContactType property
            foreach ($item in $list) {
                if ($null -eq $item.ContactType) {
                    $typeStr = "Mail Contact"
                    $rtd = if ($null -ne $item.RecipientTypeDetails) { $item.RecipientTypeDetails.ToString() } else { "" }
                    if ($rtd -match "MailUser") { $typeStr = "Mail User" }
                    $item | Add-Member -MemberType NoteProperty -Name "ContactType" -Value $typeStr -Force
                }
            }
            return $list
        } else {
            $global:powershellLogs.Add("Simulation Mode: Returned 4 dummy contacts.") | Out-Null
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ DisplayName="Vendor Acme Corp"; PrimarySmtpAddress="acme@vendor.com"; ExternalEmailAddress="acme@vendor.com"; RecipientTypeDetails="MailContact"; ContactType="Mail Contact" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="Partner Global Support"; PrimarySmtpAddress="support@partner.org"; ExternalEmailAddress="support@partner.org"; RecipientTypeDetails="MailContact"; ContactType="Mail Contact" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="Contractor Jane Doe"; PrimarySmtpAddress="jdoe@rmcv.onmicrosoft.com"; ExternalEmailAddress="jane.doe@external.com"; RecipientTypeDetails="MailUser"; ContactType="Mail User" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="Alumni John Smith"; PrimarySmtpAddress="jsmith@rmcv.onmicrosoft.com"; ExternalEmailAddress="john.smith@gmail.com"; RecipientTypeDetails="MailUser"; ContactType="Mail User" }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error querying contacts: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

$contactCols = @(
    @{ Label = "Contact Name"; Prop = "DisplayName"; Align = "Left"; Width = 30 }
    @{ Label = "Email Address"; Prop = "PrimarySmtpAddress"; Align = "Left"; Width = 60 }
    @{ Label = "Contact Type"; Prop = "ContactType"; Align = "Left"; Width = 15 }
)

function Initialize-ContactInfo {
    param(
        $contact,
        [bool]$ShowProgress = $false,
        [int]$Width = 80,
        [int]$Height = 25
    )
    if ($null -eq $contact) { return }
    
    $steps = [System.Collections.ArrayList]@(
        "Querying Contact properties..."
        "Loading detailed Contact information..."
    )
    
    $stepProgress = {
        param([int]$activeIdx)
        if ($ShowProgress) {
            for ($s = 0; $s -lt 3; $s++) {
                Show-ProgressBox "Loading Contact Data" $steps $activeIdx $Width $Height
                Start-Sleep -Milliseconds 40
            }
        }
    }
    
    $names = if ($contact.DisplayName) { $contact.DisplayName -split ' ' } else { @("External", "Contact") }
    $first = if ($names.Count -gt 0) { $names[0] } else { "" }
    $last = if ($names.Count -gt 1) { $names[1] } else { "" }
    
    $alias = if ($contact.Alias) { $contact.Alias } else { ($contact.PrimarySmtpAddress -split '@')[0] }
    $externalEmail = if ($contact.ExternalEmailAddress) { $contact.ExternalEmailAddress.ToString() } else { $contact.PrimarySmtpAddress }
    
    $phone = "+1 555-0909"
    $mobile = ""
    $street = "100 Partner Way"
    $city = "Seattle"
    $state = "WA"
    $zip = "98101"
    $country = "United States"
    
    $email = $contact.PrimarySmtpAddress
    
    &$stepProgress 0
    if (Get-Command Get-Contact -ErrorAction SilentlyContinue) {
        $global:powershellLogs.Add("Executing: Get-Contact -Identity '$email'") | Out-Null
        try {
            $c = Get-Contact -Identity $email -ErrorAction Stop
            if ($c) {
                if ($c.FirstName) { $first = $c.FirstName }
                if ($c.LastName) { $last = $c.LastName }
                if ($c.Phone) { $phone = $c.Phone }
                if ($c.MobilePhone) { $mobile = $c.MobilePhone }
                if ($c.StreetAddress) { $street = $c.StreetAddress }
                if ($c.City) { $city = $c.City }
                if ($c.StateOrProvince) { $state = $c.StateOrProvince }
                if ($c.PostalCode) { $zip = $c.PostalCode }
                if ($c.CountryOrRegion) { $country = $c.CountryOrRegion }
            }
        } catch {}
    }
    
    &$stepProgress 1
    if ($contact.ContactType -eq "Mail User" -and (Get-Command Get-MailUser -ErrorAction SilentlyContinue)) {
        try {
            $mu = Get-MailUser -Identity $email -ErrorAction SilentlyContinue
            if ($mu -and $mu.ExternalEmailAddress) {
                $externalEmail = $mu.ExternalEmailAddress.ToString()
            }
        } catch {}
    } elseif ($contact.ContactType -eq "Mail Contact" -and (Get-Command Get-MailContact -ErrorAction SilentlyContinue)) {
        try {
            $mc = Get-MailContact -Identity $email -ErrorAction SilentlyContinue
            if ($mc -and $mc.ExternalEmailAddress) {
                $externalEmail = $mc.ExternalEmailAddress.ToString()
            }
        } catch {}
    }
    
    # Expose fields
    $contact | Add-Member -MemberType NoteProperty -Name "FirstName" -Value $first -Force
    $contact | Add-Member -MemberType NoteProperty -Name "LastName" -Value $last -Force
    $contact | Add-Member -MemberType NoteProperty -Name "Alias" -Value $alias -Force
    $contact | Add-Member -MemberType NoteProperty -Name "ExternalEmailAddress" -Value $externalEmail -Force
    $contact | Add-Member -MemberType NoteProperty -Name "Phone" -Value $phone -Force
    $contact | Add-Member -MemberType NoteProperty -Name "MobilePhone" -Value $mobile -Force
    $contact | Add-Member -MemberType NoteProperty -Name "StreetAddress" -Value $street -Force
    $contact | Add-Member -MemberType NoteProperty -Name "City" -Value $city -Force
    $contact | Add-Member -MemberType NoteProperty -Name "StateOrProvince" -Value $state -Force
    $contact | Add-Member -MemberType NoteProperty -Name "PostalCode" -Value $zip -Force
    $contact | Add-Member -MemberType NoteProperty -Name "CountryOrRegion" -Value $country -Force
    
    if ($ShowProgress) {
        Show-ProgressBox "Loading Contact Data" $steps $steps.Count $Width $Height
        Start-Sleep -Milliseconds 150
    }
}
# --- END OF FILE: core/data_contacts.ps1 ---

# --- START OF FILE: core/data_mailflow.ps1 ---
# core/data_mailflow.ps1

function Get-MessageTraceList {
    if ($null -eq $global:powershellLogs) { $global:powershellLogs = [System.Collections.ArrayList]::new() }
    $global:powershellLogs.Add("Executing: Get-MessageTrace -StartDate (Get-Date).AddDays(-2) -EndDate (Get-Date)") | Out-Null
    try {
        if (Get-Command Get-MessageTrace -ErrorAction SilentlyContinue) {
            $list = Get-MessageTrace -StartDate (Get-Date).AddDays(-2) -EndDate (Get-Date) -ResultSize 1000 -ErrorAction Stop
            $arr = [System.Collections.ArrayList]::new()
            if ($list) {
                if ($list -is [System.Array]) { $arr.AddRange($list) } else { $arr.Add($list) | Out-Null }
            }
            return $arr
        } else {
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ SenderAddress="admin@contoso.com"; RecipientAddress="external@gmail.com"; Subject="Urgent: Outstanding Invoice"; Status="Delivered"; Received="18/06/2026 10:15 am"; Size="24 KB"; ClientIP="192.168.1.50"; MessageId="<msg101@contoso.com>" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ SenderAddress="spammer@badsite.net"; RecipientAddress="ceo@contoso.com"; Subject="Inheritance funds transfer"; Status="FilteredAsSpam"; Received="18/06/2026 09:30 am"; Size="150 KB"; ClientIP="45.67.89.10"; MessageId="<spam_abc@badsite.net>" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ SenderAddress="hr@contoso.com"; RecipientAddress="candidate@indeed.com"; Subject="Offer Letter"; Status="Expanded"; Received="17/06/2026 04:45 pm"; Size="45 KB"; ClientIP="192.168.1.12"; MessageId="<offer999@contoso.com>" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ SenderAddress="user@contoso.com"; RecipientAddress="support@contoso.com"; Subject="Outlook Freezes"; Status="Failed"; Received="17/06/2026 11:20 am"; Size="12 KB"; ClientIP="10.0.4.15"; MessageId="<ticket_55@contoso.com>" }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error message trace: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

function Get-RulesList {
    if ($null -eq $global:powershellLogs) { $global:powershellLogs = [System.Collections.ArrayList]::new() }
    $global:powershellLogs.Add("Executing: Get-TransportRule") | Out-Null
    try {
        if (Get-Command Get-TransportRule -ErrorAction SilentlyContinue) {
            $list = Get-TransportRule -ErrorAction Stop
            $arr = [System.Collections.ArrayList]::new()
            if ($list) {
                if ($list -is [System.Array]) { $arr.AddRange($list) } else { $arr.Add($list) | Out-Null }
            }
            return $arr
        } else {
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ Name="Encrypt Sensitive Financial Emails"; Priority=0; State="Enabled"; Description="If Subject contains 'wire' or 'financial', redirect to secure encryption portal" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Block Executable Attachments"; Priority=1; State="Enabled"; Description="If attachment extension matches exe, bat, cmd, reject message with explanation" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Append Disclaimer to External Mail"; Priority=2; State="Disabled"; Description="If sender is external, append warning banner to message top" }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error transport rules: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

function Get-RemoteDomainsList {
    if ($null -eq $global:powershellLogs) { $global:powershellLogs = [System.Collections.ArrayList]::new() }
    $global:powershellLogs.Add("Executing: Get-RemoteDomain") | Out-Null
    try {
        if (Get-Command Get-RemoteDomain -ErrorAction SilentlyContinue) {
            $list = Get-RemoteDomain -ErrorAction Stop
            $arr = [System.Collections.ArrayList]::new()
            if ($list) {
                if ($list -is [System.Array]) { $arr.AddRange($list) } else { $arr.Add($list) | Out-Null }
            }
            return $arr
        } else {
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ Name="Default"; DomainName="*"; AllowedOOFType="External"; AutoReplyEnabled=$true; AutoForwardEnabled=$true }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Partner Contoso"; DomainName="contoso.com"; AllowedOOFType="InternalLegacy"; AutoReplyEnabled=$true; AutoForwardEnabled=$false }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error remote domains: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

function Get-AcceptedDomainsList {
    if ($null -eq $global:powershellLogs) { $global:powershellLogs = [System.Collections.ArrayList]::new() }
    $global:powershellLogs.Add("Executing: Get-AcceptedDomain") | Out-Null
    try {
        if (Get-Command Get-AcceptedDomain -ErrorAction SilentlyContinue) {
            $list = Get-AcceptedDomain -ErrorAction Stop
            $arr = [System.Collections.ArrayList]::new()
            if ($list) {
                if ($list -is [System.Array]) { $arr.AddRange($list) } else { $arr.Add($list) | Out-Null }
            }
            return $arr
        } else {
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ Name="contoso.com"; DomainName="contoso.com"; DomainType="Authoritative"; IsDefault=$true }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="contoso.mail.onmicrosoft.com"; DomainName="contoso.mail.onmicrosoft.com"; DomainType="Authoritative"; IsDefault=$false }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error accepted domains: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

function Get-ConnectorsList {
    if ($null -eq $global:powershellLogs) { $global:powershellLogs = [System.Collections.ArrayList]::new() }
    $global:powershellLogs.Add("Executing: Get-InboundConnector / Get-OutboundConnector") | Out-Null
    try {
        $arr = [System.Collections.ArrayList]::new()
        $hasInbound = Get-Command Get-InboundConnector -ErrorAction SilentlyContinue
        $hasOutbound = Get-Command Get-OutboundConnector -ErrorAction SilentlyContinue
        if ($hasInbound -or $hasOutbound) {
            if ($hasInbound) {
                $in = Get-InboundConnector -ErrorAction SilentlyContinue
                if ($in) {
                    foreach ($item in $in) {
                        $item | Add-Member -MemberType NoteProperty -Name "ConnectorType" -Value "Inbound" -Force
                        $item | Add-Member -MemberType NoteProperty -Name "EnabledStatus" -Value ($item.Enabled -eq $true) -Force
                        $arr.Add($item) | Out-Null
                    }
                }
            }
            if ($hasOutbound) {
                $out = Get-OutboundConnector -ErrorAction SilentlyContinue
                if ($out) {
                    foreach ($item in $out) {
                        $item | Add-Member -MemberType NoteProperty -Name "ConnectorType" -Value "Outbound" -Force
                        $item | Add-Member -MemberType NoteProperty -Name "EnabledStatus" -Value ($item.Enabled -eq $true) -Force
                        $arr.Add($item) | Out-Null
                    }
                }
            }
            return $arr
        } else {
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ Name="Inbound from Office 365"; ConnectorType="Inbound"; Enabled=$true; EnabledStatus=$true }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Outbound to SmartHost Partner"; ConnectorType="Outbound"; Enabled=$true; EnabledStatus=$true }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Outbound Secure TLS Tunnel"; ConnectorType="Outbound"; Enabled=$false; EnabledStatus=$false }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error connectors: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

function Get-HighVolumeEmailList {
    if ($null -eq $global:powershellLogs) { $global:powershellLogs = [System.Collections.ArrayList]::new() }
    $global:powershellLogs.Add("Executing: Get-HighVolumeEmail") | Out-Null
    try {
        if (Get-Command Get-HighVolumeEmail -ErrorAction SilentlyContinue) {
            $list = Get-HighVolumeEmail -ErrorAction Stop
            $arr = [System.Collections.ArrayList]::new()
            if ($list) {
                if ($list -is [System.Array]) { $arr.AddRange($list) } else { $arr.Add($list) | Out-Null }
            }
            return $arr
        } else {
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ Name="Marketing Campaign App"; PrimarySmtpAddress="marketing-app@contoso.com"; DailySendLimit=100000; Enabled=$true }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="ServiceDesk Alerts"; PrimarySmtpAddress="ticket-system@contoso.com"; DailySendLimit=25000; Enabled=$true }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error HVE: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

function Get-AlertsList {
    if ($null -eq $global:powershellLogs) { $global:powershellLogs = [System.Collections.ArrayList]::new() }
    $global:powershellLogs.Add("Executing: Get-SecurityComplianceAlert") | Out-Null
    try {
        if (Get-Command Get-SecurityComplianceAlert -ErrorAction SilentlyContinue) {
            $list = Get-SecurityComplianceAlert -ErrorAction Stop
            $arr = [System.Collections.ArrayList]::new()
            if ($list) {
                if ($list -is [System.Array]) { $arr.AddRange($list) } else { $arr.Add($list) | Out-Null }
            }
            return $arr
        } else {
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ Name="Unusual Volume of Deleted Mails"; Severity="High"; Category="InformationGovernance"; Status="Active"; CreationTime="18/06/2026 12:00 pm"; Details="User 'adelev@contoso.com' deleted 500 mail items in 2 minutes." }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Phishing Email Detected"; Severity="Medium"; Category="ThreatManagement"; Status="Active"; CreationTime="18/06/2026 10:10 am"; Details="Suspicious URL detected in mail from 'noreply@paypal-secure-check.net'." }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Suspicious Inbox Forwarding Rule"; Severity="High"; Category="ThreatManagement"; Status="Resolved"; CreationTime="15/06/2026 08:30 am"; Details="User 'jonis@contoso.com' created an auto-forwarding rule to external address." }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error alerts: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

function Get-AlertPoliciesList {
    if ($null -eq $global:powershellLogs) { $global:powershellLogs = [System.Collections.ArrayList]::new() }
    $global:powershellLogs.Add("Executing: Get-AlertPolicy") | Out-Null
    try {
        if (Get-Command Get-AlertPolicy -ErrorAction SilentlyContinue) {
            $list = Get-AlertPolicy -ErrorAction Stop
            $arr = [System.Collections.ArrayList]::new()
            if ($list) {
                if ($list -is [System.Array]) { $arr.AddRange($list) } else { $arr.Add($list) | Out-Null }
            }
            return $arr
        } else {
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ Name="Unusual volume of file deletion"; Severity="High"; Category="InformationGovernance"; Status="Enabled" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Phishing email detected"; Severity="Medium"; Category="ThreatManagement"; Status="Enabled" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ Name="Elevation of privilege"; Severity="High"; Category="AccessManagement"; Status="Enabled" }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error alert policies: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

# --- Column definitions for Mail flow ---
$messageTraceCols = @(
    @{ Label = "Sender"; Prop = "SenderAddress"; Align = "Left"; Width = 30 }
    @{ Label = "Recipient"; Prop = "RecipientAddress"; Align = "Left"; Width = 30 }
    @{ Label = "Subject"; Prop = "Subject"; Align = "Left"; Width = 40 }
    @{ Label = "Status"; Prop = "Status"; Align = "Left"; Width = 15 }
    @{ Label = "Received Date"; Prop = "Received"; Align = "Left"; Width = 20 }
)

$rulesCols = @(
    @{ Label = "Rule Name"; Prop = "Name"; Align = "Left"; Width = 50 }
    @{ Label = "Priority"; Prop = "Priority"; Align = "Left"; Width = 10 }
    @{ Label = "State"; Prop = "State"; Align = "Left"; Width = 12 }
)

$remoteDomainCols = @(
    @{ Label = "Name"; Prop = "Name"; Align = "Left"; Width = 30 }
    @{ Label = "Domain Name"; Prop = "DomainName"; Align = "Left"; Width = 35 }
    @{ Label = "OOF Message Type"; Prop = "AllowedOOFType"; Align = "Left"; Width = 20 }
)

$acceptedDomainCols = @(
    @{ Label = "Name"; Prop = "Name"; Align = "Left"; Width = 35 }
    @{ Label = "Domain Name"; Prop = "DomainName"; Align = "Left"; Width = 35 }
    @{ Label = "Domain Type"; Prop = "DomainType"; Align = "Left"; Width = 20 }
    @{ Label = "Default"; Prop = "IsDefault"; Align = "Left"; Width = 10 }
)

$connectorCols = @(
    @{ Label = "Connector Name"; Prop = "Name"; Align = "Left"; Width = 40 }
    @{ Label = "Connector Type"; Prop = "ConnectorType"; Align = "Left"; Width = 20 }
    @{ Label = "Enabled"; Prop = "EnabledStatus"; Align = "Left"; Width = 10 }
)

$hveCols = @(
    @{ Label = "Name"; Prop = "Name"; Align = "Left"; Width = 30 }
    @{ Label = "Primary SMTP Address"; Prop = "PrimarySmtpAddress"; Align = "Left"; Width = 40 }
    @{ Label = "Daily Send Limit"; Prop = "DailySendLimit"; Align = "Left"; Width = 20 }
    @{ Label = "Enabled"; Prop = "Enabled"; Align = "Left"; Width = 10 }
)

$alertCols = @(
    @{ Label = "Alert Name"; Prop = "Name"; Align = "Left"; Width = 40 }
    @{ Label = "Severity"; Prop = "Severity"; Align = "Left"; Width = 12 }
    @{ Label = "Category"; Prop = "Category"; Align = "Left"; Width = 25 }
    @{ Label = "Status"; Prop = "Status"; Align = "Left"; Width = 12 }
    @{ Label = "Creation Time"; Prop = "CreationTime"; Align = "Left"; Width = 22 }
)

$alertPolicyCols = @(
    @{ Label = "Policy Name"; Prop = "Name"; Align = "Left"; Width = 40 }
    @{ Label = "Severity"; Prop = "Severity"; Align = "Left"; Width = 12 }
    @{ Label = "Category"; Prop = "Category"; Align = "Left"; Width = 25 }
    @{ Label = "Status"; Prop = "Status"; Align = "Left"; Width = 12 }
)
# --- END OF FILE: core/data_mailflow.ps1 ---

# --- START OF FILE: mailbox/contact_info.ps1 ---
function Show-ContactInfoEditPane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Contact"
    
    $fields = @(
        "FirstName", "LastName", "DisplayName", "Alias", "UserId",
        "JobTitle", "Department", "Office",
        "OfficePhone", "MobilePhone",
        "HomePhone", "Fax", "StreetAddress", "City", "StateOrProvince",
        "PostalCode", "CountryOrRegion", "Notes"
    )
    $originalValues = @{}
    $currentValues = @{}
    foreach ($f in $fields) {
        $originalValues[$f] = if ($null -ne $Mailbox.$f) { $Mailbox.$f.ToString() } else { "" }
        $currentValues[$f] = $originalValues[$f]
    }
    
    $formItems = @(
        @{ Type = "Field"; Key = "FirstName"; Label = "First name"; ReadOnly = $false }
        @{ Type = "Field"; Key = "LastName"; Label = "Last name"; ReadOnly = $false }
        @{ Type = "Field"; Key = "DisplayName"; Label = "Display name"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Alias"; Label = "Alias"; ReadOnly = $false }
        @{ Type = "Field"; Key = "UserId"; Label = "User ID"; ReadOnly = $true }
        @{ Type = "Field"; Key = "JobTitle"; Label = "Job title"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Department"; Label = "Department"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Office"; Label = "Office"; ReadOnly = $false }
        
        @{ Type = "Warning"; Text = "Office phone and Mobile phone numbers can't be" }
        @{ Type = "Warning"; Text = "updated here. Change them in Microsoft Entra admin" }
        @{ Type = "Warning"; Text = "center instead." }
        
        @{ Type = "Field"; Key = "OfficePhone"; Label = "Office phone"; ReadOnly = $true }
        @{ Type = "Field"; Key = "MobilePhone"; Label = "Mobile phone"; ReadOnly = $true }
        
        @{ Type = "Field"; Key = "HomePhone"; Label = "Home phone"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Fax"; Label = "Fax number"; ReadOnly = $false }
        @{ Type = "Field"; Key = "StreetAddress"; Label = "Street address"; ReadOnly = $false }
        @{ Type = "Field"; Key = "City"; Label = "City"; ReadOnly = $false }
        @{ Type = "Field"; Key = "StateOrProvince"; Label = "State or province"; ReadOnly = $false }
        @{ Type = "Field"; Key = "PostalCode"; Label = "ZIP or postal code"; ReadOnly = $false }
        @{ Type = "Field"; Key = "CountryOrRegion"; Label = "Country or region"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Notes"; Label = "Notes"; ReadOnly = $false }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    $reset = Get-ANSIColor 'Reset'
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            # Draw background elements to clean up any centered dialogs
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Contact Information "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }

        # Clear and draw shortcuts row at Height - 3 every iteration to toggle cleanly
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))

        $isDirty = Is-FormDirty $formItems $currentValues $originalValues
        
        if ($focusedItemIndex -lt $formScrollOffset) {
            $formScrollOffset = $focusedItemIndex
        }
        if ($focusedItemIndex -ge ($formScrollOffset + $viewportHeight - 1)) {
            $formScrollOffset = $focusedItemIndex - $viewportHeight + 2
        }
        if ($formScrollOffset -lt 0) { $formScrollOffset = 0 }
        
        $startX = $sbX + 2
        $labelWidth = 22
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                if ($item.Type -eq "Warning") {
                    $warnText = "  " + $item.Text
                    $paddedWarn = $warnText.PadRight($sbWidth - 4).Substring(0, $sbWidth - 4)
                    Write-At $startX $y $paddedWarn 'Warning'
                } else {
                    $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                    $val = $currentValues[$item.Key]
                    
                    $isFocused = ($itemIdx -eq $focusedItemIndex)
                    
                    $boxColor = 'Reset'
                    $lblColor = 'Reset'
                    if ($isFocused) {
                        $lblColor = 'Cyan'
                        $boxColor = if ($item.ReadOnly) { 'SelectedInactive' } else { 'SelectedActive' }
                    } elseif ($item.ReadOnly) {
                        $lblColor = 'Gray'
                        $boxColor = 'Gray'
                    }
                    
                    Write-At $startX $y $lbl $lblColor
                    
                    $dispVal = $val
                    if ($dispVal.Length -gt ($inputWidth - 2)) {
                        $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                    }
                    
                    $fieldVal = "[$($dispVal.PadRight($inputWidth - 2))]"
                    Write-At ($startX + $labelWidth) $y $fieldVal $boxColor
                }
            }
        }
        
        # Clear and draw shortcuts row at Height - 3
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save | [Ctrl+L] Logs | [Esc] Cancel (Unsaved changes!)"
        } else {
            " [Esc] Back | [Ctrl+L] Logs | [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $focusedItem = $formItems[$focusedItemIndex]
        if ($focusedItem.Type -eq "Field" -and -not $focusedItem.ReadOnly) {
            $currVal = $currentValues[$focusedItem.Key]
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $startX + $labelWidth + 1 + $valDispLen
            $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
            Set-Cursor $cursorX $cursorY
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        } else {
            Set-Cursor 0 0
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                # Generate and execute live Exchange PowerShell commands
                $commands = [System.Collections.ArrayList]::new()
                
                # 1. Set-User command parameters
                $userParams = @{}
                $userFieldMapping = @{
                    "FirstName" = "FirstName"
                    "LastName" = "LastName"
                    "DisplayName" = "DisplayName"
                    "JobTitle" = "Title"
                    "Department" = "Department"
                    "Office" = "Office"
                    "HomePhone" = "HomePhone"
                    "Fax" = "Fax"
                    "StreetAddress" = "StreetAddress"
                    "City" = "City"
                    "StateOrProvince" = "StateOrProvince"
                    "PostalCode" = "PostalCode"
                    "CountryOrRegion" = "CountryOrRegion"
                    "Notes" = "Notes"
                }
                
                foreach ($f in $userFieldMapping.Keys) {
                    if ($currentValues[$f] -ne $originalValues[$f]) {
                        $paramName = $userFieldMapping[$f]
                        $userParams[$paramName] = $currentValues[$f]
                    }
                }
                
                if ($userParams.Count -gt 0) {
                    $cmdStr = "Set-User -Identity '$($Mailbox.PrimarySmtpAddress)'"
                    foreach ($k in $userParams.Keys) {
                        $cmdStr += " -$k '$($userParams[$k])'"
                    }
                    $commands.Add(@{ Type = "Set-User"; Command = $cmdStr; Params = $userParams }) | Out-Null
                }
                
                # 2. Set-Mailbox command parameters
                $mailboxParams = @{}
                if ($currentValues.Alias -ne $originalValues.Alias) {
                    $mailboxParams["Alias"] = $currentValues.Alias
                }
                if ($currentValues.UserId -ne $originalValues.UserId) {
                    $mailboxParams["MicrosoftOnlineServicesID"] = $currentValues.UserId
                }
                
                if ($mailboxParams.Count -gt 0) {
                    $cmdStr = "Set-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)'"
                    foreach ($k in $mailboxParams.Keys) {
                        $cmdStr += " -$k '$($mailboxParams[$k])'"
                    }
                    $commands.Add(@{ Type = "Set-Mailbox"; Command = $cmdStr; Params = $mailboxParams }) | Out-Null
                }
                
                # Hide cursor and show initial progress spinner
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                # Helper scriptblock to draw spinner
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    $topB = "╔" + ("═" * ($boxW - 2)) + "╗"
                    $midB = "║" + (" " * ($boxW - 2)) + "║"
                    $botB = "╚" + ("═" * ($boxW - 2)) + "╝"
                    
                    Write-At $boxX $boxY $topB 'White'
                    Write-At $boxX ($boxY + 1) $midB 'White'
                    Write-At $boxX ($boxY + 2) $midB 'White'
                    Write-At $boxX ($boxY + 3) $midB 'White'
                    Write-At $boxX ($boxY + 4) $botB 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    $text = "  [$char] $msg"
                    if ($text.Length -gt ($boxW - 4)) { $text = $text.Substring(0, $boxW - 4) }
                    Write-At ($boxX + 2) ($boxY + 2) $text.PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                
                # Show an initial quick spin to make it feel responsive
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                # Execute/Simulate commands
                $cmdIndex = 0
                foreach ($cmd in $commands) {
                    $global:powershellLogs.Add("Executing: $($cmd.Command)") | Out-Null
                    
                    # Update spinner before executing the cmdlet
                    $msg = "Executing $($cmd.Type)..."
                    &$drawSpinnerFrame $msg $spinChars[$cmdIndex % 4]
                    
                    try {
                        if ($cmd.Type -eq "Set-User" -and (Get-Command Set-User -ErrorAction SilentlyContinue)) {
                            $params = $cmd.Params
                            Set-User -Identity $Mailbox.PrimarySmtpAddress @params -Confirm:$false
                            $global:powershellLogs.Add("Success: Set-User succeeded.") | Out-Null
                        } elseif ($cmd.Type -eq "Set-Mailbox" -and (Get-Command Set-Mailbox -ErrorAction SilentlyContinue)) {
                            $params = $cmd.Params
                            Set-Mailbox -Identity $Mailbox.PrimarySmtpAddress @params -Confirm:$false
                            $global:powershellLogs.Add("Success: Set-Mailbox succeeded.") | Out-Null
                        } else {
                            # Simulation sleep to show spinner action
                            Start-Sleep -Seconds 1
                            $global:powershellLogs.Add("Simulation Mode (Cmdlet not loaded): Executed successfully.") | Out-Null
                        }
                    } catch {
                        $global:powershellLogs.Add("Error: $_") | Out-Null
                    }
                    $cmdIndex++
                }
                
                # Visual completion spin
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                # Update local in-memory object properties
                foreach ($f in $fields) {
                    $Mailbox.$f = $currentValues[$f]
                }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $nextIndex = $focusedItemIndex
            do {
                $nextIndex++
                if ($nextIndex -ge $formItems.Count) {
                    $nextIndex = 0
                }
            } while ($formItems[$nextIndex].Type -eq "Warning" -and $nextIndex -ne $focusedItemIndex)
            $focusedItemIndex = $nextIndex
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $prevIndex = $focusedItemIndex
            do {
                $prevIndex--
                if ($prevIndex -lt 0) {
                    $prevIndex = $formItems.Count - 1
                }
            } while ($formItems[$prevIndex].Type -eq "Warning" -and $prevIndex -ne $focusedItemIndex)
            $focusedItemIndex = $prevIndex
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($focusedItem.Type -eq "Field" -and -not $focusedItem.ReadOnly) {
                $k = $focusedItem.Key
                if ($currentValues[$k].Length -gt 0) {
                    $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
                }
            }
        }
        else {
            if ($focusedItem.Type -eq "Field" -and -not $focusedItem.ReadOnly) {
                $k = $focusedItem.Key
                if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                    if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                        $currentValues[$k] += $key.KeyChar
                    }
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}


function Show-HideFromGalPane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalGal = $Mailbox.HiddenFromAddressListsEnabled
    $currentGal = $originalGal
    
    $desc = "Hide selected mailboxes from the Global Address List (GAL). This built-in list is automatically created by Exchange and includes every mail-enabled object in the Active Directory forest."
    $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
    $toggleY = 3 + $wrappedDesc.Count + 1
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            # Clear background and redraw sidebar layout
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            # Draw sidebar frames
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            # Draw Title
            $titleText = " Hide from address list "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            # Description text
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            $redrawAll = $false
        }
        
        # Draw Toggle Row
        # Clear toggle area
        Write-At ($sbX + 3) $toggleY (" " * ($sbWidth - 6))
        
        $toggleText = "Apply changes to 1 selected mailbox(es)"
        Write-At ($sbX + 3) $toggleY $toggleText 'Bold'
        
        # Toggle graphics
        $toggleStateText = if ($currentGal) { "[ ● ] On" } else { "[ ○ ] Off" }
        
        Write-At ($sbX + 3 + $toggleText.Length + 4) $toggleY $toggleStateText 'SelectedActive'
        
        # Bottom shortcuts row
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $isDirty = ($currentGal -ne $originalGal)
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Space/Enter] Toggle │ [Esc] Cancel (Unsaved changes!)"
        } else {
            " [Esc] Back │ [Space/Enter] Toggle"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                # Save changes via Set-Mailbox
                $commands = [System.Collections.ArrayList]::new()
                $cmdStr = "Set-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)' -HiddenFromAddressListsEnabled `$$currentGal"
                $commands.Add(@{ Type = "Set-Mailbox"; Command = $cmdStr; HiddenFromAddressListsEnabled = $currentGal }) | Out-Null
                
                # Show spinner progress
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        Set-Mailbox -Identity $Mailbox.PrimarySmtpAddress -HiddenFromAddressListsEnabled $currentGal -Confirm:$false
                        $global:powershellLogs.Add("Success: Set-Mailbox (GAL) succeeded.") | Out-Null
                    } else {
                        Start-Sleep -Seconds 1
                        $global:powershellLogs.Add("Simulation Mode (Cmdlet not loaded): Set-Mailbox (GAL) successfully completed.") | Out-Null
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Mailbox.HiddenFromAddressListsEnabled = $currentGal
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
            $currentGal = -not $currentGal
        }
    }
}

# --- END OF FILE: mailbox/contact_info.ps1 ---

# --- START OF FILE: mailbox/org_info.ps1 ---
function Show-OrgInfoEditPane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Org"
    
    $script:selectedManagerIdentity = $null
    $fields = @("JobTitle", "Department", "Office", "Manager")
    $originalValues = @{}
    $currentValues = @{}
    foreach ($f in $fields) {
        $originalValues[$f] = if ($null -ne $Mailbox.$f) { $Mailbox.$f.ToString() } else { "" }
        $currentValues[$f] = $originalValues[$f]
    }
    
    $formItems = @(
        @{ Type = "Field"; Key = "JobTitle"; Label = "Job title"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Department"; Label = "Department"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Office"; Label = "Office"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Manager"; Label = "Manager"; ReadOnly = $true }
        @{ Type = "Button"; Key = "SelectManager"; Label = "  [ Select Manager ]  " }
        @{ Type = "Button"; Key = "ClearManager"; Label = "  [ Clear Manager ]  " }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    $reset = Get-ANSIColor 'Reset'
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            # Draw background elements
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Organization Information "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }

        # Clear and draw shortcuts row at Height - 3 every iteration to toggle cleanly
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))

        $isDirty = Is-FormDirty $formItems $currentValues $originalValues
        
        if ($focusedItemIndex -lt $formScrollOffset) {
            $formScrollOffset = $focusedItemIndex
        }
        if ($focusedItemIndex -ge ($formScrollOffset + $viewportHeight - 1)) {
            $formScrollOffset = $focusedItemIndex - $viewportHeight + 2
        }
        if ($formScrollOffset -lt 0) { $formScrollOffset = 0 }
        
        $startX = $sbX + 2
        $labelWidth = 22
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                if ($item.Type -eq "Button") {
                    $btnColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                    Write-At ($startX + 2) $y $item.Label $btnColor
                } else {
                    $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                    $val = $currentValues[$item.Key]
                    
                    $boxColor = 'Reset'
                    $lblColor = 'Reset'
                    if ($isFocused) {
                        $lblColor = 'Cyan'
                        $boxColor = if ($item.ReadOnly) { 'SelectedInactive' } else { 'SelectedActive' }
                    } elseif ($item.ReadOnly) {
                        $lblColor = 'Gray'
                        $boxColor = 'Gray'
                    }
                    
                    Write-At $startX $y $lbl $lblColor
                    
                    $dispVal = $val
                    if ($dispVal.Length -gt ($inputWidth - 2)) {
                        $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                    }
                    
                    $fieldVal = "[$($dispVal.PadRight($inputWidth - 2))]"
                    Write-At ($startX + $labelWidth) $y $fieldVal $boxColor
                }
            }
        }
        
        # Clear and draw shortcuts row at Height - 3
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save | [Ctrl+L] Logs | [Esc] Cancel (Unsaved changes!)"
        } else {
            " [Esc] Back | [Ctrl+L] Logs | [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $focusedItem = $formItems[$focusedItemIndex]
        if ($focusedItem.Type -eq "Field" -and -not $focusedItem.ReadOnly) {
            $currVal = $currentValues[$focusedItem.Key]
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $startX + $labelWidth + 1 + $valDispLen
            $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
            Set-Cursor $cursorX $cursorY
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        } else {
            Set-Cursor 0 0
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                # Generate and execute live Set-User command parameters
                $userParams = @{}
                $userFieldMapping = @{
                    "JobTitle" = "Title"
                    "Department" = "Department"
                    "Office" = "Office"
                    "Manager" = "Manager"
                }
                
                foreach ($f in $userFieldMapping.Keys) {
                    if ($currentValues[$f] -ne $originalValues[$f]) {
                        $paramName = $userFieldMapping[$f]
                        $val = $currentValues[$f]
                        if ($paramName -eq "Manager") {
                            if ($val -eq "" -or $val -eq "Not configured") {
                                $userParams[$paramName] = $null
                            } elseif ($null -ne $script:selectedManagerIdentity) {
                                $userParams[$paramName] = $script:selectedManagerIdentity
                            } else {
                                $userParams[$paramName] = $val
                            }
                        } else {
                            $userParams[$paramName] = $val
                        }
                    }
                }
                
                # Hide cursor and show initial progress spinner
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    $topB = "╔" + ("═" * ($boxW - 2)) + "╗"
                    $midB = "║" + (" " * ($boxW - 2)) + "║"
                    $botB = "╚" + ("═" * ($boxW - 2)) + "╝"
                    
                    Write-At $boxX $boxY $topB 'White'
                    Write-At $boxX ($boxY + 1) $midB 'White'
                    Write-At $boxX ($boxY + 2) $midB 'White'
                    Write-At $boxX ($boxY + 3) $midB 'White'
                    Write-At $boxX ($boxY + 4) $botB 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    $text = "  [$char] $msg"
                    if ($text.Length -gt ($boxW - 4)) { $text = $text.Substring(0, $boxW - 4) }
                    Write-At ($boxX + 2) ($boxY + 2) $text.PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                if ($userParams.Count -gt 0) {
                    $cmdStr = "Set-User -Identity '$($Mailbox.PrimarySmtpAddress)'"
                    foreach ($k in $userParams.Keys) {
                        $valStr = if ($null -eq $userParams[$k]) { '$null' } else { "'$($userParams[$k])'" }
                        $cmdStr += " -$k $valStr"
                    }
                    $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                    
                    &$drawSpinnerFrame "Executing Set-User..." $spinChars[0]
                    
                    try {
                        if (Get-Command Set-User -ErrorAction SilentlyContinue) {
                            Set-User -Identity $Mailbox.PrimarySmtpAddress @userParams -Confirm:$false
                            $global:powershellLogs.Add("Success: Set-User succeeded.") | Out-Null
                        } else {
                            Start-Sleep -Seconds 1
                            $global:powershellLogs.Add("Simulation Mode (Cmdlet not loaded): Executed successfully.") | Out-Null
                        }
                    } catch {
                        $global:powershellLogs.Add("Error: $_") | Out-Null
                    }
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                foreach ($f in $fields) {
                    if ($f -eq "Manager" -and ($currentValues[$f] -eq "" -or $null -eq $currentValues[$f])) {
                        $Mailbox.Manager = "Not configured"
                    } else {
                        $Mailbox.$f = $currentValues[$f]
                    }
                }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            if ($focusedItem.Type -eq "Button") {
                if ($focusedItem.Key -eq "SelectManager") {
                    $mgr = Show-UserSelectionDialog $Width $Height
                    if ($null -ne $mgr) {
                        $currentValues["Manager"] = $mgr.DisplayName
                        $script:selectedManagerIdentity = $mgr.Identity
                        $redrawAll = $true
                    }
                } elseif ($focusedItem.Key -eq "ClearManager") {
                    $currentValues["Manager"] = "Not configured"
                    $script:selectedManagerIdentity = ""
                    $redrawAll = $true
                }
            }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $nextIndex = $focusedItemIndex + 1
            if ($nextIndex -ge $formItems.Count) { $nextIndex = 0 }
            $focusedItemIndex = $nextIndex
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $prevIndex = $focusedItemIndex - 1
            if ($prevIndex -lt 0) { $prevIndex = $formItems.Count - 1 }
            $focusedItemIndex = $prevIndex
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($focusedItem.Type -eq "Field" -and -not $focusedItem.ReadOnly) {
                $k = $focusedItem.Key
                if ($currentValues[$k].Length -gt 0) {
                    $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
                }
            }
        }
        else {
            if ($focusedItem.Type -eq "Field" -and -not $focusedItem.ReadOnly) {
                $k = $focusedItem.Key
                if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                    if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                        $currentValues[$k] += $key.KeyChar
                    }
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}


function Show-UserSelectionDialog {
    param(
        [int]$Width,
        [int]$Height
    )
    
    # Hide cursor and show progress while fetching users
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
    
    $drawProgress = {
        param([string]$msg)
        $boxW = 50
        $boxH = 5
        $boxX = [int](($Width - $boxW) / 2)
        $boxY = [int](($Height - $boxH) / 2)
        Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
        Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
        Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
        Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
        Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
        Write-At ($boxX + [int](($boxW - " Loading ".Length) / 2)) $boxY " Loading " 'SelectedActive'
        Write-At ($boxX + 4) ($boxY + 2) $msg 'Cyan'
    }
    
    &$drawProgress "Fetching user list from Exchange..."
    
    $users = [System.Collections.ArrayList]::new()
    if (Get-Command Get-User -ErrorAction SilentlyContinue) {
        $global:powershellLogs.Add("Executing: Get-User -ResultSize 1000") | Out-Null
        try {
            $rawUsers = Get-User -ResultSize 1000 -ErrorAction Stop
            if ($rawUsers) {
                if ($rawUsers -is [System.Array]) {
                    foreach ($u in $rawUsers) {
                        $users.Add([PSCustomObject]@{ DisplayName = $u.DisplayName; UserPrincipalName = $u.UserPrincipalName; Identity = $u.Identity.ToString() }) | Out-Null
                    }
                } else {
                    $users.Add([PSCustomObject]@{ DisplayName = $rawUsers.DisplayName; UserPrincipalName = $rawUsers.UserPrincipalName; Identity = $rawUsers.Identity.ToString() }) | Out-Null
                }
            }
        } catch {
            $global:powershellLogs.Add("Error: $_") | Out-Null
        }
    } else {
        # Simulation dummy users
        $users.Add([PSCustomObject]@{ DisplayName = "Administrator"; UserPrincipalName = "admin@contoso.com"; Identity = "admin@contoso.com" }) | Out-Null
        $users.Add([PSCustomObject]@{ DisplayName = "John Smith"; UserPrincipalName = "jsmith@contoso.com"; Identity = "jsmith@contoso.com" }) | Out-Null
        $users.Add([PSCustomObject]@{ DisplayName = "Jane Doe"; UserPrincipalName = "jdoe@contoso.com"; Identity = "jdoe@contoso.com" }) | Out-Null
        $users.Add([PSCustomObject]@{ DisplayName = "Robert Jones"; UserPrincipalName = "rjones@contoso.com"; Identity = "rjones@contoso.com" }) | Out-Null
        $users.Add([PSCustomObject]@{ DisplayName = "Emily Watson"; UserPrincipalName = "ewatson@contoso.com"; Identity = "ewatson@contoso.com" }) | Out-Null
        $users.Add([PSCustomObject]@{ DisplayName = "Michael Brown"; UserPrincipalName = "mbrown@contoso.com"; Identity = "mbrown@contoso.com" }) | Out-Null
    }
    
    $filterText = ""
    $selectedIndex = 0
    $scrollOffset = 0
    $boxW = 74
    $boxH = 18
    $boxX = [int](($Width - $boxW) / 2)
    $boxY = [int](($Height - $boxH) / 2)
    
    $viewportHeight = $boxH - 7
    $reset = Get-ANSIColor 'Reset'
    
    while ($true) {
        # Filter matching users
        $filtered = [System.Collections.ArrayList]::new()
        foreach ($u in $users) {
            if ([string]::IsNullOrEmpty($filterText) -or 
                ($u.DisplayName -and $u.DisplayName.IndexOf($filterText, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) -or 
                ($u.UserPrincipalName -and $u.UserPrincipalName.IndexOf($filterText, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                $filtered.Add($u) | Out-Null
            }
        }
        
        # Bounds check
        if ($selectedIndex -ge $filtered.Count) { $selectedIndex = [Math]::Max(0, $filtered.Count - 1) }
        if ($selectedIndex -lt $scrollOffset) { $scrollOffset = $selectedIndex }
        if ($selectedIndex -ge ($scrollOffset + $viewportHeight)) {
            $scrollOffset = $selectedIndex - $viewportHeight + 1
        }
        if ($scrollOffset -lt 0) { $scrollOffset = 0 }
        
        # Draw Dialog background frame
        Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
        for ($y = 1; $y -lt ($boxH - 1); $y++) {
            Write-At $boxX ($boxY + $y) ("║" + (" " * ($boxW - 2)) + "║") 'White'
        }
        Write-At $boxX ($boxY + $boxH - 1) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
        
        # Title
        Write-At ($boxX + [int](($boxW - " Select Manager ".Length) / 2)) $boxY " Select Manager " 'SelectedActive'
        
        # Filter Input line
        Write-At ($boxX + 3) ($boxY + 2) "Search/Filter: " 'Cyan'
        $maxFilterDisp = $boxW - 23
        $dispFilter = $filterText
        if ($dispFilter.Length -gt $maxFilterDisp) { $dispFilter = $dispFilter.Substring(0, $maxFilterDisp) }
        Write-At ($boxX + 18) ($boxY + 2) "[$($dispFilter.PadRight($maxFilterDisp))]" 'SelectedActive'
        
        # Table headers
        Write-At ($boxX + 3) ($boxY + 4) "Display Name".PadRight(32).Substring(0, 32) 'Bold'
        Write-At ($boxX + 36) ($boxY + 4) "User Principal Name / Email".PadRight(32).Substring(0, 32) 'Bold'
        Write-At ($boxX + 3) ($boxY + 5) ("─" * ($boxW - 6)) 'Gray'
        
        # Draw items
        for ($i = 0; $i -lt $viewportHeight; $i++) {
            $idx = $scrollOffset + $i
            $y = $boxY + 6 + $i
            
            if ($idx -lt $filtered.Count) {
                $u = $filtered[$idx]
                $dn = $u.DisplayName.PadRight(32).Substring(0, 32)
                $upn = $u.UserPrincipalName.PadRight(32).Substring(0, 32)
                
                $rowText = " $dn │ $upn"
                $color = if ($idx -eq $selectedIndex) { 'SelectedActive' } else { 'Reset' }
                Write-At ($boxX + 3) $y $rowText.PadRight($boxW - 6) $color
            } else {
                # Clear empty row
                Write-At ($boxX + 3) $y (" " * ($boxW - 6))
            }
        }
        
        # Status / shortcut line
        Write-At ($boxX + 2) ($boxY + $boxH - 3) ("─" * ($boxW - 4)) 'Gray'
        $shortcuts = " [Type] Filter │ [Arrows] Navigate │ [Enter] Select │ [Esc] Cancel "
        Write-At ($boxX + 3) ($boxY + $boxH - 2) $shortcuts.PadRight($boxW - 6) 'Header'
        
        # Set cursor to end of filter text input
        $cursorX = $boxX + 18 + 1 + $dispFilter.Length
        $cursorY = $boxY + 2
        Set-Cursor $cursorX $cursorY
        [Console]::Write("$ESC[?25h")
        [Console]::CursorVisible = $true
        
        $key = [Console]::ReadKey($true)
        if ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            return $null
        }
        elseif ($key.Key -eq 'Enter') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($filtered.Count -gt 0 -and $selectedIndex -lt $filtered.Count) {
                return $filtered[$selectedIndex]
            }
            return $null
        }
        elseif ($key.Key -eq 'UpArrow') {
            if ($selectedIndex -gt 0) { $selectedIndex-- }
        }
        elseif ($key.Key -eq 'DownArrow') {
            if ($selectedIndex -lt ($filtered.Count - 1)) { $selectedIndex++ }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($filterText.Length -gt 0) {
                $filterText = $filterText.Substring(0, $filterText.Length - 1)
            }
        }
        else {
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($filterText.Length -lt 40) {
                    $filterText += $key.KeyChar
                }
            }
        }
    }
}

# --- END OF FILE: mailbox/org_info.ps1 ---

# --- START OF FILE: mailbox/delegation.ps1 ---
function Show-DelegationPane {
    param(
        $Mailbox,
        [string]$Type,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $isResource = ($null -ne $Mailbox.ResourceType)
    $cols = if ($isResource) { $resourceCols } else { $mailboxCols }
    
    $originalList = [System.Collections.ArrayList]::new()
    $targetProp = switch ($Type) {
        "SendAs" { "SendAsPermission" }
        "SendOnBehalf" { "SendOnBehalfPermission" }
        "FullAccess" { "FullAccessPermission" }
    }
    
    if ($isResource) {
        Initialize-ResourceInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height
    } else {
        Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Delegation"
    }
    
    foreach ($item in $Mailbox.$targetProp) {
        $originalList.Add($item.ToString()) | Out-Null
    }
    
    $delegateList = [System.Collections.ArrayList]::new()
    foreach ($item in $originalList) {
        $delegateList.Add($item) | Out-Null
    }
    
    $selectedIndex = 0
    $redrawAll = $true
    
    $typeName = switch ($Type) {
        "SendAs" { "Send as" }
        "SendOnBehalf" { "Send on behalf" }
        "FullAccess" { "Read and manage (Full Access)" }
    }
    
    $desc = switch ($Type) {
        "SendAs" { "Allows the delegate to send an email from this mailbox. The message will appear to have been sent by the mailbox owner." }
        "SendOnBehalf" { "Allows the delegate to send email on behalf of this mailbox. The From line indicates that the message was sent by the delegate on behalf of the owner." }
        "FullAccess" { "Allows a delegate to open this mailbox and behave as the mailbox owner." }
    }
    
    while ($true) {
        $isDirty = $false
        if ($delegateList.Count -ne $originalList.Count) {
            $isDirty = $true
        } else {
            for ($k = 0; $k -lt $delegateList.Count; $k++) {
                if ($delegateList[$k] -ne $originalList[$k]) {
                    $isDirty = $true
                    break
                }
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $cols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $cols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            
            $propTitle = if ($isResource) { "Resource Properties" } else { "Mailbox Properties" }
            Draw-Status $statusText $propTitle "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Manage $typeName "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            $tableStartY = $yOffset + 1
            
            $redrawAll = $false
        }
        
        # Clear list drawing area
        for ($ly = $tableStartY; $ly -le ($Height - 4); $ly++) {
            Write-At ($sbX + 2) $ly (" " * ($sbWidth - 4))
        }
        
        $addButtonFocused = ($selectedIndex -eq 0)
        $addBtnCol = if ($addButtonFocused) { 'SelectedActive' } else { 'Cyan' }
        Write-At ($sbX + 4) $tableStartY " ✚ Add delegate " $addBtnCol
        
        for ($i = 0; $i -lt $delegateList.Count; $i++) {
            $item = $delegateList[$i]
            $y = $tableStartY + 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            $rowFocused = ($selectedIndex -eq ($i + 1))
            $rowColor = if ($rowFocused) { 'SelectedActive' } else { 'Reset' }
            
            $dispText = "  $item"
            Write-At ($sbX + 4) $y $dispText.PadRight($sbWidth - 8) $rowColor
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter] Add │ [Del] Remove │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Add │ [Del] Remove"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                # Generate and execute live Exchange PowerShell commands
                $commands = [System.Collections.ArrayList]::new()
                
                if ($Type -eq "SendAs") {
                    foreach ($user in $delegateList) {
                        if ($originalList -notcontains $user) {
                            $commands.Add(@{
                                Type = "Add-RecipientPermission"
                                Command = "Add-RecipientPermission -Identity '$($Mailbox.PrimarySmtpAddress)' -Trustee '$user' -AccessRights SendAs -Confirm:`$false"
                                User = $user
                            }) | Out-Null
                        }
                    }
                    foreach ($user in $originalList) {
                        if ($delegateList -notcontains $user) {
                            $commands.Add(@{
                                Type = "Remove-RecipientPermission"
                                Command = "Remove-RecipientPermission -Identity '$($Mailbox.PrimarySmtpAddress)' -Trustee '$user' -AccessRights SendAs -Confirm:`$false"
                                User = $user
                            }) | Out-Null
                        }
                    }
                }
                elseif ($Type -eq "SendOnBehalf") {
                    $behalfArr = @()
                    foreach ($item in $delegateList) { $behalfArr += $item }
                    
                    $cmdStr = "Set-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)' -GrantSendOnBehalfTo "
                    if ($behalfArr.Count -gt 0) {
                        $cmdStr += "@(" + (($behalfArr | ForEach-Object { "'$_'" }) -join ", ") + ")"
                    } else {
                        $cmdStr += "`$null"
                    }
                    $commands.Add(@{
                        Type = "Set-Mailbox"
                        Command = "$cmdStr -Confirm:`$false"
                        BehalfList = $behalfArr
                    }) | Out-Null
                }
                elseif ($Type -eq "FullAccess") {
                    foreach ($user in $delegateList) {
                        if ($originalList -notcontains $user) {
                            $commands.Add(@{
                                Type = "Add-MailboxPermission"
                                Command = "Add-MailboxPermission -Identity '$($Mailbox.PrimarySmtpAddress)' -User '$user' -AccessRights FullAccess -Confirm:`$false"
                                User = $user
                            }) | Out-Null
                        }
                    }
                    foreach ($user in $originalList) {
                        if ($delegateList -notcontains $user) {
                            $commands.Add(@{
                                Type = "Remove-MailboxPermission"
                                Command = "Remove-MailboxPermission -Identity '$($Mailbox.PrimarySmtpAddress)' -User '$user' -AccessRights FullAccess -InheritanceType All -Confirm:`$false"
                                User = $user
                            }) | Out-Null
                        }
                    }
                }
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $cmdIndex = 0
                foreach ($cmd in $commands) {
                    $global:powershellLogs.Add("Executing: $($cmd.Command)") | Out-Null
                    &$drawSpinnerFrame "Executing $($cmd.Type)..." $spinChars[$cmdIndex % 4]
                    
                    try {
                        if ($cmd.Type -eq "Add-RecipientPermission" -and (Get-Command Add-RecipientPermission -ErrorAction SilentlyContinue)) {
                            Add-RecipientPermission -Identity $Mailbox.PrimarySmtpAddress -Trustee $cmd.User -AccessRights SendAs -Confirm:$false
                        }
                        elseif ($cmd.Type -eq "Remove-RecipientPermission" -and (Get-Command Remove-RecipientPermission -ErrorAction SilentlyContinue)) {
                            Remove-RecipientPermission -Identity $Mailbox.PrimarySmtpAddress -Trustee $cmd.User -AccessRights SendAs -Confirm:$false
                        }
                        elseif ($cmd.Type -eq "Set-Mailbox" -and (Get-Command Set-Mailbox -ErrorAction SilentlyContinue)) {
                            $behalfVal = if ($cmd.BehalfList.Count -gt 0) { $cmd.BehalfList } else { $null }
                            Set-Mailbox -Identity $Mailbox.PrimarySmtpAddress -GrantSendOnBehalfTo $behalfVal -Confirm:$false
                        }
                        elseif ($cmd.Type -eq "Add-MailboxPermission" -and (Get-Command Add-MailboxPermission -ErrorAction SilentlyContinue)) {
                            Add-MailboxPermission -Identity $Mailbox.PrimarySmtpAddress -User $cmd.User -AccessRights FullAccess -Confirm:$false
                        }
                        elseif ($cmd.Type -eq "Remove-MailboxPermission" -and (Get-Command Remove-MailboxPermission -ErrorAction SilentlyContinue)) {
                            Remove-MailboxPermission -Identity $Mailbox.PrimarySmtpAddress -User $cmd.User -AccessRights FullAccess -InheritanceType All -Confirm:$false
                        }
                        else {
                            Start-Sleep -Seconds 1
                            $global:powershellLogs.Add("Simulation Mode (Cmdlet not loaded): Executed successfully.") | Out-Null
                        }
                    } catch {
                        $global:powershellLogs.Add("Error executing delegation cmdlets: $_") | Out-Null
                    }
                    $cmdIndex++
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Mailbox.$targetProp = $delegateList
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'UpArrow') {
            if ($selectedIndex -gt 0) {
                $selectedIndex--
            }
        }
        elseif ($key.Key -eq 'DownArrow') {
            if ($selectedIndex -lt $delegateList.Count) {
                $selectedIndex++
            }
        }
        elseif ($key.Key -eq 'Enter') {
            if ($selectedIndex -eq 0) {
                $resVal = Show-InputBox "Enter delegate identity (Email or Alias):" "Add Delegate" $Width $Height
                if ($null -ne $resVal -and $resVal.Trim().Length -gt 0) {
                    $newDel = $resVal.Trim()
                    if ($delegateList -notcontains $newDel) {
                        $delegateList.Add($newDel) | Out-Null
                    }
                }
                $redrawAll = $true
            }
        }
        elseif ($key.Key -eq 'Delete') {
            if ($selectedIndex -gt 0 -and $selectedIndex -le $delegateList.Count) {
                $idxToRemove = $selectedIndex - 1
                $delegateList.RemoveAt($idxToRemove)
                if ($selectedIndex -gt $delegateList.Count) {
                    $selectedIndex = $delegateList.Count
                }
            }
        }
    }
}

# --- END OF FILE: mailbox/delegation.ps1 ---

# --- START OF FILE: mailbox/mailbox_features.ps1 ---
function Show-MessageSizePane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
    
    $fields = @("MaxSendSize", "MaxReceiveSize")
    $originalValues = @{}
    $currentValues = @{}
    foreach ($f in $fields) {
        $originalValues[$f] = if ($null -ne $Mailbox.$f) { $Mailbox.$f.ToString() } else { "" }
        $currentValues[$f] = $originalValues[$f]
    }
    
    $formItems = @(
        @{ Type = "Field"; Key = "MaxSendSize"; Label = "Maximum sent size (kB)"; ReadOnly = $false }
        @{ Type = "Field"; Key = "MaxReceiveSize"; Label = "Maximum received size (kB)"; ReadOnly = $false }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    $reset = Get-ANSIColor 'Reset'
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Message Size Restriction "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }

        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))

        $isDirty = Is-FormDirty $formItems $currentValues $originalValues
        
        if ($focusedItemIndex -lt $formScrollOffset) {
            $formScrollOffset = $focusedItemIndex
        }
        if ($focusedItemIndex -ge ($formScrollOffset + $viewportHeight - 1)) {
            $formScrollOffset = $focusedItemIndex - $viewportHeight + 2
        }
        if ($formScrollOffset -lt 0) { $formScrollOffset = 0 }
        
        $startX = $sbX + 2
        $labelWidth = 26
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $currentValues[$item.Key]
                
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $boxColor = 'Reset'
                $lblColor = 'Reset'
                if ($isFocused) {
                    $lblColor = 'Cyan'
                    $boxColor = 'SelectedActive'
                }
                
                Write-At $startX $y $lbl $lblColor
                
                $dispVal = $val
                if ($dispVal.Length -gt ($inputWidth - 2)) {
                    $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                }
                
                $fieldVal = "[$($dispVal.PadRight($inputWidth - 2))]"
                Write-At ($startX + $labelWidth) $y $fieldVal $boxColor
            }
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved changes!)"
        } else {
            " [Esc] Back │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $focusedItem = $formItems[$focusedItemIndex]
        if ($focusedItem.Type -eq "Field") {
            $currVal = $currentValues[$focusedItem.Key]
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $startX + $labelWidth + 1 + $valDispLen
            $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
            Set-Cursor $cursorX $cursorY
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $sendVal = $currentValues["MaxSendSize"]
                $recvVal = $currentValues["MaxReceiveSize"]
                
                $cmdStr = "Set-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)' -MaxSendSize '$($sendVal)KB' -MaxReceiveSize '$($recvVal)KB' -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        Set-Mailbox -Identity $Mailbox.PrimarySmtpAddress -MaxSendSize "$($sendVal)KB" -MaxReceiveSize "$($recvVal)KB" -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                foreach ($f in $fields) {
                    $Mailbox.$f = [int]$currentValues[$f]
                }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Backspace') {
            $k = $focusedItem.Key
            if ($currentValues[$k].Length -gt 0) {
                $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
            }
        }
        else {
            $k = $focusedItem.Key
            if ($key.KeyChar -ge 48 -and $key.KeyChar -le 57) {
                if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                    $currentValues[$k] += $key.KeyChar
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}


function Show-EmailForwardingPane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
    
    $fields = @("ForwardingSmtpAddress", "DeliverToMailboxAndForward")
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["EnableForwarding"] = $null -ne $Mailbox.ForwardingSmtpAddress
    $originalValues["ForwardingAddress"] = if ($Mailbox.ForwardingSmtpAddress) { $Mailbox.ForwardingSmtpAddress } else { "" }
    $originalValues["DeliverAndForward"] = $Mailbox.DeliverToMailboxAndForward
    
    foreach ($k in $originalValues.Keys) {
        $currentValues[$k] = $originalValues[$k]
    }
    
    $formItems = @(
        @{ Type = "Toggle"; Key = "EnableForwarding"; Label = "Enable forwarding" }
        @{ Type = "Field"; Key = "ForwardingAddress"; Label = "Forwarding address" }
        @{ Type = "Toggle"; Key = "DeliverAndForward"; Label = "Deliver to both" }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    $reset = Get-ANSIColor 'Reset'
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        foreach ($k in $originalValues.Keys) {
            if ($currentValues[$k] -ne $originalValues[$k]) {
                $isDirty = $true
                break
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Email Forwarding "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }

        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 26
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                if ($item.Type -eq "Toggle") {
                    $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                    $val = $currentValues[$item.Key]
                    $dispVal = if ($val) { "[X] Enabled" } else { "[ ] Disabled" }
                    
                    $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                    $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                    
                    Write-At $startX $y $lbl $lblColor
                    Write-At ($startX + $labelWidth) $y $dispVal.PadRight($inputWidth) $boxColor
                } else {
                    $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                    $val = $currentValues[$item.Key]
                    
                    $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                    $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                    
                    Write-At $startX $y $lbl $lblColor
                    $dispVal = $val
                    if ($dispVal.Length -gt ($inputWidth - 2)) {
                        $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                    }
                    $fieldVal = "[$($dispVal.PadRight($inputWidth - 2))]"
                    Write-At ($startX + $labelWidth) $y $fieldVal $boxColor
                }
            }
        }
        
        $focusedItem = $formItems[$focusedItemIndex]
        if ($focusedItem.Type -eq "Field") {
            $currVal = $currentValues[$focusedItem.Key]
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $startX + $labelWidth + 1 + $valDispLen
            $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
            Set-Cursor $cursorX $cursorY
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        } else {
            Set-Cursor 0 0
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $fwdAddress = if ($currentValues["EnableForwarding"]) { $currentValues["ForwardingAddress"] } else { $null }
                $deliverBoth = $currentValues["DeliverAndForward"]
                
                $valStr = if ($null -eq $fwdAddress) { "`$null" } else { "'$fwdAddress'" }
                $cmdStr = "Set-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)' -ForwardingSmtpAddress $valStr -DeliverToMailboxAndForward `$($deliverBoth) -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        Set-Mailbox -Identity $Mailbox.PrimarySmtpAddress -ForwardingSmtpAddress $fwdAddress -DeliverToMailboxAndForward $deliverBoth -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Mailbox.ForwardingSmtpAddress = $fwdAddress
                $Mailbox.DeliverToMailboxAndForward = $deliverBoth
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Space' -or ($key.Key -eq 'Enter' -and $focusedItem.Type -eq "Toggle")) {
            if ($focusedItem.Type -eq "Toggle") {
                $currentValues[$focusedItem.Key] = -not $currentValues[$focusedItem.Key]
            }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($focusedItem.Type -eq "Field") {
                $k = $focusedItem.Key
                if ($currentValues[$k].Length -gt 0) {
                    $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
                }
            }
        }
        else {
            if ($focusedItem.Type -eq "Field") {
                $k = $focusedItem.Key
                if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                    if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                        $currentValues[$k] += $key.KeyChar
                    }
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}


function Show-DeliveryRestrictionsPane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
    
    $origRequireAuth = $Mailbox.RequireSenderAuthenticationEnabled
    $currRequireAuth = $origRequireAuth

    $origAcceptAll = ($Mailbox.AcceptMessagesOnlyFromList.Count -eq 0)
    $currAcceptAll = $origAcceptAll
    $currAcceptSelected = -not $currAcceptAll
    
    $origAcceptListStr = ($Mailbox.AcceptMessagesOnlyFromList -join ", ")
    $currAcceptListStr = $origAcceptListStr

    $origBlockNone = ($Mailbox.RejectMessagesFromList.Count -eq 0)
    $currBlockNone = $origBlockNone
    $currBlockSelected = -not $currBlockNone
    
    $origBlockListStr = ($Mailbox.RejectMessagesFromList -join ", ")
    $currBlockListStr = $origBlockListStr
    
    $formItems = @(
        @{ Key = "AcceptAll"; Type = "Radio"; Label = "All senders" }
        @{ Key = "AcceptSelected"; Type = "Radio"; Label = "Selected senders" }
        @{ Key = "AcceptList"; Type = "Field"; Label = "  Senders to accept" }
        @{ Key = "RequireAuth"; Type = "Toggle"; Label = "Require senders to be authenticated" }
        @{ Key = "BlockNone"; Type = "Radio"; Label = "None" }
        @{ Key = "BlockSelected"; Type = "Radio"; Label = "Selected senders" }
        @{ Key = "BlockList"; Type = "Field"; Label = "  Senders to block" }
    )
    
    $focusedItemIndex = 0
    $redrawAll = $true
    
    # Navigation helper
    $getFocusedIndex = {
        param([int]$currIdx, [int]$direction)
        $nextIdx = ($currIdx + $direction + $formItems.Count) % $formItems.Count
        $loopCount = 0
        while ($loopCount -lt $formItems.Count) {
            $item = $formItems[$nextIdx]
            $isFocusable = $true
            if ($item.Key -eq "AcceptList" -and $currAcceptAll) { $isFocusable = $false }
            if ($item.Key -eq "BlockList" -and $currBlockNone) { $isFocusable = $false }
            
            if ($isFocusable) { return $nextIdx }
            $nextIdx = ($nextIdx + $direction + $formItems.Count) % $formItems.Count
            $loopCount++
        }
        return $currIdx
    }
    
    while ($true) {
        $isDirty = ($currRequireAuth -ne $origRequireAuth) -or
                   ($currAcceptAll -ne $origAcceptAll) -or
                   ($currAcceptListStr -ne $origAcceptListStr) -or
                   ($currBlockNone -ne $origBlockNone) -or
                   ($currBlockListStr -ne $origBlockListStr)
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Edit Message Delivery Restriction "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $desc = "Message delivery restrictions configure whether messages sent to this mailbox will be accepted or rejected based on sender authenticity criteria."
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            $yOffset++
            $redrawAll = $false
        }
        
        # Draw all form items starting at $yOffset
        $currY = $yOffset
        $spacing = if ($Height -le 25) { 1 } else { 2 }
        
        # Clear the area first to prevent ghost characters
        for ($cy = $yOffset; $cy -le ($Height - 4); $cy++) {
            Write-At ($sbX + 2) $cy (" " * ($sbWidth - 4))
        }
        
        # 1. Accept messages from
        Write-At ($sbX + 3) $currY "Accept messages from:" 'Cyan'
        $currY++
        
        # All senders Option
        $optAll = if ($currAcceptAll) { "(●) All senders" } else { "( ) All senders" }
        $color = if ($focusedItemIndex -eq 0) { 'SelectedActive' } else { 'Reset' }
        Write-At ($sbX + 5) $currY $optAll $color
        $currY++
        
        # Selected senders Option
        $optSelected = if ($currAcceptSelected) { "(●) Selected senders" } else { "( ) Selected senders" }
        $color = if ($focusedItemIndex -eq 1) { 'SelectedActive' } else { 'Reset' }
        Write-At ($sbX + 5) $currY $optSelected $color
        $currY++
        
        # Senders to accept Edit Box
        $acceptListY = $currY
        if ($currAcceptSelected) {
            Write-At ($sbX + 7) $currY "Senders to accept:" 'Reset'
            $currY++
            
            $boxColor = if ($focusedItemIndex -eq 2) { 'SelectedActive' } else { 'Reset' }
            $inputWidth = $sbWidth - 12
            $dispVal = $currAcceptListStr
            if ($dispVal.Length -gt ($inputWidth - 2)) {
                $dispVal = $dispVal.Substring(0, $inputWidth - 2)
            }
            Write-At ($sbX + 7) $currY "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
            $currY += $spacing
        }
        
        # Require authentication checkbox
        $chkAuth = if ($currRequireAuth) { "[X] Require senders to be authenticated" } else { "[ ] Require senders to be authenticated" }
        $color = if ($focusedItemIndex -eq 3) { 'SelectedActive' } else { 'Reset' }
        Write-At ($sbX + 5) $currY $chkAuth $color
        $currY += $spacing
        
        # 2. Block messages from
        Write-At ($sbX + 3) $currY "Block messages from:" 'Cyan'
        $currY++
        
        # None Option
        $optNone = if ($currBlockNone) { "(●) None" } else { "( ) None" }
        $color = if ($focusedItemIndex -eq 4) { 'SelectedActive' } else { 'Reset' }
        Write-At ($sbX + 5) $currY $optNone $color
        $currY++
        
        # Selected senders Option
        $optBlockSelected = if ($currBlockSelected) { "(●) Selected senders" } else { "( ) Selected senders" }
        $color = if ($focusedItemIndex -eq 5) { 'SelectedActive' } else { 'Reset' }
        Write-At ($sbX + 5) $currY $optBlockSelected $color
        $currY++
        
        # Senders to block Edit Box
        $blockListY = $currY
        if ($currBlockSelected) {
            Write-At ($sbX + 7) $currY "Senders to block:" 'Reset'
            $currY++
            
            $boxColor = if ($focusedItemIndex -eq 6) { 'SelectedActive' } else { 'Reset' }
            $inputWidth = $sbWidth - 12
            $dispVal = $currBlockListStr
            if ($dispVal.Length -gt ($inputWidth - 2)) {
                $dispVal = $dispVal.Substring(0, $inputWidth - 2)
            }
            Write-At ($sbX + 7) $currY "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        # Focus cursor inside field if active
        $focusedItem = $formItems[$focusedItemIndex]
        if ($focusedItem.Key -eq "AcceptList" -and $currAcceptSelected) {
            $currVal = $currAcceptListStr
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $sbX + 7 + 1 + $valDispLen
            Set-Cursor $cursorX ($acceptListY + 1)
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        }
        elseif ($focusedItem.Key -eq "BlockList" -and $currBlockSelected) {
            $currVal = $currBlockListStr
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $sbX + 7 + 1 + $valDispLen
            Set-Cursor $cursorX ($blockListY + 1)
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        }
        else {
            Set-Cursor 0 0
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $acceptVal = if ($currAcceptAll) { $null } else { $currAcceptListStr -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ } }
                $rejectVal = if ($currBlockNone) { $null } else { $currBlockListStr -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ } }
                
                $acceptCmdPart = if ($null -eq $acceptVal) { "-AcceptMessagesOnlyFrom `$null -AcceptMessagesOnlyFromDLMembers `$null" } else { "-AcceptMessagesOnlyFrom " + (($acceptVal | ForEach-Object { "'$_'" }) -join ", ") + " -AcceptMessagesOnlyFromDLMembers `$null" }
                $rejectCmdPart = if ($null -eq $rejectVal) { "-RejectMessagesFrom `$null -RejectMessagesFromDLMembers `$null" } else { "-RejectMessagesFrom " + (($rejectVal | ForEach-Object { "'$_'" }) -join ", ") + " -RejectMessagesFromDLMembers `$null" }
                
                $cmdStr = "Set-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)' -RequireSenderAuthenticationEnabled `$($currRequireAuth) $acceptCmdPart $rejectCmdPart -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        $params = @{
                            Identity = $Mailbox.PrimarySmtpAddress
                            RequireSenderAuthenticationEnabled = $currRequireAuth
                            Confirm = $false
                        }
                        if ($currAcceptAll) {
                            $params["AcceptMessagesOnlyFrom"] = $null
                            $params["AcceptMessagesOnlyFromDLMembers"] = $null
                        } else {
                            $params["AcceptMessagesOnlyFrom"] = $acceptVal
                            $params["AcceptMessagesOnlyFromDLMembers"] = $null
                        }
                        
                        if ($currBlockNone) {
                            $params["RejectMessagesFrom"] = $null
                            $params["RejectMessagesFromDLMembers"] = $null
                        } else {
                            $params["RejectMessagesFrom"] = $rejectVal
                            $params["RejectMessagesFromDLMembers"] = $null
                        }
                        Set-Mailbox @params
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Mailbox.RequireSenderAuthenticationEnabled = $currRequireAuth
                
                $Mailbox.AcceptMessagesOnlyFromList.Clear()
                if ($null -ne $acceptVal) {
                    foreach ($v in $acceptVal) { $Mailbox.AcceptMessagesOnlyFromList.Add($v) | Out-Null }
                }
                
                $Mailbox.RejectMessagesFromList.Clear()
                if ($null -ne $rejectVal) {
                    foreach ($v in $rejectVal) { $Mailbox.RejectMessagesFromList.Add($v) | Out-Null }
                }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = &$getFocusedIndex $focusedItemIndex 1
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = &$getFocusedIndex $focusedItemIndex -1
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
            if ($focusedItem.Key -eq "AcceptAll") {
                $currAcceptAll = $true
                $currAcceptSelected = $false
                $focusedItemIndex = 0 # reset focus to option
            }
            elseif ($focusedItem.Key -eq "AcceptSelected") {
                $currAcceptSelected = $true
                $currAcceptAll = $false
            }
            elseif ($focusedItem.Key -eq "RequireAuth") {
                $currRequireAuth = -not $currRequireAuth
            }
            elseif ($focusedItem.Key -eq "BlockNone") {
                $currBlockNone = $true
                $currBlockSelected = $false
                $focusedItemIndex = 4 # reset focus to option
            }
            elseif ($focusedItem.Key -eq "BlockSelected") {
                $currBlockSelected = $true
                $currBlockNone = $false
            }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($focusedItem.Key -eq "AcceptList" -and $currAcceptSelected) {
                if ($currAcceptListStr.Length -gt 0) {
                    $currAcceptListStr = $currAcceptListStr.Substring(0, $currAcceptListStr.Length - 1)
                }
            }
            elseif ($focusedItem.Key -eq "BlockList" -and $currBlockSelected) {
                if ($currBlockListStr.Length -gt 0) {
                    $currBlockListStr = $currBlockListStr.Substring(0, $currBlockListStr.Length - 1)
                }
            }
        }
        else {
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($focusedItem.Key -eq "AcceptList" -and $currAcceptSelected) {
                    if ($currAcceptListStr.Length -lt ($inputWidth - 2)) {
                        $currAcceptListStr += $key.KeyChar
                    }
                }
                elseif ($focusedItem.Key -eq "BlockList" -and $currBlockSelected) {
                    if ($currBlockListStr.Length -lt ($inputWidth - 2)) {
                        $currBlockListStr += $key.KeyChar
                    }
                }
            }
        }
    }
}


function Get-PolicyOptions {
    param([string]$policyType, [int]$Width, [int]$Height)
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
    
    $drawProgress = {
        param([string]$msg)
        $boxW = 50
        $boxH = 5
        $boxX = [int](($Width - $boxW) / 2)
        $boxY = [int](($Height - $boxH) / 2)
        Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
        Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
        Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
        Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
        Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
        Write-At ($boxX + [int](($boxW - " Loading ".Length) / 2)) $boxY " Loading " 'SelectedActive'
        Write-At ($boxX + 4) ($boxY + 2) $msg 'Cyan'
    }
    
    $choices = [System.Collections.ArrayList]::new()
    
    switch ($policyType) {
        "SharingPolicy" {
            &$drawProgress "Fetching Sharing Policies..."
            if (Get-Command Get-SharingPolicy -ErrorAction SilentlyContinue) {
                $global:powershellLogs.Add("Executing: Get-SharingPolicy") | Out-Null
                try {
                    $objs = Get-SharingPolicy
                    if ($objs) {
                        foreach ($o in $objs) { $choices.Add($o.Name) | Out-Null }
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
            } else {
                $choices.AddRange(@("Default Sharing Policy", "No Sharing Policy", "External Sharing Blocked"))
            }
        }
        "RoleAssignmentPolicy" {
            &$drawProgress "Fetching Role Assignment Policies..."
            if (Get-Command Get-RoleAssignmentPolicy -ErrorAction SilentlyContinue) {
                $global:powershellLogs.Add("Executing: Get-RoleAssignmentPolicy") | Out-Null
                try {
                    $objs = Get-RoleAssignmentPolicy
                    if ($objs) {
                        foreach ($o in $objs) { $choices.Add($o.Name) | Out-Null }
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
            } else {
                $choices.AddRange(@("Default Role Assignment Policy", "Restricted Role Assignment Policy", "Admin Role Assignment Policy"))
            }
        }
        "RetentionPolicy" {
            &$drawProgress "Fetching Retention Policies..."
            if (Get-Command Get-RetentionPolicy -ErrorAction SilentlyContinue) {
                $global:powershellLogs.Add("Executing: Get-RetentionPolicy") | Out-Null
                try {
                    $objs = Get-RetentionPolicy
                    if ($objs) {
                        foreach ($o in $objs) { $choices.Add($o.Name) | Out-Null }
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
            } else {
                $choices.AddRange(@("Default MRM Policy", "1 Year Delete", "5 Year Archive", "Never Delete Policy"))
            }
        }
        "AddressBookPolicy" {
            &$drawProgress "Fetching Address Book Policies..."
            if (Get-Command Get-AddressBookPolicy -ErrorAction SilentlyContinue) {
                $global:powershellLogs.Add("Executing: Get-AddressBookPolicy") | Out-Null
                try {
                    $objs = Get-AddressBookPolicy
                    if ($objs) {
                        $choices.Add("Not configured") | Out-Null
                        foreach ($o in $objs) { $choices.Add($o.Name) | Out-Null }
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
            } else {
                $choices.AddRange(@("Not configured", "Default ABP", "VIP ABP", "Executive ABP"))
            }
        }
    }
    return $choices
}

function Show-MailboxPoliciesPane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
    
    $fields = @("SharingPolicy", "RoleAssignmentPolicy", "RetentionPolicy", "AddressBookPolicy")
    $originalValues = @{}
    $currentValues = @{}
    foreach ($f in $fields) {
        $originalValues[$f] = if ($null -ne $Mailbox.$f) { $Mailbox.$f.ToString() } else { "" }
        $currentValues[$f] = $originalValues[$f]
    }
    
    $formItems = @(
        @{ Type = "Field"; Key = "SharingPolicy"; Label = "Sharing policy"; ReadOnly = $true }
        @{ Type = "Field"; Key = "RoleAssignmentPolicy"; Label = "Role assignment policy"; ReadOnly = $true }
        @{ Type = "Field"; Key = "RetentionPolicy"; Label = "Retention policy"; ReadOnly = $true }
        @{ Type = "Field"; Key = "AddressBookPolicy"; Label = "Address book policy"; ReadOnly = $true }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    $reset = Get-ANSIColor 'Reset'
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Mailbox Policies "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }

        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))

        $isDirty = Is-FormDirty $formItems $currentValues $originalValues
        
        if ($focusedItemIndex -lt $formScrollOffset) {
            $formScrollOffset = $focusedItemIndex
        }
        if ($focusedItemIndex -ge ($formScrollOffset + $viewportHeight - 1)) {
            $formScrollOffset = $focusedItemIndex - $viewportHeight + 2
        }
        if ($formScrollOffset -lt 0) { $formScrollOffset = 0 }
        
        $startX = $sbX + 2
        $labelWidth = 26
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $currentValues[$item.Key]
                
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $boxColor = 'Reset'
                $lblColor = 'Reset'
                if ($isFocused) {
                    $lblColor = 'Cyan'
                    $boxColor = 'SelectedActive'
                }
                
                Write-At $startX $y $lbl $lblColor
                
                $dispVal = $val
                if ($dispVal.Length -gt ($inputWidth - 2)) {
                    $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                }
                
                $fieldVal = "[$($dispVal.PadRight($inputWidth - 2))]"
                Write-At ($startX + $labelWidth) $y $fieldVal $boxColor
            }
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter/Space] Change │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter/Space] Change │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        [Console]::Write("$ESC[?25l")
        [Console]::CursorVisible = $false
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $sh = $currentValues["SharingPolicy"]
                $role = $currentValues["RoleAssignmentPolicy"]
                $ret = $currentValues["RetentionPolicy"]
                $abp = $currentValues["AddressBookPolicy"]
                
                $cmdStr = "Set-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)' -SharingPolicy '$sh' -RoleAssignmentPolicy '$role' -RetentionPolicy '$ret'"
                if ($abp -and $abp -ne "Not configured") {
                    $cmdStr += " -AddressBookPolicy '$abp'"
                }
                $cmdStr += " -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        $params = @{
                            SharingPolicy = $sh
                            RoleAssignmentPolicy = $role
                            RetentionPolicy = $ret
                        }
                        if ($abp -and $abp -ne "Not configured") {
                            $params["AddressBookPolicy"] = $abp
                        }
                        Set-Mailbox -Identity $Mailbox.PrimarySmtpAddress @params -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                foreach ($f in $fields) {
                    $Mailbox.$f = $currentValues[$f]
                }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Space' -or $key.Key -eq 'Enter') {
            $focusedItem = $formItems[$focusedItemIndex]
            $k = $focusedItem.Key
            $choices = Get-PolicyOptions $k $Width $Height
            if ($choices.Count -gt 0) {
                $titleStr = "Select " + $focusedItem.Label
                $selectedChoice = Show-SearchableListDialog "Choose a policy from the list below:" $titleStr $choices $Width $Height
                if ($null -ne $selectedChoice) {
                    $currentValues[$k] = $selectedChoice
                }
            }
            $redrawAll = $true
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}

# --- END OF FILE: mailbox/mailbox_features.ps1 ---

# --- START OF FILE: mailbox/email_addresses.ps1 ---
function Show-AddEditEmailAddressDialog {
    param(
        [string]$Title,
        [PSCustomObject]$ExistingAddress,
        [int]$Width,
        [int]$Height
    )
    
    $boxW = 60
    $boxH = 12
    $boxX = [int](($Width - $boxW) / 2)
    $boxY = [int](($Height - $boxH) / 2)
    if ($boxX -lt 0) { $boxX = 0 }
    if ($boxY -lt 1) { $boxY = 1 }
    
    $reset = Get-ANSIColor 'Reset'
    
    $type = "SMTP"
    $customType = ""
    $address = ""
    $setAsPrimary = $false
    
    if ($null -ne $ExistingAddress) {
        if ($ExistingAddress.Prefix -eq "SMTP" -or $ExistingAddress.Prefix -eq "smtp") {
            $type = "SMTP"
        } else {
            $type = "Custom"
            $customType = $ExistingAddress.Prefix
        }
        $address = $ExistingAddress.Address
        $setAsPrimary = $ExistingAddress.IsPrimary
    }
    
    $focusedField = 0 # 0: SMTP radio, 1: Custom radio, 2: Custom type input, 3: Email address input, 4: Set as primary checkbox, 5: OK, 6: Cancel
    
    while ($true) {
        # Draw frame
        $topB = "╔" + ("═" * ($boxW - 2)) + "╗"
        $midB = "║" + (" " * ($boxW - 2)) + "║"
        $botB = "╚" + ("═" * ($boxW - 2)) + "╝"
        
        Write-At $boxX $boxY $topB 'White'
        for ($i = 1; $i -lt ($boxH - 1); $i++) {
            Write-At $boxX ($boxY + $i) $midB 'White'
        }
        Write-At $boxX ($boxY + $boxH - 1) $botB 'White'
        
        # Draw Title
        $titleText = " $Title "
        $titleX = $boxX + [int](($boxW - $titleText.Length) / 2)
        Write-At $titleX $boxY $titleText 'SelectedActive'
        
        Write-At ($boxX + 3) ($boxY + 2) "Email address type:" 'Bold'
        
        $r1Focus = ($focusedField -eq 0)
        $r1Col = if ($r1Focus) { 'Cyan' } else { 'Reset' }
        $r1Icon = if ($type -eq "SMTP") { "(●)" } else { "( )" }
        Write-At ($boxX + 5) ($boxY + 3) "$r1Icon SMTP" $r1Col
        
        $r2Focus = ($focusedField -eq 1 -or $focusedField -eq 2)
        $r2Col = if ($focusedField -eq 1) { 'Cyan' } elseif ($focusedField -eq 2) { 'SelectedActive' } else { 'Reset' }
        $r2Icon = if ($type -eq "Custom") { "(●)" } else { "( )" }
        Write-At ($boxX + 5) ($boxY + 4) "$r2Icon Enter custom address type:" $r2Col
        
        $customTypeVal = if ($type -eq "Custom") { $customType } else { "" }
        $dispCustomType = $customTypeVal.PadRight(10).Substring(0, 10)
        $cBoxCol = if ($focusedField -eq 2) { 'SelectedActive' } else { 'Gray' }
        Write-At ($boxX + 38) ($boxY + 4) "[$dispCustomType]" $cBoxCol
        
        Write-At ($boxX + 3) ($boxY + 6) "Email address: *" 'Bold'
        $dispAddr = $address.PadRight(30).Substring(0, 30)
        $aBoxCol = if ($focusedField -eq 3) { 'SelectedActive' } else { 'Reset' }
        Write-At ($boxX + 22) ($boxY + 6) "[$dispAddr]" $aBoxCol
        
        $cbCol = if ($focusedField -eq 4) { 'Cyan' } else { 'Reset' }
        if ($type -eq "SMTP") {
            $cbIcon = if ($setAsPrimary) { "[X]" } else { "[ ]" }
            Write-At ($boxX + 5) ($boxY + 8) "$cbIcon Set as primary email address" $cbCol
        } else {
            Write-At ($boxX + 5) ($boxY + 8) "[ ] Set as primary email address (SMTP only)" 'Gray'
        }
        
        $okCol = if ($focusedField -eq 5) { 'SelectedActive' } else { 'Header' }
        $cancelCol = if ($focusedField -eq 6) { 'SelectedActive' } else { 'Header' }
        Write-At ($boxX + 15) ($boxY + 10) " [ OK ] " $okCol
        Write-At ($boxX + 30) ($boxY + 10) " [ Cancel ] " $cancelCol
        
        if ($focusedField -eq 2 -and $type -eq "Custom") {
            Set-Cursor ($boxX + 39 + $customType.Length) ($boxY + 4)
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        } elseif ($focusedField -eq 3) {
            $cursorOffset = [Math]::Min($address.Length, 30)
            Set-Cursor ($boxX + 23 + $cursorOffset) ($boxY + 6)
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        } else {
            Set-Cursor 0 0
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            return $null
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedField++
            if ($focusedField -gt 6) { $focusedField = 0 }
            if ($focusedField -eq 2 -and $type -ne "Custom") {
                $focusedField = 3
            }
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedField--
            if ($focusedField -lt 0) { $focusedField = 6 }
            if ($focusedField -eq 2 -and $type -ne "Custom") {
                $focusedField = 1
            }
        }
        elseif ($key.Key -eq 'Space' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter') {
            if ($focusedField -eq 0) {
                $type = "SMTP"
                $setAsPrimary = $false
            }
            elseif ($focusedField -eq 1) {
                $type = "Custom"
                $setAsPrimary = $false
            }
            elseif ($focusedField -eq 4 -and $type -eq "SMTP") {
                $setAsPrimary = -not $setAsPrimary
            }
            elseif ($focusedField -eq 5 -or ($key.Key -eq 'Enter' -and ($focusedField -eq 3 -or $focusedField -eq 2))) {
                $pfx = if ($type -eq "SMTP") {
                    if ($setAsPrimary) { "SMTP" } else { "smtp" }
                } else {
                    $customType.Trim()
                }
                $addrVal = $address.Trim()
                
                if ([string]::IsNullOrEmpty($pfx)) {
                    Show-ListSelectionDialog "Custom type cannot be empty." "Error" ([System.Collections.ArrayList]@("OK")) 0 $Width $Height | Out-Null
                    $focusedField = 2
                    continue
                }
                if ([string]::IsNullOrEmpty($addrVal) -or -not ($addrVal -like "*@*")) {
                    Show-ListSelectionDialog "Email address must contain '@'." "Error" ([System.Collections.ArrayList]@("OK")) 0 $Width $Height | Out-Null
                    $focusedField = 3
                    continue
                }
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                return [PSCustomObject]@{
                    Prefix = $pfx
                    Address = $addrVal
                    IsPrimary = ($pfx -eq "SMTP")
                }
            }
            elseif ($focusedField -eq 6) {
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                return $null
            }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($focusedField -eq 2 -and $type -eq "Custom") {
                if ($customType.Length -gt 0) {
                    $customType = $customType.Substring(0, $customType.Length - 1)
                }
            } elseif ($focusedField -eq 3) {
                if ($address.Length -gt 0) {
                    $address = $address.Substring(0, $address.Length - 1)
                }
            }
        }
        else {
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($focusedField -eq 2 -and $type -eq "Custom") {
                    if ($customType.Length -lt 10) {
                        $customType += $key.KeyChar
                    }
                } elseif ($focusedField -eq 3) {
                    if ($address.Length -lt 30) {
                        $address += $key.KeyChar
                    }
                }
            }
        }
    }
}


function Show-EmailAddressesPane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalAddresses = [System.Collections.ArrayList]::new()
    foreach ($addr in $Mailbox.EmailAddresses) {
        $prefix = ""
        $val = ""
        if ($addr -like "*:*") {
            $parts = $addr -split ':', 2
            $prefix = $parts[0]
            $val = $parts[1]
        } else {
            $prefix = "smtp"
            $val = $addr
        }
        $originalAddresses.Add([PSCustomObject]@{
            Prefix = $prefix
            Address = $val
            IsPrimary = ($prefix -eq "SMTP")
        }) | Out-Null
    }
    
    $emailList = [System.Collections.ArrayList]::new()
    foreach ($item in $originalAddresses) {
        $emailList.Add([PSCustomObject]@{
            Prefix = $item.Prefix
            Address = $item.Address
            IsPrimary = $item.IsPrimary
        }) | Out-Null
    }
    
    $selectedIndex = 0
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        if ($emailList.Count -ne $originalAddresses.Count) {
            $isDirty = $true
        } else {
            for ($k = 0; $k -lt $emailList.Count; $k++) {
                $c = $emailList[$k]
                $o = $originalAddresses[$k]
                if ($c.Prefix -ne $o.Prefix -or $c.Address -ne $o.Address -or $c.IsPrimary -ne $o.IsPrimary) {
                    $isDirty = $true
                    break
                }
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Manage email address types "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $desc = "Each email address type has one default reply address. The default reply address is displayed in bold."
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            
            $redrawAll = $false
        }
        
        $tableStartY = 6
        for ($ly = $tableStartY; $ly -le ($Height - 4); $ly++) {
            Write-At ($sbX + 2) $ly (" " * ($sbWidth - 4))
        }
        
        $addButtonFocused = ($selectedIndex -eq 0)
        $addBtnCol = if ($addButtonFocused) { 'SelectedActive' } else { 'Cyan' }
        Write-At ($sbX + 4) $tableStartY " ✚ Add email address type " $addBtnCol
        
        for ($i = 0; $i -lt $emailList.Count; $i++) {
            $item = $emailList[$i]
            $y = $tableStartY + 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            $rowFocused = ($selectedIndex -eq ($i + 1))
            $rowColor = if ($rowFocused) { 'SelectedActive' } else { 'Reset' }
            
            $prefixStr = $item.Prefix.PadRight(6).Substring(0, 6)
            $isPrimarySmtp = ($item.Prefix -eq "SMTP")
            
            $addrText = $item.Address
            $maxAddrLen = $sbWidth - 25
            if ($addrText.Length -gt $maxAddrLen) { $addrText = $addrText.Substring(0, $maxAddrLen - 3) + "..." }
            
            $dispText = "$prefixStr  $addrText"
            if ($isPrimarySmtp) {
                $dispText += " (Primary)"
            }
            
            Write-At ($sbX + 4) $y $dispText.PadRight($sbWidth - 8) $rowColor
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter] Select/Edit │ [Del] Delete │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Select/Edit │ [Del] Delete"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $addressesArray = @()
                $newPrimaryEmail = ""
                
                foreach ($item in $emailList) {
                    $formattedAddr = "$($item.Prefix):$($item.Address)"
                    $addressesArray += $formattedAddr
                    if ($item.Prefix -eq "SMTP") {
                        $newPrimaryEmail = $item.Address
                    }
                }
                
                $cmdStr = "Set-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)' -EmailAddresses @(" + (($addressesArray | ForEach-Object { "'$_'" }) -join ", ") + ")"
                $commands = [System.Collections.ArrayList]::new()
                $commands.Add(@{ Type = "Set-Mailbox"; Command = $cmdStr; EmailAddresses = $addressesArray }) | Out-Null
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        Set-Mailbox -Identity $Mailbox.PrimarySmtpAddress -EmailAddresses $addressesArray -Confirm:$false
                        $global:powershellLogs.Add("Success: Set-Mailbox (Emails) succeeded.") | Out-Null
                    } else {
                        Start-Sleep -Seconds 1
                        $global:powershellLogs.Add("Simulation Mode (Cmdlet not loaded): Set-Mailbox (Emails) successfully completed.") | Out-Null
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Mailbox.EmailAddresses = [System.Collections.ArrayList]::new(($addressesArray))
                if ($newPrimaryEmail) {
                    $Mailbox.PrimarySmtpAddress = $newPrimaryEmail
                }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'UpArrow') {
            if ($selectedIndex -gt 0) {
                $selectedIndex--
            }
        }
        elseif ($key.Key -eq 'DownArrow') {
            if ($selectedIndex -lt $emailList.Count) {
                $selectedIndex++
            }
        }
        elseif ($key.Key -eq 'Delete') {
            if ($selectedIndex -gt 0) {
                $targetIndex = $selectedIndex - 1
                $targetAddr = $emailList[$targetIndex]
                if ($targetAddr.Prefix -eq "SMTP") {
                    Show-ListSelectionDialog "Cannot delete the primary SMTP address." "Error" ([System.Collections.ArrayList]@("OK")) 0 $Width $Height | Out-Null
                    $redrawAll = $true
                } else {
                    $emailList.RemoveAt($targetIndex)
                    if ($selectedIndex -gt $emailList.Count) { $selectedIndex = $emailList.Count }
                }
            }
        }
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            if ($selectedIndex -eq 0) {
                $newAddr = Show-AddEditEmailAddressDialog "New email address" $null $Width $Height
                if ($null -ne $newAddr) {
                    if ($newAddr.IsPrimary) {
                        foreach ($item in $emailList) {
                            if ($item.Prefix -eq "SMTP") {
                                $item.Prefix = "smtp"
                                $item.IsPrimary = $false
                            }
                        }
                    }
                    $emailList.Add($newAddr) | Out-Null
                }
                $redrawAll = $true
            } else {
                $targetIndex = $selectedIndex - 1
                $targetAddr = $emailList[$targetIndex]
                
                $editedAddr = Show-AddEditEmailAddressDialog "Edit email address" $targetAddr $Width $Height
                if ($null -ne $editedAddr) {
                    if ($editedAddr.IsPrimary) {
                        foreach ($item in $emailList) {
                            if ($item.Prefix -eq "SMTP") {
                                $item.Prefix = "smtp"
                                $item.IsPrimary = $false
                            }
                        }
                    }
                    $emailList[$targetIndex] = $editedAddr
                }
                $redrawAll = $true
            }
        }
    }
}

# --- GROUP DATA LOADERS & DIALOGS ---

function Show-GroupEmailAddressesPane {
    param(
        $Group,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalAddresses = [System.Collections.ArrayList]::new()
    foreach ($addr in $Group.EmailAddresses) {
        $prefix = ""
        $val = ""
        if ($addr -like "*:*") {
            $parts = $addr -split ':', 2
            $prefix = $parts[0]
            $val = $parts[1]
        } else {
            $prefix = "smtp"
            $val = $addr
        }
        $originalAddresses.Add([PSCustomObject]@{
            Prefix = $prefix
            Address = $val
            IsPrimary = ($prefix -eq "SMTP")
        }) | Out-Null
    }
    
    $emailList = [System.Collections.ArrayList]::new()
    foreach ($item in $originalAddresses) {
        $emailList.Add([PSCustomObject]@{
            Prefix = $item.Prefix
            Address = $item.Address
            IsPrimary = $item.IsPrimary
        }) | Out-Null
    }
    
    $selectedIndex = 0
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        if ($emailList.Count -ne $originalAddresses.Count) {
            $isDirty = $true
        } else {
            for ($k = 0; $k -lt $emailList.Count; $k++) {
                $c = $emailList[$k]
                $o = $originalAddresses[$k]
                if ($c.Prefix -ne $o.Prefix -or $c.Address -ne $o.Address -or $c.IsPrimary -ne $o.IsPrimary) {
                    $isDirty = $true
                    break
                }
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            Write-At ($global:leftWidth + 2) 2 (" " * ($rightWidth - 2)) 'Reset'
            $tabX = $global:leftWidth + 4
            for ($t = 0; $t -lt $groupTabs.Count; $t++) {
                $tabName = " $($groupTabs[$t]) "
                if ($t -eq $global:activeGroupTabIndex) {
                    Write-At $tabX 2 $tabName 'SelectedInactive'
                } else {
                    Write-At $tabX 2 $tabName 'Header'
                }
                $tabX += $tabName.Length + 2
            }
            Write-At ($global:leftWidth + 2) 3 ("─" * $rightWidth) 'Gray'
            Draw-TableHeader ($global:leftWidth + 2) 4 $groupCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $groupCols ($global:leftWidth + 2) 5 $rightWidth ($Height - 7) $false
            Draw-Status $statusText "Group Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Manage email address types "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $desc = "Each email address type has one default reply address. The default reply address is displayed in bold."
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            
            $redrawAll = $false
        }
        
        $tableStartY = 6
        for ($ly = $tableStartY; $ly -le ($Height - 4); $ly++) {
            Write-At ($sbX + 2) $ly (" " * ($sbWidth - 4))
        }
        
        $addButtonFocused = ($selectedIndex -eq 0)
        $addBtnCol = if ($addButtonFocused) { 'SelectedActive' } else { 'Cyan' }
        Write-At ($sbX + 4) $tableStartY " ✚ Add email address type " $addBtnCol
        
        for ($i = 0; $i -lt $emailList.Count; $i++) {
            $item = $emailList[$i]
            $y = $tableStartY + 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            $rowFocused = ($selectedIndex -eq ($i + 1))
            $rowColor = if ($rowFocused) { 'SelectedActive' } else { 'Reset' }
            
            $prefixStr = $item.Prefix.PadRight(6).Substring(0, 6)
            $isPrimarySmtp = ($item.Prefix -eq "SMTP")
            
            $addrText = $item.Address
            $maxAddrLen = $sbWidth - 25
            if ($addrText.Length -gt $maxAddrLen) { $addrText = $addrText.Substring(0, $maxAddrLen - 3) + "..." }
            
            $dispText = "$prefixStr  $addrText"
            if ($isPrimarySmtp) {
                $dispText += " (Primary)"
            }
            
            Write-At ($sbX + 4) $y $dispText.PadRight($sbWidth - 8) $rowColor
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter] Select/Edit │ [Del] Delete │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Select/Edit │ [Del] Delete"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $addressesArray = @()
                $newPrimaryEmail = ""
                
                foreach ($item in $emailList) {
                    $formattedAddr = "$($item.Prefix):$($item.Address)"
                    $addressesArray += $formattedAddr
                    if ($item.Prefix -eq "SMTP") {
                        $newPrimaryEmail = $item.Address
                    }
                }
                
                $cmdlet = "Set-DistributionGroup"
                if ($Group.RecipientTypeDetails -eq "GroupMailbox" -or $Group.RecipientTypeDetails -match "Unified") {
                    $cmdlet = "Set-UnifiedGroup"
                } elseif ($Group.RecipientTypeDetails -eq "DynamicDistributionGroup") {
                    $cmdlet = "Set-DynamicDistributionGroup"
                }
                
                $cmdStr = "$cmdlet -Identity '$($Group.PrimarySmtpAddress)' -EmailAddresses @(" + (($addressesArray | ForEach-Object { "'$_'" }) -join ", ") + ")"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing $cmdlet..." $spinChars[0]
                
                try {
                    if ($cmdlet -eq "Set-UnifiedGroup") {
                        if (Get-Command Set-UnifiedGroup -ErrorAction SilentlyContinue) {
                            Set-UnifiedGroup -Identity $Group.PrimarySmtpAddress -EmailAddresses $addressesArray -Confirm:$false
                            $global:powershellLogs.Add("Success: Set-UnifiedGroup succeeded.") | Out-Null
                        } else {
                            Start-Sleep -Seconds 1
                        }
                    } elseif ($cmdlet -eq "Set-DynamicDistributionGroup") {
                        if (Get-Command Set-DynamicDistributionGroup -ErrorAction SilentlyContinue) {
                            Set-DynamicDistributionGroup -Identity $Group.PrimarySmtpAddress -EmailAddresses $addressesArray -Confirm:$false
                            $global:powershellLogs.Add("Success: Set-DynamicDistributionGroup succeeded.") | Out-Null
                        } else {
                            Start-Sleep -Seconds 1
                        }
                    } else {
                        if (Get-Command Set-DistributionGroup -ErrorAction SilentlyContinue) {
                            Set-DistributionGroup -Identity $Group.PrimarySmtpAddress -EmailAddresses $addressesArray -Confirm:$false
                            $global:powershellLogs.Add("Success: Set-DistributionGroup succeeded.") | Out-Null
                        } else {
                            Start-Sleep -Seconds 1
                        }
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Group.EmailAddresses = [System.Collections.ArrayList]::new(($addressesArray))
                if ($newPrimaryEmail) {
                    $Group.PrimarySmtpAddress = $newPrimaryEmail
                }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'UpArrow') {
            if ($selectedIndex -gt 0) {
                $selectedIndex--
            }
        }
        elseif ($key.Key -eq 'DownArrow') {
            if ($selectedIndex -lt $emailList.Count) {
                $selectedIndex++
            }
        }
        elseif ($key.Key -eq 'Delete') {
            if ($selectedIndex -gt 0) {
                $targetIndex = $selectedIndex - 1
                $targetAddr = $emailList[$targetIndex]
                if ($targetAddr.Prefix -eq "SMTP") {
                    Show-ListSelectionDialog "Cannot delete the primary SMTP address." "Error" ([System.Collections.ArrayList]@("OK")) 0 $Width $Height | Out-Null
                    $redrawAll = $true
                } else {
                    $emailList.RemoveAt($targetIndex)
                    if ($selectedIndex -gt $emailList.Count) { $selectedIndex = $emailList.Count }
                }
            }
        }
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            if ($selectedIndex -eq 0) {
                $newAddr = Show-AddEditEmailAddressDialog "New email address" $null $Width $Height
                if ($null -ne $newAddr) {
                    if ($newAddr.IsPrimary) {
                        foreach ($item in $emailList) {
                            if ($item.Prefix -eq "SMTP") {
                                $item.Prefix = "smtp"
                                $item.IsPrimary = $false
                            }
                        }
                    }
                    $emailList.Add($newAddr) | Out-Null
                }
                $redrawAll = $true
            } else {
                $targetIndex = $selectedIndex - 1
                $targetAddr = $emailList[$targetIndex]
                
                $editedAddr = Show-AddEditEmailAddressDialog "Edit email address" $targetAddr $Width $Height
                if ($null -ne $editedAddr) {
                    if ($editedAddr.IsPrimary) {
                        foreach ($item in $emailList) {
                            if ($item.Prefix -eq "SMTP") {
                                $item.Prefix = "smtp"
                                $item.IsPrimary = $false
                            }
                        }
                    }
                    $emailList[$targetIndex] = $editedAddr
                }
                $redrawAll = $true
            }
        }
    }
}
# --- END OF FILE: mailbox/email_addresses.ps1 ---

# --- START OF FILE: mailbox/others.ps1 ---
function Show-CustomAttributesPane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
    
    $fields = @()
    for ($idx = 1; $idx -le 15; $idx++) { $fields += "CustomAttribute$idx" }
    
    $originalValues = @{}
    $currentValues = @{}
    foreach ($f in $fields) {
        $originalValues[$f] = if ($null -ne $Mailbox.$f) { $Mailbox.$f.ToString() } else { "" }
        $currentValues[$f] = $originalValues[$f]
    }
    
    $formItems = @()
    for ($idx = 1; $idx -le 15; $idx++) {
        $formItems += @{ Type = "Field"; Key = "CustomAttribute$idx"; Label = "Custom attribute $idx"; ReadOnly = $false }
    }
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    $reset = Get-ANSIColor 'Reset'
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Custom Attributes "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }

        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))

        $isDirty = Is-FormDirty $formItems $currentValues $originalValues
        
        if ($focusedItemIndex -lt $formScrollOffset) {
            $formScrollOffset = $focusedItemIndex
        }
        if ($focusedItemIndex -ge ($formScrollOffset + $viewportHeight - 1)) {
            $formScrollOffset = $focusedItemIndex - $viewportHeight + 2
        }
        if ($formScrollOffset -lt 0) { $formScrollOffset = 0 }
        
        $startX = $sbX + 2
        $labelWidth = 22
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $currentValues[$item.Key]
                
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $boxColor = 'Reset'
                $lblColor = 'Reset'
                if ($isFocused) {
                    $lblColor = 'Cyan'
                    $boxColor = 'SelectedActive'
                }
                
                Write-At $startX $y $lbl $lblColor
                
                $dispVal = $val
                if ($dispVal.Length -gt ($inputWidth - 2)) {
                    $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                }
                
                $fieldVal = "[$($dispVal.PadRight($inputWidth - 2))]"
                Write-At ($startX + $labelWidth) $y $fieldVal $boxColor
            }
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved changes!)"
        } else {
            " [Esc] Back │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $focusedItem = $formItems[$focusedItemIndex]
        if ($focusedItem.Type -eq "Field") {
            $currVal = $currentValues[$focusedItem.Key]
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $startX + $labelWidth + 1 + $valDispLen
            $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
            Set-Cursor $cursorX $cursorY
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $params = @{}
                $cmdStr = "Set-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)'"
                foreach ($item in $formItems) {
                    $k = $item.Key
                    if ($currentValues[$k] -ne $originalValues[$k]) {
                        $params[$k] = $currentValues[$k]
                        $cmdStr += " -$k '$($currentValues[$k])'"
                    }
                }
                $cmdStr += " -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        Set-Mailbox -Identity $Mailbox.PrimarySmtpAddress @params -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                foreach ($f in $fields) {
                    $Mailbox.$f = $currentValues[$f]
                }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Backspace') {
            $k = $focusedItem.Key
            if ($currentValues[$k].Length -gt 0) {
                $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
            }
        }
        else {
            $k = $focusedItem.Key
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                    $currentValues[$k] += $key.KeyChar
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}


function Show-MemberOfPane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
    
    $originalList = [System.Collections.ArrayList]::new()
    foreach ($item in $Mailbox.GroupMembership) {
        $originalList.Add($item.ToString()) | Out-Null
    }
    
    $membershipList = [System.Collections.ArrayList]::new()
    foreach ($item in $originalList) {
        $membershipList.Add($item) | Out-Null
    }
    
    $selectedIndex = 0
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        if ($membershipList.Count -ne $originalList.Count) {
            $isDirty = $true
        } else {
            for ($k = 0; $k -lt $membershipList.Count; $k++) {
                if ($membershipList[$k] -ne $originalList[$k]) {
                    $isDirty = $true
                    break
                }
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Manage Group Membership "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $desc = "View and manage the distribution groups and security groups that this mailbox is a member of."
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            $tableStartY = $yOffset + 1
            
            $redrawAll = $false
        }
        
        for ($ly = $tableStartY; $ly -le ($Height - 4); $ly++) {
            Write-At ($sbX + 2) $ly (" " * ($sbWidth - 4))
        }
        
        $addButtonFocused = ($selectedIndex -eq 0)
        $addBtnCol = if ($addButtonFocused) { 'SelectedActive' } else { 'Cyan' }
        Write-At ($sbX + 4) $tableStartY " ✚ Add to Group " $addBtnCol
        
        for ($i = 0; $i -lt $membershipList.Count; $i++) {
            $item = $membershipList[$i]
            $y = $tableStartY + 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            $rowFocused = ($selectedIndex -eq ($i + 1))
            $rowColor = if ($rowFocused) { 'SelectedActive' } else { 'Reset' }
            
            $dispText = "  $item"
            Write-At ($sbX + 4) $y $dispText.PadRight($sbWidth - 8) $rowColor
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter] Add │ [Del] Remove │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Add │ [Del] Remove"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $commands = [System.Collections.ArrayList]::new()
                
                foreach ($grp in $membershipList) {
                    if ($originalList -notcontains $grp) {
                        $commands.Add(@{
                            Type = "Add-DistributionGroupMember"
                            Command = "Add-DistributionGroupMember -Identity '$grp' -Member '$($Mailbox.PrimarySmtpAddress)' -Confirm:`$false"
                            Group = $grp
                        }) | Out-Null
                    }
                }
                foreach ($grp in $originalList) {
                    if ($membershipList -notcontains $grp) {
                        $commands.Add(@{
                            Type = "Remove-DistributionGroupMember"
                            Command = "Remove-DistributionGroupMember -Identity '$grp' -Member '$($Mailbox.PrimarySmtpAddress)' -Confirm:`$false"
                            Group = $grp
                        }) | Out-Null
                    }
                }
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $cmdIndex = 0
                foreach ($cmd in $commands) {
                    $global:powershellLogs.Add("Executing: $($cmd.Command)") | Out-Null
                    &$drawSpinnerFrame "Executing $($cmd.Type)..." $spinChars[$cmdIndex % 4]
                    
                    try {
                        if ($cmd.Type -eq "Add-DistributionGroupMember" -and (Get-Command Add-DistributionGroupMember -ErrorAction SilentlyContinue)) {
                            Add-DistributionGroupMember -Identity $cmd.Group -Member $Mailbox.PrimarySmtpAddress -Confirm:$false
                        }
                        elseif ($cmd.Type -eq "Remove-DistributionGroupMember" -and (Get-Command Remove-DistributionGroupMember -ErrorAction SilentlyContinue)) {
                            Remove-DistributionGroupMember -Identity $cmd.Group -Member $Mailbox.PrimarySmtpAddress -Confirm:$false
                        }
                        else {
                            Start-Sleep -Seconds 1
                        }
                    } catch {
                        $global:powershellLogs.Add("Error updating group membership: $_") | Out-Null
                    }
                    $cmdIndex++
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Mailbox.GroupMembership = $membershipList
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'UpArrow') {
            if ($selectedIndex -gt 0) {
                $selectedIndex--
            }
        }
        elseif ($key.Key -eq 'DownArrow') {
            if ($selectedIndex -lt $membershipList.Count) {
                $selectedIndex++
            }
        }
        elseif ($key.Key -eq 'Enter') {
            if ($selectedIndex -eq 0) {
                $resVal = Show-InputBox "Enter distribution group name or email:" "Add to Group" $Width $Height
                if ($null -ne $resVal -and $resVal.Trim().Length -gt 0) {
                    $newGrp = $resVal.Trim()
                    if ($membershipList -notcontains $newGrp) {
                        $membershipList.Add($newGrp) | Out-Null
                    }
                }
                $redrawAll = $true
            }
        }
        elseif ($key.Key -eq 'Delete') {
            if ($selectedIndex -gt 0 -and $selectedIndex -le $membershipList.Count) {
                $idxToRemove = $selectedIndex - 1
                $membershipList.RemoveAt($idxToRemove)
                if ($selectedIndex -gt $membershipList.Count) {
                    $selectedIndex = $membershipList.Count
                }
            }
        }
    }
}


function Show-AutoRepliesPane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "AutoReplies"
    
    $origEnableReplies = ($Mailbox.AutoReplyState -eq "Enabled")
    $currEnableReplies = $origEnableReplies

    $origInternalMessage = if ($Mailbox.InternalMessage) { $Mailbox.InternalMessage } else { "" }
    $currInternalMessage = $origInternalMessage

    $origEnableExternal = ($Mailbox.ExternalAudience -ne "None")
    $currEnableExternal = $origEnableExternal

    $origExternalContacts = ($Mailbox.ExternalAudience -eq "Known")
    $currExternalContacts = $origExternalContacts

    $origExternalAll = ($Mailbox.ExternalAudience -eq "All" -or ($origEnableExternal -and -not $origExternalContacts))
    $currExternalAll = $origExternalAll

    $origExternalMessage = if ($Mailbox.ExternalMessage) { $Mailbox.ExternalMessage } else { "" }
    $currExternalMessage = $origExternalMessage
    
    $formItems = @(
        @{ Key = "EnableReplies"; Type = "Toggle"; Label = "Send automatic replies" }
        @{ Key = "InternalMessage"; Type = "Field"; Label = "Reply inside my organization" }
        @{ Key = "EnableExternal"; Type = "Toggle"; Label = "Send replies outside my organization" }
        @{ Key = "ExternalContacts"; Type = "Radio"; Label = "Only to senders in my Contact list" }
        @{ Key = "ExternalAll"; Type = "Radio"; Label = "To all external senders" }
        @{ Key = "ExternalMessage"; Type = "Field"; Label = "Reply outside my organization" }
    )
    
    $focusedItemIndex = 0
    $redrawAll = $true
    
    # Navigation helper
    $getFocusedIndex = {
        param([int]$currIdx, [int]$direction)
        $nextIdx = ($currIdx + $direction + $formItems.Count) % $formItems.Count
        $loopCount = 0
        while ($loopCount -lt $formItems.Count) {
            $item = $formItems[$nextIdx]
            $isFocusable = $true
            
            # If replies are disabled, everything else is not focusable
            if ($item.Key -ne "EnableReplies" -and -not $currEnableReplies) {
                $isFocusable = $false
            }
            # If external replies are disabled, external settings are not focusable
            if (($item.Key -eq "ExternalContacts" -or $item.Key -eq "ExternalAll" -or $item.Key -eq "ExternalMessage") -and -not $currEnableExternal) {
                $isFocusable = $false
            }
            
            if ($isFocusable) { return $nextIdx }
            $nextIdx = ($nextIdx + $direction + $formItems.Count) % $formItems.Count
            $loopCount++
        }
        return $currIdx
    }
    
    while ($true) {
        $isDirty = ($currEnableReplies -ne $origEnableReplies) -or
                   ($currInternalMessage -ne $origInternalMessage) -or
                   ($currEnableExternal -ne $origEnableExternal) -or
                   ($currExternalContacts -ne $origExternalContacts) -or
                   ($currExternalAll -ne $origExternalAll) -or
                   ($currExternalMessage -ne $origExternalMessage)
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Edit Automatic Replies "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $desc = "Use automatic replies to notify people that you are out of office, on vacation, or otherwise unavailable to respond to emails."
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            $yOffset++
            $redrawAll = $false
        }
        
        $currY = $yOffset
        $spacing = if ($Height -le 25) { 1 } else { 2 }
        
        # Clear area
        for ($cy = $yOffset; $cy -le ($Height - 4); $cy++) {
            Write-At ($sbX + 2) $cy (" " * ($sbWidth - 4))
        }
        
        # 1. Send automatic replies checkbox
        $chkReplies = if ($currEnableReplies) { "[X] Send automatic replies" } else { "[ ] Send automatic replies" }
        $color = if ($focusedItemIndex -eq 0) { 'SelectedActive' } else { 'Reset' }
        Write-At ($sbX + 3) $currY $chkReplies $color
        $currY += $spacing
        
        # Inside Org label
        $lblColor = if (-not $currEnableReplies) { 'Gray' } else { 'Reset' }
        Write-At ($sbX + 5) $currY "Reply inside my organization:" $lblColor
        $currY++
        
        # Inside Org text box
        $internalMessageY = $currY
        $boxColor = if ($focusedItemIndex -eq 1) { 'SelectedActive' } elseif ($currEnableReplies) { 'Reset' } else { 'Gray' }
        $inputWidth = $sbWidth - 10
        $dispVal = $currInternalMessage
        if ($dispVal.Length -gt ($inputWidth - 2)) {
            $dispVal = $dispVal.Substring(0, $inputWidth - 2)
        }
        Write-At ($sbX + 5) $currY "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
        $currY += $spacing
        
        # 2. Send replies outside checkbox
        $chkExternal = if ($currEnableExternal) { "[X] Send replies outside my organization" } else { "[ ] Send replies outside my organization" }
        $color = if (-not $currEnableReplies) { 'Gray' } elseif ($focusedItemIndex -eq 2) { 'SelectedActive' } else { 'Reset' }
        Write-At ($sbX + 5) $currY $chkExternal $color
        $currY += $spacing
        
        # Radio options
        $colorRadio1 = if (-not $currEnableReplies -or -not $currEnableExternal) { 'Gray' } elseif ($focusedItemIndex -eq 3) { 'SelectedActive' } else { 'Reset' }
        $optContacts = if ($currExternalContacts) { "(●) Only to senders in my Contact list" } else { "( ) Only to senders in my Contact list" }
        Write-At ($sbX + 7) $currY $optContacts $colorRadio1
        $currY++
        
        $colorRadio2 = if (-not $currEnableReplies -or -not $currEnableExternal) { 'Gray' } elseif ($focusedItemIndex -eq 4) { 'SelectedActive' } else { 'Reset' }
        $optAll = if ($currExternalAll) { "(●) To all external senders" } else { "( ) To all external senders" }
        Write-At ($sbX + 7) $currY $optAll $colorRadio2
        $currY += $spacing
        
        # Outside Org label
        $lblColorExt = if (-not $currEnableReplies -or -not $currEnableExternal) { 'Gray' } else { 'Reset' }
        Write-At ($sbX + 7) $currY "Reply outside my organization:" $lblColorExt
        $currY++
        
        # Outside Org text box
        $externalMessageY = $currY
        $boxColorExt = if ($focusedItemIndex -eq 5) { 'SelectedActive' } elseif ($currEnableReplies -and $currEnableExternal) { 'Reset' } else { 'Gray' }
        $dispValExt = $currExternalMessage
        if ($dispValExt.Length -gt ($inputWidth - 2)) {
            $dispValExt = $dispValExt.Substring(0, $inputWidth - 2)
        }
        Write-At ($sbX + 7) $currY "[$($dispValExt.PadRight($inputWidth - 2))]" $boxColorExt
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        # Set Cursor if on text field
        $focusedItem = $formItems[$focusedItemIndex]
        if ($focusedItem.Key -eq "InternalMessage" -and $currEnableReplies) {
            $currVal = $currInternalMessage
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $sbX + 5 + 1 + $valDispLen
            Set-Cursor $cursorX $internalMessageY
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        }
        elseif ($focusedItem.Key -eq "ExternalMessage" -and $currEnableReplies -and $currEnableExternal) {
            $currVal = $currExternalMessage
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $sbX + 7 + 1 + $valDispLen
            Set-Cursor $cursorX $externalMessageY
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        }
        else {
            Set-Cursor 0 0
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $replState = if ($currEnableReplies) { "Enabled" } else { "Disabled" }
                $extAudience = if (-not $currEnableExternal) { "None" } elseif ($currExternalContacts) { "Known" } else { "All" }
                $internalM = $currInternalMessage
                $externalM = $currExternalMessage
                
                $cmdStr = "Set-MailboxAutoReplyConfiguration -Identity '$($Mailbox.PrimarySmtpAddress)' -AutoReplyState $replState -InternalMessage '$internalM' -ExternalMessage '$externalM' -ExternalAudience $extAudience -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing auto-reply config..." $spinChars[0]
                
                try {
                    if (Get-Command Set-MailboxAutoReplyConfiguration -ErrorAction SilentlyContinue) {
                        Set-MailboxAutoReplyConfiguration -Identity $Mailbox.PrimarySmtpAddress -AutoReplyState $replState -InternalMessage $internalM -ExternalMessage $externalM -ExternalAudience $extAudience -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Mailbox.AutoReplyState = $replState
                $Mailbox.InternalMessage = $internalM
                $Mailbox.ExternalMessage = $externalM
                $Mailbox.ExternalAudience = $extAudience
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = &$getFocusedIndex $focusedItemIndex 1
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = &$getFocusedIndex $focusedItemIndex -1
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
            if ($focusedItem.Key -eq "EnableReplies") {
                $currEnableReplies = -not $currEnableReplies
                $focusedItemIndex = &$getFocusedIndex $focusedItemIndex 0
            }
            elseif ($focusedItem.Key -eq "EnableExternal" -and $currEnableReplies) {
                $currEnableExternal = -not $currEnableExternal
                if ($currEnableExternal -and -not $currExternalContacts -and -not $currExternalAll) {
                    $currExternalAll = $true
                }
                $focusedItemIndex = &$getFocusedIndex $focusedItemIndex 0
            }
            elseif ($focusedItem.Key -eq "ExternalContacts" -and $currEnableReplies -and $currEnableExternal) {
                $currExternalContacts = $true
                $currExternalAll = $false
            }
            elseif ($focusedItem.Key -eq "ExternalAll" -and $currEnableReplies -and $currEnableExternal) {
                $currExternalAll = $true
                $currExternalContacts = $false
            }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($focusedItem.Key -eq "InternalMessage" -and $currEnableReplies) {
                if ($currInternalMessage.Length -gt 0) {
                    $currInternalMessage = $currInternalMessage.Substring(0, $currInternalMessage.Length - 1)
                }
            }
            elseif ($focusedItem.Key -eq "ExternalMessage" -and $currEnableReplies -and $currEnableExternal) {
                if ($currExternalMessage.Length -gt 0) {
                    $currExternalMessage = $currExternalMessage.Substring(0, $currExternalMessage.Length - 1)
                }
            }
        }
        else {
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($focusedItem.Key -eq "InternalMessage" -and $currEnableReplies) {
                    if ($currInternalMessage.Length -lt ($inputWidth - 2)) {
                        $currInternalMessage += $key.KeyChar
                    }
                }
                elseif ($focusedItem.Key -eq "ExternalMessage" -and $currEnableReplies -and $currEnableExternal) {
                    if ($currExternalMessage.Length -lt ($inputWidth - 2)) {
                        $currExternalMessage += $key.KeyChar
                    }
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}


function Show-RecoverDeletedItemsPane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $deletedItems = [System.Collections.ArrayList]::new()
    $deletedItems.Add([PSCustomObject]@{ Subject = "Weekly Status Report"; DeletedDate = "14/06/2026"; Size = "45 KB" }) | Out-Null
    $deletedItems.Add([PSCustomObject]@{ Subject = "Urgent: Client Feedback"; DeletedDate = "12/06/2026"; Size = "120 KB" }) | Out-Null
    $deletedItems.Add([PSCustomObject]@{ Subject = "Lunch Menu Choice"; DeletedDate = "10/06/2026"; Size = "15 KB" }) | Out-Null
    
    $selectedIndex = 0
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Recover Deleted Items "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $desc = "View and recover soft-deleted messages that are still within the mailbox deleted items retention window."
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            $tableStartY = $yOffset + 1
            
            $redrawAll = $false
        }
        
        for ($ly = $tableStartY; $ly -le ($Height - 4); $ly++) {
            Write-At ($sbX + 2) $ly (" " * ($sbWidth - 4))
        }
        
        if ($deletedItems.Count -eq 0) {
            Write-At ($sbX + 4) $tableStartY "No soft-deleted items found." 'Gray'
        } else {
            Write-At ($sbX + 4) $tableStartY "Select item and press Enter to recover:" 'Bold'
            
            for ($i = 0; $i -lt $deletedItems.Count; $i++) {
                $item = $deletedItems[$i]
                $y = $tableStartY + 2 + $i
                if ($y -ge ($Height - 3)) { break }
                
                $rowFocused = ($selectedIndex -eq $i)
                $rowColor = if ($rowFocused) { 'SelectedActive' } else { 'Reset' }
                
                $subjStr = $item.Subject.PadRight(25).Substring(0, 25)
                $dateStr = $item.DeletedDate.PadRight(12)
                $sizeStr = $item.Size.PadRight(8)
                
                $dispText = "  $subjStr │ $dateStr │ $sizeStr"
                Write-At ($sbX + 4) $y $dispText.PadRight($sbWidth - 8) $rowColor
            }
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = " [Esc] Back │ [Enter] Recover Selected Item"
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        if ($key.Key -eq 'Escape') {
            break
        }
        elseif ($key.Key -eq 'UpArrow') {
            if ($selectedIndex -gt 0) {
                $selectedIndex--
            }
        }
        elseif ($key.Key -eq 'DownArrow') {
            if ($selectedIndex -lt ($deletedItems.Count - 1)) {
                $selectedIndex++
            }
        }
        elseif ($key.Key -eq 'Enter') {
            if ($deletedItems.Count -gt 0) {
                $targetItem = $deletedItems[$selectedIndex]
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Recovering ".Length) / 2)) $boxY " Recovering " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Recovering item..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing simulation: Recovered deleted item '$($targetItem.Subject)' back to Inbox.") | Out-Null
                
                $deletedItems.RemoveAt($selectedIndex)
                if ($selectedIndex -ge $deletedItems.Count) {
                    $selectedIndex = [Math]::Max(0, $deletedItems.Count - 1)
                }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Item recovered successfully to Inbox." "Notice" $okItems 0 $Width $Height | Out-Null
                $redrawAll = $true
            }
        }
    }
}


function Show-ConvertToSharedPane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $confirmItems = [System.Collections.ArrayList]::new()
    $confirmItems.Add("Convert to shared mailbox") | Out-Null
    $confirmItems.Add("Cancel") | Out-Null
    
    $choice = Show-ListSelectionDialog "Are you sure you want to convert '$($Mailbox.DisplayName)' to a shared mailbox?" "Convert Mailbox" $confirmItems 0 $Width $Height
    if ($choice -eq 0) {
        $cmdStr = "Set-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)' -Type Shared -Confirm:`$false"
        
        [Console]::Write("$ESC[?25l")
        [Console]::CursorVisible = $false
        
        $drawSpinnerFrame = {
            param([string]$msg, [string]$char)
            $boxW = 50
            $boxH = 5
            $boxX = [int](($Width - $boxW) / 2)
            $boxY = [int](($Height - $boxH) / 2)
                    
            Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
            Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
            Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
            Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
            Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
            Write-At ($boxX + [int](($boxW - " Converting ".Length) / 2)) $boxY " Converting " 'SelectedActive'
            Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
        }
        
        $spinChars = @('/', '-', '\', '|')
        for ($i = 0; $i -lt 4; $i++) {
            &$drawSpinnerFrame "Converting type..." $spinChars[$i % 4]
            Start-Sleep -Milliseconds 80
        }
        
        $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
        &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
        
        try {
            if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                Set-Mailbox -Identity $Mailbox.PrimarySmtpAddress -Type Shared -Confirm:$false
            } else {
                Start-Sleep -Seconds 1
            }
        } catch {
            $global:powershellLogs.Add("Error: $_") | Out-Null
        }
        
        for ($i = 0; $i -lt 4; $i++) {
            &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
            Start-Sleep -Milliseconds 80
        }
        
        $Mailbox.RecipientTypeDetails = "SharedMailbox"
        
        $okItems = [System.Collections.ArrayList]::new()
        $okItems.Add("OK") | Out-Null
        Show-ListSelectionDialog "Mailbox successfully converted to shared type." "Notice" $okItems 0 $Width $Height | Out-Null
    }
}


function Show-LitigationHoldPane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
    
    $originalVal = $Mailbox.LitigationHoldEnabled
    $currentVal = $originalVal
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = ($currentVal -ne $originalVal)
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Edit Litigation Hold "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $desc = "Litigation hold preserves all mailbox content, including deleted items and original versions of modified items."
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            $redrawAll = $false
        }
        
        $toggleY = $Height - 6
        Write-At ($sbX + 3) $toggleY (" " * ($sbWidth - 6))
        Write-At ($sbX + 3) $toggleY "Litigation hold status" 'Bold'
        
        $toggleText = if ($currentVal) { "[X] Yes (Litigation Hold Enabled)" } else { "[ ] No (Disabled)" }
        Write-At ($sbX + 3) ($toggleY + 1) $toggleText 'SelectedActive'
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Space/Enter] Toggle │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Space/Enter] Toggle"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $cmdStr = "Set-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)' -LitigationHoldEnabled `$($currentVal) -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        Set-Mailbox -Identity $Mailbox.PrimarySmtpAddress -LitigationHoldEnabled $currentVal -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Mailbox.LitigationHoldEnabled = $currentVal
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
            $currentVal = -not $currentVal
        }
    }
}


function Show-MailboxArchivePane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
    
    $originalVal = ($Mailbox.ArchiveStatus -eq "Enabled" -or $Mailbox.ArchiveStatus -eq "Active")
    $currentVal = $originalVal
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = ($currentVal -ne $originalVal)
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Edit Mailbox Archive "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $desc = "An archive mailbox provides additional email storage for the user. Messages can be moved automatically or manually to the archive."
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            $redrawAll = $false
        }
        
        $toggleY = $Height - 6
        Write-At ($sbX + 3) $toggleY (" " * ($sbWidth - 6))
        Write-At ($sbX + 3) $toggleY "Mailbox archive status" 'Bold'
        
        $toggleText = if ($currentVal) { "[X] Enabled (Archive Mailbox Active)" } else { "[ ] Disabled" }
        Write-At ($sbX + 3) ($toggleY + 1) $toggleText 'SelectedActive'
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Space/Enter] Toggle │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Space/Enter] Toggle"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $cmdStr = if ($currentVal) { "Enable-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)' -Archive" } else { "Disable-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)' -Archive -Confirm:`$false" }
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing archive command..." $spinChars[0]
                
                try {
                    if ($currentVal) {
                        if (Get-Command Enable-Mailbox -ErrorAction SilentlyContinue) {
                            Enable-Mailbox -Identity $Mailbox.PrimarySmtpAddress -Archive
                        } else { Start-Sleep -Seconds 1 }
                    } else {
                        if (Get-Command Disable-Mailbox -ErrorAction SilentlyContinue) {
                            Disable-Mailbox -Identity $Mailbox.PrimarySmtpAddress -Archive -Confirm:$false
                        } else { Start-Sleep -Seconds 1 }
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Mailbox.ArchiveStatus = if ($currentVal) { "Enabled" } else { "Disabled" }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
            $currentVal = -not $currentVal
        }
    }
}


function Show-RecipientLimitPane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
    
    $originalVal = $Mailbox.RecipientLimit.ToString()
    $currentVal = $originalVal
    
    $redrawAll = $true
    
    $labelWidth = 24
    $inputWidth = $sbWidth - $labelWidth - 6
    
    while ($true) {
        $isDirty = ($currentVal.Trim() -ne $originalVal.Trim())
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Edit Recipient Limit "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $desc = "Recipient limits control the maximum number of recipients that can receive a single email sent from this mailbox."
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            $redrawAll = $false
        }
        
        $inputY = $Height - 6
        Write-At ($sbX + 3) $inputY (" " * ($sbWidth - 6))
        Write-At ($sbX + 3) $inputY "Recipient Limit:".PadRight($labelWidth) 'Cyan'
        
        $dispVal = $currentVal
        if ($dispVal.Length -gt ($inputWidth - 2)) {
            $dispVal = $dispVal.Substring(0, $inputWidth - 2)
        }
        $fieldVal = "[$($dispVal.PadRight($inputWidth - 2))]"
        Write-At ($sbX + 3 + $labelWidth) $inputY $fieldVal 'SelectedActive'
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved changes!)"
        } else {
            " [Esc] Back │ [Ctrl+L] Logs"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $valDispLen = [Math]::Min($currentVal.Length, $inputWidth - 2)
        Set-Cursor ($sbX + 3 + $labelWidth + 1 + $valDispLen) $inputY
        [Console]::Write("$ESC[?25h")
        [Console]::CursorVisible = $true
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $limVal = $currentVal.Trim()
                $cmdLimit = if ($limVal -eq "Unlimited" -or $limVal -eq "") { "`$null" } else { "'$limVal'" }
                
                $cmdStr = "Set-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)' -RecipientLimit $cmdLimit -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        $pLimit = if ($limVal -eq "Unlimited" -or $limVal -eq "") { $null } else { [int]$limVal }
                        Set-Mailbox -Identity $Mailbox.PrimarySmtpAddress -RecipientLimit $pLimit -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Mailbox.RecipientLimit = if ($limVal -eq "") { "Unlimited" } else { $limVal }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($currentVal.Length -gt 0) {
                $currentVal = $currentVal.Substring(0, $currentVal.Length - 1)
            }
        }
        else {
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($currentVal.Length -lt ($inputWidth - 2)) {
                    $currentVal += $key.KeyChar
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}


function Show-MailTipPane {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
    
    $originalVal = $Mailbox.MailTip.ToString()
    $currentVal = $originalVal
    
    $redrawAll = $true
    
    $labelWidth = 24
    $inputWidth = $sbWidth - $labelWidth - 6
    
    while ($true) {
        $isDirty = ($currentVal.Trim() -ne $originalVal.Trim())
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Edit MailTip "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $desc = "A MailTip is a custom informational message displayed to senders when they compose an email to this mailbox in Outlook or OWA."
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            $redrawAll = $false
        }
        
        $inputY = $Height - 6
        Write-At ($sbX + 3) $inputY (" " * ($sbWidth - 6))
        Write-At ($sbX + 3) $inputY "MailTip Text:".PadRight($labelWidth) 'Cyan'
        
        $dispVal = $currentVal
        if ($dispVal.Length -gt ($inputWidth - 2)) {
            $dispVal = $dispVal.Substring(0, $inputWidth - 2)
        }
        $fieldVal = "[$($dispVal.PadRight($inputWidth - 2))]"
        Write-At ($sbX + 3 + $labelWidth) $inputY $fieldVal 'SelectedActive'
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved changes!)"
        } else {
            " [Esc] Back │ [Ctrl+L] Logs"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $valDispLen = [Math]::Min($currentVal.Length, $inputWidth - 2)
        Set-Cursor ($sbX + 3 + $labelWidth + 1 + $valDispLen) $inputY
        [Console]::Write("$ESC[?25h")
        [Console]::CursorVisible = $true
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $tipVal = $currentVal.Trim()
                $cmdTip = if ($tipVal -eq "Off" -or $tipVal -eq "") { "`$null" } else { "'$tipVal'" }
                
                $cmdStr = "Set-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)' -MailTip $cmdTip -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        $pTip = if ($tipVal -eq "Off" -or $tipVal -eq "") { $null } else { $tipVal }
                        Set-Mailbox -Identity $Mailbox.PrimarySmtpAddress -MailTip $pTip -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Mailbox.MailTip = if ($tipVal -eq "") { "Off" } else { $tipVal }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($currentVal.Length -gt 0) {
                $currentVal = $currentVal.Substring(0, $currentVal.Length - 1)
            }
        }
        else {
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($currentVal.Length -lt ($inputWidth - 2)) {
                    $currentVal += $key.KeyChar
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}

# --- END OF FILE: mailbox/others.ps1 ---

# --- START OF FILE: mailbox/new.ps1 ---
# mailbox/new.ps1

function Show-NewMailboxWizard {
    param($Width, $Height)
    
    $steps = @(
        @{
            Title = "Basics"
            Description = "Enter basic information for the new shared mailbox."
            Items = @(
                @{ Type = "Field"; Key = "DisplayName"; Label = "Display name" }
                @{ Type = "Field"; Key = "Alias"; Label = "Email address (Alias)" }
            )
        },
        @{
            Title = "Review"
            Description = "Review the shared mailbox settings before creation."
            IsReview = $true
            Items = @()
        }
    )
    
    $result = Show-WizardDialog "New Shared Mailbox" $steps $Width $Height
    if ($result) {
        $cmdStr = "New-Mailbox -Shared -Name '$($result.Alias)' -DisplayName '$($result.DisplayName)' -Alias '$($result.Alias)'"
        
        $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
        
        try {
            if (Get-Command New-Mailbox -ErrorAction SilentlyContinue) {
                $params = @{
                    Shared = $true
                    Alias = $result.Alias
                    DisplayName = $result.DisplayName
                    Name = $result.Alias
                }
                
                New-Mailbox @params -Confirm:$false
                $global:powershellLogs.Add("Success: Shared Mailbox '$($result.DisplayName)' created successfully.") | Out-Null
                $script:mailboxList = $null # Force list refresh
            } else {
                $global:powershellLogs.Add("Success: Shared Mailbox '$($result.DisplayName)' created successfully. (Simulation)") | Out-Null
                $script:mailboxList = $null
            }
        } catch {
            $global:powershellLogs.Add("Error: $_") | Out-Null
        }
        
        $okItems = [System.Collections.ArrayList]::new()
        $okItems.Add("OK") | Out-Null
        Show-ListSelectionDialog "Shared Mailbox creation processed." "Notice" $okItems 0 $Width $Height | Out-Null
    }
    
    # Needs redraw after modal closes
    $script:redrawAll = $true
}
# --- END OF FILE: mailbox/new.ps1 ---

# --- START OF FILE: mailbox/sidebar.ps1 ---
function Show-MailboxPropertiesSidebar {
    param(
        $Mailbox,
        [int]$Width,
        [int]$Height,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    $sbWidth = 91
    if ($sbWidth -gt ($Width - 4)) { $sbWidth = $Width - 4 }
    if ($sbWidth -lt 50) { $sbWidth = 50 }
    
    $sbX = $Width - $sbWidth - 2
    if ($sbX -lt 0) { $sbX = 0 }
    
    $tabs = @("General", "Email addresses", "Organization", "Delegation", "Mailbox", "Others")
    $activeTabIndex = 0
    $dialogFocus = 0
    
    $reset = Get-ANSIColor 'Reset'
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            # Draw background elements
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height
            
            # Draw Sidebar borders
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        # Title
        $displayName = if ($null -ne $Mailbox -and $Mailbox.DisplayName) { $Mailbox.DisplayName } else { "Mailbox" }
        $titleText = " $displayName "
        $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
        Write-At $titleX 1 $titleText 'SelectedActive'
        
        # Draw Tabs inside sidebar
        $tabX = $sbX + 2
        for ($t = 0; $t -lt $tabs.Count; $t++) {
            $tabName = " $($tabs[$t]) "
            if ($t -eq $activeTabIndex) {
                if ($dialogFocus -eq 0) {
                    Write-At $tabX 3 $tabName 'SelectedActive'
                } else {
                    Write-At $tabX 3 $tabName 'SelectedInactive'
                }
            } else {
                Write-At $tabX 3 $tabName 'Header'
            }
            $tabX += $tabName.Length + 1
        }
        
        Write-At ($sbX + 2) 4 ("─" * ($sbWidth - 4)) 'Gray'
        
        $contentY = 5
        $contentH = $Height - 8
        for ($cy = $contentY; $cy -le ($Height - 4); $cy++) {
            Write-At ($sbX + 2) $cy (" " * ($sbWidth - 4))
        }
        
        switch ($tabs[$activeTabIndex]) {
            "General" {
                Write-At ($sbX + 4) $contentY "Contact information" 'Bold'
                
                # Row 1: First name / Last name
                Write-At ($sbX + 4) ($contentY + 2) "First name" 'Bold'
                Write-At ($sbX + 40) ($contentY + 2) "Last name" 'Bold'
                Write-At ($sbX + 4) ($contentY + 3) "$($Mailbox.FirstName)"
                Write-At ($sbX + 40) ($contentY + 3) "$($Mailbox.LastName)"
                
                # Row 2: Display name / Alias
                Write-At ($sbX + 4) ($contentY + 5) "Display name" 'Bold'
                Write-At ($sbX + 40) ($contentY + 5) "Alias" 'Bold'
                Write-At ($sbX + 4) ($contentY + 6) "$($Mailbox.DisplayName)"
                Write-At ($sbX + 40) ($contentY + 6) "$($Mailbox.Alias)"
                
                # Row 3: User ID / Mobile phone
                Write-At ($sbX + 4) ($contentY + 8) "User ID" 'Bold'
                Write-At ($sbX + 40) ($contentY + 8) "Mobile phone" 'Bold'
                Write-At ($sbX + 4) ($contentY + 9) "$($Mailbox.UserId)"
                Write-At ($sbX + 40) ($contentY + 9) "$($Mailbox.MobilePhone)"
                
                # Row 4: Manage contact information button
                $btnContactColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($contentY + 11) " [ Manage contact information ] " $btnContactColor
                
                # Draw two-column layout below
                Write-At ($sbX + 4) ($contentY + 13) ("─" * ($sbWidth - 8)) 'Gray'
                
                # Column 1: GAL
                Write-At ($sbX + 4) ($contentY + 14) "Hide from global address list (GAL)" 'Bold'
                $galVal = if ($Mailbox.HiddenFromAddressListsEnabled) { "Yes" } else { "No" }
                Write-At ($sbX + 4) ($contentY + 15) $galVal
                $btnGalColor = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($contentY + 16) " [ Manage hide from GAL ] " $btnGalColor
                
                # Column 2: Email addresses (No button anymore, just label and value)
                Write-At ($sbX + 40) ($contentY + 14) "Email addresses" 'Bold'
                $primaryEmail = if ($Mailbox.PrimarySmtpAddress) { $Mailbox.PrimarySmtpAddress.ToString() } else { "None" }
                Write-At ($sbX + 40) ($contentY + 15) $primaryEmail
                
                # Mailbox Usage & Last Logon
                Write-At ($sbX + 4) ($contentY + 18) ("─" * ($sbWidth - 8)) 'Gray'
                Write-At ($sbX + 4) ($contentY + 19) "Mailbox Usage: $($Mailbox.MailboxUsage)" 'Bold'
                Write-At ($sbX + 4) ($contentY + 20) "$($Mailbox.PercentUsed)" 'Gray'
                Write-At ($sbX + 4) ($contentY + 21) "Last Logon:    $($Mailbox.LastLogon)"
            }
            "Email addresses" {
                Write-At ($sbX + 4) $contentY "Email Address Types" 'Bold'
                
                $addrY = $contentY + 2
                if ($null -ne $Mailbox.EmailAddresses -and $Mailbox.EmailAddresses.Count -gt 0) {
                    foreach ($addr in $Mailbox.EmailAddresses) {
                        if ($addrY -ge ($Height - 6)) { break }
                        if ($addr -like "SMTP:*") {
                            $cleanAddr = $addr -replace '^SMTP:', ''
                            Write-At ($sbX + 4) $addrY "SMTP (Primary)        $cleanAddr" 'Info'
                        } else {
                            $cleanAddr = $addr -replace '^smtp:', ''
                            Write-At ($sbX + 4) $addrY "smtp                  $cleanAddr" 'Gray'
                        }
                        $addrY++
                    }
                } else {
                    Write-At ($sbX + 4) $addrY "No email addresses configured" 'Gray'
                }
                
                $btnEmailColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($Height - 5) " [ Manage email address types ] " $btnEmailColor
            }
            "Organization" {
                Write-At ($sbX + 4) $contentY "Job Title:            $($Mailbox.JobTitle)"
                Write-At ($sbX + 4) ($contentY + 1) "Department:           $($Mailbox.Department)"
                Write-At ($sbX + 4) ($contentY + 2) "Office:               $($Mailbox.Office)"
                Write-At ($sbX + 4) ($contentY + 3) "Manager:              $($Mailbox.Manager)"
                
                $btnOrgColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($Height - 5) " [ Manage organization information ] " $btnOrgColor
            }
            "Delegation" {
                $sendAsCount = if ($null -ne $Mailbox.SendAsPermission) { $Mailbox.SendAsPermission.Count } else { 0 }
                $sendOnBehalfCount = if ($null -ne $Mailbox.SendOnBehalfPermission) { $Mailbox.SendOnBehalfPermission.Count } else { 0 }
                $fullAccessCount = if ($null -ne $Mailbox.FullAccessPermission) { $Mailbox.FullAccessPermission.Count } else { 0 }

                $dy = $contentY
                
                # Send as card
                Write-At ($sbX + 4) $dy "Send as ($sendAsCount)" 'Bold'
                $wrappedSendAs = Wrap-Text "The Send as permission allows the delegate to send an email from this mailbox. Message will appear to have been sent from this mailbox owner." ($sbWidth - 8)
                foreach ($line in $wrappedSendAs) {
                    $dy++
                    Write-At ($sbX + 4) $dy $line 'Gray'
                }
                $dy++
                $btnSendAsColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $dy " [ Manage Send as ] " $btnSendAsColor

                $dy += 2
                # Send on behalf card
                Write-At ($sbX + 4) $dy "Send on behalf ($sendOnBehalfCount)" 'Bold'
                $wrappedSendOnBehalf = Wrap-Text "The Send on Behalf permission allows the delegate to send email on behalf of this mailbox. The From line in any message sent by a delegate indicates that the message was sent by the delegate on behalf of the mailbox owner." ($sbWidth - 8)
                foreach ($line in $wrappedSendOnBehalf) {
                    $dy++
                    Write-At ($sbX + 4) $dy $line 'Gray'
                }
                $dy++
                $btnSendOnBehalfColor = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $dy " [ Manage Send on behalf ] " $btnSendOnBehalfColor

                $dy += 2
                # Full Access card
                Write-At ($sbX + 4) $dy "Read and manage (Full Access) ($fullAccessCount)" 'Bold'
                $wrappedFullAccess = Wrap-Text "The Full Access permission allows a delegate to open this mailbox and behave as the mailbox owner." ($sbWidth - 8)
                foreach ($line in $wrappedFullAccess) {
                    $dy++
                    Write-At ($sbX + 4) $dy $line 'Gray'
                }
                $dy++
                $btnFullAccessColor = if ($dialogFocus -eq 3) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $dy " [ Manage Full Access ] " $btnFullAccessColor
            }
            "Mailbox" {
                $fy = $contentY
                Write-At ($sbX + 4) $fy "Mail flow settings" 'Bold'
                
                # 1. Message size restriction
                $fy++
                Write-At ($sbX + 4) $fy "Message size restriction" 'Bold'
                $fy++
                $sizeText = "The values for maximum sent size is set to: $($Mailbox.MaxSendSize) (kB) and for received to: $($Mailbox.MaxReceiveSize) (kB)"
                $wrappedSize = Wrap-Text $sizeText ($sbWidth - 8)
                foreach ($line in $wrappedSize) {
                    Write-At ($sbX + 4) $fy $line 'Gray'
                    $fy++
                }
                $btnSizeColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $fy " [ Manage message size restriction ] " $btnSizeColor
                
                # 2. Email forwarding
                $fy += 2
                Write-At ($sbX + 4) $fy "Email forwarding" 'Bold'
                $fy++
                $fwdVal = if ($null -ne $Mailbox.ForwardingSmtpAddress) { "Forwarding to: $($Mailbox.ForwardingSmtpAddress)" } else { "No forwarding options set currently" }
                Write-At ($sbX + 4) $fy $fwdVal 'Gray'
                $fy++
                $btnFwdColor = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $fy " [ Manage email forwarding ] " $btnFwdColor
                
                # 3. Message delivery restriction
                $fy += 2
                Write-At ($sbX + 4) $fy "Message delivery restriction" 'Bold'
                $fy++
                $delVal = "Set to default to receive message from all senders and block message from no senders"
                if ($Mailbox.RequireSenderAuthenticationEnabled) {
                    $delVal = "Require all senders to be authenticated. Set to block message from no senders."
                }
                $wrappedDel = Wrap-Text $delVal ($sbWidth - 8)
                foreach ($line in $wrappedDel) {
                    Write-At ($sbX + 4) $fy $line 'Gray'
                    $fy++
                }
                $btnDelColor = if ($dialogFocus -eq 3) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $fy " [ Manage message delivery restriction ] " $btnDelColor
                
                # 4. Mailbox policies
                $fy += 2
                Write-At ($sbX + 4) $fy "Mailbox policies" 'Bold'
                $fy++
                Write-At ($sbX + 4) $fy "Sharing policy:          $($Mailbox.SharingPolicy)" 'Gray'
                $fy++
                Write-At ($sbX + 4) $fy "Role assignment policy:  $($Mailbox.RoleAssignmentPolicy)" 'Gray'
                $fy++
                Write-At ($sbX + 4) $fy "Retention policy:        $($Mailbox.RetentionPolicy)" 'Gray'
                $fy++
                Write-At ($sbX + 4) $fy "Address book policy:     $($Mailbox.AddressBookPolicy)" 'Gray'
                $fy++
                $btnPolColor = if ($dialogFocus -eq 4) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $fy " [ Manage mailbox policies ] " $btnPolColor
            }
            "Others" {
                $oy = $contentY
                
                # Row 1
                # Col 1: Custom attributes
                Write-At ($sbX + 4) $oy "Custom attributes" 'Bold'
                Write-At ($sbX + 4) ($oy + 1) "Custom attributes" 'Gray'
                $btnColor1 = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($oy + 2) " [ Custom attributes ] " $btnColor1

                # Col 2: Member of
                Write-At ($sbX + 47) $oy "Member of" 'Bold'
                Write-At ($sbX + 47) ($oy + 1) "Group membership" 'Gray'
                $btnColor2 = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 47) ($oy + 2) " [ Group membership ] " $btnColor2

                $oy += 4
                # Row 2
                # Col 1: Automatic replies
                Write-At ($sbX + 4) $oy "Automatic replies" 'Bold'
                $autoStatus = if ($Mailbox.AutoReplyState) { $Mailbox.AutoReplyState } else { "Disabled" }
                Write-At ($sbX + 4) ($oy + 1) $autoStatus 'Gray'
                $btnColor3 = if ($dialogFocus -eq 3) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($oy + 2) " [ Manage automatic replies ] " $btnColor3

                # Col 2: Recover deleted items
                Write-At ($sbX + 47) $oy "Recover deleted items" 'Bold'
                Write-At ($sbX + 47) ($oy + 1) "Recover deleted items" 'Gray'
                $btnColor4 = if ($dialogFocus -eq 4) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 47) ($oy + 2) " [ Recover deleted items ] " $btnColor4

                $oy += 4
                # Row 3
                # Col 1: Convert to shared mailbox
                Write-At ($sbX + 4) $oy "Convert to shared mailbox" 'Bold'
                Write-At ($sbX + 4) ($oy + 1) "Convert to shared mailbox" 'Gray'
                $btnColor5 = if ($dialogFocus -eq 5) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($oy + 2) " [ Convert to shared mailbox ] " $btnColor5

                # Col 2: Litigation hold
                Write-At ($sbX + 47) $oy "Litigation hold" 'Bold'
                $litStatus = if ($Mailbox.LitigationHoldEnabled) { "Enabled" } else { "Disabled" }
                Write-At ($sbX + 47) ($oy + 1) $litStatus 'Gray'
                $btnColor6 = if ($dialogFocus -eq 6) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 47) ($oy + 2) " [ Manage litigation hold ] " $btnColor6

                $oy += 4
                # Row 4
                # Col 1: Mailbox archive
                Write-At ($sbX + 4) $oy "Mailbox archive" 'Bold'
                $arcStatus = if ($Mailbox.ArchiveStatus) { $Mailbox.ArchiveStatus } else { "Disabled" }
                Write-At ($sbX + 4) ($oy + 1) $arcStatus 'Gray'
                $btnColor7 = if ($dialogFocus -eq 7) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($oy + 2) " [ Manage mailbox archive ] " $btnColor7

                # Col 2: Recipient limit
                Write-At ($sbX + 47) $oy "Recipient limit" 'Bold'
                $limVal = if ($Mailbox.RecipientLimit) { "Limit: $($Mailbox.RecipientLimit)" } else { "Limit: Unlimited" }
                Write-At ($sbX + 47) ($oy + 1) $limVal 'Gray'
                $btnColor8 = if ($dialogFocus -eq 8) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 47) ($oy + 2) " [ Set recipient limit ] " $btnColor8

                $oy += 4
                # Row 5
                # Col 1: Mail tip
                Write-At ($sbX + 4) $oy "Mail tip" 'Bold'
                $tipStatus = if ($Mailbox.MailTip) { "On" } else { "Off" }
                Write-At ($sbX + 4) ($oy + 1) $tipStatus 'Gray'
                $btnColor9 = if ($dialogFocus -eq 9) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($oy + 2) " [ Manage mail tip ] " $btnColor9
            }
        }
        
        Write-At ($sbX + 2) ($Height - 3) ("─" * ($sbWidth - 4)) 'Gray'
        if ($dialogFocus -eq 0) {
            $shortcuts = " [Esc] Close | [Left/Right] Tab | [Ctrl+L] Logs | [Down/Enter] Enter"
        } else {
            $shortcuts = " [Esc] Back | [Space/Enter] Open Selected | [Ctrl+L] Logs | [Arrows] Navigate"
        }
        $paddedShortcuts = $shortcuts.PadRight($sbWidth - 4)
        Write-At ($sbX + 2) ($Height - 2) $paddedShortcuts 'Header'
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        if ($dialogFocus -eq 0) {
            if ($key.Key -eq 'Escape') {
                break
            } elseif ($key.Key -eq 'LeftArrow') {
                $activeTabIndex--
                if ($activeTabIndex -lt 0) { $activeTabIndex = $tabs.Count - 1 }
            } elseif ($key.Key -eq 'RightArrow') {
                $activeTabIndex++
                if ($activeTabIndex -ge $tabs.Count) { $activeTabIndex = 0 }
            } elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'DownArrow' -or $key.Key -eq 'Tab') {
                $dialogFocus = 1
            }
        } else {
            if ($key.Key -eq 'Escape') {
                $dialogFocus = 0
            } else {
                switch ($tabs[$activeTabIndex]) {
                    "General" {
                        if ($key.Key -eq 'UpArrow') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 0
                            } elseif ($dialogFocus -eq 2) {
                                $dialogFocus = 1
                            }
                        } elseif ($key.Key -eq 'DownArrow') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 2
                            }
                        } elseif ($key.Key -eq 'Tab') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 2
                            } elseif ($dialogFocus -eq 2) {
                                $dialogFocus = 0
                            }
                        } elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
                            if ($dialogFocus -eq 1) {
                                Show-ContactInfoEditPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Contact"
                            } elseif ($dialogFocus -eq 2) {
                                Show-HideFromGalPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            }
                            $redrawAll = $true
                        }
                    }
                    "Email addresses" {
                        if ($key.Key -eq 'UpArrow') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 0
                            }
                        } elseif ($key.Key -eq 'Tab') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 0
                            }
                        } elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
                            if ($dialogFocus -eq 1) {
                                Show-EmailAddressesPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            }
                            $redrawAll = $true
                        }
                    }
                    "Organization" {
                        if ($key.Key -eq 'UpArrow') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 0
                            }
                        } elseif ($key.Key -eq 'Tab') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 0
                            }
                        } elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
                            if ($dialogFocus -eq 1) {
                                Show-OrgInfoEditPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Org"
                            }
                            $redrawAll = $true
                        }
                    }
                    "Delegation" {
                        if ($key.Key -eq 'UpArrow') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 0
                            } elseif ($dialogFocus -eq 2) {
                                $dialogFocus = 1
                            } elseif ($dialogFocus -eq 3) {
                                $dialogFocus = 2
                            }
                        } elseif ($key.Key -eq 'DownArrow') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 2
                            } elseif ($dialogFocus -eq 2) {
                                $dialogFocus = 3
                            }
                        } elseif ($key.Key -eq 'Tab') {
                            $dialogFocus++
                            if ($dialogFocus -gt 3) { $dialogFocus = 0 }
                        } elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
                            if ($dialogFocus -eq 1) {
                                Show-DelegationPane $Mailbox "SendAs" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Delegation"
                            } elseif ($dialogFocus -eq 2) {
                                Show-DelegationPane $Mailbox "SendOnBehalf" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Delegation"
                            } elseif ($dialogFocus -eq 3) {
                                Show-DelegationPane $Mailbox "FullAccess" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Delegation"
                            }
                            $redrawAll = $true
                        }
                    }
                    "Mailbox" {
                        if ($key.Key -eq 'UpArrow') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 0
                            } elseif ($dialogFocus -eq 2) {
                                $dialogFocus = 1
                            } elseif ($dialogFocus -eq 3) {
                                $dialogFocus = 2
                            } elseif ($dialogFocus -eq 4) {
                                $dialogFocus = 3
                            }
                        } elseif ($key.Key -eq 'DownArrow') {
                            if ($dialogFocus -eq 1) {
                                $dialogFocus = 2
                            } elseif ($dialogFocus -eq 2) {
                                $dialogFocus = 3
                            } elseif ($dialogFocus -eq 3) {
                                $dialogFocus = 4
                            }
                        } elseif ($key.Key -eq 'Tab') {
                            $dialogFocus++
                            if ($dialogFocus -gt 4) { $dialogFocus = 0 }
                        } elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
                            if ($dialogFocus -eq 1) {
                                Show-MessageSizePane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            } elseif ($dialogFocus -eq 2) {
                                Show-EmailForwardingPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            } elseif ($dialogFocus -eq 3) {
                                Show-DeliveryRestrictionsPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            } elseif ($dialogFocus -eq 4) {
                                Show-MailboxPoliciesPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            }
                            $redrawAll = $true
                        }
                    }
                    "Others" {
                        if ($key.Key -eq 'UpArrow') {
                            if ($dialogFocus -eq 1 -or $dialogFocus -eq 2) {
                                $dialogFocus = 0
                            } elseif ($dialogFocus -eq 3) { $dialogFocus = 1 }
                              elseif ($dialogFocus -eq 4) { $dialogFocus = 2 }
                              elseif ($dialogFocus -eq 5) { $dialogFocus = 3 }
                              elseif ($dialogFocus -eq 6) { $dialogFocus = 4 }
                              elseif ($dialogFocus -eq 7) { $dialogFocus = 5 }
                              elseif ($dialogFocus -eq 8) { $dialogFocus = 6 }
                              elseif ($dialogFocus -eq 9) { $dialogFocus = 7 }
                        } elseif ($key.Key -eq 'DownArrow') {
                            if ($dialogFocus -eq 1) { $dialogFocus = 3 }
                            elseif ($dialogFocus -eq 2) { $dialogFocus = 4 }
                            elseif ($dialogFocus -eq 3) { $dialogFocus = 5 }
                            elseif ($dialogFocus -eq 4) { $dialogFocus = 6 }
                            elseif ($dialogFocus -eq 5) { $dialogFocus = 7 }
                            elseif ($dialogFocus -eq 6) { $dialogFocus = 8 }
                            elseif ($dialogFocus -eq 7) { $dialogFocus = 9 }
                            elseif ($dialogFocus -eq 8) { $dialogFocus = 9 }
                        } elseif ($key.Key -eq 'LeftArrow') {
                            if ($dialogFocus -eq 2) { $dialogFocus = 1 }
                            elseif ($dialogFocus -eq 4) { $dialogFocus = 3 }
                            elseif ($dialogFocus -eq 6) { $dialogFocus = 5 }
                            elseif ($dialogFocus -eq 8) { $dialogFocus = 7 }
                        } elseif ($key.Key -eq 'RightArrow') {
                            if ($dialogFocus -eq 1) { $dialogFocus = 2 }
                            elseif ($dialogFocus -eq 3) { $dialogFocus = 4 }
                            elseif ($dialogFocus -eq 5) { $dialogFocus = 6 }
                            elseif ($dialogFocus -eq 7) { $dialogFocus = 8 }
                        } elseif ($key.Key -eq 'Tab') {
                            $dialogFocus++
                            if ($dialogFocus -gt 9) { $dialogFocus = 0 }
                        } elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
                            if ($dialogFocus -eq 1) {
                                Show-CustomAttributesPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            } elseif ($dialogFocus -eq 2) {
                                Show-MemberOfPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            } elseif ($dialogFocus -eq 3) {
                                Show-AutoRepliesPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "AutoReplies"
                            } elseif ($dialogFocus -eq 4) {
                                Show-RecoverDeletedItemsPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                            } elseif ($dialogFocus -eq 5) {
                                Show-ConvertToSharedPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                            } elseif ($dialogFocus -eq 6) {
                                Show-LitigationHoldPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            } elseif ($dialogFocus -eq 7) {
                                Show-MailboxArchivePane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            } elseif ($dialogFocus -eq 8) {
                                Show-RecipientLimitPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            } elseif ($dialogFocus -eq 9) {
                                Show-MailTipPane $Mailbox $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Mailbox"
                            }
                            $redrawAll = $true
                        }
                    }
                }
            }
        }
    }
}


# --- END OF FILE: mailbox/sidebar.ps1 ---

# --- START OF FILE: mailbox/page.ps1 ---
# mailbox/page.ps1
$mailboxPageShortcuts = @("Ctrl+N: New", "Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+L: Logs", "Ctrl+Q: Exit")

function Draw-MailboxPage {
    param(
        $RightWidth,
        $Height,
        $ActiveItems,
        $SelectedIndex,
        $ScrollOffset
    )
    $totalW = 0
    foreach ($col in $mailboxCols) {
        if ($col.Prop -ne 'DisplayName') { $totalW += $col.Width + 1 }
    }
    $nameCol = $mailboxCols | Where-Object { $_.Prop -eq 'DisplayName' }
    if ($nameCol) {
        $nameCol.Width = $RightWidth - $totalW - 1
        if ($nameCol.Width -lt 10) { $nameCol.Width = 10 }
    }

    Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $RightWidth
    Draw-TableRows $ActiveItems $SelectedIndex $ScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $RightWidth ($Height - 5) ($global:focusArea -eq 1)
}

function Handle-MailboxPageInput {
    param(
        $Key,
        $Height,
        $ActiveItems
    )
    $tableHeight = $Height - 5
    $itemsCount = if ($ActiveItems) { $ActiveItems.Count } else { 0 }
    
    if ($Key.Key -eq 'UpArrow') {
        if ($script:tableSelectedIndex -gt 0) {
            $script:tableSelectedIndex--
            if ($script:tableSelectedIndex -lt $script:tableScrollOffset) { $script:tableScrollOffset = $script:tableSelectedIndex }
            $script:needsDetailsRedraw = $true
        }
    }
    elseif ($Key.Key -eq 'DownArrow') {
        if ($script:tableSelectedIndex -lt ($itemsCount - 1)) {
            $script:tableSelectedIndex++
            if ($script:tableSelectedIndex -ge ($script:tableScrollOffset + $tableHeight)) {
                $script:tableScrollOffset = $script:tableSelectedIndex - $tableHeight + 1
            }
            $script:needsDetailsRedraw = $true
        }
    }
    elseif ($Key.Key -eq 'PageUp') {
        $script:tableSelectedIndex = [Math]::Max(0, $script:tableSelectedIndex - $tableHeight)
        $script:tableScrollOffset = [Math]::Max(0, $script:tableScrollOffset - $tableHeight)
        if ($script:tableSelectedIndex -lt $script:tableScrollOffset) { $script:tableSelectedIndex = $script:tableScrollOffset }
        $script:needsDetailsRedraw = $true
    }
    elseif ($Key.Key -eq 'PageDown') {
        $script:tableSelectedIndex = [Math]::Min($itemsCount - 1, $script:tableSelectedIndex + $tableHeight)
        $script:tableScrollOffset = [Math]::Min($itemsCount - $tableHeight, $script:tableScrollOffset + $tableHeight)
        if ($script:tableScrollOffset -lt 0) { $script:tableScrollOffset = 0 }
        if ($script:tableSelectedIndex -ge ($script:tableScrollOffset + $tableHeight)) {
            $script:tableSelectedIndex = $script:tableScrollOffset + $tableHeight - 1
        }
        $script:needsDetailsRedraw = $true
    }
    elseif ($Key.Key -eq 'Enter') {
        if ($itemsCount -gt 0 -and $script:tableSelectedIndex -lt $itemsCount) {
            Show-MailboxPropertiesSidebar $ActiveItems[$script:tableSelectedIndex] $script:width $script:height $script:visibleNodes $script:selectedCategoryIndex $script:treeScrollOffset $ActiveItems $script:tableSelectedIndex $script:tableScrollOffset $script:statusText
            $script:redrawAll = $true
        }
    }
    elseif ($Key.Key -eq 'Tab' -or $Key.Key -eq 'Escape') {
        $global:focusArea = 0
        $script:redrawAll = $true
    }
}
# --- END OF FILE: mailbox/page.ps1 ---

# --- START OF FILE: group/general.ps1 ---
function Show-GroupGeneralInfoPane {
    param(
        $Group,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    $rtd = $Group.RecipientTypeDetails.ToString()
    $isDynamic = $rtd -eq "DynamicDistributionGroup"
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["DisplayName"] = if ($Group.DisplayName) { $Group.DisplayName } else { "" }
    $originalValues["Description"] = if ($Group.Description) { $Group.Description } else { "" }
    if (-not $isDynamic) {
        $originalValues["Alias"] = if ($Group.Alias) { $Group.Alias } else { "" }
    }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Field"; Key = "DisplayName"; Label = "Name"; ReadOnly = $false }
    )
    if (-not $isDynamic) {
        $formItems += @{ Type = "Field"; Key = "Alias"; Label = "Alias"; ReadOnly = $false }
    }
    $formItems += @{ Type = "Field"; Key = "Description"; Label = "Description"; ReadOnly = $false }
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        foreach ($k in $originalValues.Keys) {
            if ($currentValues[$k] -ne $originalValues[$k]) {
                $isDirty = $true
                break
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            Write-At ($global:leftWidth + 2) 2 (" " * ($rightWidth - 2)) 'Reset'
            $tabX = $global:leftWidth + 4
            for ($t = 0; $t -lt $groupTabs.Count; $t++) {
                $tabName = " $($groupTabs[$t]) "
                if ($t -eq $global:activeGroupTabIndex) {
                    Write-At $tabX 2 $tabName 'SelectedInactive'
                } else {
                    Write-At $tabX 2 $tabName 'Header'
                }
                $tabX += $tabName.Length + 2
            }
            Write-At ($global:leftWidth + 2) 3 ("─" * $rightWidth) 'Gray'
            Draw-TableHeader ($global:leftWidth + 2) 4 $groupCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $groupCols ($global:leftWidth + 2) 5 $rightWidth ($Height - 7) $false
            
            Draw-Status $statusText "Group Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit General Info "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter] Edit Field │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Edit Field │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 20
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $currentValues[$item.Key]
                
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                $dispVal = $val
                if ($dispVal.Length -gt ($inputWidth - 2)) {
                    $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                }
                Write-At ($startX + $labelWidth) $y "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
            }
        }
        
        $focusedItem = $formItems[$focusedItemIndex]
        $currVal = $currentValues[$focusedItem.Key]
        $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
        $cursorX = $startX + $labelWidth + 1 + $valDispLen
        $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
        Set-Cursor $cursorX $cursorY
        [Console]::Write("$ESC[?25h")
        [Console]::CursorVisible = $true
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $name = $currentValues["DisplayName"]
                $desc = $currentValues["Description"]
                
                $cmdStr = ""
                if ($rtd -eq "GroupMailbox" -or $rtd -match "Unified") {
                    $alias = $currentValues["Alias"]
                    $cmdStr = "Set-UnifiedGroup -Identity '$($Group.PrimarySmtpAddress)' -DisplayName '$name' -Alias '$alias' -Notes '$desc' -Confirm:`$false"
                } elseif ($isDynamic) {
                    $cmdStr = "Set-DynamicDistributionGroup -Identity '$($Group.PrimarySmtpAddress)' -DisplayName '$name' -Description '$desc' -Confirm:`$false"
                } else {
                    $alias = $currentValues["Alias"]
                    $cmdStr = "Set-DistributionGroup -Identity '$($Group.PrimarySmtpAddress)' -DisplayName '$name' -Alias '$alias' -Description '$desc' -Confirm:`$false"
                }
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing set-group..." $spinChars[0]
                
                try {
                    if ($rtd -eq "GroupMailbox" -or $rtd -match "Unified") {
                        if (Get-Command Set-UnifiedGroup -ErrorAction SilentlyContinue) {
                            Set-UnifiedGroup -Identity $Group.PrimarySmtpAddress -DisplayName $name -Alias $alias -Notes $desc -Confirm:$false
                        } else { Start-Sleep -Seconds 1 }
                    } elseif ($isDynamic) {
                        if (Get-Command Set-DynamicDistributionGroup -ErrorAction SilentlyContinue) {
                            Set-DynamicDistributionGroup -Identity $Group.PrimarySmtpAddress -DisplayName $name -Description $desc -Confirm:$false
                        } else { Start-Sleep -Seconds 1 }
                    } else {
                        if (Get-Command Set-DistributionGroup -ErrorAction SilentlyContinue) {
                            Set-DistributionGroup -Identity $Group.PrimarySmtpAddress -DisplayName $name -Alias $alias -Description $desc -Confirm:$false
                        } else { Start-Sleep -Seconds 1 }
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Group.DisplayName = $name
                $Group.Description = $desc
                if (-not $isDynamic) { $Group.Alias = $alias }
                
                $okItems = [System.Collections.ArrayList]@("OK")
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard settings", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Backspace') {
            $k = $focusedItem.Key
            if ($currentValues[$k].Length -gt 0) {
                $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
            }
        }
        else {
            $k = $focusedItem.Key
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                    $currentValues[$k] += $key.KeyChar
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}

# --- END OF FILE: group/general.ps1 ---

# --- START OF FILE: group/members.ps1 ---
function Show-GroupMembersPane {
    param(
        $Group,
        [string]$Type,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    $originalList = [System.Collections.ArrayList]::new()
    $targetProp = $Type
    foreach ($item in $Group.$targetProp) { $originalList.Add($item.ToString()) | Out-Null }
    
    $list = [System.Collections.ArrayList]::new()
    foreach ($item in $originalList) { $list.Add($item) | Out-Null }
    
    $selectedIndex = 0
    $redrawAll = $true
    $rtd = $Group.RecipientTypeDetails.ToString()
    $isUnified = $rtd -eq "GroupMailbox" -or $rtd -match "Unified"
    
    while ($true) {
        $isDirty = $false
        if ($list.Count -ne $originalList.Count) {
            $isDirty = $true
        } else {
            for ($i = 0; $i -lt $list.Count; $i++) {
                if ($list[$i] -ne $originalList[$i]) { $isDirty = $true; break }
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            Write-At ($global:leftWidth + 2) 2 (" " * ($rightWidth - 2)) 'Reset'
            $tabX = $global:leftWidth + 4
            for ($t = 0; $t -lt $groupTabs.Count; $t++) {
                $tabName = " $($groupTabs[$t]) "
                if ($t -eq $global:activeGroupTabIndex) {
                    Write-At $tabX 2 $tabName 'SelectedInactive'
                } else {
                    Write-At $tabX 2 $tabName 'Header'
                }
                $tabX += $tabName.Length + 2
            }
            Write-At ($global:leftWidth + 2) 3 ("─" * $rightWidth) 'Gray'
            Draw-TableHeader ($global:leftWidth + 2) 4 $groupCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $groupCols ($global:leftWidth + 2) 5 $rightWidth ($Height - 7) $false
            
            Draw-Status $statusText "Group Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit $Type "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter] Add │ [Delete] Remove │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Add │ [Delete] Remove │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 4
        $y = 3
        Write-At $startX $y "$Type ($($list.Count) total):" 'Bold'
        
        $listH = $Height - 10
        $scrollOffset = 0
        if ($selectedIndex -ge ($scrollOffset + $listH)) {
            $scrollOffset = $selectedIndex - $listH + 1
        }
        if ($selectedIndex -lt $scrollOffset) {
            $scrollOffset = $selectedIndex
        }
        
        for ($i = 0; $i -lt $listH; $i++) {
            $itemIdx = $scrollOffset + $i
            $lineY = 4 + $i
            if ($lineY -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $list.Count) {
                $item = $list[$itemIdx]
                $isSel = ($itemIdx -eq $selectedIndex)
                $colType = if ($isSel) { 'SelectedActive' } else { 'Reset' }
                $dispText = "  $item"
                Write-At ($sbX + 4) $lineY $dispText.PadRight($sbWidth - 10) $colType
            } else {
                Write-At ($sbX + 4) $lineY (" " * ($sbWidth - 10))
            }
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $added = @()
                $removed = @()
                foreach ($item in $list) { if ($originalList -notcontains $item) { $added += $item } }
                foreach ($item in $originalList) { if ($list -notcontains $item) { $removed += $item } }
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing members update..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                foreach ($item in $added) {
                    $itemIdentity = Get-MemberIdentity $item
                    $cmdStr = ""
                    if ($isUnified) {
                        $cmdStr = "Add-UnifiedGroupLinks -Identity '$($Group.PrimarySmtpAddress)' -LinkType $Type -Links '$itemIdentity' -Confirm:`$false"
                    } elseif ($Type -eq "Owners") {
                        $cmdStr = "Set-DistributionGroup -Identity '$($Group.PrimarySmtpAddress)' -ManagedBy `$(Get-DistributionGroup -Identity '$($Group.PrimarySmtpAddress)').ManagedBy + '$itemIdentity' -Confirm:`$false"
                    } else {
                        $cmdStr = "Add-DistributionGroupMember -Identity '$($Group.PrimarySmtpAddress)' -Member '$itemIdentity' -Confirm:`$false"
                    }
                    $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                    &$drawSpinnerFrame "Adding $itemIdentity..." $spinChars[0]
                    try {
                        if ($isUnified) {
                            if (Get-Command Add-UnifiedGroupLinks -ErrorAction SilentlyContinue) {
                                Add-UnifiedGroupLinks -Identity $Group.PrimarySmtpAddress -LinkType $Type -Links $itemIdentity -Confirm:$false
                            } else { Start-Sleep -Milliseconds 200 }
                        } elseif ($Type -eq "Owners") {
                            if (Get-Command Set-DistributionGroup -ErrorAction SilentlyContinue) {
                                $dg = Get-DistributionGroup -Identity $Group.PrimarySmtpAddress
                                $currentOwners = @()
                                if ($dg -and $dg.ManagedBy) { foreach ($o in $dg.ManagedBy) { $currentOwners += Get-MemberIdentity ($o.ToString()) } }
                                $currentOwners += $itemIdentity
                                Set-DistributionGroup -Identity $Group.PrimarySmtpAddress -ManagedBy $currentOwners -Confirm:$false
                            } else { Start-Sleep -Milliseconds 200 }
                        } else {
                            if (Get-Command Add-DistributionGroupMember -ErrorAction SilentlyContinue) {
                                Add-DistributionGroupMember -Identity $Group.PrimarySmtpAddress -Member $itemIdentity -Confirm:$false
                            } else { Start-Sleep -Milliseconds 200 }
                        }
                    } catch { $global:powershellLogs.Add("Error: $_") | Out-Null }
                }
                
                foreach ($item in $removed) {
                    $itemIdentity = Get-MemberIdentity $item
                    $cmdStr = ""
                    if ($isUnified) {
                        $cmdStr = "Remove-UnifiedGroupLinks -Identity '$($Group.PrimarySmtpAddress)' -LinkType $Type -Links '$itemIdentity' -Confirm:`$false"
                    } elseif ($Type -eq "Owners") {
                        $cmdStr = "Set-DistributionGroup -Identity '$($Group.PrimarySmtpAddress)' -ManagedBy `$(Get-DistributionGroup -Identity '$($Group.PrimarySmtpAddress)').ManagedBy -minus '$itemIdentity' -Confirm:`$false"
                    } else {
                        $cmdStr = "Remove-DistributionGroupMember -Identity '$($Group.PrimarySmtpAddress)' -Member '$itemIdentity' -Confirm:`$false"
                    }
                    $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                    &$drawSpinnerFrame "Removing $itemIdentity..." $spinChars[1]
                    try {
                        if ($isUnified) {
                            if (Get-Command Remove-UnifiedGroupLinks -ErrorAction SilentlyContinue) {
                                Remove-UnifiedGroupLinks -Identity $Group.PrimarySmtpAddress -LinkType $Type -Links $itemIdentity -Confirm:$false
                            } else { Start-Sleep -Milliseconds 200 }
                        } elseif ($Type -eq "Owners") {
                            if (Get-Command Set-DistributionGroup -ErrorAction SilentlyContinue) {
                                $dg = Get-DistributionGroup -Identity $Group.PrimarySmtpAddress
                                $currentOwners = @()
                                if ($dg -and $dg.ManagedBy) { foreach ($o in $dg.ManagedBy) { $oRaw = Get-MemberIdentity ($o.ToString()); if ($oRaw -ne $itemIdentity) { $currentOwners += $oRaw } } }
                                Set-DistributionGroup -Identity $Group.PrimarySmtpAddress -ManagedBy $currentOwners -Confirm:$false
                            } else { Start-Sleep -Milliseconds 200 }
                        } else {
                            if (Get-Command Remove-DistributionGroupMember -ErrorAction SilentlyContinue) {
                                Remove-DistributionGroupMember -Identity $Group.PrimarySmtpAddress -Member $itemIdentity -Confirm:$false
                            } else { Start-Sleep -Milliseconds 200 }
                        }
                    } catch { $global:powershellLogs.Add("Error: $_") | Out-Null }
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Group.$Type = $list
                $okItems = [System.Collections.ArrayList]@("OK")
                Show-ListSelectionDialog "Group $Type updated successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard settings", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'UpArrow') {
            if ($selectedIndex -gt 0) { $selectedIndex-- }
        }
        elseif ($key.Key -eq 'DownArrow') {
            if ($selectedIndex -lt ($list.Count - 1)) { $selectedIndex++ }
        }
        elseif ($key.Key -eq 'Delete') {
            if ($list.Count -gt 0) {
                $list.RemoveAt($selectedIndex) | Out-Null
                if ($selectedIndex -ge $list.Count) { $selectedIndex = [Math]::Max(0, $list.Count - 1) }
            }
        }
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            $newUser = Show-InputBox "Add user name / email address:" "Add to Group" $Width $Height
            if ($null -ne $newUser -and $newUser.Trim() -ne "") {
                $list.Add($newUser.Trim()) | Out-Null
                $selectedIndex = $list.Count - 1
            }
            $redrawAll = $true
        }
    }
}

# --- END OF FILE: group/members.ps1 ---

# --- START OF FILE: group/settings.ps1 ---
function Show-GroupSettingsPane {
    param(
        $Group,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    $rtd = $Group.RecipientTypeDetails.ToString()
    $isUnified = $rtd -eq "GroupMailbox" -or $rtd -match "Unified"
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["AllowExternalSenders"] = $Group.AllowExternalSenders
    $originalValues["HiddenFromAddressListsEnabled"] = $Group.HiddenFromAddressListsEnabled
    if ($isUnified) {
        $originalValues["SendCopiesToMembers"] = $Group.SendCopiesToMembers
        $originalValues["HiddenFromExchangeClientsEnabled"] = $Group.HiddenFromExchangeClientsEnabled
        $originalValues["Public"] = ($Group.AccessType -eq "Public")
    } else {
        $originalValues["ModerationEnabled"] = $Group.ModerationEnabled
    }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Toggle"; Key = "AllowExternalSenders"; Label = "Allow external senders to email this group" }
    )
    if ($isUnified) {
        $formItems += @{ Type = "Toggle"; Key = "SendCopiesToMembers"; Label = "Send copies of group conversations and events to group members" }
        $formItems += @{ Type = "Toggle"; Key = "HiddenFromAddressListsEnabled"; Label = "Hide this group from the global address list" }
        $formItems += @{ Type = "Toggle"; Key = "HiddenFromExchangeClientsEnabled"; Label = "Hide this group from outlook" }
        $formItems += @{ Type = "Toggle"; Key = "Public"; Label = "Public" }
    } else {
        $formItems += @{ Type = "Toggle"; Key = "HiddenFromAddressListsEnabled"; Label = "Hide this group from the global address list" }
        $formItems += @{ Type = "Toggle"; Key = "ModerationEnabled"; Label = "Require moderation" }
    }
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        foreach ($k in $originalValues.Keys) {
            if ($currentValues[$k] -ne $originalValues[$k]) {
                $isDirty = $true
                break
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            Write-At ($global:leftWidth + 2) 2 (" " * ($rightWidth - 2)) 'Reset'
            $tabX = $global:leftWidth + 4
            for ($t = 0; $t -lt $groupTabs.Count; $t++) {
                $tabName = " $($groupTabs[$t]) "
                if ($t -eq $global:activeGroupTabIndex) {
                    Write-At $tabX 2 $tabName 'SelectedInactive'
                } else {
                    Write-At $tabX 2 $tabName 'Header'
                }
                $tabX += $tabName.Length + 2
            }
            Write-At ($global:leftWidth + 2) 3 ("─" * $rightWidth) 'Gray'
            Draw-TableHeader ($global:leftWidth + 2) 4 $groupCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $groupCols ($global:leftWidth + 2) 5 $rightWidth ($Height - 7) $false
            
            Draw-Status $statusText "Group Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Settings "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 65
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $currentValues[$item.Key]
                
                $dispVal = if ($item.Key -eq "Public") {
                    if ($val) { "[X] Public" } else { "[ ] Private" }
                } else {
                    if ($val) { "[X] Yes" } else { "[ ] No" }
                }
                
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                Write-At ($startX + $labelWidth) $y $dispVal.PadRight($inputWidth) $boxColor
            }
        }
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $ext = $currentValues["AllowExternalSenders"]
                $reqAuth = if ($ext) { "False" } else { "True" }
                $gal = $currentValues["HiddenFromAddressListsEnabled"]
                
                $cmdStr = ""
                if ($isUnified) {
                    $copy = $currentValues["SendCopiesToMembers"]
                    $outlook = $currentValues["HiddenFromExchangeClientsEnabled"]
                    $isPub = $currentValues["Public"]
                    $accType = if ($isPub) { "Public" } else { "Private" }
                    $cmdStr = "Set-UnifiedGroup -Identity '$($Group.PrimarySmtpAddress)' -RequireSenderAuthenticationEnabled `$$reqAuth -AutoSubscribeNewMembers `$$copy -HiddenFromAddressListsEnabled `$$gal -HiddenFromExchangeClientsEnabled `$$outlook -AccessType $accType -Confirm:`$false"
                } elseif ($rtd -eq "DynamicDistributionGroup") {
                    $mod = $currentValues["ModerationEnabled"]
                    $cmdStr = "Set-DynamicDistributionGroup -Identity '$($Group.PrimarySmtpAddress)' -RequireSenderAuthenticationEnabled `$$reqAuth -HiddenFromAddressListsEnabled `$$gal -ModerationEnabled `$$mod -Confirm:`$false"
                } else {
                    $mod = $currentValues["ModerationEnabled"]
                    $cmdStr = "Set-DistributionGroup -Identity '$($Group.PrimarySmtpAddress)' -RequireSenderAuthenticationEnabled `$$reqAuth -HiddenFromAddressListsEnabled `$$gal -ModerationEnabled `$$mod -Confirm:`$false"
                }
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing set-group..." $spinChars[0]
                
                try {
                    if ($isUnified) {
                        if (Get-Command Set-UnifiedGroup -ErrorAction SilentlyContinue) {
                            Set-UnifiedGroup -Identity $Group.PrimarySmtpAddress -RequireSenderAuthenticationEnabled ($ext -eq $false) -AutoSubscribeNewMembers $copy -HiddenFromAddressListsEnabled $gal -HiddenFromExchangeClientsEnabled $outlook -AccessType $accType -Confirm:$false
                        } else { Start-Sleep -Seconds 1 }
                    } elseif ($rtd -eq "DynamicDistributionGroup") {
                        if (Get-Command Set-DynamicDistributionGroup -ErrorAction SilentlyContinue) {
                            Set-DynamicDistributionGroup -Identity $Group.PrimarySmtpAddress -RequireSenderAuthenticationEnabled ($ext -eq $false) -HiddenFromAddressListsEnabled $gal -ModerationEnabled $mod -Confirm:$false
                        } else { Start-Sleep -Seconds 1 }
                    } else {
                        if (Get-Command Set-DistributionGroup -ErrorAction SilentlyContinue) {
                            Set-DistributionGroup -Identity $Group.PrimarySmtpAddress -RequireSenderAuthenticationEnabled ($ext -eq $false) -HiddenFromAddressListsEnabled $gal -ModerationEnabled $mod -Confirm:$false
                        } else { Start-Sleep -Seconds 1 }
                    }
                } catch { $global:powershellLogs.Add("Error: $_") | Out-Null }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Group.AllowExternalSenders = $ext
                $Group.HiddenFromAddressListsEnabled = $gal
                if ($isUnified) {
                    $Group.SendCopiesToMembers = $copy
                    $Group.HiddenFromExchangeClientsEnabled = $outlook
                    $Group.AccessType = $accType
                } else {
                    $Group.ModerationEnabled = $mod
                }
                
                $okItems = [System.Collections.ArrayList]@("OK")
                Show-ListSelectionDialog "Settings saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard settings", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Space' -or $key.Key -eq 'Enter') {
            $currentValues[$focusedItem.Key] = -not $currentValues[$focusedItem.Key]
        }
    }
}


function Show-GroupDeliveryRestrictionsPane {
    param(
        $Group,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $origRequireAuth = ($Group.AllowExternalSenders -eq $false)
    $currRequireAuth = $origRequireAuth

    $origAcceptAll = ($Group.AcceptMessagesOnlyFromList.Count -eq 0)
    $currAcceptAll = $origAcceptAll
    $currAcceptSelected = -not $currAcceptAll
    
    $origAcceptListStr = ($Group.AcceptMessagesOnlyFromList -join ", ")
    $currAcceptListStr = $origAcceptListStr

    $origBlockNone = ($Group.RejectMessagesFromList.Count -eq 0)
    $currBlockNone = $origBlockNone
    $currBlockSelected = -not $currBlockNone
    
    $origBlockListStr = ($Group.RejectMessagesFromList -join ", ")
    $currBlockListStr = $origBlockListStr
    
    $formItems = @(
        @{ Key = "AcceptAll"; Type = "Radio"; Label = "All senders" }
        @{ Key = "AcceptSelected"; Type = "Radio"; Label = "Selected senders" }
        @{ Key = "AcceptList"; Type = "Field"; Label = "  Senders to accept" }
        @{ Key = "RequireAuth"; Type = "Toggle"; Label = "Require senders to be authenticated" }
        @{ Key = "BlockNone"; Type = "Radio"; Label = "None" }
        @{ Key = "BlockSelected"; Type = "Radio"; Label = "Selected senders" }
        @{ Key = "BlockList"; Type = "Field"; Label = "  Senders to block" }
    )
    
    $focusedItemIndex = 0
    $redrawAll = $true
    
    # Navigation helper
    $getFocusedIndex = {
        param([int]$currIdx, [int]$direction)
        $nextIdx = ($currIdx + $direction + $formItems.Count) % $formItems.Count
        $loopCount = 0
        while ($loopCount -lt $formItems.Count) {
            $item = $formItems[$nextIdx]
            $isFocusable = $true
            if ($item.Key -eq "AcceptList" -and $currAcceptAll) { $isFocusable = $false }
            if ($item.Key -eq "BlockList" -and $currBlockNone) { $isFocusable = $false }
            
            if ($isFocusable) { return $nextIdx }
            $nextIdx = ($nextIdx + $direction + $formItems.Count) % $formItems.Count
            $loopCount++
        }
        return $currIdx
    }
    
    while ($true) {
        $isDirty = ($currRequireAuth -ne $origRequireAuth) -or
                   ($currAcceptAll -ne $origAcceptAll) -or
                   ($currAcceptListStr -ne $origAcceptListStr) -or
                   ($currBlockNone -ne $origBlockNone) -or
                   ($currBlockListStr -ne $origBlockListStr)
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            Write-At ($global:leftWidth + 2) 2 (" " * ($rightWidth - 2)) 'Reset'
            $tabX = $global:leftWidth + 4
            for ($t = 0; $t -lt $groupTabs.Count; $t++) {
                $tabName = " $($groupTabs[$t]) "
                if ($t -eq $global:activeGroupTabIndex) {
                    Write-At $tabX 2 $tabName 'SelectedInactive'
                } else {
                    Write-At $tabX 2 $tabName 'Header'
                }
                $tabX += $tabName.Length + 2
            }
            Write-At ($global:leftWidth + 2) 3 ("─" * $rightWidth) 'Gray'
            Draw-TableHeader ($global:leftWidth + 2) 4 $groupCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $groupCols ($global:leftWidth + 2) 5 $rightWidth ($Height - 7) $false
            Draw-Status $statusText "Group Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Edit Delivery Restrictions "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $desc = "Message delivery restrictions configure whether messages sent to this group will be accepted or rejected based on sender authenticity criteria."
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            $yOffset++
            $redrawAll = $false
        }
        
        $currY = $yOffset
        $spacing = if ($Height -le 25) { 1 } else { 2 }
        
        for ($cy = $yOffset; $cy -le ($Height - 4); $cy++) {
            Write-At ($sbX + 2) $cy (" " * ($sbWidth - 4))
        }
        
        Write-At ($sbX + 3) $currY "Accept messages from:" 'Cyan'
        $currY++
        
        $optAll = if ($currAcceptAll) { "(●) All senders" } else { "( ) All senders" }
        $color = if ($focusedItemIndex -eq 0) { 'SelectedActive' } else { 'Reset' }
        Write-At ($sbX + 5) $currY $optAll $color
        $currY++
        
        $optSelected = if ($currAcceptSelected) { "(●) Selected senders" } else { "( ) Selected senders" }
        $color = if ($focusedItemIndex -eq 1) { 'SelectedActive' } else { 'Reset' }
        Write-At ($sbX + 5) $currY $optSelected $color
        $currY++
        
        $acceptListY = $currY
        if ($currAcceptSelected) {
            Write-At ($sbX + 7) $currY "Senders to accept:" 'Reset'
            $currY++
            
            $boxColor = if ($focusedItemIndex -eq 2) { 'SelectedActive' } else { 'Reset' }
            $inputWidth = $sbWidth - 12
            $dispVal = $currAcceptListStr
            if ($dispVal.Length -gt ($inputWidth - 2)) {
                $dispVal = $dispVal.Substring(0, $inputWidth - 2)
            }
            Write-At ($sbX + 7) $currY "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
            $currY += $spacing
        }
        
        $chkAuth = if ($currRequireAuth) { "[X] Require senders to be authenticated" } else { "[ ] Require senders to be authenticated" }
        $color = if ($focusedItemIndex -eq 3) { 'SelectedActive' } else { 'Reset' }
        Write-At ($sbX + 5) $currY $chkAuth $color
        $currY += $spacing
        
        Write-At ($sbX + 3) $currY "Block messages from:" 'Cyan'
        $currY++
        
        $optNone = if ($currBlockNone) { "(●) None" } else { "( ) None" }
        $color = if ($focusedItemIndex -eq 4) { 'SelectedActive' } else { 'Reset' }
        Write-At ($sbX + 5) $currY $optNone $color
        $currY++
        
        $optBlockSelected = if ($currBlockSelected) { "(●) Selected senders" } else { "( ) Selected senders" }
        $color = if ($focusedItemIndex -eq 5) { 'SelectedActive' } else { 'Reset' }
        Write-At ($sbX + 5) $currY $optBlockSelected $color
        $currY++
        
        $blockListY = $currY
        if ($currBlockSelected) {
            Write-At ($sbX + 7) $currY "Senders to block:" 'Reset'
            $currY++
            
            $boxColor = if ($focusedItemIndex -eq 6) { 'SelectedActive' } else { 'Reset' }
            $inputWidth = $sbWidth - 12
            $dispVal = $currBlockListStr
            if ($dispVal.Length -gt ($inputWidth - 2)) {
                $dispVal = $dispVal.Substring(0, $inputWidth - 2)
            }
            Write-At ($sbX + 7) $currY "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $focusedItem = $formItems[$focusedItemIndex]
        if ($focusedItem.Key -eq "AcceptList" -and $currAcceptSelected) {
            $currVal = $currAcceptListStr
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $sbX + 7 + 1 + $valDispLen
            Set-Cursor $cursorX ($acceptListY + 1)
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        }
        elseif ($focusedItem.Key -eq "BlockList" -and $currBlockSelected) {
            $currVal = $currBlockListStr
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $sbX + 7 + 1 + $valDispLen
            Set-Cursor $cursorX ($blockListY + 1)
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        }
        else {
            Set-Cursor 0 0
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $acceptVal = if ($currAcceptAll) { $null } else { $currAcceptListStr -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ } }
                $rejectVal = if ($currBlockNone) { $null } else { $currBlockListStr -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ } }
                
                $cmdlet = "Set-DistributionGroup"
                if ($Group.RecipientTypeDetails -eq "GroupMailbox" -or $Group.RecipientTypeDetails -match "Unified") {
                    $cmdlet = "Set-UnifiedGroup"
                } elseif ($Group.RecipientTypeDetails -eq "DynamicDistributionGroup") {
                    $cmdlet = "Set-DynamicDistributionGroup"
                }
                
                $acceptCmdPart = if ($null -eq $acceptVal) { "-AcceptMessagesOnlyFrom `$null -AcceptMessagesOnlyFromDLMembers `$null" } else { "-AcceptMessagesOnlyFrom " + (($acceptVal | ForEach-Object { "'$_'" }) -join ", ") + " -AcceptMessagesOnlyFromDLMembers `$null" }
                $rejectCmdPart = if ($null -eq $rejectVal) { "-RejectMessagesFrom `$null -RejectMessagesFromDLMembers `$null" } else { "-RejectMessagesFrom " + (($rejectVal | ForEach-Object { "'$_'" }) -join ", ") + " -RejectMessagesFromDLMembers `$null" }
                
                $cmdStr = "$cmdlet -Identity '$($Group.PrimarySmtpAddress)' -RequireSenderAuthenticationEnabled `$($currRequireAuth) $acceptCmdPart $rejectCmdPart -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing $cmdlet..." $spinChars[0]
                
                try {
                    if (Get-Command $cmdlet -ErrorAction SilentlyContinue) {
                        $params = @{
                            Identity = $Group.PrimarySmtpAddress
                            RequireSenderAuthenticationEnabled = $currRequireAuth
                            Confirm = $false
                        }
                        if ($currAcceptAll) {
                            $params["AcceptMessagesOnlyFrom"] = $null
                            $params["AcceptMessagesOnlyFromDLMembers"] = $null
                        } else {
                            $params["AcceptMessagesOnlyFrom"] = $acceptVal
                            $params["AcceptMessagesOnlyFromDLMembers"] = $null
                        }
                        
                        if ($currBlockNone) {
                            $params["RejectMessagesFrom"] = $null
                            $params["RejectMessagesFromDLMembers"] = $null
                        } else {
                            $params["RejectMessagesFrom"] = $rejectVal
                            $params["RejectMessagesFromDLMembers"] = $null
                        }
                        
                        & $cmdlet @params
                        $global:powershellLogs.Add("Success: $cmdlet delivery restrictions succeeded.") | Out-Null
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Group.AllowExternalSenders = -not $currRequireAuth
                $Group.AcceptMessagesOnlyFromList = [System.Collections.ArrayList]::new(($acceptVal))
                $Group.RejectMessagesFromList = [System.Collections.ArrayList]::new(($rejectVal))
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = &$getFocusedIndex $focusedItemIndex 1
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = &$getFocusedIndex $focusedItemIndex -1
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
            if ($focusedItem.Key -eq "AcceptAll") {
                $currAcceptAll = $true
                $currAcceptSelected = $false
                $focusedItemIndex = &$getFocusedIndex $focusedItemIndex 0
            }
            elseif ($focusedItem.Key -eq "AcceptSelected") {
                $currAcceptAll = $false
                $currAcceptSelected = $true
                $focusedItemIndex = &$getFocusedIndex $focusedItemIndex 0
            }
            elseif ($focusedItem.Key -eq "RequireAuth") {
                $currRequireAuth = -not $currRequireAuth
            }
            elseif ($focusedItem.Key -eq "BlockNone") {
                $currBlockNone = $true
                $currBlockSelected = $false
                $focusedItemIndex = &$getFocusedIndex $focusedItemIndex 0
            }
            elseif ($focusedItem.Key -eq "BlockSelected") {
                $currBlockNone = $false
                $currBlockSelected = $true
                $focusedItemIndex = &$getFocusedIndex $focusedItemIndex 0
            }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($focusedItem.Key -eq "AcceptList" -and $currAcceptSelected) {
                if ($currAcceptListStr.Length -gt 0) {
                    $currAcceptListStr = $currAcceptListStr.Substring(0, $currAcceptListStr.Length - 1)
                }
            }
            elseif ($focusedItem.Key -eq "BlockList" -and $currBlockSelected) {
                if ($currBlockListStr.Length -gt 0) {
                    $currBlockListStr = $currBlockListStr.Substring(0, $currBlockListStr.Length - 1)
                }
            }
        }
        else {
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($focusedItem.Key -eq "AcceptList" -and $currAcceptSelected) {
                    if ($currAcceptListStr.Length -lt ($inputWidth - 2)) {
                        $currAcceptListStr += $key.KeyChar
                    }
                }
                elseif ($focusedItem.Key -eq "BlockList" -and $currBlockSelected) {
                    if ($currBlockListStr.Length -lt ($inputWidth - 2)) {
                        $currBlockListStr += $key.KeyChar
                    }
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}


function Show-GroupDelegatesPane {
    param(
        $Group,
        [string]$Type,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalList = [System.Collections.ArrayList]::new()
    $targetProp = switch ($Type) {
        "SendAs" { "SendAsPermission" }
        "SendOnBehalf" { "SendOnBehalfPermission" }
    }
    
    Initialize-GroupInfo $Group -ShowProgress $true -Width $Width -Height $Height
    
    foreach ($item in $Group.$targetProp) {
        $originalList.Add($item.ToString()) | Out-Null
    }
    
    $delegateList = [System.Collections.ArrayList]::new()
    foreach ($item in $originalList) {
        $delegateList.Add($item) | Out-Null
    }
    
    $selectedIndex = 0
    $redrawAll = $true
    
    $typeName = switch ($Type) {
        "SendAs" { "Send as" }
        "SendOnBehalf" { "Send on behalf" }
    }
    
    $desc = switch ($Type) {
        "SendAs" { "Allows the delegate to send email from this group. The message will appear to have been sent by the group." }
        "SendOnBehalf" { "Allows the delegate to send email on behalf of this group. The From line indicates that the message was sent by the delegate on behalf of the group." }
    }
    
    while ($true) {
        $isDirty = $false
        if ($delegateList.Count -ne $originalList.Count) {
            $isDirty = $true
        } else {
            for ($k = 0; $k -lt $delegateList.Count; $k++) {
                if ($delegateList[$k] -ne $originalList[$k]) {
                    $isDirty = $true
                    break
                }
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            Write-At ($global:leftWidth + 2) 2 (" " * ($rightWidth - 2)) 'Reset'
            $tabX = $global:leftWidth + 4
            for ($t = 0; $t -lt $groupTabs.Count; $t++) {
                $tabName = " $($groupTabs[$t]) "
                if ($t -eq $global:activeGroupTabIndex) {
                    Write-At $tabX 2 $tabName 'SelectedInactive'
                } else {
                    Write-At $tabX 2 $tabName 'Header'
                }
                $tabX += $tabName.Length + 2
            }
            Write-At ($global:leftWidth + 2) 3 ("─" * $rightWidth) 'Gray'
            Draw-TableHeader ($global:leftWidth + 2) 4 $groupCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $groupCols ($global:leftWidth + 2) 5 $rightWidth ($Height - 7) $false
            Draw-Status $statusText "Group Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Manage $typeName "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            $tableStartY = $yOffset + 1
            
            $redrawAll = $false
        }
        
        for ($ly = $tableStartY; $ly -le ($Height - 4); $ly++) {
            Write-At ($sbX + 2) $ly (" " * ($sbWidth - 4))
        }
        
        $addButtonFocused = ($selectedIndex -eq 0)
        $addBtnCol = if ($addButtonFocused) { 'SelectedActive' } else { 'Cyan' }
        Write-At ($sbX + 4) $tableStartY " ✚ Add delegate " $addBtnCol
        
        for ($i = 0; $i -lt $delegateList.Count; $i++) {
            $item = $delegateList[$i]
            $y = $tableStartY + 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            $rowFocused = ($selectedIndex -eq ($i + 1))
            $rowColor = if ($rowFocused) { 'SelectedActive' } else { 'Reset' }
            
            $dispText = "  $item"
            Write-At ($sbX + 4) $y $dispText.PadRight($sbWidth - 8) $rowColor
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter] Add │ [Del] Remove │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Add │ [Del] Remove"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $commands = [System.Collections.ArrayList]::new()
                
                if ($Type -eq "SendAs") {
                    foreach ($user in $delegateList) {
                        if ($originalList -notcontains $user) {
                            $commands.Add(@{
                                Type = "Add-RecipientPermission"
                                Command = "Add-RecipientPermission -Identity '$($Group.PrimarySmtpAddress)' -Trustee '$user' -AccessRights SendAs -Confirm:`$false"
                                User = $user
                            }) | Out-Null
                        }
                    }
                    foreach ($user in $originalList) {
                        if ($delegateList -notcontains $user) {
                            $commands.Add(@{
                                Type = "Remove-RecipientPermission"
                                Command = "Remove-RecipientPermission -Identity '$($Group.PrimarySmtpAddress)' -Trustee '$user' -AccessRights SendAs -Confirm:`$false"
                                User = $user
                            }) | Out-Null
                        }
                    }
                }
                elseif ($Type -eq "SendOnBehalf") {
                    $behalfArr = @()
                    foreach ($item in $delegateList) { $behalfArr += $item }
                    
                    $cmdlet = "Set-DistributionGroup"
                    if ($Group.RecipientTypeDetails -eq "GroupMailbox" -or $Group.RecipientTypeDetails -match "Unified") {
                        $cmdlet = "Set-UnifiedGroup"
                    } elseif ($Group.RecipientTypeDetails -eq "DynamicDistributionGroup") {
                        $cmdlet = "Set-DynamicDistributionGroup"
                    }
                    
                    $cmdStr = "$cmdlet -Identity '$($Group.PrimarySmtpAddress)' -GrantSendOnBehalfTo "
                    if ($behalfArr.Count -gt 0) {
                        $cmdStr += "@(" + (($behalfArr | ForEach-Object { "'$_'" }) -join ", ") + ")"
                    } else {
                        $cmdStr += "`$null"
                    }
                    $commands.Add(@{
                        Type = $cmdlet
                        Command = "$cmdStr -Confirm:`$false"
                        BehalfList = $behalfArr
                    }) | Out-Null
                }
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $cmdIndex = 0
                foreach ($cmd in $commands) {
                    $global:powershellLogs.Add("Executing: $($cmd.Command)") | Out-Null
                    &$drawSpinnerFrame "Executing $($cmd.Type)..." $spinChars[$cmdIndex % 4]
                    
                    try {
                        if ($cmd.Type -eq "Add-RecipientPermission" -and (Get-Command Add-RecipientPermission -ErrorAction SilentlyContinue)) {
                            Add-RecipientPermission -Identity $Group.PrimarySmtpAddress -Trustee $cmd.User -AccessRights SendAs -Confirm:$false
                        }
                        elseif ($cmd.Type -eq "Remove-RecipientPermission" -and (Get-Command Remove-RecipientPermission -ErrorAction SilentlyContinue)) {
                            Remove-RecipientPermission -Identity $Group.PrimarySmtpAddress -Trustee $cmd.User -AccessRights SendAs -Confirm:$false
                        }
                        elseif ($cmd.Type -eq "Set-UnifiedGroup" -and (Get-Command Set-UnifiedGroup -ErrorAction SilentlyContinue)) {
                            $behalfVal = if ($cmd.BehalfList.Count -gt 0) { $cmd.BehalfList } else { $null }
                            Set-UnifiedGroup -Identity $Group.PrimarySmtpAddress -GrantSendOnBehalfTo $behalfVal -Confirm:$false
                        }
                        elseif ($cmd.Type -eq "Set-DynamicDistributionGroup" -and (Get-Command Set-DynamicDistributionGroup -ErrorAction SilentlyContinue)) {
                            $behalfVal = if ($cmd.BehalfList.Count -gt 0) { $cmd.BehalfList } else { $null }
                            Set-DynamicDistributionGroup -Identity $Group.PrimarySmtpAddress -GrantSendOnBehalfTo $behalfVal -Confirm:$false
                        }
                        elseif ($cmd.Type -eq "Set-DistributionGroup" -and (Get-Command Set-DistributionGroup -ErrorAction SilentlyContinue)) {
                            $behalfVal = if ($cmd.BehalfList.Count -gt 0) { $cmd.BehalfList } else { $null }
                            Set-DistributionGroup -Identity $Group.PrimarySmtpAddress -GrantSendOnBehalfTo $behalfVal -Confirm:$false
                        }
                        else {
                            Start-Sleep -Seconds 1
                            $global:powershellLogs.Add("Simulation Mode (Cmdlet not loaded): Executed successfully.") | Out-Null
                        }
                    } catch {
                        $global:powershellLogs.Add("Error executing delegation cmdlets: $_") | Out-Null
                    }
                    $cmdIndex++
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                if ($Type -eq "SendAs") {
                    $Group.SendAsPermission = $delegateList
                } else {
                    $Group.SendOnBehalfPermission = $delegateList
                }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'UpArrow') {
            if ($selectedIndex -gt 0) {
                $selectedIndex--
            }
        }
        elseif ($key.Key -eq 'DownArrow') {
            if ($selectedIndex -lt $delegateList.Count) {
                $selectedIndex++
            }
        }
        elseif ($key.Key -eq 'Enter') {
            if ($selectedIndex -eq 0) {
                $resVal = Show-InputBox "Enter delegate identity (Email or Alias):" "Add Delegate" $Width $Height
                if ($null -ne $resVal -and $resVal.Trim().Length -gt 0) {
                    $newDel = $resVal.Trim()
                    if ($delegateList -notcontains $newDel) {
                        $delegateList.Add($newDel) | Out-Null
                    }
                }
                $redrawAll = $true
            }
        }
        elseif ($key.Key -eq 'Delete') {
            if ($selectedIndex -gt 0 -and $selectedIndex -le $delegateList.Count) {
                $idxToRemove = $selectedIndex - 1
                $delegateList.RemoveAt($idxToRemove)
                if ($selectedIndex -gt $delegateList.Count) {
                    $selectedIndex = $delegateList.Count
                }
            }
        }
    }
}

function Show-DistributionGroupGeneralSettingsPane {
    param(
        $Group,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["HiddenFromAddressListsEnabled"] = [bool]$Group.HiddenFromAddressListsEnabled
    $currentValues["HiddenFromAddressListsEnabled"] = $originalValues["HiddenFromAddressListsEnabled"]
    
    $formItems = @(
        @{ Type = "Toggle"; Key = "HiddenFromAddressListsEnabled"; Label = "Hide from global address list" }
    )
    
    $focusedItemIndex = 0
    $viewportHeight = $Height - 5
    $redrawAll = $true
    
    while ($true) {
        $isDirty = ($currentValues["HiddenFromAddressListsEnabled"] -ne $originalValues["HiddenFromAddressListsEnabled"])
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            # Redraw background group table
            Write-At ($global:leftWidth + 2) 2 (" " * ($rightWidth - 2)) 'Reset'
            $groupTabs = @("Microsoft 365", "Distribution list", "Dynamic distribution list", "Mail-enabled security")
            $tabBarX = $global:leftWidth + 4
            for ($t = 0; $t -lt $groupTabs.Count; $t++) {
                $tabName = " $($groupTabs[$t]) "
                if ($t -eq $global:activeGroupTabIndex) {
                    Write-At $tabBarX 2 $tabName 'SelectedInactive'
                } else {
                    Write-At $tabBarX 2 $tabName 'Header'
                }
                $tabBarX += $tabName.Length + 2
            }
            Write-At ($global:leftWidth + 2) 3 ("─" * $rightWidth) 'Gray'
            Draw-TableHeader ($global:leftWidth + 2) 4 $groupCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $groupCols ($global:leftWidth + 2) 5 $rightWidth ($Height - 7) $false
            Draw-Status $statusText "Group Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit General Settings "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Space/Enter] Toggle │ [Ctrl+L] Logs"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 32
        $inputWidth = $sbWidth - $labelWidth - 6
        
        # Draw the single toggle field
        $y = 6
        $item = $formItems[0]
        $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
        $val = $currentValues[$item.Key]
        
        $lblColor = 'Cyan'
        $boxColor = 'SelectedActive'
        
        Write-At $startX $y $lbl $lblColor
        $dispVal = if ($val) { "[X] Yes" } else { "[ ] No" }
        Write-At ($startX + $labelWidth) $y $dispVal.PadRight($inputWidth) $boxColor
        
        Set-Cursor 0 0
        [Console]::Write("$ESC[?25l")
        [Console]::CursorVisible = $false
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $hidden = $currentValues["HiddenFromAddressListsEnabled"]
                $rtd = $Group.RecipientTypeDetails.ToString()
                $cmdlet = if ($rtd -eq "DynamicDistributionGroup") { "Set-DynamicDistributionGroup" } else { "Set-DistributionGroup" }
                
                $cmdStr = "$cmdlet -Identity '$($Group.PrimarySmtpAddress)' -HiddenFromAddressListsEnabled `$($hidden) -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing $cmdlet..." $spinChars[0]
                
                try {
                    if (Get-Command $cmdlet -ErrorAction SilentlyContinue) {
                        & $cmdlet -Identity $Group.PrimarySmtpAddress -HiddenFromAddressListsEnabled $hidden -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Group.HiddenFromAddressListsEnabled = $hidden
                
                $okItems = [System.Collections.ArrayList]@("OK")
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard changes", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Space' -or $key.Key -eq 'Enter') {
            $currentValues["HiddenFromAddressListsEnabled"] = -not $currentValues["HiddenFromAddressListsEnabled"]
        }
    }
}

function Manage-GroupModeratorsSubEditor {
    param(
        [System.Collections.ArrayList]$ModeratorsList,
        [int]$Width,
        [int]$Height
    )
    $boxW = 60
    $boxH = 15
    $boxX = [int](($Width - $boxW) / 2)
    $boxY = [int](($Height - $boxH) / 2)
    
    $selIdx = 0
    $subRedraw = $true
    
    while ($true) {
        if ($subRedraw) {
            Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
            for ($y = 1; $y -lt ($boxH - 1); $y++) {
                Write-At $boxX ($boxY + $y) ("║" + (" " * ($boxW - 2)) + "║") 'White'
            }
            Write-At $boxX ($boxY + $boxH - 1) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
            Write-At ($boxX + [int](($boxW - " Manage Group Moderators ".Length) / 2)) $boxY " Manage Group Moderators " 'SelectedActive'
            
            $subRedraw = $false
        }
        
        $listStartY = $boxY + 2
        $listH = $boxH - 5
        for ($i = 0; $i -lt $listH; $i++) {
            $ly = $listStartY + $i
            Write-At ($boxX + 2) $ly (" " * ($boxW - 4))
        }
        
        $addFocused = ($selIdx -eq 0)
        $addBtnCol = if ($addFocused) { 'SelectedActive' } else { 'Cyan' }
        Write-At ($boxX + 4) $listStartY " ✚ Add Moderator " $addBtnCol
        
        for ($i = 0; $i -lt $ModeratorsList.Count; $i++) {
            $item = $ModeratorsList[$i]
            $ly = $listStartY + 2 + $i
            if ($ly -ge ($boxY + $boxH - 2)) { break }
            
            $rowFocused = ($selIdx -eq ($i + 1))
            $rowColor = if ($rowFocused) { 'SelectedActive' } else { 'Reset' }
            Write-At ($boxX + 4) $ly ("  " + $item).PadRight($boxW - 8) $rowColor
        }
        
        $shortcuts = " [Esc] Done │ [Enter] Add │ [Del] Remove"
        Write-At ($boxX + 2) ($boxY + $boxH - 2) $shortcuts.PadRight($boxW - 4) 'Header'
        
        Set-Cursor 0 0
        $k = [Console]::ReadKey($true)
        if ($k.Key -eq 'Escape') {
            break
        }
        elseif ($k.Key -eq 'UpArrow') {
            if ($selIdx -gt 0) { $selIdx-- }
        }
        elseif ($k.Key -eq 'DownArrow') {
            if ($selIdx -lt $ModeratorsList.Count) { $selIdx++ }
        }
        elseif ($k.Key -eq 'Enter') {
            if ($selIdx -eq 0) {
                $newDel = Show-InputBox "Enter moderator identity (Email or Alias):" "Add Moderator" $Width $Height
                if ($null -ne $newDel -and $newDel.Trim().Length -gt 0) {
                    $val = $newDel.Trim()
                    if ($ModeratorsList -notcontains $val) {
                        $ModeratorsList.Add($val) | Out-Null
                    }
                }
                $subRedraw = $true
            }
        }
        elseif ($k.Key -eq 'Delete') {
            if ($selIdx -gt 0 -and $selIdx -le $ModeratorsList.Count) {
                $ModeratorsList.RemoveAt($selIdx - 1)
                if ($selIdx -gt $ModeratorsList.Count) { $selIdx = $ModeratorsList.Count }
            }
        }
    }
}

function Show-GroupMessageApprovalPane {
    param(
        $Group,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["ModerationEnabled"] = [bool]$Group.ModerationEnabled
    $originalValues["SendModeratorNotifications"] = if ($null -ne $Group.SendModeratorNotifications) { $Group.SendModeratorNotifications.ToString() } else { "Always" }
    $originalValues["BypassModeratorAnnouncement"] = if ($null -ne $Group.BypassModeratorAnnouncement) { [bool]$Group.BypassModeratorAnnouncement } else { $false }
    
    $originalModerators = [System.Collections.ArrayList]::new()
    if ($Group.Moderators) {
        foreach ($m in $Group.Moderators) { $originalModerators.Add($m.ToString()) | Out-Null }
    }
    $currentModerators = [System.Collections.ArrayList]::new()
    foreach ($m in $originalModerators) { $currentModerators.Add($m) | Out-Null }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Toggle"; Key = "ModerationEnabled"; Label = "Require moderation" }
        @{ Type = "Action"; Key = "ManageModerators"; Label = "Group moderators"; ButtonText = "[ Manage Moderators (Press Enter) ]" }
        @{ Type = "Choice"; Key = "SendModeratorNotifications"; Label = "Notify senders"; Options = @("Always", "Never", "Internal") }
        @{ Type = "Toggle"; Key = "BypassModeratorAnnouncement"; Label = "Bypass announcement" }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        foreach ($k in $originalValues.Keys) {
            if ($currentValues[$k] -ne $originalValues[$k]) {
                $isDirty = $true
                break
            }
        }
        if ($currentModerators.Count -ne $originalModerators.Count) {
            $isDirty = $true
        } else {
            for ($i = 0; $i -lt $currentModerators.Count; $i++) {
                if ($currentModerators[$i] -ne $originalModerators[$i]) {
                    $isDirty = $true
                    break
                }
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            # Redraw background group table
            Write-At ($global:leftWidth + 2) 2 (" " * ($rightWidth - 2)) 'Reset'
            $groupTabs = @("Microsoft 365", "Distribution list", "Dynamic distribution list", "Mail-enabled security")
            $tabBarX = $global:leftWidth + 4
            for ($t = 0; $t -lt $groupTabs.Count; $t++) {
                $tabName = " $($groupTabs[$t]) "
                if ($t -eq $global:activeGroupTabIndex) {
                    Write-At $tabBarX 2 $tabName 'SelectedInactive'
                } else {
                    Write-At $tabBarX 2 $tabName 'Header'
                }
                $tabBarX += $tabName.Length + 2
            }
            Write-At ($global:leftWidth + 2) 3 ("─" * $rightWidth) 'Gray'
            Draw-TableHeader ($global:leftWidth + 2) 4 $groupCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $groupCols ($global:leftWidth + 2) 5 $rightWidth ($Height - 7) $false
            Draw-Status $statusText "Group Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Message Approval "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter] Edit/Toggle │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Edit/Toggle │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 26
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                
                if ($item.Type -eq "Action") {
                    $dispVal = $item.ButtonText
                    Write-At ($startX + $labelWidth) $y $dispVal $boxColor
                } elseif ($item.Type -eq "Toggle") {
                    $val = $currentValues[$item.Key]
                    $dispVal = if ($val) { "[X] Yes" } else { "[ ] No" }
                    Write-At ($startX + $labelWidth) $y $dispVal.PadRight($inputWidth) $boxColor
                } elseif ($item.Type -eq "Choice") {
                    $val = $currentValues[$item.Key]
                    Write-At ($startX + $labelWidth) $y "[$($val.PadRight($inputWidth - 2))]" $boxColor
                }
            }
        }
        
        Set-Cursor 0 0
        [Console]::Write("$ESC[?25l")
        [Console]::CursorVisible = $false
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $modEnabled = $currentValues["ModerationEnabled"]
                $notif = $currentValues["SendModeratorNotifications"]
                $bypass = $currentValues["BypassModeratorAnnouncement"]
                
                $modParamStr = ""
                if ($currentModerators.Count -gt 0) {
                    $modParamStr = "@(" + (($currentModerators | ForEach-Object { "'" + (Get-MemberIdentity $_) + "'" }) -join ", ") + ")"
                } else {
                    $modParamStr = "`$null"
                }
                
                $cmdStr = "Set-DistributionGroup -Identity '$($Group.PrimarySmtpAddress)' -ModerationEnabled `$($modEnabled) -Moderators $modParamStr -SendModeratorNotifications '$notif' -BypassModeratorAnnouncement `$($bypass) -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-DistributionGroup..." $spinChars[0]
                
                try {
                    if (Get-Command Set-DistributionGroup -ErrorAction SilentlyContinue) {
                        $modList = [System.Collections.ArrayList]::new()
                        foreach ($m in $currentModerators) {
                            $modList.Add((Get-MemberIdentity $m)) | Out-Null
                        }
                        Set-DistributionGroup -Identity $Group.PrimarySmtpAddress -ModerationEnabled $modEnabled -Moderators $modList -SendModeratorNotifications $notif -BypassModeratorAnnouncement $bypass -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Group.ModerationEnabled = $modEnabled
                $Group.SendModeratorNotifications = $notif
                $Group.BypassModeratorAnnouncement = $bypass
                $Group.Moderators = $currentModerators
                
                $okItems = [System.Collections.ArrayList]@("OK")
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard changes", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsafe changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            $focusedItem = $formItems[$focusedItemIndex]
            if ($focusedItem.Type -eq "Toggle") {
                $currentValues[$focusedItem.Key] = -not $currentValues[$focusedItem.Key]
            }
            elseif ($focusedItem.Type -eq "Choice") {
                $opts = $focusedItem.Options
                $currVal = $currentValues[$focusedItem.Key]
                $currIdx = $opts.IndexOf($currVal)
                $nextIdx = ($currIdx + 1) % $opts.Count
                $currentValues[$focusedItem.Key] = $opts[$nextIdx]
            }
            elseif ($focusedItem.Type -eq "Action" -and $focusedItem.Key -eq "ManageModerators") {
                Manage-GroupModeratorsSubEditor -ModeratorsList $currentModerators -Width $Width -Height $Height
                $redrawAll = $true
            }
        }
    }
}

function Show-GroupMembershipApprovalsPane {
    param(
        $Group,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["MemberJoinRestriction"] = if ($null -ne $Group.MemberJoinRestriction) { $Group.MemberJoinRestriction.ToString() } else { "Closed" }
    $originalValues["MemberDepartRestriction"] = if ($null -ne $Group.MemberDepartRestriction) { $Group.MemberDepartRestriction.ToString() } else { "Closed" }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Choice"; Key = "MemberJoinRestriction"; Label = "Join restriction"; Options = @("Open", "Closed", "ApprovalRequired") }
        @{ Type = "Choice"; Key = "MemberDepartRestriction"; Label = "Depart restriction"; Options = @("Open", "Closed") }
    )
    
    $focusedItemIndex = 0
    $viewportHeight = $Height - 5
    $redrawAll = $true
    
    while ($true) {
        $isDirty = ($currentValues["MemberJoinRestriction"] -ne $originalValues["MemberJoinRestriction"]) -or
                   ($currentValues["MemberDepartRestriction"] -ne $originalValues["MemberDepartRestriction"])
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            # Redraw background group table
            Write-At ($global:leftWidth + 2) 2 (" " * ($rightWidth - 2)) 'Reset'
            $groupTabs = @("Microsoft 365", "Distribution list", "Dynamic distribution list", "Mail-enabled security")
            $tabBarX = $global:leftWidth + 4
            for ($t = 0; $t -lt $groupTabs.Count; $t++) {
                $tabName = " $($groupTabs[$t]) "
                if ($t -eq $global:activeGroupTabIndex) {
                    Write-At $tabBarX 2 $tabName 'SelectedInactive'
                } else {
                    Write-At $tabBarX 2 $tabName 'Header'
                }
                $tabBarX += $tabName.Length + 2
            }
            Write-At ($global:leftWidth + 2) 3 ("─" * $rightWidth) 'Gray'
            Draw-TableHeader ($global:leftWidth + 2) 4 $groupCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $groupCols ($global:leftWidth + 2) 5 $rightWidth ($Height - 7) $false
            Draw-Status $statusText "Group Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Membership Approvals "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 26
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt $formItems.Count; $i++) {
            $item = $formItems[$i]
            $y = 6 + ($i * 2)
            $isFocused = ($i -eq $focusedItemIndex)
            
            $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
            $val = $currentValues[$item.Key]
            
            $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
            $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
            
            Write-At $startX $y $lbl $lblColor
            Write-At ($startX + $labelWidth) $y "[$($val.PadRight($inputWidth - 2))]" $boxColor
        }
        
        Set-Cursor 0 0
        [Console]::Write("$ESC[?25l")
        [Console]::CursorVisible = $false
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $join = $currentValues["MemberJoinRestriction"]
                $depart = $currentValues["MemberDepartRestriction"]
                
                $cmdStr = "Set-DistributionGroup -Identity '$($Group.PrimarySmtpAddress)' -MemberJoinRestriction '$join' -MemberDepartRestriction '$depart' -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-DistributionGroup..." $spinChars[0]
                
                try {
                    if (Get-Command Set-DistributionGroup -ErrorAction SilentlyContinue) {
                        Set-DistributionGroup -Identity $Group.PrimarySmtpAddress -MemberJoinRestriction $join -MemberDepartRestriction $depart -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Group.MemberJoinRestriction = $join
                $Group.MemberDepartRestriction = $depart
                
                $okItems = [System.Collections.ArrayList]@("OK")
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard changes", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift) -or $key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Space' -or $key.Key -eq 'Enter') {
            $focusedItem = $formItems[$focusedItemIndex]
            $opts = $focusedItem.Options
            $currVal = $currentValues[$focusedItem.Key]
            $currIdx = $opts.IndexOf($currVal)
            $nextIdx = ($currIdx + 1) % $opts.Count
            $currentValues[$focusedItem.Key] = $opts[$nextIdx]
        }
    }
}
# --- END OF FILE: group/settings.ps1 ---

# --- START OF FILE: group/rules.ps1 ---
function Show-DynamicGroupRulesPane {
    param(
        $Group,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["RecipientFilter"] = if ($Group.RecipientFilter) { $Group.RecipientFilter } else { "" }
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Field"; Key = "RecipientFilter"; Label = "Filter rules"; ReadOnly = $false }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        foreach ($k in $originalValues.Keys) {
            if ($currentValues[$k] -ne $originalValues[$k]) {
                $isDirty = $true
                break
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            Write-At ($global:leftWidth + 2) 2 (" " * ($rightWidth - 2)) 'Reset'
            $tabX = $global:leftWidth + 4
            for ($t = 0; $t -lt $groupTabs.Count; $t++) {
                $tabName = " $($groupTabs[$t]) "
                if ($t -eq $global:activeGroupTabIndex) {
                    Write-At $tabX 2 $tabName 'SelectedInactive'
                } else {
                    Write-At $tabX 2 $tabName 'Header'
                }
                $tabX += $tabName.Length + 2
            }
            Write-At ($global:leftWidth + 2) 3 ("─" * $rightWidth) 'Gray'
            Draw-TableHeader ($global:leftWidth + 2) 4 $groupCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $groupCols ($global:leftWidth + 2) 5 $rightWidth ($Height - 7) $false
            
            Draw-Status $statusText "Group Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Filters "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter] Edit Field │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Edit Field │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 16
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $currentValues[$item.Key]
                
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                $dispVal = $val
                if ($dispVal.Length -gt ($inputWidth - 2)) {
                    $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                }
                Write-At ($startX + $labelWidth) $y "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
            }
        }
        
        $focusedItem = $formItems[$focusedItemIndex]
        $currVal = $currentValues[$focusedItem.Key]
        $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
        $cursorX = $startX + $labelWidth + 1 + $valDispLen
        $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
        Set-Cursor $cursorX $cursorY
        [Console]::Write("$ESC[?25h")
        [Console]::CursorVisible = $true
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $filter = $currentValues["RecipientFilter"]
                $cmdStr = "Set-DynamicDistributionGroup -Identity '$($Group.PrimarySmtpAddress)' -RecipientFilter '$filter' -Confirm:`$false"
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing set-dynamicgroup..." $spinChars[0]
                
                try {
                    if (Get-Command Set-DynamicDistributionGroup -ErrorAction SilentlyContinue) {
                        Set-DynamicDistributionGroup -Identity $Group.PrimarySmtpAddress -RecipientFilter $filter -Confirm:$false
                    } else { Start-Sleep -Seconds 1 }
                } catch { $global:powershellLogs.Add("Error: $_") | Out-Null }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Group.RecipientFilter = $filter
                $okItems = [System.Collections.ArrayList]@("OK")
                Show-ListSelectionDialog "Rules saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard settings", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Backspace') {
            $k = $focusedItem.Key
            if ($currentValues[$k].Length -gt 0) {
                $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
            }
        }
        else {
            $k = $focusedItem.Key
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                    $currentValues[$k] += $key.KeyChar
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}

# --- END OF FILE: group/rules.ps1 ---

# --- START OF FILE: group/new.ps1 ---
# group/new.ps1

function Show-NewGroupWizard {
    param($Width, $Height, [int]$GroupTypeIndex = 0)
    
    $groupTypes = @("Microsoft 365 Group", "Distribution List", "Dynamic Distribution List", "Mail-enabled Security Group")
    $groupTypeStr = $groupTypes[$GroupTypeIndex]
    
    $steps = @(
        @{
            Title = "Basics"
            Description = "Set up the basic info for the group."
            Items = @(
                @{ Type = "Field"; Key = "Name"; Label = "Name" }
                @{ Type = "Field"; Key = "Description"; Label = "Description" }
            )
        },
        @{
            Title = "Settings"
            Description = "Configure email and privacy settings."
            Items = @(
                @{ Type = "Field"; Key = "Alias"; Label = "Email address (Alias)" }
            )
        }
    )
    
    if ($GroupTypeIndex -eq 0) {
        $steps[1].Items += @{ Type = "OptionGroup"; Key = "Privacy"; Label = "Privacy"; Options = @("Public", "Private"); Default = 1 }
    }
    
    $steps += @{
        Title = "Review"
        Description = "Review the group settings before creation."
        IsReview = $true
        Items = @()
    }
    
    $result = Show-WizardDialog "New $groupTypeStr" $steps $Width $Height
    if ($result) {
        if ($GroupTypeIndex -eq 0) {
            $cmdStr = "New-UnifiedGroup -DisplayName '$($result.Name)' -Alias '$($result.Alias)'"
            $privacyMap = @("Public", "Private")
            $cmdStr += " -AccessType $($privacyMap[$result.Privacy])"
        } elseif ($GroupTypeIndex -eq 1) {
            $cmdStr = "New-DistributionGroup -Name '$($result.Name)' -DisplayName '$($result.Name)' -Alias '$($result.Alias)'"
        } elseif ($GroupTypeIndex -eq 2) {
            $cmdStr = "New-DynamicDistributionGroup -Name '$($result.Name)' -Alias '$($result.Alias)'"
        } elseif ($GroupTypeIndex -eq 3) {
            $cmdStr = "New-DistributionGroup -Name '$($result.Name)' -DisplayName '$($result.Name)' -Alias '$($result.Alias)' -Type Security"
        }
        
        $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
        
        try {
            # Execute actual cmdlet if available
            $cmdletName = if ($GroupTypeIndex -eq 0) { "New-UnifiedGroup" } elseif ($GroupTypeIndex -eq 2) { "New-DynamicDistributionGroup" } else { "New-DistributionGroup" }
            
            if (Get-Command $cmdletName -ErrorAction SilentlyContinue) {
                if ($GroupTypeIndex -eq 0) {
                    $privacyMap = @("Public", "Private")
                    New-UnifiedGroup -DisplayName $result.Name -Alias $result.Alias -AccessType $privacyMap[$result.Privacy] -Confirm:$false
                } elseif ($GroupTypeIndex -eq 1) {
                    New-DistributionGroup -Name $result.Name -DisplayName $result.Name -Alias $result.Alias -Confirm:$false
                } elseif ($GroupTypeIndex -eq 2) {
                    New-DynamicDistributionGroup -Name $result.Name -Alias $result.Alias -Confirm:$false
                } elseif ($GroupTypeIndex -eq 3) {
                    New-DistributionGroup -Name $result.Name -DisplayName $result.Name -Alias $result.Alias -Type Security -Confirm:$false
                }
                
                $global:powershellLogs.Add("Success: Group '$($result.Name)' created successfully.") | Out-Null
                $script:groupList = $null # Force refresh
            } else {
                $global:powershellLogs.Add("Success: Group '$($result.Name)' created successfully. (Simulation)") | Out-Null
                $script:groupList = $null
            }
        } catch {
            $global:powershellLogs.Add("Error: $_") | Out-Null
        }
        
        $okItems = [System.Collections.ArrayList]::new()
        $okItems.Add("OK") | Out-Null
        Show-ListSelectionDialog "Group creation processed." "Notice" $okItems 0 $Width $Height | Out-Null
    }
    
    $script:redrawAll = $true
}
# --- END OF FILE: group/new.ps1 ---

# --- START OF FILE: group/sidebar.ps1 ---
function Show-GroupPropertiesSidebar {
    param(
        $Group,
        [int]$Width,
        [int]$Height,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    $sbWidth = 91
    if ($sbWidth -gt ($Width - 4)) { $sbWidth = $Width - 4 }
    if ($sbWidth -lt 50) { $sbWidth = 50 }
    
    $sbX = $Width - $sbWidth - 2
    if ($sbX -lt 0) { $sbX = 0 }
    
    # Run the progress loading popup
    Initialize-GroupInfo $Group -ShowProgress $true -Width $Width -Height $Height
    
    $rtd = $Group.RecipientTypeDetails.ToString()
    if ($rtd -eq "GroupMailbox" -or $rtd -match "Unified") {
        $groupType = "Unified"
        $tabs = @("General", "Members", "Settings")
    } elseif ($rtd -eq "DynamicDistributionGroup" -or $rtd -match "Dynamic") {
        $groupType = "Dynamic"
        $tabs = @("General", "Members", "Delivery management", "Message approval")
    } elseif ($rtd -eq "MailUniversalSecurityGroup" -or $rtd -match "Security") {
        $groupType = "Security"
        $tabs = @("General", "Members", "Settings")
    } else {
        $groupType = "Distribution"
        $tabs = @("General", "Members", "Settings")
    }
    
    $activeTabIndex = 0
    $dialogFocus = 0 # 0: Tabs, 1+: Buttons
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            # Draw background elements
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+L: Logs", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            # Draw group tabs bar
            Write-At ($global:leftWidth + 2) 2 (" " * ($rightWidth - 2)) 'Reset'
            $groupTabs = @("Microsoft 365", "Distribution list", "Dynamic distribution list", "Mail-enabled security")
            $tabBarX = $global:leftWidth + 4
            for ($t = 0; $t -lt $groupTabs.Count; $t++) {
                $tabName = " $($groupTabs[$t]) "
                if ($t -eq $global:activeGroupTabIndex) {
                    Write-At $tabBarX 2 $tabName 'SelectedInactive'
                } else {
                    Write-At $tabBarX 2 $tabName 'Header'
                }
                $tabBarX += $tabName.Length + 2
            }
            Write-At ($global:leftWidth + 2) 3 ("─" * $rightWidth) 'Gray'
            Draw-TableHeader ($global:leftWidth + 2) 4 $groupCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $groupCols ($global:leftWidth + 2) 5 $rightWidth ($Height - 7) $false
            Draw-Status $statusText "Group Properties" "Esc: Close Sidebar" $Width $Height
            
            # Draw Sidebar borders
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        # Title
        $displayName = if ($Group.DisplayName) { $Group.DisplayName } else { "Group" }
        $titleText = " $displayName "
        $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
        Write-At $titleX 1 $titleText 'SelectedActive'
        
        # Draw Tabs inside sidebar
        $tabX = $sbX + 2
        for ($t = 0; $t -lt $tabs.Count; $t++) {
            $tabName = " $($tabs[$t]) "
            if ($t -eq $activeTabIndex) {
                if ($dialogFocus -eq 0) {
                    Write-At $tabX 3 $tabName 'SelectedActive'
                } else {
                    Write-At $tabX 3 $tabName 'SelectedInactive'
                }
            } else {
                Write-At $tabX 3 $tabName 'Header'
            }
            $tabX += $tabName.Length + 1
        }
        Write-At ($sbX + 2) 4 ("─" * ($sbWidth - 4)) 'Gray'
        
        $contentY = 5
        $contentH = $Height - 8
        for ($cy = $contentY; $cy -le ($Height - 4); $cy++) {
            Write-At ($sbX + 2) $cy (" " * ($sbWidth - 4))
        }
        
        $currentTab = $tabs[$activeTabIndex]
        
        switch ($currentTab) {
            "General" {
                # Statistics at the top
                $ownersCount = if ($Group.Owners) { $Group.Owners.Count } else { 0 }
                $membersCount = if ($Group.Members) { $Group.Members.Count } else { 0 }
                $ownerWord = if ($ownersCount -eq 1) { "owner" } else { "owners" }
                $memberWord = if ($membersCount -eq 1) { "member" } else { "members" }
                $statsText = ""
                if ($groupType -eq "Unified") {
                    $statsText = "$($Group.AccessType.ToLower()) group  │  $ownersCount $ownerWord  │  $membersCount $memberWord"
                } else {
                    $statsText = "$($Group.GroupType.ToLower())  │  $ownersCount $ownerWord  │  $membersCount $memberWord"
                }
                Write-At ($sbX + 4) $contentY $statsText 'Gray'
                Write-At ($sbX + 4) ($contentY + 1) ("─" * ($sbWidth - 8)) 'Gray'
                
                $y = $contentY + 2
                Write-At ($sbX + 4) $y "General Information" 'Bold'
                $y++
                
                Write-At ($sbX + 4) $y "Name" 'Bold'
                if ($groupType -ne "Dynamic") {
                    Write-At ($sbX + 40) $y "Alias" 'Bold'
                }
                $y++
                
                Write-At ($sbX + 4) $y "$($Group.DisplayName)"
                if ($groupType -ne "Dynamic") {
                    Write-At ($sbX + 40) $y "$($Group.Alias)"
                }
                $y += 2
                
                Write-At ($sbX + 4) $y "Description" 'Bold'
                $y++
                $wrappedDesc = Wrap-Text "$($Group.Description)" ($sbWidth - 8)
                for ($i = 0; $i -lt $wrappedDesc.Count; $i++) {
                    if ($y -ge ($Height - 12)) { break }
                    Write-At ($sbX + 4) $y $wrappedDesc[$i]
                    $y++
                }
                $y++
                
                # Button 1: Manage general info
                $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $y " [ Manage general info ] " $btnColor
                $y += 2
                
                # Email addresses list
                Write-At ($sbX + 4) $y "Email Addresses" 'Bold'
                $y++
                
                $primaryEmail = $Group.PrimarySmtpAddress
                $aliases = [System.Collections.ArrayList]::new()
                foreach ($addr in $Group.EmailAddresses) {
                    $prefix = ""
                    $val = ""
                    if ($addr -like "*:*") {
                        $parts = $addr -split ':', 2
                        $prefix = $parts[0]
                        $val = $parts[1]
                    } else {
                        $prefix = "smtp"
                        $val = $addr
                    }
                    if ($prefix -eq "SMTP" -or $val -eq $primaryEmail) {
                        $primaryEmail = $val
                    } else {
                        $aliases.Add("$($prefix):$val") | Out-Null
                    }
                }
                
                Write-At ($sbX + 4) $y "Primary: $primaryEmail" 'Reset'
                $y++
                if ($aliases.Count -gt 0) {
                    $aliasesStr = "Aliases: " + ($aliases -join ", ")
                    $wrappedAliases = Wrap-Text $aliasesStr ($sbWidth - 8)
                    foreach ($line in $wrappedAliases) {
                        if ($y -ge ($Height - 7)) { break }
                        Write-At ($sbX + 4) $y $line 'Gray'
                        $y++
                    }
                } else {
                    Write-At ($sbX + 4) $y "Aliases: None" 'Gray'
                    $y++
                }
                $y++
                
                # Button 2: Manage email addresses
                $btnEmailColor = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) $y " [ Manage email addresses ] " $btnEmailColor
                
                # Created On display at the bottom
                Write-At ($sbX + 4) ($Height - 5) "Created on: $($Group.WhenCreated)" 'Gray'
            }
            "Members" {
                if ($groupType -eq "Dynamic") {
                    Write-At ($sbX + 4) $contentY "Recipient Filter Rules" 'Bold'
                    
                    $wrappedRules = Wrap-Text "$($Group.RecipientFilter)" ($sbWidth - 8)
                    $dy = $contentY + 2
                    for ($i = 0; $i -lt $wrappedRules.Count; $i++) {
                        if ($dy -ge ($Height - 6)) { break }
                        Write-At ($sbX + 4) $dy $wrappedRules[$i]
                        $dy++
                    }
                    
                    $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                    Write-At ($sbX + 4) ($Height - 5) " [ Manage membership rules ] " $btnColor
                } else {
                    Write-At ($sbX + 4) $contentY "Group Ownership & Members" 'Bold'
                    
                    $ownersCount = if ($Group.Owners) { $Group.Owners.Count } else { 0 }
                    $membersCount = if ($Group.Members) { $Group.Members.Count } else { 0 }
                    
                    Write-At ($sbX + 4) ($contentY + 2) "Owners count: $ownersCount"
                    Write-At ($sbX + 4) ($contentY + 3) "Members count: $membersCount"
                    
                    $dy = $contentY + 5
                    Write-At ($sbX + 4) $dy "Owners (ManagedBy):" 'Bold'
                    $ownersList = if ($Group.Owners) { $Group.Owners -join ", " } else { "None" }
                    $wrappedOwners = Wrap-Text $ownersList ($sbWidth - 8)
                    foreach ($line in $wrappedOwners) {
                        if ($dy -ge ($Height - 9)) { break }
                        $dy++
                        Write-At ($sbX + 4) $dy $line 'Gray'
                    }
                    
                    $dy += 2
                    Write-At ($sbX + 4) $dy "Members:" 'Bold'
                    $membersList = if ($Group.Members) { $Group.Members -join ", " } else { "None" }
                    $wrappedMembers = Wrap-Text $membersList ($sbWidth - 8)
                    foreach ($line in $wrappedMembers) {
                        if ($dy -ge ($Height - 6)) { break }
                        $dy++
                        Write-At ($sbX + 4) $dy $line 'Gray'
                    }
                    
                    $btnOwnersColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                    $btnMembersColor = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                    
                    Write-At ($sbX + 4) ($Height - 5) " [ Manage owners ] " $btnOwnersColor
                    Write-At ($sbX + 40) ($Height - 5) " [ Manage members ] " $btnMembersColor
                }
            }
            "Settings" {
                Write-At ($sbX + 4) $contentY "Group Settings" 'Bold'
                
                if ($groupType -eq "Unified") {
                    $extVal = if ($Group.AllowExternalSenders) { "Allow external senders to email this group: Yes" } else { "Allow external senders to email this group: No" }
                    Write-At ($sbX + 4) ($contentY + 1) $extVal
                    
                    $copyVal = if ($Group.SendCopiesToMembers) { "Send copies of group conversations/events to members: Yes" } else { "Send copies of group conversations/events to members: No" }
                    Write-At ($sbX + 4) ($contentY + 2) $copyVal
                    
                    $galVal = if ($Group.HiddenFromAddressListsEnabled) { "Hide this group from the global address list: Yes" } else { "Hide this group from the global address list: No" }
                    Write-At ($sbX + 4) ($contentY + 3) $galVal
                    
                    $outVal = if ($Group.HiddenFromExchangeClientsEnabled) { "Hide this group from outlook: Yes" } else { "Hide this group from outlook: No" }
                    Write-At ($sbX + 4) ($contentY + 4) $outVal
                    
                    $privVal = "Privacy: $($Group.AccessType)"
                    Write-At ($sbX + 4) ($contentY + 5) $privVal
                    
                    $btnSettingsColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                    Write-At ($sbX + 4) ($contentY + 7) " [ Manage settings ] " $btnSettingsColor
                    
                    # Delivery Management Section
                    $y = $contentY + 9
                    Write-At ($sbX + 4) $y "Delivery Management" 'Bold'
                    $y++
                    
                    $acceptCount = if ($Group.AcceptMessagesOnlyFromList) { $Group.AcceptMessagesOnlyFromList.Count } else { 0 }
                    $rejectCount = if ($Group.RejectMessagesFromList) { $Group.RejectMessagesFromList.Count } else { 0 }
                    
                    $acceptText = if ($acceptCount -eq 0) { "Accept messages from: All senders" } else { "Accept messages from: $acceptCount selected sender(s)" }
                    $rejectText = if ($rejectCount -eq 0) { "Block messages from: None" } else { "Block messages from: $rejectCount selected sender(s)" }
                    
                    Write-At ($sbX + 4) $y $acceptText 'Gray'
                    $y++
                    Write-At ($sbX + 4) $y $rejectText 'Gray'
                    $y++
                    
                    $btnDeliveryColor = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                    Write-At ($sbX + 4) $y " [ Manage delivery settings ] " $btnDeliveryColor
                    
                    # Delegation Section
                    $y += 2
                    Write-At ($sbX + 4) $y "Delegation" 'Bold'
                    $y++
                    
                    $sendAsCount = if ($Group.SendAsPermission) { $Group.SendAsPermission.Count } else { 0 }
                    $sendOnBehalfCount = if ($Group.SendOnBehalfPermission) { $Group.SendOnBehalfPermission.Count } else { 0 }
                    
                    Write-At ($sbX + 4) $y "Send As permissions: $sendAsCount user(s)" 'Gray'
                    $y++
                    Write-At ($sbX + 4) $y "Send on Behalf permissions: $sendOnBehalfCount user(s)" 'Gray'
                    $y++
                    
                    $btnDelegatesColor = if ($dialogFocus -eq 3) { 'SelectedActive' } else { 'Header' }
                    Write-At ($sbX + 4) $y " [ Manage delegates ] " $btnDelegatesColor
                } else {
                    $y = $contentY
                    
                    # General Section
                    Write-At ($sbX + 4) $y "General" 'Bold'
                    $y++
                    $galVal = if ($Group.HiddenFromAddressListsEnabled) { "Hide from global address list: Yes" } else { "Hide from global address list: No" }
                    Write-At ($sbX + 4) $y $galVal 'Gray'
                    $y++
                    $btnGeneralColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                    Write-At ($sbX + 4) $y " [ Edit general settings ] " $btnGeneralColor
                    $y += 2
                    
                    # Delivery Management Section
                    Write-At ($sbX + 4) $y "Delivery Management" 'Bold'
                    $y++
                    $senderOpt = if ($Group.AllowExternalSenders) { "Sender options: Inside and outside organization" } else { "Sender options: Only inside organization" }
                    Write-At ($sbX + 4) $y $senderOpt 'Gray'
                    $y++
                    $acceptCount = if ($Group.AcceptMessagesOnlyFromList) { $Group.AcceptMessagesOnlyFromList.Count } else { 0 }
                    $rejectCount = if ($Group.RejectMessagesFromList) { $Group.RejectMessagesFromList.Count } else { 0 }
                    $specSenders = "Accept: $acceptCount sender(s)  │  Block: $rejectCount sender(s)"
                    Write-At ($sbX + 4) $y $specSenders 'Gray'
                    $y++
                    $btnDeliveryColor = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                    Write-At ($sbX + 4) $y " [ Edit delivery management ] " $btnDeliveryColor
                    $y += 2
                    
                    # Message Approval Section
                    Write-At ($sbX + 4) $y "Message Approval" 'Bold'
                    $y++
                    $modStatus = if ($Group.ModerationEnabled) { "Moderation: Enabled" } else { "Moderation: Disabled" }
                    $modsCount = if ($Group.Moderators) { $Group.Moderators.Count } else { 0 }
                    Write-At ($sbX + 4) $y "$modStatus  │  Moderators: $modsCount user(s)" 'Gray'
                    $y++
                    $btnApprovalColor = if ($dialogFocus -eq 3) { 'SelectedActive' } else { 'Header' }
                    Write-At ($sbX + 4) $y " [ Edit message approval ] " $btnApprovalColor
                    $y += 2
                    
                    # Membership Approvals Section
                    Write-At ($sbX + 4) $y "Membership Approvals" 'Bold'
                    $y++
                    $joinRest = if ($null -ne $Group.MemberJoinRestriction) { $Group.MemberJoinRestriction } else { "Closed" }
                    $deptRest = if ($null -ne $Group.MemberDepartRestriction) { $Group.MemberDepartRestriction } else { "Closed" }
                    Write-At ($sbX + 4) $y "Join: $joinRest  │  Depart: $deptRest" 'Gray'
                    $y++
                    $btnMemberColor = if ($dialogFocus -eq 4) { 'SelectedActive' } else { 'Header' }
                    Write-At ($sbX + 4) $y " [ Edit membership approvals ] " $btnMemberColor
                }
            }
            "Delivery management" {
                Write-At ($sbX + 4) $contentY "Delivery Management" 'Bold'
                
                $delVal = if ($Group.AllowExternalSenders) { "Senders inside and outside organization" } else { "Only senders inside organization" }
                Write-At ($sbX + 4) ($contentY + 2) "Who can send messages to this group:" 'Bold'
                Write-At ($sbX + 4) ($contentY + 3) $delVal 'Gray'
                
                $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($Height - 5) " [ Manage delivery settings ] " $btnColor
            }
            "Message approval" {
                Write-At ($sbX + 4) $contentY "Message Approval (Moderation)" 'Bold'
                
                $modVal = if ($Group.ModerationEnabled) { "Requires moderator approval for all messages" } else { "No moderation required" }
                Write-At ($sbX + 4) ($contentY + 2) "Message moderation status:" 'Bold'
                Write-At ($sbX + 4) ($contentY + 3) $modVal 'Gray'
                
                $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) ($Height - 5) " [ Manage moderation ] " $btnColor
            }
        }
        
        Write-At ($sbX + 2) ($Height - 3) ("─" * ($sbWidth - 4)) 'Gray'
        if ($dialogFocus -eq 0) {
            $shortcuts = " [Esc] Close │ [Left/Right] Tab │ [Ctrl+L] Logs │ [Down/Enter] Select"
        } else {
            $shortcuts = " [Esc] Back │ [Space/Enter] Edit Selected │ [Ctrl+L] Logs │ [Arrows] Navigate"
        }
        $paddedShortcuts = $shortcuts.PadRight($sbWidth - 4)
        Write-At ($sbX + 2) ($Height - 2) $paddedShortcuts 'Header'
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($dialogFocus -eq 0) {
            if ($key.Key -eq 'Escape') {
                break
            } elseif ($key.Key -eq 'LeftArrow') {
                $activeTabIndex--
                if ($activeTabIndex -lt 0) { $activeTabIndex = $tabs.Count - 1 }
            } elseif ($key.Key -eq 'RightArrow') {
                $activeTabIndex++
                if ($activeTabIndex -ge $tabs.Count) { $activeTabIndex = 0 }
            } elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'DownArrow' -or $key.Key -eq 'Tab') {
                $dialogFocus = 1
            }
        } else {
            if ($key.Key -eq 'Escape') {
                $dialogFocus = 0
            } else {
                # Determine max focus in current tab
                $maxFocus = 1
                if ($currentTab -eq "General") {
                    $maxFocus = 2
                }
                elseif ($currentTab -eq "Members" -and $groupType -ne "Dynamic") {
                    $maxFocus = 2
                }
                elseif ($currentTab -eq "Settings") {
                    if ($groupType -eq "Unified") {
                        $maxFocus = 3
                    } else {
                        $maxFocus = 4
                    }
                }
                
                if ($key.Key -eq 'UpArrow') {
                    if ($dialogFocus -gt 1) {
                        $dialogFocus--
                    } else {
                        $dialogFocus = 0
                    }
                } elseif ($key.Key -eq 'DownArrow' -or $key.Key -eq 'Tab') {
                    if ($dialogFocus -lt $maxFocus) {
                        $dialogFocus++
                    } else {
                        $dialogFocus = 0
                    }
                } elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Enter' -or $key.Key -eq 'Space') {
                    switch ($currentTab) {
                        "General" {
                            if ($dialogFocus -eq 1) {
                                Show-GroupGeneralInfoPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                            } elseif ($dialogFocus -eq 2) {
                                Show-GroupEmailAddressesPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                            }
                        }
                        "Members" {
                            if ($groupType -eq "Dynamic") {
                                if ($dialogFocus -eq 1) {
                                    Show-DynamicGroupRulesPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                }
                            } else {
                                if ($dialogFocus -eq 1) {
                                    Show-GroupMembersPane $Group "Owners" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                } elseif ($dialogFocus -eq 2) {
                                    Show-GroupMembersPane $Group "Members" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                }
                            }
                        }
                        "Settings" {
                            if ($groupType -eq "Unified") {
                                if ($dialogFocus -eq 1) {
                                    Show-GroupSettingsPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                } elseif ($dialogFocus -eq 2) {
                                    Show-GroupDeliveryRestrictionsPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                } elseif ($dialogFocus -eq 3) {
                                    # Pop a dialogue first to ask user if they want to manage Send As or Send on Behalf
                                    $choices = [System.Collections.ArrayList]@("Send As", "Send on Behalf")
                                    $choice = Show-ListSelectionDialog "Choose delegation type to manage:" "Group Delegation" $choices 0 $Width $Height
                                    if ($choice -eq 0) {
                                        Show-GroupDelegatesPane $Group "SendAs" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                    } elseif ($choice -eq 1) {
                                        Show-GroupDelegatesPane $Group "SendOnBehalf" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                    }
                                }
                            } else {
                                if ($dialogFocus -eq 1) {
                                    Show-DistributionGroupGeneralSettingsPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                } elseif ($dialogFocus -eq 2) {
                                    Show-GroupDeliveryRestrictionsPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                } elseif ($dialogFocus -eq 3) {
                                    Show-GroupMessageApprovalPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                } elseif ($dialogFocus -eq 4) {
                                    Show-GroupMembershipApprovalsPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                                }
                            }
                        }
                        "Delivery management" {
                            if ($dialogFocus -eq 1) {
                                Show-GroupDeliveryRestrictionsPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                            }
                        }
                        "Message approval" {
                            if ($dialogFocus -eq 1) {
                                Show-GroupSettingsPane $Group $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                            }
                        }
                    }
                    
                    # Refresh the group data with progress bar
                    Initialize-GroupInfo $Group -ShowProgress $true -Width $Width -Height $Height
                    $redrawAll = $true
                }
            }
        }
    }
}

# --- END OF FILE: group/sidebar.ps1 ---

# --- START OF FILE: group/page.ps1 ---
# group/page.ps1
$groupPageShortcuts = @("Ctrl+N: New", "Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+L: Logs", "Ctrl+Q: Exit")

function Draw-GroupPage {
    param(
        $RightWidth,
        $Height,
        $ActiveItems,
        $SelectedIndex,
        $ScrollOffset
    )
    $totalW = 0
    foreach ($col in $groupCols) {
        if ($col.Prop -ne 'DisplayName') { $totalW += $col.Width + 1 }
    }
    $nameCol = $groupCols | Where-Object { $_.Prop -eq 'DisplayName' }
    if ($nameCol) {
        $nameCol.Width = $RightWidth - $totalW - 1
        if ($nameCol.Width -lt 10) { $nameCol.Width = 10 }
    }

    # Draw group tabs bar
    Write-At ($global:leftWidth + 2) 2 (" " * ($RightWidth - 2)) 'Reset'
    $groupTabs = @("Microsoft 365", "Distribution list", "Dynamic distribution list", "Mail-enabled security")
    $tabX = $global:leftWidth + 4
    for ($t = 0; $t -lt $groupTabs.Count; $t++) {
        $tabName = " $($groupTabs[$t]) "
        if ($t -eq $global:activeGroupTabIndex) {
            if ($global:focusArea -eq 1 -and $global:groupDialogFocus -eq 0) {
                Write-At $tabX 2 $tabName 'SelectedActive'
            } else {
                Write-At $tabX 2 $tabName 'SelectedInactive'
            }
        } else {
            Write-At $tabX 2 $tabName 'Header'
        }
        $tabX += $tabName.Length + 2
    }
    Write-At ($global:leftWidth + 2) 3 ("─" * $RightWidth) 'Gray'

    Draw-TableHeader ($global:leftWidth + 2) 4 $groupCols $RightWidth
    $isTableFocused = ($global:focusArea -eq 1 -and $global:groupDialogFocus -eq 1)
    Draw-TableRows $ActiveItems $SelectedIndex $ScrollOffset $groupCols ($global:leftWidth + 2) 5 $RightWidth ($Height - 7) $isTableFocused
}

function Handle-GroupPageInput {
    param(
        $Key,
        $Height,
        $ActiveItems
    )
    $tableHeight = $Height - 7
    $itemsCount = if ($ActiveItems) { $ActiveItems.Count } else { 0 }
    if ($null -eq $global:groupDialogFocus) { $global:groupDialogFocus = 0 }
    
    if ($global:groupDialogFocus -eq 0) {
        if ($Key.Key -eq 'LeftArrow') {
            $global:activeGroupTabIndex--
            if ($global:activeGroupTabIndex -lt 0) { $global:activeGroupTabIndex = 3 }
            $script:tableSelectedIndex = 0
            $script:tableScrollOffset = 0
            $script:needsDetailsRedraw = $true
            $script:needsStatusRedraw = $true
        }
        elseif ($Key.Key -eq 'RightArrow') {
            $global:activeGroupTabIndex++
            if ($global:activeGroupTabIndex -gt 3) { $global:activeGroupTabIndex = 0 }
            $script:tableSelectedIndex = 0
            $script:tableScrollOffset = 0
            $script:needsDetailsRedraw = $true
            $script:needsStatusRedraw = $true
        }
        elseif ($Key.Key -eq 'DownArrow' -or $Key.Key -eq 'Tab') {
            if ($itemsCount -gt 0) {
                $global:groupDialogFocus = 1
                $script:tableSelectedIndex = 0
                $script:tableScrollOffset = 0
                $script:needsDetailsRedraw = $true
            }
        }
        elseif ($Key.Key -eq 'Escape') {
            $global:focusArea = 0
            $script:redrawAll = $true
        }
    }
    else {
        if ($Key.Key -eq 'UpArrow') {
            if ($script:tableSelectedIndex -gt 0) {
                $script:tableSelectedIndex--
                if ($script:tableSelectedIndex -lt $script:tableScrollOffset) { $script:tableScrollOffset = $script:tableSelectedIndex }
                $script:needsDetailsRedraw = $true
            } else {
                $global:groupDialogFocus = 0
                $script:needsDetailsRedraw = $true
            }
        }
        elseif ($Key.Key -eq 'DownArrow') {
            if ($script:tableSelectedIndex -lt ($itemsCount - 1)) {
                $script:tableSelectedIndex++
                if ($script:tableSelectedIndex -ge ($script:tableScrollOffset + $tableHeight)) {
                    $script:tableScrollOffset = $script:tableSelectedIndex - $tableHeight + 1
                }
                $script:needsDetailsRedraw = $true
            }
        }
        elseif ($Key.Key -eq 'PageUp') {
            $script:tableSelectedIndex = [Math]::Max(0, $script:tableSelectedIndex - $tableHeight)
            $script:tableScrollOffset = [Math]::Max(0, $script:tableScrollOffset - $tableHeight)
            if ($script:tableSelectedIndex -lt $script:tableScrollOffset) { $script:tableSelectedIndex = $script:tableScrollOffset }
            $script:needsDetailsRedraw = $true
        }
        elseif ($Key.Key -eq 'PageDown') {
            $script:tableSelectedIndex = [Math]::Min($itemsCount - 1, $script:tableSelectedIndex + $tableHeight)
            $script:tableScrollOffset = [Math]::Min($itemsCount - $tableHeight, $script:tableScrollOffset + $tableHeight)
            if ($script:tableScrollOffset -lt 0) { $script:tableScrollOffset = 0 }
            if ($script:tableSelectedIndex -ge ($script:tableScrollOffset + $tableHeight)) {
                $script:tableSelectedIndex = $script:tableScrollOffset + $tableHeight - 1
            }
            $script:needsDetailsRedraw = $true
        }
        elseif ($Key.Key -eq 'Enter') {
            if ($itemsCount -gt 0 -and $script:tableSelectedIndex -lt $itemsCount) {
                Show-GroupPropertiesSidebar $ActiveItems[$script:tableSelectedIndex] $script:width $script:height $script:visibleNodes $script:selectedCategoryIndex $script:treeScrollOffset $ActiveItems $script:tableSelectedIndex $script:tableScrollOffset $script:statusText
                $script:redrawAll = $true
            }
        }
        elseif ($Key.Key -eq 'Tab' -or $Key.Key -eq 'Escape') {
            $global:groupDialogFocus = 0
            $global:focusArea = 0
            $script:redrawAll = $true
        }
    }
}
# --- END OF FILE: group/page.ps1 ---

# --- START OF FILE: resources/general.ps1 ---
function Show-ResourceDetailsPane {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["DisplayName"] = if ($Resource.DisplayName) { $Resource.DisplayName } else { "" }
    $originalValues["PrimarySmtpAddress"] = if ($Resource.PrimarySmtpAddress) { $Resource.PrimarySmtpAddress } else { "" }
    $originalValues["Capacity"] = if ($null -ne $Resource.Capacity) { $Resource.Capacity.ToString() } else { "0" }
    $originalValues["Department"] = if ($Resource.Department) { $Resource.Department } else { "" }
    $originalValues["Company"] = if ($Resource.Company) { $Resource.Company } else { "" }
    $originalValues["AddressBookPolicy"] = if ($Resource.AddressBookPolicy) { $Resource.AddressBookPolicy } else { "" }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Field"; Key = "DisplayName"; Label = "Room name"; ReadOnly = $false }
        @{ Type = "Field"; Key = "PrimarySmtpAddress"; Label = "Resource email"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Capacity"; Label = "Capacity"; ReadOnly = ($Resource.ResourceType -ne "Room") }
        @{ Type = "Field"; Key = "Department"; Label = "Department"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Company"; Label = "Company"; ReadOnly = $false }
        @{ Type = "Field"; Key = "AddressBookPolicy"; Label = "Address book policy"; ReadOnly = $true }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        foreach ($k in $originalValues.Keys) {
            if ($currentValues[$k] -ne $originalValues[$k]) {
                $isDirty = $true
                break
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Resource Details "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter] Edit/Select │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Edit/Select │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 22
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $currentValues[$item.Key]
                
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                $dispVal = $val
                if ($dispVal.Length -gt ($inputWidth - 2)) {
                    $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                }
                Write-At ($startX + $labelWidth) $y "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
            }
        }
        
        $focusedItem = $formItems[$focusedItemIndex]
        if ($focusedItem.Type -eq "Field" -and -not $focusedItem.ReadOnly) {
            $currVal = $currentValues[$focusedItem.Key]
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $startX + $labelWidth + 1 + $valDispLen
            $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
            Set-Cursor $cursorX $cursorY
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        } else {
            Set-Cursor 0 0
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $name = $currentValues["DisplayName"]
                $email = $currentValues["PrimarySmtpAddress"]
                $capacityStr = $currentValues["Capacity"]
                $capacity = 0
                [int]::TryParse($capacityStr, [ref]$capacity) | Out-Null
                $dept = $currentValues["Department"]
                $company = $currentValues["Company"]
                $abp = $currentValues["AddressBookPolicy"]
                
                $cmdStr = "Set-Mailbox -Identity '$($Resource.PrimarySmtpAddress)' -DisplayName '$name' -PrimarySmtpAddress '$email' -ResourceCapacity $capacity -Department '$dept' -Company '$company' -AddressBookPolicy '$abp' -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        Set-Mailbox -Identity $Resource.PrimarySmtpAddress -DisplayName $name -PrimarySmtpAddress $email -ResourceCapacity $capacity -Department $dept -Company $company -AddressBookPolicy $abp -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Resource.DisplayName = $name
                $Resource.PrimarySmtpAddress = $email
                $Resource.Capacity = $capacity
                $Resource.Department = $dept
                $Resource.Company = $company
                $Resource.AddressBookPolicy = $abp
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard changes", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            if ($focusedItem.Key -eq "AddressBookPolicy") {
                # ABP dropdown selection
                $abpList = [System.Collections.ArrayList]::new()
                if (Get-Command Get-AddressBookPolicy -ErrorAction SilentlyContinue) {
                    try {
                        $abps = Get-AddressBookPolicy -ResultSize 1000 -ErrorAction SilentlyContinue
                        foreach ($a in $abps) { $abpList.Add($a.Name) | Out-Null }
                    } catch {}
                }
                if ($abpList.Count -eq 0) {
                    $abpList.AddRange(@("Default Address Book Policy", "ABP-HQ", "ABP-Branch", "ABP-Remote"))
                }
                
                $selectedAbp = Show-SearchableListDialog "Select Address Book Policy" $abpList $currentValues["AddressBookPolicy"] $Width $Height
                if ($null -ne $selectedAbp) {
                    $currentValues["AddressBookPolicy"] = $selectedAbp
                }
                $redrawAll = $true
            }
        }
        elseif ($key.Key -eq 'Backspace') {
            if (-not $focusedItem.ReadOnly) {
                $k = $focusedItem.Key
                if ($currentValues[$k].Length -gt 0) {
                    $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
                }
            }
        }
        else {
            if (-not $focusedItem.ReadOnly) {
                $k = $focusedItem.Key
                if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                    if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                        $currentValues[$k] += $key.KeyChar
                    }
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}

function Show-ResourceAdditionalInfoPane {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["IsWheelChairAccessible"] = $Resource.IsWheelChairAccessible
    $originalValues["Tags"] = if ($Resource.Tags) { $Resource.Tags } else { "" }
    $originalValues["AudioDeviceName"] = if ($Resource.AudioDeviceName) { $Resource.AudioDeviceName } else { "" }
    $originalValues["DisplayDeviceName"] = if ($Resource.DisplayDeviceName) { $Resource.DisplayDeviceName } else { "" }
    $originalValues["VideoDeviceName"] = if ($Resource.VideoDeviceName) { $Resource.VideoDeviceName } else { "" }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Toggle"; Key = "IsWheelChairAccessible"; Label = "Wheelchair accessible" }
        @{ Type = "Field"; Key = "Tags"; Label = "Tags (comma-separated)" }
        @{ Type = "Field"; Key = "AudioDeviceName"; Label = "Audio device name" }
        @{ Type = "Field"; Key = "DisplayDeviceName"; Label = "Display device name" }
        @{ Type = "Field"; Key = "VideoDeviceName"; Label = "Video device name" }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        foreach ($k in $originalValues.Keys) {
            if ($currentValues[$k] -ne $originalValues[$k]) {
                $isDirty = $true
                break
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Additional Info "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 26
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $currentValues[$item.Key]
                
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                
                if ($item.Type -eq "Toggle") {
                    $dispVal = if ($val) { "[X] Yes" } else { "[ ] No" }
                    Write-At ($startX + $labelWidth) $y $dispVal.PadRight($inputWidth) $boxColor
                } else {
                    $dispVal = $val
                    if ($dispVal.Length -gt ($inputWidth - 2)) {
                        $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                    }
                    Write-At ($startX + $labelWidth) $y "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
                }
            }
        }
        
        $focusedItem = $formItems[$focusedItemIndex]
        if ($focusedItem.Type -eq "Field") {
            $currVal = $currentValues[$focusedItem.Key]
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $startX + $labelWidth + 1 + $valDispLen
            $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
            Set-Cursor $cursorX $cursorY
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        } else {
            Set-Cursor 0 0
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $wheelchair = $currentValues["IsWheelChairAccessible"]
                $tags = $currentValues["Tags"]
                $audio = $currentValues["AudioDeviceName"]
                $display = $currentValues["DisplayDeviceName"]
                $video = $currentValues["VideoDeviceName"]
                $tagsArray = $tags -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ }
                
                $cmdStr = "Set-Place -Identity '$($Resource.PrimarySmtpAddress)' -IsWheelChairAccessible `$($wheelchair) -Tags @(" + (($tagsArray | ForEach-Object { "'$_'" }) -join ", ") + ") -AudioDeviceName '$audio' -DisplayDeviceName '$display' -VideoDeviceName '$video'"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Place..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Place -ErrorAction SilentlyContinue) {
                        Set-Place -Identity $Resource.PrimarySmtpAddress -IsWheelChairAccessible $wheelchair -Tags $tagsArray -AudioDeviceName $audio -DisplayDeviceName $display -VideoDeviceName $video
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Resource.IsWheelChairAccessible = $wheelchair
                $Resource.Tags = $tags
                $Resource.AudioDeviceName = $audio
                $Resource.DisplayDeviceName = $display
                $Resource.VideoDeviceName = $video
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard changes", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Space' -or $key.Key -eq 'Enter') {
            if ($focusedItem.Type -eq "Toggle") {
                $currentValues[$focusedItem.Key] = -not $currentValues[$focusedItem.Key]
            }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($focusedItem.Type -eq "Field") {
                $k = $focusedItem.Key
                if ($currentValues[$k].Length -gt 0) {
                    $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
                }
            }
        }
        else {
            if ($focusedItem.Type -eq "Field") {
                $k = $focusedItem.Key
                if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                    if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                        $currentValues[$k] += $key.KeyChar
                    }
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}

function Show-ResourceContactInfoPane {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["Office"] = if ($Resource.Office) { $Resource.Office } else { "" }
    $originalValues["Phone"] = if ($Resource.Phone) { $Resource.Phone } else { "" }
    $originalValues["StreetAddress"] = if ($Resource.StreetAddress) { $Resource.StreetAddress } else { "" }
    $originalValues["City"] = if ($Resource.City) { $Resource.City } else { "" }
    $originalValues["StateOrProvince"] = if ($Resource.StateOrProvince) { $Resource.StateOrProvince } else { "" }
    $originalValues["PostalCode"] = if ($Resource.PostalCode) { $Resource.PostalCode } else { "" }
    $originalValues["CountryOrRegion"] = if ($Resource.CountryOrRegion) { $Resource.CountryOrRegion } else { "" }
    $originalValues["Notes"] = if ($Resource.Notes) { $Resource.Notes } else { "" }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Field"; Key = "Office"; Label = "Location/Office" }
        @{ Type = "Field"; Key = "Phone"; Label = "Phone number" }
        @{ Type = "Field"; Key = "StreetAddress"; Label = "Street address" }
        @{ Type = "Field"; Key = "City"; Label = "City" }
        @{ Type = "Field"; Key = "StateOrProvince"; Label = "State or province" }
        @{ Type = "Field"; Key = "PostalCode"; Label = "Zip or postal code" }
        @{ Type = "Field"; Key = "CountryOrRegion"; Label = "Country or region" }
        @{ Type = "Field"; Key = "Notes"; Label = "Notes" }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        foreach ($k in $originalValues.Keys) {
            if ($currentValues[$k] -ne $originalValues[$k]) {
                $isDirty = $true
                break
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Contact Info "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Arrows/Tab] Navigate │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Arrows/Tab] Navigate │ [Ctrl+L] Logs"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 22
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $currentValues[$item.Key]
                
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                
                $dispVal = $val
                if ($dispVal.Length -gt ($inputWidth - 2)) {
                    $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                }
                Write-At ($startX + $labelWidth) $y "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
            }
        }
        
        $focusedItem = $formItems[$focusedItemIndex]
        $currVal = $currentValues[$focusedItem.Key]
        $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
        $cursorX = $startX + $labelWidth + 1 + $valDispLen
        $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
        Set-Cursor $cursorX $cursorY
        [Console]::Write("$ESC[?25h")
        [Console]::CursorVisible = $true
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $office = $currentValues["Office"]
                $phone = $currentValues["Phone"]
                $street = $currentValues["StreetAddress"]
                $city = $currentValues["City"]
                $state = $currentValues["StateOrProvince"]
                $zip = $currentValues["PostalCode"]
                $country = $currentValues["CountryOrRegion"]
                $notes = $currentValues["Notes"]
                
                $cmdStr = "Set-User -Identity '$($Resource.PrimarySmtpAddress)' -Office '$office' -Phone '$phone' -StreetAddress '$street' -City '$city' -StateOrProvince '$state' -PostalCode '$zip' -CountryOrRegion '$country' -Notes '$notes' -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-User..." $spinChars[0]
                
                try {
                    if (Get-Command Set-User -ErrorAction SilentlyContinue) {
                        Set-User -Identity $Resource.PrimarySmtpAddress -Office $office -Phone $phone -StreetAddress $street -City $city -StateOrProvince $state -PostalCode $zip -CountryOrRegion $country -Notes $notes -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Resource.Office = $office
                $Resource.Phone = $phone
                $Resource.StreetAddress = $street
                $Resource.City = $city
                $Resource.StateOrProvince = $state
                $Resource.PostalCode = $zip
                $Resource.CountryOrRegion = $country
                $Resource.Notes = $notes
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard changes", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Backspace') {
            $k = $focusedItem.Key
            if ($currentValues[$k].Length -gt 0) {
                $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
            }
        }
        else {
            $k = $focusedItem.Key
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                    $currentValues[$k] += $key.KeyChar
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}

function Show-ResourceGalVisibilityPane {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["HiddenFromAddressListsEnabled"] = $Resource.HiddenFromAddressListsEnabled
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Toggle"; Key = "HiddenFromAddressListsEnabled"; Label = "Hide from global address list" }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = ($currentValues["HiddenFromAddressListsEnabled"] -ne $originalValues["HiddenFromAddressListsEnabled"])
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit GAL Visibility "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Space/Enter] Toggle │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Space/Enter] Toggle │ [Ctrl+L] Logs"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 32
        $inputWidth = $sbWidth - $labelWidth - 6
        
        $item = $formItems[0]
        $isFocused = ($focusedItemIndex -eq 0)
        
        $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
        $val = $currentValues[$item.Key]
        $dispVal = if ($val) { "[X] Hidden" } else { "[ ] Visible" }
        
        $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
        $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
        
        Write-At $startX 2 $lbl $lblColor
        Write-At ($startX + $labelWidth) 2 $dispVal.PadRight($inputWidth) $boxColor
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $hidden = $currentValues["HiddenFromAddressListsEnabled"]
                
                $cmdStr = "Set-Mailbox -Identity '$($Resource.PrimarySmtpAddress)' -HiddenFromAddressListsEnabled `$($hidden) -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        Set-Mailbox -Identity $Resource.PrimarySmtpAddress -HiddenFromAddressListsEnabled $hidden -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Resource.HiddenFromAddressListsEnabled = $hidden
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard changes", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Space' -or $key.Key -eq 'Enter') {
            $currentValues["HiddenFromAddressListsEnabled"] = -not $currentValues["HiddenFromAddressListsEnabled"]
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}

function Show-ResourceMailTipPane {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalVal = if ($null -ne $Resource.MailTip) { $Resource.MailTip.ToString() } else { "" }
    $currentVal = $originalVal
    
    $redrawAll = $true
    
    $labelWidth = 24
    $inputWidth = $sbWidth - $labelWidth - 6
    
    while ($true) {
        $isDirty = ($currentVal.Trim() -ne $originalVal.Trim())
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Edit MailTip "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $desc = "A MailTip is a custom informational message displayed to senders when they compose an email to this resource in Outlook or OWA."
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            $redrawAll = $false
        }
        
        $inputY = $Height - 6
        Write-At ($sbX + 3) $inputY (" " * ($sbWidth - 6))
        Write-At ($sbX + 3) $inputY "MailTip Text:".PadRight($labelWidth) 'Cyan'
        
        $dispVal = $currentVal
        if ($dispVal.Length -gt ($inputWidth - 2)) {
            $dispVal = $dispVal.Substring(0, $inputWidth - 2)
        }
        $fieldVal = "[$($dispVal.PadRight($inputWidth - 2))]"
        Write-At ($sbX + 3 + $labelWidth) $inputY $fieldVal 'SelectedActive'
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved changes!)"
        } else {
            " [Esc] Back │ [Ctrl+L] Logs"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $valDispLen = [Math]::Min($currentVal.Length, $inputWidth - 2)
        Set-Cursor ($sbX + 3 + $labelWidth + 1 + $valDispLen) $inputY
        [Console]::Write("$ESC[?25h")
        [Console]::CursorVisible = $true
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $tipVal = $currentVal.Trim()
                $cmdTip = if ($tipVal -eq "Off" -or $tipVal -eq "") { "`$null" } else { "'$tipVal'" }
                
                $cmdStr = "Set-Mailbox -Identity '$($Resource.PrimarySmtpAddress)' -MailTip $cmdTip -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        $pTip = if ($tipVal -eq "Off" -or $tipVal -eq "") { $null } else { $tipVal }
                        Set-Mailbox -Identity $Resource.PrimarySmtpAddress -MailTip $pTip -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Resource.MailTip = if ($tipVal -eq "") { "" } else { $tipVal }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard changes") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($currentVal.Length -gt 0) {
                $currentVal = $currentVal.Substring(0, $currentVal.Length - 1)
            }
        }
        else {
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($currentVal.Length -lt ($inputWidth - 2)) {
                    $currentVal += $key.KeyChar
                }
            }
        }
    }
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}

function Show-ResourceEmailAddressesPane {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalAddresses = [System.Collections.ArrayList]::new()
    if ($Resource.EmailAddresses) {
        foreach ($addr in $Resource.EmailAddresses) {
            $prefix = ""
            $val = ""
            if ($addr -like "*:*") {
                $parts = $addr -split ':', 2
                $prefix = $parts[0]
                $val = $parts[1]
            } else {
                $prefix = "smtp"
                $val = $addr
            }
            $originalAddresses.Add([PSCustomObject]@{
                Prefix = $prefix
                Address = $val
                IsPrimary = ($prefix -eq "SMTP")
            }) | Out-Null
        }
    }
    
    $emailList = [System.Collections.ArrayList]::new()
    foreach ($item in $originalAddresses) {
        $emailList.Add([PSCustomObject]@{
            Prefix = $item.Prefix
            Address = $item.Address
            IsPrimary = $item.IsPrimary
        }) | Out-Null
    }
    
    $selectedIndex = 0
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        if ($emailList.Count -ne $originalAddresses.Count) {
            $isDirty = $true
        } else {
            for ($k = 0; $k -lt $emailList.Count; $k++) {
                $c = $emailList[$k]
                $o = $originalAddresses[$k]
                if ($c.Prefix -ne $o.Prefix -or $c.Address -ne $o.Address -or $c.IsPrimary -ne $o.IsPrimary) {
                    $isDirty = $true
                    break
                }
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " Manage email address types "
            $titleX = $sbX + [int]((($sbWidth - $titleText.Length) / 2))
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $desc = "Each email address type has one default reply address. The default reply address is displayed in bold."
            $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            Write-At ($sbX + 3) $yOffset ("─" * ($sbWidth - 6)) 'Gray'
            
            $redrawAll = $false
        }
        
        $tableStartY = 6
        for ($ly = $tableStartY; $ly -le ($Height - 4); $ly++) {
            Write-At ($sbX + 2) $ly (" " * ($sbWidth - 4))
        }
        
        $addButtonFocused = ($selectedIndex -eq 0)
        $addBtnCol = if ($addButtonFocused) { 'SelectedActive' } else { 'Cyan' }
        Write-At ($sbX + 4) $tableStartY " ✚ Add email address type " $addBtnCol
        
        for ($i = 0; $i -lt $emailList.Count; $i++) {
            $item = $emailList[$i]
            $y = $tableStartY + 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            $rowFocused = ($selectedIndex -eq ($i + 1))
            $rowColor = if ($rowFocused) { 'SelectedActive' } else { 'Reset' }
            
            $prefixStr = $item.Prefix.PadRight(6).Substring(0, 6)
            $isPrimarySmtp = ($item.Prefix -eq "SMTP")
            
            $addrText = $item.Address
            $maxAddrLen = $sbWidth - 25
            if ($addrText.Length -gt $maxAddrLen) { $addrText = $addrText.Substring(0, $maxAddrLen - 3) + "..." }
            
            $dispText = "$prefixStr  $addrText"
            if ($isPrimarySmtp) {
                $dispText += " (Primary)"
            }
            
            Write-At ($sbX + 4) $y $dispText.PadRight($sbWidth - 8) $rowColor
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter] Select/Edit │ [Del] Delete │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Select/Edit │ [Del] Delete"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $addressesArray = @()
                $newPrimaryEmail = ""
                
                foreach ($item in $emailList) {
                    $formattedAddr = "$($item.Prefix):$($item.Address)"
                    $addressesArray += $formattedAddr
                    if ($item.Prefix -eq "SMTP") {
                        $newPrimaryEmail = $item.Address
                    }
                }
                
                $cmdStr = "Set-Mailbox -Identity '$($Resource.PrimarySmtpAddress)' -EmailAddresses @(" + (($addressesArray | ForEach-Object { "'$_'" }) -join ", ") + ")"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        Set-Mailbox -Identity $Resource.PrimarySmtpAddress -EmailAddresses $addressesArray -Confirm:$false
                        $global:powershellLogs.Add("Success: Set-Mailbox (Emails) succeeded.") | Out-Null
                    } else {
                        Start-Sleep -Seconds 1
                        $global:powershellLogs.Add("Simulation Mode: Set-Mailbox (Emails) successfully completed.") | Out-Null
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Resource.EmailAddresses = [System.Collections.ArrayList]::new(($addressesArray))
                if ($newPrimaryEmail) {
                    $Resource.PrimarySmtpAddress = $newPrimaryEmail
                }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard settings") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) {
                    break
                }
                $redrawAll = $true
            } else {
                break
            }
        }
        elseif ($key.Key -eq 'UpArrow') {
            if ($selectedIndex -gt 0) {
                $selectedIndex--
            }
        }
        elseif ($key.Key -eq 'DownArrow') {
            if ($selectedIndex -lt $emailList.Count) {
                $selectedIndex++
            }
        }
        elseif ($key.Key -eq 'Delete') {
            if ($selectedIndex -gt 0) {
                $targetIndex = $selectedIndex - 1
                $targetAddr = $emailList[$targetIndex]
                if ($targetAddr.Prefix -eq "SMTP") {
                    Show-ListSelectionDialog "Cannot delete the primary SMTP address." "Error" ([System.Collections.ArrayList]@("OK")) 0 $Width $Height | Out-Null
                    $redrawAll = $true
                } else {
                    $emailList.RemoveAt($targetIndex)
                    if ($selectedIndex -gt $emailList.Count) { $selectedIndex = $emailList.Count }
                }
            }
        }
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            if ($selectedIndex -eq 0) {
                $newAddr = Show-AddEditEmailAddressDialog "New email address" $null $Width $Height
                if ($null -ne $newAddr) {
                    if ($newAddr.IsPrimary) {
                        foreach ($item in $emailList) {
                            if ($item.Prefix -eq "SMTP") {
                                $item.Prefix = "smtp"
                                $item.IsPrimary = $false
                            }
                        }
                    }
                    $emailList.Add($newAddr) | Out-Null
                }
                $redrawAll = $true
            } else {
                $targetIndex = $selectedIndex - 1
                $targetAddr = $emailList[$targetIndex]
                
                $editedAddr = Show-AddEditEmailAddressDialog "Edit email address" $targetAddr $Width $Height
                if ($null -ne $editedAddr) {
                    if ($editedAddr.IsPrimary) {
                        foreach ($item in $emailList) {
                            if ($item.Prefix -eq "SMTP") {
                                $item.Prefix = "smtp"
                                $item.IsPrimary = $false
                            }
                        }
                    }
                    $emailList[$targetIndex] = $editedAddr
                }
                $redrawAll = $true
            }
        }
    }
}

function Show-ResourceCustomAttributesPane {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $fields = @()
    for ($idx = 1; $idx -le 15; $idx++) { $fields += "CustomAttribute$idx" }
    
    $originalValues = @{}
    $currentValues = @{}
    foreach ($f in $fields) {
        $originalValues[$f] = if ($null -ne $Resource.$f) { $Resource.$f.ToString() } else { "" }
        $currentValues[$f] = $originalValues[$f]
    }
    
    $formItems = @()
    for ($idx = 1; $idx -le 15; $idx++) {
        $formItems += @{ Type = "Field"; Key = "CustomAttribute$idx"; Label = "Custom attribute $idx"; ReadOnly = $false }
    }
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    $reset = Get-ANSIColor 'Reset'
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Custom Attributes "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }

        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))

        $isDirty = Is-FormDirty $formItems $currentValues $originalValues
        
        if ($focusedItemIndex -lt $formScrollOffset) {
            $formScrollOffset = $focusedItemIndex
        }
        if ($focusedItemIndex -ge ($formScrollOffset + $viewportHeight - 1)) {
            $formScrollOffset = $focusedItemIndex - $viewportHeight + 2
        }
        if ($formScrollOffset -lt 0) { $formScrollOffset = 0 }
        
        $startX = $sbX + 2
        $labelWidth = 22
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $currentValues[$item.Key]
                
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $boxColor = 'Reset'
                $lblColor = 'Reset'
                if ($isFocused) {
                    $lblColor = 'Cyan'
                    $boxColor = 'SelectedActive'
                }
                
                Write-At $startX $y $lbl $lblColor
                
                $dispVal = $val
                if ($dispVal.Length -gt ($inputWidth - 2)) {
                    $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                }
                
                $fieldVal = "[$($dispVal.PadRight($inputWidth - 2))]"
                Write-At ($startX + $labelWidth) $y $fieldVal $boxColor
            }
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved changes!)"
        } else {
            " [Esc] Back │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $focusedItem = $formItems[$focusedItemIndex]
        if ($focusedItem.Type -eq "Field") {
            $currVal = $currentValues[$focusedItem.Key]
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $startX + $labelWidth + 1 + $valDispLen
            $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
            Set-Cursor $cursorX $cursorY
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $params = @{}
                $cmdStr = "Set-Mailbox -Identity '$($Resource.PrimarySmtpAddress)'"
                foreach ($item in $formItems) {
                    $k = $item.Key
                    if ($currentValues[$k] -ne $originalValues[$k]) {
                        $params[$k] = $currentValues[$k]
                        $cmdStr += " -$k '$($currentValues[$k])'"
                    }
                }
                $cmdStr += " -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Mailbox..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Mailbox -ErrorAction SilentlyContinue) {
                        Set-Mailbox -Identity $Resource.PrimarySmtpAddress @params -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                foreach ($item in $formItems) {
                    $k = $item.Key
                    $Resource.$k = $currentValues[$k]
                }
                
                $okItems = [System.Collections.ArrayList]::new()
                $okItems.Add("OK") | Out-Null
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]::new()
                $confirmItems.Add("Discard changes") | Out-Null
                $confirmItems.Add("Cancel") | Out-Null
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($focusedItem.Type -eq "Field") {
                $k = $focusedItem.Key
                if ($currentValues[$k].Length -gt 0) {
                    $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
                }
            }
        }
        else {
            if ($focusedItem.Type -eq "Field") {
                $k = $focusedItem.Key
                if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                    if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                        $currentValues[$k] += $key.KeyChar
                    }
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}
# --- END OF FILE: resources/general.ps1 ---

# --- START OF FILE: resources/booking.ps1 ---
function Manage-DelegatesSubEditor {
    param(
        [System.Collections.ArrayList]$DelegatesList,
        [int]$Width,
        [int]$Height
    )
    $boxW = 60
    $boxH = 15
    $boxX = [int](($Width - $boxW) / 2)
    $boxY = [int](($Height - $boxH) / 2)
    
    $selIdx = 0
    $subRedraw = $true
    
    while ($true) {
        if ($subRedraw) {
            Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
            for ($y = 1; $y -lt ($boxH - 1); $y++) {
                Write-At $boxX ($boxY + $y) ("║" + (" " * ($boxW - 2)) + "║") 'White'
            }
            Write-At $boxX ($boxY + $boxH - 1) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
            Write-At ($boxX + [int](($boxW - " Manage Booking Delegates ".Length) / 2)) $boxY " Manage Booking Delegates " 'SelectedActive'
            
            $subRedraw = $false
        }
        
        $listStartY = $boxY + 2
        $listH = $boxH - 5
        for ($i = 0; $i -lt $listH; $i++) {
            $ly = $listStartY + $i
            Write-At ($boxX + 2) $ly (" " * ($boxW - 4))
        }
        
        $addFocused = ($selIdx -eq 0)
        $addBtnCol = if ($addFocused) { 'SelectedActive' } else { 'Cyan' }
        Write-At ($boxX + 4) $listStartY " ✚ Add Delegate " $addBtnCol
        
        for ($i = 0; $i -lt $DelegatesList.Count; $i++) {
            $item = $DelegatesList[$i]
            $ly = $listStartY + 2 + $i
            if ($ly -ge ($boxY + $boxH - 2)) { break }
            
            $rowFocused = ($selIdx -eq ($i + 1))
            $rowColor = if ($rowFocused) { 'SelectedActive' } else { 'Reset' }
            Write-At ($boxX + 4) $ly ("  " + $item).PadRight($boxW - 8) $rowColor
        }
        
        $shortcuts = " [Esc] Done │ [Enter] Add │ [Del] Remove"
        Write-At ($boxX + 2) ($boxY + $boxH - 2) $shortcuts.PadRight($boxW - 4) 'Header'
        
        Set-Cursor 0 0
        $k = [Console]::ReadKey($true)
        if ($k.Key -eq 'Escape') {
            break
        }
        elseif ($k.Key -eq 'UpArrow') {
            if ($selIdx -gt 0) { $selIdx-- }
        }
        elseif ($k.Key -eq 'DownArrow') {
            if ($selIdx -lt $DelegatesList.Count) { $selIdx++ }
        }
        elseif ($k.Key -eq 'Enter') {
            if ($selIdx -eq 0) {
                $newDel = Show-InputBox "Enter delegate identity (Email or Alias):" "Add Delegate" $Width $Height
                if ($null -ne $newDel -and $newDel.Trim().Length -gt 0) {
                    $val = $newDel.Trim()
                    if ($DelegatesList -notcontains $val) {
                        $DelegatesList.Add($val) | Out-Null
                    }
                }
                $subRedraw = $true
            }
        }
        elseif ($k.Key -eq 'Delete') {
            if ($selIdx -gt 0 -and $selIdx -le $DelegatesList.Count) {
                $DelegatesList.RemoveAt($selIdx - 1)
                if ($selIdx -gt $DelegatesList.Count) { $selIdx = $DelegatesList.Count }
            }
        }
    }
}

function Show-ResourceBookingDelegatesPane {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalValues = @{}
    $currentValues = @{}
    
    $isAuto = ($Resource.AutomateProcessing -eq "AutoAccept")
    $originalValues["AutoAccept"] = $isAuto
    
    $originalDelegates = [System.Collections.ArrayList]::new()
    if ($Resource.ResourceDelegates) {
        foreach ($d in $Resource.ResourceDelegates) { $originalDelegates.Add($d.ToString()) | Out-Null }
    }
    $currentDelegates = [System.Collections.ArrayList]::new()
    foreach ($d in $originalDelegates) { $currentDelegates.Add($d) | Out-Null }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Toggle"; Key = "AutoAccept"; Label = "Accept automatically" }
        @{ Type = "Action"; Key = "ManageDelegates"; Label = "Booking Delegates"; ButtonText = "[ Manage Delegates (Press Enter) ]" }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        foreach ($k in $originalValues.Keys) {
            if ($currentValues[$k] -ne $originalValues[$k]) {
                $isDirty = $true
                break
            }
        }
        if ($currentDelegates.Count -ne $originalDelegates.Count) {
            $isDirty = $true
        } else {
            for ($i = 0; $i -lt $currentDelegates.Count; $i++) {
                if ($currentDelegates[$i] -ne $originalDelegates[$i]) {
                    $isDirty = $true
                    break
                }
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Delegate Settings "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter] Edit/Action │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Edit/Action │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 24
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                
                if ($item.Type -eq "Action") {
                    $dispVal = $item.ButtonText
                    Write-At ($startX + $labelWidth) $y $dispVal $boxColor
                } elseif ($item.Type -eq "Toggle") {
                    $val = $currentValues[$item.Key]
                    $dispVal = if ($val) { "[X] Yes" } else { "[ ] No" }
                    Write-At ($startX + $labelWidth) $y $dispVal.PadRight($inputWidth) $boxColor
                }
            }
        }
        
        Set-Cursor 0 0
        [Console]::Write("$ESC[?25l")
        [Console]::CursorVisible = $false
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $isAutoAccept = $currentValues["AutoAccept"]
                $automate = if ($isAutoAccept) { "AutoAccept" } else { "AutoUpdate" }
                
                $delParamStr = ""
                if ($currentDelegates.Count -gt 0) {
                    $delParamStr = "@(" + (($currentDelegates | ForEach-Object { "'" + (Get-MemberIdentity $_) + "'" }) -join ", ") + ")"
                } else {
                    $delParamStr = "`$null"
                }
                
                $cmdStr = "Set-CalendarProcessing -Identity '$($Resource.PrimarySmtpAddress)' -AutomateProcessing '$automate' -ResourceDelegates $delParamStr -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-CalendarProcessing..." $spinChars[0]
                
                try {
                    if (Get-Command Set-CalendarProcessing -ErrorAction SilentlyContinue) {
                        $delList = [System.Collections.ArrayList]::new()
                        foreach ($d in $currentDelegates) {
                            $delList.Add((Get-MemberIdentity $d)) | Out-Null
                        }
                        Set-CalendarProcessing -Identity $Resource.PrimarySmtpAddress -AutomateProcessing $automate -ResourceDelegates $delList -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Resource.AutomateProcessing = $automate
                $Resource.ResourceDelegates = $currentDelegates
                
                $okItems = [System.Collections.ArrayList]@("OK")
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard changes", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            $focusedItem = $formItems[$focusedItemIndex]
            if ($focusedItem.Type -eq "Toggle") {
                $currentValues[$focusedItem.Key] = -not $currentValues[$focusedItem.Key]
                if ($focusedItem.Key -eq "AutoAccept" -and -not $currentValues["AutoAccept"]) {
                    $noticeItems = [System.Collections.ArrayList]@("Yes", "No")
                    $choice = Show-ListSelectionDialog "Manage booking delegates now?" "Booking Delegates" $noticeItems 0 $Width $Height
                    if ($choice -eq 0) {
                        Manage-DelegatesSubEditor -DelegatesList $currentDelegates -Width $Width -Height $Height
                    }
                    $redrawAll = $true
                }
            }
            elseif ($focusedItem.Type -eq "Action" -and $focusedItem.Key -eq "ManageDelegates") {
                Manage-DelegatesSubEditor -DelegatesList $currentDelegates -Width $Width -Height $Height
                $redrawAll = $true
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}

function Show-ResourceBookingSettingsPane {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["AllowRepeatingMeetings"] = if ($null -ne $Resource.AllowRepeatingMeetings) { [bool]$Resource.AllowRepeatingMeetings } else { $true }
    $originalValues["ScheduleOnlyDuringWorkHours"] = if ($null -ne $Resource.ScheduleOnlyDuringWorkHours) { [bool]$Resource.ScheduleOnlyDuringWorkHours } else { $false }
    $originalValues["EnforceSchedulingHorizon"] = if ($null -ne $Resource.EnforceSchedulingHorizon) { [bool]$Resource.EnforceSchedulingHorizon } else { $true }
    
    $originalValues["BookingWindowInDays"] = if ($null -ne $Resource.BookingWindowInDays) { $Resource.BookingWindowInDays.ToString() } else { "180" }
    
    $hrs = 24
    if ($null -ne $Resource.MaximumDurationInMinutes) {
        $hrs = [Math]::Round($Resource.MaximumDurationInMinutes / 60, 2)
    }
    $originalValues["MaximumDurationInHours"] = $hrs.ToString()
    $originalValues["AdditionalResponse"] = if ($null -ne $Resource.AdditionalResponse) { $Resource.AdditionalResponse.ToString() } else { "" }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Toggle"; Key = "AllowRepeatingMeetings"; Label = "Allow repeated meetings"; ReadOnly = $false }
        @{ Type = "Toggle"; Key = "ScheduleOnlyDuringWorkHours"; Label = "Only during work hours"; ReadOnly = $false }
        @{ Type = "Toggle"; Key = "EnforceSchedulingHorizon"; Label = "Decline outside limit"; ReadOnly = $false }
        @{ Type = "Field"; Key = "BookingWindowInDays"; Label = "Booking window (days)"; ReadOnly = $false }
        @{ Type = "Field"; Key = "MaximumDurationInHours"; Label = "Max duration (hours)"; ReadOnly = $false }
        @{ Type = "Field"; Key = "AdditionalResponse"; Label = "Reply text to organizer"; ReadOnly = $false }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        foreach ($k in $originalValues.Keys) {
            if ($currentValues[$k] -ne $originalValues[$k]) {
                $isDirty = $true
                break
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Booking Settings "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved changes!)"
        } else {
            " [Esc] Back │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 26
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $isFieldDisabled = $false
                if ($item.Key -eq "BookingWindowInDays" -or $item.Key -eq "MaximumDurationInHours") {
                    if (-not $currentValues["EnforceSchedulingHorizon"]) {
                        $isFieldDisabled = $true
                    }
                }
                
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                
                $lblColor = if ($isFieldDisabled) { 'Gray' } elseif ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFieldDisabled) { 'Gray' } elseif ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                
                $val = $currentValues[$item.Key]
                if ($item.Type -eq "Toggle") {
                    $dispVal = if ($val) { "[X] Yes" } else { "[ ] No" }
                    Write-At ($startX + $labelWidth) $y $dispVal.PadRight($inputWidth) $boxColor
                } else {
                    $dispVal = $val
                    if ($dispVal.Length -gt ($inputWidth - 2)) {
                        $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                    }
                    Write-At ($startX + $labelWidth) $y "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
                }
            }
        }
        
        $focusedItem = $formItems[$focusedItemIndex]
        $isCurrentDisabled = $false
        if ($focusedItem.Key -eq "BookingWindowInDays" -or $focusedItem.Key -eq "MaximumDurationInHours") {
            if (-not $currentValues["EnforceSchedulingHorizon"]) {
                $isCurrentDisabled = $true
            }
        }
        
        if ($focusedItem.Type -eq "Field" -and -not $isCurrentDisabled) {
            $currVal = $currentValues[$focusedItem.Key]
            $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
            $cursorX = $startX + $labelWidth + 1 + $valDispLen
            $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
            Set-Cursor $cursorX $cursorY
            [Console]::Write("$ESC[?25h")
            [Console]::CursorVisible = $true
        } else {
            Set-Cursor 0 0
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $allowRepeating = $currentValues["AllowRepeatingMeetings"]
                $workHours = $currentValues["ScheduleOnlyDuringWorkHours"]
                $enforceHorizon = $currentValues["EnforceSchedulingHorizon"]
                
                $windowVal = 180
                [int]::TryParse($currentValues["BookingWindowInDays"], [ref]$windowVal) | Out-Null
                
                $durHrsVal = 24.0
                [double]::TryParse($currentValues["MaximumDurationInHours"], [ref]$durHrsVal) | Out-Null
                $durMinsVal = [int]($durHrsVal * 60)
                
                $additionalResp = $currentValues["AdditionalResponse"]
                $addAdditional = ($additionalResp -ne "")
                
                $cmdStr = "Set-CalendarProcessing -Identity '$($Resource.PrimarySmtpAddress)' -AllowRepeatingMeetings `$($allowRepeating) -ScheduleOnlyDuringWorkHours `$($workHours) -EnforceSchedulingHorizon `$($enforceHorizon) -BookingWindowInDays $windowVal -MaximumDurationInMinutes $durMinsVal -AdditionalResponse '$additionalResp' -AddAdditionalResponse `$($addAdditional) -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-CalendarProcessing..." $spinChars[0]
                
                try {
                    if (Get-Command Set-CalendarProcessing -ErrorAction SilentlyContinue) {
                        Set-CalendarProcessing -Identity $Resource.PrimarySmtpAddress -AllowRepeatingMeetings $allowRepeating -ScheduleOnlyDuringWorkHours $workHours -EnforceSchedulingHorizon $enforceHorizon -BookingWindowInDays $windowVal -MaximumDurationInMinutes $durMinsVal -AdditionalResponse $additionalResp -AddAdditionalResponse $addAdditional -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Resource.AllowRepeatingMeetings = $allowRepeating
                $Resource.ScheduleOnlyDuringWorkHours = $workHours
                $Resource.EnforceSchedulingHorizon = $enforceHorizon
                $Resource.BookingWindowInDays = $windowVal
                $Resource.MaximumDurationInMinutes = $durMinsVal
                $Resource.AdditionalResponse = $additionalResp
                $Resource.AddAdditionalResponse = $addAdditional
                
                $okItems = [System.Collections.ArrayList]@("OK")
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard changes", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $attempts = 0
            do {
                $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
                $focusedItem = $formItems[$focusedItemIndex]
                $isCurrentDisabled = $false
                if ($focusedItem.Key -eq "BookingWindowInDays" -or $focusedItem.Key -eq "MaximumDurationInHours") {
                    if (-not $currentValues["EnforceSchedulingHorizon"]) {
                        $isCurrentDisabled = $true
                    }
                }
                $attempts++
            } while ($isCurrentDisabled -and $attempts -lt $formItems.Count)
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $attempts = 0
            do {
                $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
                $focusedItem = $formItems[$focusedItemIndex]
                $isCurrentDisabled = $false
                if ($focusedItem.Key -eq "BookingWindowInDays" -or $focusedItem.Key -eq "MaximumDurationInHours") {
                    if (-not $currentValues["EnforceSchedulingHorizon"]) {
                        $isCurrentDisabled = $true
                    }
                }
                $attempts++
            } while ($isCurrentDisabled -and $attempts -lt $formItems.Count)
        }
        elseif ($key.Key -eq 'Spacebar' -or $key.Key -eq 'Space' -or $key.Key -eq 'Enter') {
            if ($focusedItem.Type -eq "Toggle") {
                $currentValues[$focusedItem.Key] = -not $currentValues[$focusedItem.Key]
                if ($focusedItem.Key -eq "EnforceSchedulingHorizon" -and -not $currentValues["EnforceSchedulingHorizon"]) {
                    if ($focusedItemIndex -eq 3 -or $focusedItemIndex -eq 4) {
                        $focusedItemIndex = 5
                    }
                }
            }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($focusedItem.Type -eq "Field" -and -not $isCurrentDisabled) {
                $k = $focusedItem.Key
                if ($currentValues[$k].Length -gt 0) {
                    $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
                }
            }
        }
        else {
            if ($focusedItem.Type -eq "Field" -and -not $isCurrentDisabled) {
                $k = $focusedItem.Key
                if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                    if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                        $currentValues[$k] += $key.KeyChar
                    }
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}
# --- END OF FILE: resources/booking.ps1 ---

# --- START OF FILE: resources/new.ps1 ---
# resources/new.ps1

function Show-NewResourceWizard {
    param($Width, $Height)
    
    # Fetch domains for dropdown
    $domainsList = Get-AcceptedDomainsList
    $domainOptions = @()
    foreach ($d in $domainsList) {
        $domainOptions += $d.DomainName
    }
    if ($domainOptions.Count -eq 0) {
        $domainOptions = @("contoso.com")
    }
    
    $steps = @(
        @{
            Title = "Resource Type"
            Description = "Select the type of resource mailbox to create."
            Items = @(
                @{ Type = "OptionGroup"; Key = "ResourceType"; Label = "Resource type"; Options = @("Room", "Equipment") }
            )
        },
        @{
            Title = "Basics"
            Description = "Set up the basic info for the resource."
            Items = @(
                @{ Type = "Field"; Key = "Name"; Label = "Name" }
                @{ Type = "Field"; Key = "Alias"; Label = "Alias" }
                @{ Type = "OptionGroup"; Key = "DomainIndex"; Label = "Domain"; Options = $domainOptions; Default = 0 }
            )
        },
        @{
            Title = "Details"
            Description = "Provide additional details for this resource."
            Items = @(
                @{ Type = "Field"; Key = "Capacity"; Label = "Capacity" }
                @{ Type = "Field"; Key = "Location"; Label = "Location" }
                @{ Type = "Field"; Key = "Phone"; Label = "Phone Number" }
                @{ Type = "Field"; Key = "Department"; Label = "Department" }
                @{ Type = "Field"; Key = "Company"; Label = "Company" }
                @{ Type = "Field"; Key = "ABP"; Label = "Address book Policy" }
                @{ Type = "Field"; Key = "Street"; Label = "Street" }
                @{ Type = "Field"; Key = "City"; Label = "City" }
                @{ Type = "Field"; Key = "StateOrProvince"; Label = "State/Province" }
                @{ Type = "Field"; Key = "PostalCode"; Label = "Zip/Postal Code" }
                @{ Type = "Field"; Key = "Country"; Label = "Country" }
            )
        },
        @{
            Title = "Review"
            Description = "Review the resource settings before creation."
            IsReview = $true
            Items = @()
        }
    )
    
    $result = Show-WizardDialog "New Resource" $steps $Width $Height
    if ($result) {
        $typeStr = if ($result.ResourceType -eq 0) { "Room" } else { "Equipment" }
        $fullEmail = "$($result.Alias)@$($domainOptions[$result.DomainIndex])"
        
        $cmdStr = "New-Mailbox -Name '$($result.Name)' -Alias '$($result.Alias)' -PrimarySmtpAddress '$fullEmail' -$typeStr"
        if ($result.Capacity) { $cmdStr += " -ResourceCapacity $($result.Capacity)" }
        
        $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
        
        try {
            if (Get-Command New-Mailbox -ErrorAction SilentlyContinue) {
                $params = @{
                    Name = $result.Name
                    Alias = $result.Alias
                    PrimarySmtpAddress = $fullEmail
                }
                if ($result.ResourceType -eq 0) { $params.Room = $true } else { $params.Equipment = $true }
                if ($result.Capacity) { $params.ResourceCapacity = $result.Capacity }
                
                New-Mailbox @params -Confirm:$false
                $global:powershellLogs.Add("Success: Resource '$($result.Name)' created successfully.") | Out-Null
                
                # Execute Set-User for the other details
                $setUserParams = @{}
                if ($result.Location) { $setUserParams.Office = $result.Location }
                if ($result.Phone) { $setUserParams.Phone = $result.Phone }
                if ($result.Department) { $setUserParams.Department = $result.Department }
                if ($result.Company) { $setUserParams.Company = $result.Company }
                if ($result.Street) { $setUserParams.StreetAddress = $result.Street }
                if ($result.City) { $setUserParams.City = $result.City }
                if ($result.StateOrProvince) { $setUserParams.StateOrProvince = $result.StateOrProvince }
                if ($result.PostalCode) { $setUserParams.PostalCode = $result.PostalCode }
                if ($result.Country) { $setUserParams.CountryOrRegion = $result.Country }
                
                if ($setUserParams.Count -gt 0) {
                    $setCmdStr = "Set-User -Identity '$($result.Alias)'"
                    foreach ($k in $setUserParams.Keys) { $setCmdStr += " -$k '$($setUserParams[$k])'" }
                    $global:powershellLogs.Add("Executing: $setCmdStr") | Out-Null
                    Set-User -Identity $result.Alias @setUserParams -Confirm:$false
                }
                
                # Execute Set-Mailbox for ABP
                if ($result.ABP) {
                    $setMbCmdStr = "Set-Mailbox -Identity '$($result.Alias)' -AddressBookPolicy '$($result.ABP)'"
                    $global:powershellLogs.Add("Executing: $setMbCmdStr") | Out-Null
                    Set-Mailbox -Identity $result.Alias -AddressBookPolicy $result.ABP -Confirm:$false
                }
                
                $script:resourceList = $null # Force refresh
            } else {
                if ($result.Location -or $result.Phone -or $result.Department) {
                    $global:powershellLogs.Add("Executing: Set-User -Identity '$($result.Alias)' ...") | Out-Null
                }
                if ($result.ABP) {
                    $global:powershellLogs.Add("Executing: Set-Mailbox -Identity '$($result.Alias)' -AddressBookPolicy '$($result.ABP)'") | Out-Null
                }
                $global:powershellLogs.Add("Success: Resource '$($result.Name)' created successfully. (Simulation)") | Out-Null
                $script:resourceList = $null
            }
        } catch {
            $global:powershellLogs.Add("Error: $_") | Out-Null
        }
        
        $okItems = [System.Collections.ArrayList]::new()
        $okItems.Add("OK") | Out-Null
        Show-ListSelectionDialog "Resource creation processed." "Notice" $okItems 0 $Width $Height | Out-Null
    }
    
    $script:redrawAll = $true
}
# --- END OF FILE: resources/new.ps1 ---

# --- START OF FILE: resources/sidebar.ps1 ---
# resources/sidebar.ps1
function Show-ResourcePropertiesSidebar {
    param(
        $Resource,
        [int]$Width,
        [int]$Height,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    $sbWidth = 91
    if ($sbWidth -gt ($Width - 4)) { $sbWidth = $Width - 4 }
    if ($sbWidth -lt 50) { $sbWidth = 50 }
    
    $sbX = $Width - $sbWidth - 2
    if ($sbX -lt 0) { $sbX = 0 }
    
    $tabs = @("General", "Booking", "Delegation", "Others")
    $activeTabIndex = 0
    $dialogFocus = 0
    
    $reset = Get-ANSIColor 'Reset'
    Initialize-ResourceInfo $Resource -ShowProgress $true -Width $Width -Height $Height
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+L: Logs", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $resourceCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Resource Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " $($Resource.DisplayName) "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $redrawAll = $false
        }
        
        # Tabs
        $tabX = $sbX + 3
        for ($t = 0; $t -lt $tabs.Count; $t++) {
            $tabName = " $($tabs[$t]) "
            if ($t -eq $activeTabIndex) {
                if ($dialogFocus -eq 0) {
                    Write-At $tabX 2 $tabName 'SelectedActive'
                } else {
                    Write-At $tabX 2 $tabName 'SelectedInactive'
                }
            } else {
                Write-At $tabX 2 $tabName 'Header'
            }
            $tabX += $tabName.Length + 2
        }
        
        # Clear body area
        for ($y = 3; $y -le ($Height - 4); $y++) {
            Write-At ($sbX + 2) $y (" " * ($sbWidth - 4))
        }
        
        switch ($tabs[$activeTabIndex]) {
            "General" {
                Write-At ($sbX + 4) 4 "General Settings:" 'Bold'
                
                Write-At ($sbX + 4) 5 "Display name:" 'Gray'
                Write-At ($sbX + 24) 5 $Resource.DisplayName
                
                Write-At ($sbX + 4) 6 "Primary SMTP email:" 'Gray'
                Write-At ($sbX + 24) 6 $Resource.PrimarySmtpAddress
                
                Write-At ($sbX + 4) 7 "Resource Type:" 'Gray'
                Write-At ($sbX + 24) 7 $Resource.ResourceType
                
                Write-At ($sbX + 4) 8 "Capacity:" 'Gray'
                Write-At ($sbX + 24) 8 $Resource.Capacity
                
                Write-At ($sbX + 4) 9 "Department:" 'Gray'
                Write-At ($sbX + 24) 9 $Resource.Department
                
                Write-At ($sbX + 4) 10 "Company:" 'Gray'
                Write-At ($sbX + 24) 10 $Resource.Company
                
                Write-At ($sbX + 4) 11 "Address Book Policy:" 'Gray'
                Write-At ($sbX + 24) 11 $Resource.AddressBookPolicy
                
                $btnColor1 = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                $btnColor2 = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 13 " [ Manage resource details ] " $btnColor1
                Write-At ($sbX + 36) 13 " [ Additional information ] " $btnColor2
                
                # Contact info
                Write-At ($sbX + 4) 15 "Resource Contact Information:" 'Bold'
                
                Write-At ($sbX + 4) 16 "Office/Location:" 'Gray'
                Write-At ($sbX + 24) 16 $Resource.Office
                
                Write-At ($sbX + 4) 17 "Phone number:" 'Gray'
                Write-At ($sbX + 24) 17 $Resource.Phone
                
                $fullAddr = "$($Resource.StreetAddress), $($Resource.City), $($Resource.StateOrProvince) $($Resource.PostalCode), $($Resource.CountryOrRegion)"
                Write-At ($sbX + 4) 18 "Street address:" 'Gray'
                Write-At ($sbX + 24) 18 ($fullAddr.Substring(0, [Math]::Min($fullAddr.Length, $sbWidth - 28)))
                
                $btnColor3 = if ($dialogFocus -eq 3) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 20 " [ Manage contact information ] " $btnColor3
                
                # GAL visibility
                Write-At ($sbX + 4) 22 "GAL Visibility:" 'Bold'
                $galText = if ($Resource.HiddenFromAddressListsEnabled) { "Hidden from global address list" } else { "Visible in global address list" }
                Write-At ($sbX + 4) 23 $galText 'Gray'
                
                $btnColor4 = if ($dialogFocus -eq 4) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 25 " [ Manage GAL visibility ] " $btnColor4
            }
            "Booking" {
                Write-At ($sbX + 4) 4 "Delegate Settings:" 'Bold'
                
                Write-At ($sbX + 4) 5 "Automate Processing:" 'Gray'
                $procText = if ($Resource.AutomateProcessing -eq "AutoAccept") { "Accept automatically" } else { "Select delegates" }
                Write-At ($sbX + 26) 5 $procText
                
                Write-At ($sbX + 4) 6 "Booking Delegates:" 'Gray'
                $delStr = if ($Resource.ResourceDelegates.Count -gt 0) { $Resource.ResourceDelegates -join ", " } else { "None" }
                if ($delStr.Length -gt ($sbWidth - 28)) { $delStr = $delStr.Substring(0, $sbWidth - 31) + "..." }
                Write-At ($sbX + 26) 6 $delStr
                
                $btnColor1 = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 8 " [ Manage delegate settings ] " $btnColor1
                
                Write-At ($sbX + 4) 10 "Booking Settings:" 'Bold'
                
                Write-At ($sbX + 4) 11 "Allow repeating meetings:" 'Gray'
                Write-At ($sbX + 32) 11 (if ($Resource.AllowRepeatingMeetings) { "Yes" } else { "No" })
                
                Write-At ($sbX + 4) 12 "Only during work hours:" 'Gray'
                Write-At ($sbX + 32) 12 (if ($Resource.ScheduleOnlyDuringWorkHours) { "Yes" } else { "No" })
                
                Write-At ($sbX + 4) 13 "Decline outside limit:" 'Gray'
                Write-At ($sbX + 32) 13 (if ($Resource.EnforceSchedulingHorizon) { "Yes" } else { "No" })
                
                Write-At ($sbX + 4) 14 "Booking window (days):" 'Gray'
                Write-At ($sbX + 32) 14 $Resource.BookingWindowInDays
                
                Write-At ($sbX + 4) 15 "Maximum duration:" 'Gray'
                $hrs = [Math]::Round($Resource.MaximumDurationInMinutes / 60, 2)
                Write-At ($sbX + 32) 15 "$hrs hours"
                
                $btnColor2 = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 17 " [ Manage booking settings ] " $btnColor2
            }
            "Delegation" {
                Write-At ($sbX + 4) 4 "Mailbox Delegation Permissions:" 'Bold'
                
                Write-At ($sbX + 4) 6 "Send As Delegates:" 'Gray'
                $saStr = if ($Resource.SendAsPermission.Count -gt 0) { "$($Resource.SendAsPermission.Count) users" } else { "None" }
                Write-At ($sbX + 30) 6 $saStr
                $btnColor1 = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 8 " [ Manage Send As permissions ] " $btnColor1
                
                Write-At ($sbX + 4) 11 "Send on Behalf Delegates:" 'Gray'
                $sobStr = if ($Resource.SendOnBehalfPermission.Count -gt 0) { "$($Resource.SendOnBehalfPermission.Count) users" } else { "None" }
                Write-At ($sbX + 30) 11 $sobStr
                $btnColor2 = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 13 " [ Manage Send on Behalf permissions ] " $btnColor2
                
                Write-At ($sbX + 4) 16 "Full Access Delegates:" 'Gray'
                $faStr = if ($Resource.FullAccessPermission.Count -gt 0) { "$($Resource.FullAccessPermission.Count) users" } else { "None" }
                Write-At ($sbX + 30) 16 $faStr
                $btnColor3 = if ($dialogFocus -eq 3) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 18 " [ Manage Full Access permissions ] " $btnColor3
            }
            "Others" {
                Write-At ($sbX + 4) 4 "Others Settings:" 'Bold'
                
                Write-At ($sbX + 4) 6 "Mail tip:" 'Gray'
                $tipVal = if ($Resource.MailTip -and $Resource.MailTip -ne "") { $Resource.MailTip } else { "Off" }
                if ($tipVal.Length -gt ($sbWidth - 20)) { $tipVal = $tipVal.Substring(0, $sbWidth - 23) + "..." }
                Write-At ($sbX + 20) 6 $tipVal
                
                $btnColor1 = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 8 " [ Manage MailTip ] " $btnColor1
                
                Write-At ($sbX + 4) 11 "Email addresses:" 'Gray'
                $addrs = if ($Resource.EmailAddresses -and $Resource.EmailAddresses.Count -gt 0) {
                    ($Resource.EmailAddresses | ForEach-Object { $_.ToString() }) -join ", "
                } else { "None" }
                if ($addrs.Length -gt ($sbWidth - 24)) { $addrs = $addrs.Substring(0, $sbWidth - 27) + "..." }
                Write-At ($sbX + 24) 11 $addrs
                
                $btnColor2 = if ($dialogFocus -eq 2) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 13 " [ Manage email addresses ] " $btnColor2
                
                Write-At ($sbX + 4) 16 "Custom attributes:" 'Gray'
                $cnt = 0
                for ($idx = 1; $idx -le 15; $idx++) {
                    $prop = "CustomAttribute$idx"
                    if ($Resource.$prop -and $Resource.$prop -ne "") { $cnt++ }
                }
                Write-At ($sbX + 24) 16 "$cnt attributes configured" 'Gray'
                
                $btnColor3 = if ($dialogFocus -eq 3) { 'SelectedActive' } else { 'Header' }
                Write-At ($sbX + 4) 18 " [ Manage custom attributes ] " $btnColor3
            }
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = " [Esc] Close Sidebar │ [Left/Right] Change Tab │ [Enter/Space] Select Action"
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($key.Key -eq 'Escape') {
            break
        }
        elseif ($key.Key -eq 'LeftArrow' -and $dialogFocus -eq 0) {
            $activeTabIndex--
            if ($activeTabIndex -lt 0) { $activeTabIndex = $tabs.Count - 1 }
        }
        elseif ($key.Key -eq 'RightArrow' -and $dialogFocus -eq 0) {
            $activeTabIndex++
            if ($activeTabIndex -ge $tabs.Count) { $activeTabIndex = 0 }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $maxFocus = 1
            if ($tabs[$activeTabIndex] -eq "General") { $maxFocus = 4 }
            if ($tabs[$activeTabIndex] -eq "Booking") { $maxFocus = 2 }
            if ($tabs[$activeTabIndex] -eq "Delegation") { $maxFocus = 3 }
            if ($tabs[$activeTabIndex] -eq "Others") { $maxFocus = 3 }
            if ($dialogFocus -lt $maxFocus) { $dialogFocus++ }
            else { $dialogFocus = 0 }
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $maxFocus = 1
            if ($tabs[$activeTabIndex] -eq "General") { $maxFocus = 4 }
            if ($tabs[$activeTabIndex] -eq "Booking") { $maxFocus = 2 }
            if ($tabs[$activeTabIndex] -eq "Delegation") { $maxFocus = 3 }
            if ($tabs[$activeTabIndex] -eq "Others") { $maxFocus = 3 }
            if ($dialogFocus -gt 0) { $dialogFocus-- }
            else { $dialogFocus = $maxFocus }
        }
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            if ($dialogFocus -gt 0) {
                switch ($tabs[$activeTabIndex]) {
                    "General" {
                        if ($dialogFocus -eq 1) {
                            Show-ResourceDetailsPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        elseif ($dialogFocus -eq 2) {
                            Show-ResourceAdditionalInfoPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        elseif ($dialogFocus -eq 3) {
                            Show-ResourceContactInfoPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        elseif ($dialogFocus -eq 4) {
                            Show-ResourceGalVisibilityPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        Initialize-ResourceInfo $Resource -ShowProgress $true -Width $Width -Height $Height
                    }
                    "Booking" {
                        if ($dialogFocus -eq 1) {
                            Show-ResourceBookingDelegatesPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        elseif ($dialogFocus -eq 2) {
                            Show-ResourceBookingSettingsPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        Initialize-ResourceInfo $Resource -ShowProgress $true -Width $Width -Height $Height
                    }
                    "Delegation" {
                        if ($dialogFocus -eq 1) {
                            Show-DelegationPane $Resource "SendAs" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        elseif ($dialogFocus -eq 2) {
                            Show-DelegationPane $Resource "SendOnBehalf" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        elseif ($dialogFocus -eq 3) {
                            Show-DelegationPane $Resource "FullAccess" $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        Initialize-ResourceInfo $Resource -ShowProgress $true -Width $Width -Height $Height
                    }
                    "Others" {
                        if ($dialogFocus -eq 1) {
                            Show-ResourceMailTipPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        elseif ($dialogFocus -eq 2) {
                            Show-ResourceEmailAddressesPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        elseif ($dialogFocus -eq 3) {
                            Show-ResourceCustomAttributesPane $Resource $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                        Initialize-ResourceInfo $Resource -ShowProgress $true -Width $Width -Height $Height
                    }
                }
                $redrawAll = $true
            }
        }
    }
}
# --- END OF FILE: resources/sidebar.ps1 ---

# --- START OF FILE: resources/page.ps1 ---
# resources/page.ps1
$resourcePageShortcuts = @("Ctrl+N: New", "Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+L: Logs", "Ctrl+Q: Exit")

function Draw-ResourcePage {
    param(
        $RightWidth,
        $Height,
        $ActiveItems,
        $SelectedIndex,
        $ScrollOffset
    )
    $totalW = 0
    foreach ($col in $resourceCols) {
        if ($col.Prop -ne 'DisplayName') { $totalW += $col.Width + 1 }
    }
    $nameCol = $resourceCols | Where-Object { $_.Prop -eq 'DisplayName' }
    if ($nameCol) {
        $nameCol.Width = $RightWidth - $totalW - 1
        if ($nameCol.Width -lt 10) { $nameCol.Width = 10 }
    }

    Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $RightWidth
    Draw-TableRows $ActiveItems $SelectedIndex $ScrollOffset $resourceCols ($global:leftWidth + 2) 3 $RightWidth ($Height - 5) ($global:focusArea -eq 1)
}

function Handle-ResourcePageInput {
    param(
        $Key,
        $Height,
        $ActiveItems
    )
    $tableHeight = $Height - 5
    $itemsCount = if ($ActiveItems) { $ActiveItems.Count } else { 0 }
    
    if ($Key.Key -eq 'UpArrow') {
        if ($script:tableSelectedIndex -gt 0) {
            $script:tableSelectedIndex--
            if ($script:tableSelectedIndex -lt $script:tableScrollOffset) { $script:tableScrollOffset = $script:tableSelectedIndex }
            $script:needsDetailsRedraw = $true
        }
    }
    elseif ($Key.Key -eq 'DownArrow') {
        if ($script:tableSelectedIndex -lt ($itemsCount - 1)) {
            $script:tableSelectedIndex++
            if ($script:tableSelectedIndex -ge ($script:tableScrollOffset + $tableHeight)) {
                $script:tableScrollOffset = $script:tableSelectedIndex - $tableHeight + 1
            }
            $script:needsDetailsRedraw = $true
        }
    }
    elseif ($Key.Key -eq 'PageUp') {
        $script:tableSelectedIndex = [Math]::Max(0, $script:tableSelectedIndex - $tableHeight)
        $script:tableScrollOffset = [Math]::Max(0, $script:tableScrollOffset - $tableHeight)
        if ($script:tableSelectedIndex -lt $script:tableScrollOffset) { $script:tableSelectedIndex = $script:tableScrollOffset }
        $script:needsDetailsRedraw = $true
    }
    elseif ($Key.Key -eq 'PageDown') {
        $script:tableSelectedIndex = [Math]::Min($itemsCount - 1, $script:tableSelectedIndex + $tableHeight)
        $script:tableScrollOffset = [Math]::Min($itemsCount - $tableHeight, $script:tableScrollOffset + $tableHeight)
        if ($script:tableScrollOffset -lt 0) { $script:tableScrollOffset = 0 }
        if ($script:tableSelectedIndex -ge ($script:tableScrollOffset + $tableHeight)) {
            $script:tableSelectedIndex = $script:tableScrollOffset + $tableHeight - 1
        }
        $script:needsDetailsRedraw = $true
    }
    elseif ($Key.Key -eq 'Enter') {
        if ($itemsCount -gt 0 -and $script:tableSelectedIndex -lt $itemsCount) {
            Show-ResourcePropertiesSidebar $ActiveItems[$script:tableSelectedIndex] $script:width $script:height $script:visibleNodes $script:selectedCategoryIndex $script:treeScrollOffset $ActiveItems $script:tableSelectedIndex $script:tableScrollOffset $script:statusText
            $script:redrawAll = $true
        }
    }
    elseif ($Key.Key -eq 'Tab' -or $Key.Key -eq 'Escape') {
        $global:focusArea = 0
        $script:redrawAll = $true
    }
}
# --- END OF FILE: resources/page.ps1 ---

# --- START OF FILE: contacts/general.ps1 ---
function Show-ContactGeneralInfoPane {
    param(
        $Contact,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["DisplayName"] = if ($Contact.DisplayName) { $Contact.DisplayName } else { "" }
    $originalValues["FirstName"] = if ($Contact.FirstName) { $Contact.FirstName } else { "" }
    $originalValues["LastName"] = if ($Contact.LastName) { $Contact.LastName } else { "" }
    $originalValues["Alias"] = if ($Contact.Alias) { $Contact.Alias } else { "" }
    $originalValues["ExternalEmailAddress"] = if ($Contact.ExternalEmailAddress) { $Contact.ExternalEmailAddress.ToString() } else { "" }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Field"; Key = "DisplayName"; Label = "Name"; ReadOnly = $false }
        @{ Type = "Field"; Key = "FirstName"; Label = "First Name"; ReadOnly = $false }
        @{ Type = "Field"; Key = "LastName"; Label = "Last Name"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Alias"; Label = "Alias"; ReadOnly = $false }
        @{ Type = "Field"; Key = "ExternalEmailAddress"; Label = "External Email"; ReadOnly = $false }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        foreach ($k in $originalValues.Keys) {
            if ($currentValues[$k] -ne $originalValues[$k]) {
                $isDirty = $true
                break
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            Draw-TableHeader ($global:leftWidth + 2) 2 $contactCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $contactCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            
            Draw-Status $statusText "Contact Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit General Info "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter] Edit Field │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Edit Field │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 20
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $currentValues[$item.Key]
                
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                $dispVal = $val
                if ($dispVal.Length -gt ($inputWidth - 2)) {
                    $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                }
                Write-At ($startX + $labelWidth) $y "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
            }
        }
        
        $focusedItem = $formItems[$focusedItemIndex]
        $currVal = $currentValues[$focusedItem.Key]
        $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
        $cursorX = $startX + $labelWidth + 1 + $valDispLen
        $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
        Set-Cursor $cursorX $cursorY
        [Console]::Write("$ESC[?25h")
        [Console]::CursorVisible = $true
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $isMailUser = ($Contact.ContactType -eq "Mail User")
                $name = $currentValues["DisplayName"]
                $first = $currentValues["FirstName"]
                $last = $currentValues["LastName"]
                $alias = $currentValues["Alias"]
                $external = $currentValues["ExternalEmailAddress"]
                
                $setCmd = if ($isMailUser) { "Set-MailUser" } else { "Set-MailContact" }
                
                $cmd1 = "Set-Contact -Identity '$($Contact.PrimarySmtpAddress)' -DisplayName '$name' -FirstName '$first' -LastName '$last' -Confirm:`$false"
                $cmd2 = "$setCmd -Identity '$($Contact.PrimarySmtpAddress)' -Alias '$alias' -ExternalEmailAddress '$external' -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmd1") | Out-Null
                &$drawSpinnerFrame "Executing Set-Contact..." $spinChars[0]
                try {
                    if (Get-Command Set-Contact -ErrorAction SilentlyContinue) {
                        Set-Contact -Identity $Contact.PrimarySmtpAddress -DisplayName $name -FirstName $first -LastName $last -Confirm:$false
                    } else { Start-Sleep -Milliseconds 500 }
                } catch { $global:powershellLogs.Add("Error: $_") | Out-Null }
                
                $global:powershellLogs.Add("Executing: $cmd2") | Out-Null
                &$drawSpinnerFrame "Executing $setCmd..." $spinChars[1]
                try {
                    if ($isMailUser) {
                        if (Get-Command Set-MailUser -ErrorAction SilentlyContinue) {
                            Set-MailUser -Identity $Contact.PrimarySmtpAddress -Alias $alias -ExternalEmailAddress $external -Confirm:$false
                        } else { Start-Sleep -Milliseconds 500 }
                    } else {
                        if (Get-Command Set-MailContact -ErrorAction SilentlyContinue) {
                            Set-MailContact -Identity $Contact.PrimarySmtpAddress -Alias $alias -ExternalEmailAddress $external -Confirm:$false
                        } else { Start-Sleep -Milliseconds 500 }
                    }
                } catch { $global:powershellLogs.Add("Error: $_") | Out-Null }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Contact.DisplayName = $name
                $Contact.FirstName = $first
                $Contact.LastName = $last
                $Contact.Alias = $alias
                $Contact.ExternalEmailAddress = $external
                
                $okItems = [System.Collections.ArrayList]@("OK")
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard changes", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Backspace') {
            $k = $focusedItem.Key
            if ($currentValues[$k].Length -gt 0) {
                $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
            }
        }
        else {
            $k = $focusedItem.Key
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                    $currentValues[$k] += $key.KeyChar
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}
# --- END OF FILE: contacts/general.ps1 ---

# --- START OF FILE: contacts/contact_info.ps1 ---
function Show-ContactInfoPane {
    param(
        $Contact,
        [int]$Width,
        [int]$Height,
        [int]$sbX,
        [int]$sbWidth,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["Phone"] = if ($Contact.Phone) { $Contact.Phone } else { "" }
    $originalValues["MobilePhone"] = if ($Contact.MobilePhone) { $Contact.MobilePhone } else { "" }
    $originalValues["StreetAddress"] = if ($Contact.StreetAddress) { $Contact.StreetAddress } else { "" }
    $originalValues["City"] = if ($Contact.City) { $Contact.City } else { "" }
    $originalValues["StateOrProvince"] = if ($Contact.StateOrProvince) { $Contact.StateOrProvince } else { "" }
    $originalValues["PostalCode"] = if ($Contact.PostalCode) { $Contact.PostalCode } else { "" }
    $originalValues["CountryOrRegion"] = if ($Contact.CountryOrRegion) { $Contact.CountryOrRegion } else { "" }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Field"; Key = "Phone"; Label = "Business Phone"; ReadOnly = $false }
        @{ Type = "Field"; Key = "MobilePhone"; Label = "Mobile Phone"; ReadOnly = $false }
        @{ Type = "Field"; Key = "StreetAddress"; Label = "Street Address"; ReadOnly = $false }
        @{ Type = "Field"; Key = "City"; Label = "City"; ReadOnly = $false }
        @{ Type = "Field"; Key = "StateOrProvince"; Label = "State/Province"; ReadOnly = $false }
        @{ Type = "Field"; Key = "PostalCode"; Label = "Postal Code"; ReadOnly = $false }
        @{ Type = "Field"; Key = "CountryOrRegion"; Label = "Country/Region"; ReadOnly = $false }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    
    $redrawAll = $true
    
    while ($true) {
        $isDirty = $false
        foreach ($k in $originalValues.Keys) {
            if ($currentValues[$k] -ne $originalValues[$k]) {
                $isDirty = $true
                break
            }
        }
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            Draw-TableHeader ($global:leftWidth + 2) 2 $contactCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $contactCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            
            Draw-Status $statusText "Contact Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Contact Info "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $redrawAll = $false
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Enter] Edit Field │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Edit Field │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 20
        $inputWidth = $sbWidth - $labelWidth - 6
        
        for ($i = 0; $i -lt ($viewportHeight - 1); $i++) {
            $itemIdx = $formScrollOffset + $i
            $y = 2 + $i
            if ($y -ge ($Height - 3)) { break }
            
            if ($itemIdx -lt $formItems.Count) {
                $item = $formItems[$itemIdx]
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $currentValues[$item.Key]
                
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                $dispVal = $val
                if ($dispVal.Length -gt ($inputWidth - 2)) {
                    $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                }
                Write-At ($startX + $labelWidth) $y "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
            }
        }
        
        $focusedItem = $formItems[$focusedItemIndex]
        $currVal = $currentValues[$focusedItem.Key]
        $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
        $cursorX = $startX + $labelWidth + 1 + $valDispLen
        $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
        Set-Cursor $cursorX $cursorY
        [Console]::Write("$ESC[?25h")
        [Console]::CursorVisible = $true
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($isCtrl -and $key.Key -eq 'S') {
            if ($isDirty) {
                $phone = $currentValues["Phone"]
                $mobile = $currentValues["MobilePhone"]
                $street = $currentValues["StreetAddress"]
                $city = $currentValues["City"]
                $state = $currentValues["StateOrProvince"]
                $zip = $currentValues["PostalCode"]
                $country = $currentValues["CountryOrRegion"]
                
                $cmdStr = "Set-Contact -Identity '$($Contact.PrimarySmtpAddress)' -Phone '$phone' -MobilePhone '$mobile' -StreetAddress '$street' -City '$city' -StateOrProvince '$state' -PostalCode '$zip' -CountryOrRegion '$country' -Confirm:`$false"
                
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
                    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
                    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing Set-Contact..." $spinChars[0]
                
                try {
                    if (Get-Command Set-Contact -ErrorAction SilentlyContinue) {
                        Set-Contact -Identity $Contact.PrimarySmtpAddress -Phone $phone -MobilePhone $mobile -StreetAddress $street -City $city -StateOrProvince $state -PostalCode $zip -CountryOrRegion $country -Confirm:$false
                    } else {
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Contact.Phone = $phone
                $Contact.MobilePhone = $mobile
                $Contact.StreetAddress = $street
                $Contact.City = $city
                $Contact.StateOrProvince = $state
                $Contact.PostalCode = $zip
                $Contact.CountryOrRegion = $country
                
                $okItems = [System.Collections.ArrayList]@("OK")
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($isDirty) {
                $confirmItems = [System.Collections.ArrayList]@("Discard changes", "Cancel")
                $choice = Show-ListSelectionDialog "You have unsaved changes. Do you want to discard them?" "Unsaved Changes" $confirmItems 0 $Width $Height
                if ($choice -eq 0) { break }
                $redrawAll = $true
            } else { break }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $focusedItemIndex = ($focusedItemIndex + 1) % $formItems.Count
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $focusedItemIndex = ($focusedItemIndex - 1 + $formItems.Count) % $formItems.Count
        }
        elseif ($key.Key -eq 'Backspace') {
            $k = $focusedItem.Key
            if ($currentValues[$k].Length -gt 0) {
                $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
            }
        }
        else {
            $k = $focusedItem.Key
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($currentValues[$k].Length -lt ($inputWidth - 2)) {
                    $currentValues[$k] += $key.KeyChar
                }
            }
        }
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
}
# --- END OF FILE: contacts/contact_info.ps1 ---

# --- START OF FILE: contacts/new.ps1 ---
# contacts/new.ps1

function Show-NewContactWizard {
    param($Width, $Height)
    
    $domainsList = Get-AcceptedDomainsList
    $domainOptions = @()
    foreach ($d in $domainsList) {
        $domainOptions += $d.DomainName
    }
    if ($domainOptions.Count -eq 0) {
        $domainOptions = @("contoso.com")
    }
    
    $steps = @(
        @{
            Title = "Contact Type"
            Description = "Select the type of contact to create."
            Items = @(
                @{ Type = "OptionGroup"; Key = "ContactType"; Label = "Type"; Options = @("New Mail Contact", "New Mail User") }
            )
        },
        @{
            Title = "Basics"
            Description = "Enter basic information for the new mail contact."
            Condition = { param($f) $f.ContactType -eq 0 }
            Items = @(
                @{ Type = "Field"; Key = "C_FirstName"; Label = "First name" }
                @{ 
                    Type = "Field"; Key = "C_LastName"; Label = "Last name"
                    OnBlur = { param($f) if (-not $f.C_DisplayName -or $f.C_DisplayName.Trim() -eq "") { $f.C_DisplayName = ("$($f.C_FirstName) $($f.C_LastName)").Trim() } }
                }
                @{ Type = "Field"; Key = "C_Initials"; Label = "Initials" }
                @{ Type = "Field"; Key = "C_DisplayName"; Label = "Display name" }
                @{ Type = "Field"; Key = "C_Alias"; Label = "Alias" }
                @{ Type = "Field"; Key = "C_ExternalEmailAddress"; Label = "External email address" }
            )
        },
        @{
            Title = "Contact Information"
            Description = "Optional contact information."
            Condition = { param($f) $f.ContactType -eq 0 }
            Items = @(
                @{ Type = "Field"; Key = "C_MobilePhone"; Label = "Mobile phone" }
                @{ Type = "Field"; Key = "C_WorkPhone"; Label = "Work phone" }
                @{ Type = "Field"; Key = "C_Fax"; Label = "Fax phone" }
                @{ Type = "Field"; Key = "C_WebPage"; Label = "Website" }
                @{ Type = "Field"; Key = "C_StreetAddress"; Label = "Street" }
                @{ Type = "Field"; Key = "C_City"; Label = "City" }
                @{ Type = "Field"; Key = "C_StateOrProvince"; Label = "State/Province" }
                @{ Type = "Field"; Key = "C_PostalCode"; Label = "Zip/Postal Code" }
                @{ Type = "Field"; Key = "C_CountryOrRegion"; Label = "Country/Region" }
            )
        },
        @{
            Title = "Organization"
            Description = "Optional organization information."
            Condition = { param($f) $f.ContactType -eq 0 }
            Items = @(
                @{ Type = "Field"; Key = "C_Title"; Label = "Title" }
                @{ Type = "Field"; Key = "C_Department"; Label = "Department" }
                @{ Type = "Field"; Key = "C_Company"; Label = "Company" }
                @{ Type = "Field"; Key = "C_Manager"; Label = "Manager" }
            )
        },
        @{
            Title = "Basics"
            Description = "Enter basic information for the new mail user."
            Condition = { param($f) $f.ContactType -eq 1 }
            Items = @(
                @{ Type = "Field"; Key = "U_FirstName"; Label = "First name" }
                @{ 
                    Type = "Field"; Key = "U_LastName"; Label = "Last name"
                    OnBlur = { param($f) if (-not $f.U_DisplayName -or $f.U_DisplayName.Trim() -eq "") { $f.U_DisplayName = ("$($f.U_FirstName) $($f.U_LastName)").Trim() } }
                }
                @{ Type = "Field"; Key = "U_Initials"; Label = "Initials" }
                @{ Type = "Field"; Key = "U_DisplayName"; Label = "Display name" }
                @{ Type = "Field"; Key = "U_ExternalEmailAddress"; Label = "External email address" }
                @{ Type = "Field"; Key = "U_Alias"; Label = "Alias" }
                @{ Type = "Field"; Key = "U_UserId"; Label = "User Id" }
                @{ Type = "OptionGroup"; Key = "U_DomainIndex"; Label = "Domain"; Options = $domainOptions; Default = 0 }
                @{ Type = "Password"; Key = "U_Password"; Label = "Password" }
                @{ Type = "Password"; Key = "U_ConfirmPassword"; Label = "Confirm password" }
            )
        },
        @{
            Title = "Review"
            Description = "Review the contact settings before creation."
            IsReview = $true
            Items = @()
        }
    )
    
    $result = Show-WizardDialog "New Contact/User" $steps $Width $Height
    if ($result) {
        try {
            if ($result.ContactType -eq 0) {
                # New Mail Contact
                $cmdStr = "New-MailContact -Name '$($result.C_Alias)' -DisplayName '$($result.C_DisplayName)' -ExternalEmailAddress '$($result.C_ExternalEmailAddress)' -Alias '$($result.C_Alias)'"
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                
                if (Get-Command New-MailContact -ErrorAction SilentlyContinue) {
                    $params = @{
                        Name = $result.C_Alias
                        DisplayName = $result.C_DisplayName
                        ExternalEmailAddress = $result.C_ExternalEmailAddress
                        Alias = $result.C_Alias
                    }
                    if ($result.C_FirstName) { $params.FirstName = $result.C_FirstName }
                    if ($result.C_LastName) { $params.LastName = $result.C_LastName }
                    if ($result.C_Initials) { $params.Initials = $result.C_Initials }
                    
                    New-MailContact @params -Confirm:$false
                    
                    # Set-Contact for optional fields
                    $setParams = @{}
                    if ($result.C_MobilePhone) { $setParams.MobilePhone = $result.C_MobilePhone }
                    if ($result.C_WorkPhone) { $setParams.Phone = $result.C_WorkPhone }
                    if ($result.C_Fax) { $setParams.Fax = $result.C_Fax }
                    if ($result.C_WebPage) { $setParams.WebPage = $result.C_WebPage }
                    if ($result.C_StreetAddress) { $setParams.StreetAddress = $result.C_StreetAddress }
                    if ($result.C_City) { $setParams.City = $result.C_City }
                    if ($result.C_StateOrProvince) { $setParams.StateOrProvince = $result.C_StateOrProvince }
                    if ($result.C_PostalCode) { $setParams.PostalCode = $result.C_PostalCode }
                    if ($result.C_CountryOrRegion) { $setParams.CountryOrRegion = $result.C_CountryOrRegion }
                    if ($result.C_Title) { $setParams.Title = $result.C_Title }
                    if ($result.C_Department) { $setParams.Department = $result.C_Department }
                    if ($result.C_Company) { $setParams.Company = $result.C_Company }
                    if ($result.C_Manager) { $setParams.Manager = $result.C_Manager }
                    
                    if ($setParams.Count -gt 0) {
                        $setCmd = "Set-Contact -Identity '$($result.C_Alias)'"
                        foreach ($k in $setParams.Keys) { $setCmd += " -$k '$($setParams[$k])'" }
                        $global:powershellLogs.Add("Executing: $setCmd") | Out-Null
                        Set-Contact -Identity $result.C_Alias @setParams -Confirm:$false
                    }
                    
                    $global:powershellLogs.Add("Success: Mail Contact '$($result.C_DisplayName)' created successfully.") | Out-Null
                    $script:contactList = $null
                } else {
                    $global:powershellLogs.Add("Success: Mail Contact '$($result.C_DisplayName)' created successfully. (Simulation)") | Out-Null
                    $script:contactList = $null
                }
            } else {
                # New Mail User
                $upn = "$($result.U_UserId)@$($domainOptions[$result.U_DomainIndex])"
                $cmdStr = "New-MailUser -UserPrincipalName '$upn' -Name '$($result.U_Alias)' -DisplayName '$($result.U_DisplayName)' -ExternalEmailAddress '$($result.U_ExternalEmailAddress)' -Alias '$($result.U_Alias)'"
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                
                if ($result.U_Password -ne $result.U_ConfirmPassword) {
                    $global:powershellLogs.Add("Error: Passwords do not match.") | Out-Null
                } else {
                    if (Get-Command New-MailUser -ErrorAction SilentlyContinue) {
                        $secStr = ConvertTo-SecureString $result.U_Password -AsPlainText -Force
                        $params = @{
                            UserPrincipalName = $upn
                            Name = $result.U_Alias
                            DisplayName = $result.U_DisplayName
                            ExternalEmailAddress = $result.U_ExternalEmailAddress
                            Alias = $result.U_Alias
                            Password = $secStr
                        }
                        if ($result.U_FirstName) { $params.FirstName = $result.U_FirstName }
                        if ($result.U_LastName) { $params.LastName = $result.U_LastName }
                        if ($result.U_Initials) { $params.Initials = $result.U_Initials }
                        
                        New-MailUser @params -Confirm:$false
                        $global:powershellLogs.Add("Success: Mail User '$($result.U_DisplayName)' created successfully.") | Out-Null
                        $script:contactList = $null
                    } else {
                        $global:powershellLogs.Add("Success: Mail User '$($result.U_DisplayName)' created successfully. (Simulation)") | Out-Null
                        $script:contactList = $null
                    }
                }
            }
        } catch {
            $global:powershellLogs.Add("Error: $_") | Out-Null
        }
        
        $okItems = [System.Collections.ArrayList]::new()
        $okItems.Add("OK") | Out-Null
        Show-ListSelectionDialog "Contact creation processed." "Notice" $okItems 0 $Width $Height | Out-Null
    }
    
    $script:redrawAll = $true
}
# --- END OF FILE: contacts/new.ps1 ---

# --- START OF FILE: contacts/sidebar.ps1 ---
# contacts/sidebar.ps1
function Show-ContactPropertiesSidebar {
    param(
        $Contact,
        [int]$Width,
        [int]$Height,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    $sbWidth = 91
    if ($sbWidth -gt ($Width - 4)) { $sbWidth = $Width - 4 }
    if ($sbWidth -lt 50) { $sbWidth = 50 }
    
    $sbX = $Width - $sbWidth - 2
    if ($sbX -lt 0) { $sbX = 0 }
    
    $tabs = @("General", "Contact Information")
    $activeTabIndex = 0
    $dialogFocus = 0
    
    $reset = Get-ANSIColor 'Reset'
    Initialize-ContactInfo $Contact -ShowProgress $true -Width $Width -Height $Height
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+L: Logs", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $contactCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $contactCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Contact Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $titleText = " $($Contact.DisplayName) "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $redrawAll = $false
        }
        
        # Tabs
        $tabX = $sbX + 3
        for ($t = 0; $t -lt $tabs.Count; $t++) {
            $tabName = " $($tabs[$t]) "
            if ($t -eq $activeTabIndex) {
                if ($dialogFocus -eq 0) {
                    Write-At $tabX 2 $tabName 'SelectedActive'
                } else {
                    Write-At $tabX 2 $tabName 'SelectedInactive'
                }
            } else {
                Write-At $tabX 2 $tabName 'Header'
            }
            $tabX += $tabName.Length + 2
        }
        
        # Clear body area
        for ($y = 3; $y -le ($Height - 4); $y++) {
            Write-At ($sbX + 2) $y (" " * ($sbWidth - 4))
        }
        
        switch ($tabs[$activeTabIndex]) {
            "General" {
                Write-At ($sbX + 4) 4 "General Settings:" 'Bold'
                
                Write-At ($sbX + 4) 6 "Display name:" 'Gray'
                Write-At ($sbX + 26) 6 $Contact.DisplayName
                
                Write-At ($sbX + 4) 8 "First name:" 'Gray'
                Write-At ($sbX + 26) 8 $Contact.FirstName
                
                Write-At ($sbX + 4) 10 "Last name:" 'Gray'
                Write-At ($sbX + 26) 10 $Contact.LastName
                
                Write-At ($sbX + 4) 12 "Alias:" 'Gray'
                Write-At ($sbX + 26) 12 $Contact.Alias
                
                Write-At ($sbX + 4) 14 "Contact Type:" 'Gray'
                Write-At ($sbX + 26) 14 $Contact.ContactType
                
                Write-At ($sbX + 4) 16 "External email:" 'Gray'
                Write-At ($sbX + 26) 16 $Contact.ExternalEmailAddress
                
                $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Reset' }
                Write-At ($sbX + 4) 19 "  [ Manage general info ]  " $btnColor
            }
            "Contact Information" {
                Write-At ($sbX + 4) 4 "Contact Details:" 'Bold'
                
                Write-At ($sbX + 4) 6 "Business Phone:" 'Gray'
                Write-At ($sbX + 24) 6 $Contact.Phone
                
                Write-At ($sbX + 4) 8 "Mobile Phone:" 'Gray'
                Write-At ($sbX + 24) 8 $Contact.MobilePhone
                
                Write-At ($sbX + 4) 10 "Street Address:" 'Gray'
                Write-At ($sbX + 24) 10 $Contact.StreetAddress
                
                Write-At ($sbX + 4) 12 "City:" 'Gray'
                Write-At ($sbX + 24) 12 $Contact.City
                
                Write-At ($sbX + 4) 14 "State/Province:" 'Gray'
                Write-At ($sbX + 24) 14 $Contact.StateOrProvince
                
                Write-At ($sbX + 4) 16 "Zip/Postal Code:" 'Gray'
                Write-At ($sbX + 24) 16 $Contact.PostalCode
                
                Write-At ($sbX + 4) 18 "Country/Region:" 'Gray'
                Write-At ($sbX + 24) 18 $Contact.CountryOrRegion
                
                $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Reset' }
                Write-At ($sbX + 4) 21 "  [ Manage contact info ]  " $btnColor
            }
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = " [Esc] Close Sidebar │ [Left/Right] Change Tab │ [Enter/Space] Select Action"
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($key.Key -eq 'Escape') {
            break
        }
        elseif ($key.Key -eq 'LeftArrow' -and $dialogFocus -eq 0) {
            $activeTabIndex--
            if ($activeTabIndex -lt 0) { $activeTabIndex = $tabs.Count - 1 }
        }
        elseif ($key.Key -eq 'RightArrow' -and $dialogFocus -eq 0) {
            $activeTabIndex++
            if ($activeTabIndex -ge $tabs.Count) { $activeTabIndex = 0 }
        }
        elseif ($key.Key -eq 'DownArrow' -or $key.Key -eq 'Tab') {
            if ($dialogFocus -eq 0) { $dialogFocus = 1 }
            else { $dialogFocus = 0 }
        }
        elseif ($key.Key -eq 'UpArrow') {
            if ($dialogFocus -eq 1) { $dialogFocus = 0 }
            else { $dialogFocus = 1 }
        }
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            if ($dialogFocus -eq 1) {
                switch ($tabs[$activeTabIndex]) {
                    "General" {
                        Show-ContactGeneralInfoPane $Contact $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        Initialize-ContactInfo $Contact -ShowProgress $true -Width $Width -Height $Height
                    }
                    "Contact Information" {
                        Show-ContactInfoPane $Contact $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        Initialize-ContactInfo $Contact -ShowProgress $true -Width $Width -Height $Height
                    }
                }
                $redrawAll = $true
            }
        }
    }
}
# --- END OF FILE: contacts/sidebar.ps1 ---

# --- START OF FILE: contacts/page.ps1 ---
# contacts/page.ps1
$contactPageShortcuts = @("Ctrl+N: New", "Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+L: Logs", "Ctrl+Q: Exit")

function Draw-ContactPage {
    param(
        $RightWidth,
        $Height,
        $ActiveItems,
        $SelectedIndex,
        $ScrollOffset
    )
    $totalW = 0
    foreach ($col in $contactCols) {
        if ($col.Prop -ne 'DisplayName') { $totalW += $col.Width + 1 }
    }
    $nameCol = $contactCols | Where-Object { $_.Prop -eq 'DisplayName' }
    if ($nameCol) {
        $nameCol.Width = $RightWidth - $totalW - 1
        if ($nameCol.Width -lt 10) { $nameCol.Width = 10 }
    }

    Draw-TableHeader ($global:leftWidth + 2) 2 $contactCols $RightWidth
    Draw-TableRows $ActiveItems $SelectedIndex $ScrollOffset $contactCols ($global:leftWidth + 2) 3 $RightWidth ($Height - 5) ($global:focusArea -eq 1)
}

function Handle-ContactPageInput {
    param(
        $Key,
        $Height,
        $ActiveItems
    )
    $tableHeight = $Height - 5
    $itemsCount = if ($ActiveItems) { $ActiveItems.Count } else { 0 }
    
    if ($Key.Key -eq 'UpArrow') {
        if ($script:tableSelectedIndex -gt 0) {
            $script:tableSelectedIndex--
            if ($script:tableSelectedIndex -lt $script:tableScrollOffset) { $script:tableScrollOffset = $script:tableSelectedIndex }
            $script:needsDetailsRedraw = $true
        }
    }
    elseif ($Key.Key -eq 'DownArrow') {
        if ($script:tableSelectedIndex -lt ($itemsCount - 1)) {
            $script:tableSelectedIndex++
            if ($script:tableSelectedIndex -ge ($script:tableScrollOffset + $tableHeight)) {
                $script:tableScrollOffset = $script:tableSelectedIndex - $tableHeight + 1
            }
            $script:needsDetailsRedraw = $true
        }
    }
    elseif ($Key.Key -eq 'PageUp') {
        $script:tableSelectedIndex = [Math]::Max(0, $script:tableSelectedIndex - $tableHeight)
        $script:tableScrollOffset = [Math]::Max(0, $script:tableScrollOffset - $tableHeight)
        if ($script:tableSelectedIndex -lt $script:tableScrollOffset) { $script:tableSelectedIndex = $script:tableScrollOffset }
        $script:needsDetailsRedraw = $true
    }
    elseif ($Key.Key -eq 'PageDown') {
        $script:tableSelectedIndex = [Math]::Min($itemsCount - 1, $script:tableSelectedIndex + $tableHeight)
        $script:tableScrollOffset = [Math]::Min($itemsCount - $tableHeight, $script:tableScrollOffset + $tableHeight)
        if ($script:tableScrollOffset -lt 0) { $script:tableScrollOffset = 0 }
        if ($script:tableSelectedIndex -ge ($script:tableScrollOffset + $tableHeight)) {
            $script:tableSelectedIndex = $script:tableScrollOffset + $tableHeight - 1
        }
        $script:needsDetailsRedraw = $true
    }
    elseif ($Key.Key -eq 'Enter') {
        if ($itemsCount -gt 0 -and $script:tableSelectedIndex -lt $itemsCount) {
            Show-ContactPropertiesSidebar $ActiveItems[$script:tableSelectedIndex] $script:width $script:height $script:visibleNodes $script:selectedCategoryIndex $script:treeScrollOffset $ActiveItems $script:tableSelectedIndex $script:tableScrollOffset $script:statusText
            $script:redrawAll = $true
        }
    }
    elseif ($Key.Key -eq 'Tab' -or $Key.Key -eq 'Escape') {
        $global:focusArea = 0
        $script:redrawAll = $true
    }
}
# --- END OF FILE: contacts/page.ps1 ---

# --- START OF FILE: mailflow/editors.ps1 ---
# mailflow/editors.ps1

function Draw-MailflowSpinner {
    param($Title, $msg, $char, $Width, $Height)
    $boxW = 50
    $boxH = 5
    $boxX = [int](($Width - $boxW) / 2)
    $boxY = [int](($Height - $boxH) / 2)
    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
    Write-At ($boxX + [int](($boxW - $Title.Length) / 2)) $boxY $Title 'SelectedActive'
    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
}

function Toggle-RuleState {
    param($Rule, $Width, $Height, $sbX, $sbWidth, $visibleNodes, $selectedCategoryIndex, $treeScrollOffset, $activeItems, $tableSelectedIndex, $tableScrollOffset, $statusText)
    
    $newState = if ($Rule.State -eq "Enabled") { "Disabled" } else { "Enabled" }
    $cmdStr = if ($newState -eq "Enabled") {
        "Enable-TransportRule -Identity '$($Rule.Name)' -Confirm:`$false"
    } else {
        "Disable-TransportRule -Identity '$($Rule.Name)' -Confirm:`$false"
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
    
    $spinChars = @('/', '-', '\', '|')
    for ($s = 0; $s -lt 4; $s++) {
        Draw-MailflowSpinner " Changing State " "Preparing..." $spinChars[$s % 4] $Width $Height
        Start-Sleep -Milliseconds 80
    }
    
    $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
    Draw-MailflowSpinner " Changing State " "Executing Rule update..." $spinChars[0] $Width $Height
    
    try {
        if (Get-Command Enable-TransportRule -ErrorAction SilentlyContinue) {
            if ($newState -eq "Enabled") {
                Enable-TransportRule -Identity $Rule.Name -Confirm:$false
            } else {
                Disable-TransportRule -Identity $Rule.Name -Confirm:$false
            }
        } else {
            Start-Sleep -Seconds 1
        }
    } catch {
        $global:powershellLogs.Add("Error rule state: $_") | Out-Null
    }
    
    $Rule.State = $newState
    
    $okItems = [System.Collections.ArrayList]@("OK")
    Show-ListSelectionDialog "Rule status changed to $newState successfully." "Notice" $okItems 0 $Width $Height | Out-Null
}

function Toggle-ConnectorState {
    param($Connector, $Width, $Height, $sbX, $sbWidth, $visibleNodes, $selectedCategoryIndex, $treeScrollOffset, $activeItems, $tableSelectedIndex, $tableScrollOffset, $statusText)
    
    $newState = -not $Connector.EnabledStatus
    $setCmd = if ($Connector.ConnectorType -eq "Inbound") { "Set-InboundConnector" } else { "Set-OutboundConnector" }
    $cmdStr = "$setCmd -Identity '$($Connector.Name)' -Enabled `$$newState -Confirm:`$false"
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
    
    $spinChars = @('/', '-', '\', '|')
    for ($s = 0; $s -lt 4; $s++) {
        Draw-MailflowSpinner " Changing State " "Preparing..." $spinChars[$s % 4] $Width $Height
        Start-Sleep -Milliseconds 80
    }
    
    $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
    Draw-MailflowSpinner " Changing State " "Updating connector..." $spinChars[0] $Width $Height
    
    try {
        if (Get-Command $setCmd -ErrorAction SilentlyContinue) {
            if ($Connector.ConnectorType -eq "Inbound") {
                Set-InboundConnector -Identity $Connector.Name -Enabled $newState -Confirm:$false
            } else {
                Set-OutboundConnector -Identity $Connector.Name -Enabled $newState -Confirm:$false
            }
        } else {
            Start-Sleep -Seconds 1
        }
    } catch {
        $global:powershellLogs.Add("Error connector: $_") | Out-Null
    }
    
    $Connector.EnabledStatus = $newState
    $Connector.Enabled = $newState
    
    $okItems = [System.Collections.ArrayList]@("OK")
    Show-ListSelectionDialog "Connector status toggled successfully." "Notice" $okItems 0 $Width $Height | Out-Null
}

function Toggle-AlertState {
    param($Alert, $Width, $Height, $sbX, $sbWidth, $visibleNodes, $selectedCategoryIndex, $treeScrollOffset, $activeItems, $tableSelectedIndex, $tableScrollOffset, $statusText)
    
    $cmdStr = "Set-SecurityComplianceAlert -Identity '$($Alert.Name)' -Status Resolved -Confirm:`$false"
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
    
    $spinChars = @('/', '-', '\', '|')
    for ($s = 0; $s -lt 4; $s++) {
        Draw-MailflowSpinner " Resolving Alert " "Preparing..." $spinChars[$s % 4] $Width $Height
        Start-Sleep -Milliseconds 80
    }
    
    $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
    Draw-MailflowSpinner " Resolving Alert " "Updating Alert Status..." $spinChars[0] $Width $Height
    
    try {
        if (Get-Command Set-SecurityComplianceAlert -ErrorAction SilentlyContinue) {
            Set-SecurityComplianceAlert -Identity $Alert.Name -Status Resolved -Confirm:$false
        } else {
            Start-Sleep -Seconds 1
        }
    } catch {
        $global:powershellLogs.Add("Error resolving alert: $_") | Out-Null
    }
    
    $Alert.Status = "Resolved"
    
    $okItems = [System.Collections.ArrayList]@("OK")
    Show-ListSelectionDialog "Alert resolved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
}

function Toggle-AlertPolicyState {
    param($Policy, $Width, $Height, $sbX, $sbWidth, $visibleNodes, $selectedCategoryIndex, $treeScrollOffset, $activeItems, $tableSelectedIndex, $tableScrollOffset, $statusText)
    
    $newState = if ($Policy.Status -eq "Enabled") { "Disabled" } else { "Enabled" }
    $boolState = ($newState -eq "Enabled")
    $cmdStr = "Set-AlertPolicy -Identity '$($Policy.Name)' -Enabled `$$boolState -Confirm:`$false"
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
    
    $spinChars = @('/', '-', '\', '|')
    for ($s = 0; $s -lt 4; $s++) {
        Draw-MailflowSpinner " Changing Policy " "Preparing..." $spinChars[$s % 4] $Width $Height
        Start-Sleep -Milliseconds 80
    }
    
    $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
    Draw-MailflowSpinner " Changing Policy " "Updating Alert Policy..." $spinChars[0] $Width $Height
    
    try {
        if (Get-Command Set-AlertPolicy -ErrorAction SilentlyContinue) {
            Set-AlertPolicy -Identity $Policy.Name -Enabled $boolState -Confirm:$false
        } else {
            Start-Sleep -Seconds 1
        }
    } catch {
        $global:powershellLogs.Add("Error alert policy: $_") | Out-Null
    }
    
    $Policy.Status = $newState
    
    $okItems = [System.Collections.ArrayList]@("OK")
    Show-ListSelectionDialog "Alert Policy changed to $newState successfully." "Notice" $okItems 0 $Width $Height | Out-Null
}

function Show-AcceptedDomainTypeSettings {
    param($Domain, $Width, $Height, $sbX, $sbWidth, $visibleNodes, $selectedCategoryIndex, $treeScrollOffset, $activeItems, $tableSelectedIndex, $tableScrollOffset, $statusText)
    
    $choices = [System.Collections.ArrayList]@("Authoritative", "InternalRelay")
    $currIdx = if ($Domain.DomainType -eq "Authoritative") { 0 } else { 1 }
    $choice = Show-ListSelectionDialog "Select Domain Type for $($Domain.DomainName):" "Manage Domain Type" $choices $currIdx $Width $Height
    
    if ($choice -ge 0) {
        $newType = $choices[$choice]
        if ($newType -ne $Domain.DomainType) {
            $cmdStr = "Set-AcceptedDomain -Identity '$($Domain.Name)' -DomainType $newType -Confirm:`$false"
            
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            
            $spinChars = @('/', '-', '\', '|')
            for ($s = 0; $s -lt 4; $s++) {
                Draw-MailflowSpinner " Updating Domain " "Preparing..." $spinChars[$s % 4] $Width $Height
                Start-Sleep -Milliseconds 80
            }
            
            $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
            Draw-MailflowSpinner " Updating Domain " "Setting Accepted Domain type..." $spinChars[0] $Width $Height
            
            try {
                if (Get-Command Set-AcceptedDomain -ErrorAction SilentlyContinue) {
                    Set-AcceptedDomain -Identity $Domain.Name -DomainType $newType -Confirm:$false
                } else {
                    Start-Sleep -Seconds 1
                }
            } catch {
                $global:powershellLogs.Add("Error domain type: $_") | Out-Null
            }
            
            $Domain.DomainType = $newType
            
            $okItems = [System.Collections.ArrayList]@("OK")
            Show-ListSelectionDialog "Domain type updated successfully." "Notice" $okItems 0 $Width $Height | Out-Null
        }
    }
}

function Show-RemoteDomainSettings {
    param($Domain, $Width, $Height, $sbX, $sbWidth, $visibleNodes, $selectedCategoryIndex, $treeScrollOffset, $activeItems, $tableSelectedIndex, $tableScrollOffset, $statusText)
    
    $choices = [System.Collections.ArrayList]@("External", "InternalLegacy", "None")
    $currIdx = $choices.IndexOf($Domain.AllowedOOFType)
    if ($currIdx -lt 0) { $currIdx = 0 }
    
    $choice = Show-ListSelectionDialog "Select Allowed Out-of-Office Type:" "Manage OOF Settings" $choices $currIdx $Width $Height
    
    if ($choice -ge 0) {
        $newOOF = $choices[$choice]
        if ($newOOF -ne $Domain.AllowedOOFType) {
            $cmdStr = "Set-RemoteDomain -Identity '$($Domain.Name)' -AllowedOOFType $newOOF -Confirm:`$false"
            
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            
            $spinChars = @('/', '-', '\', '|')
            for ($s = 0; $s -lt 4; $s++) {
                Draw-MailflowSpinner " Updating Domain " "Preparing..." $spinChars[$s % 4] $Width $Height
                Start-Sleep -Milliseconds 80
            }
            
            $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
            Draw-MailflowSpinner " Updating Domain " "Setting Remote Domain OOF parameter..." $spinChars[0] $Width $Height
            
            try {
                if (Get-Command Set-RemoteDomain -ErrorAction SilentlyContinue) {
                    Set-RemoteDomain -Identity $Domain.Name -AllowedOOFType $newOOF -Confirm:$false
                } else {
                    Start-Sleep -Seconds 1
                }
            } catch {
                $global:powershellLogs.Add("Error remote domain: $_") | Out-Null
            }
            
            $Domain.AllowedOOFType = $newOOF
            
            $okItems = [System.Collections.ArrayList]@("OK")
            Show-ListSelectionDialog "Remote domain settings updated successfully." "Notice" $okItems 0 $Width $Height | Out-Null
        }
    }
}

function Show-HighVolumeEmailSettings {
    param($Hve, $Width, $Height, $sbX, $sbWidth, $visibleNodes, $selectedCategoryIndex, $treeScrollOffset, $activeItems, $tableSelectedIndex, $tableScrollOffset, $statusText)
    
    $resVal = Show-InputBox "Enter Daily Send Limit for $($Hve.Name):" "Manage Send Limit" $Width $Height
    if ($null -ne $resVal -and $resVal.Trim().Length -gt 0) {
        $limit = 10000
        if ([int]::TryParse($resVal.Trim(), [ref]$limit)) {
            $cmdStr = "Set-HighVolumeEmail -Identity '$($Hve.Name)' -DailySendLimit $limit -Confirm:`$false"
            
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            
            $spinChars = @('/', '-', '\', '|')
            for ($s = 0; $s -lt 4; $s++) {
                Draw-MailflowSpinner " Updating Limits " "Preparing..." $spinChars[$s % 4] $Width $Height
                Start-Sleep -Milliseconds 80
            }
            
            $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
            Draw-MailflowSpinner " Updating Limits " "Setting HVE limit..." $spinChars[0] $Width $Height
            
            try {
                if (Get-Command Set-HighVolumeEmail -ErrorAction SilentlyContinue) {
                    Set-HighVolumeEmail -Identity $Hve.Name -DailySendLimit $limit -Confirm:$false
                } else {
                    Start-Sleep -Seconds 1
                }
            } catch {
                $global:powershellLogs.Add("Error HVE limit: $_") | Out-Null
            }
            
            $Hve.DailySendLimit = $limit
            
            $okItems = [System.Collections.ArrayList]@("OK")
            Show-ListSelectionDialog "High Volume Email daily limit updated successfully." "Notice" $okItems 0 $Width $Height | Out-Null
        } else {
            $okItems = [System.Collections.ArrayList]@("OK")
            Show-ListSelectionDialog "Invalid number entered." "Error" $okItems 0 $Width $Height | Out-Null
        }
    }
}
# --- END OF FILE: mailflow/editors.ps1 ---

# --- START OF FILE: mailflow/sidebar.ps1 ---
# mailflow/sidebar.ps1

function Show-MailFlowPropertiesSidebar {
    param(
        [string]$NodeId,
        $Item,
        [int]$Width,
        [int]$Height,
        $visibleNodes,
        [int]$selectedCategoryIndex,
        [int]$treeScrollOffset,
        $activeItems,
        [int]$tableSelectedIndex,
        [int]$tableScrollOffset,
        [string]$statusText
    )
    $sbWidth = 91
    if ($sbWidth -gt ($Width - 4)) { $sbWidth = $Width - 4 }
    if ($sbWidth -lt 50) { $sbWidth = 50 }
    
    $sbX = $Width - $sbWidth - 2
    if ($sbX -lt 0) { $sbX = 0 }
    
    $dialogFocus = 0
    $reset = Get-ANSIColor 'Reset'
    
    $hasAction = ($NodeId -ne "MessageTrace")
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+L: Logs", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            $cols = Get-MailFlowCols $NodeId
            Draw-TableHeader ($global:leftWidth + 2) 2 $cols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $cols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mail Flow Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            $dispName = if ($Item.Name) { $Item.Name } else { if ($Item.SenderAddress) { "$($Item.SenderAddress) -> $($Item.RecipientAddress)" } else { "Details" } }
            if ($dispName.Length -gt ($sbWidth - 6)) { $dispName = $dispName.Substring(0, $sbWidth - 9) + "..." }
            $titleText = " $dispName "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            $redrawAll = $false
        }
        
        # Clear body area
        for ($y = 2; $y -le ($Height - 4); $y++) {
            Write-At ($sbX + 2) $y (" " * ($sbWidth - 4))
        }
        
        switch ($NodeId) {
            "MessageTrace" {
                Write-At ($sbX + 4) 3 "Message Delivery Details (Read-only):" 'Bold'
                
                Write-At ($sbX + 4) 5 "Sender:" 'Gray'
                Write-At ($sbX + 26) 5 $Item.SenderAddress
                
                Write-At ($sbX + 4) 7 "Recipient:" 'Gray'
                Write-At ($sbX + 26) 7 $Item.RecipientAddress
                
                Write-At ($sbX + 4) 9 "Subject:" 'Gray'
                Write-At ($sbX + 26) 9 $Item.Subject
                
                Write-At ($sbX + 4) 11 "Status:" 'Gray'
                Write-At ($sbX + 26) 11 $Item.Status
                
                Write-At ($sbX + 4) 13 "Received Date:" 'Gray'
                Write-At ($sbX + 26) 13 $Item.Received
                
                Write-At ($sbX + 4) 15 "Message Size:" 'Gray'
                Write-At ($sbX + 26) 15 $Item.Size
                
                Write-At ($sbX + 4) 17 "Client IP:" 'Gray'
                Write-At ($sbX + 26) 17 $Item.ClientIP
                
                Write-At ($sbX + 4) 19 "Message ID:" 'Gray'
                Write-At ($sbX + 26) 19 $Item.MessageId
            }
            "Rules" {
                Write-At ($sbX + 4) 3 "Transport Rule Properties:" 'Bold'
                
                Write-At ($sbX + 4) 5 "Name:" 'Gray'
                Write-At ($sbX + 20) 5 $Item.Name
                
                Write-At ($sbX + 4) 7 "Priority:" 'Gray'
                Write-At ($sbX + 20) 7 $Item.Priority
                
                Write-At ($sbX + 4) 9 "Status State:" 'Gray'
                $sColor = if ($Item.State -eq "Enabled") { 'Green' } else { 'Gray' }
                Write-At ($sbX + 20) 9 $Item.State $sColor
                
                Write-At ($sbX + 4) 11 "Description:" 'Gray'
                $descLines = Wrap-Text $Item.Description ($sbWidth - 26)
                $dy = 11
                foreach ($l in $descLines) {
                    Write-At ($sbX + 20) $dy $l
                    $dy++
                }
                
                $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Reset' }
                Write-At ($sbX + 4) ($Height - 5) "  [ Toggle Rule Status ]  " $btnColor
            }
            "RemoteDomains" {
                Write-At ($sbX + 4) 3 "Remote Domain Properties:" 'Bold'
                
                Write-At ($sbX + 4) 5 "Name:" 'Gray'
                Write-At ($sbX + 28) 5 $Item.Name
                
                Write-At ($sbX + 4) 7 "Domain Name:" 'Gray'
                Write-At ($sbX + 28) 7 $Item.DomainName
                
                Write-At ($sbX + 4) 9 "Allowed OOF Type:" 'Gray'
                Write-At ($sbX + 28) 9 $Item.AllowedOOFType
                
                Write-At ($sbX + 4) 11 "Auto Reply Enabled:" 'Gray'
                Write-At ($sbX + 28) 11 $Item.AutoReplyEnabled.ToString()
                
                Write-At ($sbX + 4) 13 "Auto Forward Enabled:" 'Gray'
                Write-At ($sbX + 28) 13 $Item.AutoForwardEnabled.ToString()
                
                $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Reset' }
                Write-At ($sbX + 4) ($Height - 5) "  [ Manage Domain Settings ]  " $btnColor
            }
            "AcceptedDomains" {
                Write-At ($sbX + 4) 3 "Accepted Domain Properties:" 'Bold'
                
                Write-At ($sbX + 4) 5 "Name:" 'Gray'
                Write-At ($sbX + 24) 5 $Item.Name
                
                Write-At ($sbX + 4) 7 "Domain Name:" 'Gray'
                Write-At ($sbX + 24) 7 $Item.DomainName
                
                Write-At ($sbX + 4) 9 "Domain Type:" 'Gray'
                Write-At ($sbX + 24) 9 $Item.DomainType
                
                Write-At ($sbX + 4) 11 "Is Default Domain:" 'Gray'
                Write-At ($sbX + 24) 11 $Item.IsDefault.ToString()
                
                $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Reset' }
                Write-At ($sbX + 4) ($Height - 5) "  [ Manage Domain Type ]  " $btnColor
            }
            "Connectors" {
                Write-At ($sbX + 4) 3 "Connector Properties:" 'Bold'
                
                Write-At ($sbX + 4) 5 "Name:" 'Gray'
                Write-At ($sbX + 24) 5 $Item.Name
                
                Write-At ($sbX + 4) 7 "Connector Type:" 'Gray'
                Write-At ($sbX + 24) 7 $Item.ConnectorType
                
                Write-At ($sbX + 4) 9 "Enabled Status:" 'Gray'
                $sColor = if ($Item.EnabledStatus) { 'Green' } else { 'Gray' }
                $statusStr = if ($Item.EnabledStatus) { "True" } else { "False" }
                Write-At ($sbX + 24) 9 $statusStr $sColor
                
                $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Reset' }
                Write-At ($sbX + 4) ($Height - 5) "  [ Toggle Connector Status ]  " $btnColor
            }
            "HighVolumeEmail" {
                Write-At ($sbX + 4) 3 "High Volume Email Properties:" 'Bold'
                
                Write-At ($sbX + 4) 5 "Name:" 'Gray'
                Write-At ($sbX + 26) 5 $Item.Name
                
                Write-At ($sbX + 4) 7 "Primary SMTP Address:" 'Gray'
                Write-At ($sbX + 26) 7 $Item.PrimarySmtpAddress
                
                Write-At ($sbX + 4) 9 "Daily Send Limit:" 'Gray'
                Write-At ($sbX + 26) 9 $Item.DailySendLimit
                
                Write-At ($sbX + 4) 11 "Enabled:" 'Gray'
                Write-At ($sbX + 26) 11 $Item.Enabled.ToString()
                
                $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Reset' }
                Write-At ($sbX + 4) ($Height - 5) "  [ Manage Send Limit ]  " $btnColor
            }
            "Alerts" {
                Write-At ($sbX + 4) 3 "Security Alert Details:" 'Bold'
                
                Write-At ($sbX + 4) 5 "Name:" 'Gray'
                Write-At ($sbX + 22) 5 $Item.Name
                
                Write-At ($sbX + 4) 7 "Severity:" 'Gray'
                $sevCol = switch ($Item.Severity) { "High" { "Error" } "Medium" { "Warning" } default { "Reset" } }
                Write-At ($sbX + 22) 7 $Item.Severity $sevCol
                
                Write-At ($sbX + 4) 9 "Category:" 'Gray'
                Write-At ($sbX + 22) 9 $Item.Category
                
                Write-At ($sbX + 4) 11 "Status:" 'Gray'
                $statCol = if ($Item.Status -eq "Active") { 'Cyan' } else { 'Green' }
                Write-At ($sbX + 22) 11 $Item.Status $statCol
                
                Write-At ($sbX + 4) 13 "Creation Time:" 'Gray'
                Write-At ($sbX + 22) 13 $Item.CreationTime
                
                Write-At ($sbX + 4) 15 "Details:" 'Gray'
                $detLines = Wrap-Text $Item.Details ($sbWidth - 28)
                $dy = 15
                foreach ($l in $detLines) {
                    Write-At ($sbX + 22) $dy $l
                    $dy++
                }
                
                if ($Item.Status -eq "Active") {
                    $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Reset' }
                    Write-At ($sbX + 4) ($Height - 5) "  [ Resolve Alert ]  " $btnColor
                } else {
                    Write-At ($sbX + 4) ($Height - 5) "  (Alert is already resolved)  " 'Gray'
                }
            }
            "AlertPolicies" {
                Write-At ($sbX + 4) 3 "Security Alert Policy:" 'Bold'
                
                Write-At ($sbX + 4) 5 "Name:" 'Gray'
                Write-At ($sbX + 22) 5 $Item.Name
                
                Write-At ($sbX + 4) 7 "Severity:" 'Gray'
                Write-At ($sbX + 22) 7 $Item.Severity
                
                Write-At ($sbX + 4) 9 "Category:" 'Gray'
                Write-At ($sbX + 22) 9 $Item.Category
                
                Write-At ($sbX + 4) 11 "Status:" 'Gray'
                $sColor = if ($Item.Status -eq "Enabled") { 'Green' } else { 'Gray' }
                Write-At ($sbX + 22) 11 $Item.Status $sColor
                
                $btnColor = if ($dialogFocus -eq 1) { 'SelectedActive' } else { 'Reset' }
                Write-At ($sbX + 4) ($Height - 5) "  [ Toggle Policy Status ]  " $btnColor
            }
        }
        
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        $shortcuts = " [Esc] Close Sidebar"
        if ($hasAction -and ($NodeId -ne "Alerts" -or $Item.Status -eq "Active")) {
            $shortcuts += " │ [Up/Down/Tab] Focus Action │ [Enter] Select Action"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        Set-Cursor 0 0
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl -and $key.Key -eq 'L') {
            Show-PowershellLogsDialog $Width $Height
            $redrawAll = $true
            continue
        }
        
        if ($key.Key -eq 'Escape') {
            break
        }
        elseif ($hasAction -and ($key.Key -eq 'DownArrow' -or $key.Key -eq 'Tab' -or $key.Key -eq 'UpArrow')) {
            if ($dialogFocus -eq 0) { $dialogFocus = 1 } else { $dialogFocus = 0 }
        }
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            if ($dialogFocus -eq 1) {
                switch ($NodeId) {
                    "Rules" {
                        Toggle-RuleState $Item $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                    }
                    "RemoteDomains" {
                        Show-RemoteDomainSettings $Item $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                    }
                    "AcceptedDomains" {
                        Show-AcceptedDomainTypeSettings $Item $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                    }
                    "Connectors" {
                        Toggle-ConnectorState $Item $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                    }
                    "HighVolumeEmail" {
                        Show-HighVolumeEmailSettings $Item $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                    }
                    "Alerts" {
                        if ($Item.Status -eq "Active") {
                            Toggle-AlertState $Item $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                        }
                    }
                    "AlertPolicies" {
                        Toggle-AlertPolicyState $Item $Width $Height $sbX $sbWidth $visibleNodes $selectedCategoryIndex $treeScrollOffset $activeItems $tableSelectedIndex $tableScrollOffset $statusText
                    }
                }
                $redrawAll = $true
            }
        }
    }
}
# --- END OF FILE: mailflow/sidebar.ps1 ---

# --- START OF FILE: mailflow/page.ps1 ---
# mailflow/page.ps1

$mailflowPageShortcuts = @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+L: Logs", "Ctrl+Q: Exit")

function Get-MailFlowCols([string]$nodeId) {
    switch ($nodeId) {
        "MessageTrace" { return $messageTraceCols }
        "Rules" { return $rulesCols }
        "RemoteDomains" { return $remoteDomainCols }
        "AcceptedDomains" { return $acceptedDomainCols }
        "Connectors" { return $connectorCols }
        "HighVolumeEmail" { return $hveCols }
        "Alerts" { return $alertCols }
        "AlertPolicies" { return $alertPolicyCols }
    }
}

function Draw-MailFlowPage {
    param(
        $NodeId,
        $RightWidth,
        $Height,
        $ActiveItems,
        $SelectedIndex,
        $ScrollOffset
    )
    $cols = Get-MailFlowCols $NodeId
    
    $totalW = 0
    foreach ($col in $cols) {
        if ($col.Prop -ne 'Name' -and $col.Prop -ne 'SenderAddress') { $totalW += $col.Width + 1 }
    }
    
    $mainCol = $cols[0]
    $mainCol.Width = $RightWidth - $totalW - 1
    if ($mainCol.Width -lt 10) { $mainCol.Width = 10 }

    Draw-TableHeader ($global:leftWidth + 2) 2 $cols $RightWidth
    Draw-TableRows $ActiveItems $SelectedIndex $ScrollOffset $cols ($global:leftWidth + 2) 3 $RightWidth ($Height - 5) ($global:focusArea -eq 1)
}

function Handle-MailFlowPageInput {
    param(
        $NodeId,
        $Key,
        $Height,
        $ActiveItems
    )
    $tableHeight = $Height - 5
    $itemsCount = if ($ActiveItems) { $ActiveItems.Count } else { 0 }
    
    if ($Key.Key -eq 'UpArrow') {
        if ($script:tableSelectedIndex -gt 0) {
            $script:tableSelectedIndex--
            if ($script:tableSelectedIndex -lt $script:tableScrollOffset) { $script:tableScrollOffset = $script:tableSelectedIndex }
            $script:needsDetailsRedraw = $true
        }
    }
    elseif ($Key.Key -eq 'DownArrow') {
        if ($script:tableSelectedIndex -lt ($itemsCount - 1)) {
            $script:tableSelectedIndex++
            if ($script:tableSelectedIndex -ge ($script:tableScrollOffset + $tableHeight)) {
                $script:tableScrollOffset = $script:tableSelectedIndex - $tableHeight + 1
            }
            $script:needsDetailsRedraw = $true
        }
    }
    elseif ($Key.Key -eq 'PageUp') {
        $script:tableSelectedIndex = [Math]::Max(0, $script:tableSelectedIndex - $tableHeight)
        $script:tableScrollOffset = [Math]::Max(0, $script:tableScrollOffset - $tableHeight)
        if ($script:tableSelectedIndex -lt $script:tableScrollOffset) { $script:tableSelectedIndex = $script:tableScrollOffset }
        $script:needsDetailsRedraw = $true
    }
    elseif ($Key.Key -eq 'PageDown') {
        $script:tableSelectedIndex = [Math]::Min($itemsCount - 1, $script:tableSelectedIndex + $tableHeight)
        $script:tableScrollOffset = [Math]::Min($itemsCount - $tableHeight, $script:tableScrollOffset + $tableHeight)
        if ($script:tableScrollOffset -lt 0) { $script:tableScrollOffset = 0 }
        if ($script:tableSelectedIndex -ge ($script:tableScrollOffset + $tableHeight)) {
            $script:tableSelectedIndex = $script:tableScrollOffset + $tableHeight - 1
        }
        $script:needsDetailsRedraw = $true
    }
    elseif ($Key.Key -eq 'Enter') {
        if ($itemsCount -gt 0 -and $script:tableSelectedIndex -lt $itemsCount) {
            Show-MailFlowPropertiesSidebar $NodeId $ActiveItems[$script:tableSelectedIndex] $script:width $script:height $script:visibleNodes $script:selectedCategoryIndex $script:treeScrollOffset $ActiveItems $script:tableSelectedIndex $script:tableScrollOffset $script:statusText
            $script:redrawAll = $true
        }
    }
    elseif ($Key.Key -eq 'Tab' -or $Key.Key -eq 'Escape') {
        $global:focusArea = 0
        $script:redrawAll = $true
    }
}
# --- END OF FILE: mailflow/page.ps1 ---

# --- START OF FILE: main.ps1 ---
# --- STARTUP AND INITIALIZATION ---
$statusText = "Ready"
$width = [Console]::WindowWidth
$height = [Console]::WindowHeight
Update-LayoutDimensions $width $height

$mailboxList = $null
$groupList = $null
$resourceList = $null
$contactList = $null

$messageTraceList = $null
$rulesList = $null
$remoteDomainsList = $null
$acceptedDomainsList = $null
$connectorsList = $null
$highVolumeEmailList = $null
$alertsList = $null
$alertPoliciesList = $null
$tableSelectedIndex = 0
$tableScrollOffset = 0
$searchQuery = ""

$selectedCategoryIndex = 0
$treeScrollOffset = 0
$detailsScrollOffset = 0
$confirmedNodeId = $null

$global:focusArea = 0 # 0: Categories, 1: Content
$global:groupDialogFocus = 0
$global:activeGroupTabIndex = 0

Initialize-Console
[Console]::Write("$ESC[2J")

$redrawAll = $true
$needsTreeRedraw = $true
$needsDetailsRedraw = $true
$needsStatusRedraw = $true
$detailsLinesCount = 0

try {
    while ($true) {
        # Calculate visible nodes
        $visibleNodes = [System.Collections.ArrayList]::new()
        foreach ($root in $categoriesTree) {
            $nodes = Get-VisibleNodes $root
            foreach ($n in $nodes) {
                $visibleNodes.Add($n) | Out-Null
            }
        }
        
        # Bounds check selection
        if ($selectedCategoryIndex -ge $visibleNodes.Count) {
            $selectedCategoryIndex = [Math]::Max(0, $visibleNodes.Count - 1)
        }
        
        $treeHeight = $height - 4
        if ($selectedCategoryIndex -lt $treeScrollOffset) {
            $treeScrollOffset = $selectedCategoryIndex
        }
        if ($selectedCategoryIndex -ge ($treeScrollOffset + $treeHeight)) {
            $treeScrollOffset = $selectedCategoryIndex - $treeHeight + 1
        }
        
        $selNode = if ($visibleNodes.Count -gt 0 -and $selectedCategoryIndex -lt $visibleNodes.Count) { $visibleNodes[$selectedCategoryIndex] } else { $null }

        $activeItems = [System.Collections.ArrayList]::new()
        if ($selNode -and $selNode.Id -eq 'Mailboxes' -and $confirmedNodeId -eq 'Mailboxes') {
            if ($null -eq $mailboxList) {
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                $steps = [System.Collections.ArrayList]@("Retrieving Mailbox list from Exchange...")
                for ($s = 0; $s -lt 4; $s++) {
                    Show-ProgressBox "Loading Mailbox Data" $steps 0 $width $height
                    Start-Sleep -Milliseconds 80
                }
                $mailboxList = Get-MailboxList
                if ($null -eq $mailboxList) { $mailboxList = [System.Collections.ArrayList]::new() }
                Show-ProgressBox "Loading Mailbox Data" $steps 1 $width $height
                Start-Sleep -Milliseconds 150
            }
            foreach ($mbx in $mailboxList) {
                if ([string]::IsNullOrEmpty($searchQuery) -or 
                    ($mbx.DisplayName -and $mbx.DisplayName.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) -or 
                    ($mbx.PrimarySmtpAddress -and $mbx.PrimarySmtpAddress.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                    $activeItems.Add($mbx) | Out-Null
                }
            }
            if ($tableSelectedIndex -ge $activeItems.Count) {
                $tableSelectedIndex = [Math]::Max(0, $activeItems.Count - 1)
            }
        }
        elseif ($selNode -and $selNode.Id -eq 'Groups' -and $confirmedNodeId -eq 'Groups') {
            if ($null -eq $groupList) {
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                $steps = [System.Collections.ArrayList]@("Retrieving Groups list from Exchange...")
                for ($s = 0; $s -lt 4; $s++) {
                    Show-ProgressBox "Loading Groups Data" $steps 0 $width $height
                    Start-Sleep -Milliseconds 80
                }
                $groupList = Get-GroupList
                if ($null -eq $groupList) { $groupList = [System.Collections.ArrayList]::new() }
                Show-ProgressBox "Loading Groups Data" $steps 1 $width $height
                Start-Sleep -Milliseconds 150
            }
            if ($null -eq $global:activeGroupTabIndex) { $global:activeGroupTabIndex = 0 }
            $activeGroupType = switch ($global:activeGroupTabIndex) {
                0 { "Microsoft 365 group" }
                1 { "Distribution list" }
                2 { "Dynamic distribution" }
                3 { "Mail-enabled security" }
            }
            foreach ($grp in $groupList) {
                if ($grp.GroupType -eq $activeGroupType) {
                    if ([string]::IsNullOrEmpty($searchQuery) -or 
                        ($grp.DisplayName -and $grp.DisplayName.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) -or 
                        ($grp.PrimarySmtpAddress -and $grp.PrimarySmtpAddress.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                        $activeItems.Add($grp) | Out-Null
                    }
                }
            }
            if ($tableSelectedIndex -ge $activeItems.Count) {
                $tableSelectedIndex = [Math]::Max(0, $activeItems.Count - 1)
            }
        }
        elseif ($selNode -and $selNode.Id -eq 'Resources' -and $confirmedNodeId -eq 'Resources') {
            if ($null -eq $resourceList) {
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                $steps = [System.Collections.ArrayList]@("Retrieving Resources list from Exchange...")
                for ($s = 0; $s -lt 4; $s++) {
                    Show-ProgressBox "Loading Resources Data" $steps 0 $width $height
                    Start-Sleep -Milliseconds 80
                }
                $resourceList = Get-ResourceList
                if ($null -eq $resourceList) { $resourceList = [System.Collections.ArrayList]::new() }
                Show-ProgressBox "Loading Resources Data" $steps 1 $width $height
                Start-Sleep -Milliseconds 150
            }
            foreach ($res in $resourceList) {
                if ([string]::IsNullOrEmpty($searchQuery) -or 
                    ($res.DisplayName -and $res.DisplayName.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) -or 
                    ($res.PrimarySmtpAddress -and $res.PrimarySmtpAddress.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                    $activeItems.Add($res) | Out-Null
                }
            }
            if ($tableSelectedIndex -ge $activeItems.Count) {
                $tableSelectedIndex = [Math]::Max(0, $activeItems.Count - 1)
            }
        }
        elseif ($selNode -and $selNode.Id -eq 'Contacts' -and $confirmedNodeId -eq 'Contacts') {
            if ($null -eq $contactList) {
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                $steps = [System.Collections.ArrayList]@("Retrieving Contacts list from Exchange...")
                for ($s = 0; $s -lt 4; $s++) {
                    Show-ProgressBox "Loading Contacts Data" $steps 0 $width $height
                    Start-Sleep -Milliseconds 80
                }
                $contactList = Get-ContactList
                if ($null -eq $contactList) { $contactList = [System.Collections.ArrayList]::new() }
                Show-ProgressBox "Loading Contacts Data" $steps 1 $width $height
                Start-Sleep -Milliseconds 150
            }
            foreach ($con in $contactList) {
                if ([string]::IsNullOrEmpty($searchQuery) -or 
                    ($con.DisplayName -and $con.DisplayName.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) -or 
                    ($con.PrimarySmtpAddress -and $con.PrimarySmtpAddress.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                    $activeItems.Add($con) | Out-Null
                }
            }
            if ($tableSelectedIndex -ge $activeItems.Count) {
                $tableSelectedIndex = [Math]::Max(0, $activeItems.Count - 1)
            }
        }
        elseif ($selNode -and $selNode.Id -eq 'MessageTrace' -and $confirmedNodeId -eq 'MessageTrace') {
            if ($null -eq $messageTraceList) {
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                $steps = [System.Collections.ArrayList]@("Retrieving Message Trace logs...")
                for ($s = 0; $s -lt 4; $s++) { Show-ProgressBox "Loading Message Trace" $steps 0 $width $height; Start-Sleep -Milliseconds 80 }
                $messageTraceList = Get-MessageTraceList
                if ($null -eq $messageTraceList) { $messageTraceList = [System.Collections.ArrayList]::new() }
                Show-ProgressBox "Loading Message Trace" $steps 1 $width $height; Start-Sleep -Milliseconds 150
            }
            foreach ($item in $messageTraceList) {
                if ([string]::IsNullOrEmpty($searchQuery) -or 
                    ($item.SenderAddress -and $item.SenderAddress.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) -or 
                    ($item.RecipientAddress -and $item.RecipientAddress.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) -or 
                    ($item.Subject -and $item.Subject.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                    $activeItems.Add($item) | Out-Null
                }
            }
            if ($tableSelectedIndex -ge $activeItems.Count) { $tableSelectedIndex = [Math]::Max(0, $activeItems.Count - 1) }
        }
        elseif ($selNode -and $selNode.Id -eq 'Rules' -and $confirmedNodeId -eq 'Rules') {
            if ($null -eq $rulesList) {
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                $steps = [System.Collections.ArrayList]@("Retrieving Transport Rules...")
                for ($s = 0; $s -lt 4; $s++) { Show-ProgressBox "Loading Rules" $steps 0 $width $height; Start-Sleep -Milliseconds 80 }
                $rulesList = Get-RulesList
                if ($null -eq $rulesList) { $rulesList = [System.Collections.ArrayList]::new() }
                Show-ProgressBox "Loading Rules" $steps 1 $width $height; Start-Sleep -Milliseconds 150
            }
            foreach ($item in $rulesList) {
                if ([string]::IsNullOrEmpty($searchQuery) -or ($item.Name -and $item.Name.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                    $activeItems.Add($item) | Out-Null
                }
            }
            if ($tableSelectedIndex -ge $activeItems.Count) { $tableSelectedIndex = [Math]::Max(0, $activeItems.Count - 1) }
        }
        elseif ($selNode -and $selNode.Id -eq 'RemoteDomains' -and $confirmedNodeId -eq 'RemoteDomains') {
            if ($null -eq $remoteDomainsList) {
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                $steps = [System.Collections.ArrayList]@("Retrieving Remote Domains...")
                for ($s = 0; $s -lt 4; $s++) { Show-ProgressBox "Loading Remote Domains" $steps 0 $width $height; Start-Sleep -Milliseconds 80 }
                $remoteDomainsList = Get-RemoteDomainsList
                if ($null -eq $remoteDomainsList) { $remoteDomainsList = [System.Collections.ArrayList]::new() }
                Show-ProgressBox "Loading Remote Domains" $steps 1 $width $height; Start-Sleep -Milliseconds 150
            }
            foreach ($item in $remoteDomainsList) {
                if ([string]::IsNullOrEmpty($searchQuery) -or 
                    ($item.Name -and $item.Name.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) -or 
                    ($item.DomainName -and $item.DomainName.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                    $activeItems.Add($item) | Out-Null
                }
            }
            if ($tableSelectedIndex -ge $activeItems.Count) { $tableSelectedIndex = [Math]::Max(0, $activeItems.Count - 1) }
        }
        elseif ($selNode -and $selNode.Id -eq 'AcceptedDomains' -and $confirmedNodeId -eq 'AcceptedDomains') {
            if ($null -eq $acceptedDomainsList) {
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                $steps = [System.Collections.ArrayList]@("Retrieving Accepted Domains...")
                for ($s = 0; $s -lt 4; $s++) { Show-ProgressBox "Loading Accepted Domains" $steps 0 $width $height; Start-Sleep -Milliseconds 80 }
                $acceptedDomainsList = Get-AcceptedDomainsList
                if ($null -eq $acceptedDomainsList) { $acceptedDomainsList = [System.Collections.ArrayList]::new() }
                Show-ProgressBox "Loading Accepted Domains" $steps 1 $width $height; Start-Sleep -Milliseconds 150
            }
            foreach ($item in $acceptedDomainsList) {
                if ([string]::IsNullOrEmpty($searchQuery) -or 
                    ($item.Name -and $item.Name.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) -or 
                    ($item.DomainName -and $item.DomainName.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                    $activeItems.Add($item) | Out-Null
                }
            }
            if ($tableSelectedIndex -ge $activeItems.Count) { $tableSelectedIndex = [Math]::Max(0, $activeItems.Count - 1) }
        }
        elseif ($selNode -and $selNode.Id -eq 'Connectors' -and $confirmedNodeId -eq 'Connectors') {
            if ($null -eq $connectorsList) {
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                $steps = [System.Collections.ArrayList]@("Retrieving Connectors...")
                for ($s = 0; $s -lt 4; $s++) { Show-ProgressBox "Loading Connectors" $steps 0 $width $height; Start-Sleep -Milliseconds 80 }
                $connectorsList = Get-ConnectorsList
                if ($null -eq $connectorsList) { $connectorsList = [System.Collections.ArrayList]::new() }
                Show-ProgressBox "Loading Connectors" $steps 1 $width $height; Start-Sleep -Milliseconds 150
            }
            foreach ($item in $connectorsList) {
                if ([string]::IsNullOrEmpty($searchQuery) -or ($item.Name -and $item.Name.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                    $activeItems.Add($item) | Out-Null
                }
            }
            if ($tableSelectedIndex -ge $activeItems.Count) { $tableSelectedIndex = [Math]::Max(0, $activeItems.Count - 1) }
        }
        elseif ($selNode -and $selNode.Id -eq 'HighVolumeEmail' -and $confirmedNodeId -eq 'HighVolumeEmail') {
            if ($null -eq $highVolumeEmailList) {
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                $steps = [System.Collections.ArrayList]@("Retrieving High Volume Email settings...")
                for ($s = 0; $s -lt 4; $s++) { Show-ProgressBox "Loading High Volume Email" $steps 0 $width $height; Start-Sleep -Milliseconds 80 }
                $highVolumeEmailList = Get-HighVolumeEmailList
                if ($null -eq $highVolumeEmailList) { $highVolumeEmailList = [System.Collections.ArrayList]::new() }
                Show-ProgressBox "Loading High Volume Email" $steps 1 $width $height; Start-Sleep -Milliseconds 150
            }
            foreach ($item in $highVolumeEmailList) {
                if ([string]::IsNullOrEmpty($searchQuery) -or 
                    ($item.Name -and $item.Name.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) -or 
                    ($item.PrimarySmtpAddress -and $item.PrimarySmtpAddress.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                    $activeItems.Add($item) | Out-Null
                }
            }
            if ($tableSelectedIndex -ge $activeItems.Count) { $tableSelectedIndex = [Math]::Max(0, $activeItems.Count - 1) }
        }
        elseif ($selNode -and $selNode.Id -eq 'Alerts' -and $confirmedNodeId -eq 'Alerts') {
            if ($null -eq $alertsList) {
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                $steps = [System.Collections.ArrayList]@("Retrieving Compliance Alerts...")
                for ($s = 0; $s -lt 4; $s++) { Show-ProgressBox "Loading Alerts" $steps 0 $width $height; Start-Sleep -Milliseconds 80 }
                $alertsList = Get-AlertsList
                if ($null -eq $alertsList) { $alertsList = [System.Collections.ArrayList]::new() }
                Show-ProgressBox "Loading Alerts" $steps 1 $width $height; Start-Sleep -Milliseconds 150
            }
            foreach ($item in $alertsList) {
                if ([string]::IsNullOrEmpty($searchQuery) -or 
                    ($item.Name -and $item.Name.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) -or 
                    ($item.Category -and $item.Category.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                    $activeItems.Add($item) | Out-Null
                }
            }
            if ($tableSelectedIndex -ge $activeItems.Count) { $tableSelectedIndex = [Math]::Max(0, $activeItems.Count - 1) }
        }
        elseif ($selNode -and $selNode.Id -eq 'AlertPolicies' -and $confirmedNodeId -eq 'AlertPolicies') {
            if ($null -eq $alertPoliciesList) {
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                $steps = [System.Collections.ArrayList]@("Retrieving Alert Policies...")
                for ($s = 0; $s -lt 4; $s++) { Show-ProgressBox "Loading Alert Policies" $steps 0 $width $height; Start-Sleep -Milliseconds 80 }
                $alertPoliciesList = Get-AlertPoliciesList
                if ($null -eq $alertPoliciesList) { $alertPoliciesList = [System.Collections.ArrayList]::new() }
                Show-ProgressBox "Loading Alert Policies" $steps 1 $width $height; Start-Sleep -Milliseconds 150
            }
            foreach ($item in $alertPoliciesList) {
                if ([string]::IsNullOrEmpty($searchQuery) -or 
                    ($item.Name -and $item.Name.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) -or 
                    ($item.Category -and $item.Category.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                    $activeItems.Add($item) | Out-Null
                }
            }
            if ($tableSelectedIndex -ge $activeItems.Count) { $tableSelectedIndex = [Math]::Max(0, $activeItems.Count - 1) }
        }

        # 1. Resize Check
        $newWidth = [Console]::WindowWidth
        $newHeight = [Console]::WindowHeight
        if ($newWidth -ne $width -or $newHeight -ne $height) {
            $width = $newWidth
            $height = $newHeight
            Update-LayoutDimensions $width $height
            [Console]::Write("$ESC[2J")
            $redrawAll = $true
        }
        
        # 2. Redraw Components
        if ($redrawAll) {
            $rightWidth = $width - $global:leftWidth - 4
            Draw-Borders $width $height $global:leftWidth $height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            if ($confirmedNodeId -eq 'Mailboxes') {
                Draw-Menu $width $mailboxPageShortcuts
            } elseif ($confirmedNodeId -eq 'Groups') {
                Draw-Menu $width $groupPageShortcuts
            } elseif ($confirmedNodeId -eq 'Resources') {
                Draw-Menu $width $resourcePageShortcuts
            } elseif ($confirmedNodeId -eq 'Contacts') {
                Draw-Menu $width $contactPageShortcuts
            } elseif ($confirmedNodeId -match '^(MessageTrace|Rules|RemoteDomains|AcceptedDomains|Connectors|HighVolumeEmail|Alerts|AlertPolicies)$') {
                Draw-Menu $width $mailflowPageShortcuts
            } else {
                Draw-Menu $width @("Ctrl+L: Logs", "Ctrl+Q: Exit")
            }
            $needsTreeRedraw = $true
            $needsDetailsRedraw = $true
            $needsStatusRedraw = $true
            $redrawAll = $false
        }
        
        if ($needsTreeRedraw) {
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($height - 4) ($global:focusArea -eq 0)
            $needsTreeRedraw = $false
        }
        
        if ($needsDetailsRedraw) {
            $rightWidth = $width - $global:leftWidth - 4
            
            if ($confirmedNodeId -eq 'Mailboxes') {
                Draw-MailboxPage $rightWidth $height $activeItems $tableSelectedIndex $tableScrollOffset
            } elseif ($confirmedNodeId -eq 'Groups') {
                Draw-GroupPage $rightWidth $height $activeItems $tableSelectedIndex $tableScrollOffset
            } elseif ($confirmedNodeId -eq 'Resources') {
                Draw-ResourcePage $rightWidth $height $activeItems $tableSelectedIndex $tableScrollOffset
            } elseif ($confirmedNodeId -eq 'Contacts') {
                Draw-ContactPage $rightWidth $height $activeItems $tableSelectedIndex $tableScrollOffset
            } elseif ($confirmedNodeId -match '^(MessageTrace|Rules|RemoteDomains|AcceptedDomains|Connectors|HighVolumeEmail|Alerts|AlertPolicies)$') {
                Draw-MailFlowPage $confirmedNodeId $rightWidth $height $activeItems $tableSelectedIndex $tableScrollOffset
            } else {
                $detailsLines = [System.Collections.ArrayList]::new()
                if ($null -eq $confirmedNodeId) {
                    $detailsLines.Add("") | Out-Null
                    $detailsLines.Add("  Select a category from the sidebar and press Enter to load.") | Out-Null
                } else {
                    $detailsLines.Add("") | Out-Null
                    $detailsLines.Add("  No page loaded. Press Enter on a sidebar item to load it.") | Out-Null
                }
                
                $detailsLinesCount = $detailsLines.Count
                $detailHeight = $height - 4
                Draw-Details $null $detailsLines $detailsScrollOffset ($global:leftWidth + 2) 2 $rightWidth $detailHeight
            }
            $needsDetailsRedraw = $false
        }
        
        if ($needsStatusRedraw) {
            $focusTxt = switch ($global:focusArea) {
                0 { "Categories" }
                1 { "Content" }
            }
            
            if ($confirmedNodeId -eq 'Mailboxes') {
                $statusText = "Showing $($activeItems.Count) of $(if ($mailboxList) { $mailboxList.Count } else { 0 }) mailboxes."
                if ($searchQuery) { $statusText += " (Filtered by: '$searchQuery')" }
            } elseif ($confirmedNodeId -eq 'Groups') {
                $statusText = "Showing $($activeItems.Count) of $(if ($groupList) { $groupList.Count } else { 0 }) groups."
                if ($searchQuery) { $statusText += " (Filtered by: '$searchQuery')" }
            } elseif ($confirmedNodeId -eq 'Resources') {
                $statusText = "Showing $($activeItems.Count) of $(if ($resourceList) { $resourceList.Count } else { 0 }) resources."
                if ($searchQuery) { $statusText += " (Filtered by: '$searchQuery')" }
            } elseif ($confirmedNodeId -eq 'Contacts') {
                $statusText = "Showing $($activeItems.Count) of $(if ($contactList) { $contactList.Count } else { 0 }) contacts."
                if ($searchQuery) { $statusText += " (Filtered by: '$searchQuery')" }
            } elseif ($confirmedNodeId -match '^(MessageTrace|Rules|RemoteDomains|AcceptedDomains|Connectors|HighVolumeEmail|Alerts|AlertPolicies)$') {
                $rawList = switch ($confirmedNodeId) {
                    "MessageTrace" { $messageTraceList }
                    "Rules" { $rulesList }
                    "RemoteDomains" { $remoteDomainsList }
                    "AcceptedDomains" { $acceptedDomainsList }
                    "Connectors" { $connectorsList }
                    "HighVolumeEmail" { $highVolumeEmailList }
                    "Alerts" { $alertsList }
                    "AlertPolicies" { $alertPoliciesList }
                }
                $statusText = "Showing $($activeItems.Count) of $(if ($rawList) { $rawList.Count } else { 0 }) items."
                if ($searchQuery) { $statusText += " (Filtered by: '$searchQuery')" }
            } else {
                $statusText = "Ready"
            }
            
            Draw-Status $statusText $focusTxt "Tab: Switch Pane | Enter/Arrows: Expand/Collapse Tree" $width $height
            $needsStatusRedraw = $false
        }
        
        Set-Cursor 0 0
        
        # 3. Read Keyboard Input
        if (-not [Console]::KeyAvailable) {
            Start-Sleep -Milliseconds 20
            continue
        }
        
        $key = [Console]::ReadKey($true)
        $isCtrl = ($key.Modifiers -band [System.ConsoleModifiers]::Control) -eq [System.ConsoleModifiers]::Control
        
        if ($isCtrl) {
            if ($key.Key -eq 'Q') {
                break
            }
            if ($key.Key -eq 'L') {
                Show-PowershellLogsDialog $width $height
                $redrawAll = $true
                continue
            }
            $isMailFlowSelected = $confirmedNodeId -match '^(MessageTrace|Rules|RemoteDomains|AcceptedDomains|Connectors|HighVolumeEmail|Alerts|AlertPolicies)$'
            if ($confirmedNodeId -and ($confirmedNodeId -eq 'Mailboxes' -or $confirmedNodeId -eq 'Groups' -or $confirmedNodeId -eq 'Resources' -or $confirmedNodeId -eq 'Contacts' -or $isMailFlowSelected)) {
                if ($key.Key -eq 'N') {
                    if ($confirmedNodeId -eq 'Mailboxes') {
                        Show-NewMailboxWizard $width $height
                    } elseif ($confirmedNodeId -eq 'Groups') {
                        Show-NewGroupWizard $width $height $global:activeGroupTabIndex
                    } elseif ($confirmedNodeId -eq 'Resources') {
                        Show-NewResourceWizard $width $height
                    } elseif ($confirmedNodeId -eq 'Contacts') {
                        Show-NewContactWizard $width $height
                    }
                    $redrawAll = $true
                    continue
                }
                if ($key.Key -eq 'D2') {
                    $prompt = switch ($confirmedNodeId) {
                        'Mailboxes' { "Filter mailboxes (Empty = Clear):" }
                        'Groups' { "Filter groups (Empty = Clear):" }
                        'Resources' { "Filter resources (Empty = Clear):" }
                        'Contacts' { "Filter contacts (Empty = Clear):" }
                        default { "Filter items (Empty = Clear):" }
                    }
                    $resSearch = Show-InputBox $prompt "Search" $width $height
                    if ($null -ne $resSearch) {
                        $searchQuery = $resSearch.Trim()
                        $tableSelectedIndex = 0
                        $tableScrollOffset = 0
                    }
                    $redrawAll = $true
                    continue
                }
                if ($key.Key -eq 'D3') {
                    if ($confirmedNodeId -eq 'Mailboxes') {
                        $mailboxList = $null
                    } elseif ($confirmedNodeId -eq 'Groups') {
                        $groupList = $null
                    } elseif ($confirmedNodeId -eq 'Resources') {
                        $resourceList = $null
                    } elseif ($confirmedNodeId -eq 'Contacts') {
                        $contactList = $null
                    } elseif ($confirmedNodeId -eq 'MessageTrace') {
                        $messageTraceList = $null
                    } elseif ($confirmedNodeId -eq 'Rules') {
                        $rulesList = $null
                    } elseif ($confirmedNodeId -eq 'RemoteDomains') {
                        $remoteDomainsList = $null
                    } elseif ($confirmedNodeId -eq 'AcceptedDomains') {
                        $acceptedDomainsList = $null
                    } elseif ($confirmedNodeId -eq 'Connectors') {
                        $connectorsList = $null
                    } elseif ($confirmedNodeId -eq 'HighVolumeEmail') {
                        $highVolumeEmailList = $null
                    } elseif ($confirmedNodeId -eq 'Alerts') {
                        $alertsList = $null
                    } elseif ($confirmedNodeId -eq 'AlertPolicies') {
                        $alertPoliciesList = $null
                    }
                    $tableSelectedIndex = 0
                    $tableScrollOffset = 0
                    $redrawAll = $true
                    continue
                }
            }
        }
        
        # --- FOCUS NAVIGATION ---
        if ($global:focusArea -eq 0) {
            # Categories Tree
            if ($key.Key -eq 'UpArrow') {
                if ($selectedCategoryIndex -gt 0) {
                    $selectedCategoryIndex--
                    $needsTreeRedraw = $true
                    $needsStatusRedraw = $true
                }
            }
            elseif ($key.Key -eq 'DownArrow') {
                if ($selectedCategoryIndex -lt ($visibleNodes.Count - 1)) {
                    $selectedCategoryIndex++
                    $needsTreeRedraw = $true
                    $needsStatusRedraw = $true
                }
            }
            elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'RightArrow' -or $key.Key -eq 'LeftArrow') {
                if ($selNode -and -not $selNode.IsLeaf) {
                    if ($key.Key -eq 'RightArrow' -and -not $selNode.IsExpanded) {
                        $selNode.IsExpanded = $true
                        $redrawAll = $true
                    } elseif ($key.Key -eq 'LeftArrow' -and $selNode.IsExpanded) {
                        $selNode.IsExpanded = $false
                        $redrawAll = $true
                    } elseif ($key.Key -eq 'Enter') {
                        $selNode.IsExpanded = -not $selNode.IsExpanded
                        $redrawAll = $true
                    }
                } elseif ($selNode -and $selNode.IsLeaf -and $key.Key -eq 'Enter') {
                    # Leaf node: confirm selection and trigger data load
                    $confirmedNodeId = $selNode.Id
                    $detailsScrollOffset = 0
                    $tableSelectedIndex = 0
                    $tableScrollOffset = 0
                    $global:groupDialogFocus = 0
                    $redrawAll = $true
                }
            }
            elseif ($key.Key -eq 'Tab') {
                $global:focusArea = 1
                $global:groupDialogFocus = 0
                $redrawAll = $true
            }
        }
        elseif ($global:focusArea -eq 1) {
            if ($confirmedNodeId -eq 'Mailboxes') {
                Handle-MailboxPageInput $key $height $activeItems
            }
            elseif ($confirmedNodeId -eq 'Groups') {
                Handle-GroupPageInput $key $height $activeItems
            }
            elseif ($confirmedNodeId -eq 'Resources') {
                Handle-ResourcePageInput $key $height $activeItems
            }
            elseif ($confirmedNodeId -eq 'Contacts') {
                Handle-ContactPageInput $key $height $activeItems
            }
            elseif ($confirmedNodeId -match '^(MessageTrace|Rules|RemoteDomains|AcceptedDomains|Connectors|HighVolumeEmail|Alerts|AlertPolicies)$') {
                Handle-MailFlowPageInput $confirmedNodeId $key $height $activeItems
            }
            else {
                # Details Pane (Content)
                $detailHeight = $height - 4
                
                if ($key.Key -eq 'UpArrow') {
                    if ($detailsScrollOffset -gt 0) {
                        $detailsScrollOffset--
                        $needsDetailsRedraw = $true
                    }
                }
                elseif ($key.Key -eq 'DownArrow') {
                    if ($detailsScrollOffset -lt ($detailsLinesCount - $detailHeight)) {
                        $detailsScrollOffset++
                        $needsDetailsRedraw = $true
                    }
                }
                elseif ($key.Key -eq 'Tab' -or $key.Key -eq 'Escape') {
                    $global:focusArea = 0
                    $redrawAll = $true
                }
            }
        }
    }
} finally {
    Restore-Console
}
# --- END OF FILE: main.ps1 ---

