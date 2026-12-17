// Cross the platform's upper edge only while falling. Interpolate X at the instant of contact so the character cannot tunnel through the platform.

4.5 => float feetBefore;
1.5 => float feetAfter;
3.0 => float top;
(top - feetBefore)/(feetAfter - feetBefore) => float t;
1.0 + t*(4.0-1.0) => float x;
<<< "landing", feetBefore >= top && feetAfter <= top && x >= 2 && x < 5, "x", x >>>;
