@import "./VideoFrameEffects.ck";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

fun int color(RasterImage image, int x, int y) {
    int pixels[image.width()*image.height()*4];
    if(!image.exportPixels(pixels)) return -1;
    (y*image.width()+x)*4=>int i;
    return pixels[i]<<16 | pixels[i+1]<<8 | pixels[i+2];
}

RasterImage source, result;
source.create(7,7);
source.fill(128,64,32,255);
verify(VideoFrameColor.chroma(source,result,null,120,1,0) &&
       color(result,0,0)==0x208040 &&
       VideoFrameColor.chroma(source,result,null,0,0,0) && color(result,0,0)==0x808080 &&
       VideoFrameColor.chroma(source,result,null,0,1,0.5) && color(result,0,0)!=0x804020,
       "hue saturation vibrance and desaturation");
float table[256], channels[768];
verify(MediaCurve.buildLUT([0.0,1.0],[1.0,0.0],0,1,1,table) &&
       VideoFrameColor.curves(source,result,null,table) && color(result,0,0)==0x7fbfdf,
       "apply common RGB curve");
for(0=>int i;i<256;i++) {
    0.0=>channels[i]; table[255-i]=>channels[256+i]; table[255-i]=>channels[512+i];
}
verify(VideoFrameColor.curves(source,result,null,channels) && color(result,0,0)==0x004020 &&
       VideoFrameColor.toneRanges(source,result,null,0.5,0.2,0.1) &&
       color(result,0,0)>0x804020 &&
       VideoFrameColor.liftGammaGain(source,result,null,@(0,0,0),@(1,1,1),@(0.5,1,2)) &&
       color(result,0,0)==0x404040, "component curves tonal ranges and lift gamma gain");

RasterImage target;
target.create(2,1);
target.fill(255,0,0,200);
RasterLUT lut;
verify(lut.load("map.cube") && VideoFrameColor.lut(target,result,[1.0,0.0],lut) &&
       color(result,0,0)==0x00ff00 && color(result,1,0)==0xff0000,
       "cube 3D LUT with spatial coverage");
verify(lut.load("map.dat") && VideoFrameColor.lut(target,result,null,lut) &&
       color(result,0,0)==0x00ff00 && lut.load("map.3dl") &&
       VideoFrameColor.lut(target,result,null,lut) && color(result,0,0)==0x00ff00,
       "DAT and 3DL axis ordering");
verify(lut.load("map.m3d") && !lut.load("invalid.cube") &&
       VideoFrameColor.lut(target,result,null,lut) && color(result,0,0)==0x00ff00 &&
       lut.load("one.cube") && VideoFrameColor.lut(target,result,null,lut) &&
       color(result,0,0)==0x00ffff, "M3D channel labels and atomic LUT loading");
verify(lut.set(1,2,[1.0,1.0,1.0,0.0,0.0,0.0]) &&
       VideoFrameColor.lut(target,result,null,lut) && color(result,0,0)==0x00ffff &&
       lut.set(3,2,[0.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,
                    0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0]) &&
       !lut.set(3,2,[0.0]) &&
       VideoFrameColor.lut(target,result,null,lut) && color(result,0,0)==0x00ff00,
       "programmatic 1D and 3D tables preserve state on invalid input");
verify(VideoFrameColor.colorRange(target,result,[1.0,0.0],[1.0,0.0,0.0,0.0,0.0,1.0,0.05]) &&
       color(result,0,0)==255 && color(result,1,0)==0xff0000, "combined chromatic and spatial selection");

RasterImage levels;
levels.create(2,1);
levels.fill(16,16,16,255);
levels.fillRect(1,0,1,1,235,235,235,255);
float converted[3];
verify(VideoFrameColor.sdr(levels,result,2,1,1,0) &&
       color(result,0,0)==0 && color(result,1,0)==0xffffff &&
       VideoFrameColor.sdr(result,levels,1,0,2,1) &&
       color(levels,1,0)==0xebebeb && color(levels,0,0)==0x101010 &&
       MediaColor.convertColor(0,2,[1.0,0.0,0.0],converted),
       "SDR range transfer and component conversion");

RasterImage impulse;
impulse.create(7,7);
impulse.fill(32,32,32,255);
impulse.fillRect(3,3,1,1,200,200,200,255);
float none[0];
verify(VideoFrameEffects.blur(impulse,result,null,0,2,1,[1.0]) &&
       color(result,3,3)<0xc8c8c8 && VideoFrameEffects.blur(impulse,result,null,1,2,1,none) &&
       color(result,3,3)<0xc8c8c8 && VideoFrameEffects.blur(impulse,result,null,2,2,1,[0.0]) &&
       color(result,3,3)==0x202020, "gaussian box and median filters");
verify(VideoFrameEffects.blur(impulse,result,null,3,2,1,[0.0]) &&
       color(result,2,3)>0x202020 && color(result,3,2)==0x202020 &&
       VideoFrameEffects.blur(impulse,result,null,4,2,1,[1.0,0.1]) &&
       color(result,3,3)==0xc8c8c8, "directional and selective blur");
verify(VideoFrameEffects.detail(impulse,result,null,0,1,1,1) && color(result,3,3)>0xc8c8c8 &&
       VideoFrameEffects.detail(impulse,result,null,1,1,1,1) && color(result,3,3)>0xc8c8c8 &&
       VideoFrameEffects.detail(impulse,result,null,2,1,1,1) &&
       color(result,3,3)>0x808080, "sharpen unsharp and detail");
verify(VideoFrameEffects.noise(source,result,null,0,11,0.7) &&
       color(result,0,0)!=0x804020 && VideoFrameEffects.noise(source,result,null,1,21,0.7) &&
       color(result,0,0)!=0x804020 && VideoFrameEffects.noise(impulse,result,null,2,0,1),
       "seeded grain random noise and denoise");
[3.0,3.0,2.0,1.0,1.0,1.0,0.1] @=> float optics[];
verify(VideoFrameEffects.optics(impulse,result,null,0,2,1,optics) &&
       VideoFrameEffects.optics(impulse,result,null,1,2,1,optics) &&
       VideoFrameEffects.optics(impulse,result,null,2,2,1,optics) &&
       VideoFrameEffects.aberration(impulse,result,1) &&
       color(result,2,3)==0xc82020 && color(result,4,3)==0x2020c8 &&
       color(impulse,3,3)==0xc8c8c8, "optical effects and opposite red-blue displacement");
