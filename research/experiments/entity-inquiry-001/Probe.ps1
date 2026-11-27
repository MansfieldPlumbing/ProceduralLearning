param([string]$Core = "$PSScriptRoot/PSNES.ps1",[string]$Hunt = "$PSScriptRoot/Invoke-StudentPerceptHunt.ps1",[switch]$Restore)
$ErrorActionPreference = 'Stop'
. $Core
. $Hunt -Library
class RenderWitness {
    [byte[]]$Oam
    [byte[]]$Pixels
    [byte[]]$Pattern
    [byte[]]$Palette
    [byte[]]$Vram
    [byte[]]$Ram
    [int]$Ordinal
}
if ($Restore) {
    $b = & (Join-Path $PSScriptRoot "Rejected.ps1"); $p=$b[0][0]
    if (!$p.InputAxis.SemanticMember -or !$p.OutputAxis.SemanticMember -or $p.Current.Reliance -ne [HuntReliance]::Insufficient -or $b[1].Count -ne 1) { throw "Restoration integrity failed" }
    "restored=$($p.Identity) state=$($p.Current.Reliance) discoveries=$($p.Discovery.Count) history=$($p.History.Count) reveries=$($b[1].Count) lowered=$($p.LoweredReady)"
    "restored evaluator=$($p.Evaluate(123)); sourceHandle=$($p.Discovery[0].Referent.GetType().Name)"
    return
}
function New-Witness([int]$ordinal,[int[]]$x,[int[]]$tiles) {
    $n = [Nes]::new()
    $n.Rom.PrgRom = [byte[]]::new(32768)
    $n.Rom.ChrRom = [byte[]]::new(8192)
    $n.Rom.ChrRam = $true; $n.Rom.IsValid = $true
    $n.Ppu.Mask = 0x14; $n.Ppu.Palette[17] = 17; $n.Ppu.Palette[18] = 18
    [Array]::Fill[byte]($n.Ppu.Oam,255)
    for($t=1;$t -le 6;$t++) { for($row=0;$row -lt 8;$row++){ $n.Rom.ChrRom[16*$t+$row]=[byte](255-$t); $n.Rom.ChrRom[16*$t+8+$row]=[byte]$t } }
    $n.Ppu.WriteRegister(0x2003,0)
    for($i=0;$i -lt $x.Length;$i++) {
        $n.Ppu.WriteRegister(0x2004,40); $n.Ppu.WriteRegister(0x2004,[byte]$tiles[$i]); $n.Ppu.WriteRegister(0x2004,0); $n.Ppu.WriteRegister(0x2004,[byte]$x[$i])
    }
    $n.Ppu.RenderFrame()
    $w = [RenderWitness]::new(); $w.Ordinal=$ordinal; $w.Oam=$n.Ppu.Oam.Clone(); $w.Pixels=$n.Ppu.Pixels.Clone(); $w.Pattern=$n.Rom.ChrRom.Clone(); $w.Palette=$n.Ppu.Palette.Clone(); $w.Vram=$n.Ppu.Vram.Clone(); $w.Ram=$n.Memory.Ram.Clone()
    return $w
}
$axes = for($slot=0;$slot -lt 3;$slot++) { $a=[HuntAxis]::new(); $a.Name="OAM[$slot].X"; $a.SemanticMember=[RenderWitness].GetProperty('Oam'); $a.Units='pixel'; $a }
$family=[object]::new(); $context=[object]::new()
function New-Case($w,[bool]$discovery,[int]$inputIndex=0) {
    $c=[HuntCase]::new(); $b=[HuntBlock]::new(); $r=[HuntOrigin]::new(); $r.Source=$w; $r.EvidenceFamily=$family; $b.Owner=$w; $b.Identity="fixture/$($w.Ordinal)"; $b.Roots=@($r); $c.Block=$b; $c.Context=$context
    $c.Referent=if($discovery){$w}else{[HuntPredictiveScalar]::new($w.Oam[4*$inputIndex+3])}
    $c.Readings=@(for($i=0;$i -lt 3;$i++) { $v=[HuntReading]::new(); $v.Axis=$axes[$i]; $v.Observation=$w; $v.Coordinate=4*$i+3; $v.Value=$w.Oam[4*$i+3]; $v }); return $c
}
$discovery=@((New-Witness 1 @(20,28,130) @(1,2,5)),(New-Witness 2 @(38,46,72) @(3,4,5)),(New-Witness 3 @(65,73,180) @(1,2,6)),(New-Witness 4 @(90,98,110) @(3,4,5)))
$cases=@(foreach($w in $discovery){New-Case $w $true})
$s=[HuntSession]::new()
$patterns=@(Find-HuntPattern -Session $s -Discovery $cases -Inputs $axes -Outputs $axes -Tolerance 0.01)
$exact=@(foreach($p in $patterns){$ok=$true;foreach($c in $cases){if([Math]::Abs($p.Evaluate($c.Find($p.InputAxis).Value)-$c.Find($p.OutputAxis).Value) -gt $p.Tolerance){$ok=$false}};if($ok){$p}})
"candidates=$($patterns.Count) exact_discovery=$($exact.Count)"
foreach($p in $exact){"relation=$($p.InputAxis.Name) -> $($p.OutputAxis.Name) slope=$($p.Slope) offset=$($p.Offset)"}
$p=$exact[0]; $ix=[Array]::IndexOf($axes,$p.InputAxis); $ox=[Array]::IndexOf($axes,$p.OutputAxis)
$fixed=New-Witness 5 @(115,123,60) @(4,3,6)
$reassigned=New-Witness 6 @(142,60,150) @(1,5,2)
$h=@((New-Case $fixed $false $ix),(New-Case $reassigned $false $ix))
# Preserve complete witnesses for audit; only isolated scalar is available to prediction.
$inputs=@(foreach($c in $h){New-HuntInput $c $p.OutputAxis $p.InputAxis})
$review=Start-HuntJudgment $s @($p) $inputs
$judged=@(Complete-HuntJudgment $review $h)[0]
foreach($o in $review.Trials[0].Outcomes){"trial=$($o.Prediction.Input.Block.Identity) expected=$($o.Prediction.Expected) actual=$($o.Actual.Value) error=$($o.Error)"}
"reliance=$($judged.Current.Reliance) families=$($judged.Current.OriginFamilies) outside=$($judged.Current.OutsideBound) reveries=$($s.Reveries.Count)"
foreach($w in @($discovery)+@($fixed,$reassigned)){ $count=0;foreach($v in $w.Pixels){if($v -ne 0){$count++}};"render=$($w.Ordinal) nonzero=$count oam=$([Convert]::ToHexString($w.Oam[0..11]))" }
# The learned offset is a relation, not a slot-independent identity. Enumerate all
# current source coordinates satisfying it, without choosing a winner.
$ambiguity=New-Witness 7 @(100,108,116) @(1,2,5)
foreach($w in @($fixed,$reassigned,$ambiguity)) {
    $pairs=[Collections.Generic.List[string]]::new()
    for($i=0;$i -lt 3;$i++){for($j=0;$j -lt 3;$j++){if($i -ne $j -and [Math]::Abs($p.Evaluate($w.Oam[4*$i+3])-$w.Oam[4*$j+3]) -le $p.Tolerance){$pairs.Add("$i->$j")}}}
    "offset-only frame=$($w.Ordinal) candidates=$($pairs -join ',') count=$($pairs.Count)"
}
$checkpoint=Join-Path $PSScriptRoot 'Rejected.ps1'
[IO.File]::WriteAllText($checkpoint,(Export-HuntPsnlScript $s))
"checkpoint=$($p.Identity) bytes=$((Get-Item $checkpoint).Length)"
$writer=[IO.BinaryWriter]::new([IO.File]::Create((Join-Path $PSScriptRoot 'Witnesses.bin')))
try { $writer.Write('PSNES-RenderWitness/1');$writer.Write(7); foreach($w in @($discovery)+@($fixed,$reassigned,$ambiguity)){ $writer.Write($w.Ordinal); foreach($buffer in @($w.Oam,$w.Pixels,$w.Pattern,$w.Palette,$w.Vram,$w.Ram)){ $writer.Write($buffer.Length);$writer.Write([byte[]]$buffer) } } } finally {$writer.Dispose()}
