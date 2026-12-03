// SCR-32.04: grow Folio Table To Content.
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
TextDocument before, after;
int small[2], large[2];
check(before.appendTable(table) && before.measureDocument(96,small),"measure a short cell");
check(table.setCell(1,1,"One two three four five six seven eight",style) &&
      after.appendTable(table) && after.measureDocument(96,large) && large[1]>small[1],"grow the row for wrapped text");
<<< "heights before and after", small[1], large[1] >>>;
