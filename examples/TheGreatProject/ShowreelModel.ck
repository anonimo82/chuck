// Animated model studies rendered from actual ChucK meshes and poses.
@import "ModelIO";
@import "RasterIO";
@import "VectorIO";
@import "VideoIO";
@import "KeyframeIO";
@import "../../tools/multimedia/model/ModelShapeKeys.ck";
@import "./ShowreelCapture.ck";

320=>int W;
180=>int H;
0x67dcfb=>int blue;
0xfca6d4=>int pink;
0xffd48c=>int gold;

fun void ensure(int ok,string task) {
    if (!ok) {
        <<< "ERROR",task >>>;
        me.exit();
    }
}

fun int color(float v) { return Math.max(0,Math.min(255, v))$int; }

fun void studio(RasterImage image) {
    ensure(image.create(W,H) && image.fill(11,21,40,255),"create the 3D viewport");
    for (0=>int i;i<12;i++)
        image.line(160,105,-150+56*i,179,34,58,87,255);
    [110,117,127,141,158,179] @=> int rows[];
    for (0=>int i;i<rows.size();i++) image.line(0,rows[i],319,rows[i],34,58,87,255);
}

fun void shaded(RasterImage image,Model3D mesh,int rgb,float yaw,float pitch,float span) {
    int pixels[W*H*4];
    yaw=>mesh.rotationY;
    pitch=>mesh.rotationX;
    ensure(mesh.renderOrthographic(0,W,H,span,rgb,pixels) && image.composite(0,0,W,H,pixels,1.0),
        "draw the processed mesh");
}

fun vec3 project(vec3 p,float yaw,float pitch,int cx,int cy,float zoom) {
    p.x*Math.cos(yaw)+p.z*Math.sin(yaw)=>float x;
    -p.x*Math.sin(yaw)+p.z*Math.cos(yaw)=>float z;
    p.y*Math.cos(pitch)-z*Math.sin(pitch)=>float y;
    return @(cx+zoom*x,cy-zoom*y,z);
}

fun void outline(RasterImage image,Model3D mesh,float yaw,int offset,int tint,int withNormals) {
    mesh.meshVertices(0)=>int size;
    if (size<1 || size>12000) return;
    float xyz[size*3];
    ensure(mesh.exportVertices(0,xyz),"read the active mesh topology");
    vec3 screen[size];
    for (0=>int i;i<size;i++)
        project(@(xyz[3*i],xyz[3*i+1],xyz[3*i+2]),yaw,-0.43,160+offset,88,45)=>screen[i];
    for (0=>int i;i<Math.min(mesh.faces(0),4500);i++) {
        mesh.faceSize(0,i)=>int corners;
        for (0=>int j;j<corners;j++) {
            mesh.faceIndex(0,i,j)=>int a;
            mesh.faceIndex(0,i,(j+1)%corners)=>int b;
            if (a<0 || b<0 || a>=size || b>=size) continue;
            image.line(screen[a].x$int,screen[a].y$int,screen[b].x$int,screen[b].y$int,
                (tint>>16)&255,(tint>>8)&255,tint&255,255);
        }
    }
    if (withNormals) {
        float normals[size*3];
        if (!mesh.exportNormals(0,normals)) return;
        for (0=>int i;i<size;3 +=> i) {
            project(@(xyz[3*i]+0.25*normals[3*i],xyz[3*i+1]+0.25*normals[3*i+1],
                xyz[3*i+2]+0.25*normals[3*i+2]),yaw,-0.43,160+offset,88,45)=>vec3 tip;
            image.line(screen[i].x$int,screen[i].y$int,tip.x$int,tip.y$int,252,174,157,255);
        }
    }
}

fun void sheet(Model3D mesh,int density,float bend) {
    float points[0];
    int faces[0];
    for (0=>int y;y<=density;y++) for (0=>int x;x<=density;x++) {
        -1.35+2.7*x/(density$float)=>float u;
        -1.15+2.3*y/(density$float)=>float v;
        points << u << (bend*Math.cos(u*2.7)*Math.sin(v*2.1)) << v;
        if (x==density || y==density) continue;
        y*(density+1)+x=>int a;
        faces << a << (a+1) << (a+density+1) << (a+1) << (a+density+2) << (a+density+1);
    }
    ensure(mesh.createMesh(points,faces),"build a meshed sheet");
}

