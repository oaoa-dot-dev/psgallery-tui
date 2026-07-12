# group/page.ps1
$groupPageShortcuts = @("Ctrl+N: New", "Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+L: Logs", "Ctrl+Q: Exit")

function Draw-GroupPage {
    param(
        $RightWidth,
        $Height,
        $ActiveItems,
        $SelectedIndex,
        $ScrollOffset
    )
    $totalW = 0
    foreach ($col in $groupCols) {
        if ($col.Prop -ne 'DisplayName') { $totalW += $col.Width + 1 }
    }
    $nameCol = $groupCols | Where-Object { $_.Prop -eq 'DisplayName' }
    if ($nameCol) {
        $nameCol.Width = $RightWidth - $totalW - 1
        if ($nameCol.Width -lt 10) { $nameCol.Width = 10 }
    }

    # Draw group tabs bar
    Write-At ($global:leftWidth + 2) 2 (" " * ($RightWidth - 2)) 'Reset'
    $groupTabs = @("Microsoft 365", "Distribution list", "Dynamic distribution list", "Mail-enabled security")
    $tabX = $global:leftWidth + 4
    for ($t = 0; $t -lt $groupTabs.Count; $t++) {
        $tabName = " $($groupTabs[$t]) "
        if ($t -eq $global:activeGroupTabIndex) {
            if ($global:focusArea -eq 1 -and $global:groupDialogFocus -eq 0) {
                Write-At $tabX 2 $tabName 'SelectedActive'
            } else {
                Write-At $tabX 2 $tabName 'SelectedInactive'
            }
        } else {
            Write-At $tabX 2 $tabName 'Header'
        }
        $tabX += $tabName.Length + 2
    }
    Write-At ($global:leftWidth + 2) 3 ("─" * $RightWidth) 'Gray'

    Draw-TableHeader ($global:leftWidth + 2) 4 $groupCols $RightWidth
    $isTableFocused = ($global:focusArea -eq 1 -and $global:groupDialogFocus -eq 1)
    Draw-TableRows $ActiveItems $SelectedIndex $ScrollOffset $groupCols ($global:leftWidth + 2) 5 $RightWidth ($Height - 7) $isTableFocused
}

function Handle-GroupPageInput {
    param(
        $Key,
        $Height,
        $ActiveItems
    )
    $tableHeight = $Height - 7
    $itemsCount = if ($ActiveItems) { $ActiveItems.Count } else { 0 }
    if ($null -eq $global:groupDialogFocus) { $global:groupDialogFocus = 0 }
    
    if ($global:groupDialogFocus -eq 0) {
        if ($Key.Key -eq 'LeftArrow') {
            $global:activeGroupTabIndex--
            if ($global:activeGroupTabIndex -lt 0) { $global:activeGroupTabIndex = 3 }
            $script:tableSelectedIndex = 0
            $script:tableScrollOffset = 0
            $script:needsDetailsRedraw = $true
            $script:needsStatusRedraw = $true
        }
        elseif ($Key.Key -eq 'RightArrow') {
            $global:activeGroupTabIndex++
            if ($global:activeGroupTabIndex -gt 3) { $global:activeGroupTabIndex = 0 }
            $script:tableSelectedIndex = 0
            $script:tableScrollOffset = 0
            $script:needsDetailsRedraw = $true
            $script:needsStatusRedraw = $true
        }
        elseif ($Key.Key -eq 'DownArrow' -or $Key.Key -eq 'Tab') {
            if ($itemsCount -gt 0) {
                $global:groupDialogFocus = 1
                $script:tableSelectedIndex = 0
                $script:tableScrollOffset = 0
                $script:needsDetailsRedraw = $true
            }
        }
        elseif ($Key.Key -eq 'Escape') {
            $global:focusArea = 0
            $script:redrawAll = $true
        }
    }
    else {
        if ($Key.Key -eq 'UpArrow') {
            if ($script:tableSelectedIndex -gt 0) {
                $script:tableSelectedIndex--
                if ($script:tableSelectedIndex -lt $script:tableScrollOffset) { $script:tableScrollOffset = $script:tableSelectedIndex }
                $script:needsDetailsRedraw = $true
            } else {
                $global:groupDialogFocus = 0
                $script:needsDetailsRedraw = $true
            }
        }
        elseif ($Key.Key -eq 'DownArrow') {
            if ($script:tableSelectedIndex -lt ($itemsCount - 1)) {
                $script:tableSelectedIndex++
                if ($script:tableSelectedIndex -ge ($script:tableScrollOffset + $tableHeight)) {
                    $script:tableScrollOffset = $script:tableSelectedIndex - $tableHeight + 1
                }
                $script:needsDetailsRedraw = $true
            }
        }
        elseif ($Key.Key -eq 'PageUp') {
            $script:tableSelectedIndex = [Math]::Max(0, $script:tableSelectedIndex - $tableHeight)
            $script:tableScrollOffset = [Math]::Max(0, $script:tableScrollOffset - $tableHeight)
            if ($script:tableSelectedIndex -lt $script:tableScrollOffset) { $script:tableSelectedIndex = $script:tableScrollOffset }
            $script:needsDetailsRedraw = $true
        }
        elseif ($Key.Key -eq 'PageDown') {
            $script:tableSelectedIndex = [Math]::Min($itemsCount - 1, $script:tableSelectedIndex + $tableHeight)
            $script:tableScrollOffset = [Math]::Min($itemsCount - $tableHeight, $script:tableScrollOffset + $tableHeight)
            if ($script:tableScrollOffset -lt 0) { $script:tableScrollOffset = 0 }
            if ($script:tableSelectedIndex -ge ($script:tableScrollOffset + $tableHeight)) {
                $script:tableSelectedIndex = $script:tableScrollOffset + $tableHeight - 1
            }
            $script:needsDetailsRedraw = $true
        }
        elseif ($Key.Key -eq 'Enter') {
            if ($itemsCount -gt 0 -and $script:tableSelectedIndex -lt $itemsCount) {
                Show-GroupPropertiesSidebar $ActiveItems[$script:tableSelectedIndex] $script:width $script:height $script:visibleNodes $script:selectedCategoryIndex $script:treeScrollOffset $ActiveItems $script:tableSelectedIndex $script:tableScrollOffset $script:statusText
                $script:redrawAll = $true
            }
        }
        elseif ($Key.Key -eq 'Tab' -or $Key.Key -eq 'Escape') {
            $global:groupDialogFocus = 0
            $global:focusArea = 0
            $script:redrawAll = $true
        }
    }
}
