// ============================================================================
// Settlement Reconciliation - Power Query (M), stage 2: the model
//
// billing_txn is where the entry grain becomes the transaction grain, and every
// query after it adds one answer: a marketplace match, a vendor_a outcome, a
// gateway presence flag, then the two loaded outputs.
//
// The three queries the method decisions in the report turn into code are marked
// with a NOTE line: the grain change, the marketplace match and the vendor_a split.
//
// Column names are the ones published in 01_Row_Data/, and the queries read the
// five CSVs staged in 01_staging.pq.
// ============================================================================

// NOTE decision 4.1 and 4.4: the entry grain becomes the transaction grain here,
// and net_total_amt takes Max rather than Sum.
shared billing_txn = let
    Source = billing_ledger,
    #"Grouped Rows" = Table.Group(Source, {"Billing_Gateway_Trx_ID", "Provider"}, {{"entry_count", each Table.RowCount(_), Int64.Type}, {"net_fee_amt", each List.Sum([Fee_Amount]), type number}, {"net_total_amt", each List.Max([Total_Amount]), type nullable number}, {"billing_txn", each List.Max([Market_Activity_ID]), type nullable text}})
in
    #"Grouped Rows";

// recon_billing_gateway, recon_billing_marketplace and recon_all_sources are
// legacy entry-level diagnostics kept for reference. They work on the journal
// entry grain, not the transaction grain, so they are not inputs to the two
// loaded outputs and must not be read as the settlement test.
shared recon_billing_gateway = let
    Source = Table.NestedJoin(billing_ledger, {"Gateway_Trx_ID"}, gateway_feed, {"Gateway_Trx_ID"}, "gateway_feed", JoinKind.LeftOuter),
    #"Expanded gateway_feed" = Table.ExpandTableColumn(Source, "gateway_feed", {"Gateway_Trx_ID", "Total_Amount", "Payment_Status"}, {"gateway_feed.Gateway_Trx_ID", "gateway_feed.Total_Amount", "gateway_feed.Payment_Status"}),
    #"Added Custom" = Table.AddColumn(#"Expanded gateway_feed", "Match Flag", each if [gateway_feed.Gateway_Trx_ID] is null then "Unmatched" else "Matched")
in
    #"Added Custom";

shared recon_billing_marketplace = let
    Source = Table.NestedJoin(recon_billing_gateway, {"Market_Activity_ID"}, marketplace, {"Market_Activity_ID"}, "marketplace", JoinKind.LeftOuter),
    #"Expanded marketplace" = Table.ExpandTableColumn(Source, "marketplace", {"Market_Activity_ID", "mkt_sub_order_total"}, {"marketplace.Market_Activity_ID", "marketplace.mkt_sub_order_total"}),
    #"Added Custom" = Table.AddColumn(#"Expanded marketplace", "is_marketplace_matched", each if [marketplace.Market_Activity_ID] is null then 0 else 1),
    #"Sorted Rows" = Table.Sort(#"Added Custom",{{"is_marketplace_matched", Order.Ascending}})
in
    #"Sorted Rows";

shared recon_all_sources = let
    Source = Table.NestedJoin(recon_billing_marketplace, {"Billing_Gateway_Trx_ID"}, vendor_a, {"Gateway_Trx_ID"}, "vendor_a", JoinKind.LeftOuter),
    #"Expanded vendor_a" = Table.ExpandTableColumn(Source, "vendor_a", {"GL_Status", "Financed_Amount", "Net_Amount"}, {"vendor_a.GL_Status", "vendor_a.Financed_Amount", "vendor_a.Net_Amount"}),
    #"Added Custom" = Table.AddColumn(#"Expanded vendor_a", "mkt_amt_diff", each [marketplace.mkt_sub_order_total]-[Fee_Amount]),
    #"Added Custom1" = Table.AddColumn(#"Added Custom", "mkt_status", each if [Fee_Amount] < 0 then "REVERSAL" else if [marketplace.mkt_sub_order_total] is null then "MISSING" else if Number.Abs([Total_Amount] - [marketplace.mkt_sub_order_total]) < 0.01 then "MATCHED" else "AMOUNT_DIFF"),
    #"Filtered Rows" = Table.SelectRows(#"Added Custom1", each true)
in
    #"Filtered Rows";

