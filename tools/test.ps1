param(
    [string]$Godot = ".\.tools\godot\Godot_v4.8-stable_win64_console.exe",
    [switch]$Graphics,
    [switch]$Long,
    [string]$Position = "2200,100"
)
# Run from the repository root. All test saves are isolated from user://.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$engine = (Get-Command $Godot).Source
$outDir = Join-Path $root ".tools/qa/run-$([DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss-fff'))"
New-Item -ItemType Directory -Path $outDir -Force | Out-Null

function Invoke-BoatCheck {
    param([string]$Name,[string[]]$Flags,[string]$Expect = "",[int]$ExitCode = 0)
    $log = Join-Path $outDir "$Name.log"
    $ErrorActionPreference = 'Continue'
    & $engine --path (Join-Path $root 'game') @Flags *> $log
    $actual = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    $content = Get-Content -LiteralPath $log -Raw
    if ($actual -ne $ExitCode -or $content -match '(?m)(SCRIPT ERROR:|SHADER ERROR:|ERROR:|WARNING:|^FAIL (?!negative control))' -or ($Expect -and $content -notmatch $Expect)) {
        Get-Content -LiteralPath $log | Select-Object -Last 25
        throw "Failed $Name ($actual). See $log"
    }
    $summary = ($content -split "`r?`n" | Where-Object { $_.Trim() } | Select-Object -Last 1)
    Write-Output "PASS $Name  $summary"
}

Push-Location $root
try {
    $env:PYTHONUTF8 = '1'
    Write-Output "Logs $outDir"
    python ./.agents/skills/game-docs/scripts/check_docs.py docs --strict
    if ($LASTEXITCODE -ne 0) { throw "Documentation failed" }
    python ./.agents/skills/godot-nodes-scenes/scripts/check_godot_project.py game --json > (Join-Path $outDir 'structure.json')
    if ($LASTEXITCODE -ne 0) { throw "Project check failed" }
    Invoke-BoatCheck 'import' @('--headless','--import')
    foreach ($path in @('godot-gdscript/assets/check_scripts_compile.gd','godot-3d-essentials/assets/check_3d_scene.gd','godot-audio/assets/check_audio_buses.gd')) {
        $script = (Resolve-Path "./.agents/skills/$path").Path
        Invoke-BoatCheck ([IO.Path]::GetFileNameWithoutExtension($path)) @('--headless','--script',$script)
    }
    $common = @('--headless','--fixed-fps','60','--quit-after','180000','--script')
    Invoke-BoatCheck 'shaders' ($common + 'res://tests/compile_shaders.gd') 'Shader check finished'
    $checks = [ordered]@{
        ocean='Max vertical error'; physics='Physics failures 0'; chart='digest:'; voyage='VOYAGE: .* 0 failures'
        services='Services sandbox: .* 0 failures'; ui_layout='button checks, 0 issues'
        pickup='(?m)^Pickup: [1-9]\d* checks, 0 failures\b'; hud='(?m)^HUD layout: [1-9]\d* checks, 0 failures\b'
        recovery='(?m)^Recovery: [1-9]\d* checks, 0 failures\b'
        wake='(?m)^Wake: [1-9]\d* checks, 0 failures\b'
    }
    foreach ($entry in $checks.GetEnumerator()) {
        Invoke-BoatCheck $entry.Key ($common + "res://tests/test_$($entry.Key).gd") $entry.Value
    }
    Invoke-BoatCheck 'negative' ($common + @('res://tests/test_voyage.gd','--','--negative')) 'FAIL negative control' 1
    Invoke-BoatCheck 'sound' @('--headless','--script','res://tests/test_sound.gd','--','--check-audio') 'true position'
    $glassKey = 'slot_' + [DateTime]::UtcNow.Ticks
    $langKey = 'lang_' + [DateTime]::UtcNow.Ticks
    foreach ($mode in @('fresh','reload')) {
        Invoke-BoatCheck $mode ($common + @('res://tests/test_game.gd','--',$mode)) 'Playthrough: .* 0 failures'
        Invoke-BoatCheck "glass-$mode" ($common + @('res://tests/test_windshield.gd','--',$mode,$glassKey)) 'Windshield: [1-9]\d* checks, 0 failures'
        Invoke-BoatCheck "lang-$mode" ($common + @('res://tests/test_languages.gd','--',$mode,$langKey)) '(?m)^Languages: [1-9]\d* checks, 0 failures\b'
    }
    Invoke-BoatCheck 'glass-negative' ($common + @('res://tests/test_windshield.gd','--','negative')) 'Windshield: [1-9]\d* checks, 1 failures' 1
    Invoke-BoatCheck 'lang-negative' ($common + @('res://tests/test_languages.gd','--','negative')) '(?m)^Languages: [1-9]\d* checks, 1 failures\b' 1
    $crossing = $common + 'res://tests/test_crossing.gd'
    if ($Long) { $crossing += @('--','--long') }
    Invoke-BoatCheck 'crossing' $crossing 'Crossing failures: 0'
    if ($Graphics) {
        $display = @('--position',$Position,'--disable-vsync','--audio-driver','Dummy','--fixed-fps','60','--quit-after','1000','--resolution')
        foreach ($wh in @('224x224','224x392','392x224')) {
            Invoke-BoatCheck "gpu-$wh" ($display + @($wh,'--script','res://tests/test_gpu.gd')) 'Grid 2 sea 3'
        }
        Invoke-BoatCheck 'album' ($display + @('1024x576','--script','res://tests/test_album.gd')) 'encyclopedia: .* 0 failures'
    }
    Write-Output 'Boat Wave checks passed'
} finally {
    Pop-Location
}
