// SCR-15.01: fit Folio Frame To Image.
@import "TextIO";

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
check(folio.insertPage(0,blank,page) && frame.setGeometry(0,0,40,40),"make room for a two-pixel image");
check(folio.addImage(0,frame,2,1,[255,0,0,255,255,0,0,255])==0,"insert RGBA image");
int rgba[64*64*4];
check(folio.fitFrame(0,0) && folio.exportPages(0,-1,0,0,rgba),"resize frame to the source pixel dimensions");
<<< "green at first and third pixels", rgba[1], rgba[9] >>>;
