// Cross the platform's upper edge only while falling. Interpolate X at the instant of contact so the character cannot tunnel through the platform.

4.5 => float piediPrima;
1.5 => float piediDopo;
3.0 => float cima;
(cima - piediPrima)/(piediDopo - piediPrima) => float t;
1.0 + t*(4.0-1.0) => float x;
<<< "landing", piediPrima >= cima && piediDopo <= cima && x >= 2 && x < 5, "x", x >>>;
