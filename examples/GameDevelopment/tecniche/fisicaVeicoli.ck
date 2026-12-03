// Integrate acceleration and drag at a fixed step. Choose traction, lift, buoyancy, and drag coefficients for each medium.

["land","air","surface","underwater"] @=> string mezzi[];
[4.0,5.0,2.4,1.8] @=> float spinta[];
[1.2,0.3,0.8,1.5] @=> float attrito[];
[0.0,12.0,10.5,9.5] @=> float sostegno[];
for (0 => int i; i < mezzi.size(); i++) {
    0.0 => float vx;
    0.0 => float vy;
    for (0 => int frame; frame < 10; frame++) {
        (spinta[i]-attrito[i]*vx)*0.1 +=> vx;
        if (i != 0) (sostegno[i]-9.8-attrito[i]*vy)*0.1 +=> vy;
    }
    <<< mezzi[i],vx,vy >>>;
}
