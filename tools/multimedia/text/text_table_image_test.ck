@import "./TextFolioImage.ck";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

fun int color(int rgba[], int width, int x, int y) {
    (y*width+x)*4=>int i;
    return (rgba[i]<<16)|(rgba[i+1]<<8)|rgba[i+2];
}

TextTable table, styled;
TextStyle style, emphasis;
TextRun run;
TextFlow flow;
TextContainer box;
TextParagraphStyle paragraph;
verify(table.create(2,2) && table.setCell(0,0,"Head",style) &&
       table.setCell(0,1,"Preserved",style) && table.setCell(1,1,"Tail",style) &&
       table.editAxis(0,1,1) && table.rows()==3 && table.cellText(2,1)=="Tail" &&
       table.editAxis(1,1,1) && table.columns()==3 && table.cellText(0,2)=="Preserved",
       "insert rows and columns around existing cells");
verify(table.editAxis(0,1,0) && table.editAxis(1,1,0) &&
       !table.editAxis(1,2,0) && table.cellText(1,1)=="Tail", "delete axes atomically");
emphasis.color(0x0000ff);
emphasis.bold(1);
verify(flow.setText("Head",style) && run.set(" styled",emphasis) && flow.appendRun(run) &&
       flow.copyToCell(table,0,0) && table.cellText(0,0)=="Head styled",
       "copy styled text flow into a cell");

0x00ff00=>box.backgroundColor;
2=>box.borderWidth;
3=>box.paddingLeft;
2=>paragraph.alignment;
verify(table.setCellContainer(0,0,box) && table.setCellLayout(0,0,paragraph) &&
       table.columnWeight(0,2)==2 && table.setRowMinimum(0,34) &&
       table.mergeCells(0,0,2,2) && !table.mergeCells(0,1,2,1) &&
       styled.copyFrom(table), "table and cell settings copy with a rectangular span");

TextDocument merged, copy, split;
int dims[2];
int rgba[96*80*4], restored[96*80*4];
verify(merged.appendTable(table) && merged.measureDocument(96,dims) && dims[1]>=34 &&
       merged.plainText().find("Preserved")==-1 &&
       merged.exportPixels(96,80,-1,rgba) && color(rgba,96,90,dims[1]-3)==0x00ff00,
       "row and column spans paint one cell across their bounds");
verify(styled.splitCell(0,0) && !styled.splitCell(0,0) && styled.cellText(0,1)=="Preserved" &&
       split.appendTable(styled) && split.plainText().find("Preserved")>=0 &&
       merged.plainText().find("Preserved")==-1, "split reveals preserved cells in an independent copy");
verify(merged.saveNative("table.cktxt") && copy.loadNative("table.cktxt") &&
       copy.exportPixels(96,80,-1,restored), "table settings and inline runs persist");
0=>int mismatch;
for(0=>int i;i<rgba.size();i++) if(rgba[i]!=restored[i]) mismatch++;
verify(!mismatch, "merged table has the same pixels after reload");

TextFolio folio;
TextPage page;
TextDocument blank;
TextFrame frame;
RasterImage image;
TextFolioImage link;
page.width(64);
page.height(64);
verify(folio.insertPage(0,blank,page) && frame.setGeometry(0,0,16,16) &&
       image.importPixels(2,2,[255,0,0,255,0,0,255,255,255,0,0,255,0,0,255,255]) &&
       image.save("source.png") && link.link("source.png") && link.attach(folio,0,frame)==0,
       "attach a local image link as an embedded preview");
int pixels[64*64*4];
verify(frame.setGeometry(16,0,16,16) && TextFolioImage.cropped(folio,0,frame,image,1,0,1,2)==1 &&
       image.width()==2 && folio.exportPages(0,-1,0,0,pixels) &&
       color(pixels,64,18,8)==0x0000ff, "crop preserves the source and scales to the frame");
verify(folio.fitImage(0,0,1) && image.fill(0,255,0,255) && image.save("updated.png") &&
       link.link("missing.png") && !link.refresh(folio,0,0) &&
       link.link("updated.png") && link.refresh(folio,0,0) && folio.exportPages(0,-1,0,0,pixels) &&
       color(pixels,64,8,8)==0x00ff00, "refresh preserves frame settings and rejects missing files");

VectorImage mask;
mask.create(2,2);
mask.addRect(0,0,1,2,0xffffff,1.0);
verify(frame.setGeometry(32,0,16,16) && TextFolioImage.clipped(folio,0,frame,image,mask)==2 &&
       frame.setGeometry(48,0,16,16) && TextFolioImage.masked(folio,0,frame,image,[0,255,0,255])==3 &&
       folio.exportPages(0,-1,0,0,pixels) && color(pixels,64,34,8)==0x00ff00 &&
       color(pixels,64,46,8)==0xffffff && color(pixels,64,50,8)==0xffffff &&
       color(pixels,64,62,8)==0x00ff00, "vector clip and per-pixel alpha mask");
verify(folio.layerStyle(0,3,1,1,0,1,1,0,0) && folio.exportPages(0,-1,0,0,pixels) &&
       color(pixels,64,63,0)==0xffffff &&
       TextFolioImage.rgb(2,[120.0,1.0,1.0])==0x00ff00 &&
       TextFolioImage.rgb(0,[0.25,0.5,1.0])==0x4080ff,
       "frame shape clips independently and shared conversion packs RGB");
