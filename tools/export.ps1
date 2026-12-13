param(
    [ValidateSet('Windows','Linux','macOS','Android','iOS')][string[]]$Target = @('Windows','Linux','macOS','Android','iOS'),
    [string]$Godot = ".\.tools\godot\Godot_v4.8-stable_win64_console.exe",
    [string]$Root = ""
)
$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$rootPath = if ([string]::IsNullOrWhiteSpace($Root)) {
    $repoRoot
} else {
    (Resolve-Path -LiteralPath $Root).Path
}
$gameDir = Join-Path $rootPath 'game'
if (-not (Test-Path -LiteralPath (Join-Path $gameDir 'project.godot') -PathType Leaf)) {
    throw "Godot project not found under root: $rootPath"
}
$godotCandidate = if (-not $PSBoundParameters.ContainsKey('Godot') -or [string]::IsNullOrWhiteSpace($Godot)) {
    Join-Path $rootPath '.tools\godot\Godot_v4.8-stable_win64_console.exe'
} elseif ([System.IO.Path]::IsPathRooted($Godot)) {
    $Godot
} elseif (Test-Path -LiteralPath $Godot -PathType Leaf) {
    $Godot
} elseif (Test-Path -LiteralPath (Join-Path $rootPath $Godot) -PathType Leaf) {
    Join-Path $rootPath $Godot
} else {
    $Godot
}
$binary = if (Test-Path -LiteralPath $godotCandidate -PathType Leaf) {
    (Resolve-Path -LiteralPath $godotCandidate).Path
} else {
    (Get-Command $godotCandidate).Source
}
$paths = @{
    Windows = 'windows\BoatWave.exe'
    Linux   = 'linux\BoatWave.x86_64'
    macOS   = 'macos\BoatWave.zip'
    Android = 'android\BoatWave.apk'
    iOS     = 'ios\BoatWave.zip'
}
$expected = @{
    Windows = @('windows\BoatWave.exe', 'windows\BoatWave.pck')
    Linux   = @('linux\BoatWave.x86_64', 'linux\BoatWave.pck')
    macOS   = @('macos\BoatWave.zip')
    Android = @('android\BoatWave.apk')
    iOS     = @(
        'ios\BoatWave.xcodeproj\project.pbxproj',
        'ios\BoatWave.pck',
        'ios\BoatWave\BoatWave-Info.plist',
        'ios\PrivacyInfo.xcprivacy'
    )
}
$issues = @()
Push-Location -LiteralPath $rootPath
try {
    foreach ($name in $Target) {
        $out = Join-Path $rootPath ("builds\" + $paths[$name])
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $out) | Out-Null
        $log = Join-Path $rootPath ("builds\" + $name + ".log")
        $mode = if ($name -eq 'Android') { '--export-debug' } else { '--export-release' }
        $started = (Get-Date).ToUniversalTime().AddSeconds(-1)
        $global:LASTEXITCODE = 0
        $ErrorActionPreference = 'Continue'
        & $binary --headless --path $gameDir $mode $name $out *> $log
        $code = $global:LASTEXITCODE
        $ErrorActionPreference = 'Stop'

        $required = @($expected[$name] | ForEach-Object { Join-Path $rootPath ("builds\" + $_) })
        $missingOrStale = @()
        foreach ($file in $required) {
            if (-not (Test-Path -LiteralPath $file -PathType Leaf)) {
                $missingOrStale += "missing:$file"
                continue
            }
            $item = Get-Item -LiteralPath $file
            if ($item.Length -le 0) {
                $missingOrStale += "empty:$file"
            } elseif ($item.LastWriteTimeUtc -lt $started) {
                $missingOrStale += "stale:$file"
            }
        }

        $hasLogError = (Test-Path -LiteralPath $log -PathType Leaf) -and (Select-String -LiteralPath $log -Pattern '(SCRIPT ERROR|SHADER ERROR|ERROR):' -Quiet)
        # iOS exports source and frameworks on Windows. Signing belongs to Xcode.
        if ($name -eq 'iOS' -and $code -eq 0 -and $missingOrStale.Count -eq 0 -and -not $hasLogError) {
            $pbxproj = $required[0]
            $project = [System.IO.File]::ReadAllText($pbxproj)
            $quoted = $project.Replace(' = $(BOAT_WAVE_TEAM_ID);', ' = "$(BOAT_WAVE_TEAM_ID)";')
            if ($quoted -ne $project) {
                [System.IO.File]::WriteAllText($pbxproj, $quoted, [System.Text.UTF8Encoding]::new($false))
            }
        }

        if ($code -ne 0 -or $missingOrStale.Count -gt 0 -or $hasLogError) {
            $issues += $name
            Write-Output "Failed $name ($code)"
            foreach ($reason in $missingOrStale) {
                Write-Output "  $reason"
            }
            if (Test-Path -LiteralPath $log -PathType Leaf) {
                Get-Content -LiteralPath $log | Select-String 'ERROR:|WARNING:|[Ff]ailed' | Select-Object -First 8
            }
        } else {
            $summary = ($required | ForEach-Object { "$(Split-Path -Leaf $_)=$((Get-Item -LiteralPath $_).Length)B" }) -join ', '
            Write-Output "OK $name ($summary)"
        }
    }
} finally {
    Pop-Location
}
if ($issues.Count) { throw "Review export logs for $($issues -join ', ')" }