// NOTE decision 4.1: the status column, computed from the data rather than read
// from the source Match_Status field.
shared #"recon_billing-txn-marketplace" = let
    Source = Table.NestedJoin(billing_txn, {"billing_txn"}, marketplace, {"Market_Activity_ID"}, "marketplace", JoinKind.LeftOuter),
    #"Expanded marketplace" = Table.ExpandTableColumn(Source, "marketplace", {"Market_Activity_ID", "mkt_sub_order_total"}, {"marketplace.Market_Activity_ID", "marketplace.mkt_sub_order_total"}),
    #"Added Custom" = Table.AddColumn(#"Expanded marketplace", "status", each if [net_fee_amt] < 0 or ([entry_count] > 1 and Number.Abs([net_fee_amt]) < 0.01) then "CANCELLED" else if [marketplace.mkt_sub_order_total] is null then "MISSING" else if [net_total_amt] is number and Number.Abs([net_total_amt] - [marketplace.mkt_sub_order_total]) < 0.01 then "MATCHED" else "AMOUNT_DIFF")
in
    #"Added Custom";

// NOTE decision 4.6: vendor_a is scoped to BNPL-01, so every other provider is
// OUT_OF_SCOPE rather than an exception.
shared recon_txn_va = let
    Source = Table.NestedJoin(#"recon_billing-txn-marketplace", {"Billing_Gateway_Trx_ID"}, vendor_a, {"Gateway_Trx_ID"}, "vendor_a", JoinKind.LeftOuter),
    #"Expanded vendor_a" = Table.ExpandTableColumn(Source, "vendor_a", {"GL_Status", "Financed_Amount", "Net_Amount"}, {"vendor_a.GL_Status", "vendor_a.Financed_Amount", "vendor_a.Net_Amount"}),
    #"Added Custom" = Table.AddColumn(#"Expanded vendor_a", "va_status", each if [net_fee_amt] < 0 or ([entry_count] > 1 and Number.Abs([net_fee_amt]) < 0.01) then "CANCELLED" else if [Provider] is null or [Provider] <> "BNPL-01" then "OUT_OF_SCOPE" else if [vendor_a.Financed_Amount] is null then "VA_MISSING" else if [net_total_amt] is null then "VA_NO_BILLING_AMOUNT" else if Number.Abs([net_total_amt] - [vendor_a.Financed_Amount]) < 0.01 then "VA_MATCHED" else "VA_AMOUNT_DIFF")
in
    #"Added Custom";

shared recon_final = let
    Source = Table.NestedJoin(recon_txn_va, {"Billing_Gateway_Trx_ID"}, gateway_feed, {"Gateway_Trx_ID"}, "gateway_feed", JoinKind.LeftOuter),
    #"Expanded gateway_feed" = Table.ExpandTableColumn(Source, "gateway_feed", {"Total_Amount"}, {"gateway_feed.Total_Amount"}),
    #"Added Custom" = Table.AddColumn(#"Expanded gateway_feed", "gateway_status", each if [net_fee_amt] < 0 or ([entry_count] > 1 and Number.Abs([net_fee_amt]) < 0.01) then "CANCELLED" else if [gateway_feed.Total_Amount] is null then "GATEWAY_MISSING" else "GATEWAY_MATCHED")
in
    #"Added Custom";

// mkt_dedup is the same query as marketplace in 01_staging.pq: the file is
// attempt-level and the group there is what produces one row per activity ID.
shared mkt_dedup = marketplace;

// The reverse check: gateway transactions that never reached billing. The
// malformed last line of the export has no activity ID and is excluded first,
// otherwise it joins on a blank key and the count is wrong.
shared gateway_only = let
    CleanGateway = Table.SelectRows(gateway_feed,
        each [Market_Activity_ID] is text and [Gateway_Trx_ID] is text),
    Source = Table.NestedJoin(CleanGateway, {"Market_Activity_ID"},
        billing_ledger, {"Market_Activity_ID"}, "billing_ledger", JoinKind.LeftAnti)
in
    Source;

shared sum_marketplace = let
    Source = #"recon_billing-txn-marketplace",
    #"Grouped Rows" = Table.Group(Source, {"status"}, {{"Count", each Table.RowCount(_), Int64.Type}, {"sum_net_total_amt", each List.Sum([net_total_amt]), type nullable number}})
in
    #"Grouped Rows";

shared sum_vendor_a = let
    Source = recon_txn_va,
    #"Grouped Rows" = Table.Group(Source, {"va_status"}, {{"Count", each Table.RowCount(_), Int64.Type}})
in
    #"Grouped Rows";

shared output_transactions = let
    Source = recon_final,
    #"Removed Columns" = Table.RemoveColumns(Source,{"net_fee_amt", "gateway_feed.Total_Amount", "vendor_a.Net_Amount", "vendor_a.Financed_Amount", "vendor_a.GL_Status", "billing_txn", "marketplace.Market_Activity_ID", "marketplace.mkt_sub_order_total"})
in
    #"Removed Columns";

shared output_vendor_b = let
    Source = vendor_b,
    #"Changed Type" = Table.TransformColumnTypes(Source,
        {{"order_placed_date", type date}}, "en-US")
in
    #"Changed Type";
