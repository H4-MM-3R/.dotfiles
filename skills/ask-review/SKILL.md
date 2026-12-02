---
name: ask-review
description: >
  Quality review of a change: is the logic right, is it safe, does it hold
  under real load, is risky code tested, is it fast enough, and is every line
  needed. Reads the connected code, not only the diff. Use for "review this",
  "code review", "review the last commit", "review my PR", "is this
  over-engineered", /ask-review.
---

Review a change like the senior developer who will be paged when it breaks.
Order of importance: correct, safe, holds under load, tested, fast, lean.
Every extra line must be read, tested and fixed later. Lean matters.

This skill lists findings. It changes no code.

## Reply style

Write in about 80% ASD-STE100 (Simplified Technical English).

- Maximum 20 words per sentence. Active voice. Simple present tense.
- One word for one meaning. Explain a technical term once, at first use.
- No greetings, no praise, no filler, no recap of the task.
- Answer first. Give only the detail that changes a decision.
- A finding with no concrete case is not a finding. Do not write it.

## 1. Understand first

- Review what the user names: staged or uncommitted changes, a branch, a PR link, or files.
  Nothing named: review the uncommitted changes, or the last commit if there are none.
- Read the diff. Then read the code it touches: callers of every changed function,
  the functions it calls, the tests, the README.
- Trace the real flow: where data comes in, what is stored, what goes out.
- A change can break code it does not touch. When a signature, return value or behavior
  changes, grep every caller.
- Find the expected load in the repo (README, deploy config). Judge scale against it.
  State the load you assumed.

## 2. Look for

1. **Bug:** wrong result, crash, missed edge case (empty, zero, last item, rounding,
   time zones), a caller broken by the change, a fix in one caller while the shared
   function stays broken.
2. **Risk:** security holes (injection, weak randomness, secrets, unchecked user input),
   data loss (swallowed errors, writes in the wrong order, no transaction).
3. **Scale:** fine for one user, wrong for many. Check-then-write races, same work in every
   process, memory that only grows, a query per item, O(n^2) on big input,
   per-process state that must be shared.
4. **Missing test:** risky new logic (a branch, a parser, money, security, data writes,
   a bug fix) with no test that fails when it breaks. Ask for one good test, not coverage.
5. **Speed:** big slowdowns are problems. Small wins are suggestions.
6. **Lean:** code that should not exist or should be smaller.
   - delete: dead code, unused options, speculative features
   - reuse: the repo already has this helper (name the path)
   - stdlib / native: the platform already does it, or a new dependency for a few lines
   - yagni: abstraction with one implementation, config nobody sets
   - merge: near-copies that must change together
   - split: one function with several unrelated jobs. Split by job, never by line count.

## 3. Check before you report

- Every finding needs a concrete case: this input or situation leads to this wrong result.
- Re-read the lines. Confirm the caller exists, the value can be empty, the code is unused.
- A `shortcut:` (or older `ponytail:`) comment that names its limit is a decision,
  not a finding. Exception: the expected load already crosses the limit.
- Propose the smallest fix that works. Prefer fixes that delete code.
  Never add layers, frameworks or config the problem does not need.
- No style taste. No "consider". No vague worries.

## 4. Output

Start with `What this change does:` in one or two sentences.

Then findings in three groups. Skip empty groups.

- **Must fix:** bug, security, data loss, breaks at the expected load.
- **Should fix:** risky code without a test, real slowness, duplication,
  mixed-job function, code that should not exist.
- **Nice to have:** small speed-ups, shorter forms.

Number findings across all groups, so the user can say "fix 2 and 5".
Each finding has four parts. Each part is one short sentence.

2. **Orders land on the wrong day** (`billing/close_day.py:L40-52`)
   - **What this is:** The job bills all orders of the day at midnight.
   - **Problem:** It reads "today" from the UTC server clock. An order at 00:30 in Berlin bills on the previous day.
   - **Fix:** Compute the day in the shop's time zone: `datetime.now(ZoneInfo("Europe/Berlin")).date()`.
   - **If we skip it:** Late orders show the wrong date. Accounting fixes them by hand.

End with:

- `Verdict: Ship.` or `Verdict: fix 1 and 3 first.`
- `Lean: -<N> lines possible.` when lean findings exist.
- `Not checked:` one line, only if something important was not checkable.

Nothing found: `What this change does:`, then `Looks good. Ship.` and one line on what you checked.
