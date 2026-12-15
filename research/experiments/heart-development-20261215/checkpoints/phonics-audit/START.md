# Phonics Direct independent captured-field audit — 2026-12-15

Source: Phonics-Direct-20261215.zip, SHA-256 332eef9d0f129415d1ac48bddc7a408c8c9c05d582b45dc238be06111f5c442e. All 203 manifest entries verified. Original untouched.

This is an offline numerical diagnostic, not a new speech checkpoint or a Student acquisition demonstration. PowerShell and .NET are absent in this runtime; the retained Linux relay is a set of observations, not a generator. No independent listening, native rendering, phonemization, PS or PSC execution, or new speech qualification took place. Python/NumPy used only for numerical audit, not as production SDK or proposed runtime.

## Replay

`OPENBLAS_NUM_THREADS=2 python audit.py /path/to/extracted/Phonics-Direct`

18/18 field replays exact using stored durations, F0, N and phones. No prosody recomputation. The 48 classroom examples were re-partitioned chronologically: 1–32 acquisition, 33–40 tuning, 41–48 evaluation. These are not globally novel examples; the original archive had already used them all. Rank selection rule: smallest tested residual rank with tuning SSE <= 1.01 x full. Rank 256 selected. No claims about waveform quality or throughput. Coefficient bytes exclude string keys, runtime allocations and other pipeline costs. The rank projection is evaluated after expansion, not an implemented economical execution kernel.

## Simpler alternative

`OPENBLAS_NUM_THREADS=2 python quantize.py /path/to/extracted/Phonics-Direct`

Frozen full bank, per-vector signed symmetric integer codes with float32 scale. No fitting or evaluation-based selection. Both candidates evaluated on the six already-spent exam cases. q8: 1,210,228 bytes including keys; weighted field roundtrip RMSE 0.024503; max abs 0.116681. q16: 2,398,580 bytes; RMSE 0.000094908; max abs 0.000445128. Full original 4,766,000 bytes. All are storage results. `Open-QuantizedOperations.ps1` is an unexecuted import adapter for existing dictionary and New-Field; it expands once at loading and therefore does not reduce resident float32 vector storage. The byte format is original .NET BinaryWriter string, little-endian float32 scale, 512 signed int8/int16 codes. Separate bit width supplied to loader. No production admission.

## Signed ending correction

Existing correction bytes independently reproduced both retained repaired fields exactly; only 12 ticks per case altered. Relative to same-score Fused teacher fields on changed ticks, RMSE increases from 1.07647 to 1.81214 and 1.07764 to 1.81982. This is a counterexample to assuming the reported perceptual improvement implies teacher-field convergence. Subjective improvement is Astra's report, not independently established. Do not reject correction on field RMSE alone. Original depth recordings and repair were generated in separate draw calls; matched excitation across arms not independently established here.

## Continuation

Existing Student Investigative Transfer's Inquiry.psm1 provides Select-InquiryQuestion, Select-Challenge and Invoke-Inquiry, with explicit cost receipts and contradiction status. Existing patch scope predicates are acquired, algebraic patch realization authored; preserve this distinction. Do not introduce a new competing faculty registry. Next use actual matched-excitation generator renderings as observations for an existing inquiry, freeze candidate selection before fresh sentence tests, challenge scope with medial /n/, terminal /n/, /nt/, /nz/, unfamiliar vowels and timing. The selection must be based on independently qualified acoustic/perceptual effects, not decoder RMSE alone. Include q8/q16 render arms versus frozen original, test original import and candidate adapter under actual PowerShell before admission. Measure cold expansion separately from resident execution. No repository modifications in this audit.
