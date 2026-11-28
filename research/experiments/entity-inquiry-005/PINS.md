# Evidence pins and admission summary

Exact archive SHA-256 matched: 9F092916DD4848AD92610F220EE014E13ADFF802046CEE13BDCE1B3343193DAE.
All four expected PSN1 SHA-256 values and lengths in Inquiry 004 match. Manifest SHA-256 898625E820591ED4F24BD6589986CD6DB31E2AD9669A9DEF7AEC867C499A2151. Manifest PsnesCommit=180cafb; this commit's acquisition script lacks PSN1 persistence and its emulator blob differs from f9d66f3. Compiled source provenance remains unqualified despite transfer integrity. Reader d990103 exact Git blob 15fe68d22d03ee3a7d269839d0c93a9f3ae368c4.

- Primary 150 records, indices 150..299; Branch A/B 40 each, 201..240; withheld 90, 150..239. Every record includes 61440 provenance entries. Branch A all 23 observation fields byte/value equal across 40 frames. Branch B frame 240 differs by 22785 pixels.
- Primary 76 cartridge-selector phase frames, 31 uniform-color frames (226..256), 43 later render frames. Actual frames 260 and 299 show SMB title screen. Branch B frame 240 and withheld 239 show cartridge selector. Primary 119 visible sprite frames, 16 framebuffer changes, 14 OAM changes. Branch B 40 sprite frames, 5 framebuffer changes, 4 OAM changes. Scroll X/Y zero throughout primary and branch B. No in-level gameplay established.
- Probe and restore receipts and alternatives in this directory are exact Git blob identities checked against locally executed outputs. Complete executable experiment bundle, unchanged dependencies, original typed-reader source, source hashes, admission stdout and per-frame audit are attached to the research conversation as Student-PSNES-Entity-Inquiry-005.tar.gz (SHA-256 72018793F65BB7E3DE5D6AB6D4192D373395C7B8322C5FE8A31832EA0BC273BF; 62811 bytes), not duplicated in this commit. Source archive excludes raw game buffers and screenshot images.
- Executed Admit.ps1 SHA-256 9CC75B3CF6ED232100F7F5EA4EE16E27545C46CC113EC857F3FCE0BBA8A2A26D, Git blob 761a9b291b362936a0957eeb64468b2c27aab012.
- Executed Probe.ps1 SHA-256 81119BE0269FFEF1658B3C105D3FB7349D595EA9C24C254A49F5A93ED93DF597, Git blob 0794fb959dbcc645555e665c9b61ca408890f0b3.
- ADMISSION.log SHA-256 60ABEEC15A479E14FDDD51A8DFFA4AD8B1D367DA6DC9CB48AB312FEA2B38239B.
- Alternative receipt columns: primary frame index, input slot, output slot, measured dx, measured dy, input tile, output tile. Scope: candidate evidence only, not acquired semantic identity.

No production source changes or new Learned Assembly admission. See PSNES issue #1 for actual in-level evidence request and provenance correction.
