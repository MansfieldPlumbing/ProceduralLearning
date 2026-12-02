# Research bootstrap: PSC owns structural inquiry and operational lifetime.
enum LexOperation { Declaration; Call; MemberAccess; Index; CilMethod; CilOp; Manual }
class LexManualHit {
    [string] $ArtifactPath
    [string] $ArtifactSha256
    [int] $Line
    [string] $Text
}
class LexAnswer {
    [uint64] $Handle
    [LexOperation] $Operation
    [string] $Term
    [object[]] $Evidence
    [object] $Coverage
    [bool] $Complete
    [string] $Status
    [string[]] $Diagnostics
}
class LexSession {
    [string] $Compiler
    [object] $Space
    [uint64] $Owner
    [bool] $OwnSpace
    [bool] $Closed
    [object] $OperationAxis
    [Collections.Generic.List[uint64]] $Curriculum = [Collections.Generic.List[uint64]]::new()
}
function Open-Lex {
    param([Parameter(Mandatory)][string] $Compiler, [Parameter(Mandatory)][string] $RuntimeDirectory,
          [object] $Space, [uint64] $Owner)
    $ErrorActionPreference = 'Stop'
    foreach ($name in 'HandleTable','DiscoveryMechanisms') {
        $path = [IO.Path]::GetFullPath((Join-Path $RuntimeDirectory "$name.dll"))
        $assembly = [Reflection.Assembly]::LoadFrom($path)
        if ($assembly.Location -cne $path) { throw 'Conflicting runtime assembly already loaded.' }
    }
    $session = [LexSession]::new()
    $session.Compiler = [IO.Path]::GetFullPath($Compiler)
    if (![IO.File]::Exists($session.Compiler)) { throw 'Compiler unavailable.' }
    $session.OwnSpace = $null -eq $Space
    if ($session.OwnSpace) {
        if ($Owner -ne 0) { throw 'Owner requires an existing table.' }
        $Space = [HandleTable]::Create(6)
    }
    $session.Space = $Space
    $session.OperationAxis = [InquiryAxis]::new()
    $session.OperationAxis.Name = 'Observed query operation'
    $session.OperationAxis.SemanticMember = [LexAnswer].GetProperty('Operation')
    $session.Owner = [HandleTable]::Register($Space,$Owner,[object]::new(),[object],$null)
    return $session
}
function Close-Lex {
    param([Parameter(Mandatory)][LexSession] $Session)
    if (!$Session.Closed) {
        $Session.Closed = $true
        [void][HandleTable]::Revoke($Session.Space,$Session.Owner)
        [HandleCollector]::Collect($Session.Space)
        if ($Session.OwnSpace) { [HandleTable]::Shutdown($Session.Space) }
    }
}
function Find-Lex {
    param([Parameter(Mandatory)][LexSession] $Session, [Parameter(Mandatory)][LexOperation] $Operation,
          [Parameter(Mandatory)][string[]] $Path, [Parameter(Mandatory)][string] $Term,
          [string] $Owner = '', [string] $Literal = '', [ValidateRange(1,100000)][int] $Take = 256)
    $ErrorActionPreference = 'Stop'
    if ($Session.Closed -or [string]::IsNullOrWhiteSpace($Term)) { throw 'Closed session or empty term.' }
    $answer = [LexAnswer]::new()
    $answer.Operation = $Operation; $answer.Term = $Term
    $hits = [Collections.Generic.List[object]]::new()
    $diagnostics = [Collections.Generic.List[string]]::new()
    if ($Operation -eq [LexOperation]::Manual) {
        if ($Owner -or $Literal) { throw 'Manual inquiry accepts only a literal term.' }
        $limited = $false
        foreach ($file in $Path) {
            try {
                $full = [IO.Path]::GetFullPath($file)
                if ([IO.Path]::GetExtension($full).ToLowerInvariant() -notin '.md','.txt','.rst') { throw 'Only explicit UTF-8 text manuals are admitted.' }
                $bytes = [IO.File]::ReadAllBytes($full)
                $digest = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes))
                $reader = [IO.StringReader]::new([Text.UTF8Encoding]::new($false,$true).GetString($bytes))
                try {
                    $number = 0
                    while ($null -ne ($line = $reader.ReadLine())) {
                        $number++
                        if (!$line.Contains($Term,[StringComparison]::OrdinalIgnoreCase)) { continue }
                        if ($hits.Count -eq $Take) { $limited = $true; break }
                        $hit = [LexManualHit]::new()
                        $hit.ArtifactPath = $full; $hit.ArtifactSha256 = $digest; $hit.Line = $number; $hit.Text = $line
                        $hits.Add($hit)
                    }
                } finally { $reader.Dispose() }
                if ($limited) { break }
            } catch { $diagnostics.Add($file + ': ' + $_.Exception.Message) }
        }
        $answer.Complete = !$limited -and $diagnostics.Count -eq 0
    } else {
        $cursor = & $Session.Compiler -Mode Query -QueryPath $Path -QueryKind ([string]$Operation) -QueryName $Term -QueryOwner $Owner -QueryLiteral $Literal -QueryTake $Take -QuerySpace $Session.Space -QueryOwnerHandle $Session.Owner
        try {
            do {
                $window = $cursor.Pull(256)
                foreach ($hit in $window) { $hits.Add($hit) }
                $coverage = $cursor.Coverage()
            } while (!$coverage.Exhausted -and !$coverage.StoppedByLimit)
            $answer.Coverage = $coverage
            $diagnostics.AddRange([string[]]$coverage.Diagnostics)
            $answer.Complete = $coverage.Exhausted -and !$coverage.ParseFailures -and !$coverage.ReadFailures -and !$coverage.UnexaminedDynamic
        } finally { $cursor.Dispose() }
    }
    $answer.Evidence = $hits.ToArray(); $answer.Diagnostics = $diagnostics.ToArray()
    $answer.Status = if ($hits.Count) { 'Found' } elseif ($answer.Complete) { 'NotFoundWithinScope' } else { 'Unknown' }
    $answer.Handle = [HandleTable]::Register($Session.Space,$Session.Owner,$answer,[LexAnswer],$null)
    return $answer
}
function Get-LexWords([string] $Utterance) {
    return $Utterance.ToLowerInvariant().Split([char[]]@(32,9,13,10,46,44,63,33,59,58),[StringSplitOptions]::RemoveEmptyEntries)
}
function Teach-Lex {
    param([Parameter(Mandatory)][LexSession] $Session, [Parameter(Mandatory)][string] $Utterance,
          [Parameter(Mandatory)][uint64] $AnswerHandle)
    $ErrorActionPreference = 'Stop'
    if ($Session.Closed -or [string]::IsNullOrWhiteSpace($Utterance)) { throw 'Closed session or empty utterance.' }
    $lease = [HandleTable]::Open($Session.Space,$AnswerHandle,[LexAnswer])
    try {
        $answer = [LexAnswer]$lease.Value
        if (!$answer.Complete -or $answer.Evidence.Length -eq 0) { throw 'Teaching requires a complete positive observation.' }
        $reading = [InquiryReading]::new(); $reading.Axis = $Session.OperationAxis
        $reading.Observation = $answer; $reading.Coordinate = $AnswerHandle; $reading.Value = [int]$answer.Operation
        $case = [InquiryCase]::new(); $case.Referent = $answer; $case.Context = $Utterance
        $case.Readings = [InquiryReading[]]@($reading)
        $handle = [HandleTable]::Register($Session.Space,$Session.Owner,$case,[InquiryCase],$null)
        try { [void][HandleTable]::Retain($Session.Space,$handle,$AnswerHandle,[LexAnswer]); $Session.Curriculum.Add($handle) }
        catch { [void][HandleTable]::Revoke($Session.Space,$handle); throw }
    } finally { [HandleTable]::Close($Session.Space,$lease) }
}
function Ask-Lex {
    param([Parameter(Mandatory)][LexSession] $Session, [Parameter(Mandatory)][string] $Question,
          [Parameter(Mandatory)][string[]] $Path, [Parameter(Mandatory)][string] $Term,
          [ValidateRange(1,100000)][int] $Take = 256)
    $ErrorActionPreference = 'Stop'
    if ($Session.Closed) { throw 'Closed session.' }
    $nominations = [Collections.Generic.HashSet[LexOperation]]::new()
    foreach ($word in (Get-LexWords $Question)) {
        $phrases = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        $operations = [Collections.Generic.HashSet[LexOperation]]::new()
        foreach ($handle in $Session.Curriculum) {
            $lease = [HandleTable]::Open($Session.Space,$handle,[InquiryCase])
            try {
                $case = [InquiryCase]$lease.Value
                $phrase = [string]$case.Context
                if ($word -notin (Get-LexWords $phrase)) { continue }
                $reading = [InquiryCase]::Find($case,$Session.OperationAxis)
                if ($null -eq $reading) { throw 'Missing original operation axis.' }
                [void]$phrases.Add($phrase); [void]$operations.Add([LexOperation][int]$reading.Value)
            } finally { [HandleTable]::Close($Session.Space,$lease) }
        }
        if ($phrases.Count -ge 2 -and $operations.Count -eq 1) {
            foreach ($operation in $operations) { [void]$nominations.Add($operation) }
        }
    }
    if ($nominations.Count -ne 1) { throw 'Unresolved or conflicting lexical operation; no query executed.' }
    foreach ($operation in $nominations) { return Find-Lex -Session $Session -Operation $operation -Path $Path -Term $Term -Take $Take }
}
Export-ModuleMember -Function Open-Lex,Close-Lex,Find-Lex,Teach-Lex,Ask-Lex
