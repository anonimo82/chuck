@import "./TextFolioNotes.ck";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

TextDocument doc, reopened;
TextStyle style, derived;
TextParagraphStyle paragraph, inherited;
int initial[2], adjusted[2], persisted[2];
verify(doc.addParagraph("A\tB",style) && doc.measureParagraph(0,200,initial) &&
       paragraph.tabStops([96,120]) && !paragraph.tabStops([120,96]) &&
       doc.setParagraphLayout(0,paragraph) && doc.measureParagraph(0,200,adjusted) &&
       adjusted[0]>initial[0], "explicit tab stops affect text measurement");
verify(paragraph.indent(8)==8 && paragraph.alignment(3)==3 &&
       paragraph.marginTop(6)==6 && paragraph.marginBottom(9)==9 &&
       inherited.inherit(paragraph) && doc.addParagraph("second paragraph",style) &&
       doc.applyParagraphLayout(0,2,inherited) && !doc.applyParagraphLayout(0,3,inherited) &&
       doc.measureParagraph(0,200,persisted) && persisted[1]==adjusted[1]+15,
       "paragraph spacing justification indent and collective style");
verify(doc.saveNative("paragraph.cktxt") && reopened.loadNative("paragraph.cktxt") &&
       reopened.measureParagraph(0,200,adjusted) && adjusted[0]==persisted[0] &&
       adjusted[1]==persisted[1], "tab stops persist");

TextFlow flow;
TextFrame frame, band;
frame.width(38);
frame.height(21);
verify(flow.appendFrame(frame) && flow.setText("hy­phen",style) &&
       flow.layout() && flow.frameText(0)=="hy­" && flow.overflowText()=="phen",
       "manual soft hyphen produces a valid UTF-8 break");
frame.width(160);
frame.height(40);
frame.page(1);
verify(flow.appendFrame(frame) && flow.layout() && flow.pageCount()==2 &&
       flow.frameText(1)=="phen" && flow.overflowBytes()==0,
       "text continues across pages and consumes overflow");

TextDocument bidi;
int pixels[200*80*4];
verify(paragraph.language("ar") && !paragraph.language("bad tag") &&
       paragraph.direction(2)==2 && bidi.addParagraph("العربية abc हिन्दी",style) &&
       bidi.setParagraphLayout(0,paragraph) && bidi.exportPixels(200,80,-1,pixels),
       "bidirectional Unicode and complex-script shaping");
0=>int ink;
for(3=>int i;i<pixels.size();4+=>i) if(pixels[i]) ink++;
verify(ink>30 && bidi.paragraphText(0)=="العربية abc हिन्दी","mixed scripts paint and preserve logical text");

frame.page(0);
frame.width(100);
frame.height(96);
verify(flow.setText("one two three four five six seven eight nine ten",style) &&
       flow.setContourFrames(frame,[35.0,24.0,85.0,24.0,70.0,70.0],24,2) &&
       flow.layout() && flow.getFrame(0,band) && band.width()<100 &&
       !flow.setContourFrames(frame,[1.0,2.0],24,2) && flow.ready(),
       "polygon exclusion changes available widths atomically");
verify(flow.setContourFrames(frame,[130.0,24.0,160.0,24.0,160.0,70.0,130.0,70.0],24,2) &&
       flow.layout() && flow.frameCount()==1 && flow.getFrame(0,band) &&
       band.width()==100 && band.height()==96, "moving obstacle restores full flow band");

TextNode list, nested, item;
TextList numbered, bullets;
numbered.mode(2);
numbered.number(7);
bullets.mode(1);
verify(list.createList(numbered) && nested.createList(bullets) &&
       item.setParagraph("item",style) && list.appendChild(item) &&
       nested.appendChild(item) && list.appendChild(nested) &&
       list.itemLabel(0)=="7." && list.itemLabel(1)=="8." &&
       nested.itemLabel(0)!="" && list.removeChild(0) && list.itemLabel(0)=="7.",
       "ordered numbering updates and nested bullet items");

TextDocument initials;
TextParagraphStyle initialStyle;
verify(derived.inherit(style) && initials.addParagraph("Á beginning",derived) &&
       initials.measureParagraph(0,200,initial) && initialStyle.initialScale(3) &&
       initials.setParagraphLayout(0,initialStyle) && initials.measureParagraph(0,200,adjusted) &&
       adjusted[1]>initial[1], "enlarged initial keeps its combining mark");

TextFolioNotes notes;
TextPage page;
verify(notes.set("ref","Page note",0) && notes.set("end","End note",-1) &&
       notes.marker("ref")=="[1]" && notes.marker("end")=="[2]" &&
       notes.footnotes(0,page,style,32) && page.footerHeight()==32 &&
       notes.endnotes(style).paragraphText(0)=="[2] End note",
       "page footnotes reserve space and endnotes form a document");
verify(notes.set("end","Moved note",0) && notes.remove("ref") &&
       notes.marker("end")=="[1]" && notes.text(0)=="[1] Moved note" &&
       notes.marker("ref")=="" && notes.endnotes(style).paragraphCount()==0,
       "stable note keys resolve updated references");