fun void basic(RasterImage image,int id,float t) {
    Model3D cube, sphere, child;
    ensure(cube.createBox(1.05+0.6*(id==4)*t,1.6-0.8*(id==4)*t,1.05+0.2*(id==4)*t) &&
        sphere.createIcosphere(0.69,2) && child.createBox(0.74,0.74,0.74),"construct the independent scene objects");
    (id==7 ? 0.0 : -0.95)+0.4*Math.sin(t*2*pi)=>cube.x;
    0.2=>cube.y;
    1.0+0.24*Math.cos(t*2*pi)=>sphere.x;
    0.34+0.26*Math.sin(t*pi)=>sphere.y;
    -0.85+1.25*Math.cos(t*3.14)=>child.x;
    0.17+1.1*Math.sin(t*3.14)=>child.y;
    shaded(image,cube,blue,35+210*t,20,3.8);
    if (id!=7 && (id!=6 || t<0.44)) shaded(image,sphere,pink,75*t,14,3.8);
    if (id==2 || id==3 || id==5) {
        shaded(image,child,gold,35+105*t,18,3.8);
        image.line((160+cube.x()*47)$int,(90-cube.y()*47)$int,
                   (160+child.x()*47)$int,(90-child.y()*47)$int,252,214,140,255);
    }
}

fun void topology(RasterImage image,int id,float t) {
    Model3D source, mesh;
    if (id==8) {
        sheet(mesh,9,0.42);
        outline(image,mesh,t*1.3,0,blue,0);
        10+(t*86)$int=>int picked;
        project(@(mesh.vertexAt(0,picked,0),mesh.vertexAt(0,picked,1),mesh.vertexAt(0,picked,2)),
            t*1.3,-0.43,160,88,45)=>vec3 sample;
        image.fillCircle(sample.x$int,sample.y$int,5,255,194,136,255);
        return;
    }
    if (id==9 || id==11 || id==12) {
        sheet(mesh,4,0.0);
        if (id==9 && t>0.42) {
            mesh.fillFace(0,[0,4,24,20]);
            image.fillCircle(160,88,8,255,198,144,255);
        } else if (id==11 && t>0.43) {
            mesh.simplifyPlanar(0);
        } else if (id==12) {
            mesh.bisectPlane(0,@(-1.3+2.6*t,0,0),@(1,0,0));
            project(@(-1.3+2.6*t,0,-1.15),0.38,-0.43,160,88,45)=>vec3 a;
            project(@(-1.3+2.6*t,0,1.15),0.38,-0.43,160,88,45)=>vec3 b;
            image.line(a.x$int,a.y$int,b.x$int,b.y$int,255,154,192,255);
        }
        outline(image,mesh,0.38,0,blue,0);
    } else if (id==10) {
        ensure(mesh.createIcosphere(1.18,0),"create the coarse mesh");
        if (t>0.28) ensure(mesh.subdivideMesh(0),"split the triangular faces");
        if (t>0.66) ensure(mesh.subdivideMesh(0),"subdivide again");
        outline(image,mesh,0.3+2*t,0,blue,0);
    } else if (id==13 || id==14) {
        [-1.0,-1.0,-1.0,1.0,-1.0,-1.0,1.0,1.0,-1.0,-1.0,1.0,-1.0,
         -1.0,-1.0,1.0,1.0,-1.0,1.0,1.0,1.0,1.0,-1.0,1.0,1.0] @=> float vertices[];
        [4,4,4,4,4,4] @=> int sizes[];
        [0,3,2,1,4,5,6,7,0,1,5,4,1,2,6,5,2,3,7,6,3,0,4,7] @=> int corners[];
        ensure(source.createPolygonMesh(vertices,sizes,corners),"build the closed quad cube");
        if (id==13) {
            if (t>0.08) ensure(source.bevelEdge(0,0,1,0.10+0.52*t,1+(6*t)$int,1),"grow the bevel profile");
            outline(image,source,0.42+1.8*t,0,gold,0);
        } else {
            Model3D cutter;
            for (0=>int i;i<8;i++) {
                vertices[3*i]*0.55+1.45-0.84*t=>vertices[3*i];
                vertices[3*i+1]*0.7+0.32=>vertices[3*i+1];
                vertices[3*i+2]*0.73+0.65=>vertices[3*i+2];
            }
            ensure(cutter.createPolygonMesh(vertices,sizes,corners),"move the cutter through the target cube");
            if (mesh.solidBooleanFrom([source,cutter],[0,0],2)==1) {
                shaded(image,mesh,blue,42+72*t,21,3.8);
            } else {
                outline(image,source,0.42+1.1*t,0,blue,0);
            }
            outline(image,cutter,0.42+1.1*t,0,pink,0);
        }
    }
}


