// BLD-30.04: set the refractive index of a dielectric material.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

// Requires the ChuGL backend with the dielectric-IOR patch.
PBRMaterial material;
check(material.ior(1.0),"set an optical match with the surrounding medium");
check(material.ior(1.5),"change the dielectric index");
material.ior()=>float ior;
check(ior==1.5,"read the assigned refractive index");
Math.pow((ior-1.0)/(ior+1.0),2)=>float reflectance;
check(Math.fabs(reflectance-0.04)<0.00001,"calculate the corresponding normal-incidence Fresnel term");
<<< "normal-incidence Fresnel reflectance",reflectance >>>;
