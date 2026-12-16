# Data dictionary

Seven files in `01_Row_Data/`, all anonymised: the five sources the model reads and
the two outputs it loads. Column names and status values are the labels used
throughout the report and the dashboard.

| File | Rows | Grain |
|---|---|---|
| `01_Row_Data/billing_ledger.csv` | 3,927 | one billing journal entry |
| `01_Row_Data/gateway_feed.csv` | 2,498 | one gateway order |
| `01_Row_Data/marketplace.csv` | 38,773 | one marketplace attempt, 37,307 activity IDs after dedupe |
| `01_Row_Data/vendor_a.csv` | 2,613 | one vendor_a settlement line |
| `01_Row_Data/vendor_b.csv` | 673 | one vendor_b order |
| `01_Row_Data/output_transactions.csv` | 3,419 | one billing transaction |
| `01_Row_Data/output_vendor_b.csv` | 673 | one vendor_b order |

The two `output_` files are the direct output of the Power Query model in
[`PowerQuery/`](PowerQuery/). The five source files are what the model reads, so the
chain can be rerun from this repository rather than taken on trust.

**Dates.** `billing_ledger`, `gateway_feed` and `vendor_a` carry their date columns as
the Excel serial numbers the workbook holds, so the values are exactly what the model
sees. `vendor_b` carries `order_placed_date` as an ISO date, because the vendor_b query
converts that column to `type date`.

**Blank cells** are nulls. The one exception is `order_refund_date` in the two vendor_b
files, which the source populates with `0` or a stray number as well as with dates;
those are left exactly as they are and no measure uses the column.

## billing_ledger.csv

The billing journal, 3,927 entries. One row per accounting entry, not per transaction:
3,419 transactions post 3,927 entries, because a cancellation posts a reversing entry.

| Column | Type | Description |
|---|---|---|
| `Account_Num` | text | Surrogate account identifier, `ACCT-00001` onwards. 17 accounts. |
| `Billing_Start_Date` | number | Excel serial date. |
| `Fee_Amount` | decimal | The fee posted on the entry. Negative on the reversing entry of a cancellation: 558 entries across 554 transactions. |
| `Billing_Gateway_Trx_ID` | text | Surrogate for the gateway reference the journal carries for the transaction, `PTX-0000001` onwards. 3,419 distinct across the 3,927 entries: this is the transaction key. |
| `Provider` | text | `BNPL-01` to `BNPL-09`. |
| `Valid_From_Date` | number | Excel serial date. |
| `Market_Activity_ID` | text | Surrogate marketplace activity identifier, `MAID-0000001` onwards. Blank on 142 entries. |
| `Gateway_Trx_ID` | text | Surrogate gateway reference, as above. Blank on 97 entries. |
| `BNPL_PROVIDER` | text | Provider label repeated from the gateway side. Blank on 97 entries. |
| `Market_order_status` | text | Order status on the marketplace side, 19 values, mostly `NO_PENDING_ACTION`, `DELIVERED`, `FAILED`, `REMOVED`, `CANCELED`. Blank on 142 entries. |
| `BNPL_AGGREGATOR` | text | `gateway` on 3,830 entries, blank on 97. |
| `Total_Amount` | decimal | Transaction value. Blank on 97 entries, and repeated unchanged on a cancellation's reversing entry, which is why the model takes `Max` and never `Sum`. |
| `Payment_Method` | text | `BNPL`. |
| `Payment_Status` | text | `Paid` (3,162) or `Refunded` (668). |
| `Payment_Date` | number | Excel serial date. Blank on 97 entries. |
| `Match_Status` | text | The source's own comparison, made before export: `MATCHED` (3,667), `AMOUNT_MISMATCH` (111), `BILLING_ONLY` (97), `LATE_OCC` (52). The model ignores it and computes every status from the joined data; see decision 7 in the report. |

## gateway_feed.csv

The payment gateway feed, 2,498 orders.

| Column | Type | Description |
|---|---|---|
| `Billing_Order_ID` | text | Surrogate billing order identifier, `SO-00000001` onwards. |
| `Billing_Order_Num` | text | Surrogate order number, `SON-0000000001` onwards. |
| `Billing_Order_Status` | text | `Complete` (2,120), `Cancelled` (176), `Failed Validation` (112), `Waiting Payment` (69), `Submitted` (10), `Pending` (10). |
| `Billing_Order_Date` | number | Excel serial date. |
| `Market_Activity_ID` | text | Surrogate marketplace activity identifier. Blank on 1 row, the stray line described below. |
| `Shop_Id` | text | Surrogate shop identifier. Blank on 287 rows. |
| `Receipt_No` | text | Surrogate receipt number. Blank on 287 rows. |
| `Admin_Fees` | decimal | Fee charged on the order. Blank on 287 rows. |
| `Article_Price` | decimal | Article price. Blank on 287 rows. |
| `Return_Flag` | text | `N` (2,495) or `Y` (2). |
| `Return_Date` | number | Excel serial date, populated on 2 rows. |
| `Transaction_Date` | number | Excel serial date. |
| `Market_Activity_ID_1` | text | The same activity identifier again, duplicated by the export. |
| `Gateway_Trx_ID` | text | Surrogate gateway reference. |
| `BNPL_PROVIDER` | text | `BNPL-01` to `BNPL-09`. |
| `BNPL_AGGREGATOR` | text | `gateway`. |
| `Total_Amount` | decimal | Order value as the gateway recorded it. |
| `Payment_Method` | text | `BNPL`. |
| `Payment_Status` | text | `Paid` (2,362) or `Refunded` (135). |
| `Order_Status` | text | Fulfilment status, 11 values, mostly `NO_PENDING_ACTION` (2,150). |
| `shipping_method` | text | `storePickUp` (2,185) or `homeDelivery` (312). |
| `Down_Payment_Amount` | decimal | Zero on every row. |

