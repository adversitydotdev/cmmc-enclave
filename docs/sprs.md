# SPRS worked example (enclave bundle)

This page walks through the [DoD Assessment Methodology](https://www.ecfr.gov/current/title-32/subtitle-A/chapter-I/subchapter-G/part-170/subpart-C/section-170.24) SPRS score for the committed `ogrl/org` bundle against the pinned [ogrl-library](https://github.com/adversitydotdev/ogrl-library) baseline (`OGRL_LIBRARY_REF` in [`.github/workflows/ogrl.yml`](../.github/workflows/ogrl.yml)). Weights and POA&M rules come from the library baseline extension `dev.ogrl.cmmc` on `baseline--ogrl-cmmc-l2`; scoring is implemented in [ogrl-rs `ogrl_core::sprs`](https://github.com/adversitydotdev/ogrl-rs/blob/main/crates/ogrl-core/src/sprs.rs) and mirrored in Fathom (adversitydotdev/fathom#27) from the same metadata.

**Keep in sync:** `scripts/test-sprs-score` asserts the numbers below. If the bundle, library pin, or scoring inputs change, update this document and that script in the same commit.

## Command

```bash
ogrl render ssp ogrl/org --library ogrl-library/library --out /tmp/ssp-out
grep -A12 '^## CMMC SPRS' /tmp/ssp-out/ssp.md
```

## Hand calculation

SPRS starts at the Level 2 maximum **110** and subtracts the point value of each practice that is **not met**. The enclave bundle today has **0** met and **110** not met practices (no assessment results or unexpired evidence yet), so every weighted practice deducts its full value.

| Weight (points) | NOT MET practices | Deduction |
| ---: | ---: | ---: |
| 5 | 44 | 220 |
| 3 | 14 | 42 |
| 1 | 51 | 51 |
| 0 | 1 | 0 |

The **0**-point practice is **CA.L2-3.12.4** (System Security Plan). It has no score weight but gates assessability: when it is not met, SPRS is **indicative** only and the tool reports that no assessment can be completed.

**Total deduction:** 220 + 42 + 51 + 0 = **313**

**SPRS score:** 110 − 313 = **−203**

This matches `ogrl render ssp` today:

```text
SPRS score: -203 / 110
Requirements met: 0 (110 not met)
Assessable: no
POA&M eligible (32 CFR 170.21): no
```

The same arithmetic and weights produce the same score in Fathom’s SPRS report for this graph.

### Partial credit (not used on this bundle yet)

Two practices support partial credit when the program’s `dev.ogrl.cmmc` extension lists them in `partial_credit` and the implementation attests the partial control:

| Practice | Full weight | Partial credit |
| --- | ---: | ---: |
| IA.L2-3.5.3 (Multifactor Authentication) | 5 | 3 |
| SC.L2-3.13.11 (CUI Encryption) | 5 | 3 (and POA&M eligibility at partial per baseline) |

`program--dev.adversity.cmmc-enclave.cmmc-l2` does not set `partial_credit` today, so both deduct **5** when not met, like every other weighted practice.

## Why the score is negative (and the ceiling is still below 110)

A negative SPRS is expected for a pre-assessment enclave with every practice not met. The **floor** is **−203** (all 110 practices not met, total weight 313).

Even after implementations and evidence are in place, **48** of the 110 requirements can reach only **`contribution`** coverage in the library mappings today (see [ogrl-library#7](https://github.com/adversitydotdev/ogrl-library/issues/7)). Under RFC 0001 §8, `contribution` means there is no full assessor path (`equal-to` / `superset-of` mapping or reviewed combined set), so those requirements stay **not met** regardless of component status. Their scoring weights sum to **157** points, so the **ceiling** for this bundle is **110 − 157 = −47** until mapping work lands. That is a library mapping limit, not a scoring bug.

`ogrl eval ogrl/org --library ogrl-library/library --summary` reports `contribution=48` and `gap=62` for the current graph.

## POA&M eligibility (32 CFR 170.21)

POA&M rules enforced in `ogrl_core::sprs` include, among others:

- Practices marked `poam_eligible: false` in the baseline (many high-weight practices, plus CA.L2-3.12.4).
- **At most 1 point** per POA&M item (`max_item_points` in baseline scoring metadata), so practices weighted **3** or **5** cannot be closed via POA&M even when otherwise eligible.
- **Conditional** status requires at least **80%** of the maximum score (`conditional_min_ratio: 0.8`).
- **180-day** closeout (`poam_closeout_days: 180`).
- **SC.L2-3.13.11** may appear on a POA&M only when scored at **partial** credit (`poam_eligible_at_partial`).

With every practice not met, the overall POA&M gate is **no** (SSP not met, score far below 80%, and many ineligible items). Of the **110** not met practices, **46** are individually **POA&M-eligible** in the CMMC eligibility view; **64** are not (baseline `poam_eligible: false` and/or weight above the 1-point POA&M cap). Fathom exposes the same per-practice eligibility list as its CMMC POA&M eligibility view.

**OSCAL POA&M vs CMMC eligibility:** The OSCAL POA&M projection follows [RFC 0002 §9](https://ogrl.adversity.dev/rfcs/0002-oscal-projection/) (open risks, exceptions, and in-force findings). Fathom’s per-requirement NOT MET list is the **CMMC eligibility** view for 170.21, not the OSCAL POA&M item set. See the [Nov 28 decision on issue #21](https://github.com/adversitydotdev/cmmc-enclave/issues/21#issuecomment-7249957917).

## POA&M and program rendering in Fathom

SSP rendering (3.12.4), assessment results (GV-10), continuous monitoring (GV-11), POA&M tracking (GV-12), risk register (RM-02), and SPRS/affirmation inputs (GV-13) are **implemented** in Fathom (adversitydotdev/fathom#27). The corresponding `ogrl/org/implementation/*--fathom.yaml` rows are marked `status: implemented`.