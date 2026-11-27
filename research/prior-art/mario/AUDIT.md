# MarI/O prior art — recovery and source audit

Recovered 27 November 2026 from the user's Drive. Original filenames were text exports of Lua source. The three distinct byte streams are retained without modification in this private repository; no claim is made about the exact original upstream revision or permission to redistribute the combined derivative publicly.

| Retained file | Bytes | Git blob | Drive source |
|---|---:|---|---|
| MarIO-57901.txt | 57901 | 60f7d332f9b6b04d662aefa9bfa36c537afabf4b | [original](https://drive.google.com/file/d/1F88Ur2lQQIJcFJX3mTfMeig_nMGXus4H/view) |
| MarIO-63847.txt | 63847 | fd31760f11b172feb6c72c3d65430bc599e701ae | [original](https://drive.google.com/file/d/1ADH5FsUj8HBg0SQtgREOVuoyJ2E2mC_G/view), [duplicate](https://drive.google.com/file/d/1AbtfikWxgjAo7VQa_mZSa66K83Vbz3io/view), [duplicate](https://drive.google.com/file/d/1VgpAZfRCOfiJ9eH8eHDZP2hYUFbcgFhR/view) |
| MarIO2.txt | 63874 | 424ad09f0842084a6b9a483d980d4dc48619368b | [original](https://drive.google.com/file/d/1xezdOojVuAKE-n0pJkc8FFRzIfzkO6ew/view) |

These are historical artifacts, not a proposed Lua runtime dependency. The current audit concerns the actual MarIO2 source, not inferred capabilities from its header.

## What the source contains

- NEAT-style gene innovation identifiers, mutable graph topology and weights, mutation-rate variation, crossover, speciation, rank-based selection, species culling and persistence of populations. These are candidates for reuse in variation of discovery procedures, not a mandate for neural networks or a universal fitness function.
- 800 genomes, a 21-by-21 grid, feelers, powerup targeting, a pipe sensor, player state and momentum, and five nearest enemy vectors. The declared input width is 476 including bias. getTile, getSprites, getPositions, getEnemyValue and getInputs encode Mario-specific addresses, classifications and coordinate transformations. The dynamic visualization overlay changes the actual input grid, not merely its display; this loses the distinction between a static tile and a dynamic occupant.
- Ten numbered savestate slots are selected in rotation once per generation. This is a changing evaluation context, not independent all-context evaluation of each candidate. The actual savestate bytes have not been located. Counterbalance evaluation across source-qualified contexts before treating fitness changes as learning.
- newFrame/newRecording/recordCurrentFrame and writeRecordsFile retain positions, animation, facing, level and visibility, plus genome/generation/fitness metadata. They implement ghost visualization rather than input-exact replay. The additive x*y hash plus fitness and frame count is not a trustworthy trajectory identity. SaveGenerationRecords is false by default. No retained .rec, .pool, actual input movie or savestate payload has been verified.
- getTotalFitness collapses progress, travel, height, bonus and target pursuit into one scalar. This is suitable as an explicit historical controller baseline only. Duplicate ButtonNames are assigned repeatedly into the same output table; earlier output nodes for a repeated button can be overwritten. A network output is not an acquired semantic relationship.

## Migration boundary

Preserve graph variation, lineage, candidate evaluation and trajectory comparison as possible reusable mechanisms. Do not port Mario-specific constants, fitness composition, FCEUX calls, Lua storage or visualization into core Student. No reusable code is migrated into the active implementation until its semantics, licensing and applicability have been independently established. Original material remains retained. 
