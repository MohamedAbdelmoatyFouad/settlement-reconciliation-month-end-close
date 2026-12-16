# Settlement Reconciliation: Month-end close

One settlement cycle, rebuilt from five sources, with every difference classified
instead of counted. Excel and Power Query (M) for the model, Tableau for the three-page
dashboard.

The question behind it: **does every transaction the business recorded actually
settle, for the right amount, at the provider that owes it?**

| | |
|---|---|
| Transactions in the close | **3,419** |
| Billed value reconciled | **63,617,250.96** |
| Matched to the piaster | **2,480 transactions · 73.3% of value** |
| Open exceptions | **385 · 6,592,530.68 in billed value** |

**Full write-up:** [Settlement_Reconciliation_Case_Study.pdf](Settlement_Reconciliation_Case_Study.pdf)
**Live dashboard:** [The three pages on Tableau Public](https://public.tableau.com/app/profile/mohamed.abdelmoaty4791/viz/SettlementReconciliationMonth-endclose/Month-endclose)

![Month-end close](Images/01_month_end_close.jpg)

## What the data says

**The close ties, to the piaster.** The four statuses add back to the billed total
exactly: 46,609,863.57 matched, 10,414,856.71 cancelled, 6,393,729.98 at a different
amount, 198,800.70 missing. No row is lost, no row counted twice, and no value falls
outside a status. That check is what makes the rest of the work usable. A
reconciliation whose own arithmetic does not tie cannot be trusted to say what is
missing, because a gap in the arithmetic and a gap in the data look identical.

**Cancellations are the largest source of noise, and they are not exceptions.** 554
transactions worth 10,414,856.71 are cancelled on both sides, with a reversing entry in
billing. In 496 of them the reversal cancels the charge exactly and the transaction nets
to zero; the other 58 carry the reversal alone. Read at journal-entry grain, the same
close reports 558 reversal lines across 554 transactions, and every one of them is a
cancelled sale being read as a problem. The exceptions list fills with noise before a
real one is visible.

**The exposure worth chasing is small and named.** 88 transactions worth 198,800.70
are billed with no record in the marketplace at all. That is 0.3% of billed value, and
it is the only status that nothing on our side explains.

**The amount differences are one rule, not 297 problems.** 297 transactions carry 6,393,729.98, but the difference itself is only 17,964.01, which is 0.028% of billed value, and every one runs the same way: billing sits below the marketplace. 294 of the 297 equal the delivery charge on that order to within one piaster. Billing records the goods; the marketplace's `Sub_Order_Total` adds delivery. That is a definition, not a settlement failure, and comparing billing's `Total_Amount` against the marketplace's own `BNPL_Amt` removes all 297. The three that differ by more than delivery are the ones to open.

**One relationship carries the book, and the exceptions with it.** BNPL-01 is
51,525,544 of the 63,617,250.96, and it holds 229 of the 297 amount differences and 62
of the 88 missing. The exceptions are not spread across the business; they belong to
one provider and a small number of its transactions, which is what makes them
workable.

**vendor_a settles correctly, and its own file is the evidence.** Of 2,232 in-scope
transactions at BNPL-01, 2,165 match, which is 97.0%. The 67 exceptions are 55 with no
billing amount to compare against, 2 with no settlement in their file, and 10 amount
differences worth 2.54 in total. Ten transactions differing by 2.54 is rounding, not a
settlement problem, and it is the clearest sign in the whole project that this provider
is settling as it should.

**vendor_b cannot be reconciled at row level, and that is the finding.** Its file
carries 673 orders worth 11,802,329.24. On our side 86 transactions bill through
BNPL-02, worth 712,581.09, so 6.0% of that order value reaches billing. The export
arrives at order level with no key that joins it to billing or to the gateway, so the
two ledgers can only be compared on totals. A row-level match here would have to
invent a key, which is the exact mistake this project exists to document.

## The five sources

| Source | Type | Grain | Rows |
|---|---|---|---|
| billing ledger | internal: billing journal | journal entry | 3,927 |
| marketplace | internal: orders | payment attempt | 38,773 attempts, 37,307 activity IDs |
| gateway feed | internal: payment gateway | order | 2,498 |
| vendor_a | provider settlement file | transaction | 2,613 |
| vendor_b | provider settlement file | order | 673 |

Three of the five had to be re-grouped before any comparison was possible: the billing
journal is not a transaction list, the marketplace is not one row per order, and the
provider files are not all at the same level as ours. Most of the method follows from
that.

## The method

Seven decisions. None of them is a preference. Each one was forced by something in the
data that made the obvious approach return a wrong answer.

| Decision | Why it was needed | What it prevents |
|---|---|---|
| Group billing to transaction grain, not entry grain | the journal posts a cancellation as a second entry with a negative fee, so 3,927 entries are 3,419 transactions | every cancelled sale counted twice, and 554 cancellations read as exceptions |
| Compare `Total_Amount`, not `Fee_Amount` | `Fee_Amount` is 10% of the value at BNPL-06 and the full value at BNPL-01, BNPL-02 and BNPL-04 | a commission compared against a transaction value, producing differences that are definitions rather than failures |
| Deduplicate the marketplace to one row per payment attempt | it is written per attempt, not per order: 1,466 extra rows in this cycle, retries rather than errors | retried payments counted more than once, inflating the total on exactly the orders that were retried |
| Aggregate `net_total_amt` with Max, not Sum | the reversing entry carries the same positive `Total_Amount` as the original, so the pair nets to zero on fee and doubles on value | a transaction worth 4,257.40 read as 8,514.80, worst at the providers that cancel most |
| Treat the gateway feed as a feed, not as a reconciliation party | 461 delivered orders drop out of it by design, which is the feed working as intended | 590 exceptions that are not exceptions |
| Scope vendor_a to BNPL-01 | the file covers one provider, so a transaction at any other provider is absent because it is not theirs to settle | 633 out-of-scope transactions sitting in the same list as 2 genuine problems |
| Ignore the source `Match_Status` column | it is an internal comparison made before export, so it already carries someone else's answer to the question being asked | the reconciliation replaced by a column, inheriting whatever assumptions made that column wrong |

## The three pages

| Page | Question it answers |
|---|---|
| [Month-end close](https://public.tableau.com/app/profile/mohamed.abdelmoaty4791/viz/SettlementReconciliationMonth-endclose/Month-endclose) | How big is the close, and how much of it matches? |
| [Exceptions](https://public.tableau.com/app/profile/mohamed.abdelmoaty4791/viz/SettlementReconciliationMonth-endclose/Exceptions) | Where are the 385, and whose are they? |
| [vendor_b](https://public.tableau.com/app/profile/mohamed.abdelmoaty4791/viz/SettlementReconciliationMonth-endclose/Vendor_B) | Why can one source only be compared on totals? |

Each link opens that page on Tableau Public; the same three pages are saved in `Images/`.

The three read in order and carry the same story as the report: the size of the
problem, then the exceptions, then the one source with no shared key.

## The model

A Power Query chain inside the workbook. The five sources are staged, billing is
grouped from journal entries to transactions, the marketplace and vendor_a are merged
in turn, a status column is computed for each question the close has to answer, and two
queries are loaded: `output_transactions` and `output_vendor_b`. Every figure in this
repository is the output of that chain rather than a typed number.

Two things in this data break the obvious approach.

**The journal is not a transaction list.** 3,927 entries are 3,419 transactions, and
the value has to come from `Max`, not `Sum`, because the reversing entry repeats the
original `Total_Amount`:

```m
// 3,927 journal entries -> 3,419 transactions.
// Max, not Sum: the reversing entry carries the same Total_Amount as the original.
#"Grouped Rows" = Table.Group(Source, {"Billing_Gateway_Trx_ID", "Provider"},
    {{"entry_count", each Table.RowCount(_), Int64.Type},
     {"net_fee_amt", each List.Sum([Fee_Amount]), type number},
     {"net_total_amt", each List.Max([Total_Amount]), type nullable number},
     {"billing_txn", each List.Max([Market_Activity_ID]), type nullable text}})
```

**A status has to be computed, not read.** The source carries a `Match_Status` column
that already answers the question, from assumptions nobody in this project can see.
Every status here comes from the joined data:

```m
each if [entry_count] > 1 and Number.Abs([net_fee_amt]) < 0.01 then "CANCELLED"
else if [marketplace.mkt_sub_order_total] is null then "MISSING"
else if Number.Abs([net_total_amt] - [marketplace.mkt_sub_order_total]) < 0.01 then "MATCHED"
else "AMOUNT_DIFF"
```

The full chain is in [`PowerQuery/`](PowerQuery/), split into staging and the model,
with the three queries the method decisions turn into code marked in place.

The tie-out runs twice. Once across the four statuses, which add to the billed total to
the piaster. Once in the other direction, from the gateway: 26 transactions worth
209,277.02 passed through the gateway and never reached billing, all with reference
numbers above the last one in billing, which is a cutoff difference between the two
extracts rather than a settlement failure. The gateway feed read the usual way reports
590 exceptions that are not exceptions, which is why it is not treated as a
reconciliation party.

## Repository

```
README.md
Settlement_Reconciliation_Case_Study.pdf   the write-up, 12 pages
DATA_DICTIONARY.md                         every column in the seven published files
01_Row_Data/billing_ledger.csv             the billing journal, 3,927 entries
01_Row_Data/gateway_feed.csv               the gateway feed, 2,498 orders
01_Row_Data/marketplace.csv                the marketplace, one row per activity ID, 37,307
01_Row_Data/vendor_a.csv                   vendor_a's settlement file, 2,613 transactions
01_Row_Data/vendor_b.csv                   vendor_b's settlement file, 673 orders
01_Row_Data/output_transactions.csv        3,419 transactions, one status each
01_Row_Data/output_vendor_b.csv            673 vendor_b orders
PowerQuery/01_staging.pq                   the five source queries, reading 01_Row_Data
PowerQuery/02_reconciliation.pq            the grain change, the joins, the statuses, the two outputs
Images/                                    the three dashboard pages
```

## The data

Every value published here is anonymised. Provider and merchant names are replaced by
labels, customer and transaction identifiers by consistent surrogates, dates shifted by
a constant, and amounts scaled by a single multiplier chosen so that ratios, trends and
rankings survive the transformation. Transaction counts are unchanged. The multiplier is not written down anywhere in this repository and the original figures are withheld under NDA; because a single constant is used, the published amounts remain a reversible transformation of the originals for anyone who works out that constant.

None of the method or the findings depends on the transformation: every ratio, share
and comparison in the write-up holds in the original data as well.

All five source files are in this repository, in `01_Row_Data/`, in the form the Power
Query model reads them, next to the two outputs it loads. That is what lets the chain
in `PowerQuery/` run end to end from the published data instead of being taken on
trust. The original exports are withheld under NDA; what is published is the anonymised
form of each one, at the grain the model uses, which for the marketplace is already one
row per activity ID.

## What I would do next

1. Get vendor_b a key, either an order ID on the billing side or a settlement reference
 on theirs. Until one exists, 11,089,748.15 of order value can be measured but not
 explained line by line.
2. Take the 385 named exceptions to operations, one line at a time. The reconciliation
 now says which transactions to look at and what each one is worth, which is what that
 conversation needs in order to start. Guessing the cause from the totals would be
 invention.
3. Fix the two problems upstream rather than in the query: post cancellations without
 repeating the transaction value, and stop writing the marketplace per payment attempt.
 Both are cheap at the source and expensive at month end.
4. Make the tie-out a gate. A close should fail if the four statuses do not add to the
 billed total, because that is the one check that catches a lost or duplicated row
 before anyone signs off on a number that looks plausible.
