param([string]$Package='/mnt/data/phonics-direct')
$ErrorActionPreference='Stop'
. "$Package/HeartScore.ps1"
$bank=Open-HeartScore "$Package/HeartScore.bin"
$records=Import-Csv "$PSScriptRoot/frication.csv"
$rows=foreach($g in ($records|Group-Object Case,Token)){
 $a=$g.Group|Where-Object Arm -ceq Baseline;$p=$g.Group|Where-Object Arm -ceq Plus;$n=$g.Group|Where-Object Arm -ceq Minus;$q=$g.Group|Where-Object Arm -ceq ShuffledPlus;$r=$g.Group|Where-Object Arm -ceq ShuffledMinus
 $score=Invoke-HeartScore $bank $a.Phones;$f=$score.F[([int]$a.Start)..([int]$a.End-1)];$e=$score.N[([int]$a.Start)..([int]$a.End-1)];$fstats=$f|Measure-Object -Minimum -Maximum -Average;$estats=$e|Measure-Object -Average
 [pscustomobject]@{Case=$a.Case;Phone=$a.Phone;Token=$a.Token;F0Mean=$fstats.Average;F0Min=$fstats.Minimum;F0Max=$fstats.Maximum;NMean=$estats.Average;HighPlusMinus=[double]$p.HighBandDb-[double]$n.HighBandDb;HighPlusBaseline=[double]$p.HighBandDb-[double]$a.HighBandDb;HighMinusBaseline=[double]$n.HighBandDb-[double]$a.HighBandDb;ShuffledPlusMinus=[double]$q.HighBandDb-[double]$r.HighBandDb;CentroidPlusMinus=[double]$p.CentroidHz-[double]$n.CentroidHz}
}
$rows|Export-Csv "$PSScriptRoot/frication-contrast.csv";$rows|Format-Table
