# PowerShell TUI Programs and Features Main Driver
# Run this script to start the Programs and Features console interface.
# Author: Antigravity

$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
Import-Module (Join-Path $scriptPath "TuiLibrary.psm1") -Force -DisableNameChecking
. (Join-Path $scriptPath "AboutDialog.ps1")

# --- DATA RETRIEVAL ---
function Get-InstalledPrograms {
    $paths = @(
        "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )
    
    # Add HKCU and any loaded user profile uninstall paths
    $paths += "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*"
    
    $loadedUserSids = Get-ChildItem Registry::HKEY_USERS -ErrorAction SilentlyContinue | 
                      Where-Object { $_.PSChildName -like 'S-1-5-21*' -and $_.PSChildName -notlike '*_Classes' } |
                      Select-Object -ExpandProperty PSChildName
                      
    foreach ($sid in $loadedUserSids) {
        $paths += "Registry::HKEY_USERS\$sid\Software\Microsoft\Windows\CurrentVersion\Uninstall\*"
    }
    
    $programs = [System.Collections.ArrayList]::new()
    $seenNames = @{} # Prevent duplicates (e.g. if loaded in multiple places)
    
    foreach ($path in $paths) {
        try {
            $keys = Get-ItemProperty $path -ErrorAction SilentlyContinue
            if ($keys) {
                foreach ($key in $keys) {
                    $name = $key.DisplayName
                    if ([string]::IsNullOrEmpty($name)) { continue }
                    
                    # Deduplicate by DisplayName + Version
                    $ver = if ($key.DisplayVersion) { $key.DisplayVersion } else { "" }
                    $dupKey = "$name|$ver"
                    if ($seenNames.ContainsKey($dupKey)) { continue }
                    $seenNames[$dupKey] = $true
                    
                    $pub = if ($key.Publisher) { $key.Publisher.Trim() } else { "Unknown" }
                    $date = if ($key.InstallDate) { $key.InstallDate.ToString().Trim() } else { "" }
                    
                    # Normalize size to MB
                    $sizeBytes = 0
                    if ($key.EstimatedSize) {
                        $sizeBytes = [double]($key.EstimatedSize) * 1024 # EstimatedSize is usually in KB
                    }
                    
                    $unString = if ($key.UninstallString) { $key.UninstallString.Trim() } else { "" }
                    $modPath = if ($key.ModifyPath) { $key.ModifyPath.Trim() } else { "" }
                    $loc = if ($key.InstallLocation) { $key.InstallLocation.Trim() } else { "" }
                    $link = if ($key.HelpLink) { $key.HelpLink.Trim() } else { "" }
                    $isSystem = if ($key.SystemComponent -eq 1) { $true } else { $false }
                    
                    $programs.Add([PSCustomObject]@{
                        Name = $name
                        Publisher = $pub
                        InstallDate = $date
                        DisplayVersion = $ver
                        Size = $sizeBytes
                        UninstallString = $unString
                        ModifyPath = $modPath
                        InstallLocation = $loc
                        HelpLink = $link
                        IsSystemComponent = $isSystem
                    }) | Out-Null
                }
            }
        } catch {}
    }
    
    return $programs
}

# --- CATEGORIES TREE ---
$categoriesTree = @(
    [PSCustomObject]@{ Id = "All"; Label = "All Installed Programs"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Id = "Microsoft"; Label = "Microsoft Corporation"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Id = "System"; Label = "System Components"; Level = 0; IsLeaf = $true }
    [PSCustomObject]@{ Id = "Others"; Label = "Other Applications"; Level = 0; IsLeaf = $true }
)

$programCols = @(
    @{ Label = "Program Name"; Prop = "Name"; Align = "Left"; Width = 30 }
    @{ Label = "Publisher"; Prop = "Publisher"; Align = "Left"; Width = 20 }
    @{ Label = "Installed On"; Prop = "InstallDate"; Align = "Left"; Width = 12; Format = "RegistryDate" }
    @{ Label = "Version"; Prop = "DisplayVersion"; Align = "Left"; Width = 12 }
    @{ Label = "Size"; Prop = "Size"; Align = "Right"; Width = 10; Format = "Bytes" }
)

# --- STARTUP AND INITIALIZATION ---
$statusText = "Scanning registry uninstall keys..."
$width = [Console]::WindowWidth
$height = [Console]::WindowHeight
Update-LayoutDimensions $width $height

$allPrograms = Get-InstalledPrograms
$selectedCategoryIndex = 0

# Filter variables
$searchQuery = ""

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
        # Filter programs by Category + Search Query
        $cat = $categoriesTree[$selectedCategoryIndex]
        $activeItems = [System.Collections.ArrayList]::new()
        
        foreach ($prog in $allPrograms) {
            # Category filter
            $matchCat = switch ($cat.Id) {
                "All"       { -not $prog.IsSystemComponent }
                "Microsoft" { $prog.Publisher -like "*Microsoft*" -and -not $prog.IsSystemComponent }
                "System"    { $prog.IsSystemComponent }
                "Others"    { $prog.Publisher -notlike "*Microsoft*" -and -not $prog.IsSystemComponent }
            }
            if (-not $matchCat) { continue }
            
            # Search filter
            if ($searchQuery -ne "") {
                if ($prog.Name.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -lt 0 -and
                    $prog.Publisher.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -lt 0) {
                    continue
                }
            }
            $activeItems.Add($prog) | Out-Null
        }
        
        # Sort active items alphabetically
        $sortedItems = [System.Collections.ArrayList]::new(@($activeItems | Sort-Object Name))
        
        # Bounds check selection
        if ($tableSelectedIndex -ge $sortedItems.Count) {
            $tableSelectedIndex = [Math]::Max(0, $sortedItems.Count - 1)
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
            $panelTitle = if ($searchQuery) { "INSTALLED SOFTWARE [Filter: $searchQuery]" } else { "INSTALLED SOFTWARE" }
            Draw-Borders $width $height $global:leftWidth $global:mainHeight $global:focusArea "CATEGORIES" $panelTitle "PROGRAM DETAILS"
            Draw-Menu $width @("U: Uninstall", "M: Modify/Change", "S: Search Filter", "R: Refresh", "Ctrl+Q: Exit")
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
            
            # Size Name column dynamically
            $totalW = 0
            foreach ($col in $programCols) {
                if ($col.Prop -ne 'Name') { $totalW += $col.Width + 1 }
            }
            $nameCol = $programCols | Where-Object { $_.Prop -eq 'Name' }
            if ($nameCol) {
                $nameCol.Width = $rightWidth - $totalW - 1
                if ($nameCol.Width -lt 10) { $nameCol.Width = 10 }
            }
            
            Draw-TableHeader ($global:leftWidth + 2) 2 $programCols $rightWidth
            Draw-TableRows $sortedItems $tableSelectedIndex $tableScrollOffset $programCols ($global:leftWidth + 2) 3 $rightWidth ($global:mainHeight - 2) ($global:focusArea -eq 1)
            $needsTableRedraw = $false
        }
        
        if ($needsDetailsRedraw) {
            $rightWidth = $width - $global:leftWidth - 4
            $selectedItem = if ($sortedItems.Count -gt 0 -and $tableSelectedIndex -lt $sortedItems.Count) {
                $sortedItems[$tableSelectedIndex]
            } else { $null }
            
            $detailsLines = [System.Collections.ArrayList]::new()
            if ($selectedItem) {
                $detailsLines.Add("Name:             $($selectedItem.Name)") | Out-Null
                $detailsLines.Add("Publisher:        $($selectedItem.Publisher)") | Out-Null
                $detailsLines.Add("Version:          $($selectedItem.DisplayVersion)") | Out-Null
                $detailsLines.Add("Install Date:     $(Format-DateString $selectedItem.InstallDate)") | Out-Null
                $detailsLines.Add("Estimated Size:   $(Format-Bytes $selectedItem.Size)") | Out-Null
                $detailsLines.Add("Uninstall Cmd:    $($selectedItem.UninstallString)") | Out-Null
                $detailsLines.Add("Modify Cmd:       $($selectedItem.ModifyPath)") | Out-Null
                $detailsLines.Add("Install Location: $($selectedItem.InstallLocation)") | Out-Null
                $detailsLines.Add("Help Link:        $($selectedItem.HelpLink)") | Out-Null
            } else {
                $detailsLines.Add("No program selected.") | Out-Null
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
            $searchSuffix = if ($searchQuery) { " [Filter: '$searchQuery']" } else { "" }
            $statusText = "Total Programs: $($sortedItems.Count)$searchSuffix. Use Arrows/Tab to navigate."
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
        
        if ($char -eq 'U') {
            # Uninstall
            $selectedItem = if ($sortedItems.Count -gt 0 -and $tableSelectedIndex -lt $sortedItems.Count) {
                $sortedItems[$tableSelectedIndex]
            } else { $null }
            
            if ($selectedItem) {
                if ($selectedItem.UninstallString) {
                    $confirm = Show-InputBox "Type 'confirm' to confirm uninstalling '$($selectedItem.Name)':" "Confirm Uninstall" $width $height
                    if ($confirm -eq 'confirm') {
                        $statusText = "Launching uninstaller asynchronously. Follow installer GUI window..."
                        $needsStatusRedraw = $true
                        Draw-Status $statusText "" "" $width $height
                        
                        try {
                            # Run asynchronously so TUI doesn't lock up
                            Start-Process cmd.exe -ArgumentList "/c $($selectedItem.UninstallString)" -NoNewWindow:$false -Wait:$false
                            $statusText = "Uninstaller launched."
                        } catch {
                            $statusText = "Failed to launch: " + $_.Exception.Message
                        }
                    } else {
                        $statusText = "Uninstall cancelled."
                    }
                } else {
                    $statusText = "No uninstall command registered for this software."
                }
            }
            $redrawAll = $true
            continue
        }
        
        if ($char -eq 'M') {
            # Modify/Change
            $selectedItem = if ($sortedItems.Count -gt 0 -and $tableSelectedIndex -lt $sortedItems.Count) {
                $sortedItems[$tableSelectedIndex]
            } else { $null }
            
            if ($selectedItem) {
                $cmd = if ($selectedItem.ModifyPath) { $selectedItem.ModifyPath } else { $selectedItem.UninstallString }
                if ($cmd) {
                    $confirm = Show-InputBox "Type 'confirm' to confirm modifying '$($selectedItem.Name)':" "Confirm Modify" $width $height
                    if ($confirm -eq 'confirm') {
                        $statusText = "Launching Modify/Change wizard..."
                        $needsStatusRedraw = $true
                        Draw-Status $statusText "" "" $width $height
                        try {
                            Start-Process cmd.exe -ArgumentList "/c $cmd" -NoNewWindow:$false -Wait:$false
                            $statusText = "Modify wizard launched."
                        } catch {
                            $statusText = "Failed to launch: " + $_.Exception.Message
                        }
                    } else {
                        $statusText = "Modify cancelled."
                    }
                } else {
                    $statusText = "No modify command registered for this software."
                }
            }
            $redrawAll = $true
            continue
        }
        
        if ($char -eq 'S') {
            # Search Filter
            $searchIn = Show-InputBox "Enter search text (Program Name / Publisher - Empty to clear):" "Search Software" $width $height
            if ($null -ne $searchIn) {
                $searchQuery = $searchIn.Trim()
                $tableSelectedIndex = 0
                $tableScrollOffset = 0
                $detailsScrollOffset = 0
            }
            $redrawAll = $true
            continue
        }
        
        if ($char -eq 'R') {
            # Refresh
            $statusText = "Rescanning registry..."
            $needsStatusRedraw = $true
            Draw-Status $statusText "" "" $width $height
            
            $allPrograms = Get-InstalledPrograms
            $tableSelectedIndex = 0
            $tableScrollOffset = 0
            $detailsScrollOffset = 0
            $statusText = "Registry scanned successfully."
            $redrawAll = $true
            continue
        }
        
        # --- FOCUS NAVIGATION ---
        if ($global:focusArea -eq 0) {
            # Categories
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
                if ($sortedItems.Count -gt 0) {
                    $global:focusArea = 1
                } else {
                    $global:focusArea = 2
                }
                $redrawAll = $true
            }
        }
        elseif ($global:focusArea -eq 1) {
            # Table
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
                if ($tableSelectedIndex -lt ($sortedItems.Count - 1)) {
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
                $tableSelectedIndex = [Math]::Min($sortedItems.Count - 1, $tableSelectedIndex + $tableHeight)
                $tableScrollOffset = [Math]::Min($sortedItems.Count - $tableHeight, $tableScrollOffset + $tableHeight)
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
            # Details View scrolling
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
                $global:focusArea = if ($isShift) { if ($sortedItems.Count -gt 0) { 1 } else { 0 } } else { 0 }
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

