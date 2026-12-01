@import "./MediaMusicalTime.ck";

public class MediaTimeAnchor {
    float coordinate;
    int musical;

    fun int set(float value, int useTicks) {
        if((useTicks!=0 && useTicks!=1) || !(value>=0 && value<=268435455)) return 0;
        value=>coordinate;
        useTicks=>musical;
        return 1;
    }

    fun float secondsAt(MediaMusicalTime map) {
        if(!musical) return coordinate;
        if(map==null) return -1.0;
        return map.secondsAt(coordinate);
    }

    fun float tickAt(MediaMusicalTime map) {
        if(map==null) return -1.0;
        if(musical) return coordinate;
        return map.tickAtSeconds(coordinate);
    }
}
