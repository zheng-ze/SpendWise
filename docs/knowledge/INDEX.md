# Knowledge Base Index

Last reconciled: 2026-12-09

One comprehensive entry per feature. Read the relevant entry before planning or changing a
feature; it records the final implementation, key files, interactions, navigation, APIs, gotchas,
and requirements from the current diff rather than requiring a scan of the whole codebase.

This index is a link list with one-line descriptions. Shared domain vocabulary lives in
`CONTEXT.md`; the behavior contracts and the decisions behind them live in the feature entries
themselves. Feature entries fold in still-current legacy material when a feature touches it.

| Feature | Entry |
|---|---|
| Domain models, `LedgerState`, lifecycle machine | [ledger-and-money-model.md](ledger-and-money-model.md) |
| Runtime hub, event bus, analysis cache, boot, save state, seeding | [ledger-runtime.md](ledger-runtime.md) |
| Persistence (Drift store, coalescing, replay) | [persistence.md](persistence.md) |
| Recurring plans, occurrences, plan-generated entry recognition, accounting, analysis, Plans outlook (Safe to spend, Subscriptions, Plans cash flow) | [recurring-plans-and-accounting.md](recurring-plans-and-accounting.md) |
| Budgets, retained open/desktop detail panes and phone route reconciliation | [budgets.md](budgets.md) |
| Categories and the on-device category classifier | [categories-and-classification.md](categories-and-classification.md) |
| Transactions list (shell History destination; scoped lists in Money) and entry form, with the History month tiles (Biggest entries, By account) | [transactions-ui.md](transactions-ui.md) |
| Trends page hosted by History and category drill-down | [stats-and-analysis-ui.md](stats-and-analysis-ui.md) |
| Overview screen: Today, This month, Recent entries, Top categories, Card statement, Coming up, Budget watch, Insights, Spending over time, Account balances, Savings pocket, Week so far, Safe to spend, Pace vs usual, Subscriptions, and Edit Overview | [overview-ui.md](overview-ui.md) |
| Money host with Budgets, Accounts, and Plans segments, and account/pocket forms | [accounts-ui.md](accounts-ui.md) |
| Settings: categories, recycle bin, Money Manager import row, device-local display preferences | [settings-ui.md](settings-ui.md) |
| Money Manager import: picker, .xlsx reader, parsing, ledger builder, atomic replacement and rollback | [money-manager-import.md](money-manager-import.md) |
| Receipt OCR entry | [ocr-receipt-entry.md](ocr-receipt-entry.md) |
| End-to-end integration flows and their runner | [integration-flows.md](integration-flows.md) |
| UI framework (MVVM, Flow, Step, shell pane retention, route-owned sheets, theme and component kit) | [ui-framework-mvvm.md](ui-framework-mvvm.md) |

## Conventions

- One file per feature, kebab-case slug. Expand an entry rather than splitting its capabilities.
- Each entry carries exactly one `Last reconciled:` marker below its title.
- Every module-interaction, gotcha, and requirement claim cites a file path, symbol name, or
  commit SHA. A claim without a source is a guess, not knowledge.
- These entries describe the shipped implementation. A plan can settle differently than it ships;
  the reconciliation marker signals possible staleness and does not guarantee every sentence is
  current.
