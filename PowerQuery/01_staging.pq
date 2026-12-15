// ============================================================================
// Settlement Reconciliation - Power Query (M), stage 1: staging
//
// The five source queries, one per CSV in 01_Row_Data/. Each one reads its file
// with Csv.Document: comma delimiter, headers promoted from the first row.
// The paths are relative to the workbook, which sits beside the 01_Row_Data
// folder; move the workbook and the five paths move with it.
//
// Source names are the labels used throughout the report: the billing journal
// is billing_ledger, the payment gateway is gateway_feed, and the two provider
// settlement files are vendor_a and vendor_b.
//
// Nothing here produces a number on its own. Stage 2
// (02_reconciliation.pq) is where the sources are joined and statused.
// ============================================================================

shared marketplace = let
    Source = Csv.Document(File.Contents("01_Row_Data\marketplace.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    #"Promoted Headers" = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    // The published file is already one row per activity ID, so this group is a
    // no-op on it. The step stays because it is where the attempt-level export
    // was deduplicated when the model was built, and that is the grain the rest
    // of the chain expects.
    #"Grouped Rows" = Table.Group(#"Promoted Headers", {"Market_Activity_ID"}, {{"mkt_sub_order_total", each List.Max([mkt_sub_order_total]), type number}})
in
    #"Grouped Rows";

// This query carried a rename step in the Excel version, separating two columns
// that promoted to the same header. The CSV headers are distinct, so the rename
// is gone; nothing else in this query changed.
shared billing_ledger = let
    Source = Csv.Document(File.Contents("01_Row_Data\billing_ledger.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    #"Promoted Headers" = Table.PromoteHeaders(Source, [PromoteAllScalars=true])
in
    #"Promoted Headers";

shared gateway_feed = let
    Source = Csv.Document(File.Contents("01_Row_Data\gateway_feed.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    #"Promoted Headers" = Table.PromoteHeaders(Source, [PromoteAllScalars=true])
in
    #"Promoted Headers";

shared vendor_a = let
    Source = Csv.Document(File.Contents("01_Row_Data\vendor_a.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    #"Promoted Headers" = Table.PromoteHeaders(Source, [PromoteAllScalars=true])
in
    #"Promoted Headers";

shared vendor_b = let
    Source = Csv.Document(File.Contents("01_Row_Data\vendor_b.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    #"Promoted Headers" = Table.PromoteHeaders(Source, [PromoteAllScalars=true])
in
    #"Promoted Headers";
