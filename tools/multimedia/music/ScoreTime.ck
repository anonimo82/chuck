public class ScoreTime {
    // Reduced quarter-note fractions. A negative numerator indicates failure.
    fun static vec2 fraction(int numerator, int denominator) {
        if(numerator<0 || numerator>1000000000 || denominator<1 || denominator>1000000000)
            return @(-1,1);
        numerator=>int a;
        denominator=>int b;
        while(b>0) { a%b=>int next; b=>a; next=>b; }
        return @(numerator/a,denominator/a);
    }

    fun static int valid(vec2 value) {
        return value.x>=0 && value.x<=1000000000 && value.x==Math.floor(value.x) &&
               value.y>=1 && value.y<=1000000000 && value.y==Math.floor(value.y);
    }

    fun static int compare(vec2 a, vec2 b) {
        (a.x $ int)*(b.y $ int)-(b.x $ int)*(a.y $ int)=>int delta;
        return (delta>0)-(delta<0);
    }

    fun static vec2 subtract(vec2 a, vec2 b) {
        if(!valid(a) || !valid(b) || compare(a,b)<0) return @(-1,1);
        return reduce((a.x $ int)*(b.y $ int)-(b.x $ int)*(a.y $ int),
                      (a.y $ int)*(b.y $ int));
    }

    fun static vec2 add(vec2 a, vec2 b) {
        if(!valid(a) || !valid(b)) return @(-1,1);
        (a.x $ int)*(b.y $ int)+(b.x $ int)*(a.y $ int)=>int top;
        (a.y $ int)*(b.y $ int)=>int bottom;
        return reduce(top,bottom);
    }

    fun static vec2 reduce(int top, int bottom) {
        if(top<0 || bottom<1) return @(-1,1);
        top=>int x;
        bottom=>int y;
        while(y>0) { x%y=>int next; y=>x; next=>y; }
        return fraction(top/x,bottom/x);
    }
}
