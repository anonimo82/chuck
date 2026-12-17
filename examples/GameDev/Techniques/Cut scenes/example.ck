// Put the shots on a timeline. Advance the camera and fade according to the scene time.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
[10,30,51] @=> int centers[];
for (0 => int frame; frame<12; frame++) {
    frame/4 => int scene;
    (1+frame%4)/4.0 => float light;
    canvas.fillRect(0,0,canvas.w,canvas.h,@(0.08,0.14,0.25));
    canvas.fillCircle(centers[scene],24,8,@(light,light*0.7,0.3));
    <<< "shot",scene,"light",light >>>;
    40::ms => now;
}
canvas.present(me);
