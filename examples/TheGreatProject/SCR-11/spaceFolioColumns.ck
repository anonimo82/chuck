// SCR-11.03: space Folio Columns.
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
check(flow.appendColumns(box,3,28,6) && flow.getFrame(1,column),"set a six-pixel gutter");
<<< "first gutter width", column.x()-box.x()-28 >>>;
