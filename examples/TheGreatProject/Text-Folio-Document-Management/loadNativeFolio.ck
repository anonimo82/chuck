// SCR-01.02: load Native Folio.
// Arguments: input.ckfolio.
@import "../../../tools/multimedia/text/TextFolioLayout.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"Supply the path listed in the header");

TextFolio folio;
check(folio.loadNative(me.arg(0)) && folio.validate(),"load a native folio");
<<< "pages loaded", folio.pages() >>>;