fun void surfaces(RasterImage image,int id,float t) {
    Model3D source, mesh;
    if (id==16 || id==19) {
        [@(0.39,0.0,-0.9),@(0.8,0.0,-0.58),@(0.73,0.0,-0.12),@(0.51,0.0,0.39),@(0.69,0.0,0.87)] @=> vec3 profile[];
        if (id==16)
            ensure(mesh.revolveProfile(profile,@(0,0,0),@(0,0,1),0.3+(2*pi-0.3)*t,6+(35*t)$int),"sweep the lathe profile");
        else
            ensure(mesh.screwProfile(profile,@(0,0,0),@(0,0,1),0.4+4*pi*t,7+(45*t)$int,1.3*t),"grow the helical surface");
        outline(image,mesh,0.6+1.6*t,0,blue,0);
    } else if (id==17) {
        float field[512];
        for (0=>int z;z<8;z++) for (0=>int y;y<8;y++) for (0=>int x;x<8;x++)
            Math.sqrt((x-3.5)*(x-3.5)+(y-3.5)*(y-3.5)+(z-3.5)*(z-3.5))=>field[z*64+y*8+x];
        ensure(mesh.createImplicitSurface(field,8,8,8,@(-1.5,-1.5,-1.5),@(1.5,1.5,1.5),1.2+1.9*t),
            "extract an increasing isosurface from the volume");
        shaded(image,mesh,pink,30+120*t,18,3.8);
        outline(image,mesh,0.52+2.09*t,0,blue,0);
    } else if (id==21 || id==26) {
        ensure(source.createIcosphere(1.05,id==26 ? 1 : 0),"create the closed sculpt source");
        if (t>0.22) {
            ensure(mesh.remeshFrom(source,0,0.39-0.17*t),"sample the surface with changing voxel sizes");
            outline(image,mesh,0.4+1.3*t,0,blue,0);
        } else outline(image,source,0.4+1.3*t,0,pink,0);
    } else {
        sheet(source,12,0.42);
        if (id==20) ensure(mesh.waveFrom(source,0,1,0,0.31,1.8,2*pi*t),"send a wave across the mesh");
        else if (id==25) ensure(mesh.sculptFrom(source,0,2,@(-0.9+1.8*t,0.35,0),1.2,0.8,@(0,1,0),0),
            "move the sculpt brush across the mesh");
        else {
            // The procedural field changes the height of every vertex.
            sheet(mesh,12,id==23 ? 0.1+0.65*t : 0.32);
            if (id==22 || id==27) mesh.computeWeightedNormals(0,id==22 && t>0.53 ? 1 : 0);
        }
        outline(image,mesh,0.25+1.23*t,0,blue,id==22);
        if (id==25 || id==27)
            image.fillCircle((91+138*t)$int,95,11,245,156,194,255);
    }
}

