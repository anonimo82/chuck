// An animated publication desk built with TextIO, vectors and raster layers.
@import "TextIO";
@import "RasterIO";
@import "VideoIO";
@import "VectorIO";
@import "MediaGeometry";
@import "../../tools/multimedia/text/FolioCode.ck";
@import "../../tools/multimedia/text/FolioGraphics.ck";
@import "../../tools/multimedia/text/TextFolioImage.ck";
@import "../../tools/multimedia/text/TextFolioPalette.ck";
@import "../../tools/multimedia/text/TextFolioIndex.ck";
@import "../../tools/multimedia/text/TextFolioNotes.ck";
@import "../../tools/multimedia/text/FolioBatch.ck";
@import "MediaAnalysis";

320=>int W;
180=>int H;
250=>int PW;
230=>int PH;
206=>int viewWidth;
154=>int viewHeight;

fun void ensure(int ok,string task) {
    if (!ok) {
        <<< "ERROR",task >>>;
        me.exit();
    }
}

fun void addPhoto(TextFolio book,RasterImage desk,float t,int id) {
    int image[120*64*4];
    for (0=>int y;y<64;y++) for (0=>int x;x<120;x++) {
        4*(y*120+x)=>int i;
        36+(86*y/64)=>image[i];
        113+55*y/64=>image[i+1];
        155+46*y/64=>image[i+2];
        255=>image[i+3];
        if ((x-83)*(x-83)+(y-20)*(y-20)<14*14) {
            253=>image[i];196=>image[i+1];111=>image[i+2];
        }
        if (y>42+11*Math.sin(x*0.082)) {
            32=>image[i];83=>image[i+1];106=>image[i+2];
        }
    }
    TextFrame box;
    ensure(box.setGeometry(id==9 ? 12+(56*(1-t))$int : 22,75,id==15 ? 166 : 120,76),"lay out the image frame");
    if (id==9 && t<0.24) return;
    if (id==44) {
        RasterImage source;
        ensure(source.importPixels(120,64,image) && TextFolioLayout.raster(book,0,box,source)==0,
            "embed an independent copy of the raster source");
        if (t>0.43) ensure(source.fill(42,169,114,255),"change the source after embedding");
        int thumbnail[70*38*4];
        ensure(source.resize(70,38) && source.exportPixels(thumbnail) &&
            desk.composite(236,53,70,38,thumbnail,1),"show the independently edited original");
        return;
    }
    if (id==45 && t>0.38) {
        RasterImage source;
        ensure(source.importPixels(120,64,image) &&
            TextFolioImage.cropped(book,0,box,source,48,0,64,64)==0,"crop around the sun before placing the copy");
        return;
    }
    ensure(book.addImage(0,box,120,64,image)>=0,"attach the procedural image");
    if (id==7 && t>0.15) book.layerStyle(0,0,1,1,0,0,t,0,0);
    if (id==15 && t>0.56) book.fitFrame(0,0);
    if (id==47 && t>0.42) ensure(book.layerStyle(0,0,1,1,0,1,1,0,0),"clip the attached image to an ellipse");
}

fun void graphic(RasterImage board,VectorImage art,int x,int y,int width,int height) {
    if (art==null) return;
    int data[width*height*4];
    ensure(art.exportPixels(width,height,data) && board.composite(x,y,width,height,data,1.0),
        "show the generated vector publication element");
}

