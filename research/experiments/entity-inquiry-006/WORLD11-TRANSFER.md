# World 1-1 continuation — evidence transfer pending

PSNES checkpoint [20173d4](https://github.com/MansfieldPlumbing/PSNES/tree/20173d4fdc7bac10a226f7f7822f8482826fb578), [acquisition report](https://github.com/MansfieldPlumbing/PSNES/issues/1#issuecomment-7232385982). Inspected Acquire-SmbEvidence.ps1 blob 0307f015de0358c769df50d040f7f0eb2dc30075. PSNES.ps1 and standalone reader blobs are unchanged from d990103 (6b064a0d26aa5aac6e94ef3ad3379f5835edc812 and 15fe68d22d03ee3a7d269839d0c93a9f3ae368c4). Reported compiled DLL SHA256 F614BD3B6C9A73326ECD7AF87D09086FDCDBC3B9FBEE179F642CCC9AA8CF34BD, ROM DED208CEE37D9A0B48FD7BF41930C6D115E13BEAD5B07AA1A0A2EC02F7D430CA. Executed assembly bytes are not available here.

The new archive was not found in Drive exact-name/partial-name searches, the PSNES or workspace folder listings, the file library or the local runtime. The existing menu archive remains available at its independent pinned identity. No new visual/gameplay qualification or developmental acquisition performed.

## Reported pins (not verified against new bytes)

Archive smb_world11_001.zip SHA256 9238378346E020DAE46B402275161F13C5B3352B3664629BE5A25F2AB45E4D67.

| File | Frames | Expected bytes | SHA256 |
|---|---|---:|---|
| primary.psnesobs | 170–349 | 56463488 | 09E311E3B53FC16C2D092031490298BF988A67E33B110328687A24C0E218A236 |
| withheld.psnesobs | 170–259 | 28231748 | 358BAE294F9F18AB1439566A11986E67DD9307D193E362EFF856C3BF5F4AA0EA |
| branch_a.psnesobs | 201–240 | 12547448 | 67C7023B409FCE5D55270AF83E21915C83BF9600554826657961737D73F9FA2A |
| branch_b.psnesobs | 201–240 | 12547448 | 9B2F0ADF1AE4E5782F622592E1F269510B281CCFA542744A84590255C99DE0E9 |

## Executed regression only

Recovered PowerShell 7.7.0 / .NET 11.0.0. Generalized the Inquiry 005 admission harness with separate archive and payload pins, exact flat ZIP membership and counts, monotonic timestamps, all-field branch equality and manifest divergence checks. The harness reads the upstream manifest JSON as evidence, not a new persistence mechanism. The original menu archive passes:

```
Archive Menu SHA256=9F092916DD4848AD92610F220EE014E13ADFF802046CEE13BDCE1B3343193DAE manifest_psnes=180cafb
primary count=150 frame=150..299 SHA256=exact
withheld count=90 frame=150..239 SHA256=exact
branch_a count=40 frame=201..240 SHA256=exact
branch_b count=40 frame=201..240 SHA256=exact
Branch A exact equality: 40 frames x 23 fields
Frame 240 divergent pixels=22785
primary uniform=31 sprite_frames=119 pixel_changes=16 oam_changes=14
withheld uniform=0 sprite_frames=90 pixel_changes=11 oam_changes=11
branch_a uniform=15 sprite_frames=25 pixel_changes=5 oam_changes=5
branch_b uniform=0 sprite_frames=40 pixel_changes=5 oam_changes=4
Binary evidence qualified; visual and developmental admission not implied.
```

Negative control: passing the menu ZIP as World11 exits 1 with Archive SHA256 mismatch for World11, no output directory created. PSPerception gates 8,9,10,12 re-executed from exact retained Inquiry 006 faculty bundle; all exit 0 (mechanics only). No replacement corpus or new developmental test.

The complete executable preflight bundle is retained in the research conversation as Student-World11-Admission-Preflight.tar.gz, SHA256 43b24955c4a579d3a4b7095b707940856e399d03c505e837212483eba92d13ed. Admit-Corpus.ps1 SHA256 e5e8d834ea1e7f7be9d97e3ca816912bdc9e4c77530433cc2a24108828b3c657. Assumes flat ZIP layout matching previous archive; inspect actual archive before changing that requirement. World11 admission path unexecuted.

[Transfer request](https://github.com/MansfieldPlumbing/PSNES/issues/1#issuecomment-7233800564). No PSC handoff, no new PSNES observation requirement established before inspecting the new corpus. Maintain separate evidence and same-root lineage; do not relax Hunt. No production source changed.
