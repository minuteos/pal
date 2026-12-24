# pal — working conventions

The conventions are `core`'s (`minuteos/core`, `CLAUDE.md`): conventional
commits whose body says why, comments that state a contract or a
constraint, `docs/*.md` as contracts that record what is owed. A commit's
scope is `hw`, a target or a component.

Run both gates of `README.md`, "Verifying", before committing a change to
a component, a target or `hw/`. A commit that touches a driver or a
target ends its body with a `Verified:` paragraph of their actual
results.
