# Student research checkpoint — 2026-12-01

This is a continuity receipt before the PSNL bootstrapping experiment, not a production admission or a new implementation. The project baseline inspected was c2d1873c7eb280bcc1f6c63ca8092422cd941306.

## Retained executable research

The complete 54-file source, test, compiled artifact and receipt checkpoint is committed in the standalone Git transfer bundle `Student-Research-20261201.bundle`, branch `student-research-20261201`, commit `457dcb8fbffb2d212cdb9e5d6621a55f4da957d7`.

Bundle SHA-256: `aec833c69a04bdf0753f39d6d5f44006a3d5dbd552e602ad40a7c3c36d0da519`. The bundle was generated and verified locally. Direct Git network transport was unavailable, so the complete transfer commit has not been pushed; this remote receipt does not imply the experiment files already exist in main. Retrieve the bundle from the December 1 research conversation.

To import into an existing clean ProceduralLearning checkout after downloading the bundle:

```powershell
git fetch /path/to/Student-Research-20261201.bundle refs/heads/student-research-20261201
git cherry-pick 457dcb8fbffb2d212cdb9e5d6621a55f4da957d7
```

The standalone root commit adds only the new research/experiments/2026-12-01 subtree. Inspect before pushing. All four original checkpoint per-file SHA-256 manifests passed before packaging.

| Original archive | SHA-256 |
|---|---|
| Student-Finite-Alternatives-20261201.tar.gz | d5a5501c9c2627a4ed81a4d82925e4b2fc20160d0a1443638f4a6bdffce8db76 |
| Student-PSNL-NL1-20261201.tar.gz | 7f55b4502e632f5ea03bb4a35011c18ca07ebc8083a54a4c861136ac551d0714 |
| Student-Causal-Curriculum-20261201.tar.gz | 65c4f1d07a9b15e4412def1bf4cdfc080e77b1fe97e3829b57cd97003eef62c3 |
| Student-Compositional-Acquisition-20261201.tar.gz | 88f747ecff2ac1079e4bef636469e0e09ac4ef9bf7ca908b34f691ce4a1e8b63 |

## Results retained

- Finite alternatives: top-level complete finite-clause alternatives are retained rather than prematurely selected. The new 23-check regression fails against the prior implementation and passes against the candidate; existing linguistic regressions pass. This is a parser correction, not acquired language competence.
- Semantic history: 26 checks, including 128 provider replacements with two recycled provider slots, stable original semantic member and occurrence identity, and unchanged historical narration. Uses PSC's actual compiled HandleTable and ScriptType from retained checkpoint 7949d6c. An earlier invalid narration of an unperformed act is reproduced and refused. NL1 projection is authored and process-local, not autonomous or durable acquisition.
- Causal curriculum: bounded conjunction inferred with two correct withheld predictions. A missing exclusive relationship exposes incorrect consensus; exploratory intervention exhausts the original explanations and permits abstention. Apple and car-wash probes reveal unresolved clauses.
- Compositional acquisition: 37 checks and 960 expression evaluation comparisons. Composition discovers an exclusive relation without supplying XOR as a primitive. PSC realizes both acquired procedures as 2048-byte assemblies. At the same eight-node search budget, the enumerated truth-function family grows from 120 to 170. The second target is outside the original family; the acquired callable enables it. Minimum-cost prospective scores improve from 1/2 to 2/2; all-supported policy initially retains disagreement. An additional discriminating observation rejects two alternatives. Fresh-process restore and missing-dependency refusal pass. The second assembly actually references the first; this is not a revocable ScriptType binding yet. Synthetic, authored bounded curriculum, not independent developmental admission.

The generated second operation is:

```powershell
class ComposedRelation {
 static [bool] Predict([int]$A,[int]$B,[int]$C) {
  return (($C -eq 1) -and [AcquiredRelation]::Predict($A,$B,$C))
 }
}
```

## Next gate: PSNL and inline runspace mutation

PSNL should ground natural-language expressions in executable PowerShell semantics. Existing When/Ergo, reconsideration, PSC and runspace mutation/lifetime facilities are the starting point. Do not replace them with a separate grammar or object manager. HandleTable is NT-inspired, combining VOM and Revoke prior art; stable semantic identity, operational realization and evidence retention are distinct.

Present paired descriptions and observable typed executions; start with assignment, quantities, comparisons and state transitions. Withhold unfamiliar linguistic combinations. Let the learner nominate a composition and qualify it against evidence; then admit it as an inline, scoped, live runspace mutation. Test invocation and subsequent acquisition in the same resident learner, without resetting the runspace. Include an independent held-out assessment, competing interpretations, refusal of unsupported semantics, before/during/after withdrawal, dependent invalidation and retention of actual history. NL1 is a grounded temporal narrative projection, not serialized authoritative memory. Do not let an intended, inferred or hypothetical action become a performed act. The examiner must not supply the answer through privileged state.

The criterion is not fluent translation of a handcrafted grammar but acquired semantic competence which improves later acquisition. No implementation of this next experiment has begun. Existing canonical source is unchanged.
