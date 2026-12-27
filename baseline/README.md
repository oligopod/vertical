# Pre-extraction vertical fixtures

`generate_pre_extraction_fixtures.R` records reviewed numerical behavior from
the vertical implementation at antitrust commit
`24caac92a6c8ad4dc1d3d754c4c26ad0afd4248f`.

Run it before removing the implementation from antitrust:

```sh
Rscript --vanilla baseline/generate_pre_extraction_fixtures.R
```

After extraction, point the generator at a detached worktree of the pinned
commit without moving the active antitrust branch:

```sh
VERTICAL_BASELINE_ANTITRUST_DIR=/path/to/pinned/antitrust \
  Rscript --vanilla baseline/generate_pre_extraction_fixtures.R
```

The script refuses to run at another antitrust commit and writes only explicit
economic outputs to `tests/testthat/fixtures/pre-extraction-vertical.rds`. It
does not serialize legacy S4 model objects. Post-extraction tests must compare
the new implementation with these recorded values, never with a live old
implementation on the same code path.

Negative inferred downstream marginal-cost warnings and the historical
`chain_level` behavior are recorded as compatibility observations. They are
not assertions that those behaviors are economically desirable.

## Linked model examples before DAG consolidation

`tests/testthat/fixtures/vertical-9011-examples.rds` records the linked
examples at vertical `379fa6c95eb7912bed2bbbe2d36795a0cdfa3aed` (0.3.1.9011),
using R 4.5.0 and antitrust 1.0.1.9019. The reference process loaded the
installed package from the previous source tarball in its own R library.
The fixture contains observations, changes and numeric expectations only.
Keep this reference independent of the current shared pricing functions.

The source material was the executable help code in `vertical-Ex.R` and the
installed R scripts for the divestitures, linked merger and trade policy
vignettes. For each original fit, record the observed calibration arguments.
For each call to the original step solver, keep the ordered changes and the
solved outcomes for every step. For the direct constructor example use its
observations and ownership assignment. Match a path to its input fit before
discarding the fitted objects. Repeated calls such as sensitivity checks
and solver retries count as separate observations of the API.

The replay checks 40 baseline and 54 counterfactual states, including
prices at both tiers, shares, physical costs, margins and bargaining
weights. It also checks quantities, profits and welfare changes when
market size was supplied, and quota shadows for policy states. The
absolute tolerance is 1e-6. The second-score benchmark and partial market
examples also use the independent pre-extraction fixture above. The
general production network and conditional benchmarks have no linked
equivalent and retain their own tests.

The Tempur Sealy cases have two independent historical runs. The original
fixture used Debian reference BLAS. For `tempur-sealy-openblas.R`, rerun
the same installed 0.3.1.9011 examples with OpenBLAS 0.3.29 (pthread, one
thread) and the same R and antitrust versions. Verify the observed inputs
against the original file, then save the five numeric fields for the six
Tempur Sealy states keyed by fit index and pre flag. The finite-difference
optimizer follows slightly different paths across BLAS implementations.
All fields across all six states must agree with one complete historical
run at the same absolute tolerance of 1e-6. The test cannot switch
references between prices, costs, weights or scenarios.

### ARM historical data-case replay

For Republic–Santek and Tempur Sealy, the archived finite-difference
calibration can take different paths across processor architectures even
with the same BLAS. The ARM replay uses R's internal matrix products for
calibration only. The solver and all other tests keep their normal settings.
The absolute tolerance remains 1e-6. Use one complete reference for all
eight states, including every price, share, cost, margin and bargaining weight.

To reproduce `linked-arm-internal.R`, use R 4.5.0 on Debian arm64
(QEMU user mode is sufficient), BB 2026.1.0, antitrust at
`8b19733e0d981a60c46712fa9e0bbe0224e203f8` and vertical at
`379fa6c95eb7912bed2bbbe2d36795a0cdfa3aed`. With these historical packages
installed, run `Rscript baseline/replay-arm.R` from the current repository.
The script writes the reference to stdout for review.

The Debian reference above is `linked-arm-internal.R`. The hosted runs
of the same archived packages and replay script use different R builds.
The Ubuntu and Windows references come from [run 52027019308](https://github.com/oligopod/vertical/actions/runs/52027019308)
on the isolated validation branch. Ubuntu used the R-universe release
container on ARM. A separate [Ubuntu ARM replay](https://github.com/oligopod/vertical/actions/runs/52026900151)
agreed within 1e-12. The Windows run used native ARM R 4.6.2. Preserve
these complete runs separately. A match cannot switch references between
Republic–Santek and Tempur Sealy or between stages or fields.

### Linux x86-64 historical data-case replay

The same internal matrix product setting now applies on x86-64. The
linear system still uses the installed LAPACK. The old BB finite differences
can amplify rounding differences from that solve. Generate both additional
references with the pinned versions above on Debian x86-64 with R 4.5.0.
Run `Rscript baseline/replay-arm.R` using reference BLAS for
`linked-x86-internal.R`, then with OpenBLAS 0.3.29 pthread, one thread and
`OPENBLAS_CORETYPE=Haswell` for `linked-x86-haswell.R`. Zen and Nehalem
reproduce the Haswell run. SkylakeX reproduces the Ubuntu ARM run.
Strip trailing spaces from the dput output before committing the fixtures.
These replace the earlier Tempur-only OpenBLAS comparison in the test.
Require one complete historical run for both data cases at 1e-6 on every
architecture. The default optimizer still runs on the native math library.