The last row is a stray line from the export: `SO-00002498` with a date sitting in
`Billing_Order_Status`, `0` in `Billing_Order_Date` and every other field empty. It is
published as it arrives. It carries no amount, so it does not move any figure; it is
the one row the gateway anti-join returns with nothing in it, which is why the
cutoff difference in the report counts 26 transactions rather than 27.

## marketplace.csv

The raw attempt-level marketplace export: 38,773 rows and 24 columns, one row per attempt. The model deduplicates it to one row per `Market_Activity_ID` before anything is compared, which gives the 37,307 activity IDs the report works with. The other 22 columns are the export's own fields (promo codes, bank transaction ids, item prices, cash-on-delivery flags); the model does not read them and none of them moves a figure.

| Column | Type | Description |
|---|---|---|
| `Market_Activity_ID` | text | Surrogate marketplace activity identifier. Repeats across attempts; 37,307 distinct values. |
| `Sub_Order_Total` | decimal | Order value on the marketplace side. The model takes the maximum across the attempts for that activity and calls it `mkt_sub_order_total`. Blank on 1 row. |
| `Order_Shipping_Amt` | decimal | Delivery charge on the order. This is what the 297 amount differences equal. |
| `BNPL_Amt` | decimal | The BNPL amount, populated on BNPL orders only. Comparing billing's `Total_Amount` against this column removes all 297 amount differences. |
| `Eshop_Activity_Status_Desc` | text | Order status on the marketplace side. |

## vendor_a.csv

vendor_a's settlement file, 2,613 lines. Covers `BNPL-01` only.

| Column | Type | Description |
|---|---|---|
| `Merchant` | text | Merchant label. `GO` on 2,611 rows, `MERCHANT-15` on 2. |
| `Branch` | text | Branch label. `GO Branch` on 2,611 rows, `BRANCH-003` on 2. |
| `Settlement_Ref` | text | Surrogate settlement reference, `SET-0000000001` onwards. Blank on 416 rows. |
| `Purchase_Date` | number | Excel serial date. |
| `Payment_Date` | number | Excel serial date. Blank on the same 416 rows as `GL_Status`. |
| `GL_Status` | text | `SETTLED` (2,197), blank (416). |
| `Gateway_Trx_ID` | text | Surrogate gateway reference, the key this file shares with billing. 2,612 distinct; blank on 1 row. |
| `Purchase_Code` | text | Surrogate purchase code, `PUR-0000000001` onwards. |
| `Product_Price` | decimal | Product price. |
| `Financed_Amount` | decimal | Amount vendor_a financed, compared against the billing transaction value. |
| `Tenor` | integer | Instalment tenor in months: 18 on 2,243 rows, 12 on 185, 15 on 66, 9 on 34, 6 on 47, 3 on 26, and a few at 1 and 24. |
| `Rebate_Amount` | decimal | Rebate charged. |
| `Cashback` | decimal | Cashback, zero on every row in this extract. |
| `Net_Amount` | decimal | Net amount after rebate. Blank on 416 rows. |
| `Status` | text | `NORMAL` (2,190) or `REFUNDED` (423). |
| `Partial_Refund_Amount` | decimal | Zero on every row in this extract. |
| `description` | text | `Ecommerce` on every row. |

## vendor_b.csv

vendor_b's settlement file, 673 orders, exactly as the export arrives: order level,
with no key that joins it to billing or to the gateway.

| Column | Type | Description |
|---|---|---|
| `Merchant` | text | Constant in this extract. |
| `Branch` | text | Constant in this extract. |
| `Order_ID` | text | Surrogate order identifier, `VBO-0000001` onwards. Unique across the 673 rows. |
| `order_placed_date` | date | ISO date, shifted by the same constant as every other date in the project. |
| `order_status` | text | `COMPLETED` (591) or `REFUNDED` (82). |
| `order_refund_date` | date, number or blank | Populated on the 82 refunded orders. On completed orders the source holds `0`, a blank, or in six cases a stray number; those are left exactly as they are and no measure uses this column. |
| `order_amount` | decimal | Order value. Zero on the 82 refunded orders. |
| `actual_paid_amount` | decimal | What the customer actually paid. |
| `admin_fees` | decimal | Fee charged on the order. Zero on 668 rows. |
| `rebate` | decimal | Rebate rate. `0.14` on 621 rows, `0.09` on 25, `0.11` on 17, `0` on 10. |

