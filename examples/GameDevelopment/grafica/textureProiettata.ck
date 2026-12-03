// Trasforma il punto del piano nello spazio del proiettore. Dividi per la profondità e campiona soltanto entro il rettangolo proiettato.

@import "../supporto/Tela.ck";
Tela tela;
tela.apri(64,48);
for (0 => int y; y<48; y++) for (0 => int x; x<64; x++) {
    0.8+0.03*y => float z;
    (x-32-0.18*y)/(22*z)+0.5 => float u;
    (y-24)/(25*z)+0.5 => float v;
    tela.metti(x,y,@(0.12,0.12,0.17));
    if (u>=0 && u<1 && v>=0 && v<1 && ((u*10)$int+(v*10)$int)%2)
        tela.metti(x,y,@(0.7,0.75,0.36));
}
tela.mostra(me);
