// SCR-12.03: snap Folio Text Baselines.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFrame box, column;
check(box.setGeometry(5,0,100,48),"set the column area");
TextFlow flow;
TextStyle style;
check(box.baselineGrid(24,7) && flow.appendColumns(box,1,100,0) &&
      flow.getFrame(0,column) && column.baselineGrid(24,7) &&
      flow.setFrame(0,column) && flow.setText("Grid-aligned text",style) && flow.layout(),
      "lay out text with 24-pixel baseline spacing");
<<< "text in the baseline-aligned frame", flow.frameText(0) >>>;
