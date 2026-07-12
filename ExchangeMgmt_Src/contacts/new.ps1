# contacts/new.ps1

function Show-NewContactWizard {
    param($Width, $Height)
    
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
            Title = "Contact Type"
            Description = "Select the type of contact to create."
            Items = @(
                @{ Type = "OptionGroup"; Key = "ContactType"; Label = "Type"; Options = @("New Mail Contact", "New Mail User") }
            )
        },
        @{
            Title = "Basics"
            Description = "Enter basic information for the new mail contact."
            Condition = { param($f) $f.ContactType -eq 0 }
            Items = @(
                @{ Type = "Field"; Key = "C_FirstName"; Label = "First name" }
                @{ 
                    Type = "Field"; Key = "C_LastName"; Label = "Last name"
                    OnBlur = { param($f) if (-not $f.C_DisplayName -or $f.C_DisplayName.Trim() -eq "") { $f.C_DisplayName = ("$($f.C_FirstName) $($f.C_LastName)").Trim() } }
                }
                @{ Type = "Field"; Key = "C_Initials"; Label = "Initials" }
                @{ Type = "Field"; Key = "C_DisplayName"; Label = "Display name" }
                @{ Type = "Field"; Key = "C_Alias"; Label = "Alias" }
                @{ Type = "Field"; Key = "C_ExternalEmailAddress"; Label = "External email address" }
            )
        },
        @{
            Title = "Contact Information"
            Description = "Optional contact information."
            Condition = { param($f) $f.ContactType -eq 0 }
            Items = @(
                @{ Type = "Field"; Key = "C_MobilePhone"; Label = "Mobile phone" }
                @{ Type = "Field"; Key = "C_WorkPhone"; Label = "Work phone" }
                @{ Type = "Field"; Key = "C_Fax"; Label = "Fax phone" }
                @{ Type = "Field"; Key = "C_WebPage"; Label = "Website" }
                @{ Type = "Field"; Key = "C_StreetAddress"; Label = "Street" }
                @{ Type = "Field"; Key = "C_City"; Label = "City" }
                @{ Type = "Field"; Key = "C_StateOrProvince"; Label = "State/Province" }
                @{ Type = "Field"; Key = "C_PostalCode"; Label = "Zip/Postal Code" }
                @{ Type = "Field"; Key = "C_CountryOrRegion"; Label = "Country/Region" }
            )
        },
        @{
            Title = "Organization"
            Description = "Optional organization information."
            Condition = { param($f) $f.ContactType -eq 0 }
            Items = @(
                @{ Type = "Field"; Key = "C_Title"; Label = "Title" }
                @{ Type = "Field"; Key = "C_Department"; Label = "Department" }
                @{ Type = "Field"; Key = "C_Company"; Label = "Company" }
                @{ Type = "Field"; Key = "C_Manager"; Label = "Manager" }
            )
        },
        @{
            Title = "Basics"
            Description = "Enter basic information for the new mail user."
            Condition = { param($f) $f.ContactType -eq 1 }
            Items = @(
                @{ Type = "Field"; Key = "U_FirstName"; Label = "First name" }
                @{ 
                    Type = "Field"; Key = "U_LastName"; Label = "Last name"
                    OnBlur = { param($f) if (-not $f.U_DisplayName -or $f.U_DisplayName.Trim() -eq "") { $f.U_DisplayName = ("$($f.U_FirstName) $($f.U_LastName)").Trim() } }
                }
                @{ Type = "Field"; Key = "U_Initials"; Label = "Initials" }
                @{ Type = "Field"; Key = "U_DisplayName"; Label = "Display name" }
                @{ Type = "Field"; Key = "U_ExternalEmailAddress"; Label = "External email address" }
                @{ Type = "Field"; Key = "U_Alias"; Label = "Alias" }
                @{ Type = "Field"; Key = "U_UserId"; Label = "User Id" }
                @{ Type = "OptionGroup"; Key = "U_DomainIndex"; Label = "Domain"; Options = $domainOptions; Default = 0 }
                @{ Type = "Password"; Key = "U_Password"; Label = "Password" }
                @{ Type = "Password"; Key = "U_ConfirmPassword"; Label = "Confirm password" }
            )
        },
        @{
            Title = "Review"
            Description = "Review the contact settings before creation."
            IsReview = $true
            Items = @()
        }
    )
    
    $result = Show-WizardDialog "New Contact/User" $steps $Width $Height
    if ($result) {
        try {
            if ($result.ContactType -eq 0) {
                # New Mail Contact
                $cmdStr = "New-MailContact -Name '$($result.C_Alias)' -DisplayName '$($result.C_DisplayName)' -ExternalEmailAddress '$($result.C_ExternalEmailAddress)' -Alias '$($result.C_Alias)'"
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                
                if (Get-Command New-MailContact -ErrorAction SilentlyContinue) {
                    $params = @{
                        Name = $result.C_Alias
                        DisplayName = $result.C_DisplayName
                        ExternalEmailAddress = $result.C_ExternalEmailAddress
                        Alias = $result.C_Alias
                    }
                    if ($result.C_FirstName) { $params.FirstName = $result.C_FirstName }
                    if ($result.C_LastName) { $params.LastName = $result.C_LastName }
                    if ($result.C_Initials) { $params.Initials = $result.C_Initials }
                    
                    New-MailContact @params -Confirm:$false
                    
                    # Set-Contact for optional fields
                    $setParams = @{}
                    if ($result.C_MobilePhone) { $setParams.MobilePhone = $result.C_MobilePhone }
                    if ($result.C_WorkPhone) { $setParams.Phone = $result.C_WorkPhone }
                    if ($result.C_Fax) { $setParams.Fax = $result.C_Fax }
                    if ($result.C_WebPage) { $setParams.WebPage = $result.C_WebPage }
                    if ($result.C_StreetAddress) { $setParams.StreetAddress = $result.C_StreetAddress }
                    if ($result.C_City) { $setParams.City = $result.C_City }
                    if ($result.C_StateOrProvince) { $setParams.StateOrProvince = $result.C_StateOrProvince }
                    if ($result.C_PostalCode) { $setParams.PostalCode = $result.C_PostalCode }
                    if ($result.C_CountryOrRegion) { $setParams.CountryOrRegion = $result.C_CountryOrRegion }
                    if ($result.C_Title) { $setParams.Title = $result.C_Title }
                    if ($result.C_Department) { $setParams.Department = $result.C_Department }
                    if ($result.C_Company) { $setParams.Company = $result.C_Company }
                    if ($result.C_Manager) { $setParams.Manager = $result.C_Manager }
                    
                    if ($setParams.Count -gt 0) {
                        $setCmd = "Set-Contact -Identity '$($result.C_Alias)'"
                        foreach ($k in $setParams.Keys) { $setCmd += " -$k '$($setParams[$k])'" }
                        $global:powershellLogs.Add("Executing: $setCmd") | Out-Null
                        Set-Contact -Identity $result.C_Alias @setParams -Confirm:$false
                    }
                    
                    $global:powershellLogs.Add("Success: Mail Contact '$($result.C_DisplayName)' created successfully.") | Out-Null
                    $script:contactList = $null
                } else {
                    $global:powershellLogs.Add("Success: Mail Contact '$($result.C_DisplayName)' created successfully. (Simulation)") | Out-Null
                    $script:contactList = $null
                }
            } else {
                # New Mail User
                $upn = "$($result.U_UserId)@$($domainOptions[$result.U_DomainIndex])"
                $cmdStr = "New-MailUser -UserPrincipalName '$upn' -Name '$($result.U_Alias)' -DisplayName '$($result.U_DisplayName)' -ExternalEmailAddress '$($result.U_ExternalEmailAddress)' -Alias '$($result.U_Alias)'"
                $global:powershellLogs.Add("Executing: $cmdStr") | Out-Null
                
                if ($result.U_Password -ne $result.U_ConfirmPassword) {
                    $global:powershellLogs.Add("Error: Passwords do not match.") | Out-Null
                } else {
                    if (Get-Command New-MailUser -ErrorAction SilentlyContinue) {
                        $secStr = ConvertTo-SecureString $result.U_Password -AsPlainText -Force
                        $params = @{
                            UserPrincipalName = $upn
                            Name = $result.U_Alias
                            DisplayName = $result.U_DisplayName
                            ExternalEmailAddress = $result.U_ExternalEmailAddress
                            Alias = $result.U_Alias
                            Password = $secStr
                        }
                        if ($result.U_FirstName) { $params.FirstName = $result.U_FirstName }
                        if ($result.U_LastName) { $params.LastName = $result.U_LastName }
                        if ($result.U_Initials) { $params.Initials = $result.U_Initials }
                        
                        New-MailUser @params -Confirm:$false
                        $global:powershellLogs.Add("Success: Mail User '$($result.U_DisplayName)' created successfully.") | Out-Null
                        $script:contactList = $null
                    } else {
                        $global:powershellLogs.Add("Success: Mail User '$($result.U_DisplayName)' created successfully. (Simulation)") | Out-Null
                        $script:contactList = $null
                    }
                }
            }
        } catch {
            $global:powershellLogs.Add("Error: $_") | Out-Null
        }
        
        $okItems = [System.Collections.ArrayList]::new()
        $okItems.Add("OK") | Out-Null
        Show-ListSelectionDialog "Contact creation processed." "Notice" $okItems 0 $Width $Height | Out-Null
    }
    
    $script:redrawAll = $true
}
