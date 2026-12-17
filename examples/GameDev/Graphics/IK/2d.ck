// Use the law of cosines to bend a two-link chain toward the target. Clamp the distance to the chain's reach.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
12.0 => float a;
10.0 => float b;
36.0 => float tx;
21.0 => float ty;
tx-18 => float dx;
ty-28 => float dy;
Math.max(Math.fabs(a-b),Math.min(a+b,Math.sqrt(dx*dx+dy*dy))) => float d;
Math.acos((d*d-a*a-b*b)/(2*a*b)) => float elbow;
Math.atan2(dy,dx)-Math.atan2(b*Math.sin(elbow),a+b*Math.cos(elbow)) => float shoulder;
18+a*Math.cos(shoulder) => float x;
28+a*Math.sin(shoulder) => float y;
canvas.drawLine(18,28,x$int,y$int,@(0.5,0.8,1));
canvas.drawLine(x$int,y$int,(x+b*Math.cos(shoulder+elbow))$int,(y+b*Math.sin(shoulder+elbow))$int,@(0.5,0.8,1));
canvas.fillCircle(tx$int,ty$int,2,@(1,0.5,0.4));
canvas.present(me);
