#requires -Version 7.7
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot 'output'
$capt=Get-ChildItem $root/*-capture.csv|Import-Csv
$ev=Get-ChildItem $root/*-evaluation.csv|Import-Csv
if($capt.Count -ne 9 -or $ev.Count -ne 120){throw "Incomplete: $($capt.Count)/$($ev.Count)"}
$capt|Export-Csv "$PSScriptRoot/captures.csv"
$ev|Export-Csv "$PSScriptRoot/evaluation.csv"
$summary=foreach($g in ($ev|Where-Object Window -eq 'Extended'|Group-Object Arm)){
 $win=0;foreach($r in $g.Group){$b=$ev|Where-Object{$_.Id -eq $r.Id -and $_.Window -eq 'Extended' -and $_.Arm -eq 'Baseline'};if([double]$r.BandErrorDb -lt [double]$b.BandErrorDb){$win++}}
 [pscustomobject]@{Arm=$g.Name;BandErrorDb=($g.Group|Measure-Object BandErrorDb -Average).Average;SNR=($g.Group|Measure-Object SNR -Average).Average;FieldRMSE=($g.Group|Measure-Object FieldRMSE -Average).Average;Improved=$win;Cases=$g.Count}
}
$summary|Export-Csv "$PSScriptRoot/summary.csv";$summary|Format-Table
# Assemble FLOAT32 WAV; do not normalize any comparison arm.
$parts=[Collections.Generic.List[byte[]]]::new();$silence=[byte[]]::new(24000*4/2)
foreach($id in 7..9){foreach($arm in @('Baseline','FullNasal','OracleClosure','OracleExtended','SharedAnticipation','SharedCombined')){$b=[IO.File]::ReadAllBytes("$root/$id-$arm.wav");if([BitConverter]::ToUInt16($b,20) -ne 3 -or [BitConverter]::ToUInt16($b,22) -ne 1 -or [BitConverter]::ToInt32($b,24) -ne 24000 -or [Text.Encoding]::ASCII.GetString($b,36,4) -cne 'data'){throw 'Wave format'};$parts.Add([byte[]]$b[44..($b.Length-1)]);$parts.Add($silence)}}
$n=[int](($parts|ForEach-Object Length|Measure-Object -Sum).Sum)
$w=[IO.BinaryWriter]::new([IO.File]::Create("$PSScriptRoot/Temporal-Audition.wav"));try{$ascii=[Text.Encoding]::ASCII;$w.Write($ascii.GetBytes('RIFF'));$w.Write([int](36+$n));$w.Write($ascii.GetBytes('WAVEfmt '));$w.Write([int]16);$w.Write([int16]3);$w.Write([int16]1);$w.Write([int]24000);$w.Write([int]96000);$w.Write([int16]4);$w.Write([int16]32);$w.Write($ascii.GetBytes('data'));$w.Write($n);foreach($p in $parts){$w.Write($p)}}finally{$w.Dispose()}