fun void flowProof(RasterImage output,int id,float t) {
    TextStyle style;
    style.font("Segoe UI"); style.fontSize(13); style.color(0x263b59);
    TextFrame box, nextFrame;
    TextFlow flow;
    VectorImage overlay;
    overlay.create(W,H);
    "Coastal light changes by the hour. The archive follows the old ferry route from the dunes to the harbor, recording the sounds and colors left behind. At dusk the lights appear along the water."=>string phrase;
    if (id==11) {
        1+(t>0.33)+(t>0.66)=>int columns;
        12=>int gap;
        (266-(columns-1)*gap)/columns=>int width;
        ensure(box.setGeometry(27,34,266,108) && flow.appendColumns(box,columns,width,gap),"rebuild the column layout");
        for (0=>int i;i<columns;i++) overlay.addRect(27+i*(width+gap),34,width,108,0x589ac5,0.12);
        overlay.addText(columns+" columns","Segoe UI",13,650,0,27,147,0x305e78,1);
    } else if (id==26) {
        119+(29*t)$int=>int x;
        ensure(box.setGeometry(22,18,276,150) &&
            flow.setContourFrames(box,[x$float,32.0,x+72.0,66.0,x+48.0,133.0,x-23.0,108.0],19,7),
            "wrap the text around the moving polygon");
        overlay.addPolygon([x$float,32.0,x+72.0,66.0,x+48.0,133.0,x-23.0,108.0],0x367a9a,0.76);
    } else {
        (id==24 ? 116 : 274-(200*t)$int)=>int width;
        (id==22 ? 49 : 93)=>int height;
        if (id==22) "A hy­phen changes the line break."=>phrase;
        ensure(box.setGeometry(22,33,width,height) && flow.appendFrame(box)>=0,"set the active text frame");
        overlay.addRect(22,33,width,height,0x589ac5,0.12);
        if (id==24 && t>0.35) {
            ensure(nextFrame.setGeometry(166,33,131,93) && flow.appendFrame(nextFrame)>=0,"link the continuation frame");
            overlay.addRect(166,33,131,93,0x589ac5,0.12);
            overlay.addLine(139,76,164,76,2,0x39749c,1);
        }
    }
    ensure(flow.setText(phrase,style) && flow.layout(),"run the text layout");
    if (id==25 || id==24)
        overlay.addText("Overflow  "+flow.overflowBytes()+" bytes","Segoe UI",13,650,0,22,148,0x305e78,1);
    int data[W*H*4];
    ensure(flow.exportPage(0,W,H,0xf6f7fa,data) && output.importPixels(W,H,data),"show the actual flowed text");
    graphic(output,overlay,0,0,W,H);
}

fun void setTable(TextDocument body,TextStyle detail,int id,float t) {
    TextTable table, duplicate;
    (id==31 ? 2+(2*t)$int : 2)=>int rows;
    ensure(table.create(rows,2),"create the editable table");
    for (0=>int i;i<rows;i++) {
        ensure(table.setCell(i,0,i==0 ? "Study" : "Plate "+i,detail) &&
            table.setCell(i,1,i==0 ? "Frames" : ""+(12+24*i),detail),"populate the table cells");
    }
    if (id==32 || id==36) {
        ensure(table.columnWeight(0,1.0+2.2*t)>0,"change the width of the first column");
        if (id==36 && t>0.4) {
            ensure(duplicate.copyFrom(table) && duplicate.setCell(0,0,"Copy",detail) &&
                body.appendTable(table) && body.appendTable(duplicate),"duplicate the configured table");
            return;
        }
    }
    if (id==33) {
        ensure(table.mergeCells(0,0,1,2),"merge the top cells");
        if (t>0.45) ensure(table.splitCell(0,0),"restore the covered cell");
    }
    if (id==34) {
        TextContainer insets;
        insets.paddingLeft(4+(22*t)$int); insets.paddingTop(4+(14*t)$int);
        ensure(table.setCellContainer(0,0,insets),"apply padding inside the cell");
    }
    if (id==35 && t>0.35) {
        TextStyle emphasis;
        emphasis.inherit(detail); emphasis.bold(1);
        TextFlow flow;
        TextRun run;
        ensure(flow.setText("Head",detail) && run.set(" styled",emphasis) &&
            flow.appendRun(run) && flow.copyToCell(table,0,0),"place the styled flow inside the cell");
    }
    ensure(body.appendTable(table),"render the edited table in the actual page");
}

fun void paletteProof(RasterImage output,int id,float t) {
    ensure(output.create(W,H) && output.fill(246,247,250,255),"clear the ink proof");
    TextFolioPalette palette;
    VectorImage overlay;
    overlay.create(W,H);
    (40+300*t)$int=>int hue;
    TextFolioImage.rgb(2,[hue$float,0.82,0.78])=>int rgb;
    if (id==50) {
        overlay.addText("HSV   "+hue+"°   82%   78%","Segoe UI",18,650,0,31,20,0x263b59,1);
        overlay.addRect(31,59,257,69,rgb,1);
        overlay.addText("RGB   "+((rgb>>16)&255)+"   "+((rgb>>8)&255)+"   "+(rgb&255),
            "Segoe UI",18,650,0,31,140,0x263b59,1);
    } else if (id==51) {
        TextFolioPalette.cmyk(rgb)=>vec4 ink;
        [ink.x,ink.y,ink.z,ink.w] @=> float components[];
        ["C","M","Y","K"] @=> string names[];
        [0x118bb0,0xa21770,0xd4b700,0x212327] @=> int inks[];
        for (0=>int i;i<4;i++) {
            overlay.addText(names[i],"Segoe UI",13,650,0,27,19+36*i,0x263b59,1);
            overlay.addRect(49,21+36*i,150,15,0xdfe4ea,1);
            if (components[i]>0) overlay.addRect(49,21+36*i,150*components[i],15,inks[i],1);
        }
        overlay.addRect(220,32,72,109,rgb,1);
    } else {
        (id==52 ? "Special ink" : (id==56 && t>0.55 ? "RebeccaPurple" : "Accent"))=>string name;
        ensure(palette.set("Special ink",0x783412) && palette.set("Accent",rgb),"register the named swatches");
        palette.color(name)=>int value;
        overlay.addText(name,"Segoe UI",22,650,0,26,20,0x263b59,1);
        overlay.addRect(26,62,107,74,value,1);
        if (id==84 && t>0.34) {
            overlay.addRect(160,62,134,25,value,1);
            overlay.addCircle(182,116,18,value,1);
            overlay.addText("Same swatch","Segoe UI",14,650,0,212,105,value,1);
        } else overlay.addText("RGB "+((value>>16)&255)+", "+((value>>8)&255)+", "+(value&255),
            "Segoe UI",14,650,0,151,87,value,1);
    }
    graphic(output,overlay,0,0,W,H);
}

