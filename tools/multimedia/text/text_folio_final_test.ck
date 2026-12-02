@import "./FolioBatch.ck";
@import "./FolioGraphics.ck";
@import "./TextFolioPalette.ck";
@import "./TextFolioLayout.ck";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

TextStyle style;
TextFolioPalette palette;
verify(palette.set("Accent",0x335577) && palette.color("Accent")==0x335577,
       "palette values are reusable in document generation");
FolioGraphics.diagram(["Read","Write"],palette.color("Accent")) @=> VectorImage graphic;
FolioGraphics.bars([0.0,2.0,4.0],palette.color("Accent")) @=> VectorImage chart;
verify(graphic!=null && chart!=null && graphic.save("diagram.svg") && chart.save("chart.svg") &&
       FolioGraphics.bars([-1.0],0)==null, "structural diagram and data chart as editable vectors");

FolioBatch.document("Record",["Name","Count"],["One","42"],style) @=> TextDocument doc;
verify(doc!=null && doc.paragraphText(0)=="Record" && doc.tableCount()==1 &&
       doc.plainText().find("Count\t42")>=0 &&
       FolioBatch.document("Wrong",["Key"],["x","y"],style)==null,
       "structured rows generate a text document and table");

TextFolio folio, copy, restored;
TextPage page;
TextFrame layer;
page.width(240);
page.height(160);
layer.setGeometry(120,30,108,32);
verify(folio.insertPage(0,doc,page) && TextFolioLayout.vector(folio,0,layer,graphic)==0 &&
       copy.copyFrom(folio) && copy.duplicatePage(0,1) && copy.pages()==2 && folio.pages()==1 &&
       copy.layerStyle(0,0,1,1,0,0,1,15,0), "copy and transform self-contained graphic composition");

int results[4];
verify(FolioBatch.export([folio,copy,copy,folio],
       ["original.ckfolio","record.pdf","rejected.svg","original.ckfolio"],
       [0,1,1,0],results)==2 &&
       results[0]==1 && results[1]==1 && results[2]==0 && results[3]==0,
       "batch exports native and PDF without overwriting");
verify(FolioBatch.resourcesPresent(["original.ckfolio","record.pdf"]) &&
       !FolioBatch.resourcesPresent(["missing.png"]), "verify external resources");
verify(MediaFileState.backup("original.ckfolio","snapshot.ckfolio",0) &&
       !MediaFileState.backup("original.ckfolio","snapshot.ckfolio",0) &&
       MediaFileState.restore("snapshot.ckfolio","restored.ckfolio",0) &&
       restored.loadNative("restored.ckfolio") && restored.pages()==1,
       "restore a structurally validated native folio from backup");
verify(restored.validate() && !restored.loadNative("record.pdf") && restored.validate(),
       "structural validation and failed-load state preservation");

TextFolio empty, overflowing;
TextDocument blocked;
TextStyle huge;
huge.fontSize(120);
TextPage tiny;
tiny.width(32);
tiny.height(32);
verify(blocked.addParagraph("Too tall",huge) && overflowing.insertPage(0,blocked,tiny) &&
       !empty.validate() && !overflowing.validate(), "validate rejects empty or unrenderable folios");
