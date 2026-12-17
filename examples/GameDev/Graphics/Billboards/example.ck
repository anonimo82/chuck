// Build the four corners of the quad from the camera's right and up vectors. Project the vertices in the same coordinate system.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
pi/6 => float angle;
@(Math.cos(angle),0,-Math.sin(angle)) => vec3 right;
@(0,1,0) => vec3 up;
@(Math.sin(angle),0,Math.cos(angle)) => vec3 forward;
[9.0,15.0,20.0] @=> float distances[];
[-5.0,0.0,9.0] @=> float lanes[];
[-1,1,1,-1] @=> int edgeXs[];
[1,1,-1,-1] @=> int edgeYs[];
for (0 => int i; i<distances.size(); i++) {
    distances[i]*forward+lanes[i]*right => vec3 center;
    int x[4];
    int y[4];
    for (0 => int k; k<4; k++) {
        center+1.6*edgeXs[k]*right+1.6*edgeYs[k]*up => vec3 worldAngle;
        worldAngle.dot(forward) => float z;
        (32+38*worldAngle.dot(right)/z)$int => x[k];
        (24-38*worldAngle.dot(up)/z)$int => y[k];
    }
    canvas.fillRect(x[0],y[0],x[1]-x[0]+1,y[3]-y[0]+1,@(0.24,0.64,0.45));
    canvas.drawLine(x[0],y[0],x[2],y[2],@(0.72,0.95,0.4));
}
canvas.present(me);
