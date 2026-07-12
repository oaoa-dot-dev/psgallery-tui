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

