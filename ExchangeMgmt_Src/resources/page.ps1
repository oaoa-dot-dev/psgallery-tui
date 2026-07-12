# resources/page.ps1
$resourcePageShortcuts = @("Ctrl+N: New", "Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+L: Logs", "Ctrl+Q: Exit")

function Draw-ResourcePage {
    param(
        $RightWidth,
        $Height,
        $ActiveItems,
        $SelectedIndex,
        $ScrollOffset
    )
    $totalW = 0
    foreach ($col in $resourceCols) {
        if ($col.Prop -ne 'DisplayName') { $totalW += $col.Width + 1 }
    }
    $nameCol = $resourceCols | Where-Object { $_.Prop -eq 'DisplayName' }
    if ($nameCol) {
        $nameCol.Width = $RightWidth - $totalW - 1
        if ($nameCol.Width -lt 10) { $nameCol.Width = 10 }
    }

    Draw-TableHeader ($global:leftWidth + 2) 2 $resourceCols $RightWidth
    Draw-TableRows $ActiveItems $SelectedIndex $ScrollOffset $resourceCols ($global:leftWidth + 2) 3 $RightWidth ($Height - 5) ($global:focusArea -eq 1)
}

function Handle-ResourcePageInput {
    param(
        $Key,
        $Height,
        $ActiveItems
    )
    $tableHeight = $Height - 5
    $itemsCount = if ($ActiveItems) { $ActiveItems.Count } else { 0 }
    
    if ($Key.Key -eq 'UpArrow') {
        if ($script:tableSelectedIndex -gt 0) {
            $script:tableSelectedIndex--
            if ($script:tableSelectedIndex -lt $script:tableScrollOffset) { $script:tableScrollOffset = $script:tableSelectedIndex }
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
            Show-ResourcePropertiesSidebar $ActiveItems[$script:tableSelectedIndex] $script:width $script:height $script:visibleNodes $script:selectedCategoryIndex $script:treeScrollOffset $ActiveItems $script:tableSelectedIndex $script:tableScrollOffset $script:statusText
            $script:redrawAll = $true
        }
    }
    elseif ($Key.Key -eq 'Tab' -or $Key.Key -eq 'Escape') {
        $global:focusArea = 0
        $script:redrawAll = $true
    }
}
