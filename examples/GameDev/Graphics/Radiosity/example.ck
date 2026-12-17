// Transfer diffuse energy between three surfaces using fixed form factors. Each iteration transfers only the energy received in the preceding step.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
[1.0,0.0,0.0] @=> float outgoing[];
[1.0,0.0,0.0] @=> float total[];
[0.0,0.40,0.20, 0.30,0.0,0.30, 0.20,0.35,0.0] @=> float formFactors[];
[0.75,0.6,0.3] @=> float albedo[];
for (0 => int lap; lap<5; lap++) {
    float received[3];
    for (0 => int i; i<3; i++)
        for (0 => int j; j<3; j++) outgoing[j]*formFactors[3*j+i]*albedo[i] +=> received[i];
    for (0 => int i; i<3; i++) {
        received[i] => outgoing[i];
        received[i] +=> total[i];
    }
}
for (0 => int i; i<3; i++) canvas.fillRect(2+21*i,10,19,28,total[i]*@(0.9,0.75,0.5));
<<< "surface energy",total[0],total[1],total[2] >>>;
canvas.present(me);
