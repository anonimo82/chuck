// SCR-72.01: number Folio Pages.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFolio folio;
TextPage page;
TextDocument blank;
check(folio.insertPage(0,blank,page) && folio.insertPage(1,blank,page),"insert two pages");
<<< "page labels", folio.label(0), folio.label(1) >>>;
