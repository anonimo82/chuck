// SCR-72.03: update Folio Page Reference.
@import "../../../tools/multimedia/text/TextFolioIndex.ck";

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
TextStyle style;
TextFolioIndex references;
check(references.mark("Details",1,0) && folio.section(0,2,5,"S-"),"refer to the second page");
<<< references.build(folio,style,0).paragraphText(0) >>>;
check(folio.section(0,2,8,"R-"),"renumber the section");
<<< references.build(folio,style,0).paragraphText(0) >>>;
