# Phase 61: Bounded Geometry Polish Tranche - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-10-01
**Phase:** 61-bounded-geometry-polish-tranche
**Areas discussed:** Candidate boundary, Cross-cutting cutoff, Evidence bar, Tranche size

---

## Candidate Boundary

**Question 1:** Should the candidate audit include a narrowly bounded polygon subgroup/hole case?

| Option | Description | Selected |
|--------|-------------|----------|
| A | Include a narrowly defined polygon subgroup/hole case if evidence supports a reproducible, contained mismatch. | ✓ |
| B | Focus on other existing geometry or coordinate edge cases. | |

**Question 2:** Which polygon case should the audit check first?

| Option | Description | Selected |
|--------|-------------|----------|
| A | A polygon with one interior hole. | ✓ |
| B | Multiple polygon groups or subgroups, without holes. | |
| C | Check both, but stop at the first reproducible, bounded mismatch. | |

**Question 3:** If the single-hole case matches ggplot2, how far should the investigation go?

| Option | Description | Selected |
|--------|-------------|----------|
| A | Record it as a verified non-issue and close this candidate. | ✓ |
| B | Continue into broader polygon topology cases. | |
| C | Document broader cases as explicit non-goals without investigating them now. | |

**Question 4:** If the single-hole case has a reproducible mismatch, when should it become an implementation candidate?

| Option | Description | Selected |
|--------|-------------|----------|
| A | Fix it if the change stays within the existing polygon IR/renderer and preserves interactions. | ✓ |
| B | Document it as a limitation unless the fix is trivial; avoid changing polygon rendering in this tranche. | |

**User's choice:** A, A, A, A.
**Notes:** No additional free-text constraints.

---

## Cross-cutting Cutoff

**Question 1:** If a reproduced mismatch reaches shared scale or interaction code, what should keep a fix eligible?

| Option | Description | Selected |
|--------|-------------|----------|
| A | Allow an isolated change with focused regression tests that does not change shared contracts. | ✓ |
| B | Keep shared scale and interaction code out of scope; classify the mismatch and look for a local candidate. | |

**Question 2:** Should Phase 51's deferred rect/tile issue at the shared scale-factory boundary remain deferred?

| Option | Description | Selected |
|--------|-------------|----------|
| A | Keep it deferred unless new evidence shows a narrowly isolated fix. | ✓ |
| B | Re-open it for a clear user-visible mismatch even if the fix touches shared scale code. | |

**Question 3:** If a geometry fix touches shared interaction code, should this tranche change interaction behavior?

| Option | Description | Selected |
|--------|-------------|----------|
| A | Add no new interaction semantics; preserve existing contracts. | ✓ |
| B | Allow a small interaction behavior change if required and testable. | |

**Question 4:** If the mismatch cannot be fixed without a broader shared-scale or interaction refactor, what should happen?

| Option | Description | Selected |
|--------|-------------|----------|
| A | Record evidence and defer the mismatch. | ✓ |
| B | Expand the tranche to address the shared refactor. | |

**User's choice:** A, A, A, A.
**Notes:** Preserve tooltip, hover, brush, Crosstalk, facet, and update-path behavior for affected geoms.

---

## Evidence Bar

**Question 1:** What evidence is enough to classify a geometry candidate?

| Option | Description | Selected |
|--------|-------------|----------|
| A | Reproducible ggplot2 comparison and focused tests; browser comparison for visually material changes. | ✓ |
| B | Browser comparison for every candidate, including non-issues. | |

**Question 2:** For a visually material change, what browser evidence should count?

| Option | Description | Selected |
|--------|-------------|----------|
| A | Inspect live SVG and affected interactions; no pixel-diff requirement. | ✓ |
| B | Require screenshot or pixel-diff evidence in addition to the live browser check. | |

**Question 3:** How much interaction coverage should a geometry change require?

| Option | Description | Selected |
|--------|-------------|----------|
| A | Verify affected paths; rely on existing coverage for unrelated paths. | ✓ |
| B | Require a full hover, brush, Crosstalk, facet, and update matrix for every geometry change. | |

**Question 4:** If focused checks do not reproduce a mismatch, how should the candidate be reported?

| Option | Description | Selected |
|--------|-------------|----------|
| A | Record a verified non-issue; uncertainty alone is not a public limitation. | ✓ |
| B | Document it publicly as a limitation whenever behavior is not exhaustively tested. | |

**User's choice:** A, A, A, A.
**Notes:** Keep unresolved evidence gaps internal.

---

## Tranche Size

**Question 1:** How many geometry gaps should this tranche try to close?

| Option | Description | Selected |
|--------|-------------|----------|
| A | One primary gap with regression tests and documentation follow-ups. | ✓ |
| B | Several independent small gaps if evidence supports them. | |

**Question 2:** Should the tranche favor a code change, or is an evidence-backed classification a valid primary outcome?

| Option | Description | Selected |
|--------|-------------|----------|
| A | Prefer a justified bounded fix, but accept evidence-backed classification or documentation. | ✓ |
| B | Aim to ship a code change; use classification or documentation only if implementation is infeasible. | |

**Question 3:** If the primary candidate is resolved quickly, should the tranche take on a second gap?

| Option | Description | Selected |
|--------|-------------|----------|
| A | Only include a directly related follow-up on the same geometry path. | ✓ |
| B | Take on another independent gap if it appears small. | |

**Question 4:** How broad should documentation follow-up be?

| Option | Description | Selected |
|--------|-------------|----------|
| A | Target relevant public docs and internal diagnostics; name confirmed behavior and adjacent non-goals. | ✓ |
| B | Refresh README, vignettes, help, and diagnostics broadly. | |

**User's choice:** A, A, A, A.
**Notes:** Relevant public documentation must still satisfy GEOM-03; no broad refresh without evidence of stale wording.

---

## Claude's Discretion

- Choose the smallest useful ggplot2 fixture and focused test locations consistent with existing project patterns.
- Select the public documentation surfaces that need targeted edits based on the evidence and GEOM-03.

## Deferred Ideas

None raised beyond the explicit phase non-goals.
