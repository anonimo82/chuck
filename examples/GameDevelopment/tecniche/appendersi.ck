// Aggancia le mani quando attraversano il bordo in discesa e c'è spazio per il personaggio. Sospendi la gravità fino alla decisione di salire o mollare.

2.0 => float bordo;
2.3 => float maniPrima;
1.8 => float maniDopo;
maniPrima >= bordo && maniDopo <= bordo => int appeso;
if (appeso) {
    bordo - 0.8 => float piedi;
    <<< "appeso",piedi >>>;
    <<< "salita",bordo >>>;
}
