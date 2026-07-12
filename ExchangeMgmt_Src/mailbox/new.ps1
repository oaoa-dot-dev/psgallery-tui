# mailbox/new.ps1

function Show-NewMailboxWizard {
    param($Width, $Height)
    
    $steps = @(
        @{
            Title = "Basics"
            Description = "Enter basic information for the new shared mailbox."
            Items = @(
                @{ Type = "Field"; Key = "DisplayName"; Label = "Display name" }
                @{ Type = "Field"; Key = "Alias"; Label = "Email address (Alias)" }
            )
        },
        @{
            Title = "Review"
            Description = "Review the shared mailbox settings before creation."
            IsReview = $true
            Items = @()
        }
    )
    
    $result = Show-WizardDialog "New Shared Mailbox" $steps $Width $Height
    if ($result) {
        $cmdStr = "New-Mailbox -Shared -Name '$($result.Alias)' -DisplayName '$($result.DisplayName)' -Alias '$($result.Alias)'"
        
        $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
        
        try {
            if (Get-Command New-Mailbox -ErrorAction SilentlyContinue) {
                $params = @{
                    Shared = $true
                    Alias = $result.Alias
                    DisplayName = $result.DisplayName
                    Name = $result.Alias
                }
                
                New-Mailbox @params -Confirm:$false
                $global:powershellLogs.Add("Success: Shared Mailbox '$($result.DisplayName)' created successfully.") | Out-Null
                $script:mailboxList = $null # Force list refresh
            } else {
                $global:powershellLogs.Add("Success: Shared Mailbox '$($result.DisplayName)' created successfully. (Simulation)") | Out-Null
                $script:mailboxList = $null
            }
        } catch {
            $global:powershellLogs.Add("Error: $_") | Out-Null
        }
        
        $okItems = [System.Collections.ArrayList]::new()
        $okItems.Add("OK") | Out-Null
        Show-ListSelectionDialog "Shared Mailbox creation processed." "Notice" $okItems 0 $Width $Height | Out-Null
    }
    
    # Needs redraw after modal closes
    $script:redrawAll = $true
}
