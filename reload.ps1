Write-Host "Reloading..." -ForegroundColor Green

Write-Output "n`ny`ny`ny" | powershell -File .\cleanup.ps1
powershell -File .\setup.ps1

Write-Host "Reload complete"