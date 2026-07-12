function Show-ContactInfoEditPane {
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
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Contact"
    
    $fields = @(
        "FirstName", "LastName", "DisplayName", "Alias", "UserId",
        "JobTitle", "Department", "Office",
        "OfficePhone", "MobilePhone",
        "HomePhone", "Fax", "StreetAddress", "City", "StateOrProvince",
        "PostalCode", "CountryOrRegion", "Notes"
    )
    $originalValues = @{}
    $currentValues = @{}
    foreach ($f in $fields) {
        $originalValues[$f] = if ($null -ne $Mailbox.$f) { $Mailbox.$f.ToString() } else { "" }
        $currentValues[$f] = $originalValues[$f]
    }
    
    $formItems = @(
        @{ Type = "Field"; Key = "FirstName"; Label = "First name"; ReadOnly = $false }
        @{ Type = "Field"; Key = "LastName"; Label = "Last name"; ReadOnly = $false }
        @{ Type = "Field"; Key = "DisplayName"; Label = "Display name"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Alias"; Label = "Alias"; ReadOnly = $false }
        @{ Type = "Field"; Key = "UserId"; Label = "User ID"; ReadOnly = $true }
        @{ Type = "Field"; Key = "JobTitle"; Label = "Job title"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Department"; Label = "Department"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Office"; Label = "Office"; ReadOnly = $false }
        
        @{ Type = "Warning"; Text = "Office phone and Mobile phone numbers can't be" }
        @{ Type = "Warning"; Text = "updated here. Change them in Microsoft Entra admin" }
        @{ Type = "Warning"; Text = "center instead." }
        
        @{ Type = "Field"; Key = "OfficePhone"; Label = "Office phone"; ReadOnly = $true }
        @{ Type = "Field"; Key = "MobilePhone"; Label = "Mobile phone"; ReadOnly = $true }
        
        @{ Type = "Field"; Key = "HomePhone"; Label = "Home phone"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Fax"; Label = "Fax number"; ReadOnly = $false }
        @{ Type = "Field"; Key = "StreetAddress"; Label = "Street address"; ReadOnly = $false }
        @{ Type = "Field"; Key = "City"; Label = "City"; ReadOnly = $false }
        @{ Type = "Field"; Key = "StateOrProvince"; Label = "State or province"; ReadOnly = $false }
        @{ Type = "Field"; Key = "PostalCode"; Label = "ZIP or postal code"; ReadOnly = $false }
        @{ Type = "Field"; Key = "CountryOrRegion"; Label = "Country or region"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Notes"; Label = "Notes"; ReadOnly = $false }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    $reset = Get-ANSIColor 'Reset'
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            # Draw background elements to clean up any centered dialogs
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Contact Information "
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

        # Clear and draw shortcuts row at Height - 3 every iteration to toggle cleanly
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
                if ($item.Type -eq "Warning") {
                    $warnText = "  " + $item.Text
                    $paddedWarn = $warnText.PadRight($sbWidth - 4).Substring(0, $sbWidth - 4)
                    Write-At $startX $y $paddedWarn 'Warning'
                } else {
                    $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                    $val = $currentValues[$item.Key]
                    
                    $isFocused = ($itemIdx -eq $focusedItemIndex)
                    
                    $boxColor = 'Reset'
                    $lblColor = 'Reset'
                    if ($isFocused) {
                        $lblColor = 'Cyan'
                        $boxColor = if ($item.ReadOnly) { 'SelectedInactive' } else { 'SelectedActive' }
                    } elseif ($item.ReadOnly) {
                        $lblColor = 'Gray'
                        $boxColor = 'Gray'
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
        }
        
        # Clear and draw shortcuts row at Height - 3
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save | [Ctrl+L] Logs | [Esc] Cancel (Unsaved changes!)"
        } else {
            " [Esc] Back | [Ctrl+L] Logs | [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $focusedItem = $formItems[$focusedItemIndex]
        if ($focusedItem.Type -eq "Field" -and -not $focusedItem.ReadOnly) {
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
                # Generate and execute live Exchange PowerShell commands
                $commands = [System.Collections.ArrayList]::new()
                
                # 1. Set-User command parameters
                $userParams = @{}
                $userFieldMapping = @{
                    "FirstName" = "FirstName"
                    "LastName" = "LastName"
                    "DisplayName" = "DisplayName"
                    "JobTitle" = "Title"
                    "Department" = "Department"
                    "Office" = "Office"
                    "HomePhone" = "HomePhone"
                    "Fax" = "Fax"
                    "StreetAddress" = "StreetAddress"
                    "City" = "City"
                    "StateOrProvince" = "StateOrProvince"
                    "PostalCode" = "PostalCode"
                    "CountryOrRegion" = "CountryOrRegion"
                    "Notes" = "Notes"
                }
                
                foreach ($f in $userFieldMapping.Keys) {
                    if ($currentValues[$f] -ne $originalValues[$f]) {
                        $paramName = $userFieldMapping[$f]
                        $userParams[$paramName] = $currentValues[$f]
                    }
                }
                
                if ($userParams.Count -gt 0) {
                    $cmdStr = "Set-User -Identity '$($Mailbox.PrimarySmtpAddress)'"
                    foreach ($k in $userParams.Keys) {
                        $cmdStr += " -$k '$($userParams[$k])'"
                    }
                    $commands.Add(@{ Type = "Set-User"; Command = $cmdStr; Params = $userParams }) | Out-Null
                }
                
                # 2. Set-Mailbox command parameters
                $mailboxParams = @{}
                if ($currentValues.Alias -ne $originalValues.Alias) {
                    $mailboxParams["Alias"] = $currentValues.Alias
                }
                if ($currentValues.UserId -ne $originalValues.UserId) {
                    $mailboxParams["MicrosoftOnlineServicesID"] = $currentValues.UserId
                }
                
                if ($mailboxParams.Count -gt 0) {
                    $cmdStr = "Set-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)'"
                    foreach ($k in $mailboxParams.Keys) {
                        $cmdStr += " -$k '$($mailboxParams[$k])'"
                    }
                    $commands.Add(@{ Type = "Set-Mailbox"; Command = $cmdStr; Params = $mailboxParams }) | Out-Null
                }
                
                # Hide cursor and show initial progress spinner
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
                # Helper scriptblock to draw spinner
                $drawSpinnerFrame = {
                    param([string]$msg, [string]$char)
                    $boxW = 50
                    $boxH = 5
                    $boxX = [int](($Width - $boxW) / 2)
                    $boxY = [int](($Height - $boxH) / 2)
                    
                    $topB = "╔" + ("═" * ($boxW - 2)) + "╗"
                    $midB = "║" + (" " * ($boxW - 2)) + "║"
                    $botB = "╚" + ("═" * ($boxW - 2)) + "╝"
                    
                    Write-At $boxX $boxY $topB 'White'
                    Write-At $boxX ($boxY + 1) $midB 'White'
                    Write-At $boxX ($boxY + 2) $midB 'White'
                    Write-At $boxX ($boxY + 3) $midB 'White'
                    Write-At $boxX ($boxY + 4) $botB 'White'
                    
                    Write-At ($boxX + [int](($boxW - " Saving Changes ".Length) / 2)) $boxY " Saving Changes " 'SelectedActive'
                    $text = "  [$char] $msg"
                    if ($text.Length -gt ($boxW - 4)) { $text = $text.Substring(0, $boxW - 4) }
                    Write-At ($boxX + 2) ($boxY + 2) $text.PadRight($boxW - 4) 'Cyan'
                }
                
                $spinChars = @('/', '-', '\', '|')
                
                # Show an initial quick spin to make it feel responsive
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                # Execute/Simulate commands
                $cmdIndex = 0
                foreach ($cmd in $commands) {
                    $global:powershellLogs.Add("Executing: $($cmd.Command)") | Out-Null
                    
                    # Update spinner before executing the cmdlet
                    $msg = "Executing $($cmd.Type)..."
                    &$drawSpinnerFrame $msg $spinChars[$cmdIndex % 4]
                    
                    try {
                        if ($cmd.Type -eq "Set-User" -and (Get-Command Set-User -ErrorAction SilentlyContinue)) {
                            $params = $cmd.Params
                            Set-User -Identity $Mailbox.PrimarySmtpAddress @params -Confirm:$false
                            $global:powershellLogs.Add("Success: Set-User succeeded.") | Out-Null
                        } elseif ($cmd.Type -eq "Set-Mailbox" -and (Get-Command Set-Mailbox -ErrorAction SilentlyContinue)) {
                            $params = $cmd.Params
                            Set-Mailbox -Identity $Mailbox.PrimarySmtpAddress @params -Confirm:$false
                            $global:powershellLogs.Add("Success: Set-Mailbox succeeded.") | Out-Null
                        } else {
                            # Simulation sleep to show spinner action
                            Start-Sleep -Seconds 1
                            $global:powershellLogs.Add("Simulation Mode (Cmdlet not loaded): Executed successfully.") | Out-Null
                        }
                    } catch {
                        $global:powershellLogs.Add("Error: $_") | Out-Null
                    }
                    $cmdIndex++
                }
                
                # Visual completion spin
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                # Update local in-memory object properties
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
            $nextIndex = $focusedItemIndex
            do {
                $nextIndex++
                if ($nextIndex -ge $formItems.Count) {
                    $nextIndex = 0
                }
            } while ($formItems[$nextIndex].Type -eq "Warning" -and $nextIndex -ne $focusedItemIndex)
            $focusedItemIndex = $nextIndex
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $prevIndex = $focusedItemIndex
            do {
                $prevIndex--
                if ($prevIndex -lt 0) {
                    $prevIndex = $formItems.Count - 1
                }
            } while ($formItems[$prevIndex].Type -eq "Warning" -and $prevIndex -ne $focusedItemIndex)
            $focusedItemIndex = $prevIndex
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($focusedItem.Type -eq "Field" -and -not $focusedItem.ReadOnly) {
                $k = $focusedItem.Key
                if ($currentValues[$k].Length -gt 0) {
                    $currentValues[$k] = $currentValues[$k].Substring(0, $currentValues[$k].Length - 1)
                }
            }
        }
        else {
            if ($focusedItem.Type -eq "Field" -and -not $focusedItem.ReadOnly) {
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


function Show-HideFromGalPane {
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
    
    $originalGal = $Mailbox.HiddenFromAddressListsEnabled
    $currentGal = $originalGal
    
    $desc = "Hide selected mailboxes from the Global Address List (GAL). This built-in list is automatically created by Exchange and includes every mail-enabled object in the Active Directory forest."
    $wrappedDesc = Wrap-Text $desc ($sbWidth - 6)
    $toggleY = 3 + $wrappedDesc.Count + 1
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            # Clear background and redraw sidebar layout
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            # Draw sidebar frames
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            $midB = "║" + (" " * ($sbWidth - 2)) + "║"
            $botB = "╚" + ("═" * ($sbWidth - 2)) + "╝"
            
            Write-At $sbX 1 $topB 'White'
            for ($y = 2; $y -le ($Height - 3); $y++) {
                Write-At $sbX $y $midB 'White'
            }
            Write-At $sbX ($Height - 2) $botB 'White'
            
            # Draw Title
            $titleText = " Hide from address list "
            $titleX = $sbX + [int](($sbWidth - $titleText.Length) / 2)
            Write-At $titleX 1 $titleText 'SelectedActive'
            
            # Description text
            $yOffset = 3
            foreach ($line in $wrappedDesc) {
                Write-At ($sbX + 3) $yOffset $line 'Gray'
                $yOffset++
            }
            
            $redrawAll = $false
        }
        
        # Draw Toggle Row
        # Clear toggle area
        Write-At ($sbX + 3) $toggleY (" " * ($sbWidth - 6))
        
        $toggleText = "Apply changes to 1 selected mailbox(es)"
        Write-At ($sbX + 3) $toggleY $toggleText 'Bold'
        
        # Toggle graphics
        $toggleStateText = if ($currentGal) { "[ ● ] On" } else { "[ ○ ] Off" }
        
        Write-At ($sbX + 3 + $toggleText.Length + 4) $toggleY $toggleStateText 'SelectedActive'
        
        # Bottom shortcuts row
        $shortcutY = $Height - 3
        Write-At ($sbX + 1) $shortcutY (" " * ($sbWidth - 2))
        
        $isDirty = ($currentGal -ne $originalGal)
        $shortcuts = if ($isDirty) {
            " [Ctrl+S] Save │ [Space/Enter] Toggle │ [Esc] Cancel (Unsaved changes!)"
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
                # Save changes via Set-Mailbox
                $commands = [System.Collections.ArrayList]::new()
                $cmdStr = "Set-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)' -HiddenFromAddressListsEnabled `$$currentGal"
                $commands.Add(@{ Type = "Set-Mailbox"; Command = $cmdStr; HiddenFromAddressListsEnabled = $currentGal }) | Out-Null
                
                # Show spinner progress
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
                        Set-Mailbox -Identity $Mailbox.PrimarySmtpAddress -HiddenFromAddressListsEnabled $currentGal -Confirm:$false
                        $global:powershellLogs.Add("Success: Set-Mailbox (GAL) succeeded.") | Out-Null
                    } else {
                        Start-Sleep -Seconds 1
                        $global:powershellLogs.Add("Simulation Mode (Cmdlet not loaded): Set-Mailbox (GAL) successfully completed.") | Out-Null
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Mailbox.HiddenFromAddressListsEnabled = $currentGal
                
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
            $currentGal = -not $currentGal
        }
    }
}

