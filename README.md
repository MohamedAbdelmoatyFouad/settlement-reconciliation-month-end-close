# Settlement Reconciliation: Month-end close

One settlement cycle, rebuilt from five sources, with every difference
classified instead of counted. Excel and Power Query (M) for the model, Tableau
for the three-page dashboard.

The question behind it: **does every transaction the business recorded actually
settle, for the right amount, at the provider that owes it?**

| | |
|---|---|
| Transactions in the close | **3,419** |
| Billed value classified | **63,617,250.96** |
| Matched within the 0.01 tolerance | **2,480 transactions · 73.3% of value** |
| Marketplace exceptions under review | **385 · 6,592,530.68 in billed value** |

**Full write-up:**
[Settlement_Reconciliation_Case_Study.pdf](Settlement_Reconciliation_Case_Study.pdf)
**Live dashboard:** [The three pages on Tableau
Public](https://public.tableau.com/app/profile/mohamed.abdelmoaty4791/viz/SettlementReconciliationMonth-endclose/Month-endclose)

![Month-end close](Images/01_month_end_close.jpg)

## What the data says

**The close ties, to the piaster.** The output has 3,419 unique billing
references, and the four statuses partition those transactions: 46,609,863.57
matched, 10,414,856.71 cancelled, 6,393,729.98 at a different amount, 198,800.70
missing, and their amounts sum to 63,617,250.96. That is an internal tie-out,
not proof of source completeness or settlement. A reconciliation whose own
arithmetic does not tie cannot be trusted to say what is missing, because a gap
in the arithmetic and a gap in the data look identical.

**Cancellations are the largest source of noise, and they are not exceptions.**
The billing rule classifies 554 transactions carrying 10,414,856.71 of billed
value as cancelled. Fees net to zero on 496 of them and are negative on 58; of
those 58, 49 have one journal entry and nine have several. Overall, 558 journal
lines carry a negative fee. The classification does not establish cancellation
on the marketplace or the provider side; it establishes what billing recorded.

**88 transactions worth 198,800.70 have no usable marketplace match.** That is
0.3% of billed value. 82 have no activity ID available in the grouped billing
input, and six have an ID but no matching marketplace row. 75 of the 88 also
have no recorded billed amount.

**The amount differences are one rule, not 297 problems.** All 297 have billing
below the marketplace total; the gap itself totals 17,964.01, which is 0.028% of
billed value. On 294 of them the gap is exactly the marketplace's own order total
minus its goods subtotal, which is the delivery the marketplace adds, and on 262
of those it also equals that order's `Order_Shipping_Amt` exactly. Billing records
the goods; the marketplace's `Sub_Order_Total` adds delivery. The other three gaps
are not the delivery and total 580.92. Comparing billing's `Total_Amount` against
the marketplace's own `BNPL_Amt` brings all 297 within one piaster, which supports
reviewing the definition first rather than assuming a settlement failure.

**One relationship carries the book, and the exceptions with it.** BNPL-01
accounts for 51,525,543.98 of billed value, 229 of the 297 amount differences
and 62 of the 88 missing. That is 291 of the 385 exceptions; the other 94 sit
with other providers. The exceptions are concentrated enough to be workable.

**vendor_a matches within tolerance on 97.0% of its in-scope lines.** 2,165 of
2,232 in-scope BNPL-01 transactions match within 0.01. The other 67 are 55 with
no billed amount, two without a usable vendor_a amount and ten amount
differences. For those ten, billing exceeds vendor_a by 2.54 in total. The
differences are measured; the data do not establish their cause or certify
settlement.

**vendor_b cannot be reconciled at row level, and that is the finding.** Its
file carries 673 orders worth 11,802,329.24. Billing separately records 86
BNPL-02 transactions worth 712,581.09. The billing total is 6.0% of vendor_b
order value and the aggregate difference is 11,089,748.15. Without a shared key
those are comparisons of totals, not a match rate, not an amount owed, and not
evidence that any particular order went unbilled. The export arrives at order
level with no key that joins it to billing or to the gateway. A row-level match
here would have to invent a key, which is the exact mistake this project exists
to document.

## The five sources

| Source | Type | Grain | Rows |
|---|---|---|---|
| billing ledger | internal: billing journal | journal entry | 3,927 |
| marketplace | internal: orders | payment attempt | 38,773 attempts, 37,307 activity IDs |
| gateway feed | internal: payment gateway | order | 2,498 |
| vendor_a | provider settlement file | transaction | 2,613 |
| vendor_b | provider settlement file | order | 673 |

Two of the five had to be re-grouped before any comparison was possible: billing
was grouped by billing reference and provider, and the marketplace by activity
ID. The published marketplace CSV is attempt-level, 38,773 rows; the query
groups it to 37,307 distinct `Market_Activity_ID`s using the maximum numeric
`Sub_Order_Total`, which is 1,466 extra rows across 1,441 repeat-ID groups. Most
of the method follows from that.

## The method

Seven decisions. None of them is a preference. Each one was forced by something
in the data that made the obvious approach return a wrong answer.

| Decision | Why it was needed | What it prevents |
|---|---|---|
| Group billing to transaction grain, not entry grain | the journal posts a cancellation as a second entry with a negative fee, so 3,927 entries are 3,419 transactions | repeated journal entries, including reversals, inflating transaction counts |
| Compare `Total_Amount`, not `Fee_Amount` | on all positive rows with both amounts present, BNPL-06's fee is 10% within 0.01, and the fee equals the full amount at BNPL-01, BNPL-02 and BNPL-04 | a commission compared against a transaction value, producing differences that are definitions rather than failures |
| Group marketplace attempts to one row per activity ID | it is written per attempt, not per order: 1,466 extra rows across 1,441 repeat-ID groups, and `Sub_Order_Total` is constant within them | retried payments counted more than once, inflating the total on exactly the orders that were retried |
| Aggregate `net_total_amt` with Max, not Sum | repeated entries may carry the same positive `Total_Amount`, so the pair nets to zero on fee and doubles on value | a transaction worth 4,257.40 read as 8,514.80, worst at the providers that cancel most |
| Treat the gateway feed as a feed, not as a reconciliation party | 461 distinct DELIVERED billing references have no matching gateway reference across the journal, including cancellations; 455 of the 590 non-cancelled gateway-missing rows are DELIVERED, and the remaining 135 are not explained by delivery | 590 exceptions that are not exceptions |
| Scope vendor_a to BNPL-01 | the file covers one provider, so a transaction at any other provider is absent because it is not theirs to settle | 633 other-provider rows in the same list as 67 BNPL-01 rows that need review, two of which lack a vendor_a amount |
| Ignore the source `Match_Status` column | the exported status is an upstream comparison made before export, so it already carries someone else's answer to the question being asked | the reconciliation replaced by a column, inheriting whatever assumptions made that column wrong |

## The three pages

| Page | Question it answers |
|---|---|
| [Month-end close](https://public.tableau.com/app/profile/mohamed.abdelmoaty4791/viz/SettlementReconciliationMonth-endclose/Month-endclose) | How big is the close, and how much of it matches? |
| [Exceptions](https://public.tableau.com/app/profile/mohamed.abdelmoaty4791/viz/SettlementReconciliationMonth-endclose/Exceptions) | Where are the 385, and whose are they? |
| [vendor_b](https://public.tableau.com/app/profile/mohamed.abdelmoaty4791/viz/SettlementReconciliationMonth-endclose/Vendor_B) | Why can one source only be compared on totals? |

Each link opens that page on Tableau Public; the same three pages are saved in
`Images/`.

The three read in order and carry the same story as the report: the size of the
problem, then the exceptions, then the one source with no shared key.

## The model

A Power Query chain inside the workbook. The five sources are staged, billing is
grouped from journal entries to transactions, the marketplace and vendor_a are
merged in turn, a status column is computed for each question the close has to
answer, and two queries are loaded: `output_transactions` and `output_vendor_b`.
The model loads those two outputs; the additional diagnostic comparisons in the
write-up are computed from the published inputs.

Two things in this data break the obvious approach.

**The journal is not a transaction list.** 3,927 entries are 3,419 transactions, and
the value has to come from `Max`, not `Sum`, because the reversing entry repeats
the original `Total_Amount`:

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
that already answers the question, from assumptions nobody in this project can
see. Every status here comes from the joined data:

```m
each if [entry_count] > 1 and Number.Abs([net_fee_amt]) < 0.01 then "CANCELLED"
else if [marketplace.mkt_sub_order_total] is null then "MISSING"
else if [net_total_amt] is number and Number.Abs([net_total_amt] - [marketplace.mkt_sub_order_total]) < 0.01 then "MATCHED"
else "AMOUNT_DIFF"
```

The full chain is in [`PowerQuery/`](PowerQuery/), split into staging and the
model, with the three queries the method decisions turn into code marked in
place.

The tie-out runs twice. Once across the four statuses, which add to the billed
total to the piaster. Once in the other direction, from the gateway: after
excluding the malformed blank-key line, the anti-join by activity ID finds 26
gateway transactions worth 209,277.02 absent from billing. Their reference
numbers follow the last reference in billing, which suggests a cutoff between
the two extracts but does not prove one. The gateway feed read the usual way
reports 590 exceptions that are not exceptions, which is why it is not treated
as a reconciliation party.

## Repository

```
README.md
Settlement_Reconciliation_Case_Study.pdf   the write-up, 12 pages
DATA_DICTIONARY.md                         every column in the seven published files
01_Row_Data/billing_ledger.csv             the billing journal, 3,927 entries
01_Row_Data/gateway_feed.csv               the gateway feed, 2,498 orders
01_Row_Data/marketplace.csv                the marketplace, attempt-level: 38,773 rows, 37,307 activity IDs
01_Row_Data/vendor_a.csv                   vendor_a's settlement file, 2,613 transactions
01_Row_Data/vendor_b.csv                   vendor_b's settlement file, 673 orders
01_Row_Data/output_transactions.csv        3,419 transactions, one status each
01_Row_Data/output_vendor_b.csv            673 vendor_b orders
PowerQuery/01_staging.pq                   the five source queries, reading 01_Row_Data
PowerQuery/02_reconciliation.pq            the grain change, the joins, the statuses, the two outputs
Images/                                    the three dashboard pages
```

## The data

**Portfolio demonstration using masked data; figures and dates have been
transformed for confidentiality. This is not an operational settlement report.**

Provider and merchant names are replaced by labels, customer and transaction
identifiers by consistent surrogates, dates are shifted by a constant, and
amounts are scaled by a single multiplier. Transaction counts are unchanged. The
multiplier is not written down anywhere in this repository and the original
figures are withheld under NDA; because a single constant is used, the published
amounts remain a reversible transformation of the originals for anyone who works
out that constant. Masking is not proof of anonymity: rounding and the
one-piaster tolerance can change which rows match, so the published figures are
not a substitute for the original close.

All five source files are in this repository, in `01_Row_Data/`, in the form the
Power Query model reads them, next to the two outputs it loads. That is what
lets the chain in `PowerQuery/` be followed from the published data instead of
taken on trust. The original exports are withheld under NDA; what is published
is the masked form of each one. Native Excel refresh from this repository has
not been verified, so the queries are published as the documented model rather
than a turnkey rebuild.

## What I would do next

1. Get vendor_b a key, either an order ID on the billing side or a settlement reference
on theirs. Until one exists, 11,089,748.15 of order value can be measured but
not explained line by line.
2. Start triage with the 88 missing-marketplace cases, and review the comparison field used for the 297 amount differences. The reconciliation now says which transactions to look at and what each one is worth, which is what that conversation needs in order to start. Guessing the cause from the totals would be invention.
3. Fix the two problems upstream rather than in the query: post cancellations without repeating the transaction value, and publish a separate per-activity marketplace view for reconciliation while keeping the attempt log. Both are cheap at the source and expensive at month end.
4. Make the tie-out a gate. A close should fail if the four statuses do not add to the billed total, because that is the one check that catches a lost or duplicated row before anyone signs off on a number that looks plausible. Add a second gate before it: check source key coverage and uniqueness, then reconcile each status subtotal to the grouped billed total.
