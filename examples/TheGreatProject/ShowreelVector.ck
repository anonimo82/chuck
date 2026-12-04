// Full-canvas vector animation recipes for the showreel.
@import "VectorIO";
@import "RasterIO";
@import "VideoIO";
@import "KeyframeIO";
@import "../../tools/multimedia/video/VideoTimeline.ck";

320 => int W;
180 => int H;
0x67e8f9 => int cyan;
0xf9a8d4 => int rose;
0xfce297 => int gold;
0xa5b4fc => int violet;

fun void ensure(int ok,string task) {
    if (!ok) {
        <<< "ERROR",task >>>;
        me.exit();
    }
}

fun void drawGrid(VectorImage stage) {
    ensure(stage.create(W,H),"create the vector work area");
    stage.addRect(0,0,W,H,0x0b1528,1.0);
    ""=>string grid;
    for (0=>int i;i<W;16 +=> i) "M "+i+" 0 L "+i+" "+H+" " +=> grid;
    for (0=>int i;i<H;16 +=> i) "M 0 "+i+" L "+W+" "+i+" " +=> grid;
    stage.addPath(grid,0x182b48,0);
    stage.setShapeStroke(1,0x182b48,1,1);
}

fun void outlined(VectorImage image,float x,float y,float w,float h,int color) {
    image.addLine(x,y,x+w,y,1,color,0.65);
    image.addLine(x,y,x,y+h,1,color,0.65);
    image.addLine(x+w,y,x+w,y+h,1,color,0.65);
    image.addLine(x,y+h,x+w,y+h,1,color,0.65);
}

fun void node(VectorImage image,float x,float y,int color) {
    image.addCircle(x,y,5,0x0b1528,1.0);
    image.addCircle(x,y,3,color,1.0);
}

fun void stroke(VectorImage image,int id,int color,float width) {
    ensure(image.setShapeStroke(id,color,1,width),"style the visible outline");
}

fun void render(VectorImage stage,VectorImage work,float clockValue,RasterImage raster) {
    int background[W*H*4];
    int overlay[W*H*4];
    ensure(stage.exportPixels(W,H,background) && work.exportPixelsAt(W,H,clockValue,overlay)
        && raster.importPixels(W,H,background) && raster.composite(0,0,W,H,overlay,1.0),
        "render the active SVG work area");
}

fun void keyframes(VectorImage work,float t,int id) {
    KeyframeCurve curve;
    (id==15 ? "step" : "linear") => string mode;
    ensure(curve.add(0,30,mode) && curve.add(1,105,mode) && curve.add(2,54,"linear"),"build the editable timing curve");
    if (id==14 && t>=0.32) ensure(curve.insert(0.55,135,"linear"),"insert a key into the timing curve");
    "M 30 "+(156-curve.valueAt(0))=>string path;
    for (1=>int i;i<=100;i++) {
        2*i/100.0=>float a;
        " L "+(30+130*a)+" "+(156-curve.valueAt(a)) +=> path;
    }
    work.addPath(path,cyan,0);
    stroke(work,0,cyan,3);
    for (0=>int i;i<curve.count();i++) node(work,30+130*curve.keyTime(i),156-curve.keyValue(i),gold);
    work.addLine(30+260*t,17,30+260*t,160,2,rose,0.85);
    work.addCircle(30+260*t,156-curve.valueAt(2*t),9,rose,0.85);
}

