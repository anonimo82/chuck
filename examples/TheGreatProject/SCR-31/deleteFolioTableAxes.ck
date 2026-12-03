// SCR-31.05: delete Folio Table Axes.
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
check(table.editAxis(0,0,0) && table.editAxis(1,0,0),"delete the first row and column");
<<< table.rows(), table.columns(), table.cellText(0,0) >>>;
