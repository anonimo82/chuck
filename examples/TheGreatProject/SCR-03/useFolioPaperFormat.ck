// SCR-03.01: use Folio Paper Format.
@import "../../../tools/multimedia/text/TextFolioLayout.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextPage page;
check(TextFolioLayout.paper(page,"A4",0),"set A4 portrait");
<<< "A4 pixels at 96 ppi", page.width(), page.height() >>>;
