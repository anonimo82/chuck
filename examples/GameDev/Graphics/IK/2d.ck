// Use the law of cosines to bend a two-link chain toward the target. Clamp the distance to the chain's reach.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
12.0 => float a;
10.0 => float b;
36.0 => float tx;
21.0 => float ty;
tx-18 => float dx;
ty-28 => float dy;
Math.max(Math.fabs(a-b),Math.min(a+b,Math.sqrt(dx*dx+dy*dy))) => float d;
Math.acos((d*d-a*a-b*b)/(2*a*b)) => float gomito;
Math.atan2(dy,dx)-Math.atan2(b*Math.sin(gomito),a+b*Math.cos(gomito)) => float spalla;
18+a*Math.cos(spalla) => float x;
28+a*Math.sin(spalla) => float y;
tela.linea(18,28,x$int,y$int,@(0.5,0.8,1));
tela.linea(x$int,y$int,(x+b*Math.cos(spalla+gomito))$int,(y+b*Math.sin(spalla+gomito))$int,@(0.5,0.8,1));
tela.disco(tx$int,ty$int,2,@(1,0.5,0.4));
tela.mostra(me);
