// Integra una pallina su una griglia. Inverti il moto al contatto con parete, mattone o racchetta. Le cifre impostano la posizione della racchetta.

int muro[7];
1 => muro[1] => muro[3] => muro[6];
"1111111111111111111111111" => string mosse;
if (me.args()) me.arg(0) => mosse;
3 => int x;
1 => int y;
1 => int dx => int dy;
3 => int rimasti;
for (0 => int i; i < mosse.length() && rimasti; i++) {
    if (x+dx < 0 || x+dx >= muro.size()) -dx => dx;
    dx +=> x;
    if (y+dy == 4 && muro[x]) {
        0 => muro[x];
        rimasti--;
        -1 => dy;
    }
    if (y+dy > 4) -1 => dy;
    dy +=> y;
    if (y == 0) {
        if (Math.fabs(x-(mosse.charAt(i)-48)) > 1) {
            <<< "palla persa",rimasti >>>;
            break;
        }
        1 => dy;
    }
    <<< "palla e mattoni",x,y,rimasti >>>;
}
