// SCR-11.01: set Folio Column Count.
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
check(flow.appendColumns(box,3,28,6),"append three columns");
<<< "column frames", flow.frameCount() >>>;
