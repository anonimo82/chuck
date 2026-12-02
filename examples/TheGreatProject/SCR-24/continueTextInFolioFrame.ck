// SCR-24.01: continue Text In Folio Frame.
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
frame.width(140);
check(flow.appendFrame(frame) && flow.setText("one two three four five",style) && flow.layout(),"chain two frames on one page");
<<< flow.frameText(0), flow.frameText(1) >>>;
