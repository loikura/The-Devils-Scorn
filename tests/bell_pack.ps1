param(
    [Parameter(Mandatory)][string]$Package,
    [Parameter(Mandatory)][string]$TestFolder
)
$ErrorActionPreference = 'Stop'
$stage = (Resolve-Path -LiteralPath $Package).Path
if (Test-Path -LiteralPath $TestFolder) { throw 'Choose an unused test folder.' }
$scratch = (New-Item -ItemType Directory -Path $TestFolder).FullName
$probe = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot 'bell_pack.gd')).Path
$oldRoaming = $env:APPDATA
$oldLocal = $env:LOCALAPPDATA
$cases = @(
    @{ Name=((-join [char[]](39318,39046,28436,27494))+'.cmd'); Profile='RehearsalProfile'; Mode='rehearsal'; Args=@('--','--rehearse') },
    @{ Name=((-join [char[]](22675,22253,35797,29609))+'.cmd'); Profile='VigilProfile'; Mode='grave'; Args=@('--','--grave') },
    @{ Name=((-join [char[]](20813,25112,24033,28216))+'.cmd'); Profile='SurveyProfile'; Mode='survey'; Args=@('--','--survey') },
    @{ Name='Play.cmd'; Profile='Profile'; Mode='menu'; Args=@() },
    @{ Name=((-join [char[]](20808,29609,31532,22235,22768))+'.cmd'); Profile='KnockProfile'; Mode='knock'; Args=@('--','--knock') },
    @{ Name=((-join [char[]](0x573A,0x666F,0x9A8C,0x6536))+'.cmd'); Profile='ReviewProfile'; Mode='review'; Args=@('--','--review') }
)
try {
    foreach ($case in $cases) {
        $body = Get-Content -LiteralPath (Join-Path $stage $case.Name)
        $launch = ('start "" "%~dp0Story.exe" --main-pack "%~dp0Story.pck" '+($case.Args -join ' ')).Trim()
        if ($body[-1] -cne $launch -or $body -cnotcontains ('set "APPDATA=%~dp0'+$case.Profile+'"')) {
            throw "Launcher has unexpected arguments or profile: $($case.Name)"
        }
        $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $scratch $case.Profile)).FullName
        $env:LOCALAPPDATA = $env:APPDATA
        foreach ($kind in @('startup','probe')) {
            $log = Join-Path $scratch ($case.Mode+'-'+$kind+'.log')
            $argsList = @('--headless','--main-pack','Story.pck','--log-file',('"'+$log+'"'))
            if ($kind -eq 'probe') { $argsList += @('--quit-after','150','--script',('"'+$probe+'"')) }
            else { $argsList += @('--quit-after','15') }
            $argsList += $case.Args
            $job = Start-Process -FilePath (Join-Path $stage 'Story.exe') -ArgumentList $argsList -WorkingDirectory $stage -WindowStyle Hidden -PassThru -Wait
            $lines = Get-Content -LiteralPath $log
            $errors = $lines | Where-Object { $_ -match 'ERROR:|SCRIPT ERROR|were leaked' -and $_ -notmatch 'Failed to read the root certificate store' }
            if ($job.ExitCode -ne 0 -or $errors) { throw "PCK $kind failed, inspect $log $errors" }
            if ($kind -eq 'probe') {
                $proof = $lines | Where-Object { $_ -match ('^PCK '+$case.Mode+' / [1-9][0-9]* checks / 0 failures / ') }
                if (!$proof) { throw "Missing assertion output in $log" }
                Write-Output $proof
            }
        }
    }
} finally {
    $env:APPDATA = $oldRoaming
    $env:LOCALAPPDATA = $oldLocal
}
