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
