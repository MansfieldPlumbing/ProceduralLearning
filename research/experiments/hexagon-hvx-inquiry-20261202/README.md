# Hexagon HVX inquiry — 2026-12-02

Bounded live-hardware research checkpoint; not a claim of autonomous developmental competence.

The exact retained archive [Student-Hvx-Completed-20261202.zip](Student-Hvx-Completed-20261202.zip) includes the original observations, proposed specimens, both returned SM8550 hardware captures, emitted ELFs, execution and restoration receipts, PowerShell replay and compiled implementation. SHA-256: `504cbaaef71fefe8629e7c7211e20a3a4b3d41482edbb65930c346f05e5ac036`. The archive was also preserved in the private research workspace. Extract before executing.

## Experimental chronology and evidence

- Author supplied candidate arithmetic, overflow and lane-order families and the prospective specimen space; these are not acquired knowledge.
- Existing hardware observations narrowed 14 word-addition candidates to 3 and 20 narrowing candidates to 8 (24 joint alternatives).
- The inquiry selected a mixed-sign specimen partitioning all 24, compared with 4 partitions from the alternative all-positive specimen. Selection preceded receipt of the new hardware outcomes.
- Codex executed two nominated specimens on the OnePlus 11 / SM8550 Hexagon V73. Both returned InvokeRc=0 and reported StartupRestored=True. The retained before/after baseline hashes agree. Host-side replay verified input identities, emitted ELF and raw output digests and capture presence.
- Exactly one supplied joint interpretation survives: wrapping 32-bit addition; signed saturating 32-to-16 narrowing with second source operand interleaved before first.
- Researcher manually specialized the winning rules into AcquiredWord.ps1. PSC emitted a deterministic 3072-byte managed assembly. Four observed register vectors (512 bytes) match. These are acquisition observations, not held-out qualification.

## Reproduction

From the extracted student-hvx-completed directory, run with PowerShell 7.7:

```powershell
pwsh -NoProfile -File ./Complete-Inquiry.ps1
pwsh -NoProfile -File ./Test-CompiledWord.ps1
```

The retained compiled assembly is runtime/AcquiredWord.dll. Its SHA-256 is `852e9c9b18118122bbbbf5c50d4afe8c550594196d5fd3319759b57bff8e83f9`. The compiler source SHA-256 is `c5ef6e6a490ae5c31d45fecd2cf16a4de76369805ea43d57c9b0826bbc04f660` (PSC checkpoint 20289c8dd5559add11b444d6ababb8d12c1af5cb). The projection reuses the existing PSPerception inquiry mechanism; it does not establish canonical Student integration.

## Limits and next gate

No autonomous hypothesis invention, automatic rule-to-code realization, independent held-out transfer, scoped live admission/withdrawal, cross-world transfer, new phone benchmark, or acoustic competence is claimed. The compiled procedure is not a new production admission. The observation origin is the same physical device, not two independent devices. Historical baseline preservation is supported by retained receipts rather than new device access by this researcher.

Next: freeze prospective predictions for independent, dependent multi-instruction specimens; request hardware observations; test whether the acquired representation enables a new composition; derive executable code from typed hypotheses without manual specialization; qualify and retain it through the existing PSC lifetime and admission machinery. Keep examiner rules separate from observations. Measure performance separately from semantic fidelity. Preserve failures and unresolved alternatives.
