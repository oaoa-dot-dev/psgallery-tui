# core/data_contacts.ps1
function Get-ContactList {
    if ($null -eq $global:powershellLogs) {
        $global:powershellLogs = [System.Collections.ArrayList]::new()
    }
    $global:powershellLogs.Add("Executing: Get-Recipient -ResultSize 1000 -Filter ...") | Out-Null
    try {
        if (Get-Command Get-Recipient -ErrorAction SilentlyContinue) {
            $recipients = Get-Recipient -ResultSize 1000 -Filter "RecipientType -eq 'MailContact' -or RecipientType -eq 'MailUser'" -ErrorAction Stop
            $list = [System.Collections.ArrayList]::new()
            if ($null -ne $recipients) {
                if ($recipients -is [System.Array]) {
                    $list.AddRange($recipients)
                } else {
                    $list.Add($recipients) | Out-Null
                }
            }
            # Assign friendly ContactType property
            foreach ($item in $list) {
                if ($null -eq $item.ContactType) {
                    $typeStr = "Mail Contact"
                    $rtd = if ($null -ne $item.RecipientTypeDetails) { $item.RecipientTypeDetails.ToString() } else { "" }
                    if ($rtd -match "MailUser") { $typeStr = "Mail User" }
                    $item | Add-Member -MemberType NoteProperty -Name "ContactType" -Value $typeStr -Force
                }
            }
            return $list
        } else {
            $global:powershellLogs.Add("Simulation Mode: Returned 4 dummy contacts.") | Out-Null
            $dummy = [System.Collections.ArrayList]::new()
            $dummy.Add([PSCustomObject]@{ DisplayName="Vendor Acme Corp"; PrimarySmtpAddress="acme@vendor.com"; ExternalEmailAddress="acme@vendor.com"; RecipientTypeDetails="MailContact"; ContactType="Mail Contact" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="Partner Global Support"; PrimarySmtpAddress="support@partner.org"; ExternalEmailAddress="support@partner.org"; RecipientTypeDetails="MailContact"; ContactType="Mail Contact" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="Contractor Jane Doe"; PrimarySmtpAddress="jdoe@rmcv.onmicrosoft.com"; ExternalEmailAddress="jane.doe@external.com"; RecipientTypeDetails="MailUser"; ContactType="Mail User" }) | Out-Null
            $dummy.Add([PSCustomObject]@{ DisplayName="Alumni John Smith"; PrimarySmtpAddress="jsmith@rmcv.onmicrosoft.com"; ExternalEmailAddress="john.smith@gmail.com"; RecipientTypeDetails="MailUser"; ContactType="Mail User" }) | Out-Null
            return $dummy
        }
    } catch {
        $global:powershellLogs.Add("Error querying contacts: $_") | Out-Null
        return [System.Collections.ArrayList]::new()
    }
}

$contactCols = @(
    @{ Label = "Contact Name"; Prop = "DisplayName"; Align = "Left"; Width = 30 }
    @{ Label = "Email Address"; Prop = "PrimarySmtpAddress"; Align = "Left"; Width = 60 }
    @{ Label = "Contact Type"; Prop = "ContactType"; Align = "Left"; Width = 15 }
)

