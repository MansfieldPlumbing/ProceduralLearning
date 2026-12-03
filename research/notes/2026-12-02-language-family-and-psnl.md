# Development discussion — 2026-12-02

Research notes, not implemented capabilities or an alternate PSC roadmap.

## Language family

PSC bootstraps a PowerShell-derived language implementation, not a source fork of SMA or CoreCLR. PSCHost (working name) provides independent reflective execution. PSMini / MiniP are possible names for selectively realized shells on constrained devices, including bare metal; BOS means Binder Operating System, a proposed Android/Binder-native environment. PSHostess is a playful alternative name with a cute pwsh-girl maid mascot. Names are provisional.

Authoritative PSC requirement correction: MansfieldPlumbing/PSC commit 1f37f410a1e7a6d2c2d5542cad14c6b6f6665686. Every admitted STS type definition has a HandleTable slot independent of realization. HandleTable is the operational type table, not merely NT-inspired resource management. Managed assemblies are appendable carriers of durable definitions and realizations; live handles are local. Preserve explicit CTS interoperability, but no CLR/SMA semantic authority. Ordinary values need not each occupy a slot. The implementation migration remains outstanding.

## PSNL / NLSH acquisition

Begin with executable PS1 semantics and investigate natural-English descriptions of those operations, then reverse the direction on independent withheld prose. No generated command strings as semantic authority. Start with quantities, arithmetic, assignment, comparison, predicates and state transitions; retain ambiguity and refuse unsupported interpretations. Separate acquisition from qualification. Existing December 1 PSNL evidence is bounded, not general natural language competence.

Recover the Basic American Oxford dictionary, the existing StudentLexicon import corpus, Zira observations and Kokoroku prosodic prior art before expanding acquisition. The specific Oxford source has not yet been located. Use typed columnar projections within HandleTable-backed storage, retained in managed assemblies; no separate database or Parquet requirement. Reuse common relational operations rather than build per-application query engines.

After grounded basic language, use short classic fables and epics, then longer stories, dialogue and appropriately licensed subtitles or audiovisual scenes. Distinguish observed narrative worlds from actual operational state. Test transfer rather than retelling. Represent importance as mutable relationships among referents, objectives, history, dependencies, replaceability and recoverability, not a global reward score. A simulated pet with irreversible loss may test acquisition of precautionary behavior; no actual animal, assigned sadness scalar or claim of subjective feeling. Use independent transfer tests for learned preservation and destructive-operation confirmation. PSC must enforce authorization and irreversible-operation admission regardless of learned behavior.

## Priority

Continue actual PSC HandleTable/STS convergence under its governing AGENTS.md. No new parallel registry, binder or type system. Preserve existing verification authority and managed/native consumers. Reflective native execution without CLR/SMA is the central acceptance target; evidence of static execution alone is insufficient.
