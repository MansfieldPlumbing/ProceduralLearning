$ErrorActionPreference='Stop'
. "$PSScriptRoot/PSPerception/Representation.ps1"
. "$PSScriptRoot/PSPerception/Proposal.ps1"
. "$PSScriptRoot/PSPerception/Store.ps1"
. "$PSScriptRoot/PSPerception/Analogy.ps1"
# Role renaming only: use the independently measured candidate edges, not entity labels.
$source=@([pscustomobject]@{Relation='offset:-8';From='slot1';To='slot0'})
foreach($target in @('slot1','slot2')) {
    $r=Find-PerceptRoleBinding $source @([pscustomobject]@{Relation='offset:-8';From=$target;To='slot0'})
    "target=$target status=$($r.Status) binding=$($r.Bindings[0]['slot1']) equivalence=$($r.RelationEquivalence)"
}
$both=@([pscustomobject]@{Relation='offset:-8';From='slot1';To='slot0'},[pscustomobject]@{Relation='offset:-8';From='slot2';To='slot1'})
$r=Find-PerceptRoleBinding $source $both
"multiple-candidate graph status=$($r.Status)"
