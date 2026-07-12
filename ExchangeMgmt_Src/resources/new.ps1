# resources/new.ps1

function Show-NewResourceWizard {
    param($Width, $Height)
    
    # Fetch domains for dropdown
    $domainsList = Get-AcceptedDomainsList
    $domainOptions = @()
    foreach ($d in $domainsList) {
        $domainOptions += $d.DomainName
    }
    if ($domainOptions.Count -eq 0) {
        $domainOptions = @("contoso.com")
    }
    
    $steps = @(
        @{
            Title = "Resource Type"
            Description = "Select the type of resource mailbox to create."
            Items = @(
                @{ Type = "OptionGroup"; Key = "ResourceType"; Label = "Resource type"; Options = @("Room", "Equipment") }
            )
        },
        @{
            Title = "Basics"
            Description = "Set up the basic info for the resource."
            Items = @(
                @{ Type = "Field"; Key = "Name"; Label = "Name" }
                @{ Type = "Field"; Key = "Alias"; Label = "Alias" }
                @{ Type = "OptionGroup"; Key = "DomainIndex"; Label = "Domain"; Options = $domainOptions; Default = 0 }
            )
        },
        @{
            Title = "Details"
            Description = "Provide additional details for this resource."
            Items = @(
                @{ Type = "Field"; Key = "Capacity"; Label = "Capacity" }
                @{ Type = "Field"; Key = "Location"; Label = "Location" }
                @{ Type = "Field"; Key = "Phone"; Label = "Phone Number" }
                @{ Type = "Field"; Key = "Department"; Label = "Department" }
                @{ Type = "Field"; Key = "Company"; Label = "Company" }
                @{ Type = "Field"; Key = "ABP"; Label = "Address book Policy" }
                @{ Type = "Field"; Key = "Street"; Label = "Street" }
                @{ Type = "Field"; Key = "City"; Label = "City" }
                @{ Type = "Field"; Key = "StateOrProvince"; Label = "State/Province" }
                @{ Type = "Field"; Key = "PostalCode"; Label = "Zip/Postal Code" }
                @{ Type = "Field"; Key = "Country"; Label = "Country" }
            )
        },
        @{
            Title = "Review"
            Description = "Review the resource settings before creation."
            IsReview = $true
            Items = @()
        }
    )
    
    $result = Show-WizardDialog "New Resource" $steps $Width $Height
    if ($result) {
        $typeStr = if ($result.ResourceType -eq 0) { "Room" } else { "Equipment" }
        $fullEmail = "$($result.Alias)@$($domainOptions[$result.DomainIndex])"
        
        $cmdStr = "New-Mailbox -Name '$($result.Name)' -Alias '$($result.Alias)' -PrimarySmtpAddress '$fullEmail' -$typeStr"
        if ($result.Capacity) { $cmdStr += " -ResourceCapacity $($result.Capacity)" }
        
        $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
        
        try {
            if (Get-Command New-Mailbox -ErrorAction SilentlyContinue) {
                $params = @{
                    Name = $result.Name
                    Alias = $result.Alias
                    PrimarySmtpAddress = $fullEmail
                }
                if ($result.ResourceType -eq 0) { $params.Room = $true } else { $params.Equipment = $true }
                if ($result.Capacity) { $params.ResourceCapacity = $result.Capacity }
                
                New-Mailbox @params -Confirm:$false
                $global:powershellLogs.Add("Success: Resource '$($result.Name)' created successfully.") | Out-Null
                
                # Execute Set-User for the other details
                $setUserParams = @{}
                if ($result.Location) { $setUserParams.Office = $result.Location }
                if ($result.Phone) { $setUserParams.Phone = $result.Phone }
                if ($result.Department) { $setUserParams.Department = $result.Department }
                if ($result.Company) { $setUserParams.Company = $result.Company }
                if ($result.Street) { $setUserParams.StreetAddress = $result.Street }
                if ($result.City) { $setUserParams.City = $result.City }
                if ($result.StateOrProvince) { $setUserParams.StateOrProvince = $result.StateOrProvince }
                if ($result.PostalCode) { $setUserParams.PostalCode = $result.PostalCode }
                if ($result.Country) { $setUserParams.CountryOrRegion = $result.Country }
                
                if ($setUserParams.Count -gt 0) {
                    $setCmdStr = "Set-User -Identity '$($result.Alias)'"
                    foreach ($k in $setUserParams.Keys) { $setCmdStr += " -$k '$($setUserParams[$k])'" }
                    $global:powershellLogs.Add("Executing: $setCmdStr") | Out-Null
                    Set-User -Identity $result.Alias @setUserParams -Confirm:$false
                }
                
                # Execute Set-Mailbox for ABP
                if ($result.ABP) {
                    $setMbCmdStr = "Set-Mailbox -Identity '$($result.Alias)' -AddressBookPolicy '$($result.ABP)'"
                    $global:powershellLogs.Add("Executing: $setMbCmdStr") | Out-Null
                    Set-Mailbox -Identity $result.Alias -AddressBookPolicy $result.ABP -Confirm:$false
                }
                
                $script:resourceList = $null # Force refresh
            } else {
                if ($result.Location -or $result.Phone -or $result.Department) {
                    $global:powershellLogs.Add("Executing: Set-User -Identity '$($result.Alias)' ...") | Out-Null
                }
                if ($result.ABP) {
                    $global:powershellLogs.Add("Executing: Set-Mailbox -Identity '$($result.Alias)' -AddressBookPolicy '$($result.ABP)'") | Out-Null
                }
                $global:powershellLogs.Add("Success: Resource '$($result.Name)' created successfully. (Simulation)") | Out-Null
                $script:resourceList = $null
            }
        } catch {
            $global:powershellLogs.Add("Error: $_") | Out-Null
        }
        
        $okItems = [System.Collections.ArrayList]::new()
        $okItems.Add("OK") | Out-Null
        Show-ListSelectionDialog "Resource creation processed." "Notice" $okItems 0 $Width $Height | Out-Null
    }
    
    $script:redrawAll = $true
}
