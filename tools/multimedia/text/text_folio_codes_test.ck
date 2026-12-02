@import "./FolioCode.ck";
@import "TextIO";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

TextFolio folio;
TextPage page;
TextDocument blank;
verify(folio.insertPage(0,blank,page) && folio.insertPage(1,blank,page) &&
       folio.section(0,2,5,"S-") && folio.label(0)=="S-5" && folio.label(1)=="S-6",
       "folios expose section-aware page references");
verify(folio.section(0,2,8,"R-") && folio.label(1)=="R-9", "references follow revised numbering");

FolioCode.barcode("A1") @=> VectorImage bars;
verify(bars!=null && bars.save("barcode.svg") && FolioCode.barcode("a1")==null,
       "Code 39 barcode and alphabet limits");
FolioCode.qr("HELLO") @=> VectorImage qr;
verify(qr!=null && qr.save("qr.svg") && FolioCode.qr("12345678901234567")!=null &&
       FolioCode.qr("123456789012345678")==null,"QR version 1-L capacity and vector output");
int pixels[29*29*4];
verify(qr.exportPixels(29,29,pixels) && pixels[0]==255 && pixels[(4*29+4)*4]==0 &&
       pixels[(5*29+5)*4]==255 && pixels[(7*29+7)*4]==0,"raster symbol and four-module quiet zone");
