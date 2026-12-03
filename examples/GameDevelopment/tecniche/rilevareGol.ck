// Calcola dove il segmento della palla attraversa il piano del bersaglio. Un gol attraversa il piano della porta, una schiacciata attraversa quello orizzontale del canestro dall'alto.

// Le coordinate u e v sono misurate sul piano del bersaglio.
fun vec2 incrocio(float t, vec2 prima, vec2 dopo) {
    return prima + t*(dopo-prima);
}

8.5 => float primaX;
11.0 => float dopoX;
10.0 => float porta;
if (primaX < porta && dopoX >= porta) {
    (porta-primaX)/(dopoX-primaX) => float t;
    incrocio(t,@(1.0,1.3),@(2.0,1.8)) => vec2 punto;
    <<< "gol", punto.x > 0 && punto.x < 3 && punto.y > 0 && punto.y < 2, punto >>>;
}

3.4 => float primaY;
2.8 => float dopoY;
3.05 => float ferro;
if (primaY > ferro && dopoY <= ferro) {
    (ferro-primaY)/(dopoY-primaY) => float t;
    incrocio(t,@(0.1,0.12),@(0.05,0.04)) => vec2 punto;
    // Richiedi anche lo stato di schiacciata per distinguerla da un tiro.
    1 => int schiacciataInCorso;
    <<< "schiacciata", schiacciataInCorso && punto.x*punto.x+punto.y*punto.y < 0.22*0.22 >>>;
}
