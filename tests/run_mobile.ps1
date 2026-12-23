param([switch]$Rendered, [switch]$Intro)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$engine = Join-Path (Split-Path -Parent $project) 'Godot_v4.7.2-stable_win64_console.exe'
$output = Join-Path $project 'test-results\mobile'
$roaming = $env:APPDATA
$local = $env:LOCALAPPDATA
try {
    $env:APPDATA = Join-Path $project '.test_profile\PhoneTests\Roaming'
    $env:LOCALAPPDATA = Join-Path $project '.test_profile\PhoneTests\Local'
    New-Item -ItemType Directory -Force -Path $output,$env:APPDATA,$env:LOCALAPPDATA | Out-Null
    $cases = @('test_mobile')
    if ($Intro) { $cases += @('test_intro_skip','test_startup_intro') }
    foreach ($case in $cases) {
        $log = Join-Path $output "$case.log"
        $options = @('--path',$project,'--script',"res://tests/$case.gd",'--audio-driver','Dummy','--log-file',$log)
        if ($Rendered -or $case -ne 'test_mobile') { $options += @('--windowed','--max-fps','60') }
        else { $options += '--headless' }
        $options += @('--','--phone-preview')
        & $engine @options
        if ($LASTEXITCODE -ne 0) { throw "$case failed" }
        if (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|FAIL:|^ERROR:(?! Failed to read the root certificate store)') { throw "See $log" }
    }
} finally {
    $env:APPDATA = $roaming
    $env:LOCALAPPDATA = $local
}
