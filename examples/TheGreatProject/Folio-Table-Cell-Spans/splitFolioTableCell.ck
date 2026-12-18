// SCR-33.03: split Folio Table Cell.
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
check(table.setCell(0,1,"Recovered",style) && table.mergeCells(0,0,1,2) && table.splitCell(0,0),"restore the covered cell");
<<< table.cellText(0,1) >>>;
