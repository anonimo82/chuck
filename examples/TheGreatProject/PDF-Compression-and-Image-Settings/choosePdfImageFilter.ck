// SCR-67.03: choose Pdf Image Filter.
// Arguments: new.pdf.
@import "../../../tools/multimedia/text/TextFolioImage.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1, "Supply a new PDF filename");
me.arg(0) => string output;
FileIO existing;
if(existing.open(output,FileIO.READ)) {
    existing.close();
    check(0, "Choose a new output file");
}

TextFolio folio;
TextDocument doc;
TextStyle style;
TextPage page;
TextPdfOptions options;
page.width(144);
page.height(108);
style.font("Sans");
check(doc.addParagraph("Publication study",style), "add a paragraph");
for(0 => int index; index < 3; index++)
    check(folio.insertPage(index,doc,page), "insert page");

RasterImage image;
TextFrame frame;
check(image.create(8,8) && image.fill(100,50,25,255) &&
      frame.setGeometry(60,40,48,48), "make an image frame");
0 => int nearest;
check(TextFolioImage.sampled(folio,0,frame,image,4,4,nearest)==0 &&
      folio.savePDF(output), "save PDF using nearest-neighbor sampling");
<<< "sampling filter", nearest >>>;
