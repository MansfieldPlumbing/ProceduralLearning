Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
. "$PSScriptRoot/Reader.ps1"
# Serialization controls only. Not emulator observations or a developmental corpus.
$dir=Join-Path $PSScriptRoot 'format-controls'
$null=New-Item -ItemType Directory -Path $dir -Force
function New-FormatControl([string]$Name,[int]$Count,[int]$SourceLength,[int]$SourceWritten,[int]$Trailing) {
    $path=Join-Path $dir $Name
    $stream=[IO.File]::Create($path); $w=[IO.BinaryWriter]::new($stream)
    try {
        $w.Write([byte[]]@(0x50,0x53,0x4e,0x31));$w.Write($Count)
        if($Count -gt 0){
            $w.Write([int]150);$w.Write([long]1234567890123);$w.Write([long]9876543210)
            foreach($v in [int[]]@(1,2,3,4,0x8000)){$w.Write($v)}
            $w.Write([byte[]]@(0x80,0x18,0x40,4,5));$w.Write([ushort]0x2345);$w.Write([byte[]]@(7,0x80,0))
            foreach($n in @(2048,256,4096,32,61440)){
                $a=[byte[]]::new($n);$a[0]=17;$a[$n-1]=23;$w.Write($a)
            }
            $w.Write($SourceLength)
            for($j=0;$j -lt $SourceWritten;$j++){$w.Write([int](0x20000000 -bor (($j%64) -shl 8) -bor 17))}
        }
        if($Trailing -gt 0){$w.Write([byte[]]::new($Trailing))}
    } finally {$w.Dispose()}
    $path
}
$good=New-FormatControl 'valid.bin' 1 61440 61440 0
$o=@(Read-PsnesObservations $good)
if($o.Count -ne 1 -or $o[0].GetType() -ne [NesObservation] -or $o[0].FrameIndex -ne 150 -or $o[0].TotalDots -ne 1234567890123 -or $o[0].TotalCycles -ne 9876543210 -or $o[0].PC -ne 0x8000 -or $o[0].VramAddr -ne 0x2345 -or $o[0].PixelSource.Length -ne 61440 -or $o[0].PixelSource[-1] -ne 0x20003f11){throw 'Valid control mismatch'}
foreach($n in @('Ram','Oam','Vram','Palette','Pixels')){if($o[0].$n[0] -ne 17 -or $o[0].$n[-1] -ne 23){throw "Buffer mismatch $n"}}
"valid typed record=PASS; bytes=$((Get-Item $good).Length)"
foreach($case in @(
    @{Name='trailing';Len=61440;Written=61440;Trailing=1},
    @{Name='negative-provenance-length';Len=-1;Written=0;Trailing=0},
    @{Name='one-pixel-provenance';Len=1;Written=1;Trailing=0},
    @{Name='truncated-provenance';Len=61440;Written=61439;Trailing=0}
)){
    $path=New-FormatControl ($case.Name+'.bin') 1 $case.Len $case.Written $case.Trailing
    try{$r=@(Read-PsnesObservations $path);"$($case.Name): ACCEPTED count=$($r.Count) source-length=$(if ($null -eq $r[0].PixelSource) { "null" } else { $r[0].PixelSource.Length }) bytes=$((Get-Item $path).Length)"}catch{"$($case.Name): REJECTED $($_.Exception.GetType().Name)"}
}
