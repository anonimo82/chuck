// SCR-25.02: recover Folio Flow Space.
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
check(flow.setText("one two three four five",style) && flow.layout(),"lay out in original space");
<<< "overflow before resize", flow.overflowBytes() >>>;
frame.width(200);
frame.height(48);
check(flow.setFrame(0,frame) && flow.layout(),"reflow in expanded space");
<<< "overflow after resize", flow.overflowBytes() >>>;
