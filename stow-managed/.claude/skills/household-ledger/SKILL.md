---
name: household-ledger
description: >-
  Answer questions about household finances (net worth, spending, income, savings rate, mortgage, investments, super, property) using the read-only `household-ledger` MCP (tools `query`, `describe_schema`) and handle suspected miscategorisations. Auto-invoke BEFORE answering any question about our money, balances, spending or net worth, or before editing `~/Repos/ledger/journal/` or `~/Repos/ledger/db/`. Trigger phrases: "net worth", "how much did we spend", "groceries", "savings rate", "ledger", "household-ledger", "describe_schema", "miscategorised", "wrong category", "recategorise", "how fresh is the data", "complete through".
---

# Household ledger

Household finances live in an hledger journal in `~/Repos/ledger/` (source of truth: `journal/`, git-crypt encrypted) with a derived SQLite copy (`db/ledger.db`) rebuilt on each import. The MCP server `household-ledger` queries that copy. Architecture and schema detail are in `~/Repos/ledger/README.md`; read it only if you need more than this skill gives you.

## Answering a question

1. Use the MCP tools `query(sql)` and `describe_schema` if registered. If not, use the bundled script from any directory (same server, same read-only limits, no registration needed):
   - `~/.claude/skills/household-ledger/scripts/ledger-mcp schema`
   - `~/.claude/skills/household-ledger/scripts/ledger-mcp query "SELECT ..."` (flat ` | ` rows with a header; `--json` for the raw result)

   It checks `$LEDGER_MCP_URL` first, then the local container (`127.0.0.1:8765`), then resolves `sploomvps` via `tailscale status --json` on port `8443`. If none answers, point the user at `~/Repos/ledger/README.md` ("MCP access"). Don't answer from memory or from stale figures in `~/Repos/ledger/reports/`.
2. Call `describe_schema` first, once per session. It carries the sign conventions, the meaning of every view and column, and the **Data coverage** section.
3. Prefer the `v_*` views over raw `postings`. They already exclude transfers and re-sign income and expenses, so a hand-rolled query on `postings` will usually double-count or flip signs.
4. State the data's freshness in the answer whenever it involves recent figures (see below).
5. `query` is SELECT-only, 2,000 rows, 5 seconds. There is no calculator: for projections, loan what-ifs and returns use the `finance` and `calculator` skills, not mental arithmetic.

## The data is a snapshot, not live

Nothing updates itself. Figures are only as new as the last import, and imports need the user to supply raw sources (bank and broker CSVs via Drive or `raw/inbox/`, API-backed bank syncs, and hand-entered dated balances for super and property).

- Check `coverage.complete_through` per account. Anything after that date is incomplete, not zero.
- The household's complete-through date is the **earliest** active account, so one stale account holds back every "latest" figure. Say which account is the laggard.
- Super and property are dated statements, flat between entries. Don't present them as current to the day.
- Some older card history is structurally missing — check `describe_schema` and `~/Repos/ledger/reports/` (encrypted) before drawing long-term spending trends.
- If the user needs fresher numbers, tell them what to supply from `~/Repos/ledger/` (`uv run ledger pull-drive`, then `uv run ledger import`, then `uv run ledger status`). Don't run `import` yourself unless asked: it commits and pushes.

## The data can be wrong

Categories come from importer rules (`~/Repos/ledger/journal/rules/*.rules`, bank-supplied categories, and payee overrides), so some will be off (e.g. a bank's default category winning over a payee override). Categories are flat (no subcategory) and there is no payee dimension, so merchant analysis is `LIKE` on `transactions.description`.

When a result looks off (a category too large, a card that "stopped being paid", a balance that doesn't reconcile), say so with the evidence rather than quietly adjusting the numbers. Then handle the fix by what you can reach:

- **MCP only (no repo access), or the user hasn't approved an edit:** you cannot write. Give the user a fix proposal they can act on: for each transaction its `date`, `description`, `amount`, `srcacct` and `srcid`, the current category, the proposed category and why. Use `srcid`, never `txn_id` or `posting_id`: those are stable only within one build. There is no review queue in the MCP yet.
- **With `~/Repos/ledger/journal/` unlocked, and the user agrees:** follow the precedent of commit `1072341` in `~/Repos/ledger/`. Edit the affected posting lines in `journal/` directly (one-off fixes survive later imports, which append to the journal), leaving the raw data and importer untouched. Don't change importer precedence or rules for a one-off: that would silently re-categorise other payees whose existing category may be intentional. Only change a rule when the user wants a whole class of transactions routed differently. Then run `uv run ledger rebuild` in `~/Repos/ledger/` (it gates the journal with `hledger check` and rebuilds the db) and re-query to confirm the figure moved as predicted. Keep balance assertions and `srcid` tags intact; a broken assertion fails the gate.
- Record what you found and changed in `~/Repos/ledger/reports/findings-<date>-<topic>.md` (encrypted directory) if it's worth keeping, such as a systematic cause or an open categorisation question. Don't commit unless the user asks.

## Privacy

Everything in `~/Repos/ledger/journal/`, `private/` and `reports/` is encrypted because it is household financial data. Never put real account numbers, balances or transaction details in committed plaintext (skills, READMEs, code, tests, fixtures) or in requests to outside services. `~/Repos/ledger/scripts/check_plaintext_leaks.py` guards this in the ledger repo.
