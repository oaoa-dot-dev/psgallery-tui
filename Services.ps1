# PowerShell TUI Services Manager Main Driver
# Run this script to start the Services console interface.
# Author: Antigravity

$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
Import-Module (Join-Path $scriptPath "TuiLibrary.psm1") -Force -DisableNameChecking
. (Join-Path $scriptPath "AboutDialog.ps1")

# --- DATA RETRIEVAL ---
function Get-ServicesList {
    return [System.Collections.ArrayList]::new((Get-CimInstance Win32_Service | Sort-Object DisplayName))
}

# --- CATEGORIES TREE ---
$categoriesTree = @(
    [PSCustomObject]@{ Id = "All"; Label = "All Services"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Id = "Running"; Label = "Running"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Id = "Stopped"; Label = "Stopped"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Id = "Auto"; Label = "Automatic"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Id = "Manual"; Label = "Manual"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Id = "Disabled"; Label = "Disabled"; Level = 0; IsLeaf = $true }
)

$serviceCols = @(
    @{ Label = "Display Name"; Prop = "DisplayName"; Align = "Left"; Width = 30 }
    @{ Label = "Service Name"; Prop = "Name"; Align = "Left"; Width = 15 }
    @{ Label = "Status"; Prop = "State"; Align = "Left"; Width = 10 }
    @{ Label = "Startup Type"; Prop = "StartMode"; Align = "Left"; Width = 12 }
    @{ Label = "Log On As"; Prop = "StartName"; Align = "Left"; Width = 20 }
)

$serviceRowColorScript = {
    param($item)
    if ($item.State -eq 'Running') {
        return 'GreenRow'
    }
    return 'Reset'
}

# --- STARTUP AND INITIALIZATION ---
$statusText = "Querying services information..."
$width = [Console]::WindowWidth
$height = [Console]::WindowHeight
Update-LayoutDimensions $width $height

$servicesList = Get-ServicesList
$selectedCategoryIndex = 0

$tableSelectedIndex = 0
$tableScrollOffset = 0
$detailsScrollOffset = 0

$global:focusArea = 0 # 0: Categories, 1: Table, 2: Details

Initialize-Console
[Console]::Write("$ESC[2J")

$redrawAll = $true
$needsTreeRedraw = $true
$needsTableRedraw = $true
$needsDetailsRedraw = $true
$needsStatusRedraw = $true

