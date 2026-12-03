// Disegna prima su un buffer fuori schermo. Campionalo poi in una seconda passata per raddoppiare e colorare l'immagine.

@import "../supporto/Tela.ck";
Tela tela;
tela.apri(64,48);
Tela fuori;
fuori.apri(16,16);
fuori.disco(8,8,6,@(0.4,0.9,1));
fuori.linea(3,3,13,13,@(1,0.4,0.4));
for (0 => int y; y<32; y++) for (0 => int x; x<32; x++)
    tela.metti(x+4,y+8,fuori.leggi(x/2,y/2));
for (0 => int y; y<16; y++) for (0 => int x; x<16; x++)
    tela.metti(x+43,y+16,0.55*fuori.leggi(15-x,y));
tela.mostra(me);