fun void proof(RasterImage output,int id,float t,int sample,string prefix) {
    if (id==11 || (id>=22 && id<=26 && id!=23)) {
        flowProof(output,id,t);
        return;
    }
    if (id==50 || id==51 || id==52 || id==56 || id==84) {
        paletteProof(output,id,t);
        return;
    }
    TextFolio book;
    TextDocument body;
    TextStyle heading, copyStyle, detail;
    TextPage page;
    TextParagraphStyle style;
    page.width(PW); page.height(PH);
    if (id==3) ensure(TextFolioLayout.paper(page,"A5",t>0.48),"set the paper format and orientation");
    page.marginLeft(12); page.marginRight(12); page.marginTop(10); page.marginBottom(10);
    heading.font("Segoe UI"); heading.fontSize(22);
    heading.color(0x263b59);
    copyStyle.font("Georgia"); copyStyle.fontSize(10);
    copyStyle.color(0x47576b);
    detail.font("Segoe UI"); detail.fontSize(9);
    detail.color(0x305e78);
    if (id==16 || id==17) {
        ["Georgia","Segoe UI","Times New Roman","Arial"] @=> string families[];
        heading.font(families[Math.min(3,Math.floor(t*4))$int]);
    }
    if (id==19) {
        heading.font("Georgia");
        ensure(heading.openTypeFeatures(t<0.44 ? "liga=0" : "liga=1"),"toggle ligature shaping");
        ensure(body.addParagraph("office affine",heading),"shape the visible ligatures");
    } else if (id==23) {
        ensure(body.addParagraph(t<0.28 ? "Cafe / ChucK" : "Café — 日本語",heading),"shape multilingual editorial text");
    } else {
        ensure(body.addParagraph("Signal & Form",heading),"place the editorial title");
    }
    if (id==10) style.marginLeft((48*t)$int);
    if (id==13) {
        MediaGeometry guides;
        ensure(guides.grid(24,18,0,0),"set the alignment grid");
        style.marginLeft(guides.snap(0,61*t)$int);
    }
    if (id==14 && t>0.45) style.alignment(1);
    if (id==18) style.lineSpacing(1.0+1.05*t);
    if (id==21) style.alignment(Math.min(2,Math.floor(t*3))$int);
    ensure(body.addParagraph(id==18 ? "The tide advances under the bridge. Light climbs the harbor wall and fades behind the rocks. Another ferry arrives."
        : "An atlas of procedural art, sound and moving images.",copyStyle)
        && body.setParagraphLayout(1,style),"apply the changing paragraph layout");
    if (id==27 && t>0.35) {
        TextStyle derived;
        ensure(derived.inherit(heading) && body.addParagraph("Inherited style",derived),"reuse the stored character style");
    } else if (id==28 && t>0.35) {
        TextParagraphStyle base, inherited;
        base.marginLeft(28); base.alignment(1);
        ensure(inherited.inherit(base) && body.setParagraphLayout(1,inherited),"apply inherited paragraph layout");
    } else if (id==29) {
        ["Operations","Color study","Editorial notes","Final proof"] @=> string items[];
        TextNode list;
        TextList options;
        options.mode(1);
        ensure(list.createList(options),"create a native bullet list");
        for (0=>int i;i<Math.floor(4*t)+1 && i<4;i++) {
            TextNode item;
            ensure(item.setParagraph(items[i],detail) && list.appendChild(item),"add a list item");
        }
        ensure(body.appendNode(list),"render the native list markers");
    } else if (id==30 && t>0.35) {
        TextFolioNotes notes;
        ensure(notes.set("ref","Field notes recorded at low tide.",-1) &&
            body.addParagraph(notes.endnotes(detail).paragraphText(0),detail),"generate the endnote from the source note");
    } else if (id>=31 && id<=36) {
        setTable(body,detail,id,t);
    } else if (id==85) {
        FolioBatch.document("Field inventory",["Valley","Coast"],["24 frames","36 frames"],detail) @=> TextDocument fromRows;
        ensure(fromRows!=null,"build a publication from structured rows");
        if (t>0.35) fromRows @=> body;
    } else {
        if (id==20) {
            TextRun lowered, suffix;
            TextFlow formulaFlow;
            TextStyle formula, sub;
            formula.inherit(heading); sub.inherit(heading);
            if (t>0.4) sub.script(2);
            ensure(formulaFlow.setText("H",formula) && lowered.set("2",sub) && suffix.set("O",formula) &&
                formulaFlow.appendRun(lowered) && formulaFlow.appendRun(suffix) &&
                body.appendFlow(formulaFlow),"lower the numeric glyph within the formula");
        }
    }
    ensure(output.create(W,H) && output.fill(11,21,40,255),"clear the layout desk");
    if ((id==1 || id==4) && t<0.24) {
        VectorImage pending;
        pending.create(W,H);
        pending.addText(id==1 ? "New folio" : "Page 1 queued for raster rendering",
            "Segoe UI",15,650,0,45,73,0xd8eaff,1);
        graphic(output,pending,0,0,W,H);
        return;
    }
    ensure(book.insertPage(0,body,page),"build the native folio page");
    if (id==7 || id==8 || id==9 || id==15 || id==44 || id==45 || id==47 || id==83)
        addPhoto(book,output,t,id);
    if (id==8 && t>0.35) {
        TextFrame frame;
        TextDocument caption;
        ensure(frame.setGeometry(22,158,198,28) && caption.addParagraph("Plate 01 / Coastal light",copyStyle) &&
            book.addText(0,frame,caption)>=0,"attach the caption to its layout frame");
    }
    TextDocument continuation;
    ensure(continuation.addParagraph("Coastal survey",heading) &&
        continuation.addParagraph("Light, sound and weather across the water.",copyStyle),"prepare a distinct continuation page");
    if (id==2 || id==5 || id==6 || id==64 || id==68 || id==71 || id==72 || id==86)
        if(t>0.44) ensure(book.insertPage(id==2 ? 0 : 1,continuation,page),"insert the next publication page");
    if (id==5 && t>0.44) {
        ensure(page.setHeader("STUDIO NOTES",detail,22) &&
            book.applyTemplate(0,book.pages(),page),"apply the running header to both pages");
    }
    if (id==6 && book.pages()>1) ensure(book.section(0,2,1,"Appendix-"),"prefix the actual page labels");
    if (id==71 && book.pages()>1) {
        TextFolioIndex entries;
        ensure(book.section(0,2,7,"P-") && entries.mark("Signal & Form",0,0) &&
            entries.mark("Coastal survey",1,1),"index the two actual folio pages");
        entries.build(book,copyStyle,0) @=> TextDocument contents;
        ensure(contents!=null && book.insertPage(0,contents,page),"assemble the generated contents page");
    }
    if (id==83 && t>0.44) {
        TextFolio duplicate;
        ensure(duplicate.copyFrom(book) && duplicate.duplicatePage(0,1) &&
            duplicate.layerStyle(0,0,1,1,0,0,1,15,0),"reuse and transform the duplicated composition");
        duplicate @=> book;
    }
    if (sample==15 && id>=64 && id<=68) {
        TextPdfOptions options;
        if (id==68) ensure(options.bookmark(1,"Coastal survey"),"attach the bookmark to the second page");
        ensure(book.savePDF(prefix+"proof.pdf",options),"export the actual folio document");
    }
    if (sample==15 && id==86) {
        TextFolio brief;
        int results[2];
        ensure(brief.insertPage(0,body,page) &&
            FolioBatch.export([brief,book],[prefix+"brief.pdf",prefix+"proof.pdf"],[1,1],results)==2,
            "export both independent publications in one batch");
    }
    if (sample==15 && id==87) ensure(book.saveNative(prefix+"proof.ckfolio") &&
        MediaFileState.backup(prefix+"proof.ckfolio",prefix+"backup.ckfolio",0),"save the native folio and create its backup");
    page.width()=>int actualWidth;
    page.height()=>int actualHeight;
    ((id==5 || id==64 || id==68 || id==72 || id==83) && book.pages()>1 && t>0.74 ? 1 : 0)=>int currentPage;
    int raster[actualWidth*actualHeight*4];
    ensure(book.exportPages(currentPage,-1,0,0,raster),"render the active folio page");
    21=>int left;
    Math.min(viewWidth$float/actualWidth,viewHeight$float/actualHeight)=>float scale;
    (actualWidth*scale)$int=>int shownWidth;
    (actualHeight*scale)$int=>int shownHeight;
    left+(viewWidth-shownWidth)/2=>left;
    if (book.pages()>1) output.fillRect(left+12,22,shownWidth,shownHeight,97,135,160,255);
    RasterImage preview;
    int display[shownWidth*shownHeight*4];
    ensure(preview.importPixels(actualWidth,actualHeight,raster) && preview.resize(shownWidth,shownHeight) &&
        preview.exportPixels(display) && output.composite(left,12,shownWidth,shownHeight,display,1),
        "show the native layout while editing");
    if (id==12 || id==13 || id==14) {
        MediaGeometry grid;
        (id==12 ? 24-(12*t)$int : 24)=>int spacing;
        ensure(grid.grid(spacing,18,0,0),"create the visible layout guides");
        if (id==12 || id==13)
            for (0=>int col;col*spacing<actualWidth;col++) {
                (left+grid.snap(0,col*spacing)*scale)$int=>int x;
                output.line(x,12,x,12+shownHeight,94,188,223,255);
            }
        if (id==12)
            for (0=>int row;row*18<actualHeight;row++) {
                (12+grid.snap(1,row*18)*scale)$int=>int y;
                output.line(left,y,left+shownWidth,y,94,188,223,255);
            }
        if (id==14)
            output.line(left+shownWidth/2,12,left+shownWidth/2,12+shownHeight,94,188,223,255);
    }
    if (id==73 && t>0.35) graphic(output,FolioCode.qr(t<0.63 ? "CHUCK" : "SIGNAL AND FORM"),108,56,99,99);
    if (id==76) graphic(output,FolioGraphics.bars([0.3+4*t,2.1,3.8-1.6*t],0x277c9b),108,63,110,81);
    VectorImage annotation;
    annotation.create(W,H);
    string label;
    if (id==3) actualWidth+" x "+actualHeight+" px"=>label;
    if (id==1) "New folio | "+book.pages()+" page"=>label;
    if (id==2 || id==5 || id==6 || id==72 || id==83) "Page "+book.label(currentPage)=>label;
    if (id==4) "RGBA | "+actualWidth+" x "+actualHeight=>label;
    if (id==16) heading.font()=>label;
    if (id==17) "Ascent "+(heading.fontMetrics().x$int)+" px"=>label;
    if (id==19) (t<0.44 ? "Ligatures off" : "Ligatures on")=>label;
    if (id==31) "Rows "+(2+(2*t)$int)=>label;
    if (id==44) (t<0.43 ? "Source" : "Edited source")=>label;
    if (id==64 && sample>=15) "PDF | "+book.pages()+" pages"=>label;
    if (id==66 && sample>=15) "PDF | embedded font"=>label;
    if (id==67 && sample>=15) "PDF | compressed streams"=>label;
    if (id==68 && sample>=15) "PDF | bookmark to p. 2"=>label;
    if (id==73) (t<0.63 ? "CHUCK" : "SIGNAL AND FORM")=>label;
    if (id==86 && sample>=15) "2 PDF files"=>label;
    if (id==87 && sample>=15) "Folio + native backup"=>label;
    if (id==88 && t>0.4) {
        ensure(book.validate(),"validate the renderable folio");
        "Structure valid"=>label;
    }
    if (label.length()) {
        annotation.addRect(171,143,146,25,0x1d3854,0.98);
        annotation.addText(label,"Segoe UI",11,650,0,176,149,0xe2edff,1);
        graphic(output,annotation,0,0,W,H);
    }
}

ensure(me.args()==2,"provide a publication family and output prefix");
Std.atoi(me.arg(0))=>int id;
VideoWriter movie;
ensure(movie.open(me.arg(1)+"result.mkv",W,H,12),"open the publication animation recorder");
int pixels[W*H*4];
for (0=>int i;i<30;i++) {
    RasterImage stage;
    proof(stage,id,i/29.0,i,me.arg(1));
    ensure(stage.exportPixels(pixels) && movie.appendFrame(pixels),"record the active publication proof");
}
ensure(movie.finish(),"finish the publication animation");
<<< "production canvas",W,H,"frames",30 >>>;
