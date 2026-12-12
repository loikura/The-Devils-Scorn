param(
    [Parameter(Mandatory)][string]$GodotExe,
    [Parameter(Mandatory)][string]$OutputZip
)
$ErrorActionPreference = 'Stop'
$engine = (Resolve-Path -LiteralPath $GodotExe).Path
if ([IO.Path]::GetFileName($engine) -match '_console\.exe$') {
    throw 'Pass the full Godot Windows editor executable, not its console wrapper.'
}
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$target = [IO.Path]::GetFullPath($OutputZip)
if (Test-Path -LiteralPath $target) { throw "Output already exists: $target" }
$temporary = Join-Path ([IO.Path]::GetTempPath()) ('scorn-build-' + [Guid]::NewGuid().ToString('N'))
$stage = (New-Item -ItemType Directory -Path $temporary).FullName
try {
    $argsForGodot = @('--headless', '--path', ('"' + $project + '"'), '--script', 'res://tools/pack_playtest.gd', '--', ('"' + $stage + '"'))
    $job = Start-Process -FilePath $engine -ArgumentList $argsForGodot -WindowStyle Hidden -PassThru -Wait
    if ($job.ExitCode -ne 0 -or !(Test-Path -LiteralPath (Join-Path $stage 'Story.pck'))) { throw 'Godot pack failed.' }
    Copy-Item -LiteralPath $engine -Destination (Join-Path $stage 'Story.exe')
    $launcher = "@echo off`r`nstart `"`" `"%~dp0Story.exe`" --main-pack `"%~dp0Story.pck`"`r`n"
    [IO.File]::WriteAllText((Join-Path $stage 'Play.cmd'), $launcher, [Text.Encoding]::ASCII)
    $seedLauncher = $launcher.Replace('Story.pck"', 'Story.pck" -- --journey-seed=4064')
    [IO.File]::WriteAllText((Join-Path $stage 'Play-4064.cmd'), $seedLauncher, [Text.Encoding]::ASCII)
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::CreateFromDirectory($stage, $target, [IO.Compression.CompressionLevel]::Optimal, $false)
    Get-Item -LiteralPath $target
} finally {
    # Only remove the files created above, and only from our fresh temporary directory.
    foreach ($name in @('Story.exe','Story.pck','Godot-Licenses.txt','Play.cmd','Play-4064.cmd')) {
        $path = Join-Path $stage $name
        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path }
    }
    if ((Test-Path -LiteralPath $stage) -and !(Get-ChildItem -Force -LiteralPath $stage)) { Remove-Item -LiteralPath $stage }
}
