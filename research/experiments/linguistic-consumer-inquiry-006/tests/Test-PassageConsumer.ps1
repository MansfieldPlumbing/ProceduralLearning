#requires -Version 7.7
param([string]$Root=(Join-Path $PSScriptRoot '../Student'),[string]$CheckpointPath)
$ErrorActionPreference='Stop'
. (Join-Path $Root 'Invoke-Student.ps1') -Operation Library
function Assert([bool]$condition,[string]$what){if(!$condition){throw $what};"PASS $what"}
function Test-References([StudentComposition]$c){
    foreach($o in $c.Operands){if(![object]::ReferenceEquals($o.Source,$c.SourceEngine.Occurrences[$o.Identity])){throw 'Original occurrence identity lost'}}
    $bound=0;$unbound=0;$symbols=[Collections.Generic.HashSet[int]]::new()
    foreach($b in $c.TokenBindings){
        $t=$b.Token
        if($b.HasEmission -and ($t.EmissionStart -lt 0 -or $t.EmissionEnd -lt $t.EmissionStart -or $t.EmissionEnd -gt $c.Pronunciation.SymbolIds.Length)){throw 'Invalid emission range'}
        if($b.Status -eq 'Bound'){
            if(![object]::ReferenceEquals($b.Operand,$c.Operands[$t.Identity]) -or $b.Operand.Start -ne $t.SourceStart -or $b.Operand.End -ne $t.SourceEnd){throw 'Incorrect occurrence binding'}
            $bound++
            if($b.HasEmission){for($i=$t.EmissionStart;$i -lt $t.EmissionEnd;$i++){if(!$symbols.Add($i)){throw 'Overlapping bound emissions'}}}
        }else{$unbound++}
    }
    $base=[CoreEngine]::new();$base.Polish=$true;$base.Scan($c.Text);$r=$base.Result($c.Text)
    Assert ([Linq.Enumerable]::SequenceEqual[int]($r.SymbolIds,$c.Pronunciation.SymbolIds) -and $r.KokoroPhones -ceq $c.Pronunciation.KokoroPhones) 'Unchanged production phonemizer output'
    "BINDINGS bound=$bound unbound=$unbound covered=$($symbols.Count)/$($c.Pronunciation.SymbolIds.Length)"
}
$sw=[Diagnostics.Stopwatch]::StartNew()
$c=Get-StudentComposition 'The dog chased the cat. She did not buy the red book.'
"COLD composition_ms=$($sw.Elapsed.TotalMilliseconds)"
Assert ($c.Spans.Count -eq 2 -and $c.FiniteClauses.Count -eq 2) 'Two sentences realize separately'
Assert ($c.FiniteClauses[0].Predicate.Text -ceq 'chased' -and $c.FiniteClauses[1].Predicate.Text -ceq 'buy') 'Both predicates retained'
Assert ($c.Spans[0].Limit -eq $c.Spans[1].First -and $c.Spans[1].Limit -eq $c.Operands.Length) 'Span ranges contiguous and exhaustive'
Test-References $c
$a=New-StudentLinguisticAttention $c
$first=$c.FiniteClauses[0];$second=$c.FiniteClauses[1]
$edges=$a.Attend($first.Object.Head)
Assert ($edges.Count -gt 0 -and @($edges|Where-Object {!([object]::ReferenceEquals($_.Scope,$first))}).Count -eq 0) 'First sentence focus does not cross into second'
$before=$a.Focus;$old=$a.Alternatives[0]
$edges=$a.Attend($second.Object.Head)
Assert ($edges.Count -gt 0 -and [object]::ReferenceEquals($a.Focus.Scope,$second) -and @($edges|Where-Object Kind -eq NegationScope).Count -eq 1 -and !$old.DependenciesCurrent()) 'Second sentence focus selects local negation and withdraws prior focus'
Assert ($a.Unmarked().Count -gt 0 -and $null -eq $a.Focus) 'Unmarked text does not invent focus'
$a.Dispose()
$c=Get-StudentComposition 'The dog chased the cat. The dog chased the dog.'
$dogs=@($c.Operands|Where-Object Text -ceq 'dog');$a=New-StudentLinguisticAttention $c
Assert ($dogs.Count -eq 3 -and ![object]::ReferenceEquals($dogs[0],$dogs[1]) -and ![object]::ReferenceEquals($dogs[1],$dogs[2])) 'Repeated lexical forms retain distinct occurrences'
foreach($o in $dogs){[void]$a.Attend($o);Assert ([object]::ReferenceEquals($a.Focus.Source,$o)) "Exact focus occurrence $($o.Identity)"};$a.Dispose()
$c=Get-StudentComposition 'The dog chased the cat. What a wonderful surprise! She bought the book.'
"MIXED statuses=$($c.Spans.Status -join ',') finite=$($c.FiniteClauses.Count)"
Assert ($c.Spans.Count -eq 3 -and $c.Spans[0].Status -eq 'Resolved' -and $c.Spans[2].Status -eq 'Resolved') 'Unsupported middle span does not poison its neighbors'
Test-References $c
$c=Get-StudentComposition 'The dog chased the cat. She bought the book and he sold the car.'
Assert (@($c.Relations|Where-Object {$_.LeftFirst -lt $c.Spans[1].First -or $_.RightLimit -gt $c.Spans[1].Limit}).Count -eq 0 -and $c.Relations.Count -gt 0) 'Coordination hypotheses remain inside their source span'
if($CheckpointPath){
    $session=[InquirySession]::new();$rules=@(Read-LinguisticSugarCheckpoint $session $CheckpointPath)
    $c=Get-StudentComposition 'The boy, a student, bought a book. They, fortunately, arrived.' -SugarRules $rules
    Assert ($c.Spans.Count -eq 2 -and $c.FiniteClauses.Count -eq 2 -and $c.Parentheticals.Count -eq 2) 'Qualified supplements realized in separate sentences'
    $a=New-StudentLinguisticAttention $c;$app=$c.Parentheticals[0];$disc=$c.Parentheticals[1];$appRule=$app.Qualification;$discRule=$disc.Qualification
    Assert ($null -ne $appRule -and $null -ne $discRule -and ![object]::ReferenceEquals($appRule,$discRule)) 'Separate actual qualification referents'
    [void]$a.Attend($app.Appositive.Head);$old=$a.Focus;$appRule.Revoke()
    Assert (!$old.DependenciesCurrent() -and $a.Attend($app.Appositive.Head).Count -eq 0) 'Apposition withdrawal reaches focus'
    Assert ($discRule.DependenciesCurrent() -and $a.Attend($disc.Marker).Count -gt 0 -and [object]::ReferenceEquals($a.Focus.Source,$disc.Marker)) 'Discourse marker remains available after unrelated revocation'
    Assert (@($a.Syntax|Where-Object {$_.Kind -eq [LinguisticRelationKind]::Subject -and $_.DependenciesCurrent()}).Count -eq 2) 'Both host subjects remain valid';$a.Dispose()
}
foreach($text in @('Dr. Smith bought the book. She left.','She paid $5. The dog ran.','The dog ran. the cat waited.','The man who bought the book left.','She bought the book and sold the car.')){
    $sw.Restart();$c=Get-StudentComposition $text;"DIAGNOSTIC text=$text spans=$($c.Spans.Count) status=$($c.Spans.Status -join ',') finite=$($c.FiniteClauses.Count) complete=$($c.Pronunciation.Complete) ms=$($sw.Elapsed.TotalMilliseconds)";Test-References $c
    if($text.StartsWith('Dr.')){Assert ($c.Spans.Count -eq 2 -and !$c.TokenBindings[1].HasEmission) 'Suppressed abbreviation stop stays within source span'}
    if($text -ceq 'The dog ran. the cat waited.'){Assert ($c.Spans.Count -eq 2 -and $c.FiniteClauses.Count -eq 2) 'Emitted stop separates lowercase sentence start'}
}