fun void fieldViewport(RasterImage image,int id,float t) {
    // Surface coordinates and normals are displayed as a moving camera probe,
    // a texture projection, or a changing light response.
    int rgba[W*H*4];
    ensure(image.exportPixels(rgba),"read the studio background");
    (id==38 ? 27+44*t : 62.0)=>float radius;
    0.20+0.72*t=>float lightX;
    for (0=>int y;y<H;y++) for (0=>int x;x<W;x++) {
        (x-160)/radius=>float u;
        (y-80)/radius=>float v;
        1-u*u-v*v=>float z2;
        if (z2<0) continue;
        Math.sqrt(z2)=>float z;
        (Math.atan2(u,z)/(2*pi)+0.5+0.62*t)=>float s;
        (Math.asin(v)/pi+0.5)=>float q;
        (0.25+0.75*Math.max(0,0.57*z+lightX*u-0.56*v))=>float light;
        72=>int r; 162=>int g; 239=>int b;
        if (id==28 || id==33 || id==34 || id==35) {
            ((s*12)$int+(q*8)$int)%2=>int checker;
            (checker ? 235 : 55)=>r;
            (checker ? 159 : 131)=>g;
            (checker ? 109 : 239)=>b;
            if (id==35) Math.max(0.18,light+0.20*Math.sin(s*65)*Math.sin(q*45))=>light;
        } else if (id==41 || id==42) {
            color(128+127*u)=>r;
            color(128+127*v)=>g;
            color(128+127*z)=>b;
            1.0=>light;
        } else if (id==30) {
            Math.pow(Math.max(0,z*0.68+0.61*u-0.36*v),8+45*t)=>float specular;
            color(117+135*specular)=>r;
            color(116+130*specular)=>g;
            color(148+100*specular)=>b;
            Math.min(1,light+specular)=>light;
        } else if (id==37) {
            color(70+141*t)=>r;
            color(160-42*t)=>g;
        }
        4*(y*W+x)=>int i;
        color(r*light)=>rgba[i]; color(g*light)=>rgba[i+1]; color(b*light)=>rgba[i+2];
    }
    ensure(image.importPixels(W,H,rgba),"draw the changing surface study");
    if (id==28 || id==34 || id==42) {
        (116+88*t)$int=>int x;
        image.line(x,38,x,125,244,218,168,255);
        image.fillCircle(x,70,5,243,156,210,255);
        for (0=>int i;i<9;i++)
            image.fillRect(15+19*i,154,15,12,45+22*i,157-7*i,223-9*i,255);
    }
}

fun void timing(RasterImage image,int id,float t) {
    KeyframeCurve curve;
    curve.add(0,0.15,"linear");
    curve.add(0.36,0.84,"smooth");
    curve.add(0.73,0.31,"smooth");
    curve.add(1,0.72,"linear");
    curve.valueAt(t)=>float value;
    if (id==44) 0.5+0.3*Math.sin(13*t)+0.1*Math.sin(36*t)=>value;
    if (id==45) 0.5+0.4*Math.sin(2*pi*t)=>value;
    Model3D mesh, follower;
    mesh.createBox(0.63,0.91,0.70);
    follower.createIcosphere(0.41,2);
    -1.65+3.3*t=>mesh.x;
    -0.5+1.1*value=>mesh.y;
    shaded(image,mesh,blue,180*t,14,3.3);
    if (id==45 || id==50) {
        1.50-2.95*t=>follower.x;
        -0.50+value*0.95=>follower.y;
        shaded(image,follower,pink,140*t,24,3.3);
        image.line((160+55*mesh.x())$int,(90-55*mesh.y())$int,
                   (160+55*follower.x())$int,(90-55*follower.y())$int,249,210,160,255);
    }
    for (0=>int i;i<Math.floor(25*t);i++) {
        i/25.0=>float q;
        curve.valueAt(q)=>float h;
        if (id==44) 0.5+0.3*Math.sin(13*q)+0.1*Math.sin(36*q)=>h;
        if (id==45) 0.5+0.4*Math.sin(2*pi*q)=>h;
        image.fillCircle(23+11*i,(170-29*h)$int,2,91,205,232,255);
    }
}

fun void morph(RasterImage image,float t) {
    Model3D flat, lifted, result;
    sheet(flat,12,0.0);
    sheet(lifted,12,0.70);
    ensure(ModelShapeKeys.relative(result,flat,0,[lifted],[0],[t]),"blend a topology-compatible morph target");
    outline(image,result,0.60+1.70*t,0,blue,0);
}

