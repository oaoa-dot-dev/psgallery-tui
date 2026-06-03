# PowerShell TUI Event Viewer Main Driver
# Run this script to start the Event Viewer console interface.
# Author: Antigravity

$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
Import-Module (Join-Path $scriptPath "TuiLibrary.psm1") -Force -DisableNameChecking
. (Join-Path $scriptPath "AboutDialog.ps1")

# Helper to map levels
function Get-EventLevelText($level) {
    switch ($level) {
        1 { "● Critical" }
        2 { "● Error" }
        3 { "▲ Warning" }
        4 { "○ Info" }
        5 { "○ Verbose" }
        0 { "○ LogAlways" }
        default { "○ Info" }
    }
}

# --- TREE CONSTRUCTION LOGIC ---
function Build-EventLogTree($logNames) {
    $root = @{
        Id = 'Root'
        Label = 'Event Viewer (Local)'
        IsLeaf = $false
        IsExpanded = $true
        Children = [System.Collections.ArrayList]::new()
        Level = -1
    }
    
    $winLogsFolder = @{
        Id = 'WindowsLogs'
        Label = 'Windows Logs'
        IsLeaf = $false
        IsExpanded = $true
        Children = [System.Collections.ArrayList]::new()
        Level = 0
        Parent = $root
    }
    $root.Children.Add($winLogsFolder) | Out-Null
    
    $appLogsFolder = @{
        Id = 'AppLogs'
        Label = 'Applications and Services Logs'
        IsLeaf = $false
        IsExpanded = $false
        Children = [System.Collections.ArrayList]::new()
        Level = 0
        Parent = $root
    }
    $root.Children.Add($appLogsFolder) | Out-Null
    
    $microsoftFolder = @{
        Id = 'Microsoft'
        Label = 'Microsoft'
        IsLeaf = $false
        IsExpanded = $false
        Children = [System.Collections.ArrayList]::new()
        Level = 1
        Parent = $appLogsFolder
    }
    
    $windowsFolder = @{
        Id = 'Windows'
        Label = 'Windows'
        IsLeaf = $false
        IsExpanded = $false
        Children = [System.Collections.ArrayList]::new()
        Level = 2
        Parent = $microsoftFolder
    }
    $microsoftFolder.Children.Add($windowsFolder) | Out-Null
    
    $classicLogs = @('Application', 'Security', 'System', 'Setup', 'ForwardedEvents')
    
    foreach ($logName in $logNames) {
        if ($classicLogs -contains $logName) {
            $node = @{
                Id = $logName
                Label = $logName
                IsLeaf = $true
                LogName = $logName
                Level = 1
                Parent = $winLogsFolder
            }
            $winLogsFolder.Children.Add($node) | Out-Null
            continue
        }
        
        if ($logName.StartsWith('Microsoft-Windows-', [System.StringComparison]::OrdinalIgnoreCase)) {
            if (-not ($appLogsFolder.Children | Where-Object { $_.Id -eq 'Microsoft' })) {
                $appLogsFolder.Children.Add($microsoftFolder) | Out-Null
            }
            
            $subPath = $logName.Substring(18)
            $parts = $subPath.Split('/')
            $folderName = $parts[0]
            
            $catFolder = $windowsFolder.Children | Where-Object { $_.Label -eq $folderName }
            if ($null -eq $catFolder) {
                $catFolder = @{
                    Id = "MS-Win-$folderName"
                    Label = $folderName
                    IsLeaf = $false
                    IsExpanded = $false
                    Children = [System.Collections.ArrayList]::new()
                    Level = 3
                    Parent = $windowsFolder
                }
                $windowsFolder.Children.Add($catFolder) | Out-Null
            }
            
            if ($parts.Length -gt 1) {
                $channelName = $parts[1]
                $node = @{
                    Id = $logName
                    Label = $channelName
                    IsLeaf = $true
                    LogName = $logName
                    Level = 4
                    Parent = $catFolder
                }
                $catFolder.Children.Add($node) | Out-Null
            } else {
                $catFolder.IsLeaf = $true
                $catFolder.LogName = $logName
            }
            continue
        }
        
        $parts = $logName.Split('/')
        if ($parts.Length -gt 1) {
            $folderName = $parts[0]
            $channelName = $parts[1]
            
            $folder = $appLogsFolder.Children | Where-Object { $_.Label -eq $folderName }
            if ($null -eq $folder) {
                $folder = @{
                    Id = "AppLog-$folderName"
                    Label = $folderName
                    IsLeaf = $false
                    IsExpanded = $false
                    Children = [System.Collections.ArrayList]::new()
                    Level = 1
                    Parent = $appLogsFolder
                }
                $appLogsFolder.Children.Add($folder) | Out-Null
            }
            
            $node = @{
                Id = $logName
                Label = $channelName
                IsLeaf = $true
                LogName = $logName
                Level = 2
                Parent = $folder
            }
            $folder.Children.Add($node) | Out-Null
        } else {
            $node = @{
                Id = $logName
                Label = $logName
                IsLeaf = $true
                LogName = $logName
                Level = 1
                Parent = $appLogsFolder
            }
            $appLogsFolder.Children.Add($node) | Out-Null
        }
    }
    
    function Sort-NodeChildren($n) {
        if ($n.Children -and $n.Children.Count -gt 0) {
            $sorted = $n.Children | Sort-Object { $_.IsLeaf }, { $_.Label }
            $n.Children.Clear()
            foreach ($child in $sorted) {
                $n.Children.Add($child) | Out-Null
                Sort-NodeChildren $child
            }
        }
    }
    
    Sort-NodeChildren $root
    
    if ($appLogsFolder.Children.Count -eq 0) {
        $root.Children.Remove($appLogsFolder) | Out-Null
    }
    
    return $root
}

