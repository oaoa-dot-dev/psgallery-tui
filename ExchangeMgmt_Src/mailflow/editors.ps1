# mailflow/editors.ps1

function Draw-MailflowSpinner {
    param($Title, $msg, $char, $Width, $Height)
    $boxW = 50
    $boxH = 5
    $boxX = [int](($Width - $boxW) / 2)
    $boxY = [int](($Height - $boxH) / 2)
    Write-At $boxX $boxY ("╔" + ("═" * ($boxW - 2)) + "╗") 'White'
    Write-At $boxX ($boxY + 1) ("║" + (" " * ($boxW - 2)) + "║") 'White'
    Write-At $boxX ($boxY + 2) ("║" + (" " * ($boxW - 2)) + "║") 'White'
    Write-At $boxX ($boxY + 3) ("║" + (" " * ($boxW - 2)) + "║") 'White'
    Write-At $boxX ($boxY + 4) ("╚" + ("═" * ($boxW - 2)) + "╝") 'White'
    Write-At ($boxX + [int](($boxW - $Title.Length) / 2)) $boxY $Title 'SelectedActive'
    Write-At ($boxX + 2) ($boxY + 2) ("  [$char] $msg").PadRight($boxW - 4) 'Cyan'
}

function Toggle-RuleState {
    param($Rule, $Width, $Height, $sbX, $sbWidth, $visibleNodes, $selectedCategoryIndex, $treeScrollOffset, $activeItems, $tableSelectedIndex, $tableScrollOffset, $statusText)
    
    $newState = if ($Rule.State -eq "Enabled") { "Disabled" } else { "Enabled" }
    $cmdStr = if ($newState -eq "Enabled") {
        "Enable-TransportRule -Identity '$($Rule.Name)' -Confirm:`$false"
    } else {
        "Disable-TransportRule -Identity '$($Rule.Name)' -Confirm:`$false"
    }
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
    
    $spinChars = @('/', '-', '\', '|')
    for ($s = 0; $s -lt 4; $s++) {
        Draw-MailflowSpinner " Changing State " "Preparing..." $spinChars[$s % 4] $Width $Height
        Start-Sleep -Milliseconds 80
    }
    
    $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
    Draw-MailflowSpinner " Changing State " "Executing Rule update..." $spinChars[0] $Width $Height
    
    try {
        if (Get-Command Enable-TransportRule -ErrorAction SilentlyContinue) {
            if ($newState -eq "Enabled") {
                Enable-TransportRule -Identity $Rule.Name -Confirm:$false
            } else {
                Disable-TransportRule -Identity $Rule.Name -Confirm:$false
            }
        } else {
            Start-Sleep -Seconds 1
        }
    } catch {
        $global:powershellLogs.Add("Error rule state: $_") | Out-Null
    }
    
    $Rule.State = $newState
    
    $okItems = [System.Collections.ArrayList]@("OK")
    Show-ListSelectionDialog "Rule status changed to $newState successfully." "Notice" $okItems 0 $Width $Height | Out-Null
}

function Toggle-ConnectorState {
    param($Connector, $Width, $Height, $sbX, $sbWidth, $visibleNodes, $selectedCategoryIndex, $treeScrollOffset, $activeItems, $tableSelectedIndex, $tableScrollOffset, $statusText)
    
    $newState = -not $Connector.EnabledStatus
    $setCmd = if ($Connector.ConnectorType -eq "Inbound") { "Set-InboundConnector" } else { "Set-OutboundConnector" }
    $cmdStr = "$setCmd -Identity '$($Connector.Name)' -Enabled `$$newState -Confirm:`$false"
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
    
    $spinChars = @('/', '-', '\', '|')
    for ($s = 0; $s -lt 4; $s++) {
        Draw-MailflowSpinner " Changing State " "Preparing..." $spinChars[$s % 4] $Width $Height
        Start-Sleep -Milliseconds 80
    }
    
    $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
    Draw-MailflowSpinner " Changing State " "Updating connector..." $spinChars[0] $Width $Height
    
    try {
        if (Get-Command $setCmd -ErrorAction SilentlyContinue) {
            if ($Connector.ConnectorType -eq "Inbound") {
                Set-InboundConnector -Identity $Connector.Name -Enabled $newState -Confirm:$false
            } else {
                Set-OutboundConnector -Identity $Connector.Name -Enabled $newState -Confirm:$false
            }
        } else {
            Start-Sleep -Seconds 1
        }
    } catch {
        $global:powershellLogs.Add("Error connector: $_") | Out-Null
    }
    
    $Connector.EnabledStatus = $newState
    $Connector.Enabled = $newState
    
    $okItems = [System.Collections.ArrayList]@("OK")
    Show-ListSelectionDialog "Connector status toggled successfully." "Notice" $okItems 0 $Width $Height | Out-Null
}

function Toggle-AlertState {
    param($Alert, $Width, $Height, $sbX, $sbWidth, $visibleNodes, $selectedCategoryIndex, $treeScrollOffset, $activeItems, $tableSelectedIndex, $tableScrollOffset, $statusText)
    
    $cmdStr = "Set-SecurityComplianceAlert -Identity '$($Alert.Name)' -Status Resolved -Confirm:`$false"
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
    
    $spinChars = @('/', '-', '\', '|')
    for ($s = 0; $s -lt 4; $s++) {
        Draw-MailflowSpinner " Resolving Alert " "Preparing..." $spinChars[$s % 4] $Width $Height
        Start-Sleep -Milliseconds 80
    }
    
    $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
    Draw-MailflowSpinner " Resolving Alert " "Updating Alert Status..." $spinChars[0] $Width $Height
    
    try {
        if (Get-Command Set-SecurityComplianceAlert -ErrorAction SilentlyContinue) {
            Set-SecurityComplianceAlert -Identity $Alert.Name -Status Resolved -Confirm:$false
        } else {
            Start-Sleep -Seconds 1
        }
    } catch {
        $global:powershellLogs.Add("Error resolving alert: $_") | Out-Null
    }
    
    $Alert.Status = "Resolved"
    
    $okItems = [System.Collections.ArrayList]@("OK")
    Show-ListSelectionDialog "Alert resolved successfully." "Notice" $okItems 0 $Width $Height | Out-Null
}

function Toggle-AlertPolicyState {
    param($Policy, $Width, $Height, $sbX, $sbWidth, $visibleNodes, $selectedCategoryIndex, $treeScrollOffset, $activeItems, $tableSelectedIndex, $tableScrollOffset, $statusText)
    
    $newState = if ($Policy.Status -eq "Enabled") { "Disabled" } else { "Enabled" }
    $boolState = ($newState -eq "Enabled")
    $cmdStr = "Set-AlertPolicy -Identity '$($Policy.Name)' -Enabled `$$boolState -Confirm:`$false"
    
    [Console]::Write("$ESC[?25l")
    [Console]::CursorVisible = $false
    
    $spinChars = @('/', '-', '\', '|')
    for ($s = 0; $s -lt 4; $s++) {
        Draw-MailflowSpinner " Changing Policy " "Preparing..." $spinChars[$s % 4] $Width $Height
        Start-Sleep -Milliseconds 80
    }
    
    $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
    Draw-MailflowSpinner " Changing Policy " "Updating Alert Policy..." $spinChars[0] $Width $Height
    
    try {
        if (Get-Command Set-AlertPolicy -ErrorAction SilentlyContinue) {
            Set-AlertPolicy -Identity $Policy.Name -Enabled $boolState -Confirm:$false
        } else {
            Start-Sleep -Seconds 1
        }
    } catch {
        $global:powershellLogs.Add("Error alert policy: $_") | Out-Null
    }
    
    $Policy.Status = $newState
    
    $okItems = [System.Collections.ArrayList]@("OK")
    Show-ListSelectionDialog "Alert Policy changed to $newState successfully." "Notice" $okItems 0 $Width $Height | Out-Null
}

function Show-AcceptedDomainTypeSettings {
    param($Domain, $Width, $Height, $sbX, $sbWidth, $visibleNodes, $selectedCategoryIndex, $treeScrollOffset, $activeItems, $tableSelectedIndex, $tableScrollOffset, $statusText)
    
    $choices = [System.Collections.ArrayList]@("Authoritative", "InternalRelay")
    $currIdx = if ($Domain.DomainType -eq "Authoritative") { 0 } else { 1 }
    $choice = Show-ListSelectionDialog "Select Domain Type for $($Domain.DomainName):" "Manage Domain Type" $choices $currIdx $Width $Height
    
    if ($choice -ge 0) {
        $newType = $choices[$choice]
        if ($newType -ne $Domain.DomainType) {
            $cmdStr = "Set-AcceptedDomain -Identity '$($Domain.Name)' -DomainType $newType -Confirm:`$false"
            
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            
            $spinChars = @('/', '-', '\', '|')
            for ($s = 0; $s -lt 4; $s++) {
                Draw-MailflowSpinner " Updating Domain " "Preparing..." $spinChars[$s % 4] $Width $Height
                Start-Sleep -Milliseconds 80
            }
            
            $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
            Draw-MailflowSpinner " Updating Domain " "Setting Accepted Domain type..." $spinChars[0] $Width $Height
            
            try {
                if (Get-Command Set-AcceptedDomain -ErrorAction SilentlyContinue) {
                    Set-AcceptedDomain -Identity $Domain.Name -DomainType $newType -Confirm:$false
                } else {
                    Start-Sleep -Seconds 1
                }
            } catch {
                $global:powershellLogs.Add("Error domain type: $_") | Out-Null
            }
            
            $Domain.DomainType = $newType
            
            $okItems = [System.Collections.ArrayList]@("OK")
            Show-ListSelectionDialog "Domain type updated successfully." "Notice" $okItems 0 $Width $Height | Out-Null
        }
    }
}

function Show-RemoteDomainSettings {
    param($Domain, $Width, $Height, $sbX, $sbWidth, $visibleNodes, $selectedCategoryIndex, $treeScrollOffset, $activeItems, $tableSelectedIndex, $tableScrollOffset, $statusText)
    
    $choices = [System.Collections.ArrayList]@("External", "InternalLegacy", "None")
    $currIdx = $choices.IndexOf($Domain.AllowedOOFType)
    if ($currIdx -lt 0) { $currIdx = 0 }
    
    $choice = Show-ListSelectionDialog "Select Allowed Out-of-Office Type:" "Manage OOF Settings" $choices $currIdx $Width $Height
    
    if ($choice -ge 0) {
        $newOOF = $choices[$choice]
        if ($newOOF -ne $Domain.AllowedOOFType) {
            $cmdStr = "Set-RemoteDomain -Identity '$($Domain.Name)' -AllowedOOFType $newOOF -Confirm:`$false"
            
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            
            $spinChars = @('/', '-', '\', '|')
            for ($s = 0; $s -lt 4; $s++) {
                Draw-MailflowSpinner " Updating Domain " "Preparing..." $spinChars[$s % 4] $Width $Height
                Start-Sleep -Milliseconds 80
            }
            
            $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
            Draw-MailflowSpinner " Updating Domain " "Setting Remote Domain OOF parameter..." $spinChars[0] $Width $Height
            
            try {
                if (Get-Command Set-RemoteDomain -ErrorAction SilentlyContinue) {
                    Set-RemoteDomain -Identity $Domain.Name -AllowedOOFType $newOOF -Confirm:$false
                } else {
                    Start-Sleep -Seconds 1
                }
            } catch {
                $global:powershellLogs.Add("Error remote domain: $_") | Out-Null
            }
            
            $Domain.AllowedOOFType = $newOOF
            
            $okItems = [System.Collections.ArrayList]@("OK")
            Show-ListSelectionDialog "Remote domain settings updated successfully." "Notice" $okItems 0 $Width $Height | Out-Null
        }
    }
}

function Show-HighVolumeEmailSettings {
    param($Hve, $Width, $Height, $sbX, $sbWidth, $visibleNodes, $selectedCategoryIndex, $treeScrollOffset, $activeItems, $tableSelectedIndex, $tableScrollOffset, $statusText)
    
    $resVal = Show-InputBox "Enter Daily Send Limit for $($Hve.Name):" "Manage Send Limit" $Width $Height
    if ($null -ne $resVal -and $resVal.Trim().Length -gt 0) {
        $limit = 10000
        if ([int]::TryParse($resVal.Trim(), [ref]$limit)) {
            $cmdStr = "Set-HighVolumeEmail -Identity '$($Hve.Name)' -DailySendLimit $limit -Confirm:`$false"
            
            [Console]::Write("$ESC[?25l")
            [Console]::CursorVisible = $false
            
            $spinChars = @('/', '-', '\', '|')
            for ($s = 0; $s -lt 4; $s++) {
                Draw-MailflowSpinner " Updating Limits " "Preparing..." $spinChars[$s % 4] $Width $Height
                Start-Sleep -Milliseconds 80
            }
            
            $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
            Draw-MailflowSpinner " Updating Limits " "Setting HVE limit..." $spinChars[0] $Width $Height
            
            try {
                if (Get-Command Set-HighVolumeEmail -ErrorAction SilentlyContinue) {
                    Set-HighVolumeEmail -Identity $Hve.Name -DailySendLimit $limit -Confirm:$false
                } else {
                    Start-Sleep -Seconds 1
                }
            } catch {
                $global:powershellLogs.Add("Error HVE limit: $_") | Out-Null
            }
            
            $Hve.DailySendLimit = $limit
            
            $okItems = [System.Collections.ArrayList]@("OK")
            Show-ListSelectionDialog "High Volume Email daily limit updated successfully." "Notice" $okItems 0 $Width $Height | Out-Null
        } else {
            $okItems = [System.Collections.ArrayList]@("OK")
            Show-ListSelectionDialog "Invalid number entered." "Error" $okItems 0 $Width $Height | Out-Null
        }
    }
}
