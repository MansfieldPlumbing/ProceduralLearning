param([Parameter(Mandatory)][string]$Prior,[Parameter(Mandatory)][string]$Expectations)
$ErrorActionPreference='Stop'
. (Join-Path $Prior 'Invoke-StudentPerceptHunt.ps1') -Library
class RenderWitness {
    [byte[]]$Oam
    [byte[]]$Pixels
    [byte[]]$Pattern
    [byte[]]$Palette
    [byte[]]$Vram
    [byte[]]$Ram
    [int]$Ordinal
}
. $Expectations
$b = & (Join-Path $Prior 'Rejected.ps1')
[HuntPattern]$p = $b[0][0]
if ($p.Current.Reliance -ne [HuntReliance]::Insufficient) { throw 'Unexpected admission' }
$id=$p.Identity.ToString('D')
foreach ($c in $p.Current.Evidence) {
    $inputReading=$c.Find($p.InputAxis); $actualReading=$c.Find($p.OutputAxis)
    $predicted=$p.Evaluate($inputReading.Value)
    $claim=[pscustomobject]@{Id=$id;DependsOn=[string[]]@();Relation=$id;From=$p.InputAxis.Identity.ToString('D');To=$p.OutputAxis.Identity.ToString('D');OriginalPattern=$p;OriginalCase=$c}
    $e=New-PerceptExpectation -Specimen $c.Block.Identity -RepresentationId $id -PredictedOutcome ($predicted.ToString([Globalization.CultureInfo]::InvariantCulture)) -ActiveAssumptions @($id) -Justifications @($claim)
    $surprise=Measure-PerceptSurprise $e ($actualReading.Value.ToString([Globalization.CultureInfo]::InvariantCulture))
    $a=Get-SurpriseAttribution $surprise
    'case={0} predicted={1} actual={2} mismatch={3} implicated={4} edges={5} typedPatternRetained={6} typedCaseRetained={7} causal={8}' -f $c.Block.Identity,$predicted,$actualReading.Value,$surprise.Mismatch,$a.ImplicatedAssumptions.Count,$a.Pattern.Count,($null -ne $e.Justifications[$id].PSObject.Properties['OriginalPattern']),($null -ne $e.Justifications[$id].PSObject.Properties['OriginalCase']),$a.CausalResponsibility
    if ($surprise.Mismatch -and ($a.Pattern.Count -ne 1 -or $a.Pattern[0].Relation -ne $id)) { throw 'Derived attribution failed' }
}
'pattern={0} reliance={1} discovery={2} reveries={3}' -f $id,$p.Current.Reliance,$p.Discovery.Count,$b[1].Count
