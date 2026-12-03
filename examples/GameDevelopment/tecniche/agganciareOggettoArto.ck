// Ruota l'offset locale con l'angolo del braccio. Somma il risultato alla posizione del polso in coordinate mondo.

@(2.0,3.0,0.0) => vec3 polso;
@(0.5,0.2,0.0) => vec3 offset;
for (0 => int i; i < 4; i++) {
    i*pi/6 => float a;
    <<< "oggetto", polso + @(offset.x*Math.cos(a)-offset.y*Math.sin(a), offset.x*Math.sin(a)+offset.y*Math.cos(a),0.0) >>>;
}