# --- EVENT LOADING ENGINE ---
function Load-LogEvents($logName, $filterLevels, $filterIds, $filterSources, $maxEvents = 1000) {
    $xpathTerms = @()
    
    # Levels (Critical = 1, Error = 2, Warning = 3, Information = 4, Verbose = 5)
    if ($null -ne $filterLevels -and $filterLevels.Count -gt 0) {
        $levelQueries = @()
        foreach ($lvl in $filterLevels) {
            $levelQueries += "System/Level=$lvl"
        }
        $xpathTerms += "(" + ($levelQueries -join " or ") + ")"
    }
    
    # Event IDs (comma-separated or single)
    if ($null -ne $filterIds -and $filterIds -ne "") {
        $idQueries = @()
        foreach ($id in $filterIds.Split(',')) {
            $trimmedId = $id.Trim()
            if ($trimmedId -match '^\d+$') {
                $idQueries += "System/EventID=$trimmedId"
            }
        }
        if ($idQueries.Count -gt 0) {
            $xpathTerms += "(" + ($idQueries -join " or ") + ")"
        }
    }
    
    # Sources
    if ($null -ne $filterSources -and $filterSources.Count -gt 0) {
        $srcQueries = @()
        foreach ($src in $filterSources) {
            $srcQueries += "System/Provider[@Name='$src']"
        }
        $xpathTerms += "(" + ($srcQueries -join " or ") + ")"
    }
    
    $xpath = "*"
    if ($xpathTerms.Count -gt 0) {
        $xpath = "*[ " + ($xpathTerms -join " and ") + " ]"
    }
    
    $events = [System.Collections.ArrayList]::new()
    try {
        $query = New-Object System.Diagnostics.Eventing.Reader.EventLogQuery($logName, [System.Diagnostics.Eventing.Reader.PathType]::LogName, $xpath)
        $query.ReverseDirection = $true
        $reader = New-Object System.Diagnostics.Eventing.Reader.EventLogReader($query)
        
        for ($i = 0; $i -lt $maxEvents; $i++) {
            $ev = $reader.ReadEvent()
            if ($null -eq $ev) { break }
            
            # Format description safely ahead of time for table
            $levelText = Get-EventLevelText $ev.Level
            $date = if ($null -ne $ev.TimeCreated) { $ev.TimeCreated.ToString("yyyy-MM-dd HH:mm:ss") } else { "" }
            $source = if ($null -eq $ev.ProviderName) { "" } else { $ev.ProviderName }
            $category = if ($null -ne $ev.TaskDisplayName) { $ev.TaskDisplayName } elseif ($null -ne $ev.Task) { $ev.Task.ToString() } else { "None" }
            
            $mapped = [PSCustomObject]@{
                RawEvent = $ev
                Level = $ev.Level
                LevelText = $levelText
                FormattedDate = $date
                ProviderName = $source
                Id = $ev.Id
                TaskDisplayName = $category
            }
            $events.Add($mapped) | Out-Null
        }
    } catch {
        # Gracefully handle exceptions
    }
    
    return $events
}

