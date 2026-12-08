$ErrorActionPreference = "Stop"
$Php = "c:\Parlink\xampp\php\php.exe"
$Script = "c:\Parlink\xampp\htdocs\parlink_backend\tools\sync_laws.php"
$TaskName = "ParlinkLawsDailySync"

if (-not (Test-Path $Php)) {
    throw "PHP not found at $Php"
}

$action = "`"$Php`" `"$Script`""
schtasks /Create /TN $TaskName /SC DAILY /ST 00:00 /F /TR $action | Out-Null
Write-Host "Scheduled daily laws sync at 00:00: $TaskName"
Write-Host "Run now with:"
Write-Host "  $Php $Script"
