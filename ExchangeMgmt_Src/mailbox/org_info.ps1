function Show-OrgInfoEditPane {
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
    Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Org"
    
    $script:selectedManagerIdentity = $null
    $fields = @("JobTitle", "Department", "Office", "Manager")
    $originalValues = @{}
    $currentValues = @{}
    foreach ($f in $fields) {
        $originalValues[$f] = if ($null -ne $Mailbox.$f) { $Mailbox.$f.ToString() } else { "" }
        $currentValues[$f] = $originalValues[$f]
    }
    
    $formItems = @(
        @{ Type = "Field"; Key = "JobTitle"; Label = "Job title"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Department"; Label = "Department"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Office"; Label = "Office"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Manager"; Label = "Manager"; ReadOnly = $true }
        @{ Type = "Button"; Key = "SelectManager"; Label = "  [ Select Manager ]  " }
        @{ Type = "Button"; Key = "ClearManager"; Label = "  [ Clear Manager ]  " }
    )
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    $viewportHeight = $Height - 5
    $reset = Get-ANSIColor 'Reset'
    
    $redrawAll = $true
    
    while ($true) {
        if ($redrawAll) {
            # Draw background elements
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            Draw-TableHeader ($global:leftWidth + 2) 2 $mailboxCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $mailboxCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            Draw-Status $statusText "Mailbox Properties" "Esc: Close Sidebar" $Width $Height

            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit Organization Information "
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
                $isFocused = ($itemIdx -eq $focusedItemIndex)
                
                if ($item.Type -eq "Button") {
                    $btnColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                    Write-At ($startX + 2) $y $item.Label $btnColor
                } else {
                    $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                    $val = $currentValues[$item.Key]
                    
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
                # Generate and execute live Set-User command parameters
                $userParams = @{}
                $userFieldMapping = @{
                    "JobTitle" = "Title"
                    "Department" = "Department"
                    "Office" = "Office"
                    "Manager" = "Manager"
                }
                
                foreach ($f in $userFieldMapping.Keys) {
                    if ($currentValues[$f] -ne $originalValues[$f]) {
                        $paramName = $userFieldMapping[$f]
                        $val = $currentValues[$f]
                        if ($paramName -eq "Manager") {
                            if ($val -eq "" -or $val -eq "Not configured") {
                                $userParams[$paramName] = $null
                            } elseif ($null -ne $script:selectedManagerIdentity) {
                                $userParams[$paramName] = $script:selectedManagerIdentity
                            } else {
                                $userParams[$paramName] = $val
                            }
                        } else {
                            $userParams[$paramName] = $val
                        }
                    }
                }
                
                # Hide cursor and show initial progress spinner
                [Console]::Write("$ESC[?25l")
                [Console]::CursorVisible = $false
                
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
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                if ($userParams.Count -gt 0) {
                    $cmdStr = "Set-User -Identity '$($Mailbox.PrimarySmtpAddress)'"
                    foreach ($k in $userParams.Keys) {
                        $valStr = if ($null -eq $userParams[$k]) { '$null' } else { "'$($userParams[$k])'" }
                        $cmdStr += " -$k $valStr"
                    }
                    $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                    
                    &$drawSpinnerFrame "Executing Set-User..." $spinChars[0]
                    
                    try {
                        if (Get-Command Set-User -ErrorAction SilentlyContinue) {
                            Set-User -Identity $Mailbox.PrimarySmtpAddress @userParams -Confirm:$false
                            $global:powershellLogs.Add("Success: Set-User succeeded.") | Out-Null
                        } else {
                            Start-Sleep -Seconds 1
                            $global:powershellLogs.Add("Simulation Mode (Cmdlet not loaded): Executed successfully.") | Out-Null
                        }
                    } catch {
                        $global:powershellLogs.Add("Error: $_") | Out-Null
                    }
                }
                
                for ($i = 0; $i -lt 4; $i++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$i % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                foreach ($f in $fields) {
                    if ($f -eq "Manager" -and ($currentValues[$f] -eq "" -or $null -eq $currentValues[$f])) {
                        $Mailbox.Manager = "Not configured"
                    } else {
                        $Mailbox.$f = $currentValues[$f]
                    }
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
        elseif ($key.Key -eq 'Enter' -or $key.Key -eq 'Spacebar' -or $key.Key -eq 'Space') {
            if ($focusedItem.Type -eq "Button") {
                if ($focusedItem.Key -eq "SelectManager") {
                    $mgr = Show-UserSelectionDialog $Width $Height
                    if ($null -ne $mgr) {
                        $currentValues["Manager"] = $mgr.DisplayName
                        $script:selectedManagerIdentity = $mgr.Identity
                        $redrawAll = $true
                    }
                } elseif ($focusedItem.Key -eq "ClearManager") {
                    $currentValues["Manager"] = "Not configured"
                    $script:selectedManagerIdentity = ""
                    $redrawAll = $true
                }
            }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            $nextIndex = $focusedItemIndex + 1
            if ($nextIndex -ge $formItems.Count) { $nextIndex = 0 }
            $focusedItemIndex = $nextIndex
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            $prevIndex = $focusedItemIndex - 1
            if ($prevIndex -lt 0) { $prevIndex = $formItems.Count - 1 }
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


function Show-UserSelectionDialog {
    param(
        [int]$Width,
        [int]$Height
    )
    
    # Hide cursor and show progress while fetching users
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
    
    &$drawProgress "Fetching user list from Exchange..."
    
    $users = [System.Collections.ArrayList]::new()
    if (Get-Command Get-User -ErrorAction SilentlyContinue) {
        $global:powershellLogs.Add("Executing: Get-User -ResultSize 1000") | Out-Null
        try {
            $rawUsers = Get-User -ResultSize 1000 -ErrorAction Stop
            if ($rawUsers) {
                if ($rawUsers -is [System.Array]) {
                    foreach ($u in $rawUsers) {
                        $users.Add([PSCustomObject]@{ DisplayName = $u.DisplayName; UserPrincipalName = $u.UserPrincipalName; Identity = $u.Identity.ToString() }) | Out-Null
                    }
                } else {
                    $users.Add([PSCustomObject]@{ DisplayName = $rawUsers.DisplayName; UserPrincipalName = $rawUsers.UserPrincipalName; Identity = $rawUsers.Identity.ToString() }) | Out-Null
                }
            }
        } catch {
            $global:powershellLogs.Add("Error: $_") | Out-Null
        }
    } else {
        # Simulation dummy users
        $users.Add([PSCustomObject]@{ DisplayName = "Administrator"; UserPrincipalName = "admin@contoso.com"; Identity = "admin@contoso.com" }) | Out-Null
        $users.Add([PSCustomObject]@{ DisplayName = "John Smith"; UserPrincipalName = "jsmith@contoso.com"; Identity = "jsmith@contoso.com" }) | Out-Null
        $users.Add([PSCustomObject]@{ DisplayName = "Jane Doe"; UserPrincipalName = "jdoe@contoso.com"; Identity = "jdoe@contoso.com" }) | Out-Null
        $users.Add([PSCustomObject]@{ DisplayName = "Robert Jones"; UserPrincipalName = "rjones@contoso.com"; Identity = "rjones@contoso.com" }) | Out-Null
        $users.Add([PSCustomObject]@{ DisplayName = "Emily Watson"; UserPrincipalName = "ewatson@contoso.com"; Identity = "ewatson@contoso.com" }) | Out-Null
        $users.Add([PSCustomObject]@{ DisplayName = "Michael Brown"; UserPrincipalName = "mbrown@contoso.com"; Identity = "mbrown@contoso.com" }) | Out-Null
    }
    
    $filterText = ""
    $selectedIndex = 0
    $scrollOffset = 0
    $boxW = 74
    $boxH = 18
    $boxX = [int](($Width - $boxW) / 2)
    $boxY = [int](($Height - $boxH) / 2)
    
    $viewportHeight = $boxH - 7
    $reset = Get-ANSIColor 'Reset'
    
    while ($true) {
        # Filter matching users
        $filtered = [System.Collections.ArrayList]::new()
        foreach ($u in $users) {
            if ([string]::IsNullOrEmpty($filterText) -or 
                ($u.DisplayName -and $u.DisplayName.IndexOf($filterText, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) -or 
                ($u.UserPrincipalName -and $u.UserPrincipalName.IndexOf($filterText, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)) {
                $filtered.Add($u) | Out-Null
            }
        }
        
        # Bounds check
        if ($selectedIndex -ge $filtered.Count) { $selectedIndex = [Math]::Max(0, $filtered.Count - 1) }
        if ($selectedIndex -lt $scrollOffset) { $scrollOffset = $selectedIndex }
        if ($selectedIndex -ge ($scrollOffset + $viewportHeight)) {
            $scrollOffset = $selectedIndex - $viewportHeight + 1
        }
        if ($scrollOffset -lt 0) { $scrollOffset = 0 }
        
        # Draw Dialog background frame
        Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
        for ($y = 1; $y -lt ($boxH - 1); $y++) {
            Write-At $boxX ($boxY + $y) ("║" + (" " * ($boxW - 2)) + "║") 'White'
        }
        Write-At $boxX ($boxY + $boxH - 1) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
        
        # Title
        Write-At ($boxX + [int](($boxW - " Select Manager ".Length) / 2)) $boxY " Select Manager " 'SelectedActive'
        
        # Filter Input line
        Write-At ($boxX + 3) ($boxY + 2) "Search/Filter: " 'Cyan'
        $maxFilterDisp = $boxW - 23
        $dispFilter = $filterText
        if ($dispFilter.Length -gt $maxFilterDisp) { $dispFilter = $dispFilter.Substring(0, $maxFilterDisp) }
        Write-At ($boxX + 18) ($boxY + 2) "[$($dispFilter.PadRight($maxFilterDisp))]" 'SelectedActive'
        
        # Table headers
        Write-At ($boxX + 3) ($boxY + 4) "Display Name".PadRight(32).Substring(0, 32) 'Bold'
        Write-At ($boxX + 36) ($boxY + 4) "User Principal Name / Email".PadRight(32).Substring(0, 32) 'Bold'
        Write-At ($boxX + 3) ($boxY + 5) ("─" * ($boxW - 6)) 'Gray'
        
        # Draw items
        for ($i = 0; $i -lt $viewportHeight; $i++) {
            $idx = $scrollOffset + $i
            $y = $boxY + 6 + $i
            
            if ($idx -lt $filtered.Count) {
                $u = $filtered[$idx]
                $dn = $u.DisplayName.PadRight(32).Substring(0, 32)
                $upn = $u.UserPrincipalName.PadRight(32).Substring(0, 32)
                
                $rowText = " $dn │ $upn"
                $color = if ($idx -eq $selectedIndex) { 'SelectedActive' } else { 'Reset' }
                Write-At ($boxX + 3) $y $rowText.PadRight($boxW - 6) $color
            } else {
                # Clear empty row
                Write-At ($boxX + 3) $y (" " * ($boxW - 6))
            }
        }
        
        # Status / shortcut line
        Write-At ($boxX + 2) ($boxY + $boxH - 3) ("─" * ($boxW - 4)) 'Gray'
        $shortcuts = " [Type] Filter │ [Arrows] Navigate │ [Enter] Select │ [Esc] Cancel "
        Write-At ($boxX + 3) ($boxY + $boxH - 2) $shortcuts.PadRight($boxW - 6) 'Header'
        
        # Set cursor to end of filter text input
        $cursorX = $boxX + 18 + 1 + $dispFilter.Length
        $cursorY = $boxY + 2
        Set-Cursor $cursorX $cursorY
        [Console]::Write("$ESC[?25h")
        [Console]::CursorVisible = $true
        
        $key = [Console]::ReadKey($true)
        if ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            return $null
        }
        elseif ($key.Key -eq 'Enter') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            if ($filtered.Count -gt 0 -and $selectedIndex -lt $filtered.Count) {
                return $filtered[$selectedIndex]
            }
            return $null
        }
        elseif ($key.Key -eq 'UpArrow') {
            if ($selectedIndex -gt 0) { $selectedIndex-- }
        }
        elseif ($key.Key -eq 'DownArrow') {
            if ($selectedIndex -lt ($filtered.Count - 1)) { $selectedIndex++ }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($filterText.Length -gt 0) {
                $filterText = $filterText.Substring(0, $filterText.Length - 1)
            }
        }
        else {
            if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                if ($filterText.Length -lt 40) {
                    $filterText += $key.KeyChar
                }
            }
        }
    }
}

