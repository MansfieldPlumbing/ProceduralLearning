param([Parameter(Mandatory)][string]$AuditoryRoot,[Parameter(Mandatory)][string]$Wave)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/../src/Expectations.ps1"
. "$AuditoryRoot/Observe-Performance.ps1"
class AcousticAlignmentCandidate {
 [int]$Shift
 [object]$SourceLane
}
$hash=(Get-FileHash $Wave).Hash
if($hash -cne '0CB18B5FF61CAACF369E16A11B0531B88BEB6F637DFBFBAEB81E7B2BC3FA91A8'){throw 'Waveform pin mismatch'}
$f=Read-AuditoryRecording $Wave
$pcm=[double[]]$f.Recording.Samples.Clone()
for($i=0;$i -lt $pcm.Length;$i++){$pcm[$i]*=0.5}
# Researcher-side controlled intervention of an existing recorded waveform.
# This is not independently constructed speech or Student training evidence.
$g=New-AuditoryField $pcm $pcm $f.SampleRate
$ids=[string[]]@('same-native-frame','next-native-frame')
foreach($quantity in @('F0','Centroid')){
 $lane=$f.Find($quantity);$out=$g.Find($quantity)
 $candidates=@(for($j=0;$j -lt 2;$j++){$c=[AcousticAlignmentCandidate]::new();$c.Shift=$j;$c.SourceLane=$lane;$c})
 $expected=[Collections.Generic.List[object]]::new();$index=0
 # Use finite original readings only. Quantization to one Hz is authored before measuring the intervention.
 for($i=0;$i -lt $lane.Frames-1;$i+=7){
  if(![double]::IsFinite($lane.Read($i,0)) -or ![double]::IsFinite($lane.Read($i+1,0))){continue}
  for($j=0;$j -lt 2;$j++){
   $c=$candidates[$j];$claim=[pscustomobject]@{Id=$ids[$j];DependsOn=[string[]]@();Relation='native-frame-correspondence';From='source';To='intervention';OriginalPattern=$c;OriginalObservation=$f;OriginalWitness=$lane;Referents=[object[]]@($f,$lane,$g,$out)}
   $e=New-PerceptExpectation -Specimen ([string]$i) -RepresentationId $ids[$j] -PredictedOutcome ([string][Math]::Round($lane.Read($i+$c.Shift,0))) -ActiveAssumptions @($ids[$j]) -Justifications @($claim) -Observation $f
   $expected.Add($e)
  };$index++
 }
 $measurements=@(Get-PerceptDiscriminatingExpectations -Expectations $expected.ToArray() -AlternativeIds $ids)
 $discriminates=0;$same=0;$next=0;$none=0;$notMeasured=0
 foreach($m in $measurements){
  if(!$m.Discriminates){continue};$discriminates++
  $v=$out.Read([int]$m.Specimen,0);if(![double]::IsFinite($v)){$notMeasured++;continue}
  $n=0
  foreach($e in $m.Expectations){$s=Measure-PerceptSurprise $e ([string][Math]::Round($v)) -Observation $g;$a=Get-SurpriseAttribution $s
   $claim=$e.Justifications[$e.RepresentationId]
   if(![object]::ReferenceEquals($claim.OriginalObservation,$f) -or ![object]::ReferenceEquals($claim.OriginalWitness,$lane) -or ![object]::ReferenceEquals($s.Observation,$g) -or $a.CausalResponsibility -cne 'Unproved'){throw 'Acoustic referent or epistemic state lost'}
   if(!$s.Mismatch){$n++;if($e.RepresentationId -ceq $ids[0]){$same++}else{$next++}}
   elseif(![object]::ReferenceEquals($a.Pattern[0].Referents[3],$out)){throw 'Acoustic attribution lost target lane'}
  };if(!$n){$none++}
 }
 "quantity=$quantity source_frames=$($lane.Frames) comparable=$index discriminating=$discriminates same_supported=$same shifted_supported=$next neither_supported=$none absent_outcome=$notMeasured"
}
"wave_sha256=$hash rate=$($f.SampleRate) samples=$($f.Samples) lanes=$($f.Lanes.Count) intervention_gain=0.5 causal=Unproved acquired=0"
