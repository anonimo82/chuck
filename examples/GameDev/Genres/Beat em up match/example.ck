// Resolve both actions simultaneously. A block absorbs a strike, a grab defeats a block, and a strike interrupts a grab. Pass :cgpc to try a different sequence.

fun int damage(int attack, int defense) {
    if (attack == 99 && defense != 103) return 3;
    if (attack == 112 && defense == 103) return 4;
    return 0;
}
"cgpcgc" => string moves;
if (me.args()) me.arg(0) => moves;
"pcgcpp" => string rival;
12 => int a;
12 => int b;
for (0 => int i; i < moves.length() && a > 0 && b > 0; i++) {
    moves.charAt(i) => int x;
    rival.charAt(i%rival.length()) => int y;
    damage(y,x) -=> a;
    damage(x,y) -=> b;
    <<< "round and health",i+1,Math.max(0,a) $ int,Math.max(0,b) $ int >>>;
}
<<< "health difference",a-b >>>;
