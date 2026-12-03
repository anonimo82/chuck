// SCR-24.02: continue Text On Folio Page.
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
frame.page(1);
frame.width(140);
check(flow.appendFrame(frame) && flow.setText("one two three four five",style) && flow.layout(),"continue in a frame on page two");
<<< "pages and text on page two", flow.pageCount(), flow.frameText(1) >>>;
