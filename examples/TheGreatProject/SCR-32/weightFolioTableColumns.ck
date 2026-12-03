// SCR-32.01: weight Folio Table Columns.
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
check(table.columnWeight(0,2)==2 && table.columnWeight(1,1)==1,"give the first column more width");
<<< "column weights", table.columnWeight(0), table.columnWeight(1) >>>;
