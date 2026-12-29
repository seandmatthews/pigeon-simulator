# T-257 — A Gate 1b scenario that dies mid-flight is a silent pass

- **Status:** done · **Category:** tooling · **Ring:** found while landing
  the QA pass 2026-12-04 · **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** — (the harness, `tests/sim_test.gd`; the gate script,
  `tools/gate-box.sh`; `VERIFICATION.md` Gate 1b)
- **Refs:** found 2026-12-06 while landing T-250; the evidence is quoted
  below from the run that caught it (the log is not committed — the lines
  are).

## What happens

A scenario that hits a GDScript runtime error part-way through does not
fail Gate 1b. It prints a `SCRIPT ERROR`, reports nothing for itself, and
the run carries on with the next scenario:

```
SCRIPT ERROR: Invalid access to property or key 'radius' on a base object of type 'CylinderMesh'.
   at: _scenario_stadium_complex_dims (res://tests/sim_test.gd:11380)
SIM DATA tailgate_dressing_pins: lots=26 near=9 mid=4 far=13 dressed=374/1374 tents=191 ...
SIM PASS tailgate_dressing_pins
```

That run printed **177 result lines for 178 scenarios** and
`SIM SUMMARY: 1 failure(s)` — the one failure was an unrelated pin move
(`r5_cutover_ledger`). With that pin already re-pinned, the same dead
scenario would have produced `SIM SUMMARY: 0 failure(s)` and, by the
runner's last line (`get_tree().quit(1 if _failures > 0 else 0)`), exit 0.

So "exit 0, 0 failure(s)" does not mean every scenario ran. The catch was
made by eye: the pass count was compared against 178. The three places that
define the gate do not make that comparison:

| Where | Criterion today | A dead scenario |
| ----- | --------------- | --------------- |
| `tests/sim_test.gd` | `_failures` counts `_check` calls only | not counted |
| `VERIFICATION.md` Gate 1b | "Prints one `SIM PASS/FAIL <name>` line per scenario; **pass = exit 0**" | passes |
| `tools/gate-box.sh` | `[ "$SIM_RC" -eq 0 ] && [ "$SIM_FAIL" -eq 0 ]`, then prints `checks=$SIM_PASS` | passes, `checks=177` |

**No recorded result is affected, as far as the records show.** The local
green logs still in scratch (T-238 through T-247) each print their day's
full count — 173, 174, 175, 176, 177, then 178 — with zero script errors,
and the box lines recorded in the tickets match their day too (T-230's
172 / 172, T-242's 177 / 177, T-245 to T-247's 178 / 178). The number was
read each time; nothing enforced it. T-250's pin-red run is the one that
got away from `SIM SUMMARY`, and only because a count was compared by eye.

## Why it matters

Gate 1b is the machine-verified half of "done" (`AGENTS.md`: a ticket is
done when the gates pass). A new leg that crashes on its second day — a
property that does not exist, a null that was never null in the red run —
turns into a permanent green hole for its whole scenario: every pin that
scenario carried stops being checked, across every later ticket, until
someone reads a count. The T-250 case is exactly that shape: the red-before
stopped at the first arm ("no inner face") and never reached the line with
the bad property.

## Fix options (the owner picks at pickup — default in brackets)

- **[A. Count results where they are produced.]** Every scenario call in
  `_run()` goes through a small wrapper that clears a per-scenario report
  counter before the `await` and, after it, fails the run if that scenario
  produced no `_check` result. Exact by construction, and independent of
  names — they do not line up (165 top-level awaited scenarios, 178 result
  lines; a scenario may report under several names, and the reported names
  are not the function names), so neither a method count nor a name
  reconciliation works. The cost is 165 mechanical call-site edits in a
  file other lanes edit too.
- **B. Gate on the log.** `tools/gate-box.sh` and the VERIFICATION recipe
  also require zero `SCRIPT ERROR` lines in the Gate 1b log, and the box
  script requires `checks` to equal a pinned count. One line each; the pinned
  count moves with every ticket that adds a scenario, and a `SCRIPT ERROR`
  is only one of the ways a coroutine can go quiet.
- **C. Both.** A is the law; B's zero-`SCRIPT ERROR` clause is a cheap net
  for anything A misses.

Default: **C**.

## Blast radius

- `tests/sim_test.gd`: `_run()`'s call list and `_check` (mechanical), one
  new self-test — a scratch scenario that deliberately dies must fail the
  run (proven red first, on the harness as it stands today).
- `tools/gate-box.sh`: the Gate 1b criterion.
- `VERIFICATION.md`: the Gate 1b pass definition, and its box recipe.

