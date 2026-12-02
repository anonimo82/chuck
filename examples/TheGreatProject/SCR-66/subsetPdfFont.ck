// SCR-66.02: subset Pdf Font.
// Arguments: new.pdf.
@import "TextIO";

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

// Rendering these few letters lets Cairo embed a subset of the font.
check(folio.savePDF(output), "save PDF using automatic font subsetting");
<<< "inspect the subset font resource", output >>>;
