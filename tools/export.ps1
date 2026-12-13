param(
    [ValidateSet('Windows','Linux','macOS','Android','iOS')][string[]]$Target = @('Windows','Linux','macOS','Android','iOS'),
    [string]$Godot = ".\.tools\godot\Godot_v4.8-stable_win64_console.exe"
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$binary = (Get-Command $Godot).Source
$paths = @{ Windows='windows/BoatWave.exe'; Linux='linux/BoatWave.x86_64'; macOS='macos/BoatWave.zip'; Android='android/BoatWave.apk'; iOS='ios/BoatWave.zip' }
$issues = @()
foreach ($name in $Target) {
    $out = Join-Path $root ("builds/" + $paths[$name])
    New-Item -ItemType Directory -Force -Path (Split-Path $out) | Out-Null
    $log = Join-Path $root ("builds/" + $name + ".log")
    $mode = if($name -eq "Android") { "--export-debug" } else { "--export-release" }
    $started = (Get-Date).ToUniversalTime().AddSeconds(-1)
    $ErrorActionPreference = 'Continue'
    & $binary --headless --path (Join-Path $root 'game') $mode $name $out *> $log
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    # iOS exports source and frameworks on Windows. Signing belongs to Xcode.
    if($name -eq 'iOS') {
        $out = Join-Path $root 'builds/ios/BoatWave.xcodeproj/project.pbxproj'
        if(Test-Path -LiteralPath $out) {
            $project = [System.IO.File]::ReadAllText($out)
            $quoted = $project.Replace(' = $(BOAT_WAVE_TEAM_ID);',' = "$(BOAT_WAVE_TEAM_ID)";')
            if($quoted -ne $project){ [System.IO.File]::WriteAllText($out, $quoted, [System.Text.UTF8Encoding]::new($false)) }
        }
    }
    if($code -ne 0 -or !(Test-Path -LiteralPath $out) -or (Get-Item -LiteralPath $out).LastWriteTimeUtc -lt $started -or (Select-String -LiteralPath $log -Pattern '(SCRIPT ERROR|SHADER ERROR|ERROR):' -Quiet)) {
        $issues += $name
        Write-Output "Failed $name ($code)"
        Get-Content $log | Select-String 'ERROR:|WARNING:|[Ff]ailed' | Select-Object -First 8
    } else {
        Write-Output "OK $name $((Get-Item -LiteralPath $out).Length) bytes"
    }
}
if($issues.Count){throw "Review export logs for $($issues -join ', ')"}