## Acceptance criteria (proposed)

- [x] A scenario that dies mid-flight fails the run: non-zero exit, and a
      line naming the scenario that never reported
- [x] The self-test above is red on the harness as it stands and green after
- [x] `tools/gate-box.sh` and the VERIFICATION recipe state the same
      criterion; a box run on the pushed commit still passes with all
      scenarios reporting (the criterion is stated in both places — the
      triple, exit 0 / zero `SIM FAIL` / zero `SCRIPT ERROR` — and the gate
      box passed the final worktree commit before sign-off: the workflow's
      gate legs on the Linux box read `import+boot:pass sim:pass
      autoplay:pass`)
- [x] No scenario's own pins change

## Verification (proposed)

Gate 1b — the self-test. Gate 2 and the box — unchanged behaviour, run once.

## Related

T-250 (the leg that found it), T-215 (the box gate), T-211 (the box runner).

**A second shape of silent pass, met the same day (T-248's instance arm):**
not a dead scenario but a live one reading an API that returns a default.
On 4.7.2's headless path `MultiMesh.get_instance_transform` hands back
identity for a MultiMesh built through `set_instance_transform`, so an arm
that read the built instances could not fail: 180 PASS / 0 FAIL on a
mirrored build. Only the red-before showed it. No gate-definition change
catches that class; the red proof is the defence (recorded in T-248).

## Record

Landed direct on the standing "start implementing those tickets"
instruction; option **C** as filed (A is the law, B's zero-`SCRIPT ERROR`
clause is the net).

- **Blast radius, as landed:** `tests/sim_test.gd` (the per-scenario result
  counter `_scenario_checks` bumped inside `_check`; the `_run_scenario`
  wrapper over every top-level call — 170 call sites transformed,
  `await _scenario_x()` → `await _run_scenario(_scenario_x)`, the
  per-scenario comments untouched; the leaf selftest mode + the dying
  scratch scenario + the in-suite `dead_scenario_gate` scenario that boots
  the leaf through `OS.execute` and requires it to FAIL — run LAST because
  it blocks the tree on the nested child's boot); `tools/gate-box.sh` (the
  Gate 1b criterion is now the triple: exit 0, zero `SIM FAIL`, zero
  `SCRIPT ERROR` lines in the log); `VERIFICATION.md` (the Gate 1b pass
  definition states the same triple, the selftest leaf command joins the
  box recipe, the `dead_scenario_gate` table row).
- **Red-before (the harness as it stood, 2026-12-13, this worktree at the
  T-254 merge) — the leaf run:**

  ```
  SCRIPT ERROR: Invalid access to property or key 'pigeon_sim_trap_property' on a base object of type 'CylinderMesh'.
     at: _selftest_dies_mid_flight (res://tests/sim_test.gd:388)
  SIM SUMMARY: 0 failure(s)
  EXIT=0
  ```

  The full pre-fix suite on the same tree read exit 0 / 183 PASS results /
  0 FAIL / 0 SCRIPT ERROR for 170 top-level scenarios. Note the green
  result count is NOT the scenario count on this tree — thirteen scenarios
  print a second result on the green path — so the old eyeball comparison
  had no fixed target to read against; the law counts where the results are
  produced instead. (Also confirmed on this run: a dead coroutine's
  `await` resumes the caller, so the wrapper's read-after-await works.)
- **Green after:** the same leaf run under the law reads
  `SIM FAIL _selftest_dies_mid_flight: reported no result — the scenario
  died mid-flight (T-257)` + `SIM SUMMARY: 1 failure(s)` + `EXIT=1`. The
  full suite under the law reads exit 0 / **184 PASS / 0 FAIL / 0 SCRIPT
  ERROR** — the baseline's 183 PASS lines byte-identical in order, exactly
  one new line (`SIM PASS dead_scenario_gate`: the law's own nested proof
  passing — child rc 1, the trap's `SCRIPT ERROR` present in the captured
  output, the naming line present, no trap-survivor line). Gate 1 (import +
  boot) exit 0 on the final bytes, zero hard errors. The child's stderr is
  captured in-process (`OS.execute` read_stderr) and never reaches the
  run's own log — the parent log's SCRIPT ERROR count stayed 0.
- **The gate box (after the implementing agent's runs):** all three legs
  ran on the Linux box against the final worktree commit before the
  reviewer signed off, per the workflow's own line — `import+boot:pass
  sim:pass autoplay:pass` (Gate 1, Gate 1b under the new triple criterion,
  Gate 2 autoplay). Reported by the run owner; not run by the implementing
  agent (Gate 2 opens a window on the owner's desktop).
