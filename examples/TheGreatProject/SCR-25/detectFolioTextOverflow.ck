// SCR-25.01: detect Folio Text Overflow.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFlow flow;
TextFrame frame;
TextStyle style;
frame.width(38);
frame.height(21);
check(flow.appendFrame(frame),"add a narrow frame");
check(flow.setText("one two three four five",style) && flow.layout() && flow.overflowBytes()>0,"detect text that does not fit");
<<< "overflow", flow.overflowText() >>>;
