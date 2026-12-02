// SCR-35.02: copy Folio Flow Into Cell.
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
TextFlow flow;
TextRun run;
TextStyle emphasis;
emphasis.bold(1);
check(flow.setText("Head",style) && run.set(" styled",emphasis) && flow.appendRun(run) &&
      flow.copyToCell(table,0,0),"copy styled runs as a snapshot");
<<< table.cellText(0,0) >>>;
