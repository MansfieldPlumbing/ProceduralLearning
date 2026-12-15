#requires -Version 7.7
$ErrorActionPreference='Stop'
$r=Import-Csv "$PSScriptRoot/ending.csv"
$summary=foreach($g in ($r | Group-Object Id)){
 if($g.Count -ne 3){continue}
 $a=$g.Group[0];$b=$g.Group[1];$c=$g.Group[2];$n=[int]$a.StartTick
 $count=[math]::Max(0,($n-8)*300*4)
 $pa=[IO.File]::ReadAllBytes("$PSScriptRoot/ending/$($a.Id)-Baseline.wav");$pb=[IO.File]::ReadAllBytes("$PSScriptRoot/ending/$($a.Id)-RepairLive.wav");$pc=[IO.File]::ReadAllBytes("$PSScriptRoot/ending/$($a.Id)-RepairFixed.wav")
 $off=44;foreach($w in @($pa,$pb,$pc)){if([Text.Encoding]::ASCII.GetString($w,36,4) -cne 'data' -or [BitConverter]::ToInt16($w,20) -ne 3 -or [BitConverter]::ToInt16($w,34) -ne 32){throw 'Unexpected WAV format'}}
 $eq=$true;$liveEq=$true
 for($i=$off;$i -lt ($off+$count);$i++){if($pa[$i] -ne $pc[$i]){$eq=$false};if($pa[$i] -ne $pb[$i]){$liveEq=$false}}
 [pscustomobject]@{Id=$a.Id;Text=$a.Text;Guard=$a.OriginalGuard;NRmsDeltaLive=[math]::Round(([double]$b.N_RmsDb-[double]$a.N_RmsDb),2);NRmsDeltaFixed=[math]::Round(([double]$c.N_RmsDb-[double]$a.N_RmsDb),2);NextRmsDeltaLive=[math]::Round(([double]$b.Next4TicksRmsDb-[double]$a.Next4TicksRmsDb),2);NextRmsDeltaFixed=[math]::Round(([double]$c.Next4TicksRmsDb-[double]$a.Next4TicksRmsDb),2);PrefixSamples=$count/4;LivePrefixExact=$liveEq;FixedPrefixExact=$eq;LivePrefixSNR=[math]::Round([double]$b.PrefixSNR,2);BaselineNextRmsDb=[math]::Round([double]$a.Next4TicksRmsDb,2)}
}
$summary|Export-Csv "$PSScriptRoot/ending-summary.csv"
$summary|Format-Table
