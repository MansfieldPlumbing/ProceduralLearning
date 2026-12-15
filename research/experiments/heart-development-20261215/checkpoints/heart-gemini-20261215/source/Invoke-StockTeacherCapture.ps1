#requires -Version 7.7
<#
.SYNOPSIS
Exports stock Kokoro-82M / af_heart captures aligned to sidecar Operations.ps1
contract ([512, M] float32 channel-major .bin + .json sidecar, optional 24 kHz .wav).
All captures are explicitly tagged 'Stock' (distinct from missing Fused classroom captures).
#>
param(
    [Parameter(Mandatory)][string]$ManifestPath,
    [Parameter(Mandatory)][string]$OutDir,
    [int]$StartIndex = 0,
    [int]$Count = 0,
    [string]$Voice = 'af_heart',
    [int]$Seed = 17,
    [switch]$RenderWave,
    [string]$CompiledAssembly = '',
    [string]$KokoroRoot = '/tmp/Kokoroku'
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $OutDir)) {
    [void](New-Item -ItemType Directory -Path $OutDir -Force)
}

. (Join-Path $KokoroRoot 'phonemizer/Invoke-EnglishPhonemizer.ps1') -Import
$driver = Import-EnglishCoreDriver -LibraryOnly

$refScript = Join-Path $KokoroRoot 'tools/Invoke-KokoroPrecomputedDecoder.ps1'
$libArgs = @{ Mode = 'Library'; ModelDirectory = '/tmp/models/kokoro-82m'; Threads = 4 }
if ($CompiledAssembly -and (Test-Path -LiteralPath $CompiledAssembly)) {
    $libArgs['CompiledAssembly'] = $CompiledAssembly
}
. $refScript @libArgs

$lines = @(Get-Content -LiteralPath $ManifestPath | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
$end = if ($Count -gt 0) { [Math]::Min($lines.Count - 1, $StartIndex + $Count - 1) } else { $lines.Count - 1 }
$skipGen = -not [bool]$RenderWave

$receipts = [Collections.Generic.List[object]]::new()
for ($idx = $StartIndex; $idx -le $end; $idx++) {
    $text = $lines[$idx]
    $id = '{0:D3}' -f ($idx + 1)
    $phon = $driver.Run.Invoke($text)
    $phones = [string]$phon.Phonemes
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $speech = Invoke-OfflineSpeech -Phonemes $phones -Voice $Voice -Seed $Seed -SkipGenerator:$skipGen
    $sw.Stop()

    $m = [int]$speech.F0.Length
    $sumD = 0
    foreach ($d in $speech.Durations) { $sumD += [int]$d }
    if ($speech.Durations.Length -ne $phones.Length + 2) { throw "Token alignment mismatch on #$id" }
    if (2 * $sumD -ne $m) { throw "Clock mismatch on #$id (2*sumD=$(2*$sumD) vs M=$m)" }
    if ($speech.Features.Length -ne 512 * $m) { throw "Feature extent mismatch on #$id" }

    $base = Join-Path $OutDir "$id-Stock"
    $binPath = "$base.bin"
    $jsonPath = "$base.json"
    $bytes = [byte[]]::new(2048 * $m)
    [Buffer]::BlockCopy([float[]]$speech.Features, 0, $bytes, 0, $bytes.Length)
    [IO.File]::WriteAllBytes($binPath, $bytes)

    $meta = [ordered]@{
        Id = $id
        Regime = 'StockKokoro82M_CoreCLR_CPU'
        Voice = $Voice
        Seed = $Seed
        SkipGenerator = $skipGen
        Text = $text
        Phones = $phones
        Durations = @($speech.Durations | ForEach-Object { [int]$_ })
        F0 = @($speech.F0 | ForEach-Object { [double]$_ })
        N = @($speech.N | ForEach-Object { [double]$_ })
        Style = @($speech.AcousticStyle | ForEach-Object { [double]$_ })
        Ticks = $m
        BinSHA256 = (Get-FileHash -LiteralPath $binPath -Algorithm SHA256).Hash
        ElapsedMs = [math]::Round($sw.Elapsed.TotalMilliseconds, 2)
    }
    $meta | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $jsonPath -Encoding UTF8

    if ($RenderWave -and $null -ne $speech.Samples) {
        Write-OfflineWave -Path "$base.wav" -Samples $speech.Samples -SampleRate 24000
    }

    $receipts.Add([pscustomobject]@{ Id = $id; Ticks = $m; Bytes = $bytes.Length; BinSHA256 = $meta.BinSHA256; ElapsedMs = $meta.ElapsedMs })
}
$receipts
