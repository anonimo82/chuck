// SCR-03.03: orient Folio Paper.
@import "../../../tools/multimedia/text/TextFolioLayout.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextPage page;
check(TextFolioLayout.paper(page,"Letter",1),"set Letter landscape");
<<< "landscape width and height", page.width(), page.height() >>>;
