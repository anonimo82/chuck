// SCR-29.02: bullet Folio List Items.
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
options.mode(1);
check(list.createList(options) && list.appendChild(item),"make a bullet list");
<<< "bullet marker", list.itemLabel(0) >>>;
