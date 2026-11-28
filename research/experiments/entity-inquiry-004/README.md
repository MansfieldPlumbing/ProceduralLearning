# Inquiry 004 — PSN1 reader qualification and transfer boundary

2026-11-27. PSNES [f9d66f3](https://github.com/MansfieldPlumbing/PSNES/tree/f9d66f35d4fce2cdf41321a0bb64d2f9e730670a), upstream [acquisition report](https://github.com/MansfieldPlumbing/PSNES/issues/1#issuecomment-7231399921). Its report identifies PSC f38e9555, 320 records and 22785 divergent framebuffer pixels at frame 240. These results have not been independently reproduced. The four files are reported at C:\Dev\PSNES\evidence\smb_native_001; neither the connected Drive PSNES folder, filename searches in Drive/library, nor the execution container exposed them. No direct Windows filesystem access. [Transfer requested](https://github.com/MansfieldPlumbing/PSNES/issues/1#issuecomment-7231865915). Do not generate another corpus.

## Published manifest values, not yet verified against bytes

| File | Count | Expected PSN1 length with full provenance | Reported SHA-256 |
|---|---:|---:|---|
| primary.psnesobs | 150 | 47052908 | 8B92234F30099D4FB891FAD83820EDD6156E027470D4F5563A8C611E3EC92F9B |
| withheld.psnesobs | 90 | 28231748 | 8F110623A0869612E3090FC5FF33210821FA04D5D51BE6E2424AAF27469B5F36 |
| branch_a.psnesobs | 40 | 12547448 | 515BB5D50D768C630486151BD4A81C627C1E5C12557791E53FA70E1C882D2D75 |
| branch_b.psnesobs | 40 | 12547448 | EB7B9193D75D31FD99E8C39CB0C0075D750F9FDCA546C4F3DF1AA250329056EA |

ROM pin DED208CEE37D9A0B48FD7BF41930C6D115E13BEAD5B07AA1A0A2EC02F7D430CA. PSN1 header is 8 bytes; full record 313686 bytes from scalar fields (50), RAM (2048), OAM (256), VRAM (4096), palette (32), pixels (61440), provenance count (4), and provenance (245760). Counts and lengths are source-derived.

## Executed format controls

PowerShell 7.7.0 / .NET 11.0.0. Reader.ps1 contains the unchanged NesObservation declaration and Read-PsnesObservations function extracted from PSNES.ps1 blob 6b064a0d26aa5aac6e94ef3ad3379f5835edc812 and Acquire-SmbEvidence.ps1 blob 7c354b332330ba052fb20f963d4bb6a158eeacc9, LF-normalized. The local extracted class and function matched the upstream character lengths and FNV-1a transcription checks; exact published Git blob identities of the local executed files were checked before branch publication. Run pwsh -NoProfile -File ./Test-Reader.ps1. Controls are deliberately constructed serialization records only, not emulator observations. No new developmental experiment based on synthetic data.

Correct typed decode, 64-bit timestamps, selected scalar fields and endpoints of all fixed arrays passed. Truncated provenance threw; trailing bytes, negative provenance length (null), and one-element provenance were accepted. Null is a legitimate absence of optional provenance in general but invalid for this specific full-provenance corpus; a negative length is malformed. The consumer must verify the exact manifest hash, count, size, fixed buffer sizes and provenance count before admitting. The acquisition script's parity check omits VRAM, palette and most scalar fields; compare those independently when the actual data arrives. No new production code, acquisition, refinement, restoration of a new competency or PSC lowering executed. Existing Inquiry 003 findings remain open pending actual gameplay evidence.
