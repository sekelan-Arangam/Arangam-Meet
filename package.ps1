# Packages the entire Arangam project into arangam.zip on Windows PowerShell.
param(
    [string]$OutZip = (Join-Path $PSScriptRoot "arangam.zip")
)

$ErrorActionPreference = "Stop"
$ProjectRoot = $PSScriptRoot
$TempStage = Join-Path ([System.IO.Path]::GetTempPath()) ("arangam_stage_" + [guid]::NewGuid().ToString("N"))
$StageTarget = Join-Path $TempStage "arangam"

New-Item -ItemType Directory -Path $StageTarget -Force | Out-Null

# Copy project excluding build outputs, node_modules, secrets, and existing zip
$ExcludeDirs = @("node_modules", "build", ".dart_tool", ".git")
$ExcludeFiles = @(".env", "arangam.zip", ".DS_Store")

Get-ChildItem -Path $ProjectRoot -Recurse -Force | ForEach-Object {
    $rel = $_.FullName.Substring($ProjectRoot.Length).TrimStart('\', '/')
    $parts = $rel -split '[\\/]'
    if (($parts | Where-Object { $ExcludeDirs -contains $_ }).Count -gt 0) { return }
    if (-not $_.PSIsContainer -and ($ExcludeFiles -contains $_.Name)) { return }

    $dest = Join-Path $StageTarget $rel
    if ($_.PSIsContainer) {
        New-Item -ItemType Directory -Path $dest -Force | Out-Null
    } else {
        $destDir = Split-Path $dest -Parent
        if (-not (Test-Path $destDir)) { New-Item -ItemType Directory -Path $destDir -Force | Out-Null }
        Copy-Item -Path $_.FullName -Destination $dest -Force
    }
}

if (Test-Path $OutZip) { Remove-Item $OutZip -Force }
Compress-Archive -Path $StageTarget -DestinationPath $OutZip -CompressionLevel Optimal
Remove-Item -Path $TempStage -Recurse -Force

Write-Host "Packaged Arangam into: $OutZip"
