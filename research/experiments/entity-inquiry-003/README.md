# Entity inquiry 003 — gameplay evidence admission and provenance boundary

Status: blocked on actual gameplay evidence; no new acquisition admitted.

## Upstream inspection

PSNES main verified at [2eea4b41ded2c9ec49ddc43a576d07e4b05a9cd4](https://github.com/MansfieldPlumbing/PSNES/tree/2eea4b41ded2c9ec49ddc43a576d07e4b05a9cd4). Inspected Acquire-SmbEvidence.ps1 (blob eb18d142eaefae148f71c801babd0073fef5b74c), PSNES.ps1 (blob 674eb6e06f0e195a603812b6164bfab581349a6a), and [upstream execution report](https://github.com/MansfieldPlumbing/PSNES/issues/1#issuecomment-7230077123). The 150 primary, 90 withheld and two 40-frame branch observation sequences are held in memory. Only summary JSON, the two input streams and original/branch B frame-240 pixel and OAM arrays are written to disk. Branch A arrays are not exported. No complete corpus or endpoint payload appears in the current repository or searched shared Drive locations; the pinned ROM was not found either. The withheld run shares the initial input prefix and ROM, so it is a withheld trajectory, not an independent evidence family by itself. Reported fingerprints are upstream claims, not independently reproduced.

## Executed fingerprint control

Test-Fingerprint.ps1 dot-sources the retained inquiry-001 PSNES source. Its PsnesBench.Checksum method body is identical to the currently inspected method. Four distinct 61440-byte buffers collide at zero; SHA256 separates them. Rotate-left-five has period 64 in a 64-bit word, hence the contribution of identical byte values at offsets separated by 64 cancels. No interpretation of actual frame 240 can follow from the zero checksum. The four buffers are checksum controls only, not developmental observations. Run with -Core pointing to the retained PSNES.ps1 from inquiry 001.

[PSNES issue coordination](https://github.com/MansfieldPlumbing/PSNES/issues/1#issuecomment-7230749393) requests the existing acquisition payload privately, byte-exact per-frame branch comparisons, visual qualification and frame/dot/cycle deltas. No alternative acquisition procedure was constructed.

## Executed independent faculty check

Test-RetainedAttribution.ps1 restores the actual rejected inquiry-001 HuntPattern from Rejected.ps1, with the existing Hunt implementation. It uses the retained judgment's two observed cases, the actual predictor, and the pattern/axis GUIDs to project a relation into the existing PSPerception expectation API. It does not supply Mario identities, new relationship parameters or new observations.

The correct prediction generates no attribution. The failed prediction (52 vs 142) implicates the retained pattern identity and generates one relation edge; causal responsibility remains Unproved. The original pattern stays Insufficient and the Reverie is retained. This demonstrates that a data-derived candidate can enter the existing expectation/attribution API as a symbolic projection, but NOT that the candidate is acquired knowledge or that refinement/generalization works on gameplay.

The expectation constructor copies only Id, DependsOn, Relation, From and To, dropping the attached typed original pattern and case references. The IDs survive, but no automatic resolution back to those original objects is established by the test. Source inspection of Refine.ps1 additionally shows it consumes the first nonempty attributed relation graph and selects feature candidates from differing preexisting attributes; Analogy.ps1 requires supplied patterns and discards bindings when ambiguity is detected. These boundaries matter for preserving competing compositions. Do not rewrite the architecture before genuine gameplay evidence tests the requirement.

Run with -Prior pointing to the extracted inquiry-001 archive containing Rejected.ps1 and Invoke-StudentPerceptHunt.ps1, and -Expectations pointing to the recovered PSPerception src/Expectations.ps1 (restore its .ps1 extension). First attempt to dot-source the materialized .bin path failed; copying its unchanged bytes to .ps1 resolved the loading issue. No production Student or PSPerception source was modified. No synthetic replacement gameplay corpus generated. See EXECUTION.log for exact successful stdout and source pins.

PSC main independently verified as f38e9555c34b860c68a8aa97eac9d43610402ad5. No new PSC lowering or compiler regression claimed. No concrete compiler fault identified. Gameplay acquisition, refinement, Learned Assembly admission and withheld transfer remain blocked on the upstream evidence payload; do not claim them from the prior fixture or fingerprint controls.
