// Grab the ledge when the hands cross it while falling and the character has room. Suspend gravity until the player climbs up or lets go.

2.0 => float bordo;
2.3 => float maniPrima;
1.8 => float maniDopo;
maniPrima >= bordo && maniDopo <= bordo => int appeso;
if (appeso) {
    bordo - 0.8 => float piedi;
    <<< "hanging",piedi >>>;
    <<< "climbed",bordo >>>;
}