try {
    while ($true) {
        # Filter services
        $cat = $categoriesTree[$selectedCategoryIndex]
        $activeItems = [System.Collections.ArrayList]::new()
        
        foreach ($srv in $servicesList) {
            $matchCat = switch ($cat.Id) {
                "All"      { $true }
                "Running"  { $srv.State -eq 'Running' }
                "Stopped"  { $srv.State -eq 'Stopped' }
                "Auto"     { $srv.StartMode -eq 'Auto' }
                "Manual"   { $srv.StartMode -eq 'Manual' }
                "Disabled" { $srv.StartMode -eq 'Disabled' }
            }
            if ($matchCat) { $activeItems.Add($srv) | Out-Null }
        }
        
        # Bounds check selection
        if ($tableSelectedIndex -ge $activeItems.Count) {
            $tableSelectedIndex = [Math]::Max(0, $activeItems.Count - 1)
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
            Draw-Borders $width $height $global:leftWidth $global:mainHeight $global:focusArea "CATEGORIES" "SYSTEM SERVICES" "SERVICE DESCRIPTION"
            Draw-Menu $width @("S: Start", "T: Stop", "P: Pause", "R: Restart", "A: Auto", "M: Manual", "D: Disable", "I: Info", "Ctrl+Q: Exit")
            $needsTreeRedraw = $true
            $needsTableRedraw = $true
            $needsDetailsRedraw = $true
            $needsStatusRedraw = $true
            $redrawAll = $false
        }
        
        if ($needsTreeRedraw) {
            Draw-TreeView ([System.Collections.ArrayList]::new($categoriesTree)) $selectedCategoryIndex 0 $global:leftWidth ($height - 4) ($global:focusArea -eq 0)
            $needsTreeRedraw = $false
        }
        
        if ($needsTableRedraw) {
            $rightWidth = $width - $global:leftWidth - 4
            
            # Dynamically size columns
            $totalW = 0
            foreach ($col in $serviceCols) {
                if ($col.Prop -ne 'DisplayName') { $totalW += $col.Width + 1 }
            }
            $nameCol = $serviceCols | Where-Object { $_.Prop -eq 'DisplayName' }
            if ($nameCol) {
                $nameCol.Width = $rightWidth - $totalW - 1
                if ($nameCol.Width -lt 10) { $nameCol.Width = 10 }
            }
            
            Draw-TableHeader ($global:leftWidth + 2) 2 $serviceCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $serviceCols ($global:leftWidth + 2) 3 $rightWidth ($global:mainHeight - 2) ($global:focusArea -eq 1) $serviceRowColorScript
            $needsTableRedraw = $false
        }
        
        if ($needsDetailsRedraw) {
            $rightWidth = $width - $global:leftWidth - 4
            $selectedItem = if ($activeItems.Count -gt 0 -and $tableSelectedIndex -lt $activeItems.Count) {
                $activeItems[$tableSelectedIndex]
            } else { $null }
            
            $detailsLines = [System.Collections.ArrayList]::new()
            if ($selectedItem) {
                $desc = if ($selectedItem.Description) { $selectedItem.Description } else { "No description available." }
                $wrappedDesc = Wrap-Text $desc ($rightWidth - 2)
                foreach ($line in $wrappedDesc) {
                    $detailsLines.Add($line) | Out-Null
                }
            } else {
                $detailsLines.Add("No service selected.") | Out-Null
            }
            
            $detailHeight = $height - $global:mainHeight - 4
            Draw-Details $null $detailsLines $detailsScrollOffset ($global:leftWidth + 2) ($global:mainHeight + 2) $rightWidth $detailHeight
            $needsDetailsRedraw = $false
        }
        
        if ($needsStatusRedraw) {
            $focusTxt = switch ($global:focusArea) {
                0 { "Categories" }
                1 { "Table" }
                2 { "Details" }
            }
            $statusText = "Services Count: $($activeItems.Count). Use hotkeys S/T/P/R/A/M/D to control states."
            Draw-Status $statusText $focusTxt "Tab: Switch Pane" $width $height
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
        }
        
        $char = $key.KeyChar.ToString().ToUpper()
        
        if ($char -eq 'S' -or $char -eq 'T' -or $char -eq 'P' -or $char -eq 'R' -or $char -eq 'A' -or $char -eq 'M' -or $char -eq 'D') {
            $selectedItem = if ($activeItems.Count -gt 0 -and $tableSelectedIndex -lt $activeItems.Count) {
                $activeItems[$tableSelectedIndex]
            } else { $null }
            
            if ($selectedItem) {
                $sName = $selectedItem.Name
                $actionDesc = switch ($char) {
                    'S' { "starting service" }
                    'T' { "stopping service" }
                    'P' { "pausing service" }
                    'R' { "restarting service" }
                    'A' { "setting Automatic startup for service" }
                    'M' { "setting Manual startup for service" }
                    'D' { "setting Disabled startup for service" }
                }
                
                $confirm = Show-InputBox "Type 'confirm' to confirm $actionDesc '$sName':" "Confirm Service Operation" $width $height
                if ($confirm -eq 'confirm') {
                    $statusText = "Executing operation on $sName..."
                    $needsStatusRedraw = $true
                    Draw-Status $statusText "" "" $width $height
                    
                    try {
                        switch ($char) {
                            'S' { Start-Service -Name $sName; $statusText = "Service started successfully." }
                            'T' { Stop-Service -Name $sName -Force; $statusText = "Service stopped successfully." }
                            'P' { Suspend-Service -Name $sName; $statusText = "Service paused." }
                            'R' { Restart-Service -Name $sName -Force; $statusText = "Service restarted successfully." }
                            'A' { Set-Service -Name $sName -StartupType Automatic; $statusText = "Startup changed to Automatic." }
                            'M' { Set-Service -Name $sName -StartupType Manual; $statusText = "Startup changed to Manual." }
                            'D' { Set-Service -Name $sName -StartupType Disabled; $statusText = "Startup changed to Disabled." }
                        }
                    } catch {
                        $statusText = "Operation failed: " + $_.Exception.Message
                    }
                    
                    # Rescan and update items
                    $servicesList = Get-ServicesList
                } else {
                    $statusText = "Operation cancelled."
                }
            }
            $redrawAll = $true
            continue
        }
        
        if ($char -eq 'I') {
            # Info popup
            $selectedItem = if ($activeItems.Count -gt 0 -and $tableSelectedIndex -lt $activeItems.Count) {
                $activeItems[$tableSelectedIndex]
            } else { $null }
            
            if ($selectedItem) {
                $details = @(
                    "Service Name: $($selectedItem.Name)"
                    "Display Name: $($selectedItem.DisplayName)"
                    "State:        $($selectedItem.State)"
                    "Start Mode:   $($selectedItem.StartMode)"
                    "Start Name:   $($selectedItem.StartName)"
                    "Path Name:    $($selectedItem.PathName)"
                    "Process ID:   $($selectedItem.ProcessId)"
                    "Description:  $($selectedItem.Description)"
                )
                $dialogItems = [System.Collections.ArrayList]::new()
                foreach ($d in $details) {
                    $dialogItems.Add([PSCustomObject]@{ Label = $d; Checked = $false }) | Out-Null
                }
                Show-CheckListDialog "Service Properties:" "Properties" $dialogItems $width $height -ReadOnly -HideSearch | Out-Null
            }
            $redrawAll = $true
            continue
        }
        
        # --- FOCUS NAVIGATION ---
        if ($global:focusArea -eq 0) {
            # Categories Tree
            if ($key.Key -eq 'UpArrow') {
                if ($selectedCategoryIndex -gt 0) {
                    $selectedCategoryIndex--
                    $tableSelectedIndex = 0
                    $tableScrollOffset = 0
                    $detailsScrollOffset = 0
                    $needsTreeRedraw = $true
                    $needsTableRedraw = $true
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'DownArrow') {
                if ($selectedCategoryIndex -lt ($categoriesTree.Count - 1)) {
                    $selectedCategoryIndex++
                    $tableSelectedIndex = 0
                    $tableScrollOffset = 0
                    $detailsScrollOffset = 0
                    $needsTreeRedraw = $true
                    $needsTableRedraw = $true
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'Tab') {
                if ($activeItems.Count -gt 0) {
                    $global:focusArea = 1
                } else {
                    $global:focusArea = 2
                }
                $redrawAll = $true
            }
        }
        elseif ($global:focusArea -eq 1) {
            # Items Table
            $tableHeight = $global:mainHeight - 2
            
            if ($key.Key -eq 'UpArrow') {
                if ($tableSelectedIndex -gt 0) {
                    $tableSelectedIndex--
                    if ($tableSelectedIndex -lt $tableScrollOffset) { $tableScrollOffset = $tableSelectedIndex }
                    $detailsScrollOffset = 0
                    $needsTableRedraw = $true
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'DownArrow') {
                if ($tableSelectedIndex -lt ($activeItems.Count - 1)) {
                    $tableSelectedIndex++
                    if ($tableSelectedIndex -ge ($tableScrollOffset + $tableHeight)) {
                        $tableScrollOffset = $tableSelectedIndex - $tableHeight + 1
                    }
                    $detailsScrollOffset = 0
                    $needsTableRedraw = $true
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'PageUp') {
                $tableSelectedIndex = [Math]::Max(0, $tableSelectedIndex - $tableHeight)
                $tableScrollOffset = [Math]::Max(0, $tableScrollOffset - $tableHeight)
                if ($tableSelectedIndex -lt $tableScrollOffset) { $tableSelectedIndex = $tableScrollOffset }
                $detailsScrollOffset = 0
                $needsTableRedraw = $true
                $needsDetailsRedraw = $true
            }
            elseif ($key.Key -eq 'PageDown') {
                $tableSelectedIndex = [Math]::Min($activeItems.Count - 1, $tableSelectedIndex + $tableHeight)
                $tableScrollOffset = [Math]::Min($activeItems.Count - $tableHeight, $tableScrollOffset + $tableHeight)
                if ($tableScrollOffset -lt 0) { $tableScrollOffset = 0 }
                if ($tableSelectedIndex -ge ($tableScrollOffset + $tableHeight)) {
                    $tableSelectedIndex = $tableScrollOffset + $tableHeight - 1
                }
                $detailsScrollOffset = 0
                $needsTableRedraw = $true
                $needsDetailsRedraw = $true
            }
            elseif ($key.Key -eq 'Escape') {
                $global:focusArea = 0
                $redrawAll = $true
            }
            elseif ($key.Key -eq 'Tab') {
                $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
                $global:focusArea = if ($isShift) { 0 } else { 2 }
                $redrawAll = $true
            }
        }
        elseif ($global:focusArea -eq 2) {
            # Description scrolling
            $detailHeight = $height - $global:mainHeight - 4
            
            if ($key.Key -eq 'UpArrow') {
                if ($detailsScrollOffset -gt 0) {
                    $detailsScrollOffset--
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'DownArrow') {
                if ($detailsScrollOffset -lt ($detailsLines.Count - $detailHeight)) {
                    $detailsScrollOffset++
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'Tab') {
                $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
                $global:focusArea = if ($isShift) { if ($activeItems.Count -gt 0) { 1 } else { 0 } } else { 0 }
                $redrawAll = $true
            }
            elseif ($key.Key -eq 'Escape') {
                $global:focusArea = 0
                $redrawAll = $true
            }
        }
    }
} finally {
    Restore-Console
}