fun void shapes(VectorImage doc,VectorImage stage,float t,int id) {
    if (id==1) {
        ensure(doc.setTiming(24,2.5),"configure the vector frame rate");
        (22+267*t)=>float cursor;
        for (0=>int i;i<doc.fps();i++) {
            22+11*i=>float x;
            doc.addRect(x,136,8,17,x<cursor ? cyan : 0x253d5f,1);
        }
        doc.addCircle(cursor,82+24*Math.sin(t*2*pi),17,rose,1);
        doc.addLine(cursor,105,cursor,156,2,gold,1);
    } else if (id==2) {
        (28+164*t)=>float width;
        (19+77*t)=>float height;
        ensure(doc.addRect(67,35,width,height,cyan,0.71)>-1,"draw the growing rectangle");
        stroke(doc,0,cyan,2.0);
        outlined(stage,61,29,205,116,cyan);
        node(doc,67+width,35+height,gold);
    } else if (id==3 || id==4) {
        "M 26 132 L 111 33 L 182 91 L 287 38"=>string contour;
        if (id==3 && t>0.56) " L 287 131 Z" +=> contour;
        ensure(doc.addPath(contour,rose,id==3 && t>0.56 ? 0.53 : 0.0)>-1,"build the working contour");
        if (id==4 && t>0.52) ensure(doc.removePathNode(0,0,1),"remove the selected vector node");
        stroke(doc,0,cyan,5);
        node(doc,26,132,cyan);
        node(doc,111,33,id==4 && t<=0.52 ? gold : violet);
        node(doc,182,91,cyan);
        node(doc,287,38,cyan);
    } else if (id==5 || id==6) {
        doc.addRect(28,55,83,60,rose,0.88);
        doc.addCircle(105,90,35,cyan,0.69);
        if (id==5) {
            if (t>0.2) {
                ensure(doc.groupShapes(0,2)==0,"group the overlapping objects");
                ensure(doc.transformNode([0],[1.0,0.0,0.0,1.0,150*(t-0.2),0.0]),"move the grouped objects together");
                outlined(stage,25+150*(t-0.2),48,120,85,gold);
            }
        } else {
            int rootPath[0];
            ensure(doc.createLayer(rootPath,2),"create a dedicated editable layer");
            ensure(doc.transferNode([0],[2],0,0),"move the first object into the layer");
            ensure(doc.transformNode([1],[1.0,0.0,0.0,1.0,138*t,0.0]),"move the layer contents across the drawing");
            outlined(stage,27+138*t,52,84,66,gold);
        }
    } else if (id==7 || id==8) {
        doc.addRect(45,28,192,115,violet,0.7);
        doc.addRect(25,60,109,66,rose,0.9);
        if (id==7) {
            ensure(doc.translateShape(1,145*t,-29*t),"translate the selected shape");
            outlined(stage,25,60,109,66,gold);
            node(doc,134+145*t,126-29*t,gold);
        } else {
            ensure(doc.setShapeFill(1,rose,1.0-0.91*t),"reduce the foreground opacity");
            outlined(stage,25,60,109,66,gold);
        }
    } else if (id==9 || id==12) {
        ensure(doc.addPath("M 32 118 L 113 69 L 168 104 L 235 59 L 292 111",cyan,0)>-1,"build the stroked vector path");
        if (id==9) {
            stroke(doc,0,cyan,16);
            ensure(doc.setAdvancedPaint(0,0,0,0,1.0+5*t),"change the miter limit on each corner");
        } else {
            stroke(doc,0,rose,3.0);
            if (t>0.03) ensure(doc.zigzagPath(0,8+14*t,8,64),"reshape the contour with a zigzag");
        }
    } else if (id==10 || id==11) {
        doc.addRect(20,25,280,130,cyan,1);
        float axis[4];
        [0.0,0.0,1.0,0.0] @=> axis;
        [0.0,gold$float,1.0,1.0,6711295.0,1.0] @=> float stops[];
        ensure(doc.setGradient(0,0,0,axis,stops),"apply a two-stop gradient");
        if (id==10) {
            ensure(doc.setGradientStop(0,0,1,0.25+0.75*t,rose,1.0),"sweep the second color stop across the rectangle");
            node(doc,20+280*(0.25+0.75*t),152,cyan);
        } else {
            150+140*t=>float x;
            "M 21 25 L "+(x$int)+" 25 L "+((x-55)$int)+" 155 L 21 155 Z"=>string mask;
            ensure(doc.setPathMask(0,0,mask,0xffffff,1.0),"move the clipping boundary");
            stage.addLine(x,25,x-55,155,2,gold,1);
        }
    } else if (id==13) {
        doc.addRect(21,46,19,71,rose,1);
        ensure(doc.setRepeater([0],1+(11*t)$int,[23.0,2.4,0.0,1.0,1.0,0.0,0.0]),"reveal the live repeated instances");
        outlined(stage,12,39,288,98,cyan);
    } else if (id==14 || id==15) {
        keyframes(doc,t,id);
    } else if (id==16) {
        doc.addPath("M 26 127 L 103 41 L 214 47 L 275 120 Z",cyan,0.65);
        doc.addPath("M 47 54 L 155 32 L 282 91 L 191 152 Z",rose,0.72);
        ensure(doc.duplicateShape(0)==1 && doc.morphPath(1,0,2,t),"interpolate matched path nodes");
        stroke(doc,1,gold,3);
        doc.setShapeOpacity(0,0.14);
        doc.setShapeOpacity(2,0.14);
    }
}


