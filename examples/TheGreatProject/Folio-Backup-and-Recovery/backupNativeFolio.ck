// SCR-87.03: backup Native Folio.
// Arguments: new.ckfolio:new-backup.ckfolio.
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
check(folio.saveNative(me.arg(0)) && MediaFileState.backup(me.arg(0),me.arg(1),0),"create an exclusive backup");
<<< "backup", me.arg(1) >>>;
