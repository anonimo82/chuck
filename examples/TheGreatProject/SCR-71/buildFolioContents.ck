// SCR-71.01: build Folio Contents.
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
check(entries.mark("Opening",0,0) && entries.mark("Details",1,1),"mark headings and their levels");
entries.build(folio,style,0) @=> TextDocument contents;
check(contents!=null,"assemble table of contents");
<<< contents.paragraphText(0), contents.paragraphText(1) >>>;
