// Build an octree of procedural points. Each leaf holds at most one point until depth four.
[@(-3.,-2.,1.), @(-2.,-1.,1.), @(1.,2.,-2.), @(2.,2.,2.)] @=> vec3 points[];
fun int octant(vec3 point, vec3 center) {
    return (point.x >= center.x ? 1 : 0) + (point.y >= center.y ? 2 : 0) + (point.z >= center.z ? 4 : 0);
}
fun int countInBox(vec3 center, float half, int ids[], vec3 query, float radius, int depth) {
    if (Math.fabs(center.x-query.x) > half+radius || Math.fabs(center.y-query.y) > half+radius
        || Math.fabs(center.z-query.z) > half+radius) return 0;
    if (ids.size() <= 1 || depth == 4) {
        0 => int count;
        for (auto id : ids) {
            points[id] - query => vec3 offset;
            if (Math.fabs(offset.x) <= radius && Math.fabs(offset.y) <= radius && Math.fabs(offset.z) <= radius) count++;
        }
        return count;
    }
    0 => int count;
    half * 0.5 => float childHalf;
    for (int child; child < 8; child++) {
        int members[0];
        for (auto id : ids) if (octant(points[id],center) == child) members << id;
        if (!members.size()) continue;
        center + @((child & 1 ? 1.0 : -1.0)*childHalf,(child & 2 ? 1.0 : -1.0)*childHalf,(child & 4 ? 1.0 : -1.0)*childHalf) => vec3 childCenter;
        countInBox(childCenter,childHalf,members,query,radius,depth+1) +=> count;
    }
    return count;
}
[0,1,2,3] @=> int ids[];
<<< "Objects in region:", countInBox(@(0.,0.,0.),4.0,ids,@(-2.,-1.,1.),1.0,0) >>>;
