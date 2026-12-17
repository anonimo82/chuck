// Estimate submersion, apply proportional buoyancy, and damp velocity. Allow an input-driven swimming stroke below the surface.

-0.8 => float y;
0.0 => float vy;
for (0 => int i; i < 12; i++) {
    Math.max(0,Math.min(1,-y)) => float submersion;
    if (i == 4 && submersion > 0) 1.0 +=> vy;
    (12*submersion-9.8)*0.1 +=> vy;
    vy*(1-0.2*submersion) => vy;
    0.1*vy +=> y;
    <<< "elevation and submersion",y,submersion >>>;
}
