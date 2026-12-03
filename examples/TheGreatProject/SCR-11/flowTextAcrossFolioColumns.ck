// SCR-11.04: flow Text Across Folio Columns.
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
check(flow.appendColumns(box,3,28,6) && flow.setText("one two three four five six seven eight",style) && flow.layout(),"flow text across columns");
<<< "first two columns", flow.frameText(0), flow.frameText(1) >>>;
