# Acoustic columns: reverse-state and token-boundary inquiry

2026-12-14 local / 2026-12-15 UTC. Continuation of [phonemic contrast and directional commitment](../phonemic-contrast-commitment-20261214/README.md). Research record, not an admitted Student competency or production implementation.

## Evidence and restoration

- [Reverse-state commitment archive, split into 17 ZIPs plus restore instructions and manifest](https://drive.google.com/drive/folders/1Ioa7fGk0LQ64ALoQsXRaiMTquFpJtjVM). All 19 files confirmed by Drive listing. Original combined ZIP SHA256: 34610e0699075f104df1c4a07b825611575674f2e8d81ff720379f9f33a39850.
- [Token-boundary priming archive](https://drive.google.com/open?id=1lGx_wuJ6soUQDCDY0WxmPDDPXqlcGfkt). 17,612,155 bytes; SHA256 babe4da2bedefe664c93513294827a21f9e888cf496bc956b5c8d89003ef119b; 384 files verified against manifest. Restore into the previous fresh-utterance lab root. Full plans, sources, observed tensors, failed runs, candidate selection, and per-observation results retained.

## Reverse-state prediction

Actual pinned archived compiled Kokoro text encoder, PowerShell 7.7/CoreCLR CPU, 32 new sentences across 26 families, 300 full or prefix executions. Separate discovery, tuning and held-out groups. All 1,148 scored forward halves exact at six or more observed future tokens. Ordinary held-out mean relative L2 error: raw truncation 15.70%; forward-only absolute prediction 82.22%; mean residual 10.74%; reverse correction 10.07%; adding forward state 10.09%. No universal 5% commitment policy admitted. Positions are correlated within sentences.

The compact externally nominated correction is corrected = truncated + u*a24*exp(rate*(24-L)), with u the common unit residual direction from L=24, a24=.3551650, rate=.0640740 per token. Acquired from discovery L12/L24, 258 float64 parameters (2064 bytes), executed through a typed PowerShell procedure. Ordinary held-out error 11.83%; paired 12.02%. Not a complete encoder replacement. Six identical-prefix alternative-suffix families establish triangle-inequality ambiguity lower bounds across 166 comparisons (max 2.0%); raw truncation worse-branch error mean 18.61%, max 50.89%. This does not establish a global upper bound. It nominates artificial terminal conditioning rather than unknown future words as the next investigation. Frozen-gate oracle diagnostics reduced but did not eliminate residual error; changing boundary cell state without recomputing gates is insufficient.

## Actual boundary intervention

Four spent development families, six previously unseen test families. Six prefix constructions, preserving original real token prefix: EOS, no EOS, 16/32 repeated tokens from last eight observed tokens, 16/32 spaces. Appended tokens serve only as state-priming controls, never as committed content. Frozen choice repeat32 selected by family-balanced fit mean before new test capture. 60 fit and 102 test prefix executions plus 10 full references. All 972 scored forward halves bit-exact. Test mean reverse relative L2 / count <=5% (out of 102):
- EOS: 21.96% / 1.
- No EOS: 8.25% / 50.
- Repeat16: 9.46% / 33.
- Repeat32: 7.15% / 55.
- Space16: 9.77% / 33.
- Space32: 9.60% / 48.

Repeat32 passes all 17 positions at each of L20 and L24, but worst overall error 26.68%. No universal admission. No EOS is the inexpensive intervention; repeat32 approximately doubles median measured prefix encoder execution time (717 vs 367 ms, rounded); a diagnostic, not the intended implementation. Actual boundary-state priming or prediction should be investigated against no-EOS, followed by audio realization. Space-boundary subgroups are descriptive, not randomized controls. One initial capture stopped on inherited PowerShell Mode variable validation; preserved and corrected variable name before any priming measurements. No held artifacts or compiler executed, no physical DSP test.

## Token, tick and tile

Measured 18 distinct earlier speech captures, 532 nonpadding token positions including stress, whitespace, punctuation. Duration arrays are 25 ms decoder frames, twice their sum equals 12.5 ms generator input tick count (all captures). Per-token min/median/max 25/50/325 ms. Six-token windows (442 overlapping observations) range 150–775 ms, median 300 ms. Token commitment is variable-duration; acoustic progression is uniform; hardware croutons have fixed stage-dependent computational geometry. Use the existing duration/alignment map and continuous tick coordinate rather than forcing token endpoints onto hardware tiles or inserting EOS at internal work boundaries. Token boundaries do not establish full linguistic commitment: the phonemizer, ALBERT, predictor, decoder and utterance normalization remain context-dependent.

The transferable investigative result is the distinction between an actual terminal event and an artificial processing boundary. Preserve both the observed decay and the contradictory evidence from boundary intervention. No autonomous acquisition, new speech frontend, arbitrary-text procedural speech, or full streaming runtime established. Keep Student/PSPerception admission and PSC engineering independent.