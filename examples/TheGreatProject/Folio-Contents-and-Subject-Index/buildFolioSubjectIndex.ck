// SCR-71.02: build Folio Subject Index.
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
TextStyle style;
TextFolioIndex entries;
check(folio.insertPage(0,blank,page) && folio.insertPage(1,blank,page) && folio.section(0,2,7,"P-"),
      "set up numbered pages");
check(entries.mark("Amber",0,-1) && entries.mark("Amber",1,-1) && entries.mark("Zinc",1,-1),
      "mark subjects on their pages");
entries.build(folio,style,1) @=> TextDocument subjects;
check(subjects!=null,"assemble alphabetical subject index");
<<< subjects.paragraphText(0), subjects.paragraphText(1) >>>;
