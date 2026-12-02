// SCR-44.02: refresh Linked Folio Image.
// Arguments: input.png:updated.png.
@import "../../../tools/multimedia/text/TextFolioImage.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFolio folio;
TextPage page;
TextDocument blank;
TextFrame frame;
page.width(64);
page.height(64);
check(folio.insertPage(0,blank,page) && frame.setGeometry(0,0,16,16),"prepare an image frame");
check(me.args()==2,"supply two PNG inputs");
TextFolioImage link;
check(link.link(me.arg(0)) && link.attach(folio,0,frame)==0,"insert a preview");
check(link.link(me.arg(1)) && link.refresh(folio,0,0),"refresh the preview with a new file");
int rgba[64*64*4];
check(folio.exportPages(0,-1,0,0,rgba),"render folio");
(8*64+8)*4=>int offset;
<<< "center pixel RGB", rgba[offset], rgba[offset+1], rgba[offset+2] >>>;
