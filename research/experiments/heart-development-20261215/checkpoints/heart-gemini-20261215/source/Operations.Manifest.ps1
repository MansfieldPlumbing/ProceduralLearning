#requires -Version 7.7
<#
.SYNOPSIS
Parameterized copy of sidecar Operations.ps1 preserving original semantics while
accepting an arbitrary manifest of aligned captures (<Id>-<Tag>.json / .bin)
and supporting depth ablations and held-out RMSE evaluation without modifying
the canonical sidecar Operations.ps1.
#>
param(
    [string]$DataDir,
    [string[]]$TrainIds,
    [string[]]$EvalIds,
    [string]$CaptureTag = 'Stock',
    [string]$Bank = "$PSScriptRoot/Operations.Manifest.bin",
    [int]$FitDepth = 10,
    [int]$EvalDepth = 10,
    [switch]$Fit,
    [switch]$Evaluate
)

$ErrorActionPreference = 'Stop'

function Get-Bearings([string]$phones, $score) {
    $s = '^' + $phones + '$'
    $t = 0
    if ($s.Length -ne $score.D.Length) { throw 'token extent' }
    $labels = foreach ($i in 0..($s.Length - 1)) {
        for ($j = 0; $j -lt 2 * $score.D[$i]; $j++) { [string]$s[$i] }
    }
    if ($labels.Length -ne $score.F.Length) { throw 'clock' }
    for ($i = 0; $i -lt $s.Length; $i++) {
        $n = 2 * $score.D[$i]
        for ($j = 0; $j -lt $n; $j++) {
            $phase = $t % 2
            $p = $labels[$t]
            $pos = [int][math]::Floor(3 * ($j + 0.5) / $n)
            $a = if ($t -ge 4) { $labels[$t - 4] } else { '#' }
            $b = if ($t + 4 -lt $labels.Length) { $labels[$t + 4] } else { '#' }
            $e = [math]::Round($score.N[$t] / 2)
            $f = [math]::Round($score.F[$t] / 40)
            $l = if ($i) { $s[$i - 1] } else { '#' }
            $r = if ($i + 1 -lt $s.Length) { $s[$i + 1] } else { '#' }
            , @(
                "P$phase$p", "T$phase$p$pos", "L$phase$a", "R$phase$b",
                "N$phase$e", "F$phase$f",
                "A$phase$l$([math]::Min(3, ($j -shr 1)))",
                "B$phase$r$([math]::Min(3, (($n - 1 - $j) -shr 1)))",
                "C$phase$l$p", "D$phase$p$r"
            )
            $t++
        }
    }
}

function New-Field($ops, [string]$phones, $score, [int]$depth = 10) {
    $keys = Get-Bearings $phones $score
    $m = $keys.Count
    $out = [float[]]::new(512 * $m)
    for ($t = 0; $t -lt $m; $t++) {
        if (-not $ops.ContainsKey($keys[$t][0])) { throw "unseen $($keys[$t][0])" }
        for ($k = 0; $k -lt $depth; $k++) {
            $v = $ops[$keys[$t][$k]]
            if (-not $v) { continue }
            for ($c = 0; $c -lt 512; $c++) { $out[$c * $m + $t] += $v[$c] }
        }
    }
    return , $out
}

function Open-Operations([string]$file) {
    $ops = [Collections.Generic.Dictionary[string, float[]]]::new([StringComparer]::Ordinal)
    $rd = [IO.BinaryReader]::new([IO.File]::OpenRead($file))
    try {
        while ($rd.BaseStream.Position -lt $rd.BaseStream.Length) {
            $key = $rd.ReadString()
            $v = [float[]]::new(512)
            [Buffer]::BlockCopy($rd.ReadBytes(2048), 0, $v, 0, 2048)
            $ops.Add($key, $v)
        }
    } finally {
        $rd.Dispose()
    }
    return , $ops
}

