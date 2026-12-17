// Subdivide space into child nodes and visit those that intersect the query. This example subdivides once. In a full tree, repeat the operation within dense children.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
[5,12,41,38,28,58,50] @=> int xx[];
[8,29,25,11,38,42,30] @=> int yy[];
[9,11,23,3,7,30,9] @=> int zz[];
int quadrant[7];
int octant[7];
for (0 => int i; i<xx.size(); i++) {
    (xx[i]>=32)+2*(yy[i]>=24) => quadrant[i];
    quadrant[i]+4*(zz[i]>=16) => octant[i];
}
canvas.drawLine(32,0,32,47,@(0.3,0.3,0.4));
canvas.drawLine(0,24,63,24,@(0.3,0.3,0.4));
// The query lies entirely in quadrant 3 and octant 7.
for (0 => int i; i<xx.size(); i++) {
    if (quadrant[i] != 3 || xx[i]>=55 || yy[i]>=38) {
        canvas.fillCircle(xx[i],yy[i],2,@(0.4,0.45,0.7));
        continue;
    }
    <<< "query quadtree",i >>>;
    if (octant[i]==7 && zz[i]<28) {
        <<< "query octree",i >>>;
        canvas.fillCircle(xx[i],yy[i],3,@(0.8,1,0.3));
    } else canvas.fillCircle(xx[i],yy[i],2,@(0.45,0.7,1));
}
canvas.present(me);