fun void motion(VectorImage doc,VectorImage stage,float t,int id,string prefix) {
    if (id==17 || id==26 || id==27) {
        "M 28 116 L 110 46 L 220 121 L 289 58" => string track;
        stage.addPath(track,cyan,0);
        stroke(stage,stage.shapes()-1,violet,2.0);
        doc.addRect(1,1,24,24,rose,1);
        ensure(doc.setTiming(24,2.5),"configure the timeline");
        if (id==17) {
            ensure(doc.setMotionPath([0],track,prefix+"progress.curve",0,32),"attach an arc-length trajectory");
        } else {
            ensure(doc.setNodeCurve([0],0,prefix+"position.curve"),"attach a horizontal motion to the vector clip");
            doc.translateShape(0,20,69);
            if (id==27) {
                doc.checkExport("lottie",60.0,2.0)=>int compatible;
                stage.addRect(249,16,48,17,compatible ? 0x86efac : 0xf9a8d4,0.87);
                stage.addCircle(255+34*t,24,4,0x0b1528,1.0);
            }
        }
        stage.addLine(27,156,288,156,3,0x597797,1);
        node(stage,27+261*t,156,gold);
    } else if (id==18) {
        doc.addRect(33,53,64,61,rose,0.82);
        doc.addCircle(68,76,15,cyan,0.85);
        ensure(doc.groupShapes(0,2)==0,"group the illustrated source");
        doc.createComposition([0])=>int resource;
        ensure(resource==0,"snapshot the reusable composition");
        int root[0];
        for (0=>int i;i<(2*t)$int+1;i++) {
            ensure(doc.addCompositionInstance(resource,root,i+1),"place a linked composition instance");
            ensure(doc.transformNode([i+1],[1.0,0.0,0.0,1.0,94.0*(i+1),8.0*(i+1)]),"move the composed copy");
        }
    } else {
        int root[0];
        ensure(doc.createLayer(root,0),"create the scheduled layer");
        doc.addRect(54,48,210,76,violet,0.76);
        ensure(doc.transferNode([1],[0],0,0) && doc.setNodeTime([0],0,0.65,2.3,0),
            "schedule the visible layer");
        stage.addRect(30,143,258,8,0x293d5d,1);
        stage.addRect(97,143,169,8,rose,0.83);
        node(stage,30+258*t,147,gold);
        outlined(stage,53,47,211,77,cyan);
    }
}

fun void makeEmbedded(int rgb[]) {
    for (0=>int y;y<64;y++) for (0=>int x;x<112;x++) {
        4*(y*112+x)=>int i;
        if ((x-75)*(x-75)+(y-24)*(y-24)<18*18) {
            253=>rgb[i]; 187=>rgb[i+1]; 117=>rgb[i+2];
        } else if (y>42+7*Math.sin(x*0.13)) {
            88=>rgb[i]; 160=>rgb[i+1]; 162=>rgb[i+2];
        } else {
            36=>rgb[i]; 80=>rgb[i+1]; 133=>rgb[i+2];
        }
        255=>rgb[i+3];
    }
}

fun void paletteScene(VectorImage doc,VectorImage stage,float t,int id) {
    int colors[3];
    if (id==22) {
        int source[112*64*4];
        makeEmbedded(source);
        ensure(doc.detectTracePalette(source,1,colors)==3,"detect the visible source colors");
        ensure(doc.addEmbeddedImage(112,64,source,32,28,253,99)>-1,"show the sampled image");
        stage.addLine(33+251*t,29,33+251*t,125,2,gold,1);
    } else {
        doc.addRect(31,30,87,94,cyan,1);
        doc.addCircle(157,78,43,rose,1);
        doc.addRect(203,30,87,94,gold,1);
        ensure(doc.paletteSize()==3 && doc.getPalette(colors),"extract the live document palette");
    }
    for (0=>int i;i<3;i++) {
        float width;
        Math.min(1,Math.max(0,3*t-i))*65=>width;
        if (width>0.1) doc.addRect(45+77*i,137,width,22,colors[i],1);
    }
}

