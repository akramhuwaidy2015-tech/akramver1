# scripts\migrations-guard.ps1
param(
  [string]$MigrationsRoot = ".\supabase\migrations",
  [string]$ReportDir      = ".\tools\migrations_patch_kit_v1\report"
)
 
Write-Host "▶ Running migrations scan..."
poetry run python tools\migrations_patch_kit_v1\scripts\scan_migrations.py --root $MigrationsRoot --out $ReportDir
 
$md = Join-Path $ReportDir "findings.md"
$json = Join-Path $ReportDir "findings.json"
 
if (Test-Path $json) {
  $content = Get-Content $json -Raw
  if ($content -match '"severity"\s*:\s*"DANGER"') {
    Write-Error "⛔ Found dangerous patterns in migrations. Check $md"
    exit 1
  }
}
 
if (Test-Path $md) {
  if (Select-String -Path $md -Pattern '\[DANGER\]' -Quiet) {
    Write-Error "⛔ Found dangerous patterns in migrations. Check $md"
    exit 1
  }
}
 
Write-Host "✅ Migrations are clean. No dangerous patterns found."
exit 0