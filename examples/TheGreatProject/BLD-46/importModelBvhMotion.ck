// BLD-46.04: load a local BVH hierarchy and evaluate its root motion.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


Model3D motion;
float matrix[16];
check(motion.load(me.dir()+"../data/model-root-motion.bvh") && motion.animations()==1,"read the synthetic BVH clip");
check(motion.sampleAnimation(0,0.5,0) && motion.exportNodeLocalMatrix(0,matrix),"evaluate the middle root transform");
check(Math.fabs(matrix[3]-1)<0.00001 && motion.nodeParent(1)==0,"verify the result");
<<< "result",motion.animations(),matrix[3] >>>;
