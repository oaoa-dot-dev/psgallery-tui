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
