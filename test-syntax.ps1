$errors = $null
$null = [System.Management.Automation.PSParser]::Tokenize([IO.File]::ReadAllText("C:\Projects\psgallery-tui\EventViewerTUI.ps1"), [ref]$errors)
if ($errors.Count -eq 0) {
    Write-Host "No errors in EventViewerTUI.ps1"
} else {
    foreach ($e in $errors) {
        Write-Host "TUI Line $($e.Token.StartLine): $($e.Message)"
    }
}

$errors2 = $null
$null = [System.Management.Automation.PSParser]::Tokenize([IO.File]::ReadAllText("C:\Projects\psgallery-tui\EventViewer.ps1"), [ref]$errors2)
if ($errors2.Count -eq 0) {
    Write-Host "No errors in EventViewer.ps1"
} else {
    foreach ($e in $errors2) {
        Write-Host "Base Line $($e.Token.StartLine): $($e.Message)"
    }
}
