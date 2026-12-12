# Assessor package

What a Level 2 self-assessment (or later a C3PAO) typically wants in one place: SSP, shared responsibility matrix (SRM), SPRS score, OSCAL exports, evidence index, vendor authorization references, and a plain out-of-scope statement.

This repo builds that package with the **ogrl CLI** from a **wizard-rendered** OGRL bundle. Fathom must show the same SPRS numbers and SSP content for the same graph ([fathom#27](https://github.com/adversitydotdev/fathom/issues/27)); the CLI path here is what CI tests.

Do **not** run the builder on template `ogrl/org` (it still has `{{` placeholders). Always render first.

## Commands

From a fresh clone, install the pinned **ogrl** and **ogrl-library** the same way [`.github/workflows/ogrl.yml`](../.github/workflows/ogrl.yml) does, or use released binaries once they include SPRS in `ssp.json` (post ogrl-rs#14).

```bash
# 1. Render company answers into a bundle (same as the browser wizard).
node scripts/render-config \
  --answers wizard/test/fixtures/answers.example.json \
  --out /tmp/enclave-config

# 2. Build the assessor package.
export OGRL_LIBRARY=/path/to/ogrl-library/library
scripts/assessor-package /tmp/enclave-config/ogrl/org /tmp/assessor-package \
  --library "$OGRL_LIBRARY"
```

After deploy, reload the bundle from Fathom (or export it the way your Fathom version documents) and run step 2 again so evidence objects and assessment results are current.

## Output layout

| Path | Source |
| --- | --- |
| `ssp/` | `ogrl render ssp` (narrative + JSON) |
| `sprs/` | SPRS block from `ssp.json` / `ssp.md` |
| `oscal/` | `ogrl render oscal --framework framework--nist-sp-800-171-r2` |
| `srm/` | `scripts/render-srm` (110 Rev 2 requirements; not `ogrl render srm`) |
| `evidence-index.md` | Evidence objects in the bundle (digests when present) |
| `out-of-scope.md` | [docs/SCOPE.md](SCOPE.md) section 10 |
| `vendor-references.md` | FedRAMP package IDs from the system object + public links only ([#5](https://github.com/adversitydotdev/cmmc-enclave/issues/5)) |
| `disclaimers.md` | Placeholder for David (legal review) |
| `README.md` | Index of the above |

## Only in Fathom

The package README lists items assessors still expect but this script does not duplicate:

- Asset inventory with CMMC categories
- Affirmation record and reassessment dates
- Boundary and CUI data-flow diagrams (when uploaded)
- Rich POA&M workflow (OSCAL `poam.json` is still included under `oscal/`)

## SPRS worked example

The committed template bundle documents a hand-checked **-203** floor in [docs/sprs.md](sprs.md). Your rendered bundle may differ once assessment results and evidence land. CI runs `scripts/test-sprs-score` on `ogrl/org` plus that doc.

## Placeholders and failures

The script exits non-zero if the input bundle or any output file still contains `{{`. That catches unfinished wizard rendering.

## Related issues

- [#40](https://github.com/adversitydotdev/cmmc-enclave/issues/40) (assessor package and v0.1.0 docs)
- [ogrl-rs#14](https://github.com/adversitydotdev/ogrl-rs/issues/14) (SPRS and POA&M eligibility in CLI output)
- [ogrl-library#7](https://github.com/adversitydotdev/ogrl-library/issues/7) (mapping gaps that cap assessable coverage)