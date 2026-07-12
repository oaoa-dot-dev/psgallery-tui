function Show-ContactGeneralInfoPane {
    param(
        $Contact,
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
    
    $originalValues["DisplayName"] = if ($Contact.DisplayName) { $Contact.DisplayName } else { "" }
    $originalValues["FirstName"] = if ($Contact.FirstName) { $Contact.FirstName } else { "" }
    $originalValues["LastName"] = if ($Contact.LastName) { $Contact.LastName } else { "" }
    $originalValues["Alias"] = if ($Contact.Alias) { $Contact.Alias } else { "" }
    $originalValues["ExternalEmailAddress"] = if ($Contact.ExternalEmailAddress) { $Contact.ExternalEmailAddress.ToString() } else { "" }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Field"; Key = "DisplayName"; Label = "Name"; ReadOnly = $false }
        @{ Type = "Field"; Key = "FirstName"; Label = "First Name"; ReadOnly = $false }
        @{ Type = "Field"; Key = "LastName"; Label = "Last Name"; ReadOnly = $false }
        @{ Type = "Field"; Key = "Alias"; Label = "Alias"; ReadOnly = $false }
        @{ Type = "Field"; Key = "ExternalEmailAddress"; Label = "External Email"; ReadOnly = $false }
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
        
        if ($redrawAll) {
            $rightWidth = $Width - $global:leftWidth - 4
            Draw-Borders $Width $Height $global:leftWidth $Height $global:focusArea "CATEGORIES" "EXCHANGE MANAGEMENT" "" $true $false
            Draw-Menu $Width @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+Q: Exit")
            Draw-TreeView $visibleNodes $selectedCategoryIndex $treeScrollOffset $global:leftWidth ($Height - 4) $false
            
            Draw-TableHeader ($global:leftWidth + 2) 2 $contactCols $rightWidth
            Draw-TableRows $activeItems $tableSelectedIndex $tableScrollOffset $contactCols ($global:leftWidth + 2) 3 $rightWidth ($Height - 5) $false
            
            Draw-Status $statusText "Contact Properties" "Esc: Close Sidebar" $Width $Height
            
            $topB = "╔" + ("═" * ($sbWidth - 2)) + "╗"
            Write-At $sbX 1 $topB 'White'
            
            $titleText = " Edit General Info "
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
            " [Ctrl+S] Save │ [Enter] Edit Field │ [Ctrl+L] Logs │ [Esc] Cancel (Unsaved!)"
        } else {
            " [Esc] Back │ [Enter] Edit Field │ [Ctrl+L] Logs │ [Arrows/Tab] Navigate"
        }
        Write-At ($sbX + 2) $shortcutY $shortcuts 'Header'
        
        $startX = $sbX + 2
        $labelWidth = 20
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
                
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                $dispVal = $val
                if ($dispVal.Length -gt ($inputWidth - 2)) {
                    $dispVal = $dispVal.Substring(0, $inputWidth - 2)
                }
                Write-At ($startX + $labelWidth) $y "[$($dispVal.PadRight($inputWidth - 2))]" $boxColor
            }
        }
        
        $focusedItem = $formItems[$focusedItemIndex]
        $currVal = $currentValues[$focusedItem.Key]
        $valDispLen = [Math]::Min($currVal.Length, $inputWidth - 2)
        $cursorX = $startX + $labelWidth + 1 + $valDispLen
        $cursorY = 2 + ($focusedItemIndex - $formScrollOffset)
        Set-Cursor $cursorX $cursorY
        [Console]::Write("$ESC[?25h")
        [Console]::CursorVisible = $true
        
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
                $isMailUser = ($Contact.ContactType -eq "Mail User")
                $name = $currentValues["DisplayName"]
                $first = $currentValues["FirstName"]
                $last = $currentValues["LastName"]
                $alias = $currentValues["Alias"]
                $external = $currentValues["ExternalEmailAddress"]
                
                $setCmd = if ($isMailUser) { "Set-MailUser" } else { "Set-MailContact" }
                
                $cmd1 = "Set-Contact -Identity '$($Contact.PrimarySmtpAddress)' -DisplayName '$name' -FirstName '$first' -LastName '$last' -Confirm:`$false"
                $cmd2 = "$setCmd -Identity '$($Contact.PrimarySmtpAddress)' -Alias '$alias' -ExternalEmailAddress '$external' -Confirm:`$false"
                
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
                
                $global:powershellLogs.Add("Executing: $cmd1") | Out-Null
                &$drawSpinnerFrame "Executing Set-Contact..." $spinChars[0]
                try {
                    if (Get-Command Set-Contact -ErrorAction SilentlyContinue) {
                        Set-Contact -Identity $Contact.PrimarySmtpAddress -DisplayName $name -FirstName $first -LastName $last -Confirm:$false
                    } else { Start-Sleep -Milliseconds 500 }
                } catch { $global:powershellLogs.Add("Error: $_") | Out-Null }
                
                $global:powershellLogs.Add("Executing: $cmd2") | Out-Null
                &$drawSpinnerFrame "Executing $setCmd..." $spinChars[1]
                try {
                    if ($isMailUser) {
                        if (Get-Command Set-MailUser -ErrorAction SilentlyContinue) {
                            Set-MailUser -Identity $Contact.PrimarySmtpAddress -Alias $alias -ExternalEmailAddress $external -Confirm:$false
                        } else { Start-Sleep -Milliseconds 500 }
                    } else {
                        if (Get-Command Set-MailContact -ErrorAction SilentlyContinue) {
                            Set-MailContact -Identity $Contact.PrimarySmtpAddress -Alias $alias -ExternalEmailAddress $external -Confirm:$false
                        } else { Start-Sleep -Milliseconds 500 }
                    }
                } catch { $global:powershellLogs.Add("Error: $_") | Out-Null }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Contact.DisplayName = $name
                $Contact.FirstName = $first
                $Contact.LastName = $last
                $Contact.Alias = $alias
                $Contact.ExternalEmailAddress = $external
                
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
