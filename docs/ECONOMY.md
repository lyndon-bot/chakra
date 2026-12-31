# Zen Coin Economy — Final Rules (D-07)

**Status:** D-07 rules approved by the Approver on 2026-12-29. The final ledger and workout rewards
are implemented in the review build; production F-005 activation remains Phase 2.
**Owners:** Design + Infra; Planner keeps the decision record.  
**Related:** [SPEC.md](SPEC.md) §8, [ANALYTICS.md](ANALYTICS.md), [PLAN.md](PLAN.md) D-07/D-50,
[P2.14_OWNER_IMPORT.md](P2.14_OWNER_IMPORT.md), [DESIGN.md](DESIGN.md).

## 1. Currency and ledger

Zen Coins are the in-app points currency. The ledger is local, append-only, and offline.

- Each entry has an immutable source event and a signed amount. The balance is the sum of entries;
  no cached balance is authoritative.
- `balance_after` is stored for audit but is never used instead of the sum.
- A spend that would take the balance below zero is rejected.
- A source event can produce at most one reward entry (idempotency key). Weekly bonuses are keyed
  by their local week and type.
- Entries store a UTC timestamp and a local calendar date. The local date is the device's local day
  at the time of the event; the local week is Monday 00:00 through Sunday 23:59.
- Imported/starter history never creates ledger entries, streaks, or milestones. Only explicit new
  events created in the app earn rewards (D-09).
- **Owner import exception (D-50, added 2026-12-30):** the explicit local owner journal import
  (P2.14) may award the D-07 workout reward for each confirmed dated imported session through
  `ZenEconomyService.recordWorkoutCompletion` with stable `owner_import:` source keys. Those
  `origin=imported` sessions' workout ledger entries count in the ledger and scoreboard streak.
  The exception is scoped strictly to that owner import path: every other imported/starter path
  still never creates ledger entries, streaks, or milestones, and weekly attendance,
  blind-spot-free week, milestone, avatar, and analytics rules are unchanged. See
  [P2.14_OWNER_IMPORT.md](P2.14_OWNER_IMPORT.md).
- Unknown or missing dates do not earn a reward. Do not substitute the current date for a missing
  source date.

## 2. Earning rules

| Event | Reward | Dedupe / condition |
|---|---:|---|
| Workout/exercise completion | Light **10**, Steady **20**, Hard **30** | One entry per completed practice event; the effort tier is the user's Light/Steady/Hard tag |
| Meal with at least 3 colors | **+5** | One entry per meal event; exact nutrition scoring remains D-08 |
| Sleep target met | **+10** | One entry per local night |
| Hydration target met | **+5** | One entry per local day |
| Weekly full attendance | **+50** | At least 3 distinct local workout days in a Monday–Sunday week; once per week |
| Muscle blind-spot-free week | **+30** | At least one completed exercise event for each of the 24 canonical groups in the week; once per week |

The meal, sleep, hydration, weekly-attendance, and blind-spot rows are recorded for their future
features and are **not** live triggers in the exercise review build. The only live reward trigger
there is **Complete practice** on an exercise detail.

### 2.1 Workout event definition in this review build

A workout event is a user-initiated **Complete practice** action on one exercise. It records the
exercise ID/name, the selected Light/Steady/Hard effort tag, a unique source event ID, local date,
and UTC timestamp. It does not use starter or imported workout history to create retroactive
coins. The review UI's "Complete practice" is the only way to earn Zen Coins in this build.

### 2.2 Streak

The scoreboard's **Day streak** is the count of consecutive local calendar days ending today or
yesterday with at least one completed workout event. A missed day ends the streak. The streak is a
display metric and does not itself award Zen Coins.

## 3. Spending

Spending is append-only too: a spend is a negative entry, never an update or delete.

- Philosophy Cards: 20–50 Zen Coins.
- Monkey decorations: priced by their eventual catalog; not implemented.
- Retroactive log: 10 Zen Coins, maximum 2 per local week.
- No spend UI exists in this review build. The ledger rejects a spend that would make the balance
  negative; the guard is implemented even though the UI has not enabled spending yet.

## 4. Milestones and dedupe

Milestone definitions and quote unlocks remain P1.9/P2.6. One source event can unlock at most one
matching economy reward. Weekly attendance and blind-spot bonuses use a week+type key; the
`source_event_id` key covers event-level dedupe. No milestone is auto-awarded from imported
history.

## 5. Review implementation (F-005)

- `lib/review/zen_economy.dart`: final rule constants, append-only ledger model, local JSON store,
  balance/lifetime/practice/streak scoreboard calculations, and the spending guard.
- Device-local file: `zen_ledger.json` in app-support storage. It contains only new local events.
- Live UI: exercise-library/Detail **Complete practice**, Zen Coin HUD, and Zen Coin ledger sheet.
- Recorded but not wired in this review pass: meal, sleep, hydration, weekly attendance, and
  blind-spot-free week triggers. They will connect when their logging features exist.
- Production ledger activation (F-005, Drift schema, migration, scoreboard screens) is still gated
  by the Phase 2 feature dispatch.

## 6. Verification

- Unit tests cover the 10/20/30 mapping, persistence, idempotency, streak calculation, negative
  balance rejection, and the empty initial ledger regardless of starter history.
- No raw body-weight decimals are added to the public starter or ledger files.
- Owner journal import (P2.14/D-50): 18 synthetic-fixture tests cover preview parsing/mapping,
  idempotent session/set/ledger writes, the scoped reward/streak exception, and unchanged default
  imported exclusion; see [P2.14_OWNER_IMPORT.md](P2.14_OWNER_IMPORT.md).
