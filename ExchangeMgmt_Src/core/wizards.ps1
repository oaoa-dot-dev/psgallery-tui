# core/wizards.ps1

function Show-WizardDialog {
    param(
        [string]$WizardTitle,
        [array]$Steps,
        [int]$Width,
        [int]$Height
    )
    
    # Pre-calculate dimensions
    $boxW = 75
    if ($boxW -gt ($Width - 4)) { $boxW = $Width - 4 }
    $boxH = 28
    if ($boxH -gt ($Height - 4)) { $boxH = $Height - 4 }
    
    $boxX = [int](($Width - $boxW) / 2)
    $boxY = [int](($Height - $boxH) / 2)
    
    $reset = Get-ANSIColor 'Reset'
    
    $currentStepIndex = 0
    $formData = @{}
    
    # Initialize formData with defaults
    foreach ($step in $Steps) {
        foreach ($item in $step.Items) {
            if ($item.Type -eq "Field" -or $item.Type -eq "Password") {
                $formData[$item.Key] = if ($null -ne $item.Default) { $item.Default } else { "" }
            } elseif ($item.Type -eq "OptionGroup") {
                $formData[$item.Key] = if ($null -ne $item.Default) { $item.Default } else { 0 }
            } elseif ($item.Type -eq "Toggle") {
                $formData[$item.Key] = if ($null -ne $item.Default) { $item.Default } else { $false }
            }
        }
    }
    
    $focusedItemIndex = 0
    $formScrollOffset = 0
    
    $redrawAll = $true
    
    while ($true) {
        $step = $Steps[$currentStepIndex]
        
        $isFirstStep = $true
        for ($i = 0; $i -lt $currentStepIndex; $i++) {
            if (-not $Steps[$i].Condition -or (& $Steps[$i].Condition $formData)) {
                $isFirstStep = $false; break
            }
        }
        
        $isLastStep = $true
        for ($i = $currentStepIndex + 1; $i -lt $Steps.Count; $i++) {
            if (-not $Steps[$i].Condition -or (& $Steps[$i].Condition $formData)) {
                $isLastStep = $false; break
            }
        }
        
        # Prepare display items (skip Labels from focus, but render them)
        $displayItems = @()
        
        if ($isLastStep -and $step.IsReview) {
            # Review step: flatten all previous steps' data into Labels
            $displayItems += @{ Type = "Label"; Text = "Review your settings before creating:" }
            foreach ($s in $Steps) {
                if ($s.IsReview) { continue }
                if ($s.Condition -and -not (& $s.Condition $formData)) { continue }
                $displayItems += @{ Type = "Section"; Text = "--- $($s.Title) ---" }
                foreach ($item in $s.Items) {
                    if ($item.Type -eq "Field") {
                        $displayItems += @{ Type = "Label"; Text = "$($item.Label): $($formData[$item.Key])" }
                    } elseif ($item.Type -eq "OptionGroup") {
                        $optName = $item.Options[$formData[$item.Key]]
                        $displayItems += @{ Type = "Label"; Text = "$($item.Label): $optName" }
                    } elseif ($item.Type -eq "Toggle") {
                        $valStr = if ($formData[$item.Key]) { "Yes" } else { "No" }
                        $displayItems += @{ Type = "Label"; Text = "$($item.Label): $valStr" }
                    }
                }
            }
        } else {
            $displayItems = $step.Items
        }
        
        # Ensure focus is on a focusable item
        $focusableCount = 0
        foreach ($item in $displayItems) {
            if ($item.Type -in @("Field", "Password", "OptionGroup", "Toggle")) { $focusableCount++ }
        }
        
        if ($focusableCount -gt 0) {
            while ($displayItems[$focusedItemIndex].Type -in @("Label", "Section", "Warning")) {
                $focusedItemIndex++
                if ($focusedItemIndex -ge $displayItems.Count) { $focusedItemIndex = 0; break }
            }
        } else {
            $focusedItemIndex = -1
        }
        
        if ($redrawAll) {
            $topB = "╔" + ("═" * ($boxW - 2)) + "╗"
            $midB = "║" + (" " * ($boxW - 2)) + "║"
            $botB = "╚" + ("═" * ($boxW - 2)) + "╝"
            
            Write-At $boxX $boxY $topB 'White'
            for ($i = 1; $i -lt ($boxH - 1); $i++) {
                Write-At $boxX ($boxY + $i) $midB 'White'
            }
            Write-At $boxX ($boxY + $boxH - 1) $botB 'White'
            
            $titleStr = " $WizardTitle - Step $($currentStepIndex + 1) of $($Steps.Count): $($step.Title) "
            $titleX = $boxX + [int](($boxW - $titleStr.Length) / 2)
            Write-At $titleX $boxY $titleStr 'SelectedActive'
            
            # Draw Description
            if ($step.Description) {
                $descWrapped = Wrap-Text $step.Description ($boxW - 6)
                $descY = $boxY + 2
                foreach ($line in $descWrapped) {
                    Write-At ($boxX + 3) $descY $line 'Gray'
                    $descY++
                }
                $formStartY = $descY + 1
            } else {
                $formStartY = $boxY + 2
            }
            
            $global:wizardFormStartY = $formStartY
            $redrawAll = $false
        }
        
        $formStartY = $global:wizardFormStartY
        $viewportHeight = ($boxY + $boxH - 3) - $formStartY
        
        if ($focusedItemIndex -ge 0) {
            if ($focusedItemIndex -lt $formScrollOffset) { $formScrollOffset = $focusedItemIndex }
            if ($focusedItemIndex -ge ($formScrollOffset + $viewportHeight)) { $formScrollOffset = $focusedItemIndex - $viewportHeight + 1 }
        }
        if ($formScrollOffset -lt 0) { $formScrollOffset = 0 }
        
        $startX = $boxX + 3
        $labelWidth = 20
        $inputWidth = $boxW - $labelWidth - 8
        
        # Clear viewport
        for ($i = 0; $i -lt $viewportHeight; $i++) {
            Write-At ($boxX + 1) ($formStartY + $i) (" " * ($boxW - 2))
        }
        
        for ($i = 0; $i -lt $viewportHeight; $i++) {
            $itemIdx = $formScrollOffset + $i
            if ($itemIdx -ge $displayItems.Count) { break }
            
            $y = $formStartY + $i
            $item = $displayItems[$itemIdx]
            $isFocused = ($itemIdx -eq $focusedItemIndex)
            
            if ($item.Type -eq "Label") {
                Write-At $startX $y ($item.Text.PadRight($boxW - 6).Substring(0, $boxW - 6)) 'White'
            } elseif ($item.Type -eq "Section") {
                Write-At $startX $y ($item.Text.PadRight($boxW - 6).Substring(0, $boxW - 6)) 'Header'
            } elseif ($item.Type -eq "Warning") {
                Write-At $startX $y ($item.Text.PadRight($boxW - 6).Substring(0, $boxW - 6)) 'Warning'
            } elseif ($item.Type -eq "Field" -or $item.Type -eq "Password") {
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $val = $formData[$item.Key]
                
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                
                $dispVal = if ($item.Type -eq "Password") { "*" * $val.Length } else { $val }
                if ($dispVal.Length -gt ($inputWidth - 2)) { $dispVal = $dispVal.Substring(0, $inputWidth - 2) }
                $fieldVal = "[$($dispVal.PadRight($inputWidth - 2))]"
                Write-At ($startX + $labelWidth) $y $fieldVal $boxColor
            } elseif ($item.Type -eq "OptionGroup") {
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $optIdx = $formData[$item.Key]
                $optText = $item.Options[$optIdx]
                
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                $fieldVal = "< $($optText.PadRight($inputWidth - 4).Substring(0, $inputWidth - 4)) >"
                Write-At ($startX + $labelWidth) $y $fieldVal $boxColor
            } elseif ($item.Type -eq "Toggle") {
                $lbl = $item.Label.PadRight($labelWidth).Substring(0, $labelWidth)
                $valBool = $formData[$item.Key]
                
                $boxColor = if ($isFocused) { 'SelectedActive' } else { 'Reset' }
                $lblColor = if ($isFocused) { 'Cyan' } else { 'Reset' }
                
                Write-At $startX $y $lbl $lblColor
                $toggleText = if ($valBool) { "[ ● ] On " } else { "[ ○ ] Off" }
                Write-At ($startX + $labelWidth) $y $toggleText $boxColor
            }
        }
        
        # Shortcuts
        $btnNext = if ($isLastStep) { "[Enter] Finish" } else { "[Enter] Next" }
        $btnBack = if ($isFirstStep) { "" } else { "[Ctrl+B] Back | " }
        $shortcuts = " $($btnBack)$btnNext | [Esc] Cancel "
        Write-At ($boxX + 2) ($boxY + $boxH - 2) ($shortcuts.PadRight($boxW - 4)) 'Header'
        
        # Cursor placement
        if ($focusedItemIndex -ge 0 -and ($displayItems[$focusedItemIndex].Type -eq "Field" -or $displayItems[$focusedItemIndex].Type -eq "Password")) {
            $fItem = $displayItems[$focusedItemIndex]
            $valLen = [Math]::Min($formData[$fItem.Key].Length, $inputWidth - 2)
            $cursorX = $startX + $labelWidth + 1 + $valLen
            $cursorY = $formStartY + ($focusedItemIndex - $formScrollOffset)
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
        
        if ($key.Key -eq 'Escape') {
            return $null
        }
        elseif ($isCtrl -and $key.Key -eq 'B') {
            $nextIdx = $currentStepIndex - 1
            while ($nextIdx -ge 0) {
                $s = $Steps[$nextIdx]
                if ($s.Condition -and -not (& $s.Condition $formData)) {
                    $nextIdx--
                } else {
                    break
                }
            }
            if ($nextIdx -ge 0) {
                $currentStepIndex = $nextIdx
                $focusedItemIndex = 0
                $formScrollOffset = 0
                $redrawAll = $true
            }
        }
        elseif ($key.Key -eq 'Enter') {
            if ($isLastStep) {
                return $formData
            } else {
                if ($focusedItemIndex -ge 0 -and $displayItems.Count -gt 0) {
                    $currItem = $displayItems[$focusedItemIndex]
                    if ($currItem.OnBlur) { & $currItem.OnBlur $formData }
                }
                
                $nextIdx = $currentStepIndex + 1
                while ($nextIdx -lt $Steps.Count) {
                    $s = $Steps[$nextIdx]
                    if ($s.Condition -and -not (& $s.Condition $formData)) {
                        $nextIdx++
                    } else {
                        break
                    }
                }
                if ($nextIdx -lt $Steps.Count) {
                    $currentStepIndex = $nextIdx
                    $focusedItemIndex = 0
                    $formScrollOffset = 0
                    $redrawAll = $true
                }
            }
        }
        elseif ($key.Key -eq 'DownArrow' -or ($key.Key -eq 'Tab' -and -not $isShift)) {
            if ($focusableCount -gt 0) {
                $prevItemIdx = $focusedItemIndex
                do {
                    $focusedItemIndex++
                    if ($focusedItemIndex -ge $displayItems.Count) { $focusedItemIndex = 0 }
                } while ($displayItems[$focusedItemIndex].Type -in @("Label", "Section", "Warning"))
                $prevItem = $displayItems[$prevItemIdx]
                if ($prevItem.OnBlur) { & $prevItem.OnBlur $formData }
            }
        }
        elseif ($key.Key -eq 'UpArrow' -or ($key.Key -eq 'Tab' -and $isShift)) {
            if ($focusableCount -gt 0) {
                $prevItemIdx = $focusedItemIndex
                do {
                    $focusedItemIndex--
                    if ($focusedItemIndex -lt 0) { $focusedItemIndex = $displayItems.Count - 1 }
                } while ($displayItems[$focusedItemIndex].Type -in @("Label", "Section", "Warning"))
                $prevItem = $displayItems[$prevItemIdx]
                if ($prevItem.OnBlur) { & $prevItem.OnBlur $formData }
            }
        }
        elseif ($key.Key -eq 'LeftArrow' -or $key.Key -eq 'RightArrow' -or $key.Key -eq 'Spacebar') {
            if ($focusedItemIndex -ge 0) {
                $currItem = $displayItems[$focusedItemIndex]
                if ($currItem.Type -eq "OptionGroup") {
                    $opts = $currItem.Options
                    $idx = $formData[$currItem.Key]
                    if ($key.Key -eq 'LeftArrow') {
                        $idx--
                        if ($idx -lt 0) { $idx = $opts.Count - 1 }
                    } elseif ($key.Key -eq 'RightArrow' -or $key.Key -eq 'Spacebar') {
                        $idx++
                        if ($idx -ge $opts.Count) { $idx = 0 }
                    }
                    $formData[$currItem.Key] = $idx
                } elseif ($currItem.Type -eq "Toggle") {
                    if ($key.Key -eq 'Spacebar' -or $key.Key -eq 'LeftArrow' -or $key.Key -eq 'RightArrow') {
                        $formData[$currItem.Key] = -not $formData[$currItem.Key]
                    }
                } elseif ($currItem.Type -in @("Field", "Password") -and $key.Key -eq 'Spacebar') {
                    $k = $currItem.Key
                    if ($formData[$k].Length -lt ($inputWidth - 2)) {
                        $formData[$k] += " "
                    }
                }
            }
        }
        elseif ($key.Key -eq 'Backspace') {
            if ($focusedItemIndex -ge 0) {
                $currItem = $displayItems[$focusedItemIndex]
                if ($currItem.Type -eq "Field" -or $currItem.Type -eq "Password") {
                    $k = $currItem.Key
                    if ($formData[$k].Length -gt 0) {
                        $formData[$k] = $formData[$k].Substring(0, $formData[$k].Length - 1)
                    }
                }
            }
        }
        else {
            if ($focusedItemIndex -ge 0) {
                $currItem = $displayItems[$focusedItemIndex]
                if ($currItem.Type -eq "Field" -or $currItem.Type -eq "Password") {
                    $k = $currItem.Key
                    if ($key.KeyChar -ge 32 -and $key.KeyChar -le 126) {
                        if ($formData[$k].Length -lt ($inputWidth - 2)) {
                            $formData[$k] += $key.KeyChar
                        }
                    }
                }
            }
        }
    }
}
