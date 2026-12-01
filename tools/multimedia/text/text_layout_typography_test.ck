@import "./TextFolioLayout.ck";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

TextStyle style;
TextFrame box, column;
TextFlow flow, restored, variable;
box.width(100);
box.height(48);
box.x(5);
verify(flow.appendColumns(box,3,28,6) && flow.frameCount()==3 &&
       flow.getFrame(2,column) && column.x()==73 && column.width()==28 &&
       variable.appendColumns(box,[17,23,36],4) && variable.getFrame(2,column) &&
       column.x()==53 && column.width()==36,
       "column geometry and sequencing");
verify(!flow.appendColumns(box,3,30,6) && flow.frameCount()==3 &&
       flow.setText("one two three four five six seven eight",style) &&
       flow.layout() && flow.frameText(0).length()>0 && flow.frameText(1).length()>0,
       "column overflow and atomic invalid geometry");

style.metrics("M M")=>vec4 metrics;
style.metrics("MMMM")=>vec4 unspaced;
verify(metrics.x>0 && metrics.y>metrics.z && metrics.z>0 && metrics.w>0 &&
       style.fontMetrics().x>0 && style.fontMetrics().y>0 &&
       style.metrics("MMMM").x>metrics.x, "logical width height baseline and descent");
verify(style.wordSpacing(12) && style.metrics("M M").x>metrics.x &&
       style.metrics("MMMM").x==unspaced.x && !style.wordSpacing(129),
       "word separators expand independently");
verify(style.openTypeFeatures("kern=0,liga=0,calt=0,smcp=1,salt=1") &&
       style.openTypeFeatures("") && MediaFonts.familyCount()>0 &&
       MediaFonts.familyAt(0)!="" && MediaFonts.faceAt(MediaFonts.familyAt(0),0)!="" &&
       MediaFonts.faceAt(MediaFonts.familyAt(0),9999)=="", "font families faces and shaping controls");
MediaGeometry guides;
verify(TextFolioLayout.typeGrid(guides,style,4,4,1,3) &&
       guides.snap(0,6)==5 && guides.addGuide(0,22,0) &&
       MediaGeometry.align(22,10,0.5)==17 &&
       MediaGeometry.equalGapPosition(0,100,30,10,3,1)==45, "numeric type grid guides and alignment");

verify(box.baselineGrid(24,7) && !box.baselineGrid(-1,0) &&
       flow.setFrame(0,box) && flow.layout() && flow.saveNative("columns.ckflow") &&
       restored.loadNative("columns.ckflow") && restored.layout() &&
       flow.frameText(0)==restored.frameText(0), "baseline grid survives flow round trip");

TextDocument empty, document, reopened;
TextPage paper;
TextFolio folio;
paper.width(64);
paper.height(64);
verify(folio.insertPage(0,empty,paper), "page for frame fit");
box.x(0);
box.width(40);
box.height(40);
[255,0,0,255,255,0,0,255] @=> int image[];
int pixels[64*64*4];
verify(folio.addImage(0,box,2,1,image)==0 && folio.fitImage(0,0,1) &&
       folio.exportPages(0,-1,0,0,pixels) && pixels[1]==255 &&
       pixels[(15*64)*4]==255 && pixels[(15*64)*4+1]==0 && folio.fitImage(0,0,2) &&
       folio.exportPages(0,-1,0,0,pixels) && pixels[0]==255,
       "contain and cover preserve aspect ratio");
verify(folio.fitFrame(0,0) && folio.exportPages(0,-1,0,0,pixels) &&
       pixels[0]==255 && pixels[9]==255, "frame resized to raster dimensions");

style.wordSpacing(4);
verify(style.outline(2,0xff0000) && style.shadow(3,3,0x0000ff) &&
       style.script(1)==1 && style.script(2)==2 && style.script(0)==0 &&
       style.underline(1)==1 && style.strikethrough(1)==1 &&
       document.addParagraph("Outline",style)>=0 &&
       document.saveNative("effects.cktxt") && reopened.loadNative("effects.cktxt") &&
       reopened.exportPixels(64,64,-1,pixels),
       "decorations and typography survive document round trip");
0=>int red;
0=>int blue;
for(0=>int i;i<pixels.size();4+=>i) {
    if(pixels[i]>0 && pixels[i+3]) red++;
    if(pixels[i+2]>0 && pixels[i+3]) blue++;
}
verify(red>0 && blue>0,"glyph outline and shadow paint");
