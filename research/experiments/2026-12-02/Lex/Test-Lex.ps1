param([string]$PscRoot)
$ErrorActionPreference='Stop'
Import-Module "$PSScriptRoot/Lex.psm1" -Force
$s=Open-Lex -Compiler "$PscRoot/PSC.ps1" -RuntimeDirectory "$PscRoot/runtime"
$checks=0
function Check([bool]$ok,[string]$label){if(!$ok){throw "FAIL $label"};$script:checks++;Write-Host "PASS $label"}
try {
    $source="$PscRoot/PSC.ps1"; $manual="$PscRoot/README.md"
    $d=Find-Lex $s Declaration $source HandleTable
    Check ($d.Complete -and $d.Evidence.Count -eq 1 -and $d.Evidence[0].Name -ceq 'HandleTable') 'real PSC declaration'
    Check ($d.Evidence[0].ArtifactSha256 -eq (Get-FileHash $source).Hash -and $d.Evidence[0].Target.Extent.StartLineNumber -eq $d.Evidence[0].Line) 'original source identity and extent'
    $m=Find-Lex $s Manual $manual 'NativeCil'
    Check ($m.Complete -and $m.Evidence.Count -gt 0) 'real manual literal'
    Check ($m.Evidence[0].Text -ceq [IO.File]::ReadAllLines($manual)[$m.Evidence[0].Line-1] -and $m.Evidence[0].ArtifactSha256 -eq (Get-FileHash $manual).Hash) 'manual line and hash parity'
    $refused=$false;try{Ask-Lex $s 'locate declaration' $source 'HandleCollector'}catch{$refused=$true};Check $refused 'no innate language binding'
    Teach-Lex $s 'locate declaration' $d.Handle
    Teach-Lex $s 'show declaration' $d.Handle
    Teach-Lex $s 'locate manual passage' $m.Handle
    Teach-Lex $s 'show manual passage' $m.Handle
    $new=Ask-Lex $s 'please inspect declaration' $source 'HandleCollector'
    Check ($new.Operation.ToString() -eq 'Declaration' -and $new.Evidence.Count -eq 1) 'held-out wording and referent'
    $newM=Ask-Lex $s 'please inspect manual' $manual 'HandleTable'
    Check ($newM.Operation.ToString() -eq 'Manual' -and $newM.Evidence.Count -gt 0) 'held-out manual query'
    foreach($question in 'locate','manual declaration','unknown phrase'){
        $refused=$false;try{Ask-Lex $s $question $source 'HandleTable'}catch{$refused=$true};Check $refused "refuse $question"
    }
    $none=Find-Lex $s Declaration $source 'NoSuchDeclarationLexWitness'
    Check ($none.Complete -and $none.Status -eq 'NotFoundWithinScope') 'complete negative'
    $bad=Find-Lex $s Manual $source 'HandleTable'
    Check (!$bad.Complete -and $bad.Status -eq 'Unknown') 'unsupported manual refuses completeness'
    $limited=Find-Lex $s Manual $manual 'PSC' -Take 1
    Check (!$limited.Complete -and $limited.Evidence.Count -eq 1) 'manual limit visible'
    $lease=[HandleTable]::Open($s.Space,$d.Handle,$d.GetType())
    Check ([object]::ReferenceEquals($lease.Value,$d)) 'actual HandleTable retains original answer'
    [HandleTable]::Close($s.Space,$lease)
    Close-Lex $s
    Check ([HandleTable]::State($s.Space,$d.Handle).ToString() -eq 'Stale') 'session withdraws retained evidence'
    Write-Host "CHECKS $checks"
}finally{Close-Lex $s}
