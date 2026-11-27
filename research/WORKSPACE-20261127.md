# Workspace recovery — 27 November 2026

Source: [Student-Workspace-Bundle-20261127](https://drive.google.com/drive/folders/13KbCkYkIw_MfMK9nK7AQhNhtMkWiU3Py).

The full Drive listing exposes source, tools, docs, Subsystem, Revoke, PSPerception, the Linux runtime and model assets. The model, voice, runtime and Student entry point were materialized and inspected in the execution container.

| Asset | Observed result |
| --- | --- |
| `kokoro-v1_0.pth` | 327212226 bytes; SHA-256 `496DBA118D1A58F5F3DB2EFC88DBDC216E0483FC89FE6E47EE1F2C53F18AD1E4`, matches pinned manifest |
| `af_heart.pt` | 523425 bytes; SHA-256 `0AB5709B8FFAB19BFD849CD11D98F75B60AF7733253AD0D67B12382A102CB4FF`, matches pinned manifest |
| `powershell-7.7.0-linux-x64.tar.gz` | Extracted and executed: PowerShell 7.7.0, .NET 11.0.0 |
| `student/Invoke-Student.ps1` | 475400 bytes, 5763 CRLF sequences; LF-normalized Git blob `835951ceaad8922fa90f89b57b6659401f091ba3`, identical to the imported Kokoroku baseline; actual SMA parser reports zero errors and 91669 tokens |

The uploaded entry point is not the later canonical checkpoint described by the historical research handoff. This finding is specific to the entry point, not a comparison of the entire bundle. The stock-reference and Heart laboratory dependency archives are visible separately under ChatGPT-Workspace. No model inference, Student behavior, other project source migration or full conformance execution was performed in this recovery. The large assets remain in Drive; they are not committed to Git.
