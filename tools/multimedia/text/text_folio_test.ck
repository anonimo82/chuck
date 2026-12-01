@import "./TextFolioLayout.ck";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

fun int color(int rgba[], int width, int x, int y) {
    (y*width+x)*4=>int i;
    return (rgba[i]<<16)|(rgba[i+1]<<8)|rgba[i+2];
}

TextFolio folio, copy, restored;
TextPage paper, base, template, returned;
verify(TextFolioLayout.paper(paper,"A4",0) && paper.width()==794 &&
       paper.height()==1123 && TextFolioLayout.paper(paper,"Letter",1) &&
       paper.width()==1056 && paper.height()==816, "standard formats and orientation");
verify(TextFolioLayout.setPaper(paper,72,144,1,1) && paper.width()==192 &&
       paper.height()==96 && TextFolioLayout.pixels(25.4,2)==96 &&
       !TextFolioLayout.setPaper(paper,500,500,3,0) && paper.width()==192,
       "custom physical units atomically");
TextDocument blank, body, extracted;
TextStyle small;
small.fontSize(8);
body.addParagraph("Independent page",small);
base.width(96);
base.height(80);
verify(folio.insertPage(0,blank,base) && folio.insertPage(1,body,base) &&
       folio.duplicatePage(1,0) && folio.pages()==3 &&
       body.setParagraphText(0,"Changed") && folio.getPage(0,extracted,returned) &&
       extracted.paragraphText(0)=="Independent page", "insert and duplicate page snapshots");
verify(folio.movePage(0,2) && folio.removePage(1) && folio.pages()==2 &&
       folio.getPage(1,extracted,returned) && extracted.paragraphText(0)=="Independent page" &&
       !folio.removePage(2), "page order and deletion");
template.width(96);
template.height(80);
template.marginLeft(4);
template.marginRight(3);
template.marginTop(2);
template.marginBottom(2);
verify(template.setHeader("Folio {page}/{pages}",small,14) &&
       template.setFooter("Repeated footer",small,14) &&
       folio.applyTemplate(0,2,template) && folio.section(0,1,10,"A-") &&
       folio.section(1,1,1,"B-") && folio.label(0)=="A-10" && folio.label(1)=="B-1",
       "page templates recurring bands and independent section labels");
TextFrame frame;
frame.setGeometry(24,28,30,22);
TextContainer container;
container.paddingLeft(2);
container.paddingTop(3);
frame.setContainer(container);
TextDocument caption;
caption.addParagraph("Text",small);
verify(folio.addText(0,frame,caption)==0 && !folio.layerStyle(0,0,1,1,0,0,1,0,30),
       "text frame geometry contents and padding bounds");
RasterImage raster;
raster.importPixels(1,1,[255,0,0,255]);
frame.setGeometry(56,28,12,12);
verify(TextFolioLayout.raster(folio,0,frame,raster)==1 &&
       folio.layerStyle(0,1,1,0,0,0,1,0,0), "raster container is visible but nonprinting");
VectorImage vector;
vector.create(12,12);
vector.addRect(0,0,12,12,0x0000ff,1.0);
verify(TextFolioLayout.vector(folio,0,frame,vector)==2 &&
       folio.layerStyle(0,2,1,1,0,1,1,90,0), "vector container with rotated ellipse");
int pixels[96*80*4], printPixels[96*80*4];
verify(folio.exportPages(0,-1,0,0,pixels) && folio.exportPages(0,-1,0,1,printPixels) &&
       color(pixels,96,56,28)==0xff0000 && color(pixels,96,62,34)==0x0000ff &&
       color(printPixels,96,56,28)==0xffffff, "clipping visibility and printability");
verify(folio.moveLayer(0,1,2) && folio.exportPages(0,-1,0,0,pixels) &&
       color(pixels,96,62,34)==0xff0000 &&
       folio.layerStyle(0,2,1,0,1,0,0.5,0,0) && folio.exportPages(0,-1,0,0,pixels) &&
       color(pixels,96,62,34)<0x0000ff, "layer paint order multiply and opacity");
int spread[199*80*4];
verify(folio.exportPages(0,1,7,0,spread) && spread[(96*4)+3]==0 &&
       spread[103*4+3]==255 && !folio.exportPages(0,1,7,0,pixels), "single page and facing spread");
verify(copy.copyFrom(folio) && folio.removePage(1) && copy.pages()==2 &&
       copy.label(1)=="B-1", "independent folio duplication");
verify(copy.saveNative("layout.ckfolio") && !copy.saveNative("layout.ckfolio") &&
       restored.loadNative("layout.ckfolio") && restored.pages()==2 &&
       restored.label(0)=="A-10" && !restored.loadNative("missing.ckfolio"), "native folio round trip");
int savedPixels[96*80*4];
verify(restored.exportPages(0,-1,0,0,savedPixels) &&
       color(savedPixels,96,62,34)==color(pixels,96,62,34) &&
       restored.savePDF("layout.pdf") && !restored.savePDF("layout.pdf"), "persistent layer effects and exclusive PDF");
frame.setGeometry(6,24,16,14);
verify(restored.setLayerFrame(0,2,frame) && restored.layerStyle(0,2,1,1,0,0,1,0,2) &&
       restored.exportPages(0,-1,0,0,savedPixels) && color(savedPixels,96,12,30)==0xff0000,
       "edit attached geometry and inner spacing");
