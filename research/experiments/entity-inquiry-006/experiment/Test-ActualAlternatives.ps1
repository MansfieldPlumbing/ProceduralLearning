param([Parameter(Mandatory)][string]$EvidenceRoot,[string]$ReceiptRoot=$PSScriptRoot,[switch]$Restore,[switch]$WitnessLibrary)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
. "$EvidenceRoot/Reader-base.ps1"
. "$EvidenceRoot/Read-PsnesObservations.ps1"
. "$EvidenceRoot/prior/Invoke-StudentPerceptHunt.ps1" -Library
class RenderWitness {
 [byte[]]$Oam;[byte[]]$Pixels;[byte[]]$Pattern;[byte[]]$Palette;[byte[]]$Vram;[byte[]]$Ram;[int]$Ordinal
}
class SlotPairState {
 [int]$InputX;[int]$InputY;[int]$OutputY;[int]$InputTile;[int]$OutputTile;[int]$InputAttribute;[int]$OutputAttribute
}
class SlotPairWitness {
 [object]$Frame;[int]$InputSlot;[int]$OutputSlot;[int]$Dx;[int]$Dy;[object]$Pattern;[SlotPairState]$Before
}
class BindingTrial {
 [int]$Group
 [int]$Ordinal
 [SlotPairWitness[]]$Source
 [SlotPairWitness[]]$Target
 [int[]]$Map
 [int[]]$Prediction
 [bool]$Supported
}
. "$PSScriptRoot/../src/Refine.ps1"
$root= & "$EvidenceRoot/prior/Rejected.ps1"
$p=$root[0][0];$id=$p.Identity.ToString('D')
if($p.Current.Reliance -ne [HuntReliance]::Insufficient -or $p.Slope -ne 1 -or $p.Offset -ne -8){throw 'prior mismatch'}
$pin='8B92234F30099D4FB891FAD83820EDD6156E027470D4F5563A8C611E3EC92F9B'
$priorPin='B16F1F76735BC9E6B89980B3BAE412867F37FCDBD0D49040042A90A3D3FEA3F6'
if((Get-FileHash "$EvidenceRoot/data/primary.psnesobs").Hash -cne $pin -or (Get-FileHash "$EvidenceRoot/prior/Rejected.ps1").Hash -cne $priorPin){throw 'Source integrity mismatch'}
$primary=@(Read-PsnesObservations "$EvidenceRoot/data/primary.psnesobs")
if($primary.Count -ne 150){throw 'primary count'}
function Assert-That([bool]$Condition,[string]$Message){if(!$Condition){throw $Message}}
function Get-VisibleSlots($o){$s=[Collections.Generic.SortedSet[int]]::new();foreach($v in [Collections.Generic.HashSet[int]]::new($o.PixelSource)){if(($v -band 0x30000000) -eq 0x20000000){$null=$s.Add(($v -shr 8) -band 63)}};return $s}
function Get-PairWitnesses($o){
 $slots=@(Get-VisibleSlots $o)
 foreach($a in $slots){foreach($b in $slots){if($a -eq $b){continue};$w=[SlotPairWitness]::new();$w.Frame=$o;$w.InputSlot=$a;$w.OutputSlot=$b;$w.Dx=[int]$o.Oam[4*$b+3]-[int]$o.Oam[4*$a+3];$w.Dy=[int]$o.Oam[4*$b]-[int]$o.Oam[4*$a];$w.Pattern=$p;$w.Before=[SlotPairState]::new();$w.Before.InputX=$o.Oam[4*$a+3];$w.Before.InputY=$o.Oam[4*$a];$w.Before.OutputY=$o.Oam[4*$b];$w.Before.InputTile=$o.Oam[4*$a+1];$w.Before.OutputTile=$o.Oam[4*$b+1];$w.Before.InputAttribute=$o.Oam[4*$a+2];$w.Before.OutputAttribute=$o.Oam[4*$b+2];$w}}
}
function Get-WitnessKey([SlotPairWitness]$w){'{0}/{1}/{2}' -f $w.Frame.FrameIndex,$w.InputSlot,$w.OutputSlot}
function Get-Edge($w){[pscustomobject]@{Relation=$id;From="slot$($w.InputSlot)";To="slot$($w.OutputSlot)";OriginalPattern=$w.Pattern;OriginalFrame=$w.Frame;OriginalWitness=$w}}
function Get-Claim($w){[pscustomobject]@{Id=$id;DependsOn=[string[]]@();Relation=$id;From="slot$($w.InputSlot)";To="slot$($w.OutputSlot)";OriginalPattern=$w.Pattern;OriginalFrame=$w.Frame;OriginalWitness=$w}}
function Get-DisjointGraphs($pairs){for($i=0;$i -lt $pairs.Length;$i++){for($j=$i+1;$j -lt $pairs.Length;$j++){$a=$pairs[$i];$b=$pairs[$j];if($a.InputSlot -notin @($b.InputSlot,$b.OutputSlot) -and $a.OutputSlot -notin @($b.InputSlot,$b.OutputSlot)){[pscustomobject]@{Witnesses=[SlotPairWitness[]]@($a,$b);Edges=@((Get-Edge $a),(Get-Edge $b))}}}}}
$all=[Collections.Generic.Dictionary[string,SlotPairWitness]]::new([StringComparer]::Ordinal)
foreach($index in @(0,4,108)){foreach($w in @(Get-PairWitnesses $primary[$index])){$all.Add((Get-WitnessKey $w),$w)}}
function Get-FramePairs([int]$frame){foreach($w in $all.Values){if($w.Frame.FrameIndex -eq $frame){$w}}}
function Get-CompatiblePairs([int]$frame){foreach($w in @(Get-FramePairs $frame)){if([math]::Abs($p.Evaluate($w.Before.InputX)-($w.Before.InputX+$w.Dx)) -le $p.Tolerance){$w}}}
function Assert-Refs($edge,$w){
 Assert-That ([object]::ReferenceEquals($edge.OriginalPattern,$p)) 'Lost actual pattern reference'
 Assert-That ([object]::ReferenceEquals($edge.OriginalFrame,$w.Frame)) 'Lost actual frame reference'
 Assert-That ([object]::ReferenceEquals($edge.OriginalWitness,$w)) 'Lost actual witness reference'
}
function New-Trial([int]$g,[int]$o,[SlotPairWitness[]]$source,[SlotPairWitness[]]$target,[int[]]$map){
 $t=[BindingTrial]::new();$t.Group=$g;$t.Ordinal=$o;$t.Source=$source;$t.Target=$target;$t.Map=$map.Clone();$t.Prediction=[int[]]::new($source.Count)
 # Nominate a second measurement by transporting the observed source dy along each
 # candidate edge. The transport rule is an authored test instrument, not a learned invariant.
 # No target dy is read in this step.
 for($i=0;$i -lt $map.Length;$i++){$t.Prediction[$map[$i]]=$source[$i].Dy}
 return $t
}
function Test-Trial([BindingTrial]$t){
 $pass=$true
 for($i=0;$i -lt $t.Source.Length;$i++){
   $j=$t.Map[$i];$source=$t.Source[$i];$target=$t.Target[$j]
   $claim=Get-Claim $source
   $claim.PSObject.Properties.Add([System.Management.Automation.PSNoteProperty]::new('Referents',[object[]]@($source,$target)))
   $e=New-PerceptExpectation -Specimen "trial/$($t.Group)/$($t.Ordinal)/$j" -RepresentationId $id -PredictedOutcome ([string]$t.Prediction[$j]) -ActiveAssumptions @($id) -Justifications @($claim) -Observation $source
   $s=Measure-PerceptSurprise $e ([string]$target.Dy) -Observation $target
   $a=Get-SurpriseAttribution $s
   Assert-Refs $e.Justifications[$id] $source
   Assert-That ([object]::ReferenceEquals($s.Observation,$target)) 'Outcome identity lost'
   if($s.Mismatch){$pass=$false;Assert-Refs $a.Pattern[0] $source;Assert-That ([object]::ReferenceEquals($a.Pattern[0].Referents[1],$target)) 'Target reference lost'}
   Assert-That ($a.CausalResponsibility -ceq 'Unproved') 'Causal promotion'
 }
 $t.Supported=$pass
}
if($WitnessLibrary){return}
$trials=[Collections.Generic.List[BindingTrial]]::new()
$file=Join-Path $ReceiptRoot 'Bindings.bin'
if(!$Restore){
 $exact=0;$mismatch=0;$preserved=0
 foreach($w in @(Get-FramePairs 150)){
   $claim=Get-Claim $w
   $e=New-PerceptExpectation -Specimen (Get-WitnessKey $w) -RepresentationId $id -PredictedOutcome ([string]$p.Evaluate($w.Before.InputX)) -ActiveAssumptions @($id) -Justifications @($claim) -Observation $w.Frame
   $claim.From='changed-after-projection'
   Assert-Refs $e.Justifications[$id] $w
   Assert-That ($e.Justifications[$id].From -cne $claim.From) 'Symbolic snapshot aliased'
   $s=Measure-PerceptSurprise $e ([string]($w.Before.InputX+$w.Dx)) -Observation $w.Frame
   $a=Get-SurpriseAttribution $s
   Assert-That ($a.CausalResponsibility -ceq 'Unproved') 'Causal promotion'
   if($s.Mismatch){$mismatch++;Assert-Refs $a.Pattern[0] $w;Assert-That ($a.Pattern[0].JustificationId -ceq $id) 'Justification identity lost'}else{$exact++;Assert-That ($a.Pattern.Count -eq 0) 'False surprise'}
   $preserved++
 }
 "expectation pairs=$preserved exact=$exact mismatch=$mismatch typed_referent_loss=0 causal_promotions=0"
 $src=@(Get-CompatiblePairs 150);$dst=@(Get-CompatiblePairs 258);$sg=@(Get-DisjointGraphs $src);$dg=@(Get-DisjointGraphs $dst)
 Assert-That ($src.Count -eq 16 -and $dst.Count -eq 4 -and $sg.Count -eq 72 -and $dg.Count -eq 2) 'Original alternative counts changed'
 $g=0
 foreach($s in $sg){foreach($d in $dg){
   $m=Find-PerceptRoleBinding -SourcePattern $s.Edges -TargetPattern $d.Edges
   Assert-That ($m.Status -ceq 'Ambiguous' -and $m.SearchComplete -and $m.Bindings.Count -eq 2 -and $m.EdgeBindings.Count -eq 2 -and $m.RelationEquivalence -ceq 'NotProved') 'Lost candidate bindings'
   for($i=0;$i -lt 2;$i++){
     $map=$m.EdgeBindings[$i];for($k=0;$k -lt $map.Length;$k++){
       $j=$map[$k];Assert-Refs $m.SourcePattern[$k] $s.Witnesses[$k];Assert-Refs $m.TargetPattern[$j] $d.Witnesses[$j]
       Assert-That ($m.Bindings[$i][$s.Edges[$k].From] -ceq $d.Edges[$j].From -and $m.Bindings[$i][$s.Edges[$k].To] -ceq $d.Edges[$j].To) 'Invalid edge binding'
     }
     $trials.Add((New-Trial $g $i $s.Witnesses $d.Witnesses $map))
   };$g++
 }}
 "graphs=$g ambiguous=$g retained_bindings=$($trials.Count) empty_bindings=0 source_references=PASS"
 # Explicitly distinguish partial search from a completed unique binding.
 $limited=Find-PerceptRoleBinding $sg[0].Edges $dg[0].Edges -BindingBudget 3
 Assert-That ($limited.Status -ceq 'BudgetExhausted' -and !$limited.SearchComplete -and $limited.Bindings.Count -eq 1) 'Partial binding misclassified'
 'budget_control=PASS partial_binding_retained=1 not_unique=True'
 # Actual-graph mechanics control only: authored mutation, not learned knowledge.
 $store=New-PerceptionStore ([Representation]::new(@())) ([pscustomobject]@{Contradictions=1})
 $mut=[RepresentationMutation]::new('AddFeature',[string[]]@($sg[0].Edges[0].From));$mut.Pattern=$sg[0].Edges
 $null=$store.RecordTransition($store.Current,(Invoke-ApplyMutation $store.Current.Representation $mut),$mut.Arguments,@(),1,0,'kept',$mut)
 $r=Get-AnalogicalPerceptProposals $dg[0].Edges $store
 Assert-That ($r.Proposals.Count -eq 2 -and $r.Matches.Count -eq 1 -and $r.Admission -ceq 'NotPerformed') 'Ambiguous proposal retrieval incomplete'
 Assert-That ($r.Proposals[0].Mutation.Arguments[0] -cne $r.Proposals[1].Mutation.Arguments[0]) 'Executable alternative nominations merged'
 'proposal_control=PASS separate_mutations=2 admitted=0'
 # Keep all 20 original pair alternatives, not only those later supported by dy.
 $originalAlternatives=@(Get-Content "$EvidenceRoot/Alternatives.txt" | Select-Object -Skip 3)
 $pairKeys=@(foreach($w in @($src)+@($dst)){
   $line=[string]::Join(',',@($w.Frame.FrameIndex,$w.InputSlot,$w.OutputSlot,$w.Dx,$w.Dy,$w.Before.InputTile,$w.Before.OutputTile))
   Assert-That ($line -cin $originalAlternatives) 'Original pair changed';Get-WitnessKey $w
 })
 $writer=[IO.BinaryWriter]::new([IO.File]::Create($file))
 try{
   $writer.Write('PerceptBindingTrials/1');$writer.Write($pin);$writer.Write($priorPin);$writer.Write($id)
   $writer.Write([int]$pairKeys.Count);foreach($key in $pairKeys){$writer.Write($key)}
   $writer.Write([int]$trials.Count)
   foreach($t in $trials){
     $writer.Write($t.Group);$writer.Write($t.Ordinal)
     foreach($w in $t.Source){$writer.Write((Get-WitnessKey $w))};foreach($w in $t.Target){$writer.Write((Get-WitnessKey $w))}
     foreach($v in $t.Map){$writer.Write($v)};foreach($v in $t.Prediction){$writer.Write($v)}
     Test-Trial $t;$writer.Write($t.Supported)
   }
 }finally{$writer.Dispose()}
}else{
 # Restore the saved binding maps, not the result of running the matcher again.
 $reader=[IO.BinaryReader]::new([IO.File]::OpenRead($file))
 try{
   Assert-That ($reader.ReadString() -ceq 'PerceptBindingTrials/1') 'Checkpoint format'
   Assert-That ($reader.ReadString() -ceq $pin -and $reader.ReadString() -ceq $priorPin -and $reader.ReadString() -ceq $id) 'Checkpoint pin mismatch'
   $count=$reader.ReadInt32();Assert-That ($count -eq 20) 'Pair count'
   $pairKeys=@(for($i=0;$i -lt $count;$i++){$key=$reader.ReadString();Assert-That ($all.ContainsKey($key)) 'Missing pair';$key})
   $count=$reader.ReadInt32();Assert-That ($count -eq 288) 'Binding count'
   for($i=0;$i -lt $count;$i++){
     $g=$reader.ReadInt32();$o=$reader.ReadInt32();$source=[SlotPairWitness[]]@($all[$reader.ReadString()],$all[$reader.ReadString()]);$target=[SlotPairWitness[]]@($all[$reader.ReadString()],$all[$reader.ReadString()]);$map=[int[]]@($reader.ReadInt32(),$reader.ReadInt32())
     Assert-That ($g -eq [int][Math]::Floor($i/2) -and $o -eq ($i%2) -and $map[0] -in @(0,1) -and $map[1] -eq (1-$map[0])) 'Invalid saved binding'
     $t=New-Trial $g $o $source $target $map;$prediction=[int[]]@($reader.ReadInt32(),$reader.ReadInt32());$supported=$reader.ReadBoolean()
     Assert-That ([Linq.Enumerable]::SequenceEqual($prediction,$t.Prediction)) 'Prediction drift'
     Test-Trial $t;Assert-That ($supported -eq $t.Supported) 'Judgment drift'
     foreach($w in @($t.Source)+@($t.Target)){Assert-That ([object]::ReferenceEquals($w.Frame,$primary[$w.Frame.FrameIndex-150]) -and [object]::ReferenceEquals($w.Pattern,$p)) 'Typed source identity lost'}
     $trials.Add($t)
   };Assert-That ($reader.BaseStream.Position -eq $reader.BaseStream.Length) 'Trailing checkpoint bytes'
 }finally{$reader.Dispose()}
 'restoration=PASS matcher_reexecuted=False pairs=20 bindings=288 predictions_and_judgments=288 live_referents=PASS'
}
$discriminating=0;$unique=0;$both=0;$neither=0;$indistinguishable=0;$supportedCount=0
foreach($g in @($trials | Group-Object Group)){
 $a=$g.Group[0];$b=$g.Group[1];$diff=![Linq.Enumerable]::SequenceEqual($a.Prediction,$b.Prediction)
 if($diff){$discriminating++}else{$indistinguishable++}
 $n=[int]$a.Supported+[int]$b.Supported;$supportedCount+=$n
 if($n -eq 1){$unique++}elseif($n -eq 2){$both++}else{$neither++}
}
"dy transport: comparisons=144 differing_predictions=$discriminating indistinguishable=$indistinguishable unique_supported=$unique both_supported=$both neither_supported=$neither supported_bindings=$supportedCount contradicted_bindings=$($trials.Count-$supportedCount)"
"retained_pairs=$($pairKeys.Count) retained_bindings=$($trials.Count) causal_responsibility=Unproved reliance=$($p.Current.Reliance)"
"checkpoint SHA256=$((Get-FileHash $file).Hash)"