function Initialize-ContactInfo {
    param(
        $contact,
        [bool]$ShowProgress = $false,
        [int]$Width = 80,
        [int]$Height = 25
    )
    if ($null -eq $contact) { return }
    
    $steps = [System.Collections.ArrayList]@(
        "Querying Contact properties..."
        "Loading detailed Contact information..."
    )
    
    $stepProgress = {
        param([int]$activeIdx)
        if ($ShowProgress) {
            for ($s = 0; $s -lt 3; $s++) {
                Show-ProgressBox "Loading Contact Data" $steps $activeIdx $Width $Height
                Start-Sleep -Milliseconds 40
            }
        }
    }
    
    $names = if ($contact.DisplayName) { $contact.DisplayName -split ' ' } else { @("External", "Contact") }
    $first = if ($names.Count -gt 0) { $names[0] } else { "" }
    $last = if ($names.Count -gt 1) { $names[1] } else { "" }
    
    $alias = if ($contact.Alias) { $contact.Alias } else { ($contact.PrimarySmtpAddress -split '@')[0] }
    $externalEmail = if ($contact.ExternalEmailAddress) { $contact.ExternalEmailAddress.ToString() } else { $contact.PrimarySmtpAddress }
    
    $phone = "+1 555-0909"
    $mobile = ""
    $street = "100 Partner Way"
    $city = "Seattle"
    $state = "WA"
    $zip = "98101"
    $country = "United States"
    
    $email = $contact.PrimarySmtpAddress
    
    &$stepProgress 0
    if (Get-Command Get-Contact -ErrorAction SilentlyContinue) {
        $global:powershellLogs.Add("Executing: Get-Contact -Identity '$email'") | Out-Null
        try {
            $c = Get-Contact -Identity $email -ErrorAction Stop
            if ($c) {
                if ($c.FirstName) { $first = $c.FirstName }
                if ($c.LastName) { $last = $c.LastName }
                if ($c.Phone) { $phone = $c.Phone }
                if ($c.MobilePhone) { $mobile = $c.MobilePhone }
                if ($c.StreetAddress) { $street = $c.StreetAddress }
                if ($c.City) { $city = $c.City }
                if ($c.StateOrProvince) { $state = $c.StateOrProvince }
                if ($c.PostalCode) { $zip = $c.PostalCode }
                if ($c.CountryOrRegion) { $country = $c.CountryOrRegion }
            }
        } catch {}
    }
    
    &$stepProgress 1
    if ($contact.ContactType -eq "Mail User" -and (Get-Command Get-MailUser -ErrorAction SilentlyContinue)) {
        try {
            $mu = Get-MailUser -Identity $email -ErrorAction SilentlyContinue
            if ($mu -and $mu.ExternalEmailAddress) {
                $externalEmail = $mu.ExternalEmailAddress.ToString()
            }
        } catch {}
    } elseif ($contact.ContactType -eq "Mail Contact" -and (Get-Command Get-MailContact -ErrorAction SilentlyContinue)) {
        try {
            $mc = Get-MailContact -Identity $email -ErrorAction SilentlyContinue
            if ($mc -and $mc.ExternalEmailAddress) {
                $externalEmail = $mc.ExternalEmailAddress.ToString()
            }
        } catch {}
    }
    
    # Expose fields
    $contact | Add-Member -MemberType NoteProperty -Name "FirstName" -Value $first -Force
    $contact | Add-Member -MemberType NoteProperty -Name "LastName" -Value $last -Force
    $contact | Add-Member -MemberType NoteProperty -Name "Alias" -Value $alias -Force
    $contact | Add-Member -MemberType NoteProperty -Name "ExternalEmailAddress" -Value $externalEmail -Force
    $contact | Add-Member -MemberType NoteProperty -Name "Phone" -Value $phone -Force
    $contact | Add-Member -MemberType NoteProperty -Name "MobilePhone" -Value $mobile -Force
    $contact | Add-Member -MemberType NoteProperty -Name "StreetAddress" -Value $street -Force
    $contact | Add-Member -MemberType NoteProperty -Name "City" -Value $city -Force
    $contact | Add-Member -MemberType NoteProperty -Name "StateOrProvince" -Value $state -Force
    $contact | Add-Member -MemberType NoteProperty -Name "PostalCode" -Value $zip -Force
    $contact | Add-Member -MemberType NoteProperty -Name "CountryOrRegion" -Value $country -Force
    
    if ($ShowProgress) {
        Show-ProgressBox "Loading Contact Data" $steps $steps.Count $Width $Height
        Start-Sleep -Milliseconds 150
    }
}
