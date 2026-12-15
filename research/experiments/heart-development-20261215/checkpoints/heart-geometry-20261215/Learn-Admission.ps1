# Acquires a one-dimensional threshold orientation from the first pilot only.
# Second panel is a retrospective transfer check (its outcomes were already exposed to researcher).
param([string]$Package='/mnt/data/phonics-direct')
$ErrorActionPreference='Stop'
. "$Package/HeartScore.ps1"
$bank=Open-HeartScore "$Package/HeartScore.bin"
function Get-Observations([string]$path,[string]$panel){
 $records=Import-Csv $path
 if($panel -eq 'Transfer'){$records=$records|Where-Object PitchArm -ceq Original}
 foreach($g in ($records|Group-Object Case,Token)){
  $p=$g.Group|Where-Object Arm -ceq Plus;$n=$g.Group|Where-Object Arm -ceq Minus
  $score=Invoke-HeartScore $bank $p.Phones;$first=[int]$p.Start;$end=[int]$p.End;$f=$score.F[$first..($end-1)];$e=$score.N[$first..($end-1)];$delta=[double]$p.HighBandDb-[double]$n.HighBandDb
  [pscustomobject]@{Panel=$panel;Case=$p.Case;Token=$p.Token;Phone=$p.Phone;FMean=($f|Measure-Object -Average).Average;FMin=($f|Measure-Object -Minimum).Minimum;FMax=($f|Measure-Object -Maximum).Maximum;NMean=($e|Measure-Object -Average).Average;NMin=($e|Measure-Object -Minimum).Minimum;NMax=($e|Measure-Object -Maximum).Maximum;Duration=$end-$first;Delta=$delta;Positive=($delta -gt 0)}
 }
}
$pilot=@(Get-Observations "$PSScriptRoot/frication.csv" Pilot)
# Search all adjacent observed midpoints and both signs on authored candidate bearings.
$metrics=@('FMean','FMin','FMax','NMean','NMin','NMax','Duration')
$rules=foreach($metric in $metrics){
 $values=@($pilot.$metric|Sort-Object -Unique)
 for($i=1;$i -lt $values.Count;$i++){$threshold=($values[$i-1]+$values[$i])/2;foreach($lowPositive in $true,$false){
  $correct=0;foreach($row in $pilot){$predict=($row.$metric -lt $threshold) -eq $lowPositive;if($predict -eq $row.Positive){$correct++}}
  [pscustomobject]@{Metric=$metric;Threshold=$threshold;LowPositive=$lowPositive;Correct=$correct;Total=$pilot.Count;Ordinal=[array]::IndexOf($metrics,$metric);Gap=$values[$i]-$values[$i-1]}
 }}
}
$ranked=@($rules|Sort-Object -Property @{Expression='Correct';Descending=$true},Ordinal,@{Expression='Gap';Descending=$true});$best=$ranked[0];$ranked|Export-Csv "$PSScriptRoot/admission-candidates.csv"
$best|Export-Clixml "$PSScriptRoot/admission-candidate.clixml"; $best|Format-List
$transfer=@(Get-Observations "$PSScriptRoot/pitch-factorial.csv" Transfer)
$results=foreach($row in @($pilot)+@($transfer)){$predict=($row.($best.Metric) -lt $best.Threshold) -eq $best.LowPositive;$row|Add-Member -NotePropertyName Prediction -NotePropertyValue $predict -PassThru|Add-Member -NotePropertyName Correct -NotePropertyValue ($predict -eq $row.Positive) -PassThru}
$results|Export-Csv "$PSScriptRoot/admission-transfer.csv";$results|Format-Table Panel,Case,Phone,Token,FMean,NMean,Delta,Prediction,Correct
