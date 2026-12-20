# ============================================================
# Daily PostgreSQL Backup Script (Windows PowerShell)
# Requires pg_dump in PATH (PostgreSQL client tools).
# Usage:
#   $env:DATABASE_URL="postgresql://USER:PASS@localhost:5432/apotek_arrahmanfarma"
#   .\backend\scripts\backup-postgres.ps1
# ============================================================
param(
  [string]$BackupDir = "D:\Backups\Apotek",
  [int]$RetentionDays = 14
)

$ErrorActionPreference = "Stop"

if (-not $env:DATABASE_URL) {
  throw "Environment variable DATABASE_URL wajib diisi."
}

if (-not (Test-Path $BackupDir)) {
  New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
}

$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$targetFile = Join-Path $BackupDir "apotek_$timestamp.sql"

pg_dump --dbname="$env:DATABASE_URL" --file="$targetFile"
if ($LASTEXITCODE -ne 0) {
  throw "pg_dump gagal dengan exit code $LASTEXITCODE."
}

Write-Host "[$(Get-Date -Format s)] Backup berhasil: $targetFile"

$cutoff = (Get-Date).AddDays(-$RetentionDays)
Get-ChildItem -Path $BackupDir -Filter "apotek_*.sql" |
  Where-Object { $_.LastWriteTime -lt $cutoff } |
  Remove-Item -Force

Write-Host "[$(Get-Date -Format s)] Pembersihan backup lebih dari $RetentionDays hari selesai."
