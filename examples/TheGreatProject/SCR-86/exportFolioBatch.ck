// SCR-86.01: export Folio Batch.
// Arguments: new-first.pdf:new-second.pdf.
@import "../../../tools/multimedia/text/FolioBatch.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2,"Supply the paths listed in the header");

TextStyle style;
FolioBatch.document("Inventory",["Name","Count"],["Oak","42"],style) @=> TextDocument doc;
check(doc!=null,"build a document from rows");
TextFolio folio;
TextPage page;
page.width(240);
page.height(160);
check(folio.insertPage(0,doc,page),"lay out the document");
TextFolio copy;
check(copy.copyFrom(folio) && copy.duplicatePage(0,1),"create a second two-page folio");
int results[2];
check(FolioBatch.export([folio,copy],[me.arg(0),me.arg(1)],[1,1],results)==2,"render both documents");
<<< "job results", results[0], results[1] >>>;
