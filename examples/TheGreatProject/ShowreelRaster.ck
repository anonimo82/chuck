// Production-scale procedural demonstrations for the raster showreel.
// Invoke through showreel.ck. Frames are sampled at 12 fps and encoded there.
@import "RasterIO";
@import "VideoIO";
@import "VectorIO";
@import "MediaGeometry";
@import "MediaAnalysis";
@import "TextIO";

320=>int W;
180=>int H;
float allPixels[W*H];
int originalPixels[W*H*4];
int framePixels[W*H*4];
RasterImage artwork;

fun void ensure(int ok,string task) {
    if (!ok) {
        <<< "ERROR",task >>>;
        me.exit();
    }
}

fun int byte(float value) {
    return Math.max(0,Math.min(255,Math.round(value)))$int;
}

fun void copy(RasterImage destination,RasterImage source) {
    ensure(destination.copyFrom(source,1),"copy the current raster state");
}

fun void buildArtwork(RasterImage image) {
    int data[W*H*4];
    for (0=>int y;y<H;y++) for (0=>int x;x<W;x++) {
        y/(H$float)=>float t;
        (y>121+11*Math.sin(0.048*x)+8*Math.sin(0.027*x))=>int land;
        (y>143+12*Math.sin(0.033*x+1.4))=>int front;
        byte(21+39*t+12*Math.sin(x*0.018))=>int red;
        byte(48+55*t)=>int green;
        byte(89+53*t)=>int blue;
        if (land) { 40+(x+y)%11=>red; 100+((x*3+y)%18)=>green; 109=>blue; }
        if (front) { 15=>red; 49+((x+y)%9)=>green; 68=>blue; }
        4*(y*W+x)=>int i;
        red=>data[i]; green=>data[i+1]; blue=>data[i+2]; 255=>data[i+3];
    }
    ensure(image.importPixels(W,H,data),"create a full-resolution procedural landscape");
    image.fillCircle(247,48,29,251,181,99,255);
    image.fillCircle(247,48,20,255,209,127,255);
    image.fillRect(22,99,13,39,62,143,153,255);
    image.fillRect(39,84,20,52,78,160,169,255);
    image.fillRect(65,92,16,42,61,132,152,255);
    for (0=>int i;i<10;i++) image.fillRect(26+i*7,107+i%3*4,2,4,236,205,149,255);
    for (0=>int i;i<20;i++) image.fillCircle(9+(i*53)%200,8+(i*29)%65,1,152,183,203,255);
    image.line(0,165,319,165,47,105,124,255);
    image.line(0,171,319,171,38,85,110,255);
}

fun void blank(RasterImage image) {
    ensure(image.create(W,H) && image.fill(11,21,40,255),"clear the stage");
}

fun void outline(RasterImage image,int x,int y,int width,int height,int r,int g,int b) {
    image.line(x,y,x+width,y,r,g,b,255);
    image.line(x,y,x,y+height,r,g,b,255);
    image.line(x+width,y,x+width,y+height,r,g,b,255);
    image.line(x,y+height,x+width,y+height,r,g,b,255);
}

fun void place(RasterImage canvas,RasterImage image,int x,int y) {
    int data[image.width()*image.height()*4];
    ensure(image.exportPixels(data) && canvas.composite(x,y,image.width(),image.height(),data,1.0),"composite a visible image");
}

fun void reveal(RasterImage changed,float progress) {
    // The effect is computed at full resolution. The moving boundary reveals
    // it alongside the unchanged pixels so the change has a stable reference.
    ensure(changed.exportPixels(framePixels),"read the processed image");
    (W*progress)$int=>int boundary;
    for (0=>int y;y<H;y++) for (boundary=>int x;x<W;x++) {
        4*(y*W+x)=>int i;
        for (0=>int ch;ch<4;ch++) originalPixels[i+ch]=>framePixels[i+ch];
    }
    ensure(changed.importPixels(W,H,framePixels),"assemble the comparison wipe");
    if (boundary>1 && boundary<W-1) changed.line(boundary,0,boundary,H-1,240,229,179,255);
}

