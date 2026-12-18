// SCR-29.03: nest Folio Lists.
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
TextNode nested;
options.mode(1);
check(nested.createList(options) && nested.appendChild(item),"make inner list");
options.mode(2);
check(list.createList(options) && list.appendChild(nested),"nest the inner list");
<<< "outer label and inner marker", list.itemLabel(0), nested.itemLabel(0) >>>;
