param([Parameter(Mandatory)][string]$EvidenceRoot)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/Test-ActualAlternatives.ps1" -EvidenceRoot $EvidenceRoot -WitnessLibrary
$experience=@(foreach($frame in @(150,154)){foreach($w in @(Get-FramePairs $frame)){
 [pscustomobject]@{SpecimenName="primary/$(Get-WitnessKey $w)";CanonicalBefore=$w.Before;Action='observe-pair';ActualDelta=$w.Dx;OriginalWitness=$w}
}})
function Get-Support([Representation]$rep,$rows){
 $support=[Collections.Generic.Dictionary[string,Collections.Generic.HashSet[int]]]::new([StringComparer]::Ordinal)
 foreach($r in $rows){$k=Get-ConditionKey -RepresentedBefore ($rep.GetRepresentedState($r.CanonicalBefore)) -Action $r.Action;if(!$support.ContainsKey($k)){$support[$k]=[Collections.Generic.HashSet[int]]::new()};$null=$support[$k].Add($r.ActualDelta)}
 return ,$support
}
function Test-Support([Representation]$rep,$support,[int]$frame){
 $correct=0;$wrong=0;$unknown=0;$ambiguous=0
 foreach($w in @(Get-FramePairs $frame)){$k=Get-ConditionKey -RepresentedBefore ($rep.GetRepresentedState($w.Before)) -Action 'observe-pair';if(!$support.ContainsKey($k)){$unknown++;continue};if($support[$k].Count -ne 1){$ambiguous++;continue};if($support[$k].Contains($w.Dx)){$correct++}else{$wrong++}}
 [pscustomobject]@{Correct=$correct;Wrong=$wrong;Unknown=$unknown;Ambiguous=$ambiguous}
}
$baseline=Invoke-PerceptRefine -Experience $experience -NeutralBudget 0 -MaxIterations 20
$rep=$baseline.FinalRepresentation;$support=Get-Support $rep $experience;$r=Test-Support $rep $support 258
"ordinary replay: rows=$($experience.Count) features=$($rep.Features -join ',') contradictions=$($baseline.FinalMeasure.Contradictions) title_correct=$($r.Correct) title_unknown=$($r.Unknown)"
Assert-That ($r.Unknown -eq 20) 'Prior title coverage control changed'
# Start with the real retained Hunt evaluator, not a graph attached to an unrelated
# replay prediction. Once a candidate representation has features the existing
# replay predictor takes over and explicitly reports no Hunt assumptions.
$measure={param($History,$Rep,$RepVersion)
 $m=Measure-Representation -History $History -Rep $Rep -RepVersion $RepVersion
 $errorSum=0
 for($i=0;$i -lt $History.Count;$i++){
   $w=$History[$i].OriginalWitness;$prediction=$m.ReplayHistory[$i]
   $claims=@();$assumptions=@()
   if($Rep.Features.Count -eq 0){
     $prediction.PredictedDelta=[int]($p.Evaluate($w.Before.InputX)-$w.Before.InputX)
     $prediction.PredictionError=[math]::Abs($prediction.PredictedDelta-$prediction.ActualDelta)
     $claims=@(Get-Claim $w);$assumptions=@($id)
   }
   $prediction.PSObject.Properties.Add([System.Management.Automation.PSNoteProperty]::new('Justifications',[object[]]$claims))
   $prediction.PSObject.Properties.Add([System.Management.Automation.PSNoteProperty]::new('ActiveAssumptions',[string[]]$assumptions))
   $errorSum+=$prediction.PredictionError
 }
 $m.PredictionError=$errorSum
 $m
}
$res=Invoke-PerceptRefine -Experience $experience -NeutralBudget 0 -MaxIterations 20 -MaxAdmissions 1 -MeasureRepresentation $measure
$attributions=@($res.Store.Receipts | Where-Object {$_.Case -ceq 'analogy:retrieval'})
$groups=@($attributions | Where-Object {$_.Before.Attributions[0].Surprise.Expectation.RepresentationId -ceq $res.Store.Root.Id})
$graphWitnesses=0;$refCount=0
foreach($g in $groups){
 foreach($a in $g.Before.Attributions){
  $graphWitnesses++
  $w=$a.Pattern[0].OriginalWitness;Assert-Refs $a.Pattern[0] $w
  Assert-That ([object]::ReferenceEquals($w,$all[(Get-WitnessKey $w)])) 'Refinement lost canonical witness'
  Assert-That ($a.CausalResponsibility -ceq 'Unproved') 'Refinement claimed cause'
  $refCount++
 }
}
Assert-That ($groups.Count -eq 56 -and $graphWitnesses -eq 112 -and $refCount -eq 112) 'Competing attributed graphs not all visited'
$rootTransitions=@($res.Store.Root.Dependents)
$rootKept=@($rootTransitions|Where-Object Outcome -eq kept)
Assert-That ($rootKept.Count -eq 1 -and $rootKept[0].Proposal.AttributedPatterns.Count -eq 56 -and $rootKept[0].Proposal.Pattern.Count -eq 0) 'Selected mutation collapsed attributed alternatives'
Assert-That (@($rootTransitions|Where-Object {$_.Outcome -ceq 'deferred' -and $_.Proposal.ReusableRejection}).Count -eq 0) 'Deferred improvement classified as failed knowledge'
foreach($node in $rootTransitions){foreach($group in $node.Proposal.AttributedPatterns){foreach($a in $group.Attributions){$w=$a.Pattern[0].OriginalWitness;Assert-Refs $a.Pattern[0] $w}}}
# Once replay prediction replaces the actual prior evaluator, it must not inherit
# that evaluator's claim edges. Graph receipts are limited to the actual initial prediction.
Assert-That ($attributions.Count -eq $groups.Count) 'Stale prediction justification'
$rep=$res.FinalRepresentation;$support=Get-Support $rep $experience;$r=Test-Support $rep $support 258
"multi-graph: groups_visited=$($groups.Count) original_attributions=$graphWitnesses typed_references=$refCount root_candidates=$($rootTransitions.Count) kept=$($rootKept.Count) deferred=$(@($rootTransitions|Where-Object Outcome -eq deferred).Count) rejected=$(@($rootTransitions|Where-Object Outcome -eq rejected).Count)"
"refinement: evaluated=$($res.CandidateEvaluations) local_admissions=$($res.Admissions) contradictions=$($res.FinalMeasure.Contradictions) features=$($rep.Features -join ',') replay=$($res.Store.ReplayFromScratch().Features -join ',')"
"title support: correct=$($r.Correct) wrong=$($r.Wrong) unknown=$($r.Unknown) ambiguous=$($r.Ambiguous)"
"causal_responsibility=Unproved prior=$($p.Current.Reliance)"
# Coordinate equality is an experimental witness, not semantic identity. Test the
# raw distinctions across the observed tile transition at the same slots.
$first=@(Get-CompatiblePairs 150);$second=@(Get-CompatiblePairs 154)
$fields=@([SlotPairState].GetProperties() | ForEach-Object Name)
$changes=[Collections.Generic.Dictionary[string,int]]::new([StringComparer]::Ordinal)
foreach($name in $fields){$changes.Add($name,0)}
$stableDx=0;$stableDy=0
foreach($w in $first){$next=@($second | Where-Object {$_.InputSlot -eq $w.InputSlot -and $_.OutputSlot -eq $w.OutputSlot})
 if($next.Count -ne 1){throw 'Missing coordinate control'}
 foreach($name in $fields){if($w.Before.$name -ne $next[0].Before.$name){$changes[$name]++}}
 if($w.Dx -eq $next[0].Dx){$stableDx++};if($w.Dy -eq $next[0].Dy){$stableDy++}
}
$only150=@($experience | Where-Object {$_.OriginalWitness.Frame.FrameIndex -eq 150})
$r150=Test-Support $baseline.FinalRepresentation (Get-Support $baseline.FinalRepresentation $only150) 154
"literal-key transition: frame150_support_on_154 correct=$($r150.Correct) wrong=$($r150.Wrong) unknown=$($r150.Unknown)"
"observed coordinate control: pairs=$($first.Count) stable_dx=$stableDx stable_dy=$stableDy changes=$((@($changes.Keys|Sort-Object|ForEach-Object {"${_}:$($changes[$_])"})) -join ',') admitted=0"
