// RGB buffer and primitives for the graphics tutorials. Channel values range from zero to one.

public class PixelCanvas {
    int w;
    int h;
    vec3 pixel[0];

    fun void apri(int larghezza, int altezza) {
        larghezza => w;
        altezza => h;
        pixel.size(w*h);
    }

    fun void metti(int x, int y, vec3 colore) {
        if (x >= 0 && x < w && y >= 0 && y < h) colore => pixel[y*w+x];
    }

    fun vec3 leggi(int x, int y) {
        if (x >= 0 && x < w && y >= 0 && y < h) return pixel[y*w+x];
        return @(0,0,0);
    }

    fun void rett(int x, int y, int dx, int dy, vec3 colore) {
        for (0 => int j; j < dy; j++)
            for (0 => int i; i < dx; i++) metti(x+i,y+j,colore);
    }

    fun void disco(int x, int y, int r, vec3 colore) {
        for (-r => int j; j <= r; j++)
            for (-r => int i; i <= r; i++)
                if (i*i+j*j <= r*r) metti(x+i,y+j,colore);
    }

    fun void linea(int x, int y, int a, int b, vec3 colore) {
        Math.max(Math.fabs(a-x),Math.fabs(b-y)) $ int => int passi;
        if (!passi) {
            metti(x,y,colore);
            return;
        }
        for (0 => int i; i <= passi; i++)
            metti(Math.round(x+(a-x)*i/(passi$float)) $ int,
                  Math.round(y+(b-y)*i/(passi$float)) $ int,colore);
    }

    fun int byte(float valore) {
        return Math.round(255*Math.max(0,Math.min(1,valore))) $ int;
    }

    fun void mostra(Shred chiamante) {
        0 => int checksum;
        for (0 => int i; i < pixel.size(); i++)
            (checksum*31+byte(pixel[i].x)+3*byte(pixel[i].y)+7*byte(pixel[i].z)) % 1000003 => checksum;
        <<< "RGB image", w, h, "checksum", checksum >>>;
        if (!chiamante.args()) return;
        FileIO file;
        if (!file.open(chiamante.arg(0),FileIO.WRITE)) {
            <<< "Could not write the PPM file" >>>;
            return;
        }
        file <= "P3\n" <= w <= " " <= h <= "\n255\n";
        for (0 => int y; y < h; y++) {
            for (0 => int x; x < w; x++) {
                leggi(x,y) => vec3 c;
                file <= byte(c.x) <= " " <= byte(c.y) <= " " <= byte(c.z) <= " ";
            }
            file <= "\n";
        }
        file.close();
    }
}
