# Host assignment | Which observation changes how a word is spoken?

Start here on codex/lexical-trace-handoff. Base c96d7c42ccf50321945d4b339e48d3400f14fe46. Scott owns integration. Work only in this experiment on a separate branch from this handoff. Deliver a PowerShell implementation with executable tests and a small reviewable diff. No phone, Drive, private recordings, new corpus or trained model required.

## Why this matters

A reader must be able to select the second “record” in “Record the record.” and hear or highlight exactly that occurrence. A speech producer must know which reading is justified, what evidence could change it and when it applies. The editor and speech producer should retain the same occurrence identity even if pronunciation or timing changes.

Columns treated source, emitted bytes and runtime observations as different views of one computation. Bring that discipline to lexical evidence. Reorganize observations by occurrence, lexical sense, grammatical role, pronunciation and time. Preserve the links through which one can actually find the next relevant observation. A match in one view is a lead. The question is whether following it improved the decision for this occurrence. Preserve unsuccessful searches and the conditions that made them misleading.

Earlier work showed that withdrawing evidence could restore earlier candidate sets. A benefit attributable to graph topology alone remained unproven. Treat both as background. This experiment must make its own measurements.

## Available starting points

Read AGENTS.md, BASELINE.md, research/experiments/linguistic-consumer-inquiry-006/README.md, its tests and logs. Inspect the typed lexical and occurrence relationships already available in the repository. Inquiry 006 used a later source revision. Do not apply passage.patch to the historical Student import. Do not execute or reconstruct held Student code or load unadmitted binaries. No changes to PSC or Kokoroku. Use PSC's API exclusively for any canonical PSC source interaction.

Use existing typed PowerShell objects and ScriptType contracts where available. Keep strings at the text boundary and as legitimate lexical data. Carry resolved referents forward. Sense, pronunciation, role, occurrence and object type are different relationships. Avoid a new type system, registry, string-keyed resolver or duplicate grammar. A spelling can suggest candidates without selecting a sense. Explicitly retain unresolved cases.

## First executable case

1. Use the original sentences below. Keep identity for each occurrence and associate evidence with its actual source. Include an isolated ambiguous word and a novel word. Do not silently substitute a pronunciation.
2. For each competing reading, record the expected distinguishing observation before looking at it. Capture the observable lookup sequence, evidence touched, eliminated and retained candidates, decision or abstention, and measured time. Preserve failed lookups. No hidden reasoning transcript is needed.
3. Compare spelling alone against adding local grammatical context. Keep the same candidate population. Remove the disambiguating evidence, verify ambiguity returns where warranted, restore it, and verify unrelated references remain identical. Include a misleading cue and report failures.
4. Freeze the rule and predictions before evaluating a distinct example family. Label the supplied examples as development cases. Distinguish manually supplied lexical facts from inferred choices. Report coverage, errors, abstentions, evidence accesses and cold versus warm costs. Do not claim acquired general behavior from hand-authored fixtures.

| Development text | Expected behavior |
|---|---|
| Record the record. | Verb then noun, distinct occurrences |
| They lead the team. | Verb reading |
| The pipe contains lead. | Material reading |
| lead | Preserve ambiguity |
| They record the word lead. | Quotation context may leave the last word unresolved |
| The flarmenoid broke. | Report missing lexical evidence |

## Independent timing fixture

Use the exact text “🎙 Record the record.” without the surrounding quotation marks. The first character is U+1F399 with no variation selector. All ranges are half-open. The two words occupy UTF-16 ranges [3,9) and [14,20). This synthetic fixture tests mapping independently of a specific English driver. Its padded symbol durations in 40 Hz frames are [1,2,1,1,2,2,1,1,2]. Each frame contributes two ticks at 80 Hz.

| Region | Symbol span | Tick span |
|---|---|---|
| Leading pad | [0,1) | [0,2) |
| First record | [1,4) | [2,10) |
| Intervening symbols | [4,5) | [10,14) |
| Second record | [5,8) | [14,22) |
| Trailing pad | [8,9) | [22,26) |

Assert tick 14 selects only the second occurrence, tick 22 selects neither, and the timeline ends at 26. Increase the first word by one frame. The second onset must move to 16 with unchanged occurrence identity and source span. Preserve evidence for the original revision. Do not infer actual phone counts or speech quality from this fixture.

If later canonical types are absent, deliver executable independent checks for these expectations using ordinary typed values, identify the exact missing type and revision, and leave the integration claim open. Do not build a replacement Student. Return paths, revision, test command, results and unresolved dependencies to Scott. No merge to main.
