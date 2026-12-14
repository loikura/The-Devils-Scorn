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
$readme = Join-Path $project 'VESPER.md'
$notes = @(((-join [char[]](20687,32032,31456,33410))+'.md'),((-join [char[]](24033,28216,39564,25910))+'.md'))
if (!(Test-Path -LiteralPath $readme -PathType Leaf)) { throw 'Missing VESPER.md.' }
# Keep this script ASCII so that both Windows PowerShell 5.1 and PowerShell 7
# can produce these Unicode filenames. The launcher bodies only need ASCII.
$reviewName = (-join [char[]](0x573A,0x666F,0x9A8C,0x6536)) + '.cmd'
$knockName = (-join [char[]](20808,29609,31532,22235,22768)) + '.cmd'
$launchers = @(
    @{ Name=((-join [char[]](39318,39046,28436,27494))+'.cmd'); Profile='RehearsalProfile'; Suffix=' -- --rehearse' },
    @{ Name=((-join [char[]](22675,22253,35797,29609))+'.cmd'); Profile='VigilProfile'; Suffix=' -- --grave' },
    @{ Name=((-join [char[]](20813,25112,24033,28216))+'.cmd'); Profile='SurveyProfile'; Suffix=' -- --survey' },
    @{ Name='Play.cmd'; Profile='Profile'; Suffix='' },
    @{ Name=$knockName; Profile='KnockProfile'; Suffix=' -- --knock' },
    @{ Name=$reviewName; Profile='ReviewProfile'; Suffix=' -- --review' }
)
foreach ($seed in @(4064,4065,4066)) {
    $launchers += @{ Name="Play-$seed.cmd"; Profile="SeedProfile-$seed"; Suffix=" -- --journey-seed=$seed" }
}
if ($OutputZip) {
    $target = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputZip)
    if (Test-Path -LiteralPath $target) { throw "Output already exists: $target" }
}
if ($OutputFolder) {
    $temporary = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputFolder)
    if (Test-Path -LiteralPath $temporary) { throw "Output already exists: $temporary" }
    if ($OutputZip -and $target.StartsWith($temporary.TrimEnd('\')+'\',[StringComparison]::OrdinalIgnoreCase)) {
        throw 'Choose a ZIP outside the output folder.'
    }
} else {
    $temporary = Join-Path ([IO.Path]::GetTempPath()) ('scorn-build-' + [Guid]::NewGuid().ToString('N'))
}
$stage = (New-Item -ItemType Directory -Path $temporary).FullName
try {
    $argsForGodot = @('--headless', '--disable-crash-handler', '--path', ('"' + $project + '"'), '--script', 'res://tools/pack_playtest.gd', '--', ('"' + $stage + '"'))
    $job = Start-Process -FilePath $engine -ArgumentList $argsForGodot -WindowStyle Hidden -PassThru -Wait
    if ($job.ExitCode -ne 0 -or !(Test-Path -LiteralPath (Join-Path $stage 'Story.pck')) -or !(Test-Path -LiteralPath (Join-Path $stage 'Godot-Licenses.txt'))) { throw 'Godot pack failed.' }
    Copy-Item -LiteralPath $engine -Destination (Join-Path $stage 'Story.exe')
    # This APPDATA override is local to the launched process. The portable build
    # must live in a user-writable directory for saves, preferences and shader cache.
    $launcher = @"
@echo off
setlocal DisableDelayedExpansion
set "APPDATA=%~dp0__PROFILE__"
set "LOCALAPPDATA=%APPDATA%"
if not exist "%APPDATA%\" mkdir "%APPDATA%"
if not exist "%APPDATA%\" exit /b 1
start "" "%~dp0Story.exe" --main-pack "%~dp0Story.pck"
"@
    $launcher = $launcher.Replace("`r`n","`n").Replace("`n","`r`n")
    foreach ($entry in $launchers) {
        $body = $launcher.Replace('__PROFILE__',$entry.Profile) + $entry.Suffix + "`r`n"
        [IO.File]::WriteAllText((Join-Path $stage $entry.Name), $body, [Text.Encoding]::ASCII)
    }
    Copy-Item -LiteralPath $readme -Destination (Join-Path $stage 'Readme.md')
    foreach ($note in $notes) {
        Copy-Item -LiteralPath (Join-Path $project $note) -Destination (Join-Path $stage $note)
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
    foreach ($name in (@('Story.exe','Story.pck','Godot-Licenses.txt','Readme.md') + $launchers.Name + $notes)) {
        $path = Join-Path $stage $name
        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path }
    }
    if ((Test-Path -LiteralPath $stage) -and !(Get-ChildItem -Force -LiteralPath $stage)) { Remove-Item -LiteralPath $stage }
    }
}
