// SCR-83.03: reuse Folio Composition.
@import "../../../tools/multimedia/text/FolioBatch.ck";
@import "../../../tools/multimedia/text/TextFolioLayout.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextStyle style;
FolioBatch.document("Inventory",["Name","Count"],["Oak","42"],style) @=> TextDocument doc;
check(doc!=null,"build a document from rows");
TextFolio folio;
TextPage page;
page.width(240);
page.height(160);
check(folio.insertPage(0,doc,page),"lay out the document");
VectorImage graphic;
TextFrame layer;
check(graphic.create(24,16) && graphic.addRect(0,0,24,16,0x335577,1.0) &&
      layer.setGeometry(120,30,108,32) && TextFolioLayout.vector(folio,0,layer,graphic)==0,"insert editable artwork");
TextFolio copy;
check(copy.copyFrom(folio) && copy.duplicatePage(0,1) && copy.layerStyle(0,0,1,1,0,0,1,15,0),
      "copy and transform the composition");
<<< "original and copied pages", folio.pages(), copy.pages() >>>;
