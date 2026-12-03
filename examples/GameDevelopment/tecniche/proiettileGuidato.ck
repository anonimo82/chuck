// Ricalcola l'angolo del bersaglio a ogni aggiornamento. Limita la rotazione per mantenere una traiettoria curva.

0.0 => float x;
0.0 => float y;
0.0 => float angolo;
for (0 => int i; i < 8; i++) {
    Math.atan2(4-y, 5-x)-angolo => float delta;
    Math.atan2(Math.sin(delta),Math.cos(delta)) => delta;
    Math.max(-0.2,Math.min(0.2,delta)) +=> angolo;
    Math.cos(angolo)*0.5 +=> x;
    Math.sin(angolo)*0.5 +=> y;
    <<< x,y >>>;
}
