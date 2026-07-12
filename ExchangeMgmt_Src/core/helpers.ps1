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

