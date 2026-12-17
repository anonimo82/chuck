// RGB buffer and primitives for the graphics tutorials. Channel values range from zero to one.

public class PixelCanvas {
    int w;
    int h;
    vec3 pixel[0];

    fun void resize(int width, int height) {
        width => w;
        height => h;
        pixel.size(w*h);
    }

    fun void setPixel(int x, int y, vec3 color) {
        if (x >= 0 && x < w && y >= 0 && y < h) color => pixel[y*w+x];
    }

    fun vec3 getPixel(int x, int y) {
        if (x >= 0 && x < w && y >= 0 && y < h) return pixel[y*w+x];
        return @(0,0,0);
    }

    fun void fillRect(int x, int y, int dx, int dy, vec3 color) {
        for (0 => int j; j < dy; j++)
            for (0 => int i; i < dx; i++) setPixel(x+i,y+j,color);
    }

    fun void fillCircle(int x, int y, int r, vec3 color) {
        for (-r => int j; j <= r; j++)
            for (-r => int i; i <= r; i++)
                if (i*i+j*j <= r*r) setPixel(x+i,y+j,color);
    }

    fun void drawLine(int x, int y, int a, int b, vec3 color) {
        Math.max(Math.fabs(a-x),Math.fabs(b-y)) $ int => int steps;
        if (!steps) {
            setPixel(x,y,color);
            return;
        }
        for (0 => int i; i <= steps; i++)
            setPixel(Math.round(x+(a-x)*i/(steps$float)) $ int,
                  Math.round(y+(b-y)*i/(steps$float)) $ int,color);
    }

    fun int byte(float value) {
        return Math.round(255*Math.max(0,Math.min(1,value))) $ int;
    }

    fun void present(Shred caller) {
        0 => int checksum;
        for (0 => int i; i < pixel.size(); i++)
            (checksum*31+byte(pixel[i].x)+3*byte(pixel[i].y)+7*byte(pixel[i].z)) % 1000003 => checksum;
        <<< "RGB image", w, h, "checksum", checksum >>>;
        if (!caller.args()) return;
        FileIO file;
        if (!file.open(caller.arg(0),FileIO.WRITE)) {
            <<< "Could not write the PPM file" >>>;
            return;
        }
        file <= "P3\n" <= w <= " " <= h <= "\n255\n";
        for (0 => int y; y < h; y++) {
            for (0 => int x; x < w; x++) {
                getPixel(x,y) => vec3 c;
                file <= byte(c.x) <= " " <= byte(c.y) <= " " <= byte(c.z) <= " ";
            }
            file <= "\n";
        }
        file.close();
    }

    // Keep the method names used by the original GameDevelopment examples.
    fun void apri(int width, int height) { resize(width, height); }
    fun void metti(int x, int y, vec3 color) { setPixel(x, y, color); }
    fun vec3 leggi(int x, int y) { return getPixel(x, y); }
    fun void rett(int x, int y, int dx, int dy, vec3 color) { fillRect(x, y, dx, dy, color); }
    fun void disco(int x, int y, int radius, vec3 color) { fillCircle(x, y, radius, color); }
    fun void linea(int x, int y, int endX, int endY, vec3 color) { drawLine(x, y, endX, endY, color); }
    fun void mostra(Shred caller) { present(caller); }
}
