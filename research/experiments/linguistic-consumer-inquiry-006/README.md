# Linguistic consumer inquiry 006 — recovered language system and passage boundary

## Scope

Recovered the canonical source and pinned compiled primitives from the private Drive archive [Student-Compiled-Primitives-20261124.zip](https://drive.google.com/file/d/1hYUpxHhpNRuc85gLGoxLI8dxULg4i4GV/view), SHA-256 `2B6AAC180C4E0DB0322EA3B28413EE79CC49ADAE390CD28825CF2AA6A0A26FD8`. All archive SHA256SUMS entries verified. This is a later canonical source than the historical `student/Invoke-Student.ps1` imported from Kokoroku; do not apply this patch to that different source. Original canonical source SHA-256 `16A06BA1F97902AA30535A07401AB3151E6FDF2C4396809F9F9F6387A81CA7EE`; candidate `79B9ECBC8A2056F562C376F8802B2183861944FC197B12DC19B067DB31644C9C`. `passage.patch` is the exact diff. The bundle contains the unchanged pinned dependencies, original and candidate source, tests and receipts. No Kokoroku or PSC source modified. No new PSC compilation, acquired linguistic law or independent acoustic generation claimed.

## Reproduced friction

- The prior `Get-StudentComposition` scans the complete passage then attempts a single finite-clause interpretation over the whole operand sequence. The two supported sentences “The dog chased the cat. She did not buy the red book.” yield zero finite clauses. Grammar already retains spans and candidates; it is the consumer of those spans that is missing. Original attention regression succeeds (~286 us warm on one host run), not evidence of passage coverage.
- `Library` silently initializes the stock reference checkpoint if the model exists. `Run` intentionally throws because independent front-end controls do not exist. The reference and attention interfaces are not a replacement speech frontend. The public repo's historical baseline does not contain this later canonical work. These are demonstrated integration risks, not a diagnosis of an unobserved Codex session.
- On the ninth retained Carroll paragraph, direct compiled driver `Run` exceeded the 18 s bound. `CoreEngine.Scan` completed in 31.9 ms (159 occurrences); disabling polish gave scan 25.4 ms and Result 11.7 ms, incomplete. `CorePolish.Resolve` per-token trace stops at occurrence 94, `Zealand`, UnknownLexicalIdentity. The pinned driver exposes `CorePhonics.Trained=False`; direct `Train()` also exceeds the separate 8 s timeout. Current Kokoroku phonemizer source calls SoundOut for unresolved words, which calls lazy training. This strongly implicates lazy phonics initialization, but completion time or infinite loop is not established. Do not substitute lexical-only output for production pronunciation. No compiler fault established.

## Implemented seam

- Reuse actual `CoreClauseSpan` ranges and candidates, including the final span; execute existing finite/parenthetical and connective rules within those ranges. `Spans` retains source range, status, candidate interpretations and supplements; only resolved spans populate the flattened `FiniteClauses`. Unresolved and ambiguous spans are not asserted as syntax. No text slicing/re-phonemizing; the source engine and all original occurrence coordinates remain live.
- Use the actual compiled driver's emitted sentence stops to delimit spans (rather than capitalization alone). Ordinary suppressed abbreviation punctuation does not close a span; lowercase following sentence starts do. This is a bounded authored rule, not general discourse segmentation: dotted initialisms and quoted sentence boundaries remain limitations. Do not treat every emitted stop as an independently established semantic boundary.
- Preserve the qualification on each actual supplement rather than one passage-global qualification. Selectively revoke using existing Inquiry/VOM dependencies; legacy `ConstructionQualification` still projects the sole supplement when applicable. This supports separate supplements in separate spans, not multiple/nested supplements within one span.
- `TokenBindings` holds each original `CoreToken`, exact `GrammarOperand` reference when identity, text and UTF-16 source interval agree, binding status, and whether a valid emission range exists. A suppressed punctuation token can be bound to its source but have no emitted phone symbols. Separators and unbound positions remain explicit in the original `CoreResult.SymbolIds` and are not assigned to a word. These nominal symbol coordinates are not acoustic frames or duration predictions.
- `-Operation Library -LinguisticOnly` avoids initializing the reference checkpoint even with the actual model file present. The existing pinned driver and other type dependencies still load; ordinary Library/Reference behavior is unchanged except Reference rejects LinguisticOnly. One resident runspace is required for the shared lexical context and live typed identities. Do not load a different nominally compatible driver as if it were the same CLR type. The tested driver assembly hash is `0E42E746E5B076874CFD2BB1D79DC1BE694633901B39D12C8D393B46AFA6781B`; it is the recovered compiled artifact, not a rebuild from current Kokoroku HEAD.

## Consumer invocation

```powershell
. ./Student/Invoke-Student.ps1 -Operation Library -LinguisticOnly
$c = Get-StudentComposition 'She might not buy the book. The cat waited.'
# Same pronunciation contract as the pinned CoreDriver.Run, without another scan.
if (!$c.Pronunciation.Complete) { throw 'Incomplete pronunciation' }
$ids = $c.Pronunciation.SymbolIds # No BOS/EOS; do not feed partial pronunciations as complete.
$a = New-StudentLinguisticAttention $c
try {
    $edges = $a.Attend($c.FiniteClauses[0].Negation) # Explicitly supplied focus for demonstration only.
    $c.Spans
    $c.TokenBindings
    $edges
} finally { $a.Dispose() }
```

Kokoroku can use the same IDs and consult source-qualified relation edges and phone ranges as optional advisory observations. Do not modify the standard neural front end or substitute Student controls until an independent acoustic experiment warrants it. Preserve ambiguity; plain text does not specify a unique contrastive focus. No claim that this fixes generator conditioning, duration, F0, N or 512-channel encoding production. The true production interface is typed objects in the resident process, not exported JSON. The sample is not a new Student runtime.

## Verification

PowerShell 7.7.0/.NET 11.0.0. Original attention, scope, sugar, fresh construction checkpoint reload, construction module lease, and canonical SelfTest passed after the patch. `Test-PassageConsumer.ps1` passes: two finite sentences, separate focus scopes, repeated occurrence identities, unsupported middle span retaining both supported neighbors, bounded coordination, distinct qualified supplements in separate sentences and selective revocation, suppressed abbreviation punctuation and lowercase sentence start. The `Dr. Smith...` span is still syntactically unresolved; `$5` normalization also remains unresolved. Restrictive relatives and shared-subject coordination remain unresolved. No new construction categories are asserted.

`Test-ConsumerMode.ps1`: same driver already resident, exact CoreDriver.Run SymbolIds parity, model present but no checkpoint initialization, explicit focus `not` UTF-16 10..13 maps to symbol indices 8..11. Cold first composition ~9908 ms (includes WordNet initialization), warm composition/attention/disposal median 10.8213 ms over 30 iterations of the same two-sentence fixture. These are Linux host measurements, not Android or end-to-end latency.

Retained prose from the original public-domain Carroll text included in the historical linguistic-perception packet. First 8 paragraphs completed for both baseline and candidate: 753 operands, identical per-paragraph driver symbol sequences; baseline 0 finite clauses, candidate 2 (5 syntax edges). Five paragraphs have incomplete pronunciation. Both full prose runs timed out before paragraph 9 completed. Subsequent direct driver and per-token diagnostic bounds above isolate polish and lazy OOV handling; no arbitrary-prose coverage or acceptable worst-case performance claimed. Retained source is not a novel held-out corpus; prior Student inspected it. The archive includes partial logs, diagnostic scripts and exact original text for reproduction. For reproduction use external timeout per test, not a fallback. Archive contains no model weights; supply path to pinned existing model for Test-ConsumerMode.

## Suggested downstream work

1. Kokoroku/Codex: consume the new typed passage seam in an isolated host test with the exact same pinned driver; verify byte-exact token parity against its current driver before integration. Keep standard front end. Determine whether present driver has the cold phonics-training stall; move training outside interactive inference or retain verified compiled/source-qualified phonics artifacts if actual timings warrant. Do not conflate driver training with Student linguistic acquisition.
2. Student: improve bounded grammar coverage of real text (restrictive relative clauses, coordination/ellipsis, attachment, discourse) through actual counterexamples, preserve competing interpretation graphs and qualification. Benchmark warm composition separately from lexical initialization, driver phonics initialization and rendering. Use existing retained human timing/evidence for a separate test of whether clause/prosody relations offer a useful independent prediction; not a handcrafted neural substitute.
