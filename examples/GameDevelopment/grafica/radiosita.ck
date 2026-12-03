// Propaga energia diffusa tra tre superfici con fattori di forma prefissati. A ogni iterazione trasferisci solo l'energia ricevuta al passo precedente.

@import "../supporto/Tela.ck";
Tela tela;
tela.apri(64,48);
[1.0,0.0,0.0] @=> float uscente[];
[1.0,0.0,0.0] @=> float totale[];
[0.0,0.40,0.20, 0.30,0.0,0.30, 0.20,0.35,0.0] @=> float forma[];
[0.75,0.6,0.3] @=> float albedo[];
for (0 => int giro; giro<5; giro++) {
    float ricevuta[3];
    for (0 => int i; i<3; i++)
        for (0 => int j; j<3; j++) uscente[j]*forma[3*j+i]*albedo[i] +=> ricevuta[i];
    for (0 => int i; i<3; i++) {
        ricevuta[i] => uscente[i];
        ricevuta[i] +=> totale[i];
    }
}
for (0 => int i; i<3; i++) tela.rett(2+21*i,10,19,28,totale[i]*@(0.9,0.75,0.5));
<<< "energia delle superfici",totale[0],totale[1],totale[2] >>>;
tela.mostra(me);
