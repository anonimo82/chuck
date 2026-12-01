@import "./TextFolioImage.ck";
@import "./TextFolioPalette.ck";
@import "./TextFolioIndex.ck";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

TextFolioPalette palette;
verify(TextFolioPalette.cmyk(0).w==1 && TextFolioPalette.cmyk(0xff0000).y==1 &&
       TextFolioPalette.rgb(TextFolioPalette.cmyk(0x6080a0))==0x6080a0 &&
       TextFolioPalette.rgb(@(-1,0,0,0))==-1, "computational CMYK round trip and validation");
verify(palette.set("Ink sample",0x783412) && palette.color("Ink sample")==0x783412 &&
       palette.color("RebeccaPurple")==0x663399 && palette.color("darkslategray")==0x2f4f4f &&
       palette.color("green")==0x008000 && palette.color("invalidname")==-1,
       "named inks and CSS color names");
verify(palette.importPalette("swatches.gpl","Slot ") && palette.size()==2 &&
       palette.color("Slot 0")==0x00ff00 && palette.color("Slot 1")==0xff0000 &&
       !palette.importPalette("missing.gpl","Bad ") && palette.size()==2,
       "import and reuse palette snapshots");

TextFolio folio;
TextDocument doc;
TextStyle style;
TextPage page;
page.width(144);
page.height(108);
style.font("Sans");
verify(doc.addParagraph("Publication text",style) && folio.insertPage(0,doc,page) &&
       folio.insertPage(1,doc,page) && folio.insertPage(2,doc,page) &&
       folio.section(0,3,7,"P-"), "three folio pages share a numbering sequence");
TextFolioIndex entries;
verify(entries.mark("Opening",0,0) && entries.mark("Details",1,1) &&
       entries.mark("Zebra",2,-1) && entries.mark("Alpha",1,-1) &&
       entries.mark("Alpha",0,-1) && entries.mark("Alpha",0,-1), "contents and index markers");
entries.build(folio,style,0) @=> TextDocument contents;
entries.build(folio,style,1) @=> TextDocument index;
TextParagraphStyle indent;
verify(contents!=null && index!=null && contents.paragraphCount()==2 &&
       contents.paragraphText(0)=="Opening\tP-7" &&
       contents.getParagraphLayout(1,indent) && indent.marginLeft()==12 &&
       index.paragraphText(0)=="Alpha\tP-7, P-8" && index.paragraphText(1)=="Zebra\tP-9",
       "contents levels and sorted unique index page references");
verify(folio.section(0,3,12,"R-") &&
       entries.build(folio,style,1).paragraphText(0)=="Alpha\tR-12, R-13",
       "index updates when the page section changes");

RasterImage raster;
TextFrame frame;
verify(raster.create(8,8) && raster.fill(100,50,25,255) &&
       frame.setGeometry(60,40,48,48) && TextFolioImage.sampled(folio,1,frame,raster,4,4,1)==0 &&
       raster.width()==8, "resample embedded image using shared bilinear filter");

TextPdfOptions options, tiny, paths;
verify(!options.range(2,1) && options.range(1,3) &&
       options.bookmark(1,"Details") && options.bookmark(2,"Appendix") &&
       options.link(1,4,4,32,12,2,"") &&
       options.link(2,4,4,35,12,-1,"https://example.test/a?x=1") &&
       !options.link(2,4,4,35,12,-1,"javascript:alert(1)") &&
       folio.savePDF("selection.pdf",options), "PDF intervals bookmarks and links");
verify(!folio.savePDF("selection.pdf",options) && !folio.savePDF("wrong.svg",options) &&
       tiny.maxBytes(64) && !folio.savePDF("too-small.pdf",tiny) &&
       folio.savePDF("complete.pdf"), "exclusive export and byte size limit");
verify(paths.range(0,1) && paths.outlineText(1) && folio.savePDF("outlines.pdf",paths),
       "path-based text export");
verify(options.range(1,2) && !folio.savePDF("invalid-link.pdf",options),
       "range rejects links whose target was omitted");
