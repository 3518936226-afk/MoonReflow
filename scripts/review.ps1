# Keep SDK, caches and review reports inside this checkout.
[CmdletBinding()]
param(
    [switch]$Prepare,
    [switch]$Full,
    [switch]$Viewer,
    [switch]$WebKit,
    [switch]$MoonetUI,
    [switch]$Bench,
    [switch]$Typecheck,
    [switch]$Exact,
    [ValidateSet('auto','stock','skip','mingw')][string]$Native='auto'
)
$ErrorActionPreference='Stop'
$root=Split-Path -LiteralPath $PSScriptRoot
if($WebKit){$Viewer=$true}
$prior=@{}
foreach ($name in @('TEMP','TMP','TMPDIR','MOON_HOME','HOME','USERPROFILE','LOCALAPPDATA','APPDATA',
                    'XDG_CACHE_HOME','PYTHONDONTWRITEBYTECODE','PYTHONUTF8','PYTHONNOUSERSITE','PYTHONPATH',
                    'PIP_CACHE_DIR','NPM_CONFIG_CACHE','NPM_CONFIG_UPDATE_NOTIFIER','PLAYWRIGHT_BROWSERS_PATH',
                    'MOON_NO_TELEMETRY','Path')) {
    $prior[$name]=[Environment]::GetEnvironmentVariable($name,'Process')
}
Push-Location -LiteralPath $root
try {
    foreach($p in 'work/tmp','work/cache','work/home'){
        [void][IO.Directory]::CreateDirectory((Join-Path $root $p))
    }
    $env:TEMP=$env:TMP=$env:TMPDIR="$root\work\tmp"
    $env:MOON_HOME="$root\work\sdk"
    $env:HOME=$env:USERPROFILE="$root\work\home"
    $env:LOCALAPPDATA=$env:APPDATA=$env:XDG_CACHE_HOME="$root\work\cache"
    $env:PYTHONDONTWRITEBYTECODE='1'
    $env:PYTHONUTF8='1'
    $env:PYTHONNOUSERSITE='1'
    $env:PYTHONPATH="$root\work\py"
    $env:PIP_CACHE_DIR="$root\work\cache\pip"
    $env:NPM_CONFIG_CACHE="$root\work\cache\npm"
    $env:NPM_CONFIG_UPDATE_NOTIFIER='false'
    $env:PLAYWRIGHT_BROWSERS_PATH="$root\work\cache\browsers"
    $env:MOON_NO_TELEMETRY='1'
    $env:Path="$env:MOON_HOME\bin;$env:Path"
    function Invoke-ReviewStage {
        param([string]$Program,[string[]]$Arguments)
        & $Program @Arguments
        if ($LASTEXITCODE -ne 0) { throw "$Program failed with exit code $LASTEXITCODE" }
    }
    if ($Prepare) {
        if (-not (Test-Path -LiteralPath "$env:MOON_HOME\bin\moon.exe")) {
            Invoke-ReviewStage python @('-B','tools/bootstrap.py','--fetch')
        }
        if ($Full) {
            Invoke-ReviewStage python @('-B','-m','pip','install','--disable-pip-version-check','--target','work/py','-r','tools/requirements-oracle.txt')
        }
        if ($Viewer) {
            Invoke-ReviewStage python @('-B','-m','pip','install','--disable-pip-version-check','--target','work/py','playwright==1.66.0')
            Invoke-ReviewStage python @('-B','-m','playwright','install','chromium','--only-shell')
            if($WebKit){Invoke-ReviewStage python @('-B','-m','playwright','install','webkit')}
        }
        if ($MoonetUI) {
            Invoke-ReviewStage python @('-B','tools/moonetui.py','--fetch')
        }
        if ($Typecheck) {
            [void][IO.Directory]::CreateDirectory((Join-Path $root 'work/typetools'))
            Copy-Item -LiteralPath 'tools/typecheck/package.json','tools/typecheck/package-lock.json' -Destination 'work/typetools'
            Invoke-ReviewStage npm @('ci','--prefix','work/typetools','--ignore-scripts','--no-audit','--no-fund')
        }
    }
    $checks=@('-B','tools/verify.py','--native',$Native)
    if($Full){$checks+='--full'}
    if($Viewer){$checks+='--viewer'}
    if($WebKit){$checks+=@('--extra-browser','webkit')}
    if($MoonetUI){$checks+=@('--moonetui','work/moonetui-cache')}
    if($Typecheck){$checks+='--typecheck'}
    if($Bench){$checks+='--bench'}
    if($Exact){$checks+='--exact'}
    Invoke-ReviewStage python $checks
}
finally {
    Pop-Location
    foreach($key in $prior.Keys){ [Environment]::SetEnvironmentVariable($key,$prior[$key],'Process') }
}
