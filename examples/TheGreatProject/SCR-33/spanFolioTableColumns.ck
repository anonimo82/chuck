// SCR-33.02: span Folio Table Columns.
@import "../../../tools/multimedia/text/TextFolioImage.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextTable table;
TextStyle style;
check(table.create(2,2),"create a two-by-two table");
check(table.setCell(0,0,"Head",style) && table.setCell(1,1,"Tail",style),"fill two cells");
check(table.setCell(0,1,"Hidden",style) && table.mergeCells(0,0,1,2),"extend the cell across two columns");
TextDocument doc;
check(doc.appendTable(table) && doc.plainText().find("Hidden")==-1,"omit the covered cell");
<<< doc.plainText() >>>;
