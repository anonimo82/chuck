// Avanza in una strada a due corsie. Gli avversari tengono chiuso il cancello. d avanza, w e s scelgono la corsia, j attacca.

"ddjwswjd" => string mosse;
if (me.args()) me.arg(0) => mosse;
[3,3] @=> int nemici[];
[1,1] @=> int vita[];
0 => int x;
0 => int corsia;
for (0 => int i; i < mosse.length(); i++) {
    mosse.charAt(i) => int tasto;
    if (tasto == 119) 1 => corsia;
    if (tasto == 115) 0 => corsia;
    if (tasto == 106 && nemici[corsia]-x <= 1 && vita[corsia]) vita[corsia]--;
    if (tasto == 100 && (x < 2 || vita[0]+vita[1] == 0)) x++;
    <<< "x, corsia, nemici",x,corsia,vita[0]+vita[1] >>>;
}
