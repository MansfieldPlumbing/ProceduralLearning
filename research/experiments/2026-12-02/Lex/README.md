# Lex — source and manual inquiry, 2026-12-02

Research checkpoint, not a production or canonical Student admission.

## Reproduction

Use PowerShell 7.7.0 / .NET 11 and PSC at 0a251690d4a4b06ea00e59f52b0b551d430536e1 (compiler SHA-256 81539be1e7eb9c067a977a2173130ecce1a4887f1d7bfc1071a152d5cf6b96a6). BuildRuntime must have supplied the adjacent runtime directory containing HandleTable.dll and DiscoveryMechanisms.dll.

    pwsh -NoProfile -File ./Test-Lex.ps1 -PscRoot /path/to/PSC

All 15 assertions passed on Linux x64. The test ran against the actual recovered PSC source and runtime faculties and its generated README, not simulated source-query outputs. Both published code blobs match the executed local files.

    PASS real PSC declaration
    PASS original source identity and extent
    PASS real manual literal
    PASS manual line and hash parity
    PASS no innate language binding
    PASS held-out wording and referent
    PASS held-out manual query
    PASS refuse locate
    PASS refuse manual declaration
    PASS refuse unknown phrase
    PASS complete negative
    PASS unsupported manual refuses completeness
    PASS manual limit visible
    PASS actual HandleTable retains original answer
    PASS session withdraws retained evidence
    CHECKS 15

## Use

    Import-Module ./Lex.psm1
    $s = Open-Lex -Compiler C:/Dev/PSC/PSC.ps1 -RuntimeDirectory C:/Dev/PSC/runtime
    $a = Find-Lex $s Declaration C:/Dev/PSC/PSC.ps1 HandleTable
    $a.Evidence
    $b = Find-Lex $s Manual C:/Dev/PSC/README.md NativeCil
    $b.Evidence
    Teach-Lex $s 'locate declaration' $a.Handle
    Teach-Lex $s 'show declaration' $a.Handle
    Teach-Lex $s 'locate manual passage' $b.Handle
    Teach-Lex $s 'show manual passage' $b.Handle
    Ask-Lex $s 'please inspect declaration' C:/Dev/PSC/PSC.ps1 HandleCollector
    Close-Lex $s

Paths are explicitly supplied and may contain multiple files; PSC's query cursor also accepts directory roots. Source query semantics and coverage remain PSC-owned. Manual intake currently admits explicit UTF-8 Markdown, text and reStructuredText files, preserving the original line and SHA-256 of the bytes read. This is literal evidence retrieval, not interpretation of specifications. PDF, HTML, encoding diagrams, Git history, external manual acquisition, persistent index and incremental refresh are outstanding.

## Boundaries

Lex is an interpreted authoring-side research adapter, not yet PSC-compiled, not an independent runspace. Its typed managed records are transitional and do not constitute new STS semantic definitions. It borrows an existing HandleTable if supplied, or creates a standalone one for the experiment. The trusted shared-table path is not a security boundary. The curriculum retains InquiryCase objects and the original observed answer under actual handle ownership. No alternate table, semantic authority, SQL, embeddings, external model or serialized text-chunk store is introduced.

The lexical hypothesis family, token splitting, minimum-two-phrases rule, operation primitives and examiner are authored. The specific cue/operation relations are inferred from paired examples, not a fixed phrase dictionary. Training uses two positive answers, each described twice; this is not independent corroboration, general compositional acquisition, robust synonym recognition, negation understanding or autonomous inquiry. The subject term and scope are still explicitly bound by the caller. Unsupported and conflicting nominations refuse. Retained state is process-local, not durable semantic memory. The current implementation scans the curriculum during lexical inquiry; the desired learned recognition procedures should replace repeated scans.

The December 1 original research bundle 457dcb8fbffb2d212cdb9e5d6621a55f4da957d7 (SHA-256 aec833c69a04bdf0753f39d6d5f44006a3d5dbd552e602ad40a7c3c36d0da519) and later ReflectiveGrammar, DiscoveryIntegration, RelationalInquiry, ColumnDiscovery and ObjectStorage archives were recovered. Their manifest checks passed for the five later archives; the original bundle hash matched the earlier published receipt. These are retained prior research, not newly rerun results. The complete historical source remains in the separate archives/bundle and has not been imported into main by this checkpoint.


## Next

Follow the NLSH roadmap: acquire the semantic operation and argument relationships from paired descriptions and actual execution, use the prior reflective/relational experiments to propose competing compositions, preserve independent evidence, and compile qualified reusable procedures with PSC. Do not introduce another fixed grammar. Extend manual acquisition to pinned ISA and programming reference material through existing PSC acquisition and document mechanisms, with source/page/extent provenance. Use the same discovery environment for repositories and manuals. Lex is the research workload; NLSH is the product integration target; PSC remains the compiler/executive authority.

Direct Git transport from the test environment was unavailable. The source and tests were committed on a separate research branch using the GitHub connector and read back for exact blob verification.
