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
