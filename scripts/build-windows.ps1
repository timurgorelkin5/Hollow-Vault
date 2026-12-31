param(
  [Parameter(Mandatory=$true)][string]$GodotExe,
  [switch]$ImportOnly
)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$godot=(Resolve-Path -LiteralPath $GodotExe).Path
Set-Location -LiteralPath $root
$oldTarget=$env:CARGO_TARGET_DIR
try {
  $env:CARGO_TARGET_DIR=Join-Path $root 'rust\target'
  & cargo +stable-x86_64-pc-windows-gnu build --locked --release --manifest-path (Join-Path $root 'rust\Cargo.toml')
  if($LASTEXITCODE -ne 0){throw "Native Rust build failed: $LASTEXITCODE"}
  $dll=Join-Path $env:CARGO_TARGET_DIR 'release\vault_core.dll'
  if(!(Test-Path -LiteralPath $dll -PathType Leaf)){throw 'Missing native extension output'}
  New-Item -ItemType Directory -Force -Path (Join-Path $root 'bin'),(Join-Path $root 'build')|Out-Null
  Copy-Item -LiteralPath $dll -Destination (Join-Path $root 'bin\vault_core.dll') -Force
  & $godot --headless --path $root --editor --import
  if($LASTEXITCODE -ne 0){throw "Godot import failed: $LASTEXITCODE"}
  if(!$ImportOnly){
    $exe=Join-Path $root 'build\HollowVault.exe'
    & $godot --headless --path $root --export-release 'Windows Desktop' $exe
    if($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $exe -PathType Leaf)){throw "Godot export failed: $LASTEXITCODE"}
    Copy-Item -LiteralPath $dll -Destination (Join-Path $root 'build\vault_core.dll') -Force
    Copy-Item -LiteralPath (Join-Path $root 'VOICE_CREDITS.txt'),(Join-Path $root 'docs\Engine-Notices.txt') -Destination (Join-Path $root 'build') -Force
    Get-FileHash -LiteralPath $exe,(Join-Path $root 'build\vault_core.dll')
  }
}finally{
  $env:CARGO_TARGET_DIR=$oldTarget
}
