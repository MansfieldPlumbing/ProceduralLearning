param([Parameter(Mandatory)][string]$EvidenceRoot,[switch]$VerifyReceipt)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/Test-ActualAlternatives.ps1" -EvidenceRoot $EvidenceRoot -Restore
$compiled=[Reflection.Assembly]::LoadFrom((Join-Path $PSScriptRoot 'PerceptOutcomePartition.dll'))
$compiledPartition=$compiled.GetType('PerceptOutcomePartition').GetMethod('Partition').CreateDelegate([Func[string[],int[]]])
$selection=[Collections.Generic.List[string]]::new();$separates=0;$allEqual=0;$unique=0;$none=0;$compiledChecks=0;$parts=0
foreach($g in @($trials | Group-Object Group)){
 $alternatives=[string[]]@($g.Group | ForEach-Object {"$($_.Group)/$($_.Ordinal)"})
 $expectations=@(foreach($t in $g.Group){for($i=0;$i -lt $t.Source.Count;$i++){
   $j=$t.Map[$i];$source=$t.Source[$i];$target=$t.Target[$j];$claim=Get-Claim $source
   $claim.PSObject.Properties.Add([System.Management.Automation.PSNoteProperty]::new('Referents',[object[]]@($source,$target)))
   New-PerceptExpectation -Specimen "$($t.Group)/$j" -RepresentationId "$($t.Group)/$($t.Ordinal)" -PredictedOutcome ([string]$t.Prediction[$j]) -ActiveAssumptions @($id) -Justifications @($claim) -Observation $source
 }})
 # Candidate measurement selection reads predictions only, not target dy.
 $measurements=@(Get-PerceptDiscriminatingExpectations -Expectations $expectations -AlternativeIds $alternatives)
 foreach($m in $measurements){
   [string[]]$outcomes=@($m.Expectations.PredictedOutcome);$interpreted=[PerceptOutcomePartition]::Partition($outcomes);$lowered=$compiledPartition.Invoke($outcomes)
   Assert-That ([Linq.Enumerable]::SequenceEqual($interpreted,$lowered)) 'Compiled partition parity';$compiledChecks++
   Assert-That ($m.Admission -ceq 'NotPerformed' -and $m.CausalResponsibility -ceq 'Unproved') 'Selection claimed causal admission'
   $parts+=$m.Partitions.Count
 }
 $choices=@($measurements | Where-Object Discriminates)
 if(!$choices.Count){$allEqual++;$selection.Add("$($g.Name):NoDiscriminatingMeasurement");continue}
 $separates++;$chosen=$choices[0] # reversible request, not a confidence ranking
 $j=[int]$chosen.Specimen.Split('/')[1];$observed=$g.Group[0].Target[$j];$retained=0
 foreach($e in $chosen.Expectations){
   $s=Measure-PerceptSurprise $e ([string]$observed.Dy) -Observation $observed
   $a=Get-SurpriseAttribution $s
   Assert-That ([object]::ReferenceEquals($s.Observation,$observed)) 'Measurement referent lost'
   if(!$s.Mismatch){$retained++}else{Assert-That ([object]::ReferenceEquals($a.Pattern[0].Referents[1],$observed)) 'Attribution target lost'}
 }
 if($retained -eq 1){$unique++}elseif($retained -eq 0){$none++}else{throw 'Discriminating measurement retained both incompatible predictions'}
 $selection.Add("$($chosen.Specimen):$($chosen.Expectations.PredictedOutcome -join ','):$($observed.Dy):$retained")
}
# Incomplete coverage and duplicate expectation are explicit negative controls.
$incomplete=@(Get-PerceptDiscriminatingExpectations -Expectations @($expectations[0]) -AlternativeIds $alternatives)[0]
Assert-That (!$incomplete.Discriminates -and $incomplete.MissingAlternatives.Count -eq 1) 'Missing prediction treated as disagreement'
$rejected=$false;try { Get-PerceptDiscriminatingExpectations -Expectations @($expectations[0],$expectations[0]) -AlternativeIds $alternatives | Out-Null }catch{$rejected=$true}
Assert-That $rejected 'Duplicate candidate prediction accepted'
$extra=@([string[]]@('x','X','x','x','Y'),[string[]]@('a','a','a'),[string[]]@('a','b','c'),[string[]]@())
foreach($v in $extra){Assert-That ([Linq.Enumerable]::SequenceEqual([PerceptOutcomePartition]::Partition($v),$compiledPartition.Invoke($v))) 'Compiled extra control mismatch';$compiledChecks++}
$path=Join-Path $PSScriptRoot 'ProbeSelection.txt';$receipt=($selection.ToArray() -join "`n")+"`n"
if($VerifyReceipt){Assert-That ([IO.File]::ReadAllText($path) -ceq $receipt) 'Restored selection differs'}else{[IO.File]::WriteAllText($path,$receipt)}
"experiment requests: groups=144 discriminating=$separates no_discrimination=$allEqual selected_measurements=$separates one_survives=$unique none_survive=$none"
"partition checks: measurement_partitions=$parts compiled_parity=$compiledChecks incomplete_coverage=PASS duplicate_rejected=PASS"
"selection_restoration=$($VerifyReceipt.IsPresent) receipt_sha256=$((Get-FileHash $path).Hash)"