fun void artwork(VectorImage doc,VectorImage stage,float t,int id) {
    if (id==20) {
        ["C","Ch","Chu","Chuc","ChucK"] @=> string word[];
        word[Math.min(4,Math.floor(t*5))$int]=>string typed;
        ensure(doc.addText(typed,"Segoe UI",54,700,0,45,43,cyan,1)>-1,"edit the vector headline");
        doc.addText("STUDIO","Segoe UI",19,600,0,48,113,rose,1);
        outlined(stage,31,35,259,107,violet);
        node(stage,31,35,gold);
        node(stage,290,142,gold);
    } else if (id==21) {
        int rgba[112*64*4];
        makeEmbedded(rgba);
        ensure(doc.addEmbeddedImage(112,64,rgba,30+36*t,31,134+102*t,76+37*t)>-1,
            "place a procedural bitmap inside the vector document");
        outlined(stage,29+36*t,30,136+102*t,78+37*t,gold);
        stage.addCircle(267,126,17,rose,0.67);
    } else if (id==22 || id==23) {
        paletteScene(doc,stage,t,id);
    } else if (id==24) {
        [30.0,112.0,175.0] @=> float from[];
        [51.0,65.0,87.0] @=> float widths[];
        [cyan,rose,gold] @=> int shades[];
        for (0=>int i;i<3;i++) doc.addRect(from[i],25+45*i,widths[i],26,shades[i],0.88);
        ensure(doc.alignNodes([0,1,2],0,2,0),"align the right edges");
        float bounds[4];
        for (0=>int i;i<3;i++) {
            ensure(doc.getNodeBounds([i],bounds),"read each aligned position");
            ensure(doc.translateShape(i,(from[i]-bounds[0])*(1-t),0),"show the path to the common right edge");
        }
        stage.addLine(262,12,262,166,2,cyan,0.6);
    } else if (id==25) {
        doc.addCircle(105,90,54,cyan,0.75);
        doc.addPath("M 160 41 C 265 16 302 143 185 142 L 154 94 Z",rose,0.75);
        stroke(doc,1,gold,3);
        outlined(stage,20,23,279,134,gold);
    } else if (id==29) {
        for (0=>int i;i<Math.floor(23*t)+1;i++) {
            24+12*i=>float x;
            89+52*Math.cos(0.52*i)=>float y;
            doc.addCircle(x,y,7+3*Math.sin(i),i%2 ? cyan : rose,0.86);
            if (i>0) doc.addLine(x-12,89+52*Math.cos(0.52*(i-1)),x,y,1,violet,0.5);
        }
    }
}

fun void writeText(string filename,string content) {
    FileIO file;
    ensure(file.open(filename,FileIO.WRITE),"create a generated vector curve");
    file <= content;
    file.close();
}

ensure(me.args()==2,"supply the family number and output file prefix");
Std.atoi(me.arg(0))=>int id;
me.arg(1)=>string prefix;
if (id==17) writeText(prefix+"progress.curve","0 0 linear\n2.5 1 linear\n");
if (id==26 || id==27) writeText(prefix+"position.curve","0 0 linear\n1.25 248 linear\n2.5 18 linear\n");
VideoWriter writer;
ensure(writer.open(prefix+"result.mkv",W,H,12),"open the vector process clip encoder");
int rgba[W*H*4];
for (0=>int i; i<30; i++) {
    i/29.0=>float t;
    VectorImage stage,doc;
    drawGrid(stage);
    ensure(doc.create(W,H),"create editable content");
    if (id<=16) shapes(doc,stage,t,id);
    else if (id<=19 || id==26 || id==27) motion(doc,stage,t,id,prefix);
    else artwork(doc,stage,t,id);
    RasterImage output;
    if (id==25) {
        12+(308*t)$int=>int width;
        7+(173*t)$int=>int height;
        int area[width*height*4];
        RasterImage scaled;
        ensure(doc.exportPixels(width,height,area) && scaled.importPixels(width,height,area) &&
               scaled.resize(W,H) && scaled.exportPixels(rgba),"increase the native render resolution");
        int background[W*H*4];
        ensure(stage.exportPixels(W,H,background) && output.importPixels(W,H,background) &&
               output.composite(0,0,W,H,rgba,1.0),"composite the resolution comparison");
    } else render(stage,doc,2.499*t,output);
    ensure(output.exportPixels(rgba) && writer.appendFrame(rgba),"append the evolving vector frame");
}
ensure(writer.finish(),"finish the vector process animation");
<<< "production canvas",W,H,"frames",30 >>>;
