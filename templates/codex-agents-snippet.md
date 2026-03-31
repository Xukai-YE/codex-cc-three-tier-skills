## 3-Tier Task Classifier

Classify every coding task into exactly one tier: **tiny**, **medium**, or **high-risk**.

The classifier is **risk-first**: the highest-risk signal present determines the tier. Numeric thresholds are fallback hints only.

### Risk Signals

- Files / modules / layers crossed
- Auth / security impact
- State / concurrency impact
- Schema / migration impact
- Build / dependency / config impact
- Public API surface
- Blast radius clarity
- Design tradeoff depth

### Routing

- **tiny**: Codex handles directly.
- **medium**: use `cc-main-implement -Tier medium`, optionally preceded by `cc-opus-first-pass` when scope is unclear.
- **high-risk**: use `cc-opus-first-pass`, then `cc-opus-review-loop -Mode Plan -Tier high-risk`, then `cc-main-implement -Tier high-risk`, then checkpoint reviews through `cc-opus-review-loop`.

### Checkpoint Triggers

Trigger checkpoint review when:

1. risk increases
2. a milestone boundary is reached
3. direction changes
4. a module or architectural layer boundary is crossed
5. fallback cadence: every 2-4 files, roughly every 80-200 changed lines, or after about 3 small edit rounds

After 2 consecutive clean checkpoint reviews, relax to milestone-only checkpoints until the next risk increase, direction change, or layer crossing.

### Consecutive Failure Rule

If Claude Code fails twice consecutively during one task:

- note `degraded mode`
- continue locally in Codex
- do not retry Claude Code again for that task

### General Orchestration

- Codex still owns final review, verification, and the user-facing response after Claude Code passes.
- If Claude Code is unavailable or unauthenticated, note it briefly and continue locally rather than blocking the task.
