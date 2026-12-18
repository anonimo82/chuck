// SCR-72.02: number Folio Sections.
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
check(folio.section(0,1,5,"A-") && folio.section(1,1,1,"B-"),"give each section its own numbering");
<<< folio.label(0), folio.label(1) >>>;
