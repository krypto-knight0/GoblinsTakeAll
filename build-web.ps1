param(
    [string]$Godot = 'godot',
    [string]$OutputRoot = (Split-Path -Parent $PSScriptRoot)
)
$ErrorActionPreference = 'Stop'
$web = Join-Path $OutputRoot 'web'
New-Item -ItemType Directory -Force -Path $web | Out-Null
$html = Join-Path (Resolve-Path -LiteralPath $web).Path 'index.html'
& $Godot --headless --path $PSScriptRoot --import
if ($LASTEXITCODE) { throw "Project import failed with exit $LASTEXITCODE" }
& $Godot --headless --path $PSScriptRoot --export-release Web $html
if ($LASTEXITCODE) { throw "Web export failed with exit $LASTEXITCODE" }
$archive = Join-Path $OutputRoot 'Goblins-Take-All-web.zip'
$notices = Join-Path $web 'THIRD_PARTY.md'
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'THIRD_PARTY.md') -Destination $notices -Force
Compress-Archive -Path (Join-Path $web 'index.*'), $notices -DestinationPath $archive -Force
Write-Output "Exported $html and $archive"
