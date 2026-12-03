// Scroll at a constant speed. Jump with j before each obstacle. End the run if the character is too low when crossing it.

"..j......j.." => string mosse;
if (me.args()) me.arg(0) => mosse;
0.0 => float y;
0.0 => float vy;
for (0 => int i; i < mosse.length(); i++) {
    if (mosse.charAt(i)==106 && y==0) 2 => vy;
    0.55 -=> vy;
    Math.max(0,y+vy) => y;
    if (y==0) 0 => vy;
    <<< "distance and height",i+1,y >>>;
    if ((i==3 || i==9) && y<1.0) {
        <<< "obstacle hit" >>>;
        break;
    }
}
