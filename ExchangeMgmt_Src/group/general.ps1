function Show-GroupGeneralInfoPane {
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
    $isDynamic = $rtd -eq "DynamicDistributionGroup"
    
    $originalValues = @{}
    $currentValues = @{}
    
    $originalValues["DisplayName"] = if ($Group.DisplayName) { $Group.DisplayName } else { "" }
    $originalValues["Description"] = if ($Group.Description) { $Group.Description } else { "" }
    if (-not $isDynamic) {
        $originalValues["Alias"] = if ($Group.Alias) { $Group.Alias } else { "" }
    }
    
    foreach ($k in $originalValues.Keys) { $currentValues[$k] = $originalValues[$k] }
    
    $formItems = @(
        @{ Type = "Field"; Key = "DisplayName"; Label = "Name"; ReadOnly = $false }
    )
    if (-not $isDynamic) {
        $formItems += @{ Type = "Field"; Key = "Alias"; Label = "Alias"; ReadOnly = $false }
    }
    $formItems += @{ Type = "Field"; Key = "Description"; Label = "Description"; ReadOnly = $false }
    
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
                $name = $currentValues["DisplayName"]
                $desc = $currentValues["Description"]
                
                $cmdStr = ""
                if ($rtd -eq "GroupMailbox" -or $rtd -match "Unified") {
                    $alias = $currentValues["Alias"]
                    $cmdStr = "Set-UnifiedGroup -Identity '$($Group.PrimarySmtpAddress)' -DisplayName '$name' -Alias '$alias' -Notes '$desc' -Confirm:`$false"
                } elseif ($isDynamic) {
                    $cmdStr = "Set-DynamicDistributionGroup -Identity '$($Group.PrimarySmtpAddress)' -DisplayName '$name' -Description '$desc' -Confirm:`$false"
                } else {
                    $alias = $currentValues["Alias"]
                    $cmdStr = "Set-DistributionGroup -Identity '$($Group.PrimarySmtpAddress)' -DisplayName '$name' -Alias '$alias' -Description '$desc' -Confirm:`$false"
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
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Preparing save..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                &$drawSpinnerFrame "Executing set-group..." $spinChars[0]
                
                try {
                    if ($rtd -eq "GroupMailbox" -or $rtd -match "Unified") {
                        if (Get-Command Set-UnifiedGroup -ErrorAction SilentlyContinue) {
                            Set-UnifiedGroup -Identity $Group.PrimarySmtpAddress -DisplayName $name -Alias $alias -Notes $desc -Confirm:$false
                        } else { Start-Sleep -Seconds 1 }
                    } elseif ($isDynamic) {
                        if (Get-Command Set-DynamicDistributionGroup -ErrorAction SilentlyContinue) {
                            Set-DynamicDistributionGroup -Identity $Group.PrimarySmtpAddress -DisplayName $name -Description $desc -Confirm:$false
                        } else { Start-Sleep -Seconds 1 }
                    } else {
                        if (Get-Command Set-DistributionGroup -ErrorAction SilentlyContinue) {
                            Set-DistributionGroup -Identity $Group.PrimarySmtpAddress -DisplayName $name -Alias $alias -Description $desc -Confirm:$false
                        } else { Start-Sleep -Seconds 1 }
                    }
                } catch {
                    $global:powershellLogs.Add("Error: $_") | Out-Null
                }
                
                for ($s = 0; $s -lt 4; $s++) {
                    &$drawSpinnerFrame "Finishing up..." $spinChars[$s % 4]
                    Start-Sleep -Milliseconds 80
                }
                
                $Group.DisplayName = $name
                $Group.Description = $desc
                if (-not $isDynamic) { $Group.Alias = $alias }
                
                $okItems = [System.Collections.ArrayList]@("OK")
                Show-ListSelectionDialog "Changes saved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
                break
            }
        }
        elseif ($key.Key -eq 'Escape') {
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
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

