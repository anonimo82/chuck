// SCR-88.03: validate Folio Before Publication.
// Arguments: new.pdf.
@import "../../../tools/multimedia/text/FolioBatch.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"Supply the paths listed in the header");

TextStyle style;
FolioBatch.document("Inventory",["Name","Count"],["Oak","42"],style) @=> TextDocument doc;
check(doc!=null,"build a document from rows");
TextFolio folio;
TextPage page;
page.width(240);
page.height(160);
check(folio.insertPage(0,doc,page),"lay out the document");
check(folio.validate(),"validate before committing an output file");
check(folio.savePDF(me.arg(0)),"publish the validated document");
<<< "validated and exported", me.arg(0) >>>;
