// SCR-86.02: export Folio In Two Formats.
// Arguments: new.ckfolio:new.pdf.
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
int results[2];
check(FolioBatch.export([folio,folio],[me.arg(0),me.arg(1)],[0,1],results)==2,"export native and PDF versions");
<<< "native and PDF results", results[0], results[1] >>>;
