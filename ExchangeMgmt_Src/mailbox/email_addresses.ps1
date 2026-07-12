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
