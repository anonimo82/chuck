// SCR-26.01: wrap Folio Text Around Polygon.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFlow flow;
TextFrame frame, band;
TextStyle style;
check(frame.setGeometry(0,0,100,96) && flow.setText("one two three four five six seven eight",style),
      "create page and text");
check(flow.setContourFrames(frame,[35.0,24.0,85.0,24.0,70.0,70.0],24,2) &&
      flow.layout() && flow.getFrame(0,band),"reflow around a polygon");
<<< "flow band width against initial width", band.width(), frame.width() >>>;
