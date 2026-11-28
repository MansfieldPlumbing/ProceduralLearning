#requires -Version 7.7
param([string]$Root,[string]$Source,[switch]$Candidate)
$ErrorActionPreference='Stop'
if($Candidate){. (Join-Path $Root 'Invoke-Student.ps1') -Operation Library -LinguisticOnly}else{. (Join-Path $Root 'Invoke-Student.ps1') -Operation Library}
$text=[IO.File]::ReadAllText($Source);$start=$text.IndexOf('  Alice was beginning',[StringComparison]::Ordinal)
if($start -lt 0){throw 'Missing original passage anchor'}
$paragraphs=$text.Substring($start).Split("`n`n",[StringSplitOptions]::RemoveEmptyEntries);$count=0;$total=0;$resolved=0;$edges=0;$parity=0;$errors=0;$elapsed=[Collections.Generic.List[double]]::new()
"source_sha256=$((Get-FileHash -LiteralPath $Source).Hash)"
foreach($p in $paragraphs){
    if([string]::IsNullOrWhiteSpace($p)){continue};$count++;if($count -gt 10){break}
    try{
        $sw=[Diagnostics.Stopwatch]::StartNew();$c=Get-StudentComposition $p;$a=New-StudentLinguisticAttention $c;$ms=$sw.Elapsed.TotalMilliseconds
        try{
            $r=[CoreDriver]::Run($p);$same=[Linq.Enumerable]::SequenceEqual[int]($r.SymbolIds,$c.Pronunciation.SymbolIds);if($same){$parity++}
            $total+=$c.Operands.Count;$resolved+=$c.FiniteClauses.Count;$edges+=$a.Syntax.Count;$elapsed.Add($ms)
            $spanStatus=if($Candidate){$c.Spans.Status -join ','}else{'baseline'}
            "paragraph=$count operands=$($c.Operands.Count) phones=$($c.Pronunciation.SymbolIds.Count) complete=$($c.Pronunciation.Complete) symbolParity=$same finite=$($c.FiniteClauses.Count) syntax=$($a.Syntax.Count) spans=$spanStatus ms=$ms"
            if($Candidate){
                foreach($b in $c.TokenBindings){if($b.Status -eq 'Bound' -and ![object]::ReferenceEquals($b.Operand,$c.Operands[$b.Token.Identity])){throw 'Binding identity changed'}}
            }
        }finally{$a.Dispose()}
    }catch{$errors++;"paragraph=$count ERROR $($_.Exception.Message)"}
}
"TOTAL operands=$total finite=$resolved syntax=$edges symbolParity=$parity/10 errors=$errors"
