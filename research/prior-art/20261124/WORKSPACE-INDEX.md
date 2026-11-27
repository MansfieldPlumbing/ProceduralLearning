# Procedural Student research workspace — 2026-11-20

This directory is a **persistent research workspace**. Files are individually browsable through connected Google Drive, not automatically loaded by a future session. Retrieve the relevant files from Drive, preserve the hierarchy when executing tests, and verify actual `pwsh`/CoreCLR/PSC availability. The sources below distinguish original user code, our sidecars, and captured test results.

## Start with the current executable integration

`integration/README.md` is the point of entry. It documents `StudentNarrativeBridge.psm1`, `StudentSyntacticEvidence.psm1`, and `Run-All.ps1`. On 2026-11-20 the six test processes passed:

- 735-word, 164-proposition experiment through the **actual Kokoro Student Compose** (November 19 source snapshot), with one source SHA-256, 180 punctuation occurrences, and a key referent carried from word 3 to word 735.
- 153 real-source-anchored reveries; a late `click` retrieved three candidates, refused an ungrounded equal-priority tie, and focused one only with explicitly supplied referent identity. No causal or semantic proof was inferred.
- Syntactic/lexical cooperation from Student's actual completed Earley chart: `The clock must click.` restricted the 11 WordNet senses to 7 verb senses; `The clock can click.` retained all 11 due to two valid syntactic interpretations; isolated `Click.` retained all 11 without a completed parse.
- PSC compiled the isolated `StudentNarrativeDocument` class to a 2,560-byte DLL. Fresh-process instantiation and SHA-256 matching passed. Full bridge and Student compilation NOT RUN.

See `integration/EVIDENCE.md` and the individual `.log` files. All referents, narrated events and alternatives in the controlled test are **authored annotations**, not autonomously understood narrative content. The 735-word input deliberately repeats short clauses: it tests long-lived state, not literary comprehension. No calibrated three-sigma finding, real intervention, or learned percept has been established.

## Main folders

- `integration/` — real Student bridge, typed WordNet-to-Student occurrences, parse-forest lexical-role deduction, PSC document DLL and six-process test runner; `DEV-NOTES.md` records observed failures and fixes.
- `attention/` — procedural bounded scheduler `StudentAttention.psm1` with new equal-priority abstention guard and both regression tests. `ATTENTION.md` records boundaries; attention ranking is not evidence confidence.
- `kokoro-snapshot/student/Invoke-Student.ps1` and `Invoke-StudentJudges.ps1` — read-only original user-owned 2026-11-19 extracted source. Do not rewrite these snapshots and misrepresent them as repo commits.
- `kokoro-snapshot/phonemizer/Invoke-EnglishPhonemizer.ps1` — original non-Misaki phonemizer, with corpus fixture. Available for later phoneme and punctuation integration.
- `probes/` — 620-token original Student composition test and recorded output; earlier standalone `Reverie.psm1` and `Test-Reverie.ps1` remain baseline mechanical experiments.
- `RESEARCH.md` and `CHEKHOV-STRUCTURES.md` — recursive Rule of Three, three-sigma/evidence distinction, counterfactuals, reverie, percept, and long-lived narrative obligation hypotheses.

## Corpus location, edition and semantic boundaries

`../StudentLexicon/reference/` contains original `english-wordnet-2025-plus.xml.gz` (WordNet **2025+**), `english-wordnet-2025-json.zip` (different **2025** edition), `mthesaur.txt`, the CMU Pronouncing Dictionary, licensing and `CORPUS-PROVENANCE.md` with hashes. `../StudentLexicon/import/StudentLexicalCorpus.psm1` streams the full WordNet 2025+ XML and imports Moby as separately typed associations. Verified full counts: 161,875 WordNet lexical forms, 212,659 senses, 120,564 synsets, 30,259 Moby headwords and 2,520,225 Moby related-term entries. Neither WordNet definitions nor Moby associations prove real-world causality or independent narrative evidence.

`../skills/pwsh/SKILL.md` records tested runtime/PSC behaviors, including explicit `using module` class imports, PSC-emitted CLR fields, source-count rollback on failed admission, and tie-abstention. It is a user-maintained workflow note, not automatically installed executable capability.

## Next falsifiable boundary

Use naturally varied essays and held-out counterexamples to test **automatic referent identity assignment** and within-POS semantic sense discrimination. An identity-free `click` currently abstains; supplying `key-A` is an authored test annotation. Only after that bridge works should we propose a recursive type such as `LatentNarrativeDependency` from three or more genuinely independent examples and then demand near misses, counterfactual intervention, held-out novelty and measured amortization. Preserve immutable original observations even when a hypothesis is revised.
