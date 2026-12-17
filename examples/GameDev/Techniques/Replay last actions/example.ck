// Record inputs in a ring buffer. Save the state before the oldest input so playback can reconstruct the last actions.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
[3,5,-2,7,-4,8,-3] @=> int input[];
int azioni[4];
int prima[4];
0 => int x;
for (0 => int i; i<input.size(); i++) {
    x => prima[i%4];
    input[i] => azioni[i%4];
    input[i] +=> x;
}
input.size()%4 => int inizio;
prima[inizio] => int replica;
for (0 => int i; i<4; i++) {
    azioni[(inizio+i)%4] +=> replica;
    tela.disco(8+replica,6+10*i,3,@(0.4,0.85,1));
}
<<< "original and replayed state",x,replica >>>;
tela.mostra(me);