function Read-AlignedCapture([string]$Dir, [string]$Id, [string]$Tag) {
    $base = Join-Path $Dir "$Id-$Tag"
    $s = Get-Content -LiteralPath "$base.json" -Raw | ConvertFrom-Json
    $keys = Get-Bearings $s.Phones @{ D = [int[]]$s.Durations; F = [double[]]$s.F0; N = [double[]]$s.N }
    $m = $keys.Count
    $x = [float[]]::new(512 * $m)
    $raw = [IO.File]::ReadAllBytes("$base.bin")
    if ($raw.Length -ne 2048 * $m) { throw "extent mismatch for $base.bin ($($raw.Length) vs $(2048*$m))" }
    [Buffer]::BlockCopy($raw, 0, $x, 0, $raw.Length)
    return [pscustomobject]@{ Id = $Id; Meta = $s; Keys = $keys; Ticks = $m; Field = $x }
}

if ($Fit) {
    if (-not $DataDir -or -not $TrainIds -or $TrainIds.Count -eq 0) {
        throw '-Fit requires -DataDir and -TrainIds'
    }
    $rows = [Collections.Generic.List[object]]::new()
    foreach ($id in $TrainIds) {
        $cap = Read-AlignedCapture -Dir $DataDir -Id $id -Tag $CaptureTag
        for ($t = 0; $t -lt $cap.Ticks; $t++) {
            $v = [float[]]::new(512)
            for ($c = 0; $c -lt 512; $c++) { $v[$c] = $cap.Field[$c * $cap.Ticks + $t] }
            $rows.Add(@{ Keys = $cap.Keys[$t]; V = $v })
        }
    }
    $reg = @(0, 3, 5, 5, 8, 8, 8, 8, 12, 12)
    $layerStats = [Collections.Generic.List[object]]::new()
    $wr = [IO.BinaryWriter]::new([IO.File]::Open($Bank, 'Create'))
    try {
        foreach ($k in 0..($FitDepth - 1)) {
            $groups = [Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal)
            foreach ($row in $rows) {
                $key = $row.Keys[$k]
                if (-not $groups.ContainsKey($key)) { $groups.Add($key, [Collections.Generic.List[object]]::new()) }
                $groups[$key].Add($row.V)
            }
            foreach ($key in $groups.Keys) {
                $group = $groups[$key]
                $v = [float[]]::new(512)
                foreach ($z in $group) { for ($c = 0; $c -lt 512; $c++) { $v[$c] += $z[$c] } }
                $den = $group.Count + $reg[$k]
                for ($c = 0; $c -lt 512; $c++) { $v[$c] /= $den }
                foreach ($z in $group) { for ($c = 0; $c -lt 512; $c++) { $z[$c] -= $v[$c] } }
                $buf = [byte[]]::new(2048)
                [Buffer]::BlockCopy($v, 0, $buf, 0, 2048)
                $wr.Write($key)
                $wr.Write($buf)
            }
            $layerStats.Add([pscustomobject]@{ Depth = $k; Keys = $groups.Count })
        }
    } finally {
        $wr.Dispose()
    }
    [pscustomobject]@{
        BankPath = $Bank
        BankSHA256 = (Get-FileHash -LiteralPath $Bank -Algorithm SHA256).Hash
        TrainUtterances = $TrainIds.Count
        TrainTicks = $rows.Count
        Layers = $layerStats
    }
}

if ($Evaluate) {
    if (-not $DataDir -or -not $EvalIds -or $EvalIds.Count -eq 0) {
        throw '-Evaluate requires -DataDir and -EvalIds'
    }
    $ops = Open-Operations $Bank
    $sumSq = 0.0
    $count = 0L
    $perCase = foreach ($id in $EvalIds) {
        $cap = Read-AlignedCapture -Dir $DataDir -Id $id -Tag $CaptureTag
        $pred = New-Field $ops $cap.Meta.Phones @{ D = [int[]]$cap.Meta.Durations; F = [double[]]$cap.Meta.F0; N = [double[]]$cap.Meta.N } $EvalDepth
        $caseSq = 0.0
        for ($i = 0; $i -lt $pred.Length; $i++) {
            $d = [double]$pred[$i] - [double]$cap.Field[$i]
            $caseSq += $d * $d
        }
        $sumSq += $caseSq
        $count += $pred.Length
        [pscustomobject]@{
            Id = $id
            Ticks = $cap.Ticks
            Depth = $EvalDepth
            Rmse = [math]::Sqrt($caseSq / $pred.Length)
        }
    }
    [pscustomobject]@{
        Depth = $EvalDepth
        TotalRmse = [math]::Sqrt($sumSq / $count)
        Cases = $perCase
    }
}
