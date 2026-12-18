// ============================================================================
// Settlement Reconciliation - Power Query (M), stage 1: staging
//
// The five source queries, one per CSV in 01_Row_Data/. Each one reads its file
// with Csv.Document: comma delimiter, headers promoted from the first row.
//
// Set CsvFolder once, to the absolute path of 01_Row_Data on your machine. The
// queries below never hard-code a path, so the model moves with the folder.
//
// Amount columns are converted to numbers here, on purpose. Csv.Document reads
// every column as text, and stage 2 takes List.Sum and List.Max over those
// columns; a sum over text fails, and a maximum over text is alphabetical, not
// numeric. Typing happens once, at the source, so nothing downstream has to
// guess.
//
// Source names are the labels used throughout the report: the billing journal
// is billing_ledger, the payment gateway is gateway_feed, and the two provider
// settlement files are vendor_a and vendor_b.
//
// Nothing here produces a number on its own. Stage 2
// (02_reconciliation.pq) is where the sources are joined and statused.
// ============================================================================

shared CsvFolder = "C:\path\to\settlement-reconciliation-month-end-close\01_Row_Data";

shared LoadCsv = (name as text, amounts as list) as table =>
    let
        Raw = Csv.Document(File.Contents(CsvFolder & "\" & name),
            [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
        Headers = Table.PromoteHeaders(Raw, [PromoteAllScalars=true]),
        BlanksToNull = Table.ReplaceValue(Headers, "", null,
            Replacer.ReplaceValue, Table.ColumnNames(Headers)),
        Typed = Table.TransformColumnTypes(BlanksToNull,
            List.Transform(amounts, each {_, Currency.Type}), "en-US")
    in
        Typed;

// The published marketplace file is attempt-level: 38,773 rows for 37,307
// activity IDs, with Sub_Order_Total constant inside a repeat-ID group. The
// group below is what turns it into one row per activity ID, which is the grain
// every comparison downstream expects.
shared marketplace = let
    Source = LoadCsv("marketplace.csv", {"Sub_Order_Total", "Order_Shipping_Amt", "BNPL_Amt"}),
    #"Grouped Rows" = Table.Group(Source, {"Market_Activity_ID"},
        {{"mkt_sub_order_total", each List.Max(List.RemoveNulls([Sub_Order_Total]), null), type nullable number}})
in
    #"Grouped Rows";

shared billing_ledger = LoadCsv("billing_ledger.csv", {"Fee_Amount", "Total_Amount"});

shared gateway_feed = LoadCsv("gateway_feed.csv", {"Total_Amount"});

shared vendor_a = LoadCsv("vendor_a.csv", {"Financed_Amount", "Net_Amount"});

shared vendor_b = LoadCsv("vendor_b.csv", {});