fun void blend(RasterImage image,float t,int layersOnly) {
    RasterImage shape;
    shape.create(106,104);
    shape.fill(0,0,0,0);
    shape.fillCircle(52,51,48,230,55,121,255);
    shape.fillCircle(63,40,23,255,131,54,255);
    shape.fillRect(28,64,49,9,142,58,192,255);
    int rgba[106*104*4];
    ensure(shape.exportPixels(rgba),"prepare the colored foreground layer");
    (12+175*t)$int=>int x;
    if (layersOnly) {
        RasterLayers stack;
        RasterImage merged;
        ensure(stack.addLayer(image,"Landscape",0,0)==0 && stack.addLayer(shape,"Foreground",x,40)==1,
               "stack the landscape and foreground");
        if (t>0.62) ensure(stack.flatten(1),"flatten both visible layers");
        ensure(stack.render(merged,0,0,W,H,1),"render the evolving layer stack");
        copy(image,merged);
        if (t<=0.62) outline(image,x,40,105,103,145,218,238);
    } else {
        ensure(image.compositeMode(x,40,106,104,rgba,0.42+0.58*t,14),"apply the Color blend to two large layers");
        outline(image,x,40,105,103,245,189,207);
    }
}

fun void selection(RasterImage image,float t,int number) {
    (20+52*t)$int=>int x;
    (35+180*t)$int=>int width;
    float mask[W*H];
    ensure(RasterIO.selectShape(W,H,x,24,width,132,0,mask),"create the visible raster selection");
    if (number==13) ensure(image.retouchSelection(mask,3,11,t,0.0),"retouch inside the moving selection");
    else if (number==12) ensure(image.paintSelection(mask,51,200,215,0.72,0),"fill only the selected rectangle");
    else ensure(image.paintSelection(mask,103,230,213,0.27,0),"show covered and uncovered regions");
    outline(image,x,24,width,132,140,246,233);
}

fun void inspectPixel(RasterImage image,float t,int channelOnly) {
    (28+259*t)$int=>int x;
    (48+20*Math.sin(2*pi*t))$int=>int y;
    int sample[4];
    for (0=>int i;i<4;i++) image.pixelAt(x,y,i)=>sample[i];
    image.line(x-12,y,x+12,y,255,255,230,255);
    image.line(x,y-12,x,y+12,255,255,230,255);
    outline(image,x-7,y-7,14,14,255,239,178);
    image.fillRect(18,127,284,43,11,21,40,255);
    image.fillRect(26,134,48,29,sample[0],sample[1],sample[2],255);
    image.fillRect(87,135,190*sample[0]/255,6,240,87,107,255);
    image.fillRect(87,145,190*sample[1]/255,6,110,245,165,255);
    image.fillRect(87,155,190*sample[2]/255,6,107,194,249,255);
    if (channelOnly) outline(image,84,143,203,10,113,247,172);
}

fun void vectorWork(RasterImage image,float t,int number) {
    VectorImage vector;
    ensure(vector.create(W,H),"create a vector work layer");
    if (number==7) {
        (38+200*t)$int=>int x;
        "M 22 133 Q 74 40 "+x+" 88 C 182 128 221 17 300 48 L 300 146 Z"=>string path;
        ensure(vector.addPath(path,0xF9A8D4,0.45),"edit the filled work path");
        vector.setShapeStroke(0,0xffd5ec,1.0,2);
    } else if (number==34) {
        MediaFonts.familyCount()=>int fonts;
        ensure(fonts>0,"enumerate installed families");
        ["Arial","Georgia","Consolas","Segoe UI","Times New Roman"] @=> string preferred[];
        preferred[Math.min(4,Math.floor(5*t))$int]=>string name;
        MediaFonts.familyAt(Math.min(fonts-1,Math.floor(t*fonts))$int)=>string installed;
        for (0=>int i;i<fonts;i++) if (MediaFonts.familyAt(i)==name) name=>installed;
        ensure(vector.addText("ChucK",installed,57,700,0,25,48,0xc3ebff,1.0),"render a font specimen");
        vector.addText(installed,"Segoe UI",15,400,0,28,119,0xf9a8d4,1.0);
    } else {
        ensure(vector.addText("ChucK","Segoe UI",56,700,0,30,50,0xB6E9FF,1.0),"build editable text");
        if (t>0.30) {
            ensure(vector.textToPath(0),"convert the glyphs to vector outlines");
            vector.setShapeStroke(0,0xffafd9,1.0,1.5+3*t);
        }
    }
    int rgba[W*H*4];
    ensure(vector.exportPixels(W,H,rgba) && image.composite(0,0,W,H,rgba,1.0),"show the work layer over the artwork");
}


