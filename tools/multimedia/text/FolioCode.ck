@import "VectorIO";

public class FolioCode {
    fun static VectorImage barcode(string payload) {
        "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ-. $/+%"=>string alphabet;
        [0x034,0x121,0x061,0x160,0x031,0x130,0x070,0x025,0x124,0x064,
         0x109,0x049,0x148,0x019,0x118,0x058,0x00d,0x10c,0x04c,0x01c,
         0x103,0x043,0x142,0x013,0x112,0x052,0x007,0x106,0x046,0x016,
         0x181,0x0c1,0x1c0,0x091,0x190,0x0d0,0x085,0x184,0x0c4,
         0x0a8,0x0a2,0x08a,0x02a] @=> int encodings[];
        if(payload.length()<1 || payload.length()>80) return null;
        int bars[0];
        bars << 0x094;
        for(0=>int i;i<payload.length();i++) {
            alphabet.find(payload.charAt(i))=>int index;
            if(index<0) return null;
            bars << encodings[index];
        }
        bars << 0x094;
        bars.size()*13+19=>int width;
        new VectorImage @=> VectorImage output;
        if(!output.create(width,44) || output.addRect(0,0,width,44,0xffffff,1)<0) return null;
        10=>int x;
        for(0=>int i;i<bars.size();i++) {
            for(0=>int j;j<9;j++) {
                1+((bars[i]>>(8-j))&1)=>int thickness;
                if(j%2==0 && output.addRect(x,2,thickness,40,0,1)<0) return null;
                thickness+=>x;
            }
            x++;
        }
        return output;
    }

    fun static int product(int x, int y) {
        0=>int value;
        while(y) {
            if(y&1) value^x=>value;
            (x<<1)^((x&128)?0x11d:0)=>x;
            1>>=>y;
        }
        return value;
    }

    fun static void bits(int data[], int value, int width) {
        for(width-1=>int i;i>=0;i--) data << ((value>>i)&1);
    }

    // Version 1-L, byte mode, mask pattern 0.
    fun static VectorImage qr(string payload) {
        if(payload.length()<1 || payload.length()>17) return null;
        int data[0];
        bits(data,4,4);
        bits(data,payload.length(),8);
        for(0=>int i;i<payload.length();i++) {
            payload.charAt(i)=>int value;
            if(value<1 || value>127) return null;
            bits(data,value,8);
        }
        bits(data,0,4);
        for(0=>int pad;data.size()<152;pad++) bits(data,pad%2?0x11:0xec,8);
        [127,122,154,164,11,68,117] @=> int generator[];
        int remainder[7];
        for(0=>int i;i<152;i+8=>i) {
            0=>int word;
            for(0=>int j;j<8;j++) (word<<1)|data[i+j]=>word;
            word^remainder[0]=>int factor;
            for(0=>int j;j<6;j++) remainder[j+1]^product(generator[j],factor)=>remainder[j];
            product(generator[6],factor)=>remainder[6];
        }
        for(0=>int i;i<7;i++) bits(data,remainder[i],8);

        int matrix[21][21];
        for(0=>int y;y<21;y++) for(0=>int x;x<21;x++) -1=>matrix[y][x];
        for(8=>int i;i<=12;i++) {
            1-(i%2)=>matrix[6][i];
            1-(i%2)=>matrix[i][6];
        }
        for(0=>int corner;corner<3;corner++) {
            (corner==1?17:3)=>int cx;
            (corner==2?17:3)=>int cy;
            for(-4=>int dy;dy<=4;dy++) for(-4=>int dx;dx<=4;dx++) {
                cx+dx=>int x;
                cy+dy=>int y;
                if(x<0 || y<0 || x>=21 || y>=21) continue;
                Math.max(Math.abs(dx),Math.abs(dy))$int=>int radius;
                (radius!=2 && radius!=4)=>matrix[y][x];
            }
        }
        0x77c4=>int format;
        for(0=>int i;i<6;i++) (format>>i)&1=>matrix[i][8];
        (format>>6)&1=>matrix[7][8];
        (format>>7)&1=>matrix[8][8];
        (format>>8)&1=>matrix[8][7];
        for(9=>int i;i<15;i++) (format>>i)&1=>matrix[8][14-i];
        for(0=>int i;i<8;i++) (format>>i)&1=>matrix[8][20-i];
        for(8=>int i;i<15;i++) (format>>i)&1=>matrix[6+i][8];
        1=>matrix[13][8];

        0=>int cursor;
        1=>int upward;
        for(20=>int right;right>0;right-2=>right) {
            if(right==6) 5=>right;
            for(0=>int i;i<21;i++) for(0=>int j;j<2;j++) {
                right-j=>int x;
                (upward?20-i:i)=>int y;
                if(matrix[y][x]<0) data[cursor++]^((x+y)%2==0)=>matrix[y][x];
            }
            1-upward=>upward;
        }
        if(cursor!=data.size()) return null;

        new VectorImage @=> VectorImage output;
        if(!output.create(29,29) || output.addRect(0,0,29,29,0xffffff,1)<0) return null;
        for(0=>int y;y<21;y++) for(0=>int x;x<21;) {
            if(!matrix[y][x]) { x++; continue; }
            x=>int start;
            while(x<21 && matrix[y][x]) x++;
            if(output.addRect(start+4,y+4,x-start,1,0,1)<0) return null;
        }
        return output;
    }
}
