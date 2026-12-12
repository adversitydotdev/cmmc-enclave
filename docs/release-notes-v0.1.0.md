# Release notes (draft): v0.1.0

**Not published yet.** Tagging and release timing are reserved for David ([#40](https://github.com/adversitydotdev/cmmc-enclave/issues/40)).

This draft lists what the first tagged release is meant to represent and what is still open.

## What v0.1.0 is for

A first public baseline others can try: Terraform for the AWS side, Google Workspace runbook and policy scripts, the OGRL enclave bundle (110 requirements, shared responsibility matrix, policy templates), the local wizard, bootstrap stages, Fathom wiring in the grc account, and an assessor package builder driven by the ogrl CLI.

It is **not** a certification, not a promise of assessor readiness, and not legal advice.

## Assessors and documentation

- **`scripts/assessor-package`**: builds SSP, SPRS summary, OSCAL, SRM (`scripts/render-srm`), evidence index, out-of-scope text, and vendor references from a rendered bundle. See [docs/assessor-package.md](assessor-package.md).
- **`docs/sprs.md`**: worked SPRS example for the template bundle (score **-203** today, checked in CI via `scripts/test-sprs-score`).
- **`disclaimers.md` in the package**: placeholder only; legal review reserved for David.

## Known gaps and tracking issues

Documented control or architecture gaps (issues closed when documented, work may remain on you):

| Issue | Topic |
| --- | --- |
| [#43](https://github.com/adversitydotdev/cmmc-enclave/issues/43) | Login banner and session lock on endpoints (3.1.9, 3.1.10) |
| [#44](https://github.com/adversitydotdev/cmmc-enclave/issues/44) | SCIM bearer token rotation and exception (3.5.4) |
| [#45](https://github.com/adversitydotdev/cmmc-enclave/issues/45) | Meet hardware remote join (3.13.12) |
| [#46](https://github.com/adversitydotdev/cmmc-enclave/issues/46) | FIPS on the CUI path, CMVP inventory |
| [#47](https://github.com/adversitydotdev/cmmc-enclave/issues/47) | Vendor time sources for managed log writers (3.3.7) |

Still open upstream / program:

| Issue | Topic |
| --- | --- |
| [#52](https://github.com/adversitydotdev/cmmc-enclave/issues/52) | Fathom template hardening the enclave depends on |
| [ogrl-library#7](https://github.com/adversitydotdev/ogrl-library/issues/7) | **48** requirements cap at `contribution` mapping coverage (assessable ceiling about **-47** until mappings improve) |
| [#39](https://github.com/adversitydotdev/cmmc-enclave/issues/39) | End-to-end deploy validation and evidence collection |
| [#5](https://github.com/adversitydotdev/cmmc-enclave/issues/5) | Redistribution terms for vendor attestation packages |

## SPRS honesty

The template bundle scores **-203** with every practice not met and no evidence. That is expected for a greenfield graph. Even with implementations in place, **48** requirements cannot reach full `covered` status in library mappings today; see [docs/sprs.md](sprs.md) for the ceiling discussion.

Whether v0.1.0 ships with that negative score visible or waits on mapping work is a **release call for David**.

## Still open on #40 after this doc

- Disclaimer wording reviewed by David or counsel.
- Actual **v0.1.0** git tag and GitHub release (timing and SPRS messaging).
- **Package generated from Fathom** in the sense of an in-app export button lives in Fathom; this repo documents CLI parity and the same renders.

## CI and pins

Workflows under `.github/workflows/` pin **ogrl-rs** and **ogrl-library** commits. Bump those deliberately when cutting a release.