fun void warp(RasterImage image,float t,int number) {
    if (number==8) {
        [1.0,0.28*t,-22.0*t,0.08*t,1.0,-13.0*t,0.0014*t,0.0007*t,1.0] @=> float transform[];
        ensure(image.warpMatrix(W,H,transform,1,1),"apply the changing perspective transform");
    } else if (number==19) {
        [160.0,90.0,147.0,11.0*t,24.0] @=> float parameters[];
        ensure(image.distortGeometry(4,parameters,1,1),"propagate concentric ripples");
    } else {
        float map[W*H*2];
        MediaDeformation2D field;
        if (number==9)
            ensure(field.configure(9,6,0,0,40,36) && field.radial(160,90,116,-0.65*t),"contract the control grid");
        for (0=>int y;y<H;y++) for (0=>int x;x<W;x++) {
            2*(y*W+x)=>int i;
            if (number==9) {
                field.sampleX(x,y)=>map[i];
                field.sampleY(x,y)=>map[i+1];
            } else {
                -38*t*Math.sin(y*0.045)=>map[i];
                9*t*Math.sin(x*0.036)=>map[i+1];
            }
        }
        ensure(image.mapCoordinates(W,H,map,1,1,1),"resample through the offset field");
    }
}

fun void processEffect(RasterImage image,float t,int number) {
    if (number==17) {
        for (0=>int i;i<120;i++) image.fillRect((i*73+21)%W,(i*39+17)%H,2,2,250,242,205,255);
        ensure(image.filterSpatial(allPixels,2,2,1.0,[0.0]),"remove colored impulses with a median filter");
    } else if (number==18) {
        ensure(image.filterSpatial(allPixels,8,3,1.0,[1.55]),"boost local contrast");
    } else if (number==20) {
        ensure(image.luminousEffect(allPixels,2,0,[8.0,0.0,0.9,1.0,1.0,1.0,0.0],1.0),"apply blurred luminance glow");
    } else if (number==21) {
        ensure(image.disturbNoise(allPixels,1,42,2,1.0,1.0,[0.13,0.24,0.22]),"perturb HSV values with seeded noise");
    } else if (number==22) {
        ensure(image.detectEdges(allPixels,1,1,1.0,1.0,1.0,0),"calculate Sobel gradients");
    } else if (number==23) {
        ensure(image.morphologyRaster(allPixels,0,1+(t*11)$int,0,0.5,1.0),"expand the red channel");
    } else if (number==24) {
        ensure(image.artisticEffect(allPixels,0,4,42,[1.0,0.0,0.0],1.0),"apply a canvas weave");
    } else if (number==25) {
        ensure(image.decorativeEffect(allPixels,3,3,42,[0.9,0.5,0.2,0.8,0.4],1.0),"add vintage tint and shading");
    } else if (number==27) {
        ensure(image.paintNoise(allPixels,2,42,1,[0.065,0.065,0.3,0.5,0.00],1.0),"generate cellular noise");
    } else {
        RasterLayers stack;
        RasterImage result;
        ensure(stack.addLayer(image,"Landscape",0,0)==0 &&
            stack.configureLayerEffect(0,-1,1.95,0.0,0.3+0.7*t,1)==0 &&
            stack.render(result,0,0,W,H,1),"apply a changing Multiply effect");
        copy(image,result);
    }
    reveal(image,t);
    if (number==17) {
        // Keep the untreated impulse noise visible on the unrevealed side.
        for (0=>int i;i<120;i++) {
            (i*73+21)%W=>int x;
            if (x>W*t) image.fillRect(x,(i*39+17)%H,2,2,250,242,205,255);
        }
    }
}