The 673 orders total 11,802,329.24 of order value. The 82 refunded orders carry
1,709,049.19 of paid value, which is part of why order value and settled value move
apart, but only about a seventh of the 11,089,748.15 gap.

This file has no key that joins it to `output_transactions.csv`. It is published at
order level because that is the grain it arrives at, and the missing key is the finding
rather than a defect in the export.

## output_transactions.csv

3,419 rows, one per billing transaction.

| Column | Type | Description |
|---|---|---|
| `Billing_Gateway_Trx_ID` | text | Surrogate for the gateway reference the billing journal carries for the transaction, `PTX-0000001` onwards. Unique across the 3,419 rows. |
| `Provider` | text | `BNPL-01` to `BNPL-09`. `BNPL-01` is vendor_a's provider. `BNPL-02` is the provider vendor_b bills through. |
| `entry_count` | integer | Journal entries behind the transaction. 1 for a normal sale, 2 when a cancellation is posted as a reversing entry (503 rows), 3 or 4 on one row each. 2,914 rows carry a single entry. |
| `net_total_amt` | decimal | Transaction value at transaction grain: the maximum `Total_Amount` across the entries, never the sum. Null on 89 rows where billing holds no amount (75 of them `MISSING`, 14 `CANCELLED`). |
| `status` | text | `MATCHED`, `CANCELLED`, `AMOUNT_DIFF` or `MISSING`. Exactly one per row, and the four add back to the billed total. |
| `va_status` | text | Outcome against the vendor_a file. `VA_MATCHED`, `VA_MISSING`, `VA_NO_BILLING_AMOUNT`, `VA_AMOUNT_DIFF`, `OUT_OF_SCOPE` (another provider, so absent from the file by definition) or `CANCELLED`. |
| `gateway_status` | text | Whether the transaction appears in the gateway feed: `GATEWAY_MATCHED`, `GATEWAY_MISSING` or `CANCELLED`. Not an exception list, see section 4.5 of the report. |

### How each status is decided

| Status | Rule |
|---|---|
| `CANCELLED` | the fees net negative, or more than one journal entry and the fees net to zero (`sum(Fee_Amount) < 0` or `abs(sum(Fee_Amount)) < 0.01`) |
| `MISSING` | no marketplace row for the transaction's activity ID |
| `MATCHED` | marketplace value within 0.01 of the transaction value |
| `AMOUNT_DIFF` | present on both sides, at a different amount |

### What the file adds up to

| `status` | Rows | `net_total_amt` |
|---|---|---|
| `MATCHED` | 2,480 | 46,609,863.57 |
| `CANCELLED` | 554 | 10,414,856.71 |
| `AMOUNT_DIFF` | 297 | 6,393,729.98 |
| `MISSING` | 88 | 198,800.70 |
| **Total** | **3,419** | **63,617,250.96** |

The total is the billed value in the report, to the piaster.

| `va_status` | Rows |
|---|---|
| `VA_MATCHED` | 2,165 |
| `OUT_OF_SCOPE` | 633 |
| `CANCELLED` | 554 |
| `VA_NO_BILLING_AMOUNT` | 55 |
| `VA_MISSING` | 2 |
| `VA_AMOUNT_DIFF` | 10 |

| `gateway_status` | Rows |
|---|---|
| `GATEWAY_MATCHED` | 2,275 |
| `GATEWAY_MISSING` | 590 |
| `CANCELLED` | 554 |

The 590 `GATEWAY_MISSING` rows are delivered orders that left the feed by design: 455
of them are `DELIVERED` in the billing journal. They are not settlement exceptions,
which is why the gateway feed is not used as a completeness test.

| `Provider` | Rows |
|---|---|
| `BNPL-01` | 2,620 |
| `BNPL-04` | 397 |
| `BNPL-06` | 112 |
| `BNPL-05` | 96 |
| `BNPL-02` | 86 |
| `BNPL-07` | 58 |
| `BNPL-09` | 26 |
| `BNPL-03` | 18 |
| `BNPL-08` | 6 |

## output_vendor_b.csv

673 rows, one per vendor_b order, with the same ten columns as `vendor_b.csv` and the
same values. The query's only step is the `order_placed_date` type change.

## Anonymisation

Provider and merchant names are replaced by labels, customer and transaction
identifiers by consistent surrogates, dates shifted by a constant, and amounts scaled
by a single multiplier chosen so that ratios, trends and rankings survive the
transformation. Transaction counts are unchanged. The multiplier is not published and
the original figures are withheld under NDA.

The five source files are published in that anonymised form. The original exports they
were built from are withheld under NDA.
