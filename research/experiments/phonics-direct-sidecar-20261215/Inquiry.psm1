#requires -Version 7.7
# Generic bounded measurement selection: no domain-specific target or answer in selection.
# Experimental faculty extending the retained Distinguish/Refine pattern, not a Student replacement.
class InquiryProbe {
 [string]$Id
 [string[]]$Forecast
 [double[]]$Bearing
 InquiryProbe([string]$id,[string[]]$pred,[double[]]$bearing){$this.Id=$id;$this.Forecast=$pred;$this.Bearing=$bearing}
}
class InquiryReceipt {
 [int]$ForecastReads
 [int]$ScoreVisits
 [int]$RefineChecks
 [int]$OracleReads
 [int]$QuestionVisits
 [int]$NoveltyProducts
 [int[]]$Remaining
 [string]$Status
 [System.Collections.Generic.List[string]]$Trace=[System.Collections.Generic.List[string]]::new()
 [int] Work([int]$weight){return $this.ForecastReads+$this.ScoreVisits+$this.RefineChecks+$this.QuestionVisits+$this.NoveltyProducts+$weight*$this.OracleReads}
}
# Scan=0: sequential inquiry without forecast scoring. 1,2,4,...: scan at most that many
# unused probes; 2147483647: exhaustive. Search cost is charged even when a scan fails.
function Select-InquiryQuestion([InquiryProbe[]]$Probes,[int[]]$Remaining,[bool[]]$Used,[int]$Scan,[InquiryReceipt]$Receipt){
 if($Scan -eq 0){for($j=0;$j -lt $Probes.Length;$j++){if(!$Used[$j]){$Receipt.QuestionVisits++;return $j}};return -1}
 $best=-1;$bestScore=0;$seen=0
 for($j=0;$j -lt $Probes.Length;$j++){
  if($Used[$j]){continue};$Receipt.QuestionVisits++;$seen++
  $groups=[Collections.Generic.Dictionary[string,int]]::new([StringComparer]::Ordinal)
  $score=0;$count=0
  foreach($k in $Remaining){$v=$Probes[$j].Forecast[$k];$Receipt.ForecastReads++;$Receipt.ScoreVisits++
   $prior=0;if($groups.TryGetValue($v,[ref]$prior)){$groups[$v]=$prior+1}else{$groups.Add($v,1)}
   $score += $count-$prior;$count++
  }
  if($score -gt $bestScore){$best=$j;$bestScore=$score}
  if($seen -ge $Scan){break}
 }
 if($best -ge 0){return $best}
 # A bounded window containing no split does not establish global equivalence.
 # Sequential fallback deliberately measures a non-discriminating probe: may reveal out-of-family evidence.
 if($Scan -ne [int]::MaxValue){for($j=0;$j -lt $Probes.Length;$j++){if(!$Used[$j]){$Receipt.QuestionVisits++;return $j}}}
 return -1
}
# A separate adversarial inquiry after apparent resolution. Select from public bearing
# coordinates only. This does not know whether the target will contradict the candidate.
function Select-Challenge([InquiryProbe[]]$Probes,[bool[]]$Used,[string]$Challenge,[InquiryReceipt]$Receipt){
 if($Challenge -eq 'None'){return -1}
 $best=-1;$bestScore=-1.0
 for($j=0;$j -lt $Probes.Length;$j++){
  if($Used[$j]){continue};$Receipt.QuestionVisits++
  if($Challenge -eq 'First'){return $j}
  $score=[double]::PositiveInfinity
  for($i=0;$i -lt $Probes.Length;$i++){
   if(!$Used[$i]){continue};$d=0.0
   for($k=0;$k -lt $Probes[$j].Bearing.Length;$k++){$a=$Probes[$j].Bearing[$k]-$Probes[$i].Bearing[$k];$d+=$a*$a;$Receipt.NoveltyProducts++}
   $score=[math]::Min($score,$d)
  }
  if($score -gt $bestScore){$best=$j;$bestScore=$score}
 }
 return $best
}
function Invoke-Inquiry([InquiryProbe[]]$Probes,[string[]]$Witness,[int]$CandidateCount,[int]$Scan,[string]$Challenge='None',[int]$MaxQuestions=64){
 if($CandidateCount -lt 1 -or $Probes.Length -ne $Witness.Length){throw 'Invalid inquiry dimensions'}
 $r=[InquiryReceipt]::new();$used=[bool[]]::new($Probes.Length);$alive=[int[]](0..($CandidateCount-1))
 # Witness array is passed ONLY to this execution supervisor; selectors receive forecasts/bearings.
 while($alive.Length -gt 1 -and $r.OracleReads -lt $MaxQuestions){
  $q=Select-InquiryQuestion $Probes $alive $used $Scan $r
  if($q -lt 0){break};$used[$q]=$true;$r.OracleReads++
  $next=[Collections.Generic.List[int]]::new()
  foreach($k in $alive){$r.ForecastReads++;$r.RefineChecks++;if($Probes[$q].Forecast[$k] -ceq $Witness[$q]){$next.Add($k)}}
  $r.Trace.Add("$($Probes[$q].Id):$($alive.Length)>$($next.Count)")
  $alive=$next.ToArray()
 }
 if($alive.Length -gt 0 -and $r.OracleReads -lt $MaxQuestions -and $Challenge -ne 'None'){
  $q=Select-Challenge $Probes $used $Challenge $r
  if($q -ge 0){$r.OracleReads++;$next=[Collections.Generic.List[int]]::new();foreach($k in $alive){$r.ForecastReads++;$r.RefineChecks++;if($Probes[$q].Forecast[$k] -ceq $Witness[$q]){$next.Add($k)}};$r.Trace.Add("challenge/$($Probes[$q].Id):$($alive.Length)>$($next.Count)");$alive=$next.ToArray()}
 }
 $r.Remaining=$alive;$r.Status=if($alive.Length -eq 0){'Contradiction'}elseif($alive.Length -eq 1){'Singleton'}else{'Unresolved'}
 return $r
}