fun void colorSpace(RasterImage image,float t) {
    (41+245*t)$int=>int x;
    (46+21*Math.sin(t*2*pi))$int=>int y;
    [image.pixelAt(x,y,0)/255.0,image.pixelAt(x,y,1)/255.0,image.pixelAt(x,y,2)/255.0] @=> float rgb[];
    float lab[3];
    ensure(MediaColor.convertColor(0,4,rgb,lab),"convert the sampled RGB to D65 Lab");
    image.line(x,0,x,108,243,235,195,255);
    image.fillRect(15,111,290,58,11,21,40,255);
    image.fillRect(23,120,54,38,byte(255*rgb[0]),byte(255*rgb[1]),byte(255*rgb[2]),255);
    image.fillRect(84,123,byte(lab[0]*2),9,239,231,173,255);
    image.line(183,139,183,161,128,146,176,255);
    image.fillRect((183+Math.min(0,lab[1]))$int,138,Math.max(1,Math.fabs(lab[1]))$int,8,240,92,155,255);
    image.fillRect((183+Math.min(0,lab[2]))$int,153,Math.max(1,Math.fabs(lab[2]))$int,8,120,173,250,255);
}

fun void frameTiming(RasterImage image,float t) {
    RasterSequence tape;
    RasterImage thumb;
    [130,200,415,155] @=> int delays[];
    for (0=>int i;i<delays.size();i++) {
        copy(thumb,artwork);
        thumb.fillCircle(51+63*i,67-(i%2)*18,21,245,105+29*i,167,255);
        ensure(tape.append(thumb,delays[i]),"store a frame with its own duration");
    }
    (899*t)$int=>int timeMs;
    0=>int cursor;
    0=>int page;
    while (page+1<tape.count() && timeMs>=cursor+tape.delayMs(page)) {
        tape.delayMs(page)=>int delay;
        delay +=> cursor;
        page++;
    }
    image.clear();
    ensure(tape.page(page,image),"step through the timed image sequence");
    image.fillRect(12,145,296,26,11,21,40,255);
    13=>int x;
    for (0=>int i;i<tape.count();i++) {
        tape.delayMs(i)*289/900=>int width;
        image.fillRect(x,153,width-2,9,180,90+38*i,214,255);
        width +=> x;
    }
    13+timeMs*289/900=>int play;
    image.line(play,147,play,168,240,241,207,255);
}

