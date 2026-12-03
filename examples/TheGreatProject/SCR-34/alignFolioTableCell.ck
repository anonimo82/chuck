// SCR-34.05: align Folio Table Cell.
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
TextParagraphStyle paragraph;
paragraph.alignment(2);
check(table.setCellLayout(0,0,paragraph),"right-align text inside a cell");
TextDocument doc;
int rgba[96*96*4];
check(doc.appendTable(table) && doc.exportPixels(96,96,-1,rgba),"render styled table");
int painted;
for(3=>int index; index<rgba.size(); 4+=>index) if(rgba[index]) painted++;
<<< "painted pixels", painted >>>;
