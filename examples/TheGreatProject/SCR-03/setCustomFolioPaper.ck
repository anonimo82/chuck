// SCR-03.02: set Custom Folio Paper.
@import "../../../tools/multimedia/text/TextFolioLayout.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextPage page;
check(TextFolioLayout.setPaper(page,480,320,0,0),"set a custom pixel canvas");
<<< "custom width and height", page.width(), page.height() >>>;
