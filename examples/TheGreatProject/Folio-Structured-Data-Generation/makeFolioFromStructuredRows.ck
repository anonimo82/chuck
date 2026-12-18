// SCR-85.01: make Folio From Structured Rows.
@import "../../../tools/multimedia/text/FolioBatch.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextStyle style;
FolioBatch.document("Inventory",["Name","Count"],["Oak","42"],style) @=> TextDocument doc;
check(doc!=null,"build a document from rows");
<<< doc.plainText() >>>;
