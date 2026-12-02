// SCR-36.01: reuse Folio Table Settings.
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
check(table.setRowMinimum(0,32) && table.columnWeight(0,2)==2,"configure source table");
TextTable copy;
check(copy.copyFrom(table) && copy.setCell(0,0,"Copy",style),"copy settings and edit independently");
<<< table.cellText(0,0), copy.cellText(0,0), copy.columnWeight(0) >>>;
