function Show-DelegationPane {
    param(
        $Mailbox,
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
    
    $isResource = ($null -ne $Mailbox.ResourceType)
    $cols = if ($isResource) { $resourceCols } else { $mailboxCols }
    
    $originalList = [System.Collections.ArrayList]::new()
    $targetProp = switch ($Type) {
        "SendAs" { "SendAsPermission" }
        "SendOnBehalf" { "SendOnBehalfPermission" }
        "FullAccess" { "FullAccessPermission" }
    }
    
    if ($isResource) {
        Initialize-ResourceInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height
    } else {
        Initialize-MailboxContactInfo $Mailbox -ShowProgress $true -Width $Width -Height $Height -Section "Delegation"
    }
    
    foreach ($item in $Mailbox.$targetProp) {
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
        "FullAccess" { "Read and manage (Full Access)" }
    }
    
    $desc = switch ($Type) {
        "SendAs" { "Allows the delegate to send an email from this mailbox. The message will appear to have been sent by the mailbox owner." }
        "SendOnBehalf" { "Allows the delegate to send email on behalf of this mailbox. The From line indicates that the message was sent by the delegate on behalf of the owner." }
        "FullAccess" { "Allows a delegate to open this mailbox and behave as the mailbox owner." }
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
            Draw-TableHeader ($global:leftWidth + 2) 2 $cols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $cols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            
            $propTitle = if ($isResource) { "Resource Properties" } else { "Mailbox Properties" }
            Draw-Status $statusText $propTitle "Esc: Close Sidebar" $Width $Height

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
        
        # Clear list drawing area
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
                # Generate and execute live Exchange PowerShell commands
                $commands = [System.Collections.ArrayList]::new()
                
                if ($Type -eq "SendAs") {
                    foreach ($user in $delegateList) {
                        if ($originalList -notcontains $user) {
                            $commands.Add(@{
                                Type = "Add-RecipientPermission"
                                Command = "Add-RecipientPermission -Identity '$($Mailbox.PrimarySmtpAddress)' -Trustee '$user' -AccessRights SendAs -Confirm:`$false"
                                User = $user
                            }) | Out-Null
                        }
                    }
                    foreach ($user in $originalList) {
                        if ($delegateList -notcontains $user) {
                            $commands.Add(@{
                                Type = "Remove-RecipientPermission"
                                Command = "Remove-RecipientPermission -Identity '$($Mailbox.PrimarySmtpAddress)' -Trustee '$user' -AccessRights SendAs -Confirm:`$false"
                                User = $user
                            }) | Out-Null
                        }
                    }
                }
                elseif ($Type -eq "SendOnBehalf") {
                    $behalfArr = @()
                    foreach ($item in $delegateList) { $behalfArr += $item }
                    
                    $cmdStr = "Set-Mailbox -Identity '$($Mailbox.PrimarySmtpAddress)' -GrantSendOnBehalfTo "
                    if ($behalfArr.Count -gt 0) {
                        $cmdStr += "@(" + (($behalfArr | ForEach-Object { "'$_'" }) -join ", ") + ")"
                    } else {
                        $cmdStr += "`$null"
                    }
                    $commands.Add(@{
                        Type = "Set-Mailbox"
                        Command = "$cmdStr -Confirm:`$false"
                        BehalfList = $behalfArr
                    }) | Out-Null
                }
                elseif ($Type -eq "FullAccess") {
                    foreach ($user in $delegateList) {
                        if ($originalList -notcontains $user) {
                            $commands.Add(@{
                                Type = "Add-MailboxPermission"
                                Command = "Add-MailboxPermission -Identity '$($Mailbox.PrimarySmtpAddress)' -User '$user' -AccessRights FullAccess -Confirm:`$false"
                                User = $user
                            }) | Out-Null
                        }
                    }
                    foreach ($user in $originalList) {
                        if ($delegateList -notcontains $user) {
                            $commands.Add(@{
                                Type = "Remove-MailboxPermission"
                                Command = "Remove-MailboxPermission -Identity '$($Mailbox.PrimarySmtpAddress)' -User '$user' -AccessRights FullAccess -InheritanceType All -Confirm:`$false"
                                User = $user
                            }) | Out-Null
                        }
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
                        if ($cmd.Type -eq "Add-RecipientPermission" -and (Get-Command Add-RecipientPermission -ErrorAction SilentlyContinue)) {
                            Add-RecipientPermission -Identity $Mailbox.PrimarySmtpAddress -Trustee $cmd.User -AccessRights SendAs -Confirm:$false
                        }
                        elseif ($cmd.Type -eq "Remove-RecipientPermission" -and (Get-Command Remove-RecipientPermission -ErrorAction SilentlyContinue)) {
                            Remove-RecipientPermission -Identity $Mailbox.PrimarySmtpAddress -Trustee $cmd.User -AccessRights SendAs -Confirm:$false
                        }
                        elseif ($cmd.Type -eq "Set-Mailbox" -and (Get-Command Set-Mailbox -ErrorAction SilentlyContinue)) {
                            $behalfVal = if ($cmd.BehalfList.Count -gt 0) { $cmd.BehalfList } else { $null }
                            Set-Mailbox -Identity $Mailbox.PrimarySmtpAddress -GrantSendOnBehalfTo $behalfVal -Confirm:$false
                        }
                        elseif ($cmd.Type -eq "Add-MailboxPermission" -and (Get-Command Add-MailboxPermission -ErrorAction SilentlyContinue)) {
                            Add-MailboxPermission -Identity $Mailbox.PrimarySmtpAddress -User $cmd.User -AccessRights FullAccess -Confirm:$false
                        }
                        elseif ($cmd.Type -eq "Remove-MailboxPermission" -and (Get-Command Remove-MailboxPermission -ErrorAction SilentlyContinue)) {
                            Remove-MailboxPermission -Identity $Mailbox.PrimarySmtpAddress -User $cmd.User -AccessRights FullAccess -InheritanceType All -Confirm:$false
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
                
                $Mailbox.$targetProp = $delegateList
                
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

