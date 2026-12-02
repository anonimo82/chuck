// SCR-29.01: number Folio List Items.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextNode list, item;
TextList options;
TextStyle style;
check(item.setParagraph("Example item",style),"create a list item");
options.mode(2);
options.number(7);
check(list.createList(options) && list.appendChild(item) && list.appendChild(item),"make a numbered list");
<<< list.itemLabel(0), list.itemLabel(1) >>>;
