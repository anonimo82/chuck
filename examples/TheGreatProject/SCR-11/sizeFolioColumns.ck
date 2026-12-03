// SCR-11.02: size Folio Columns.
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
check(flow.appendColumns(box,[17,23,36],4) && flow.getFrame(2,column),"build columns of different widths");
<<< "last column width", column.width() >>>;
