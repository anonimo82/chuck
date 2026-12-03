// Resolve both actions simultaneously. A block absorbs a strike, a grab defeats a block, and a strike interrupts a grab. Pass :cgpc to try a different sequence.

fun int danno(int attacco, int difesa) {
    if (attacco == 99 && difesa != 103) return 3;
    if (attacco == 112 && difesa == 103) return 4;
    return 0;
}
"cgpcgc" => string mosse;
if (me.args()) me.arg(0) => mosse;
"pcgcpp" => string rivale;
12 => int a;
12 => int b;
for (0 => int i; i < mosse.length() && a > 0 && b > 0; i++) {
    mosse.charAt(i) => int x;
    rivale.charAt(i%rivale.length()) => int y;
    danno(y,x) -=> a;
    danno(x,y) -=> b;
    <<< "round and health",i+1,Math.max(0,a) $ int,Math.max(0,b) $ int >>>;
}
<<< "health difference",a-b >>>;
