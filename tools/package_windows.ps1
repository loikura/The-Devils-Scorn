param(
    [Parameter(Mandatory)][string]$GodotExe,
    [string]$OutputZip,
    [string]$OutputFolder
)
$ErrorActionPreference = 'Stop'
$engine = (Resolve-Path -LiteralPath $GodotExe).Path
if ([IO.Path]::GetFileName($engine) -match '_console\.exe$') {
    throw 'Pass the full Godot Windows editor executable, not its console wrapper.'
}
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
if (-not $OutputZip -and -not $OutputFolder) { throw 'Pass -OutputZip or -OutputFolder.' }
if ($OutputZip) {
    $target = [IO.Path]::GetFullPath($OutputZip)
    if (Test-Path -LiteralPath $target) { throw "Output already exists: $target" }
}
if ($OutputFolder) {
    $temporary = [IO.Path]::GetFullPath($OutputFolder)
    if (Test-Path -LiteralPath $temporary) { throw "Output already exists: $temporary" }
} else {
    $temporary = Join-Path ([IO.Path]::GetTempPath()) ('scorn-build-' + [Guid]::NewGuid().ToString('N'))
}
$stage = (New-Item -ItemType Directory -Path $temporary).FullName
try {
    $argsForGodot = @('--headless', '--path', ('"' + $project + '"'), '--script', 'res://tools/pack_playtest.gd', '--', ('"' + $stage + '"'))
    $job = Start-Process -FilePath $engine -ArgumentList $argsForGodot -WindowStyle Hidden -PassThru -Wait
    if ($job.ExitCode -ne 0 -or !(Test-Path -LiteralPath (Join-Path $stage 'Story.pck'))) { throw 'Godot pack failed.' }
    Copy-Item -LiteralPath $engine -Destination (Join-Path $stage 'Story.exe')
    # This APPDATA override is local to the launched process. The portable build
    # must live in a user-writable directory for saves, preferences and shader cache.
    $launcher = @"
@echo off
setlocal
set "APPDATA=%~dp0Profile"
if not exist "%APPDATA%" mkdir "%APPDATA%"
if not exist "%APPDATA%" exit /b 1
start "" "%~dp0Story.exe" --main-pack "%~dp0Story.pck"
"@
    $launcher = $launcher.Replace("`r`n","`n").Replace("`n","`r`n")
    [IO.File]::WriteAllText((Join-Path $stage 'Play.cmd'), ($launcher + "`r`n"), [Text.Encoding]::ASCII)
    # Escape non-ASCII in this script so it can also be built by Windows PowerShell 5.1.
    $reviewName = (-join [char[]](0x573A,0x666F,0x9A8C,0x6536)) + '.cmd'
    $review = $launcher.Replace('%~dp0Profile','%~dp0ReviewProfile') + " -- --review`r`n"
    [IO.File]::WriteAllText((Join-Path $stage $reviewName), $review, [Text.Encoding]::ASCII)
    Copy-Item -LiteralPath (Join-Path $project 'VESPER.md') -Destination (Join-Path $stage 'Readme.md')
    foreach ($seed in @(4064,4065,4066)) {
        $seedLauncher = $launcher + " -- --journey-seed=$seed`r`n"
        [IO.File]::WriteAllText((Join-Path $stage "Play-$seed.cmd"), $seedLauncher, [Text.Encoding]::ASCII)
    }
    if ($OutputFolder) { Get-Item -LiteralPath $stage }
    if ($OutputZip) {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipFile]::CreateFromDirectory($stage, $target, [IO.Compression.CompressionLevel]::Optimal, $false)
        Get-Item -LiteralPath $target
    }
} finally {
    if (-not $OutputFolder) {
    # Only remove the files created above, and only from our fresh temporary directory.
    foreach ($name in @('Story.exe','Story.pck','Godot-Licenses.txt','Play.cmd','Play-4064.cmd','Play-4065.cmd','Play-4066.cmd','Readme.md',$reviewName)) {
        $path = Join-Path $stage $name
        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path }
    }
    if ((Test-Path -LiteralPath $stage) -and !(Get-ChildItem -Force -LiteralPath $stage)) { Remove-Item -LiteralPath $stage }
    }
}
