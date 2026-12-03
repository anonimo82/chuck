// Stima la trasmittanza dalla distanza con una funzione esponenziale. Miscela il colore dell'oggetto con quello della nebbia.

@import "../supporto/Tela.ck";
Tela tela;
tela.apri(64,48);
for (0 => int i; i<8; i++) {
    Math.exp(-0.12*(i+1)) => float t;
    tela.rett(8*i,0,8,48,t*@(0.2,0.45,0.2)+(1-t)*@(0.75,0.8,0.87));
}
tela.mostra(me);
