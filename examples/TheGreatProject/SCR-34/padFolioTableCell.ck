// SCR-34.04: pad Folio Table Cell.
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
TextContainer box;
box.paddingLeft(6);
box.paddingTop(4);
check(table.setCellContainer(0,0,box),"set cell insets");
TextDocument doc;
int size[2];
check(doc.appendTable(table) && doc.measureDocument(96,size),"lay out the table");
<<< "table height", size[1] >>>;
