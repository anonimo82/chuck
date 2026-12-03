// Assign a shape and hitbox at spawn time. Switching weapons affects only future projectiles.

["sphere", "wave", "arrow"] @=> string forme[];
[0.2,0.8,0.1] @=> float raggi[];
[0,2,1] @=> int tiri[];
for (0 => int i; i < tiri.size(); i++) {
    tiri[i] => int arma;
    <<< "projectile", i, forme[arma], "radius", raggi[arma] >>>;
}
