# mailflow/page.ps1

$mailflowPageShortcuts = @("Ctrl+2: Search", "Ctrl+3: Refresh", "Ctrl+L: Logs", "Ctrl+Q: Exit")

function Get-MailFlowCols([string]$nodeId) {
    switch ($nodeId) {
        "MessageTrace" { return $messageTraceCols }
        "Rules" { return $rulesCols }
        "RemoteDomains" { return $remoteDomainCols }
        "AcceptedDomains" { return $acceptedDomainCols }
        "Connectors" { return $connectorCols }
        "HighVolumeEmail" { return $hveCols }
        "Alerts" { return $alertCols }
        "AlertPolicies" { return $alertPolicyCols }
    }
}

function Draw-MailFlowPage {
    param(
        $NodeId,
        $RightWidth,
        $Height,
        $ActiveItems,
        $SelectedIndex,
        $ScrollOffset
    )
    $cols = Get-MailFlowCols $NodeId
    
    $totalW = 0
    foreach ($col in $cols) {
        if ($col.Prop -ne 'Name' -and $col.Prop -ne 'SenderAddress') { $totalW += $col.Width + 1 }
    }
    
    $mainCol = $cols[0]
    $mainCol.Width = $RightWidth - $totalW - 1
    if ($mainCol.Width -lt 10) { $mainCol.Width = 10 }

    Draw-TableHeader ($global:leftWidth + 2) 2 $cols $RightWidth
    Draw-TableRows $ActiveItems $SelectedIndex $ScrollOffset $cols ($global:leftWidth + 2) 3 $RightWidth ($Height - 5) ($global:focusArea -eq 1)
}

function Handle-MailFlowPageInput {
    param(
        $NodeId,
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
            Show-MailFlowPropertiesSidebar $NodeId $ActiveItems[$script:tableSelectedIndex] $script:width $script:height $script:visibleNodes $script:selectedCategoryIndex $script:treeScrollOffset $ActiveItems $script:tableSelectedIndex $script:tableScrollOffset $script:statusText
            $script:redrawAll = $true
        }
    }
    elseif ($Key.Key -eq 'Tab' -or $Key.Key -eq 'Escape') {
        $global:focusArea = 0
        $script:redrawAll = $true
    }
}
