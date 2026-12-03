// SCR-33.01: span Folio Table Rows.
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
check(table.setCell(1,0,"Hidden",style) && table.mergeCells(0,0,2,1),"extend the cell across two rows");
TextDocument doc;
check(doc.appendTable(table) && doc.plainText().find("Hidden")==-1,"omit the covered cell");
<<< doc.plainText() >>>;
