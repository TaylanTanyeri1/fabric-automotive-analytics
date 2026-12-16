// Dataflow Gen2: TÜİK car registrations by brand -> lh_silver.tuik_car_registrations (Replace)
// Input: lh_bronze/Files/tuik/raw/tuik_cars_<year>.xlsx
// RawFolder = the file list of that folder (workspace and lakehouse IDs omitted)
let
    AddData = Table.AddColumn(RawFolder, "data", each
        let
            sheet = Excel.Workbook([Content]){0}[Data],
            cols = Table.ColumnNames(sheet),
            twoCols = Table.SelectColumns(sheet, {cols{0}, cols{1}}),
            renamed = Table.RenameColumns(twoCols, {{cols{0}, "make"}, {cols{1}, "registrations"}}),
            // keeps data rows only: titles and footnotes have no number here
            rows = Table.SelectRows(renamed, each Value.Is([registrations], type number))
        in
            rows),
    AddYear = Table.AddColumn(AddData, "year", each Number.From(Text.Middle([Name], 10, 4))),
    Kept = Table.SelectColumns(AddYear, {"data", "year"}),
    Expanded = Table.ExpandTableColumn(Kept, "data", {"make", "registrations"}),
    NoTotals = Table.SelectRows(Expanded, each not Text.StartsWith([make], "Toplam")),
    OtherRenamed = Table.ReplaceValue(NoTotals, "Diğer(1) - Other(1)", "Diğer", Replacer.ReplaceText, {"make"}),
    Typed = Table.TransformColumnTypes(OtherRenamed,
        {{"make", type text}, {"registrations", Int64.Type}, {"year", Int64.Type}})
in
    Typed
