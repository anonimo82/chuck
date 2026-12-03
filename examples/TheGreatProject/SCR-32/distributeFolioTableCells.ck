// SCR-32.03: distribute Folio Table Cells.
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
check(table.columnWeight(0,1)==1 && table.columnWeight(1,1)==1 &&
      table.setRowMinimum(0,24) && table.setRowMinimum(1,24),"set equal column weights and row minima");
TextDocument doc;
int size[2];
check(doc.appendTable(table) && doc.measureDocument(96,size),"lay out the table");
<<< "table height", size[1] >>>;