fun void operation(RasterImage image,int id,float t,string base,int frameIndex) {
    copy(image,artwork);
    if (id==1) {
        RasterImage tile;
        copy(tile,artwork);
        tile.resize(168,94);
        ensure(tile.resizeCanvas((168+101*t)$int,(94+57*t)$int,(76*t)$int,(38*t)$int),"expand and offset the entire artwork");
        blank(image);
        place(image,tile,19,12);
        outline(image,18,11,tile.width()+1,tile.height()+1,245,189,207);
    } else if (id==2 || id==3) {
        blend(image,t,id==2);
    } else if (id==4 || id==16) {
        inspectPixel(image,t,id==4);
    } else if (id==5) {
        RasterImage foreground;
        copy(foreground,artwork);
        foreground.fillCircle(163,86,62,238,93,123,255);
        RasterLayers layers;
        ensure(layers.addLayer(image,"Background",0,0)==0 && layers.addLayer(foreground,"Masked",0,0)==1 &&
            layers.createMask(1,t,0) && layers.render(image,0,0,W,H,1),"reveal the foreground through a changing layer mask");
        outline(image,100,23,126,126,246,197,223);
    } else if (id==6 || id==12 || id==13) {
        selection(image,t,id);
    } else if (id==7 || id==28 || id==34) {
        vectorWork(image,t,id);
    } else if (id==8 || id==9 || id==19 || id==26) {
        warp(image,t,id);
    } else if (id==10) {
        (64+180*t)$int=>int x;
        image.fillCircle(x,82,(12+54*t)$int,193,99,245,255);
        image.fillCircle(x-9,70,(3+18*t)$int,240,178,252,255);
    } else if (id==11) {
        RasterImage tip;
        tip.create(17,17);
        tip.fill(0,0,0,0);
        tip.fillCircle(8,8,7,251,219,153,255);
        ensure(image.brushStroke(tip,[28.0,99.0,29.0+259*t,93.0-45*t],1,0.0,1,19,0,0),"lay down the brush stamps along the stroke");
    } else if (id==14) {
        colorSpace(image,t);
    } else if (id==15) {
        ensure(image.adjustChroma(allPixels,0,[120.0*t,1.0]),"rotate the hue through the full artwork");
    } else if ((id>=17 && id<=25) || id==27 || id==32) {
        processEffect(image,t,id);
    } else if (id==29) {
        frameTiming(image,t);
    } else if (id==30 || id==31) {
        if (!frameIndex && id==30) ensure(image.save(base+"export.png"),"export the procedural illustration to PNG");
        if (!frameIndex && id==31) {
            float dpi[3];
            ensure(image.save(base+"input.tiff") &&
                RasterIO.writeFileResolution(base+"input.tiff",base+"print.tiff",300,150,1) &&
                RasterIO.fileResolution(base+"print.tiff",dpi) && dpi[0]==300,
                "write and verify the print resolution");
        }
        if (id==30) {
            (9+300*t)$int=>int scanX;
            image.line(scanX,6,scanX,172,255,220,137,255);
            image.fillRect(12,157,(295*t)$int+1,7,225,171,210,255);
        } else {
            (3+32*t)$int=>int inset;
            outline(image,inset,19,319-2*inset,141,246,201,133);
            for (inset=>int x; x<W-inset; 10 +=> x) image.line(x,14,x,21,246,201,133,255);
        }
    } else if (id==35) {
        RasterImage padded;
        copy(padded,artwork);
        padded.resize(214,120);
        ensure(padded.resizeCanvas(280,160,29,18),"create transparent margins");
        if (t>0.42) ensure(padded.trimAlpha(0),"trim the illustration in headless mode");
        blank(image);
        place(image,padded,18+(t*16)$int,12+(t*9)$int);
        outline(image,18+(t*16)$int,12+(t*9)$int,padded.width()-1,padded.height()-1,245,189,207);
    } else if (id==36) {
        RasterImage card;
        copy(card,artwork);
        card.resize(138,78);
        blank(image);
        (160*t+115)=>float guide;
        MediaGeometry.align(guide,138,0.5)$int=>int x;
        place(image,card,x,52);
        image.line(guide$int,12,guide$int,166,247,189,223,255);
        image.fillCircle((x+69),91,4,247,189,223,255);
    } else {
        ensure(0,"no production-scale demonstration for this family");
    }
}

ensure(me.args()==2,"supply the family number and output file prefix");
Std.atoi(me.arg(0))=>int id;
me.arg(1)=>string prefix;
buildArtwork(artwork);
ensure(artwork.exportPixels(originalPixels) && RasterIO.fillSelection(W,H,1.0,allPixels),"prepare source pixels");
VideoWriter writer;
ensure(writer.open(prefix+"result.mkv",W,H,12),"open the procedural clip encoder");
for (0=>int i;i<30;i++) {
    RasterImage frame;
    operation(frame,id,i/29.0,prefix,i);
    ensure(frame.exportPixels(framePixels) && writer.appendFrame(framePixels),"append a full raster animation frame");
}
ensure(writer.finish(),"finish the raster animation");
<<< "production canvas",W,H,"frames",30 >>>;
