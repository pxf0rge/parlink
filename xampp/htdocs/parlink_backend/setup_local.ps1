# Parlink backend — local XAMPP setup
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Xampp = "c:\Parlink\xampp"

Write-Host "=== Parlink local setup ===" -ForegroundColor Cyan

if (-not (Test-Path "$Xampp\mysql\bin\mysqld.exe")) {
    throw "XAMPP not found at $Xampp"
}

if (-not (Get-Process mysqld -ErrorAction SilentlyContinue)) {
    Write-Host "Starting MySQL..."
    Start-Process "$Xampp\mysql\bin\mysqld.exe" -ArgumentList "--defaults-file=$Xampp\mysql\bin\my.ini","--standalone" -WindowStyle Hidden
    Start-Sleep -Seconds 4
}

if (-not (Get-Process httpd -ErrorAction SilentlyContinue)) {
    Write-Host "Starting Apache..."
    Start-Process "$Xampp\apache\bin\httpd.exe" -WindowStyle Hidden
    Start-Sleep -Seconds 2
}

Write-Host "Installing database schema..."
& "$Xampp\mysql\bin\mysql.exe" -u root --default-character-set=utf8mb4 -e "SOURCE c:/Parlink/xampp/htdocs/parlink_backend/database/schema.sql"
& "$Xampp\mysql\bin\mysql.exe" -u root --default-character-set=utf8mb4 -e "SOURCE c:/Parlink/xampp/htdocs/parlink_backend/database/home_schema.sql"
& "$Xampp\mysql\bin\mysql.exe" -u root --default-character-set=utf8mb4 -e "SOURCE c:/Parlink/xampp/htdocs/parlink_backend/database/laws_schema.sql"
& "$Xampp\mysql\bin\mysql.exe" -u root --default-character-set=utf8mb4 parlink -e "ALTER TABLE users ADD COLUMN avatar_url VARCHAR(500) NULL; ALTER TABLE users ADD COLUMN gender ENUM('male','female','other') NULL; ALTER TABLE users ADD COLUMN birth_date DATE NULL; ALTER TABLE users ADD COLUMN bio VARCHAR(500) NULL;" 2>$null

Write-Host "Testing API..."
$health = curl.exe -sL http://127.0.0.1/parlink_backend/api/health
Write-Host $health

$body = '{"phoneNumber":"09121234567","purpose":"login"}'
$otp = curl.exe -s -X POST http://127.0.0.1/parlink_backend/api/auth/otp/send -H "Content-Type: application/json" -d $body
Write-Host $otp

Write-Host ""
Write-Host "Done. API base URL:" -ForegroundColor Green
Write-Host "  http://127.0.0.1/parlink_backend"
Write-Host "  Android emulator: http://10.0.2.2/parlink_backend"
