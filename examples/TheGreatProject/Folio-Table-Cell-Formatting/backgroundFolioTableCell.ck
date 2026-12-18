// SCR-34.02: background Folio Table Cell.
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
box.backgroundColor(0xffddaa);
check(table.setCellContainer(0,0,box),"set the cell background color");
TextDocument doc;
int rgba[96*96*4];
check(doc.appendTable(table) && doc.exportPixels(96,96,-1,rgba),"render styled table");
int painted;
for(3=>int index; index<rgba.size(); 4+=>index) if(rgba[index]) painted++;
<<< "painted pixels", painted >>>;