# --- DETAIL PANEL FORMATTING ---
function Format-EventDetailsMapped($mappedItem, $width) {
    $colWidth = [int](($width - 4) / 2)
    if ($null -eq $mappedItem) {
        return [PSCustomObject]@{
            HeaderLines = @(
                (Get-DetailPropertyLine "Log Name:" "N/A" "Date:" "N/A" $colWidth),
                (Get-DetailPropertyLine "Source:" "N/A" "Event ID:" "N/A" $colWidth),
                (Get-DetailPropertyLine "Level:" "N/A" "User:" "N/A" $colWidth),
                (Get-DetailPropertyLine "Computer:" "N/A" "Category:" "N/A" $colWidth)
            )
            MessageLines = @("No event selected.")
        }
    }
    
    $ev = $mappedItem.RawEvent
    $logName = $ev.LogName
    if ($null -eq $logName) { $logName = "N/A" }
    
    $source = $mappedItem.ProviderName
    $date = $mappedItem.FormattedDate
    $eventId = $mappedItem.Id.ToString()
    $level = $mappedItem.LevelText
    $category = $mappedItem.TaskDisplayName
    
    # Resolve user principal safely
    $user = "N/A"
    if ($null -ne $ev.UserId) {
        try {
            $user = $ev.UserId.Translate([System.Security.Principal.SecurityIdentifier]).Value
        } catch {
            $user = $ev.UserId.ToString()
        }
    }
    
    $computer = $ev.MachineName
    if ($null -eq $computer) { $computer = "N/A" }
    
    $headerLines = [System.Collections.ArrayList]::new()
    $headerLines.Add((Get-DetailPropertyLine "Log Name:" $logName "Date:" $date $colWidth)) | Out-Null
    $headerLines.Add((Get-DetailPropertyLine "Source:" $source "Event ID:" $eventId $colWidth)) | Out-Null
    $headerLines.Add((Get-DetailPropertyLine "Level:" $level "User:" $user $colWidth)) | Out-Null
    $headerLines.Add((Get-DetailPropertyLine "Computer:" $computer "Category:" $category $colWidth)) | Out-Null
    
    # Event Description Message
    $msg = ""
    try {
        $msg = $ev.FormatDescription()
    } catch { }
    if ([string]::IsNullOrEmpty($msg)) {
        $msg = "Description could not be loaded. (The event source resource DLL may not be registered)"
        try {
            if ($null -ne $ev.Properties -and $ev.Properties.Count -gt 0) {
                $msg += "`n`nRaw Event Data:"
                foreach ($prop in $ev.Properties) {
                    if ($null -ne $prop.Value) {
                        $msg += "`n - $($prop.Value.ToString())"
                    }
                }
            }
        } catch { }
    }
    
    # Wrap text
    $messageLines = [System.Collections.ArrayList]::new()
    $messageLines.Add("Description:") | Out-Null
    $wrappedMsg = Wrap-Text $msg ($width - 2)
    foreach ($line in $wrappedMsg) {
        $messageLines.Add($line) | Out-Null
    }
    
    return [PSCustomObject]@{
        HeaderLines = $headerLines
        MessageLines = $messageLines
    }
}

# --- MAIN EXECUTION ---

# Fetch all logs
$logNames = @()
try {
    $logNames = [System.Diagnostics.Eventing.Reader.EventLogSession]::GlobalSession.GetLogNames() | 
        Where-Object { $_ -and $_.Trim() -ne "" } | 
        Select-Object -Unique
} catch {
    $logNames = @('Application', 'Security', 'System', 'Setup')
}

$rootNode = Build-EventLogTree $logNames
$treeVisibleNodes = Get-VisibleNodes $rootNode
$treeSelectedIndex = 0
$treeScrollOffset = 0

# Table State
$loadedEvents = [System.Collections.ArrayList]::new()
$filteredEvents = [System.Collections.ArrayList]::new()
$tableSelectedIndex = 0
$tableScrollOffset = 0
$selectedLogName = ""

# Filter Configuration State
$activeFilterLevels = [System.Collections.ArrayList]::new()
$activeFilterSources = [System.Collections.ArrayList]::new()
$activeFilterIds = ""
$searchQuery = ""

# UI Layout Configuration
$width = [Console]::WindowWidth
$height = [Console]::WindowHeight
Update-LayoutDimensions $width $height
$rightWidth = $width - $global:leftWidth - 4

$detailLines = Format-EventDetailsMapped $null $rightWidth
$detailsScrollOffset = 0

# Focus State: 0 = Tree, 1 = Table, 2 = Details
$global:focusArea = 0

