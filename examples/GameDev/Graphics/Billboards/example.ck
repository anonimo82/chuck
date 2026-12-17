// Build the four corners of the quad from the camera's right and up vectors. Project the vertices in the same coordinate system.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
pi/6 => float angolo;
@(Math.cos(angolo),0,-Math.sin(angolo)) => vec3 destra;
@(0,1,0) => vec3 su;
@(Math.sin(angolo),0,Math.cos(angolo)) => vec3 avanti;
[9.0,15.0,20.0] @=> float distanze[];
[-5.0,0.0,9.0] @=> float corsie[];
[-1,1,1,-1] @=> int latiX[];
[1,1,-1,-1] @=> int latiY[];
for (0 => int i; i<distanze.size(); i++) {
    distanze[i]*avanti+corsie[i]*destra => vec3 centro;
    int x[4];
    int y[4];
    for (0 => int k; k<4; k++) {
        centro+1.6*latiX[k]*destra+1.6*latiY[k]*su => vec3 angoloMondo;
        angoloMondo.dot(avanti) => float z;
        (32+38*angoloMondo.dot(destra)/z)$int => x[k];
        (24-38*angoloMondo.dot(su)/z)$int => y[k];
    }
    tela.rett(x[0],y[0],x[1]-x[0]+1,y[3]-y[0]+1,@(0.24,0.64,0.45));
    tela.linea(x[0],y[0],x[2],y[2],@(0.72,0.95,0.4));
}
tela.mostra(me);
