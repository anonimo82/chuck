// SCR-22.03: break Folio Word At Soft Hyphen.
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
check(flow.setText("hy­phen",style) && flow.layout(),"lay out an explicit soft hyphen");
<<< "visible and remaining", flow.frameText(0), flow.overflowText() >>>;
