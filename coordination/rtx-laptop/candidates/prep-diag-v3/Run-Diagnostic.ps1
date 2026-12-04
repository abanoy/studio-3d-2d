param([Parameter(Mandatory=$true)][string]$PythonExe,[Parameter(Mandatory=$true)][string]$RuntimeRoot,[switch]$Run)
$ErrorActionPreference='Stop'
if(-not (Test-Path -LiteralPath $PythonExe -PathType Leaf)){throw 'Supply the actual previously verified compatible x64 Python executable path.'}
$portable=Join-Path $PSScriptRoot 'RTX Lighting'
$arguments=@((Join-Path $portable 'launch.py'),'--runtime-root',[IO.Path]::GetFullPath($RuntimeRoot),'--helper',(Join-Path $portable 'has-openremix.exe'),'--manifest',(Join-Path $portable 'runtime-pin.json'),'--scene',(Join-Path $portable 'fixtures/neutral-room.hasrtx'),'--output-root',(Join-Path $PSScriptRoot 'results'),'--frames','64','--timeout','600')
if($Run){$arguments+='--run'}
& $PythonExe @arguments
exit $LASTEXITCODE
