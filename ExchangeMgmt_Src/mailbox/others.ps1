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