fun void points(RasterImage image,int id,float t) {
    if (id==24) {
        vec3 positions[43];
        ensure(ModelIO.sampleBoxPlacements(@(-1.3,-1.0,0),@(1.3,1.0,0),123,0.14,positions),
            "sample the placement field with a minimum gap");
        for (0=>int i; i<(positions.size()*t)$int; i++) {
            project(positions[i],0.2+0.8*t,0,160,88,52)=>vec3 p;
            image.fillCircle(p.x$int,p.y$int,5,110+(i%3)*49,198,239,255);
        }
    } else if (id==18) {
        VectorImage vector;
        vector.create(W,H);
        vector.addText("ChucK","Segoe UI",58,700,0,30,51,0xa5b4fc,1);
        ensure(vector.textToPath(0) && vector.setShapeStroke(0,0xF9A8D4,1,0.4+4*t),
            "extract the outline of the working glyphs");
        int data[W*H*4];
        ensure(vector.exportPixels(W,H,data) && image.composite(0,0,W,H,data,1.0),"project the glyph outline");
    } else {
        [@(-1.9,-0.5,0.1),@(-1.1,0.74,0.17),@(0.0,-0.2,0.5),@(0.84,0.81,0.22),@(1.94,-0.35,-0.1)] @=> vec3 rail[];
        vec3 sampled[28];
        ensure(ModelIO.samplePolyline(rail,sampled),"sample equal distances along the drawn profile");
        for (0=>int i;i<(28*t)$int;i++) {
            project(sampled[i],0.22+0.75*t,-0.30,160,88,56)=>vec3 p;
            image.fillCircle(p.x$int,p.y$int,4,126,207,249,255);
        }
    }
}

fun void joints(RasterImage image,int id,float t) {
    Model3D rig, posed;
    float vertices[0];
    float weight[0];
    int triangle[0];
    for (0=>int i;i<=12;i++) {
        -1.42+0.24*i=>float x;
        0.21+0.10*Math.sin(pi*i/12.0)=>float sideWidth;
        Math.max(0,Math.min(1,(x+0.83)/1.45))=>float childWeight;
        vertices << x << -sideWidth << 0.0 << x << sideWidth << 0.0;
        weight << (1-childWeight) << childWeight << (1-childWeight) << childWeight;
        if(i<12) {
            2*i=>int at;
            triangle << at << (at+1) << (at+2) << (at+1) << (at+3) << (at+2);
        }
    }
    ensure(rig.createMesh(vertices,triangle) && rig.setSkin(0,2,weight) && rig.setBoneParent(0,1,0),
        "generate two joints with blended skin weights");
    if (id==46 || id==47) {
        [0.0,0.6,1.2,1.8] @=> float times[];
        [-25.0,18.0,72.0,-25.0] @=> float rotation[];
        float keys[0];
        for (0=>int i;i<times.size();i++) {
            keys << 0.0 << 0.0 << 0.0 << 0.0 << 0.0 << (-14.0+8*i);
            keys << 0.0 << 0.0 << 0.0 << 0.0 << 0.0 << rotation[i];
        }
        ensure(rig.addAnimation(0,"arm bend",times,keys)==0 &&
               rig.sampleAnimation(0,id==47 ? 3.6*t : 1.8*t,id==47),"sample the authored skeletal animation");
    } else {
        ensure(rig.setBonePose(0,0,0,0,0,0,0,-12+42*t) &&
               rig.setBonePose(0,1,0,0,0,0,0,5+66*t),"bend linked joints and update the skin");
    }
    float changed[vertices.size()];
    ensure(rig.exportPosedVertices(0,changed) && posed.createMesh(changed,triangle),"build the deformed geometry for this frame");
    shaded(image,posed,pink,0,-14,2.4);
    outline(image,posed,0,0,gold,0);
    image.fillCircle(160,88,5,130,227,249,255);
}

ensure(me.args()==2,"provide a model family and output prefix");
Std.atoi(me.arg(0))=>int id;
VideoWriter movie;
ensure(movie.open(me.arg(1)+"result.mkv",W,H,12),"open the model animation encoder");
int pixels[W*H*4];
for (0=>int i;i<30;i++) {
    i/29.0=>float t;
    RasterImage stage;
    studio(stage);
    if (id<=7) basic(stage,id,t);
    else if (id<=14) topology(stage,id,t);
    else if (id==15 || id==18 || id==24) points(stage,id,t);
    else if (id<=27) surfaces(stage,id,t);
    else if (id==28 || id==30 || (id>=33 && id<=42)) fieldViewport(stage,id,t);
    else if (id==29 || (id>=46 && id<=49)) joints(stage,id,t);
    else if (id==51) morph(stage,t);
    else timing(stage,id,t);
    ensure(stage.exportPixels(pixels) && movie.appendFrame(pixels),"record the active model frame");
}
ensure(movie.finish(),"finish the model process animation");
<<< "production canvas",W,H,"frames",30 >>>;