# Setup console
Initialize-Console

# Initial full drawing
[Console]::Write("$ESC[2J")
Draw-Borders $width $height $global:leftWidth $global:mainHeight $global:focusArea "EVENT LOGS" "LOG ENTRIES" "EVENT DETAILS"
Draw-Menu $width @("Ctrl+1: Filter", "Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
$statusText = "Ready. Use arrows to browse logs. Press Enter to load."
Draw-Status $statusText "Tree View" "Tab: Switch Pane" $width $height

# Precompute columns width based on right panel size
$levelW = 12
$dateW = 20
$idW = 9
$dividers = 4
$categoryW = [int](($rightWidth - ($levelW + $dateW + $idW + $dividers)) * 0.5)
$sourceW = $rightWidth - ($levelW + $dateW + $idW + $dividers) - $categoryW
if ($categoryW -lt 10) { $categoryW = 10 }
if ($sourceW -lt 10) { $sourceW = 10 }

$columns = @(
    @{ Label = "Level"; Prop = "LevelText"; Align = "Left"; Width = $levelW }
    @{ Label = "Date and Time"; Prop = "FormattedDate"; Align = "Left"; Width = $dateW }
    @{ Label = "Source"; Prop = "ProviderName"; Align = "Left"; Width = $sourceW }
    @{ Label = "Event ID"; Prop = "Id"; Align = "Right"; Width = $idW }
    @{ Label = "Task Category"; Prop = "TaskDisplayName"; Align = "Left"; Width = $categoryW }
)

$eventRowColorScript = {
    param($item)
    if ($item.Level -eq 1 -or $item.Level -eq 2) { return 'ErrorRow' }
    if ($item.Level -eq 3) { return 'WarningRow' }
    return 'Reset'
}

# Redraw flags
$redrawAll = $false
$needsTreeRedraw = $true
$needsTableRedraw = $true
$needsDetailsRedraw = $true
$needsStatusRedraw = $true

try {
    while ($true) {
        # 1. Resize Check
        $newWidth = [Console]::WindowWidth
        $newHeight = [Console]::WindowHeight
        if ($newWidth -ne $width -or $newHeight -ne $height) {
            $width = $newWidth
            $height = $newHeight
            Update-LayoutDimensions $width $height
            $rightWidth = $width - $global:leftWidth - 4
            
            # Recalculate columns
            $categoryW = [int](($rightWidth - ($levelW + $dateW + $idW + $dividers)) * 0.5)
            $sourceW = $rightWidth - ($levelW + $dateW + $idW + $dividers) - $categoryW
            if ($categoryW -lt 10) { $categoryW = 10 }
            if ($sourceW -lt 10) { $sourceW = 10 }
            $columns[2].Width = $sourceW
            $columns[4].Width = $categoryW
            
            $selectedEvent = if ($filteredEvents.Count -gt 0 -and $tableSelectedIndex -lt $filteredEvents.Count) {
                $filteredEvents[$tableSelectedIndex]
            } else { $null }
            $detailLines = Format-EventDetailsMapped $selectedEvent $rightWidth
            
            [Console]::Write("$ESC[2J")
            $redrawAll = $true
        }
        
        # 2. Redraw Components
        if ($redrawAll) {
            Draw-Borders $width $height $global:leftWidth $global:mainHeight $global:focusArea "EVENT LOGS" "LOG ENTRIES" "EVENT DETAILS"
            Draw-Menu $width @("Ctrl+1: Filter", "Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            $needsTreeRedraw = $true
            $needsTableRedraw = $true
            $needsDetailsRedraw = $true
            $needsStatusRedraw = $true
            $redrawAll = $false
        }
        
        if ($needsTreeRedraw) {
            Draw-TreeView $treeVisibleNodes $treeSelectedIndex $treeScrollOffset $global:leftWidth ($height - 4) ($global:focusArea -eq 0)
            $needsTreeRedraw = $false
        }
        
        if ($needsTableRedraw) {
            Draw-TableHeader ($global:leftWidth + 2) 2 $columns $rightWidth
            $tableHeight = $global:mainHeight - 2
            Draw-TableRows $filteredEvents $tableSelectedIndex $tableScrollOffset $columns ($global:leftWidth + 2) 3 $rightWidth $tableHeight ($global:focusArea -eq 1) $eventRowColorScript
            $needsTableRedraw = $false
        }
        
        if ($needsDetailsRedraw) {
            $detailHeight = $height - $global:mainHeight - 4
            Draw-Details $detailLines.HeaderLines $detailLines.MessageLines $detailsScrollOffset ($global:leftWidth + 2) ($global:mainHeight + 2) $rightWidth $detailHeight
            $needsDetailsRedraw = $false
        }
        
        if ($needsStatusRedraw) {
            $focusTxt = switch ($global:focusArea) {
                0 { "Tree View" }
                1 { "Log Entries" }
                2 { "Event Details" }
            }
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
            if ($key.Key -eq 'D1') {
                # --- ADVANCED CHECKLIST FILTER DIALOG ---
                if ($selectedLogName -eq "") {
                    $statusText = "Please select a log and press Enter first."
                    $needsStatusRedraw = $true
                    continue
                }
                
                $statusText = "Loading sources for $selectedLogName..."
                $needsStatusRedraw = $true
                Draw-Status $statusText "Tree View" "Tab: Switch Pane" $width $height
                
                # Get unique sources
                $logSources = @()
                try {
                    $logSources = (New-Object System.Diagnostics.Eventing.Reader.EventLogConfiguration($selectedLogName)).ProviderNames | Sort-Object
                } catch {}
                if ($logSources.Count -eq 0) {
                    $logSources = @('Application', 'System', 'Security', '.NET Runtime')
                }
                
                # Step 1: Select Event Levels
                $levelItems = [System.Collections.ArrayList]::new(@(
                    [PSCustomObject]@{ Label = "1 - Critical"; Value = 1; Checked = $activeFilterLevels -contains 1 }
                    [PSCustomObject]@{ Label = "2 - Error"; Value = 2; Checked = $activeFilterLevels -contains 2 }
                    [PSCustomObject]@{ Label = "3 - Warning"; Value = 3; Checked = $activeFilterLevels -contains 3 }
                    [PSCustomObject]@{ Label = "4 - Information"; Value = 4; Checked = $activeFilterLevels -contains 4 }
                    [PSCustomObject]@{ Label = "5 - Verbose"; Value = 5; Checked = $activeFilterLevels -contains 5 }
                ))
                
                $resLevels = Show-CheckListDialog "Select Event Levels to include (Space to toggle):" "Filter Levels" $levelItems $width $height
                if ($null -eq $resLevels) {
                    $statusText = "Filter setup cancelled."
                    $redrawAll = $true
                    continue
                }
                
                # Step 2: Select Event Sources
                $sourceItems = [System.Collections.ArrayList]::new()
                foreach ($src in $logSources) {
                    $sourceItems.Add([PSCustomObject]@{ Label = $src; Checked = $activeFilterSources -contains $src }) | Out-Null
                }
                
                $resSources = Show-CheckListDialog "Select Event Sources to include (Type to filter list):" "Filter Sources" $sourceItems $width $height
                if ($null -eq $resSources) {
                    $statusText = "Filter setup cancelled."
                    $redrawAll = $true
                    continue
                }
                
                # Step 3: Event ID Input
                $resIds = Show-InputBox "Filter by Event IDs (e.g. 4624, 7036 - Empty = All):" "Filter Event IDs" $width $height
                if ($null -eq $resIds) {
                    $statusText = "Filter setup cancelled."
                    $redrawAll = $true
                    continue
                }
                
                # Step 4: Message Search Query
                $resSearch = Show-InputBox "Filter by search text (Message content - Empty = None):" "Search Text" $width $height
                if ($null -eq $resSearch) {
                    $statusText = "Filter setup cancelled."
                    $redrawAll = $true
                    continue
                }
                
                # Apply Filters
                $activeFilterLevels.Clear()
                foreach ($item in $resLevels) {
                    if ($item.Checked) { $activeFilterLevels.Add($item.Value) | Out-Null }
                }
                
                $activeFilterSources.Clear()
                foreach ($item in $resSources) {
                    if ($item.Checked) { $activeFilterSources.Add($item.Label) | Out-Null }
                }
                
                $activeFilterIds = $resIds.Trim()
                $searchQuery = $resSearch.Trim()
                
                $statusText = "Loading log events with filters..."
                $needsStatusRedraw = $true
                Draw-Status $statusText "Tree View" "Tab: Switch Pane" $width $height
                
                $loadedEvents = Load-LogEvents $selectedLogName $activeFilterLevels $activeFilterIds $activeFilterSources
                
                # Apply search filter locally
                $filteredEvents = [System.Collections.ArrayList]::new()
                if ($searchQuery -ne "") {
                    foreach ($ev in $loadedEvents) {
                        $msg = ""; try { $msg = $ev.RawEvent.FormatDescription() } catch {}
                        if ($ev.ProviderName.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0 -or
                            ($null -ne $msg -and $msg.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                            $filteredEvents.Add($ev) | Out-Null
                        }
                    }
                } else {
                    $filteredEvents = $loadedEvents
                }
                
                $tableSelectedIndex = 0
                $tableScrollOffset = 0
                
                $selectedEvent = if ($filteredEvents.Count -gt 0) { $filteredEvents[0] } else { $null }
                $detailLines = Format-EventDetailsMapped $selectedEvent $rightWidth
                $detailsScrollOffset = 0
                
                $statusText = "Loaded $($filteredEvents.Count) events (filtered)."
                $redrawAll = $true
                continue
            }
            
            if ($key.Key -eq 'D2') {
                # Quick Search
                $searchIn = Show-InputBox "Quick Search (Message/Source, Empty = Clear):" "Search Message" $width $height
                if ($null -ne $searchIn) {
                    $searchQuery = $searchIn.Trim()
                    
                    $filteredEvents = [System.Collections.ArrayList]::new()
                    if ($searchQuery -ne "") {
                        foreach ($ev in $loadedEvents) {
                            $msg = ""; try { $msg = $ev.RawEvent.FormatDescription() } catch {}
                            if ($ev.ProviderName.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0 -or
                                ($null -ne $msg -and $msg.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                                $filteredEvents.Add($ev) | Out-Null
                            }
                        }
                    } else {
                        $filteredEvents = $loadedEvents
                    }
                    
                    $tableSelectedIndex = 0
                    $tableScrollOffset = 0
                    
                    $selectedEvent = if ($filteredEvents.Count -gt 0) { $filteredEvents[0] } else { $null }
                    $detailLines = Format-EventDetailsMapped $selectedEvent $rightWidth
                    $detailsScrollOffset = 0
                    $statusText = "Quick Search found $($filteredEvents.Count) matches."
                }
                $redrawAll = $true
                continue
            }
            
            if ($key.Key -eq 'D3') {
                # Refresh
                if ($selectedLogName -ne "") {
                    $statusText = "Refreshing events for $selectedLogName..."
                    $needsStatusRedraw = $true
                    Draw-Status $statusText "Tree View" "Tab: Switch Pane" $width $height
                    
                    $loadedEvents = Load-LogEvents $selectedLogName $activeFilterLevels $activeFilterIds $activeFilterSources
                    
                    $filteredEvents = [System.Collections.ArrayList]::new()
                    if ($searchQuery -ne "") {
                        foreach ($ev in $loadedEvents) {
                            $msg = ""; try { $msg = $ev.RawEvent.FormatDescription() } catch {}
                            if ($ev.ProviderName.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0 -or
                                ($null -ne $msg -and $msg.IndexOf($searchQuery, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                                $filteredEvents.Add($ev) | Out-Null
                            }
                        }
                    } else {
                        $filteredEvents = $loadedEvents
                    }
                    
                    $tableSelectedIndex = 0
                    $tableScrollOffset = 0
                    
                    $selectedEvent = if ($filteredEvents.Count -gt 0) { $filteredEvents[0] } else { $null }
                    $detailLines = Format-EventDetailsMapped $selectedEvent $rightWidth
                    $detailsScrollOffset = 0
                    $statusText = "Refreshed log. Loaded $($filteredEvents.Count) events."
                }
                $redrawAll = $true
                continue
            }
            
            if ($key.Key -eq 'Q') {
                break
            }
        }
        
        # --- FOCUS NAVIGATION ---
        if ($global:focusArea -eq 0) {
            # --- TREE VIEW ---
            $node = $treeVisibleNodes[$treeSelectedIndex]
            
            if ($key.Key -eq 'UpArrow') {
                if ($treeSelectedIndex -gt 0) {
                    $treeSelectedIndex--
                    if ($treeSelectedIndex -lt $treeScrollOffset) { $treeScrollOffset = $treeSelectedIndex }
                    $needsTreeRedraw = $true
                }
            }
            elseif ($key.Key -eq 'DownArrow') {
                if ($treeSelectedIndex -lt ($treeVisibleNodes.Count - 1)) {
                    $treeSelectedIndex++
                    $treeHeight = $height - 4
                    if ($treeSelectedIndex -ge ($treeScrollOffset + $treeHeight)) {
                        $treeScrollOffset = $treeSelectedIndex - $treeHeight + 1
                    }
                    $needsTreeRedraw = $true
                }
            }
            elseif ($key.Key -eq 'PageUp') {
                $treeHeight = $height - 4
                $treeSelectedIndex = [Math]::Max(0, $treeSelectedIndex - $treeHeight)
                $treeScrollOffset = [Math]::Max(0, $treeScrollOffset - $treeHeight)
                if ($treeSelectedIndex -lt $treeScrollOffset) { $treeSelectedIndex = $treeScrollOffset }
                $needsTreeRedraw = $true
            }
            elseif ($key.Key -eq 'PageDown') {
                $treeHeight = $height - 4
                $treeSelectedIndex = [Math]::Min($treeVisibleNodes.Count - 1, $treeSelectedIndex + $treeHeight)
                $treeScrollOffset = [Math]::Min($treeVisibleNodes.Count - $treeHeight, $treeScrollOffset + $treeHeight)
                if ($treeScrollOffset -lt 0) { $treeScrollOffset = 0 }
                if ($treeSelectedIndex -ge ($treeScrollOffset + $treeHeight)) {
                    $treeSelectedIndex = $treeScrollOffset + $treeHeight - 1
                }
                $needsTreeRedraw = $true
            }
            elseif ($key.Key -eq 'RightArrow') {
                if (-not $node.IsLeaf -and -not $node.IsExpanded) {
                    $node.IsExpanded = $true
                    $treeVisibleNodes = Get-VisibleNodes $rootNode
                    $needsTreeRedraw = $true
                    $statusText = "Expanded $($node.Label)."
                    $needsStatusRedraw = $true
                }
            }
            elseif ($key.Key -eq 'LeftArrow') {
                if (-not $node.IsLeaf -and $node.IsExpanded) {
                    $node.IsExpanded = $false
                    $treeVisibleNodes = Get-VisibleNodes $rootNode
                    $needsTreeRedraw = $true
                    $statusText = "Collapsed $($node.Label)."
                    $needsStatusRedraw = $true
                }
                elseif ($null -ne $node.Parent -and $node.Parent.Id -ne 'Root') {
                    $parentIndex = $treeVisibleNodes.IndexOf($node.Parent)
                    if ($parentIndex -ge 0) {
                        $treeSelectedIndex = $parentIndex
                        if ($treeSelectedIndex -lt $treeScrollOffset) { $treeScrollOffset = $treeSelectedIndex }
                        $needsTreeRedraw = $true
                    }
                }
            }
            elseif ($key.Key -eq 'Enter') {
                if ($node.IsLeaf) {
                    $selectedLogName = $node.LogName
                    $statusText = "Loading log: $selectedLogName..."
                    $needsStatusRedraw = $true
                    Draw-Status $statusText "Tree View" "Tab: Switch Pane" $width $height
                    
                    # Reset filter configs
                    $activeFilterLevels.Clear()
                    $activeFilterSources.Clear()
                    $activeFilterIds = ""
                    $searchQuery = ""
                    
                    $loadedEvents = Load-LogEvents $selectedLogName $null $null $null
                    $filteredEvents = $loadedEvents
                    
                    $tableSelectedIndex = 0
                    $tableScrollOffset = 0
                    
                    $selectedEvent = if ($filteredEvents.Count -gt 0) { $filteredEvents[0] } else { $null }
                    $detailLines = Format-EventDetailsMapped $selectedEvent $rightWidth
                    $detailsScrollOffset = 0
                    
                    $global:focusArea = 1
                    $statusText = "Loaded $($filteredEvents.Count) events from $selectedLogName."
                    $redrawAll = $true
                }
            }
            elseif ($key.Key -eq 'Tab') {
                $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
                if ($isShift) {
                    $global:focusArea = 2
                } else {
                    $global:focusArea = if ($filteredEvents.Count -gt 0) { 1 } else { 2 }
                }
                $redrawAll = $true
            }
        }
        elseif ($global:focusArea -eq 1) {
            # --- TABLE VIEW ---
            $tableHeight = $global:mainHeight - 2
            
            if ($key.Key -eq 'UpArrow') {
                if ($tableSelectedIndex -gt 0) {
                    $tableSelectedIndex--
                    if ($tableSelectedIndex -lt $tableScrollOffset) { $tableScrollOffset = $tableSelectedIndex }
                    $selectedEvent = $filteredEvents[$tableSelectedIndex]
                    $detailLines = Format-EventDetailsMapped $selectedEvent $rightWidth
                    $detailsScrollOffset = 0
                    $needsTableRedraw = $true
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'DownArrow') {
                if ($tableSelectedIndex -lt ($filteredEvents.Count - 1)) {
                    $tableSelectedIndex++
                    if ($tableSelectedIndex -ge ($tableScrollOffset + $tableHeight)) {
                        $tableScrollOffset = $tableSelectedIndex - $tableHeight + 1
                    }
                    $selectedEvent = $filteredEvents[$tableSelectedIndex]
                    $detailLines = Format-EventDetailsMapped $selectedEvent $rightWidth
                    $detailsScrollOffset = 0
                    $needsTableRedraw = $true
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'PageUp') {
                $tableSelectedIndex = [Math]::Max(0, $tableSelectedIndex - $tableHeight)
                $tableScrollOffset = [Math]::Max(0, $tableScrollOffset - $tableHeight)
                if ($tableSelectedIndex -lt $tableScrollOffset) { $tableSelectedIndex = $tableScrollOffset }
                $selectedEvent = $filteredEvents[$tableSelectedIndex]
                $detailLines = Format-EventDetailsMapped $selectedEvent $rightWidth
                $detailsScrollOffset = 0
                $needsTableRedraw = $true
                $needsDetailsRedraw = $true
            }
            elseif ($key.Key -eq 'PageDown') {
                $tableSelectedIndex = [Math]::Min($filteredEvents.Count - 1, $tableSelectedIndex + $tableHeight)
                $tableScrollOffset = [Math]::Min($filteredEvents.Count - $tableHeight, $tableScrollOffset + $tableHeight)
                if ($tableScrollOffset -lt 0) { $tableScrollOffset = 0 }
                if ($tableSelectedIndex -ge ($tableScrollOffset + $tableHeight)) {
                    $tableSelectedIndex = $tableScrollOffset + $tableHeight - 1
                }
                $selectedEvent = $filteredEvents[$tableSelectedIndex]
                $detailLines = Format-EventDetailsMapped $selectedEvent $rightWidth
                $detailsScrollOffset = 0
                $needsTableRedraw = $true
                $needsDetailsRedraw = $true
            }
            elseif ($key.Key -eq 'Escape') {
                $global:focusArea = 0
                $redrawAll = $true
                $statusText = "Focused on event logs tree."
            }
            elseif ($key.Key -eq 'Tab') {
                $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
                $global:focusArea = if ($isShift) { 0 } else { 2 }
                $redrawAll = $true
            }
        }
        elseif ($global:focusArea -eq 2) {
            # --- DETAILS VIEW ---
            $detailHeight = $height - $global:mainHeight - 4
            $scrollAreaHeight = $detailHeight - 5
            if ($scrollAreaHeight -lt 1) { $scrollAreaHeight = 1 }
            
            if ($key.Key -eq 'UpArrow') {
                if ($detailsScrollOffset -gt 0) {
                    $detailsScrollOffset--
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'DownArrow') {
                $maxOffset = $detailLines.MessageLines.Count - $scrollAreaHeight
                if ($maxOffset -lt 0) { $maxOffset = 0 }
                if ($detailsScrollOffset -lt $maxOffset) {
                    $detailsScrollOffset++
                    $needsDetailsRedraw = $true
                }
            }
            elseif ($key.Key -eq 'PageUp') {
                $detailsScrollOffset = [Math]::Max(0, $detailsScrollOffset - $scrollAreaHeight)
                $needsDetailsRedraw = $true
            }
            elseif ($key.Key -eq 'PageDown') {
                $maxOffset = $detailLines.MessageLines.Count - $scrollAreaHeight
                if ($maxOffset -lt 0) { $maxOffset = 0 }
                $detailsScrollOffset = [Math]::Min($maxOffset, $detailsScrollOffset + $scrollAreaHeight)
                $needsDetailsRedraw = $true
            }
            elseif ($key.Key -eq 'Escape') {
                $global:focusArea = 0
                $redrawAll = $true
                $statusText = "Focused on event logs tree."
            }
            elseif ($key.Key -eq 'Tab') {
                $isShift = ($key.Modifiers -band [System.ConsoleModifiers]::Shift) -eq [System.ConsoleModifiers]::Shift
                $global:focusArea = if ($isShift) { if ($filteredEvents.Count -gt 0) { 1 } else { 0 } } else { 0 }
                $redrawAll = $true
            }
        }
    }
} finally {
    Restore-Console
}

