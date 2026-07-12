$errors = $null
$null = [System.Management.Automation.PSParser]::Tokenize(
    [IO.File]::ReadAllText("$PSScriptRoot\ExchangeMgmt.ps1"), 
    [ref]$errors
)
if ($errors.Count -eq 0) {
    Write-Host "Syntax OK - no parse errors"
} else {
    Write-Host "Found $($errors.Count) parse errors:"
    foreach ($e in $errors) {
        Write-Host "  Line $($e.Token.StartLine): $($e.Message)"
    }
}
