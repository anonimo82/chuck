// Trasforma la posizione mondo rispetto al giocatore in coordinate radar. Scarta i contatti fuori raggio e proietta quelli visibili nella griglia.

[10,12,16,1] @=> int x[];
[10,13,9,10] @=> int y[];
for (0 => int i; i < x.size(); i++) {
    x[i]-10 => int dx;
    y[i]-10 => int dy;
    if (dx*dx+dy*dy <= 25) <<< "pixel radar",5+dx,5-dy >>>;
}
