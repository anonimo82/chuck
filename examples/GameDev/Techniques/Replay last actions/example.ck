// Record inputs in a ring buffer. Save the state before the oldest input so playback can reconstruct the last actions.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
[3,5,-2,7,-4,8,-3] @=> int input[];
int actions[4];
int before[4];
0 => int x;
for (0 => int i; i<input.size(); i++) {
    x => before[i%4];
    input[i] => actions[i%4];
    input[i] +=> x;
}
input.size()%4 => int start;
before[start] => int replica;
for (0 => int i; i<4; i++) {
    actions[(start+i)%4] +=> replica;
    canvas.fillCircle(8+replica,6+10*i,3,@(0.4,0.85,1));
}
<<< "original and replayed state",x,replica >>>;
canvas.present(me);
