# group/new.ps1

function Show-NewGroupWizard {
    param($Width, $Height, [int]$GroupTypeIndex = 0)
    
    $groupTypes = @("Microsoft 365 Group", "Distribution List", "Dynamic Distribution List", "Mail-enabled Security Group")
    $groupTypeStr = $groupTypes[$GroupTypeIndex]
    
    $steps = @(
        @{
            Title = "Basics"
            Description = "Set up the basic info for the group."
            Items = @(
                @{ Type = "Field"; Key = "Name"; Label = "Name" }
                @{ Type = "Field"; Key = "Description"; Label = "Description" }
            )
        },
        @{
            Title = "Settings"
            Description = "Configure email and privacy settings."
            Items = @(
                @{ Type = "Field"; Key = "Alias"; Label = "Email address (Alias)" }
            )
        }
    )
    
    if ($GroupTypeIndex -eq 0) {
        $steps[1].Items += @{ Type = "OptionGroup"; Key = "Privacy"; Label = "Privacy"; Options = @("Public", "Private"); Default = 1 }
    }
    
    $steps += @{
        Title = "Review"
        Description = "Review the group settings before creation."
        IsReview = $true
        Items = @()
    }
    
    $result = Show-WizardDialog "New $groupTypeStr" $steps $Width $Height
    if ($result) {
        if ($GroupTypeIndex -eq 0) {
            $cmdStr = "New-UnifiedGroup -DisplayName '$($result.Name)' -Alias '$($result.Alias)'"
            $privacyMap = @("Public", "Private")
            $cmdStr += " -AccessType $($privacyMap[$result.Privacy])"
        } elseif ($GroupTypeIndex -eq 1) {
            $cmdStr = "New-DistributionGroup -Name '$($result.Name)' -DisplayName '$($result.Name)' -Alias '$($result.Alias)'"
        } elseif ($GroupTypeIndex -eq 2) {
            $cmdStr = "New-DynamicDistributionGroup -Name '$($result.Name)' -Alias '$($result.Alias)'"
        } elseif ($GroupTypeIndex -eq 3) {
            $cmdStr = "New-DistributionGroup -Name '$($result.Name)' -DisplayName '$($result.Name)' -Alias '$($result.Alias)' -Type Security"
        }
        
        $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
        
        try {
            # Execute actual cmdlet if available
            $cmdletName = if ($GroupTypeIndex -eq 0) { "New-UnifiedGroup" } elseif ($GroupTypeIndex -eq 2) { "New-DynamicDistributionGroup" } else { "New-DistributionGroup" }
            
            if (Get-Command $cmdletName -ErrorAction SilentlyContinue) {
                if ($GroupTypeIndex -eq 0) {
                    $privacyMap = @("Public", "Private")
                    New-UnifiedGroup -DisplayName $result.Name -Alias $result.Alias -AccessType $privacyMap[$result.Privacy] -Confirm:$false
                } elseif ($GroupTypeIndex -eq 1) {
                    New-DistributionGroup -Name $result.Name -DisplayName $result.Name -Alias $result.Alias -Confirm:$false
                } elseif ($GroupTypeIndex -eq 2) {
                    New-DynamicDistributionGroup -Name $result.Name -Alias $result.Alias -Confirm:$false
                } elseif ($GroupTypeIndex -eq 3) {
                    New-DistributionGroup -Name $result.Name -DisplayName $result.Name -Alias $result.Alias -Type Security -Confirm:$false
                }
                
                $global:powershellLogs.Add("Success: Group '$($result.Name)' created successfully.") | Out-Null
                $script:groupList = $null # Force refresh
            } else {
                $global:powershellLogs.Add("Success: Group '$($result.Name)' created successfully. (Simulation)") | Out-Null
                $script:groupList = $null
            }
        } catch {
            $global:powershellLogs.Add("Error: $_") | Out-Null
        }
        
        $okItems = [System.Collections.ArrayList]::new()
        $okItems.Add("OK") | Out-Null
        Show-ListSelectionDialog "Group creation processed." "Notice" $okItems 0 $Width $Height | Out-Null
    }
    
    $script:redrawAll = $true
}
