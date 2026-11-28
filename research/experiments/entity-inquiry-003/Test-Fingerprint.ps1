param([string]$Core)
$ErrorActionPreference = 'Stop'
. $Core
$blank = [byte[]]::new(61440)
$uniform = [byte[]]::new(61440)
[Array]::Fill[byte]($uniform, 23)
$two = [byte[]]::new(61440)
$two[0] = 1; $two[64] = 1
$stripe = [byte[]]::new(61440)
for ([int]$i=0;$i -lt $stripe.Length;$i++) { $stripe[$i] = [byte]($i % 64) }
foreach ($buffer in @($blank,$uniform,$two,$stripe)) {
    [int]$nonzero=0; $colors=[Collections.Generic.HashSet[byte]]::new()
    foreach($v in $buffer) { if($v -ne 0){$nonzero++}; $null=$colors.Add($v) }
    'nonzero={0} colors={1} checksum={2:X16} SHA256={3}' -f $nonzero,$colors.Count,[PsnesBench]::Checksum($buffer),[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($buffer))
}
if ([PsnesBench]::Checksum($blank) -ne [PsnesBench]::Checksum($uniform) -or [PsnesBench]::Checksum($blank) -ne [PsnesBench]::Checksum($two) -or [PsnesBench]::Checksum($blank) -ne [PsnesBench]::Checksum($stripe)) { throw 'Expected collision absent' }
