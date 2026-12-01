// Optional synchronous model I/O for ChucK.
#include "chuck_dl.h"
#include "../file_compat.h"
#include "../media_noise.h"
#include <assimp/Importer.hpp>
#include <assimp/Exporter.hpp>
#include <assimp/SceneCombiner.h>
#include <assimp/scene.h>
#include <assimp/postprocess.h>
#include <filesystem>
#include <string>
#include <algorithm>
#include <cctype>
#include <assimp/cexport.h>
#include <array>
#include <memory>
#include <map>
#include <random>
#include <sstream>
#include <iomanip>
#include <cmath>
#include <cstdint>
#include <limits>
#include <new>
#include <vector>
#include <utility>
#include <unordered_map>
#include <unordered_set>
#include <assimp/material.h>
#ifdef MODEL_CRYPTOMATTE
#include "ModelCryptomatte.h"
#endif
#ifdef MODEL_SOLID_BOOLEANS
#include <manifold/manifold.h>
#endif

namespace {
namespace fs = std::filesystem;
std::string extension(const std::string &path) {
    auto ext = fs::path(path).extension().string();
    std::transform(ext.begin(), ext.end(), ext.begin(),
        [](unsigned char c){ return std::tolower(c); });
    return ext;
}
bool supportedInput(const std::string &path) {
    const auto ext = extension(path);
    return ext == ".obj" || ext == ".fbx" || ext == ".gltf" ||
           ext == ".glb" || ext == ".dae" || ext == ".stl" ||
           ext == ".ply" || ext == ".3ds" || ext == ".off" ||
           ext == ".x3d" || ext == ".bvh";
}
const aiScene *load(Assimp::Importer &importer, const std::string &path) {
    if(!supportedInput(path) || !fs::is_regular_file(fs::path(path))) return nullptr;
    const auto *scene = importer.ReadFile(path, aiProcess_ValidateDataStructure);
    return scene && scene->mRootNode &&
           (!(scene->mFlags & AI_SCENE_FLAGS_INCOMPLETE) ||
            (extension(path)==".bvh" && scene->mNumAnimations>0))
        ? scene : nullptr;
}
std::string exportId(const std::string &path) {
    const auto ext = extension(path);
    if(ext == ".obj") return "obj";
    if(ext == ".fbx") return "fbx";
    if(ext == ".gltf") return "gltf2";
    if(ext == ".glb") return "glb2";
    if(ext == ".dae") return "collada";
    if(ext == ".stl") return "stl";
    if(ext == ".ply") return "ply";
    if(ext == ".3ds") return "3ds";
    if(ext == ".x3d") return "x3d";
    return "";
}
}
CK_DLL_SFUN(model_valid) {
    RETURN->v_int = 0;
    try {
        auto path = GET_NEXT_STRING_SAFE(ARGS);
        Assimp::Importer importer;
        RETURN->v_int = load(importer, path) ? 1 : 0;
    } catch(...) {}
}
CK_DLL_SFUN(model_meshes) {
    RETURN->v_int = -1;
    try {
        auto path = GET_NEXT_STRING_SAFE(ARGS);
        Assimp::Importer importer;
        const auto *scene = load(importer, path);
        if(scene) RETURN->v_int = scene->mNumMeshes;
    } catch(...) {}
}
CK_DLL_SFUN(model_vertices) {
    RETURN->v_int = -1;
    try {
        auto path = GET_NEXT_STRING_SAFE(ARGS);
        Assimp::Importer importer;
        const auto *scene = load(importer, path);
        if(!scene) return;
        t_CKINT count = 0;
        for(unsigned int i = 0; i < scene->mNumMeshes; ++i)
            count += scene->mMeshes[i]->mNumVertices;
        RETURN->v_int = count;
    } catch(...) {}
}
CK_DLL_SFUN(model_convert) {
    RETURN->v_int = 0;
    try {
        auto source = GET_NEXT_STRING_SAFE(ARGS);
        auto destination = GET_NEXT_STRING_SAFE(ARGS);
        const auto id = exportId(destination);
        if(id.empty()) return;
        auto target = fs::absolute(fs::path(destination));
        // Reserve a new output directory. Assimp exporters can write sidecars.
        // Require the caller to supply a path in a non-existing directory.
        auto dir = target.parent_path();
        if(!fs::is_directory(dir.parent_path()) || fs::exists(dir)) return;
        Assimp::Importer importer;
        const auto *scene = load(importer, source);
        if(!scene) return;
        Assimp::Exporter exporter;
        if(!fs::create_directory(dir)) return;
        if(exporter.Export(scene, id.c_str(), target.string().c_str()) == AI_SUCCESS
            && fs::is_regular_file(target)) RETURN->v_int = 1;
        // Preserve any partial output for inspection; never recursively delete.
    } catch(...) {}
}

namespace {
using SceneOwner = std::unique_ptr<aiScene,decltype(&aiFreeScene)>;

struct ModelState {
    std::unique_ptr<Assimp::Importer> importer;
    SceneOwner generated{nullptr,aiFreeScene};
    SceneOwner copiedImport{nullptr,aiFreeScene};
    const aiScene *scene=nullptr;
    fs::path sourceDirectory;
    struct Playback {
        t_CKINT clip=-1, target=-1, loop=0, paused=0, ended=0;
        double cursor=0, targetCursor=0, speed=1, fade=0, elapsed=0;
    } playback;
    std::unordered_map<const aiNode*,aiMatrix4x4> importedPose;
    std::array<double,9> controls{{0,0,0,0,0,0,1,1,1}};
    void reset() { controls={{0,0,0,0,0,0,1,1,1}}; playback=Playback{}; }
    bool read(const std::string &path) {
        auto candidate=std::make_unique<Assimp::Importer>();
        const auto *next=load(*candidate,path);
        if(!next) return false;
        auto directory=fs::canonical(fs::path(path)).parent_path();
        importedPose.clear();
        sourceDirectory.swap(directory);
        generated.reset();
        copiedImport.reset();
        importer=std::move(candidate);
        scene=next;
        reset();
        return true;
    }
    bool save(const std::string &path) const {
        if(!scene) return false;
        auto id=exportId(path);
        if(id.empty()) return false;
        auto target=fs::absolute(fs::path(path));
        auto dir=target.parent_path();
        if(!fs::is_directory(dir.parent_path()) || fs::exists(dir)) return false;
        aiScene *copy=nullptr;
        aiCopyScene(scene,&copy);
        SceneOwner owned(copy,aiFreeScene);
        if(!copy || !copy->mRootNode) return false;
        aiMatrix4x4 t,rx,ry,rz,s;
        constexpr double rad=3.14159265358979323846/180.0;
        aiMatrix4x4::Translation(aiVector3D(controls[0],controls[1],controls[2]),t);
        aiMatrix4x4::RotationX(static_cast<ai_real>(std::remainder(controls[3],360.0)*rad),rx);
        aiMatrix4x4::RotationY(static_cast<ai_real>(std::remainder(controls[4],360.0)*rad),ry);
        aiMatrix4x4::RotationZ(static_cast<ai_real>(std::remainder(controls[5],360.0)*rad),rz);
        aiMatrix4x4::Scaling(aiVector3D(controls[6],controls[7],controls[8]),s);
        // A new parent preserves the original root's animation channels.
        auto parent=std::make_unique<aiNode>();
        std::string name="ChucK_Model3D";
        while(copy->mRootNode->FindNode(aiString(name))) {
            name+="_";
            if(name.size()>900) return false;
        }
        parent->mName=aiString(name);
        parent->mTransformation=t*rz*ry*rx*s;
        parent->mChildren=new aiNode*[1];
        parent->mChildren[0]=copy->mRootNode;
        parent->mNumChildren=1;
        copy->mRootNode->mParent=parent.get();
        copy->mRootNode=parent.release();
        Assimp::Exporter exporter;
        if(!fs::create_directory(dir)) return false;
        return exporter.Export(copy,id.c_str(),target.string().c_str())==AI_SUCCESS &&
               fs::is_regular_file(target);
    }
};
t_CKUINT modelOffset=0;
ModelState *modelState(Chuck_Object *self,CK_DL_API API) {
    return reinterpret_cast<ModelState *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,modelOffset)));
}
double modelGet(ModelState *p,size_t i) {
    return p?p->controls[i]:std::numeric_limits<double>::quiet_NaN();
}
double modelSet(ModelState *p,size_t i,double v) {
    if(!p || !std::isfinite(v) || (i<3 && std::abs(v)>1e9) ||
       (i>=3 && i<6 && std::abs(v)>1e9) ||
       (i>=6 && (v<0.0001 || v>10000))) return std::numeric_limits<double>::quiet_NaN();
    return p->controls[i]=v;
}
}
CK_DLL_CTOR(model3d_ctor) {
    static_assert(sizeof(t_CKUINT)>=sizeof(uintptr_t),"ChucK integer must hold native pointer");
    OBJ_MEMBER_UINT(SELF,modelOffset)=0;
    OBJ_MEMBER_UINT(SELF,modelOffset)=reinterpret_cast<uintptr_t>(new(std::nothrow) ModelState);
}
CK_DLL_DTOR(model3d_dtor) {
    delete modelState(SELF,API);
    OBJ_MEMBER_UINT(SELF,modelOffset)=0;
}
CK_DLL_MFUN(model3d_load) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(p && p->read(path)) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_save) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(p && p->save(path)) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_loaded) {
    auto *p=modelState(SELF,API);
    RETURN->v_int=p && p->scene;
}
CK_DLL_MFUN(model3d_meshes) {
    auto *p=modelState(SELF,API);
    RETURN->v_int=p && p->scene?static_cast<t_CKINT>(p->scene->mNumMeshes):-1;
}
CK_DLL_MFUN(model3d_vertices) {
    RETURN->v_int=-1;
    auto *p=modelState(SELF,API);
    if(!p || !p->scene) return;
    t_CKINT count=0;
    for(unsigned i=0;i<p->scene->mNumMeshes;++i) {
        auto n=p->scene->mMeshes[i]->mNumVertices;
        if(n>static_cast<uint64_t>(std::numeric_limits<t_CKINT>::max()-count)) return;
        count+=n;
    }
    RETURN->v_int=count;
}
CK_DLL_MFUN(model3d_reset) {
    if(auto *p=modelState(SELF,API)) p->reset();
}
CK_DLL_MFUN(model3d_clear) {
    if(auto *p=modelState(SELF,API)) {
        p->importedPose.clear();
        p->sourceDirectory.clear();
        p->scene=nullptr;
        p->importer.reset();
        p->generated.reset();
        p->copiedImport.reset();
        p->reset();
    }
}
CK_DLL_MFUN(model3d_get_x) { RETURN->v_float=modelGet(modelState(SELF,API),0); }
CK_DLL_MFUN(model3d_set_x) { RETURN->v_float=modelSet(modelState(SELF,API),0,GET_NEXT_FLOAT(ARGS)); }
CK_DLL_MFUN(model3d_get_y) { RETURN->v_float=modelGet(modelState(SELF,API),1); }
CK_DLL_MFUN(model3d_set_y) { RETURN->v_float=modelSet(modelState(SELF,API),1,GET_NEXT_FLOAT(ARGS)); }
CK_DLL_MFUN(model3d_get_z) { RETURN->v_float=modelGet(modelState(SELF,API),2); }
CK_DLL_MFUN(model3d_set_z) { RETURN->v_float=modelSet(modelState(SELF,API),2,GET_NEXT_FLOAT(ARGS)); }
CK_DLL_MFUN(model3d_get_rotationX) { RETURN->v_float=modelGet(modelState(SELF,API),3); }
CK_DLL_MFUN(model3d_set_rotationX) { RETURN->v_float=modelSet(modelState(SELF,API),3,GET_NEXT_FLOAT(ARGS)); }
CK_DLL_MFUN(model3d_get_rotationY) { RETURN->v_float=modelGet(modelState(SELF,API),4); }
CK_DLL_MFUN(model3d_set_rotationY) { RETURN->v_float=modelSet(modelState(SELF,API),4,GET_NEXT_FLOAT(ARGS)); }
CK_DLL_MFUN(model3d_get_rotationZ) { RETURN->v_float=modelGet(modelState(SELF,API),5); }
CK_DLL_MFUN(model3d_set_rotationZ) { RETURN->v_float=modelSet(modelState(SELF,API),5,GET_NEXT_FLOAT(ARGS)); }
CK_DLL_MFUN(model3d_get_scaleX) { RETURN->v_float=modelGet(modelState(SELF,API),6); }
CK_DLL_MFUN(model3d_set_scaleX) { RETURN->v_float=modelSet(modelState(SELF,API),6,GET_NEXT_FLOAT(ARGS)); }
CK_DLL_MFUN(model3d_get_scaleY) { RETURN->v_float=modelGet(modelState(SELF,API),7); }
CK_DLL_MFUN(model3d_set_scaleY) { RETURN->v_float=modelSet(modelState(SELF,API),7,GET_NEXT_FLOAT(ARGS)); }
CK_DLL_MFUN(model3d_get_scaleZ) { RETURN->v_float=modelGet(modelState(SELF,API),8); }
CK_DLL_MFUN(model3d_set_scaleZ) { RETURN->v_float=modelSet(modelState(SELF,API),8,GET_NEXT_FLOAT(ARGS)); }


namespace {
bool coordinate(double v) { return std::isfinite(v) && std::abs(v)<=1e9; }
bool unit(double v) { return std::isfinite(v)&&v>=0&&v<=1; }
using AffineMatrix = std::array<double,12>;

bool readAffine(Chuck_DL_Api::ArrayFloat input,AffineMatrix &matrix,CK_DL_API API) {
    if(!input || API->object->array_float_size(input)!=matrix.size()) return false;
    for(size_t i=0;i<matrix.size();++i) {
        matrix[i]=API->object->array_float_get_idx(input,i);
        if(!coordinate(matrix[i])) return false;
    }
    return true;
}
bool writeAffine(Chuck_DL_Api::ArrayFloat output,const AffineMatrix &matrix,CK_DL_API API) {
    if(!output || API->object->array_float_size(output)!=matrix.size() ||
       !std::all_of(matrix.begin(),matrix.end(),coordinate)) return false;
    for(size_t i=0;i<matrix.size();++i) API->object->array_float_set_idx(output,i,matrix[i]);
    return true;
}
bool transformedVertices(const aiMesh *mesh,const AffineMatrix &matrix,
                          std::vector<aiVector3D> &vertices) {
    if(!mesh || !mesh->mVertices || mesh->mNumVertices>1000000) return false;
    vertices.resize(mesh->mNumVertices);
    for(unsigned i=0;i<mesh->mNumVertices;++i) {
        const auto &p=mesh->mVertices[i];
        double x=matrix[0]*p.x+matrix[1]*p.y+matrix[2]*p.z+matrix[3];
        double y=matrix[4]*p.x+matrix[5]*p.y+matrix[6]*p.z+matrix[7];
        double z=matrix[8]*p.x+matrix[9]*p.y+matrix[10]*p.z+matrix[11];
        if(!coordinate(x) || !coordinate(y) || !coordinate(z)) return false;
        vertices[i]=aiVector3D(x,y,z);
    }
    return true;
}
bool makeMesh(ModelState *p,const std::vector<aiVector3D> &vertices,
              const std::vector<unsigned> &indices,
              const std::vector<unsigned> *faceSizes=nullptr) {
    if(!p || vertices.size()<3 || vertices.size()>1000000 ||
       indices.size()<3 || indices.size()>3000000) return false;
    const auto faceCount=faceSizes ? faceSizes->size() : indices.size()/3;
    if(!faceCount || faceCount>1000000 || (!faceSizes && indices.size()%3)) return false;
    if(faceSizes) {
        std::vector<unsigned> seen(vertices.size());
        size_t offset=0;
        for(unsigned i=0;i<faceCount;++i) {
            const auto size=(*faceSizes)[i];
            if(size<3 || size>4096 || size>indices.size()-offset) return false;
            for(unsigned j=0;j<size;++j) {
                auto index=indices[offset++];
                if(index>=vertices.size() || seen[index]==i+1) return false;
                seen[index]=i+1;
            }
        }
        if(offset!=indices.size()) return false;
    } else {
        for(size_t i=0;i<indices.size();i+=3) {
            unsigned a=indices[i],b=indices[i+1],c=indices[i+2];
            if(a>=vertices.size() || b>=vertices.size() || c>=vertices.size() ||
               a==b || a==c || b==c) return false;
        }
    }
    auto scene=std::make_unique<aiScene>();
    scene->mRootNode=new aiNode();
    scene->mRootNode->mName=aiString("ProceduralMesh");
    scene->mMeshes=new aiMesh*[1]{nullptr}; scene->mNumMeshes=1;
    auto *mesh=scene->mMeshes[0]=new aiMesh();
    mesh->mName=aiString("Mesh");
    mesh->mVertices=new aiVector3D[vertices.size()];
    mesh->mNumVertices=static_cast<unsigned>(vertices.size());
    std::copy(vertices.begin(),vertices.end(),mesh->mVertices);
    mesh->mFaces=new aiFace[faceCount];
    mesh->mNumFaces=static_cast<unsigned>(faceCount);
    size_t offset=0;
    for(unsigned i=0;i<mesh->mNumFaces;++i) {
        auto &face=mesh->mFaces[i];
        const unsigned size=faceSizes ? (*faceSizes)[i] : 3;
        face.mIndices=new unsigned[size];
        face.mNumIndices=size;
        std::copy_n(indices.begin()+offset,size,face.mIndices);
        offset+=size;
        mesh->mPrimitiveTypes|=size==3 ? aiPrimitiveType_TRIANGLE : aiPrimitiveType_POLYGON;
    }
    scene->mMaterials=new aiMaterial*[1]{nullptr}; scene->mNumMaterials=1;
    scene->mMaterials[0]=new aiMaterial();
    aiString name("DefaultMaterial");
    if(scene->mMaterials[0]->AddProperty(&name,AI_MATKEY_NAME)!=AI_SUCCESS) return false;
    mesh->mMaterialIndex=0;
    scene->mRootNode->mMeshes=new unsigned[1]{0};
    scene->mRootNode->mNumMeshes=1;
    p->importedPose.clear();
    p->importer.reset();
    p->copiedImport.reset();
    p->sourceDirectory.clear();
    p->generated=SceneOwner(scene.release(),[](const aiScene *owned){ delete owned; });
    p->scene=p->generated.get(); p->reset();
    return true;
}
bool readMeshBuffers(Chuck_DL_Api::ArrayFloat xyz,Chuck_DL_Api::ArrayInt indices,
                     std::vector<aiVector3D> &vertices,std::vector<unsigned> &corners,CK_DL_API API) {
    if(!xyz || !indices) return false;
    const auto coordinates=API->object->array_float_size(xyz);
    const auto count=API->object->array_int_size(indices);
    if(coordinates<9 || coordinates>3000000 || coordinates%3 ||
       count<3 || count>3000000) return false;
    vertices.reserve(coordinates/3);
    for(t_CKINT i=0;i<coordinates;i+=3) {
        double x=API->object->array_float_get_idx(xyz,i);
        double y=API->object->array_float_get_idx(xyz,i+1);
        double z=API->object->array_float_get_idx(xyz,i+2);
        if(!coordinate(x) || !coordinate(y) || !coordinate(z)) return false;
        vertices.emplace_back(x,y,z);
    }
    corners.reserve(count);
    for(t_CKINT i=0;i<count;++i) {
        const auto index=API->object->array_int_get_idx(indices,i);
        if(index<0 || index>=coordinates/3) return false;
        corners.push_back(static_cast<unsigned>(index));
    }
    return true;
}
const aiMesh *meshAt(const ModelState *p,t_CKINT mesh) {
    if(!p || !p->scene || mesh<0 || static_cast<uint64_t>(mesh)>=p->scene->mNumMeshes) return nullptr;
    return p->scene->mMeshes[mesh];
}
using MeshEdge = std::array<unsigned,2>;

struct PolygonPoint { double x,y; };

double turn(PolygonPoint a,PolygonPoint b,PolygonPoint c) {
    return (b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x);
}
constexpr double polygonEpsilon=1e-9;
bool onPolygonSegment(PolygonPoint a,PolygonPoint b,PolygonPoint p) {
    return p.x>=std::min(a.x,b.x)-polygonEpsilon && p.x<=std::max(a.x,b.x)+polygonEpsilon &&
           p.y>=std::min(a.y,b.y)-polygonEpsilon && p.y<=std::max(a.y,b.y)+polygonEpsilon;
}
bool polygonSegmentsCross(PolygonPoint a,PolygonPoint b,PolygonPoint c,PolygonPoint d) {
    const double abc=turn(a,b,c),abd=turn(a,b,d),cda=turn(c,d,a),cdb=turn(c,d,b);
    if(std::abs(abc)<=polygonEpsilon && onPolygonSegment(a,b,c)) return true;
    if(std::abs(abd)<=polygonEpsilon && onPolygonSegment(a,b,d)) return true;
    if(std::abs(cda)<=polygonEpsilon && onPolygonSegment(c,d,a)) return true;
    if(std::abs(cdb)<=polygonEpsilon && onPolygonSegment(c,d,b)) return true;
    return ((abc>polygonEpsilon && abd< -polygonEpsilon) ||
            (abd>polygonEpsilon && abc< -polygonEpsilon)) &&
           ((cda>polygonEpsilon && cdb< -polygonEpsilon) ||
            (cdb>polygonEpsilon && cda< -polygonEpsilon));
}
bool triangulatePolygon(const aiMesh &mesh,const aiFace &face,
                        std::vector<unsigned> &triangles,size_t &complexityBudget,
                        bool allowWarpedQuads=false) {
    using Point3=aiVector3t<double>;
    const auto &base=mesh.mVertices[face.mIndices[0]];
    std::vector<Point3> points;
    points.reserve(face.mNumIndices);
    double extent=0;
    for(unsigned i=0;i<face.mNumIndices;++i) {
        const auto &v=mesh.mVertices[face.mIndices[i]];
        auto &p=points.emplace_back(double(v.x)-base.x,double(v.y)-base.y,double(v.z)-base.z);
        if(!std::isfinite(p.x) || !std::isfinite(p.y) || !std::isfinite(p.z)) return false;
        extent=std::max({extent,std::abs(p.x),std::abs(p.y),std::abs(p.z)});
    }
    if(extent==0) return false;
    Point3 normal;
    for(auto &point:points) point/=extent;
    for(size_t i=0;i<points.size();++i) normal+=points[i]^points[(i+1)%points.size()];
    const double length=std::hypot(normal.x,normal.y,normal.z);
    if(length<=polygonEpsilon) return false;
    const auto axis=std::abs(normal.x)>=std::abs(normal.y) &&
        std::abs(normal.x)>=std::abs(normal.z) ? 0 : (std::abs(normal.y)>=std::abs(normal.z) ? 1 : 2);
    std::vector<PolygonPoint> projected;
    projected.reserve(points.size());
    for(const auto &point:points) {
        if(std::abs(point*normal)>1e-5*length &&
           !(allowWarpedQuads && face.mNumIndices==4)) return false;
        if(axis==0) projected.push_back({point.y,point.z});
        else if(axis==1) projected.push_back({point.z,point.x});
        else projected.push_back({point.x,point.y});
    }
    const double winding=normal[axis]>0 ? 1 : -1;
    const auto size=projected.size();
    for(size_t i=0;i<size;++i) {
        const auto a=projected[i],b=projected[(i+1)%size];
        if(std::hypot(a.x-b.x,a.y-b.y)<=polygonEpsilon) return false;
        for(size_t j=i+2;j<size;++j) {
            if(i==0 && j==size-1) continue;
            if(!complexityBudget) return false;
            --complexityBudget;
            if(polygonSegmentsCross(a,b,projected[j],projected[(j+1)%size])) return false;
        }
    }
    std::vector<unsigned> remaining;
    remaining.reserve(size);
    for(unsigned i=0;i<size;++i) remaining.push_back(i);
    while(remaining.size()>3) {
        bool clipped=false;
        for(size_t i=0;i<remaining.size();++i) {
            const auto a=remaining[(i+remaining.size()-1)%remaining.size()];
            const auto b=remaining[i],c=remaining[(i+1)%remaining.size()];
            if(winding*turn(projected[a],projected[b],projected[c])<=polygonEpsilon) continue;
            bool occupied=false;
            for(auto point:remaining) {
                if(point==a || point==b || point==c) continue;
                if(!complexityBudget) return false;
                --complexityBudget;
                const auto p=projected[point];
                if(winding*turn(projected[a],projected[b],p)>=-polygonEpsilon &&
                   winding*turn(projected[b],projected[c],p)>=-polygonEpsilon &&
                   winding*turn(projected[c],projected[a],p)>=-polygonEpsilon) {
                    occupied=true;
                    break;
                }
            }
            if(occupied) continue;
            triangles.insert(triangles.end(),{face.mIndices[a],face.mIndices[b],face.mIndices[c]});
            remaining.erase(remaining.begin()+i);
            clipped=true;
            break;
        }
        if(!clipped) return false;
    }
    if(winding*turn(projected[remaining[0]],projected[remaining[1]],projected[remaining[2]])
       <=polygonEpsilon) return false;
    for(auto corner:remaining) triangles.push_back(face.mIndices[corner]);
    return true;
}

t_CKINT triangulatedFaceCount(const aiMesh *mesh) {
    if(!mesh || !mesh->mVertices || mesh->mNumVertices>1000000 || !mesh->mNumFaces)
        return -1;
    size_t triangles=0;
    for(unsigned i=0;i<mesh->mNumFaces;++i) {
        const auto size=mesh->mFaces[i].mNumIndices;
        if(size<3 || size>4096) return -1;
        triangles+=size-2;
        if(triangles>1000000) return -1;
    }
    return static_cast<t_CKINT>(triangles);
}
bool triangleBuffers(const aiMesh &mesh,t_CKINT count,std::vector<unsigned> &triangles,
                     bool allowWarpedQuads=false) {
    triangles.reserve(3*count);
    size_t complexityBudget=20000000;
    for(unsigned i=0;i<mesh.mNumFaces;++i) {
        const auto &face=mesh.mFaces[i];
        for(unsigned j=0;j<face.mNumIndices;++j)
            if(face.mIndices[j]>=mesh.mNumVertices) return false;
        if(face.mNumIndices==3) {
            triangles.insert(triangles.end(),face.mIndices,face.mIndices+3);
        } else if(!triangulatePolygon(mesh,face,triangles,complexityBudget,allowWarpedQuads)) return false;
    }
    return true;
}
std::unique_ptr<aiVector3D[]> smoothMeshNormals(const aiMesh *mesh,bool allowWarpedQuads=false,
                                             int weighting=0) {
    const auto count=triangulatedFaceCount(mesh);
    if(count<0) return {};
    std::vector<unsigned> triangles;
    if(!triangleBuffers(*mesh,count,triangles,allowWarpedQuads)) return {};
    using Vector=aiVector3t<double>;
    std::vector<Vector> sums(mesh->mNumVertices);
    for(size_t i=0;i<triangles.size();i+=3) {
        const auto a=triangles[i],b=triangles[i+1],c=triangles[i+2];
        const auto &x=mesh->mVertices[a],&y=mesh->mVertices[b],&z=mesh->mVertices[c];
        const Vector u(double(y.x)-x.x,double(y.y)-x.y,double(y.z)-x.z);
        const Vector v(double(z.x)-x.x,double(z.y)-x.y,double(z.z)-x.z);
        const auto normal=u^v;
        if(weighting==0) {
            for(unsigned index:{a,b,c}) sums[index]+=normal;
        } else {
            const auto magnitude=normal.Length();
            if(magnitude==0) continue;
            const double dots[]{u*v,(-u)*(v-u),(-v)*(u-v)};
            const unsigned indices[]{a,b,c};
            const auto basis=weighting==1 ? normal/magnitude : normal;
            for(unsigned corner=0;corner<3;++corner)
                sums[indices[corner]]+=basis*std::atan2(magnitude,dots[corner]);
        }
    }
    auto result=std::make_unique<aiVector3D[]>(mesh->mNumVertices);
    for(unsigned i=0;i<mesh->mNumVertices;++i) {
        const auto &v=sums[i];
        const double length=std::hypot(v.x,v.y,v.z);
        if(!std::isfinite(length) || length<=0) return {};
        result[i]=aiVector3D(v.x/length,v.y/length,v.z/length);
    }
    return result;
}

bool collectMeshEdges(const aiMesh *mesh,std::vector<MeshEdge> &edges) {
    if(!mesh) return false;
    size_t corners=0;
    std::unordered_set<uint64_t> seen;
    for(unsigned i=0;i<mesh->mNumFaces;++i) {
        const auto &face=mesh->mFaces[i];
        corners+=face.mNumIndices;
        if(corners>3000000) return false;
        if(face.mNumIndices<2) continue;
        for(unsigned j=0;j<face.mNumIndices;++j) {
            const auto a=face.mIndices[j],b=face.mIndices[(j+1)%face.mNumIndices];
            if(a>=mesh->mNumVertices || b>=mesh->mNumVertices) return false;
            if(a==b) continue;
            const auto lo=std::min(a,b),hi=std::max(a,b);
            if(seen.emplace((uint64_t(lo)<<32)|hi).second) edges.push_back({lo,hi});
        }
    }
    return true;
}
bool copyStaticMesh(ModelState &destination,const ModelState &source,t_CKINT index,
                    bool allowPolygons=false) {
    const auto *mesh=meshAt(&source,index);
    if(!mesh || mesh->mNumBones || mesh->mNumAnimMeshes ||
       mesh->mNumVertices<3 || mesh->mNumVertices>1000000 ||
       !mesh->mNumFaces || mesh->mNumFaces>1000000 ||
       mesh->mMaterialIndex>=source.scene->mNumMaterials) return false;
    for(unsigned i=0;i<mesh->mNumFaces;++i) {
        const auto corners=mesh->mFaces[i].mNumIndices;
        if(corners<3 || corners>4096 || (!allowPolygons && corners!=3)) return false;
    }

    const auto *material=source.scene->mMaterials[mesh->mMaterialIndex];
    if(!material) return false;
    // Preserve embedded texture indices used by material paths.
    constexpr uint64_t textureBudget=64*1024*1024;
    uint64_t remaining=textureBudget;
    const unsigned textureCount=source.scene->mNumTextures;
    if(textureCount>256) return false;
    for(unsigned i=0;i<textureCount;++i) {
        const auto *texture=source.scene->mTextures[i];
        if(!texture || !texture->pcData || !texture->mWidth) return false;
        if(texture->mHeight &&
           uint64_t(texture->mWidth)*texture->mHeight>remaining/sizeof(aiTexel)) return false;
        const uint64_t bytes=texture->mHeight ?
            uint64_t(texture->mWidth)*texture->mHeight*sizeof(aiTexel) : texture->mWidth;
        if(bytes>remaining) return false;
        remaining-=bytes;
    }

    ModelState candidate;
    candidate.sourceDirectory=source.sourceDirectory;
    auto scene=std::make_unique<aiScene>();
    scene->mRootNode=new aiNode("MeshObject");
    scene->mRootNode->mMeshes=new unsigned[1]{0};
    scene->mRootNode->mNumMeshes=1;
    scene->mMeshes=new aiMesh*[1]{};
    scene->mNumMeshes=1;
    Assimp::SceneCombiner::Copy(&scene->mMeshes[0],mesh);
    scene->mMeshes[0]->mMaterialIndex=0;
    scene->mMaterials=new aiMaterial*[1]{};
    scene->mNumMaterials=1;
    Assimp::SceneCombiner::Copy(&scene->mMaterials[0],material);
    if(textureCount) {
        scene->mTextures=new aiTexture*[textureCount]{};
        scene->mNumTextures=textureCount;
        for(unsigned i=0;i<textureCount;++i)
            Assimp::SceneCombiner::Copy(&scene->mTextures[i],source.scene->mTextures[i]);
    }
    candidate.scene=scene.get();
    candidate.generated=SceneOwner(scene.release(),[](const aiScene *owned){ delete owned; });
    destination=std::move(candidate);
    return true;
}
}
CK_DLL_SFUN(model_compose_transform) {
    RETURN->v_int=0;
    const auto translation=GET_NEXT_VEC3(ARGS);
    const auto rotation=GET_NEXT_VEC4(ARGS);
    const auto scale=GET_NEXT_VEC3(ARGS);
    const auto pivot=GET_NEXT_VEC3(ARGS);
    auto output=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    const std::array<double,4> q{{rotation.x,rotation.y,rotation.z,rotation.w}};
    if(!std::all_of(q.begin(),q.end(),[](double v){ return std::isfinite(v); })) return;
    const double largest=std::max({std::abs(q[0]),std::abs(q[1]),std::abs(q[2]),std::abs(q[3])});
    if(largest==0) return;
    aiQuaternion normalized(q[3]/largest,q[0]/largest,q[1]/largest,q[2]/largest);
    normalized.Normalize();
    const auto r=normalized.GetMatrix();
    const std::array<double,3> t{{translation.x,translation.y,translation.z}};
    const std::array<double,3> s{{scale.x,scale.y,scale.z}};
    const std::array<double,3> p{{pivot.x,pivot.y,pivot.z}};
    AffineMatrix result{};
    for(size_t i=0;i<3;++i) {
        if(!coordinate(t[i]) || !coordinate(s[i]) || !coordinate(p[i])) return;
        result[4*i+3]=t[i]+p[i];
        for(size_t j=0;j<3;++j) {
            result[4*i+j]=r[i][j]*s[j];
            result[4*i+3]-=result[4*i+j]*p[j];
        }
    }
    RETURN->v_int=writeAffine(output,result,API);
}
CK_DLL_SFUN(model_multiply_transforms) {
    RETURN->v_int=0;
    auto left=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    auto right=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    auto output=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    AffineMatrix a,b,result{};
    if(!readAffine(left,a,API) || !readAffine(right,b,API)) return;
    for(size_t i=0;i<3;++i) {
        for(size_t j=0;j<4;++j)
            for(size_t k=0;k<3;++k) result[4*i+j]+=a[4*i+k]*b[4*k+j];
        result[4*i+3]+=a[4*i+3];
    }
    RETURN->v_int=writeAffine(output,result,API);
}
CK_DLL_MFUN(model3d_copy_mesh_from) {
    RETURN->v_int=0;
    auto *destination=modelState(SELF,API);
    auto *object=GET_NEXT_OBJECT(ARGS);
    auto index=GET_NEXT_INT(ARGS);
    if(!destination || !object) return;
    auto *source=modelState(object,API);
    try {
        if(source && copyStaticMesh(*destination,*source,index)) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_create_mesh) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto xyz=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto tris=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        std::vector<aiVector3D> vertices;
        std::vector<unsigned> indices;
        if(!p || !readMeshBuffers(xyz,tris,vertices,indices,API)) return;
        RETURN->v_int=makeMesh(p,vertices,indices);
    } catch(...) {}
}
CK_DLL_MFUN(model3d_create_polygon_mesh) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto xyz=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto sizes=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto corners=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!p || !sizes) return;
        const auto count=API->object->array_int_size(sizes);
        if(count<1 || count>1000000) return;
        std::vector<unsigned> faceSizes;
        faceSizes.reserve(count);
        for(t_CKINT i=0;i<count;++i) {
            const auto size=API->object->array_int_get_idx(sizes,i);
            if(size<3 || size>4096) return;
            faceSizes.push_back(static_cast<unsigned>(size));
        }
        std::vector<aiVector3D> vertices;
        std::vector<unsigned> indices;
        if(!readMeshBuffers(xyz,corners,vertices,indices,API)) return;
        RETURN->v_int=makeMesh(p,vertices,indices,&faceSizes);
    } catch(...) {}
}
CK_DLL_MFUN(model3d_create_box) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto w=GET_NEXT_FLOAT(ARGS),h=GET_NEXT_FLOAT(ARGS),d=GET_NEXT_FLOAT(ARGS);
        if(!p || !coordinate(w)||!coordinate(h)||!coordinate(d)||w<0.0001||h<0.0001||d<0.0001) return;
        ai_real x=w/2,y=h/2,z=d/2;
        std::vector<aiVector3D> vertices{{-x,-y,-z},{x,-y,-z},{x,y,-z},{-x,y,-z},
                                        {-x,-y,z},{x,-y,z},{x,y,z},{-x,y,z}};
        std::vector<unsigned> faces{0,2,1,0,3,2,4,5,6,4,6,7,0,1,5,0,5,4,
                                    3,7,6,3,6,2,0,4,7,0,7,3,1,2,6,1,6,5};
        RETURN->v_int=makeMesh(p,vertices,faces);
    } catch(...) {}
}
CK_DLL_MFUN(model3d_create_icosphere) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        const auto radius=GET_NEXT_FLOAT(ARGS);
        const auto subdivisions=GET_NEXT_INT(ARGS);
        if(!p || !coordinate(radius) || radius<0.0001 || subdivisions<0 || subdivisions>7)
            return;

        const ai_real phi=(1.0+std::sqrt(5.0))/2.0;
        std::vector<aiVector3D> directions{{-1,phi,0},{1,phi,0},{-1,-phi,0},{1,-phi,0},
            {0,-1,phi},{0,1,phi},{0,-1,-phi},{0,1,-phi},
            {phi,0,-1},{phi,0,1},{-phi,0,-1},{-phi,0,1}};
        for(auto &direction:directions) direction.Normalize();
        std::vector<unsigned> triangles{
            0,11,5, 0,5,1, 0,1,7, 0,7,10, 0,10,11,
            1,5,9, 5,11,4, 11,10,2, 10,7,6, 7,1,8,
            3,9,4, 3,4,2, 3,2,6, 3,6,8, 3,8,9,
            4,9,5, 2,4,11, 6,2,10, 8,6,7, 9,8,1};
        for(t_CKINT level=0;level<subdivisions;++level) {
            std::unordered_map<uint64_t,unsigned> midpoints;
            midpoints.reserve(triangles.size()/2);
            auto midpoint=[&](unsigned a,unsigned b) {
                const auto key=(uint64_t(std::min(a,b))<<32)|std::max(a,b);
                auto [entry,inserted]=midpoints.emplace(key,static_cast<unsigned>(directions.size()));
                if(inserted) {
                    auto direction=directions[a]+directions[b];
                    direction.Normalize();
                    directions.push_back(direction);
                }
                return entry->second;
            };
            std::vector<unsigned> next;
            next.reserve(triangles.size()*4);
            for(size_t i=0;i<triangles.size();i+=3) {
                const auto a=triangles[i],b=triangles[i+1],c=triangles[i+2];
                const auto ab=midpoint(a,b),bc=midpoint(b,c),ca=midpoint(c,a);
                next.insert(next.end(),{a,ab,ca, ab,b,bc, ca,bc,c, ab,bc,ca});
            }
            triangles.swap(next);
        }
        std::vector<aiVector3D> positions;
        positions.reserve(directions.size());
        for(const auto &direction:directions) positions.push_back(direction*static_cast<ai_real>(radius));
        auto normals=std::make_unique<aiVector3D[]>(directions.size());
        std::copy(directions.begin(),directions.end(),normals.get());
        if(!makeMesh(p,positions,triangles)) return;
        p->generated->mMeshes[0]->mNormals=normals.release();
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_mesh_vertices) {
    auto *m=meshAt(modelState(SELF,API),GET_NEXT_INT(ARGS));
    RETURN->v_int=m?static_cast<t_CKINT>(m->mNumVertices):-1;
}
CK_DLL_MFUN(model3d_faces) {
    auto *m=meshAt(modelState(SELF,API),GET_NEXT_INT(ARGS));
    RETURN->v_int=m?static_cast<t_CKINT>(m->mNumFaces):-1;
}
CK_DLL_MFUN(model3d_triangulated_faces) {
    RETURN->v_int=triangulatedFaceCount(meshAt(modelState(SELF,API),GET_NEXT_INT(ARGS)));
}
template<bool readOption>
void exportTriangulatedIndices(Chuck_Object *SELF,void *ARGS,Chuck_DL_Return *RETURN,CK_DL_API API) {
    RETURN->v_int=0;
    try {
        const auto *mesh=meshAt(modelState(SELF,API),GET_NEXT_INT(ARGS));
        auto output=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        const bool allowWarpedQuads=readOption && GET_NEXT_INT(ARGS)!=0;
        const auto count=triangulatedFaceCount(mesh);
        if(count<0 || !output || API->object->array_int_size(output)!=3*count) return;
        std::vector<unsigned> triangles;
        if(!triangleBuffers(*mesh,count,triangles,allowWarpedQuads)) return;
        for(size_t i=0;i<triangles.size();++i)
            API->object->array_int_set_idx(output,i,triangles[i]);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_export_triangulated_indices) {
    exportTriangulatedIndices<false>(SELF,ARGS,RETURN,API);
}
CK_DLL_MFUN(model3d_export_triangulated_indices_option) {
    exportTriangulatedIndices<true>(SELF,ARGS,RETURN,API);
}
CK_DLL_MFUN(model3d_edges) {
    RETURN->v_int=-1;
    try {
        const auto *mesh=meshAt(modelState(SELF,API),GET_NEXT_INT(ARGS));
        std::vector<MeshEdge> edges;
        if(collectMeshEdges(mesh,edges)) RETURN->v_int=edges.size();
    } catch(...) {}
}
CK_DLL_MFUN(model3d_export_edges) {
    RETURN->v_int=0;
    try {
        const auto *mesh=meshAt(modelState(SELF,API),GET_NEXT_INT(ARGS));
        auto output=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!output) return;
        std::vector<MeshEdge> edges;
        if(!collectMeshEdges(mesh,edges) || API->object->array_int_size(output)!=2*edges.size())
            return;
        for(size_t i=0;i<edges.size();++i) {
            API->object->array_int_set_idx(output,2*i,edges[i][0]);
            API->object->array_int_set_idx(output,2*i+1,edges[i][1]);
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_vertex) {
    auto *p=modelState(SELF,API);
    auto mesh=GET_NEXT_INT(ARGS),index=GET_NEXT_INT(ARGS),axis=GET_NEXT_INT(ARGS);
    auto *m=meshAt(p,mesh);
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(!m || index<0 || static_cast<uint64_t>(index)>=m->mNumVertices || axis<0 || axis>2) return;
    const auto &v=m->mVertices[index];
    RETURN->v_float=axis==0?v.x:axis==1?v.y:v.z;
}
CK_DLL_MFUN(model3d_face_size) {
    auto *p=modelState(SELF,API);
    auto mesh=GET_NEXT_INT(ARGS),face=GET_NEXT_INT(ARGS);
    auto *m=meshAt(p,mesh);
    RETURN->v_int=-1;
    if(m && face>=0 && static_cast<uint64_t>(face)<m->mNumFaces)
        RETURN->v_int=m->mFaces[face].mNumIndices;
}
CK_DLL_MFUN(model3d_face_index) {
    auto *p=modelState(SELF,API);
    auto mesh=GET_NEXT_INT(ARGS),face=GET_NEXT_INT(ARGS),index=GET_NEXT_INT(ARGS);
    auto *m=meshAt(p,mesh);
    RETURN->v_int=-1;
    if(m && face>=0 && static_cast<uint64_t>(face)<m->mNumFaces &&
       index>=0 && static_cast<uint64_t>(index)<m->mFaces[face].mNumIndices)
        RETURN->v_int=m->mFaces[face].mIndices[index];
}
CK_DLL_MFUN(model3d_set_vertex) {
    RETURN->v_int=0;
    auto *p=modelState(SELF,API);
    auto index=GET_NEXT_INT(ARGS);
    auto x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS),z=GET_NEXT_FLOAT(ARGS);
    if(!p || !p->generated || index<0 || static_cast<uint64_t>(index)>=p->generated->mMeshes[0]->mNumVertices ||
       !coordinate(x)||!coordinate(y)||!coordinate(z)) return;
    auto *mesh=p->generated->mMeshes[0];
    mesh->mVertices[index]=aiVector3D(x,y,z);
    delete[] mesh->mNormals; mesh->mNormals=nullptr;
    delete[] mesh->mTangents; mesh->mTangents=nullptr;
    delete[] mesh->mBitangents; mesh->mBitangents=nullptr;
    RETURN->v_int=1;
}
CK_DLL_MFUN(model3d_export_vertices) {
    RETURN->v_int=0;
    auto *p=modelState(SELF,API); auto index=GET_NEXT_INT(ARGS);
    auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    auto *m=meshAt(p,index);
    if(!m || !a || API->object->array_float_size(a)!=static_cast<int64_t>(m->mNumVertices)*3) return;
    for(unsigned i=0;i<m->mNumVertices;++i) {
        auto &v=m->mVertices[i];
        API->object->array_float_set_idx(a,static_cast<int64_t>(i)*3,v.x);
        API->object->array_float_set_idx(a,static_cast<int64_t>(i)*3+1,v.y);
        API->object->array_float_set_idx(a,static_cast<int64_t>(i)*3+2,v.z);
    }
    RETURN->v_int=1;
}
CK_DLL_MFUN(model3d_export_triangles) {
    RETURN->v_int=0;
    auto *p=modelState(SELF,API); auto index=GET_NEXT_INT(ARGS);
    auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
    auto *m=meshAt(p,index);
    if(!m || !a || API->object->array_int_size(a)!=static_cast<int64_t>(m->mNumFaces)*3) return;
    for(unsigned i=0;i<m->mNumFaces;++i) if(m->mFaces[i].mNumIndices!=3) return;
    for(unsigned i=0;i<m->mNumFaces;++i)
        for(int j=0;j<3;++j) API->object->array_int_set_idx(a,static_cast<int64_t>(i)*3+j,m->mFaces[i].mIndices[j]);
    RETURN->v_int=1;
}


namespace {
aiMesh *editableMesh(ModelState *p,t_CKINT index) {
    return p && p->generated && index>=0 && static_cast<uint64_t>(index)<p->generated->mNumMeshes
        ?p->generated->mMeshes[index]:nullptr;
}
void invalidateNormals(aiMesh *m) {
    delete[] m->mNormals; m->mNormals=nullptr;
    delete[] m->mTangents; m->mTangents=nullptr;
    delete[] m->mBitangents; m->mBitangents=nullptr;
}
template<class T>
std::unique_ptr<T[]> duplicateVertexData(const T *data,unsigned count,
                                         const std::vector<unsigned> &sources) {
    if(!data) return {};
    auto next=std::make_unique<T[]>(count+sources.size());
    std::copy_n(data,count,next.get());
    for(size_t i=0;i<sources.size();++i) next[count+i]=data[sources[i]];
    return next;
}
template<class T>
void replaceVertexData(T *&data,std::unique_ptr<T[]> next) {
    delete[] data;
    data=next.release();
}
}
template<bool Mirror,bool Placements=false>
void repeatStaticMesh(Chuck_Object *SELF,void *ARGS,Chuck_DL_Return *RETURN,CK_DL_API API) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS);
        if(!destination || !source) return;
        const auto *mesh=meshAt(source,index);
        if(!mesh || !mesh->mVertices || !mesh->mFaces || !mesh->mNumVertices || !mesh->mNumFaces) return;
        t_CKINT count=2,axis=0;
        double plane=0;
        t_CKVEC3 step{};
        Chuck_DL_Api::ArrayVec3 locations=nullptr;
        if constexpr(Mirror) {
            axis=GET_NEXT_INT(ARGS);
            plane=GET_NEXT_FLOAT(ARGS);
            if(axis<0 || axis>2 || !coordinate(plane)) return;
        } else if constexpr(Placements) {
            locations=reinterpret_cast<Chuck_DL_Api::ArrayVec3>(GET_NEXT_OBJECT(ARGS));
            if(!locations) return;
            count=API->object->array_vec3_size(locations);
            if(count<1) return;
        } else {
            count=GET_NEXT_INT(ARGS);
            step=GET_NEXT_VEC3(ARGS);
            if(count<1 || !coordinate(step.x) || !coordinate(step.y) || !coordinate(step.z)) return;
        }
        if(count>1000000/mesh->mNumVertices || count>1000000/mesh->mNumFaces) return;
        size_t corners=0;
        for(unsigned f=0;f<mesh->mNumFaces;++f) {
            const auto &face=mesh->mFaces[f];
            if(!face.mIndices || face.mNumIndices<3 || face.mNumIndices>4096) return;
            corners+=face.mNumIndices;
            if(corners>3000000/static_cast<size_t>(count)) return;
            for(unsigned j=0;j<face.mNumIndices;++j)
                if(face.mIndices[j]>=mesh->mNumVertices) return;
        }

        ModelState candidate;
        if(!copyStaticMesh(candidate,*source,index,true)) return;
        auto *copy=candidate.generated->mMeshes[0];
        const auto width=copy->mNumVertices,faceCount=copy->mNumFaces;
        std::vector<unsigned> sources;
        sources.reserve((count-1)*width);
        for(t_CKINT item=1;item<count;++item)
            for(unsigned i=0;i<width;++i) sources.push_back(i);
        auto positions=duplicateVertexData(copy->mVertices,width,sources);
        auto faces=std::make_unique<aiFace[]>(count*faceCount);
        for(t_CKINT item=0;item<count;++item) {
            t_CKVEC3 offset{};
            if constexpr(Placements) {
                offset=API->object->array_vec3_get_idx(locations,item);
                if(!coordinate(offset.x) || !coordinate(offset.y) || !coordinate(offset.z)) return;
            } else {
                offset.x=item*step.x;
                offset.y=item*step.y;
                offset.z=item*step.z;
            }
            for(unsigned i=0;i<width;++i) {
                const auto vertex=copy->mVertices[i];
                double xyz[]{vertex.x+offset.x,vertex.y+offset.y,vertex.z+offset.z};
                if constexpr(Mirror) {
                    if(item) xyz[axis]=2*plane-xyz[axis];
                }
                if(!coordinate(xyz[0]) || !coordinate(xyz[1]) || !coordinate(xyz[2])) return;
                positions[item*width+i]=aiVector3D(xyz[0],xyz[1],xyz[2]);
            }
            for(unsigned f=0;f<faceCount;++f) {
                const auto &face=copy->mFaces[f];
                auto &next=faces[item*faceCount+f];
                next.mNumIndices=face.mNumIndices;
                next.mIndices=new unsigned[next.mNumIndices];
                for(unsigned j=0;j<next.mNumIndices;++j)
                    next.mIndices[j]=face.mIndices[j]+item*width;
                if constexpr(Mirror) {
                    if(item) std::reverse(next.mIndices+1,next.mIndices+next.mNumIndices);
                }
            }
        }
        for(auto **attribute:{&copy->mNormals,&copy->mTangents,&copy->mBitangents}) {
            auto next=duplicateVertexData(*attribute,width,sources);
            if constexpr(Mirror) {
                if(next)
                    for(unsigned i=width;i<2*width;++i) next[i][axis]=-next[i][axis];
            }
            replaceVertexData(*attribute,std::move(next));
        }
        for(auto &uv:copy->mTextureCoords)
            replaceVertexData(uv,duplicateVertexData(uv,width,sources));
        for(auto &colors:copy->mColors)
            replaceVertexData(colors,duplicateVertexData(colors,width,sources));
        replaceVertexData(copy->mVertices,std::move(positions));
        replaceVertexData(copy->mFaces,std::move(faces));
        copy->mNumVertices=count*width;
        copy->mNumFaces=count*faceCount;
        *destination=std::move(candidate);
        RETURN->v_int=1;
    } catch(...) {}
}

CK_DLL_MFUN(model3d_array_mesh_from) {
    repeatStaticMesh<false>(SELF,ARGS,RETURN,API);
}
CK_DLL_MFUN(model3d_mirror_mesh_from) {
    repeatStaticMesh<true>(SELF,ARGS,RETURN,API);
}
CK_DLL_MFUN(model3d_place_mesh_from) {
    repeatStaticMesh<false,true>(SELF,ARGS,RETURN,API);
}

CK_DLL_MFUN(model3d_add_mesh) {
    RETURN->v_int=-1;
    try {
        auto *p=modelState(SELF,API);
        auto xyz=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto tris=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!p||!p->generated||!xyz||!tris||p->generated->mNumMeshes>=256) return;
        auto n=API->object->array_float_size(xyz),k=API->object->array_int_size(tris);
        if(n<9||n>3000000||n%3||k<3||k>3000000||k%3) return;
        auto *scene=p->generated.get();
        uint64_t nv=n/3,nf=k/3;
        for(unsigned i=0;i<scene->mNumMeshes;++i) {
            nv+=scene->mMeshes[i]->mNumVertices; nf+=scene->mMeshes[i]->mNumFaces;
        }
        if(nv>1000000||nf>1000000) return;
        std::vector<aiVector3D> vertices; std::vector<unsigned> indices;
        vertices.reserve(n/3); indices.reserve(k);
        for(t_CKINT i=0;i<n;i+=3) {
            double x=API->object->array_float_get_idx(xyz,i),y=API->object->array_float_get_idx(xyz,i+1),
                   z=API->object->array_float_get_idx(xyz,i+2);
            if(!coordinate(x)||!coordinate(y)||!coordinate(z)) return;
            vertices.emplace_back(x,y,z);
        }
        for(t_CKINT i=0;i<k;++i) {
            auto v=API->object->array_int_get_idx(tris,i);
            if(v<0||v>=n/3) return;
            indices.push_back(static_cast<unsigned>(v));
        }
        ModelState candidate;
        if(!makeMesh(&candidate,vertices,indices)) return;
        unsigned count=scene->mNumMeshes;
        auto meshes=std::make_unique<aiMesh*[]>(count+1);
        auto refs=std::make_unique<unsigned[]>(count+1);
        for(unsigned i=0;i<count;++i) { meshes[i]=scene->mMeshes[i]; refs[i]=i; }
        auto *added=candidate.generated->mMeshes[0];
        added->mName=aiString(std::string("Mesh_")+std::to_string(count));
        meshes[count]=added; refs[count]=count;
        candidate.generated->mMeshes[0]=nullptr;
        delete[] scene->mMeshes; delete[] scene->mRootNode->mMeshes;
        scene->mMeshes=meshes.release(); scene->mNumMeshes=count+1;
        scene->mRootNode->mMeshes=refs.release(); scene->mRootNode->mNumMeshes=count+1;
        RETURN->v_int=count;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_set_mesh_vertex) {
    RETURN->v_int=0;
    auto *p=modelState(SELF,API);
    auto mesh=GET_NEXT_INT(ARGS),index=GET_NEXT_INT(ARGS);
    auto x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS),z=GET_NEXT_FLOAT(ARGS);
    auto *m=editableMesh(p,mesh);
    if(!m||index<0||static_cast<uint64_t>(index)>=m->mNumVertices||
       !coordinate(x)||!coordinate(y)||!coordinate(z)) return;
    m->mVertices[index]=aiVector3D(x,y,z); invalidateNormals(m);
    RETURN->v_int=1;
}
CK_DLL_MFUN(model3d_set_face_indices) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        const auto mesh=GET_NEXT_INT(ARGS);
        const auto index=GET_NEXT_INT(ARGS);
        auto input=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto *m=editableMesh(p,mesh);
        if(!m || !input || index<0 || static_cast<uint64_t>(index)>=m->mNumFaces) return;
        const auto count=API->object->array_int_size(input);
        if(count<3 || count>4096) return;
        unsigned primitiveTypes=0;
        size_t total=0;
        for(unsigned i=0;i<m->mNumFaces;++i) {
            const auto size=i==index ? static_cast<unsigned>(count) : m->mFaces[i].mNumIndices;
            total+=size;
            if(total>3000000) return;
            primitiveTypes|=size==3 ? aiPrimitiveType_TRIANGLE : aiPrimitiveType_POLYGON;
        }
        auto next=std::make_unique<unsigned[]>(count);
        std::unordered_set<unsigned> seen;
        seen.reserve(count);
        for(t_CKINT i=0;i<count;++i) {
            const auto vertex=API->object->array_int_get_idx(input,i);
            if(vertex<0 || static_cast<uint64_t>(vertex)>=m->mNumVertices ||
               !seen.emplace(static_cast<unsigned>(vertex)).second) return;
            next[i]=static_cast<unsigned>(vertex);
        }
        auto &face=m->mFaces[index];
        delete[] face.mIndices;
        face.mIndices=next.release();
        face.mNumIndices=static_cast<unsigned>(count);
        m->mPrimitiveTypes=primitiveTypes;
        invalidateNormals(m);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_fill_face) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        const auto mesh=GET_NEXT_INT(ARGS);
        auto input=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto *m=editableMesh(p,mesh);
        if(!m || !input || m->mNumFaces>=1000000) return;
        const auto count=API->object->array_int_size(input);
        if(count<3 || count>4096) return;
        size_t total=count;
        for(unsigned i=0;i<m->mNumFaces;++i) total+=m->mFaces[i].mNumIndices;
        if(total>3000000) return;

        aiFace face;
        face.mIndices=new unsigned[count];
        face.mNumIndices=static_cast<unsigned>(count);
        std::unordered_set<unsigned> seen;
        seen.reserve(count);
        for(t_CKINT i=0;i<count;++i) {
            const auto vertex=API->object->array_int_get_idx(input,i);
            if(vertex<0 || static_cast<uint64_t>(vertex)>=m->mNumVertices ||
               !seen.emplace(static_cast<unsigned>(vertex)).second) return;
            face.mIndices[i]=static_cast<unsigned>(vertex);
        }
        std::vector<unsigned> triangles;
        size_t budget=20000000;
        if(!triangulatePolygon(*m,face,triangles,budget)) return;

        auto faces=std::make_unique<aiFace[]>(m->mNumFaces+1);
        for(unsigned i=0;i<m->mNumFaces;++i) {
            std::swap(faces[i].mIndices,m->mFaces[i].mIndices);
            faces[i].mNumIndices=m->mFaces[i].mNumIndices;
        }
        std::swap(faces[m->mNumFaces].mIndices,face.mIndices);
        faces[m->mNumFaces].mNumIndices=face.mNumIndices;
        delete[] m->mFaces;
        m->mFaces=faces.release();
        ++m->mNumFaces;
        m->mPrimitiveTypes|=count==3 ? aiPrimitiveType_TRIANGLE : aiPrimitiveType_POLYGON;
        invalidateNormals(m);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_duplicate_faces) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        const auto mesh=GET_NEXT_INT(ARGS);
        auto input=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto *m=editableMesh(p,mesh);
        if(!m || !input || m->mNumAnimMeshes) return;
        const auto count=API->object->array_int_size(input);
        if(count<1 || static_cast<uint64_t>(count)>m->mNumFaces ||
           m->mNumFaces+static_cast<uint64_t>(count)>1000000) return;

        size_t corners=0;
        for(unsigned i=0;i<m->mNumFaces;++i) corners+=m->mFaces[i].mNumIndices;
        std::vector<bool> selected(m->mNumFaces);
        std::vector<int> remap(m->mNumVertices,-1);
        std::vector<unsigned> sources;
        auto faces=std::make_unique<aiFace[]>(m->mNumFaces+count);
        for(t_CKINT i=0;i<count;++i) {
            const auto index=API->object->array_int_get_idx(input,i);
            if(index<0 || static_cast<uint64_t>(index)>=m->mNumFaces || selected[index]) return;
            selected[index]=true;
            const auto &source=m->mFaces[index];
            corners+=source.mNumIndices;
            if(corners>3000000) return;
            auto &face=faces[m->mNumFaces+i];
            face.mIndices=new unsigned[source.mNumIndices];
            face.mNumIndices=source.mNumIndices;
            for(unsigned j=0;j<source.mNumIndices;++j) {
                const auto vertex=source.mIndices[j];
                if(vertex>=m->mNumVertices) return;
                if(remap[vertex]<0) {
                    if(m->mNumVertices+sources.size()>=1000000) return;
                    remap[vertex]=static_cast<int>(m->mNumVertices+sources.size());
                    sources.push_back(vertex);
                }
                face.mIndices[j]=static_cast<unsigned>(remap[vertex]);
            }
        }
        size_t sceneVertices=sources.size();
        size_t sceneFaces=count;
        for(unsigned i=0;i<p->generated->mNumMeshes;++i) {
            sceneVertices+=p->generated->mMeshes[i]->mNumVertices;
            sceneFaces+=p->generated->mMeshes[i]->mNumFaces;
        }
        if(sceneVertices>1000000 || sceneFaces>1000000) return;
        const auto vertices=m->mNumVertices;
        auto positions=duplicateVertexData(m->mVertices,vertices,sources);
        auto normals=duplicateVertexData(m->mNormals,vertices,sources);
        auto tangents=duplicateVertexData(m->mTangents,vertices,sources);
        auto bitangents=duplicateVertexData(m->mBitangents,vertices,sources);
        std::array<std::unique_ptr<aiVector3D[]>,AI_MAX_NUMBER_OF_TEXTURECOORDS> uv;
        std::array<std::unique_ptr<aiColor4D[]>,AI_MAX_NUMBER_OF_COLOR_SETS> colors;
        for(size_t i=0;i<uv.size();++i)
            uv[i]=duplicateVertexData(m->mTextureCoords[i],vertices,sources);
        for(size_t i=0;i<colors.size();++i)
            colors[i]=duplicateVertexData(m->mColors[i],vertices,sources);
        std::vector<std::vector<aiVertexWeight>> weights(m->mNumBones);
        std::vector<std::unique_ptr<aiVertexWeight[]>> boneData(m->mNumBones);
        for(unsigned i=0;i<m->mNumBones;++i) {
            const auto *bone=m->mBones[i];
            auto &extra=weights[i];
            for(unsigned j=0;j<bone->mNumWeights;++j) {
                const auto &weight=bone->mWeights[j];
                if(weight.mVertexId>=vertices) return;
                const auto copy=remap[weight.mVertexId];
                if(copy>=0) extra.emplace_back(static_cast<unsigned>(copy),weight.mWeight);
            }
            if(extra.empty()) continue;
            boneData[i]=std::make_unique<aiVertexWeight[]>(bone->mNumWeights+extra.size());
            std::copy_n(bone->mWeights,bone->mNumWeights,boneData[i].get());
            std::copy(extra.begin(),extra.end(),boneData[i].get()+bone->mNumWeights);
        }

        for(unsigned i=0;i<m->mNumFaces;++i) {
            std::swap(faces[i].mIndices,m->mFaces[i].mIndices);
            faces[i].mNumIndices=m->mFaces[i].mNumIndices;
        }
        delete[] m->mFaces;
        m->mFaces=faces.release();
        m->mNumFaces+=static_cast<unsigned>(count);
        replaceVertexData(m->mVertices,std::move(positions));
        replaceVertexData(m->mNormals,std::move(normals));
        replaceVertexData(m->mTangents,std::move(tangents));
        replaceVertexData(m->mBitangents,std::move(bitangents));
        for(size_t i=0;i<uv.size();++i)
            replaceVertexData(m->mTextureCoords[i],std::move(uv[i]));
        for(size_t i=0;i<colors.size();++i)
            replaceVertexData(m->mColors[i],std::move(colors[i]));
        for(unsigned i=0;i<m->mNumBones;++i) {
            if(!boneData[i]) continue;
            replaceVertexData(m->mBones[i]->mWeights,std::move(boneData[i]));
            m->mBones[i]->mNumWeights+=static_cast<unsigned>(weights[i].size());
        }
        m->mNumVertices+=static_cast<unsigned>(sources.size());
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_connect_face_vertices) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        const auto mesh=GET_NEXT_INT(ARGS);
        const auto index=GET_NEXT_INT(ARGS);
        const auto startVertex=GET_NEXT_INT(ARGS);
        const auto endVertex=GET_NEXT_INT(ARGS);
        auto *m=editableMesh(p,mesh);
        if(!m || index<0 || static_cast<uint64_t>(index)>=m->mNumFaces ||
           startVertex<0 || endVertex<0 || startVertex==endVertex ||
           static_cast<uint64_t>(startVertex)>=m->mNumVertices ||
           static_cast<uint64_t>(endVertex)>=m->mNumVertices) return;
        size_t sceneFaces=0;
        for(unsigned i=0;i<p->generated->mNumMeshes;++i)
            sceneFaces+=p->generated->mMeshes[i]->mNumFaces;
        if(sceneFaces>=1000000) return;
        const auto &source=m->mFaces[index];
        const auto count=source.mNumIndices;
        if(count<4 || count>4096) return;

        size_t corners=2;
        for(unsigned i=0;i<m->mNumFaces;++i) corners+=m->mFaces[i].mNumIndices;
        if(corners>3000000) return;
        unsigned start=count,end=count;
        for(unsigned i=0;i<count;++i) {
            const auto vertex=source.mIndices[i];
            if(vertex>=m->mNumVertices) return;
            if(vertex==startVertex) start=i;
            if(vertex==endVertex) end=i;
        }
        if(start==count || end==count) return;
        const auto distance=(end+count-start)%count;
        if(distance<2 || distance>count-2) return;

        aiFace split[2];
        split[0].mNumIndices=distance+1;
        split[1].mNumIndices=count-distance+1;
        for(unsigned part=0;part<2;++part) {
            auto &face=split[part];
            face.mIndices=new unsigned[face.mNumIndices];
            const auto offset=part==0 ? start : end;
            for(unsigned i=0;i<face.mNumIndices;++i)
                face.mIndices[i]=source.mIndices[(offset+i)%count];
        }
        size_t budget=20000000;
        std::vector<unsigned> triangles;
        const auto firstTriangleNormal=[m](const std::vector<unsigned> &indices) {
            using Point=aiVector3t<double>;
            const auto point=[m](unsigned i) {
                const auto &v=m->mVertices[i];
                return Point(v.x,v.y,v.z);
            };
            const auto base=point(indices[0]);
            return (point(indices[1])-base)^(point(indices[2])-base);
        };
        if(!triangulatePolygon(*m,source,triangles,budget)) return;
        const auto normal=firstTriangleNormal(triangles);
        for(const auto &face:split) {
            triangles.clear();
            if(!triangulatePolygon(*m,face,triangles,budget) ||
               firstTriangleNormal(triangles)*normal<=0) return;
        }

        auto faces=std::make_unique<aiFace[]>(m->mNumFaces+1);
        unsigned primitiveTypes=0;
        for(unsigned i=0;i<m->mNumFaces+1;++i) {
            auto &face=i==index ? split[0] : (i==m->mNumFaces ? split[1] : m->mFaces[i]);
            std::swap(faces[i].mIndices,face.mIndices);
            faces[i].mNumIndices=face.mNumIndices;
            primitiveTypes|=face.mNumIndices==3 ? aiPrimitiveType_TRIANGLE : aiPrimitiveType_POLYGON;
        }
        delete[] m->mFaces;
        m->mFaces=faces.release();
        ++m->mNumFaces;
        m->mPrimitiveTypes=primitiveTypes;
        // The new faces partition the same planar surface and use the same vertices.
        RETURN->v_int=1;
    } catch(...) {}
}
namespace {
bool extendFace(ModelState *p,t_CKINT mesh,t_CKINT index,
                const aiVector3t<double> &offset,double inset) {
    using Point=aiVector3t<double>;
    auto *m=editableMesh(p,mesh);
    if(!m || m->mNumBones || m->mNumAnimMeshes || index<0 ||
       static_cast<uint64_t>(index)>=m->mNumFaces) return false;
    const auto &source=m->mFaces[index];
    const auto count=source.mNumIndices;
    if(count<3 || count>4096) return false;
    size_t sceneVertices=count,sceneFaces=count,corners=4*count;
    for(unsigned i=0;i<p->generated->mNumMeshes;++i) {
        sceneVertices+=p->generated->mMeshes[i]->mNumVertices;
        sceneFaces+=p->generated->mMeshes[i]->mNumFaces;
    }
    for(unsigned i=0;i<m->mNumFaces;++i) corners+=m->mFaces[i].mNumIndices;
    if(sceneVertices>1000000 || sceneFaces>1000000 || corners>3000000) return false;

    size_t budget=20000000;
    std::vector<unsigned> triangles;
    if(!triangulatePolygon(*m,source,triangles,budget)) return false;
    const auto vertex=[m](unsigned i) {
        const auto &v=m->mVertices[i];
        return Point(v.x,v.y,v.z);
    };
    const auto origin=vertex(triangles[0]);
    auto normal=(vertex(triangles[1])-origin)^(vertex(triangles[2])-origin);
    normal/=std::hypot(normal.x,normal.y,normal.z);
    if(inset==0 && std::abs(normal*offset)<=polygonEpsilon*
                    std::hypot(offset.x,offset.y,offset.z)) return false;
    std::vector<unsigned> sources(source.mIndices,source.mIndices+count);
    const auto vertices=m->mNumVertices;
    std::vector<Point> inward;
    if(inset>0) {
        inward.reserve(count);
        for(unsigned i=0;i<count;++i) {
            auto edge=vertex(sources[(i+1)%count])-vertex(sources[i]);
            edge/=std::hypot(edge.x,edge.y,edge.z);
            inward.push_back(normal^edge);
        }
    }
    auto positions=duplicateVertexData(m->mVertices,vertices,sources);
    for(unsigned i=0;i<count;++i) {
        auto next=vertex(sources[i])+offset;
        if(inset>0) {
            const auto &before=inward[(i+count-1)%count];
            const auto &after=inward[i];
            const double alignment=1+before*after;
            if(alignment<=polygonEpsilon || (before^after)*normal<=polygonEpsilon) return false;
            next+=(before+after)*(inset/alignment);
        }
        if(!coordinate(next.x) || !coordinate(next.y) || !coordinate(next.z)) return false;
        positions[vertices+i]=aiVector3D(next.x,next.y,next.z);
    }
    if(inset>0) {
        for(unsigned i=0;i<count;++i) {
            const auto j=(i+1)%count;
            const auto original=m->mVertices[sources[j]]-m->mVertices[sources[i]];
            const auto inner=positions[vertices+j]-positions[vertices+i];
            if(original*inner<=0) return false;
        }
    }
    auto faces=std::make_unique<aiFace[]>(m->mNumFaces+count);
    auto &cap=faces[index];
    cap.mIndices=new unsigned[count];
    cap.mNumIndices=count;
    for(unsigned i=0;i<count;++i) {
        const auto j=(i+1)%count;
        cap.mIndices[i]=vertices+i;
        auto &side=faces[m->mNumFaces+i];
        side.mIndices=new unsigned[4]{sources[i],sources[j],vertices+j,vertices+i};
        side.mNumIndices=4;
    }
    aiMesh geometry;
    geometry.mVertices=positions.release();
    geometry.mNumVertices=vertices+count;
    triangles.clear();
    if(!triangulatePolygon(geometry,cap,triangles,budget)) return false;
    for(unsigned i=0;i<count;++i) {
        triangles.clear();
        if(!triangulatePolygon(geometry,faces[m->mNumFaces+i],triangles,budget)) return false;
    }
    std::array<std::unique_ptr<aiVector3D[]>,AI_MAX_NUMBER_OF_TEXTURECOORDS> uv;
    std::array<std::unique_ptr<aiColor4D[]>,AI_MAX_NUMBER_OF_COLOR_SETS> colors;
    for(size_t i=0;i<uv.size();++i)
        uv[i]=duplicateVertexData(m->mTextureCoords[i],vertices,sources);
    for(size_t i=0;i<colors.size();++i)
        colors[i]=duplicateVertexData(m->mColors[i],vertices,sources);
    for(unsigned i=0;i<m->mNumFaces;++i) {
        if(i==index) continue;
        std::swap(faces[i].mIndices,m->mFaces[i].mIndices);
        faces[i].mNumIndices=m->mFaces[i].mNumIndices;
    }
    delete[] m->mFaces;
    m->mFaces=faces.release();
    m->mNumFaces+=count;
    m->mPrimitiveTypes|=aiPrimitiveType_POLYGON;
    std::swap(geometry.mVertices,m->mVertices);
    m->mNumVertices=vertices+count;
    for(size_t i=0;i<uv.size();++i)
        replaceVertexData(m->mTextureCoords[i],std::move(uv[i]));
    for(size_t i=0;i<colors.size();++i)
        replaceVertexData(m->mColors[i],std::move(colors[i]));
    invalidateNormals(m);
    return true;
}
}
CK_DLL_MFUN(model3d_extrude_face) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        const auto mesh=GET_NEXT_INT(ARGS);
        const auto face=GET_NEXT_INT(ARGS);
        const auto offset=GET_NEXT_VEC3(ARGS);
        if(!coordinate(offset.x) || !coordinate(offset.y) || !coordinate(offset.z)) return;
        RETURN->v_int=extendFace(p,mesh,face,{offset.x,offset.y,offset.z},0);
    } catch(...) {}
}
CK_DLL_MFUN(model3d_inset_face) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        const auto mesh=GET_NEXT_INT(ARGS);
        const auto face=GET_NEXT_INT(ARGS);
        const auto distance=GET_NEXT_FLOAT(ARGS);
        if(!coordinate(distance) || distance<=0) return;
        RETURN->v_int=extendFace(p,mesh,face,{},distance);
    } catch(...) {}
}
CK_DLL_MFUN(model3d_bridge_loops) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        const auto mesh=GET_NEXT_INT(ARGS);
        auto first=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto last=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto *m=editableMesh(p,mesh);
        if(!m || !first || !last) return;
        const auto count=API->object->array_int_size(first);
        if(count<3 || count>4096 || API->object->array_int_size(last)!=count) return;
        size_t sceneFaces=count,corners=4*count;
        for(unsigned i=0;i<p->generated->mNumMeshes;++i)
            sceneFaces+=p->generated->mMeshes[i]->mNumFaces;
        for(unsigned i=0;i<m->mNumFaces;++i) corners+=m->mFaces[i].mNumIndices;
        if(sceneFaces>1000000 || corners>3000000) return;

        std::vector<unsigned> loops[2];
        std::unordered_set<unsigned> seen;
        const Chuck_DL_Api::ArrayInt inputs[]{first,last};
        for(unsigned ring=0;ring<2;++ring) {
            for(t_CKINT i=0;i<count;++i) {
                const auto index=API->object->array_int_get_idx(inputs[ring],i);
                if(index<0 || static_cast<uint64_t>(index)>=m->mNumVertices ||
                   !seen.emplace(static_cast<unsigned>(index)).second) return;
                loops[ring].push_back(static_cast<unsigned>(index));
            }
        }
        const auto &a=loops[0];
        const auto &b=loops[1];
        const auto key=[](unsigned from,unsigned to) {
            return (uint64_t(std::min(from,to))<<32)|std::max(from,to);
        };
        struct EdgeUse { unsigned count=0; bool forward=false; };
        std::unordered_map<uint64_t,EdgeUse> edges;
        for(t_CKINT i=0;i<count;++i) {
            const auto j=(i+1)%count;
            edges.try_emplace(key(a[i],a[j]));
            edges.try_emplace(key(b[i],b[j]));
            edges.try_emplace(key(a[i],b[i]));
        }
        for(unsigned i=0;i<m->mNumFaces;++i) {
            const auto &face=m->mFaces[i];
            for(unsigned j=0;j<face.mNumIndices;++j) {
                const auto from=face.mIndices[j],to=face.mIndices[(j+1)%face.mNumIndices];
                auto use=edges.find(key(from,to));
                if(use==edges.end()) continue;
                ++use->second.count;
                use->second.forward=from<to;
            }
        }
        const bool reverse=edges.at(key(a[0],a[1])).forward==(a[0]<a[1]);
        auto faces=std::make_unique<aiFace[]>(m->mNumFaces+count);
        size_t budget=20000000;
        std::vector<unsigned> triangles;
        for(t_CKINT i=0;i<count;++i) {
            const auto j=(i+1)%count;
            const auto &edgeA=edges.at(key(a[i],a[j]));
            const auto &edgeB=edges.at(key(b[i],b[j]));
            if(edgeA.count!=1 || edgeB.count!=1 || edges.at(key(a[i],b[i])).count ||
               (edgeA.forward==(a[i]<a[j]))!=reverse ||
               (edgeB.forward==(b[i]<b[j]))==reverse) return;
            auto &face=faces[m->mNumFaces+i];
            face.mIndices=new unsigned[4]{a[i],a[j],b[j],b[i]};
            face.mNumIndices=4;
            if(reverse) std::reverse(face.mIndices,face.mIndices+4);
            triangles.clear();
            if(!triangulatePolygon(*m,face,triangles,budget)) return;
        }
        for(unsigned i=0;i<m->mNumFaces;++i) {
            std::swap(faces[i].mIndices,m->mFaces[i].mIndices);
            faces[i].mNumIndices=m->mFaces[i].mNumIndices;
        }
        delete[] m->mFaces;
        m->mFaces=faces.release();
        m->mNumFaces+=static_cast<unsigned>(count);
        m->mPrimitiveTypes|=aiPrimitiveType_POLYGON;
        invalidateNormals(m);
        RETURN->v_int=1;
    } catch(...) {}
}
namespace {
template<class T>
std::unique_ptr<T[]> subdivideVertexData(const T *data,unsigned count,
                                         const std::vector<MeshEdge> &edges) {
    if(!data) return {};
    auto next=std::make_unique<T[]>(count+edges.size());
    std::copy_n(data,count,next.get());
    for(size_t i=0;i<edges.size();++i)
        next[count+i]=data[edges[i][0]]*0.5f+data[edges[i][1]]*0.5f;
    return next;
}
struct LocalRefinement {
    aiVector3t<double> center;
    double radius,edgeLength;
};

bool rewriteTriangles(ModelState *p,t_CKINT mesh,bool subdivide,
                      const LocalRefinement *region=nullptr) {
    auto *m=editableMesh(p,mesh);
    const auto count=triangulatedFaceCount(m);
    if(count<0 || (subdivide && (m->mNumBones || m->mNumAnimMeshes))) return false;
    size_t faceCount=static_cast<size_t>(count)*(subdivide && !region ? 4 : 1);
    size_t sceneFaces=faceCount,sceneVertices=0;
    for(unsigned i=0;i<p->generated->mNumMeshes;++i) {
        auto *other=p->generated->mMeshes[i];
        if(other!=m) sceneFaces+=other->mNumFaces;
        sceneVertices+=other->mNumVertices;
    }
    if(sceneFaces>1000000 || sceneVertices>1000000) return false;

    std::vector<unsigned> triangles;
    if(!triangleBuffers(*m,count,triangles)) return false;
    const auto vertices=m->mNumVertices;
    std::vector<MeshEdge> edges;
    if(subdivide) {
        std::unordered_map<uint64_t,unsigned> midpoints;
        constexpr auto noSplit=std::numeric_limits<unsigned>::max();
        const auto midpoint=[&](unsigned a,unsigned b) {
            const auto lo=std::min(a,b),hi=std::max(a,b);
            if(region) {
                const auto point=[&](unsigned i) {
                    const auto v=m->mVertices[i];
                    return aiVector3t<double>(v.x,v.y,v.z);
                };
                const auto start=point(lo),direction=point(hi)-start;
                const auto length=direction.SquareLength();
                if(length<=region->edgeLength*region->edgeLength) return noSplit;
                const auto offset=region->center-start;
                const auto fraction=std::clamp((offset*direction)/length,0.0,1.0);
                if((offset-direction*fraction).SquareLength()>region->radius*region->radius)
                    return noSplit;
            }
            const auto key=(uint64_t(lo)<<32)|hi;
            const auto index=vertices+static_cast<unsigned>(edges.size());
            const auto result=midpoints.try_emplace(key,index);
            if(result.second) edges.push_back({lo,hi});
            return result.first->second;
        };
        std::vector<unsigned> next;
        next.reserve(3*faceCount);
        for(size_t i=0;i<triangles.size();i+=3) {
            const auto a=triangles[i],b=triangles[i+1],c=triangles[i+2];
            if(a==b || b==c || c==a) return false;
            const unsigned corners[]{a,b,c};
            const unsigned split[]{midpoint(a,b),midpoint(b,c),midpoint(c,a)};
            if(sceneVertices+edges.size()>1000000) return false;
            const unsigned splits=(split[0]!=noSplit)+(split[1]!=noSplit)+(split[2]!=noSplit);
            if(splits==0) {
                next.insert(next.end(),{a,b,c});
            } else if(splits==3) {
                const auto ab=split[0],bc=split[1],ca=split[2];
                next.insert(next.end(),{a,ab,ca,ab,b,bc,ca,bc,c,ab,bc,ca});
            } else {
                unsigned start=0;
                while(split[start]==noSplit || (splits==2 && split[(start+1)%3]==noSplit))
                    ++start;
                const auto first=corners[start],nextCorner=corners[(start+1)%3];
                const auto last=corners[(start+2)%3],mid=split[start];
                if(splits==1) next.insert(next.end(),{first,mid,last,mid,nextCorner,last});
                else {
                    const auto other=split[(start+1)%3];
                    next.insert(next.end(),{mid,nextCorner,other,first,mid,other,first,other,last});
                }
            }
            if(region && sceneFaces-faceCount+next.size()/3>1000000) return false;
        }
        triangles.swap(next);
        faceCount=triangles.size()/3;
    }
    auto faces=std::make_unique<aiFace[]>(faceCount);
    for(size_t i=0;i<faceCount;++i) {
        faces[i].mIndices=new unsigned[3]{triangles[3*i],triangles[3*i+1],triangles[3*i+2]};
        faces[i].mNumIndices=3;
    }
    if(subdivide) {
        auto positions=subdivideVertexData(m->mVertices,vertices,edges);
        std::array<std::unique_ptr<aiVector3D[]>,AI_MAX_NUMBER_OF_TEXTURECOORDS> uv;
        std::array<std::unique_ptr<aiColor4D[]>,AI_MAX_NUMBER_OF_COLOR_SETS> colors;
        for(size_t i=0;i<uv.size();++i)
            uv[i]=subdivideVertexData(m->mTextureCoords[i],vertices,edges);
        for(size_t i=0;i<colors.size();++i)
            colors[i]=subdivideVertexData(m->mColors[i],vertices,edges);
        replaceVertexData(m->mVertices,std::move(positions));
        for(size_t i=0;i<uv.size();++i)
            replaceVertexData(m->mTextureCoords[i],std::move(uv[i]));
        for(size_t i=0;i<colors.size();++i)
            replaceVertexData(m->mColors[i],std::move(colors[i]));
        m->mNumVertices+=static_cast<unsigned>(edges.size());
        invalidateNormals(m);
    }
    delete[] m->mFaces;
    m->mFaces=faces.release();
    m->mNumFaces=static_cast<unsigned>(faceCount);
    m->mPrimitiveTypes=aiPrimitiveType_TRIANGLE;
    return true;
}
}
CK_DLL_MFUN(model3d_triangulate_mesh) {
    RETURN->v_int=0;
    try {
        RETURN->v_int=rewriteTriangles(modelState(SELF,API),GET_NEXT_INT(ARGS),false);
    } catch(...) {}
}
CK_DLL_MFUN(model3d_subdivide_mesh) {
    RETURN->v_int=0;
    try {
        RETURN->v_int=rewriteTriangles(modelState(SELF,API),GET_NEXT_INT(ARGS),true);
    } catch(...) {}
}
namespace {
struct QuadSubdivisionEdge {
    unsigned a,b,firstFace;
    int otherFace=-1;
};
template<class T>
std::unique_ptr<T[]> quadVertexData(const T *data,const aiMesh &mesh,
                                    const std::vector<QuadSubdivisionEdge> &edges) {
    if(!data) return {};
    const auto vertices=mesh.mNumVertices;
    auto next=std::make_unique<T[]>(vertices+edges.size()+mesh.mNumFaces);
    std::copy_n(data,vertices,next.get());
    for(size_t i=0;i<edges.size();++i)
        next[vertices+i]=data[edges[i].a]*0.5f+data[edges[i].b]*0.5f;
    for(unsigned i=0;i<mesh.mNumFaces;++i) {
        const auto &face=mesh.mFaces[i];
        const float weight=1.0f/face.mNumIndices;
        // Some Assimp attribute types have different default values.
        auto center=data[face.mIndices[0]]*weight;
        for(unsigned j=1;j<face.mNumIndices;++j) center+=data[face.mIndices[j]]*weight;
        next[vertices+edges.size()+i]=center;
    }
    return next;
}
bool rewriteQuads(ModelState *p,t_CKINT mesh,bool smooth) {
    auto *m=editableMesh(p,mesh);
    if(!m || !m->mNumFaces || m->mNumBones || m->mNumAnimMeshes) return false;
    const auto vertices=m->mNumVertices;
    size_t faceCount=0,otherFaces=0,otherVertices=0;
    for(unsigned i=0;i<p->generated->mNumMeshes;++i) {
        const auto *other=p->generated->mMeshes[i];
        if(other==m) continue;
        otherFaces+=other->mNumFaces;
        otherVertices+=other->mNumVertices;
    }
    for(unsigned i=0;i<m->mNumFaces;++i) {
        const auto count=m->mFaces[i].mNumIndices;
        if(count<3 || count>4096) return false;
        faceCount+=count;
    }
    if(faceCount>750000 || faceCount+otherFaces>1000000 ||
       otherVertices+vertices+m->mNumFaces>1000000) return false;
    std::vector<QuadSubdivisionEdge> edges;
    std::unordered_map<uint64_t,unsigned> edgeIndices;
    std::vector<unsigned> faceEdges;
    faceEdges.reserve(faceCount);
    size_t budget=20000000;
    std::vector<unsigned> triangles;
    for(unsigned i=0;i<m->mNumFaces;++i) {
        const auto &face=m->mFaces[i];
        for(unsigned j=0;j<face.mNumIndices;++j) {
            const auto a=face.mIndices[j],b=face.mIndices[(j+1)%face.mNumIndices];
            if(a>=vertices || b>=vertices || a==b) return false;
            const auto key=(uint64_t(std::min(a,b))<<32)|std::max(a,b);
            const auto result=edgeIndices.try_emplace(key,static_cast<unsigned>(edges.size()));
            const auto index=result.first->second;
            if(result.second) edges.push_back({a,b,i});
            else {
                auto &edge=edges[index];
                if(edge.otherFace>=0 || edge.firstFace==i || edge.a==a) return false;
                edge.otherFace=static_cast<int>(i);
            }
            faceEdges.push_back(index);
        }
        // A first Catmull–Clark pass supports nonplanar input quads too.
        if(!smooth) {
            triangles.clear();
            if(!triangulatePolygon(*m,face,triangles,budget)) return false;
        } else {
            std::unordered_set<unsigned> distinct(face.mIndices,face.mIndices+face.mNumIndices);
            if(distinct.size()!=face.mNumIndices) return false;
        }
    }
    const auto centers=vertices+edges.size();
    const auto outputVertices=centers+m->mNumFaces;
    if(otherVertices+outputVertices>1000000) return false;
    auto positions=quadVertexData(m->mVertices,*m,edges);
    if(smooth) {
        std::vector<aiVector3D> faceSum(vertices),midpointSum(vertices),boundarySum(vertices);
        std::vector<unsigned> faceDegree(vertices),edgeDegree(vertices),boundaryDegree(vertices);
        for(unsigned i=0;i<m->mNumFaces;++i) {
            const auto &face=m->mFaces[i];
            for(unsigned j=0;j<face.mNumIndices;++j) {
                const auto v=face.mIndices[j];
                faceSum[v]+=positions[centers+i];
                ++faceDegree[v];
            }
        }
        for(size_t i=0;i<edges.size();++i) {
            const auto &edge=edges[i];
            const auto midpoint=positions[vertices+i];
            midpointSum[edge.a]+=midpoint;
            midpointSum[edge.b]+=midpoint;
            ++edgeDegree[edge.a];
            ++edgeDegree[edge.b];
            if(edge.otherFace>=0) {
                positions[vertices+i]=midpoint*0.5f+
                    (positions[centers+edge.firstFace]+positions[centers+edge.otherFace])*0.25f;
            } else {
                boundarySum[edge.a]+=m->mVertices[edge.b];
                boundarySum[edge.b]+=m->mVertices[edge.a];
                ++boundaryDegree[edge.a];
                ++boundaryDegree[edge.b];
            }
        }
        for(unsigned v=0;v<vertices;++v) {
            if(!edgeDegree[v]) continue;
            const auto degree=static_cast<float>(edgeDegree[v]);
            if(boundaryDegree[v]) {
                if(boundaryDegree[v]!=2 || edgeDegree[v]!=faceDegree[v]+1) return false;
                positions[v]=m->mVertices[v]*0.75f+boundarySum[v]*0.125f;
            } else {
                if(edgeDegree[v]!=faceDegree[v] || edgeDegree[v]<3) return false;
                positions[v]=(faceSum[v]+midpointSum[v]*2.0f)*(1.0f/(degree*degree))+
                    m->mVertices[v]*((degree-3.0f)/degree);
            }
        }
    }
    auto faces=std::make_unique<aiFace[]>(faceCount);
    aiMesh geometry;
    geometry.mVertices=positions.release();
    geometry.mNumVertices=static_cast<unsigned>(outputVertices);
    size_t offset=0;
    for(unsigned i=0;i<m->mNumFaces;++i) {
        const auto &source=m->mFaces[i];
        const auto count=source.mNumIndices;
        using Point=aiVector3t<double>;
        const auto point=[&geometry](unsigned v) {
            const auto &p=geometry.mVertices[v];
            return Point(p.x,p.y,p.z);
        };
        Point normal;
        const auto center=point(static_cast<unsigned>(centers+i));
        if(!smooth) {
            for(unsigned j=0;j<count;++j)
                normal+=(point(source.mIndices[j])-center)^
                        (point(source.mIndices[(j+1)%count])-center);
        }
        for(unsigned j=0;j<count;++j) {
            auto &face=faces[offset+j];
            face.mIndices=new unsigned[4]{source.mIndices[j],
                vertices+faceEdges[offset+j],static_cast<unsigned>(centers+i),
                vertices+faceEdges[offset+(j+count-1)%count]};
            face.mNumIndices=4;
            if(!smooth) {
                const auto a=point(source.mIndices[j])-center;
                const auto b=point(source.mIndices[(j+1)%count])-center;
                if((a^b)*normal<=0) return false;
                triangles.clear();
                if(!triangulatePolygon(geometry,face,triangles,budget)) return false;
            }
        }
        offset+=count;
    }
    for(size_t i=0;i<outputVertices;++i) {
        const auto &v=geometry.mVertices[i];
        if(!coordinate(v.x) || !coordinate(v.y) || !coordinate(v.z)) return false;
    }
    std::array<std::unique_ptr<aiVector3D[]>,AI_MAX_NUMBER_OF_TEXTURECOORDS> uv;
    std::array<std::unique_ptr<aiColor4D[]>,AI_MAX_NUMBER_OF_COLOR_SETS> colors;
    for(size_t i=0;i<uv.size();++i) uv[i]=quadVertexData(m->mTextureCoords[i],*m,edges);
    for(size_t i=0;i<colors.size();++i) colors[i]=quadVertexData(m->mColors[i],*m,edges);
    std::swap(geometry.mVertices,m->mVertices);
    m->mNumVertices=static_cast<unsigned>(outputVertices);
    for(size_t i=0;i<uv.size();++i) replaceVertexData(m->mTextureCoords[i],std::move(uv[i]));
    for(size_t i=0;i<colors.size();++i) replaceVertexData(m->mColors[i],std::move(colors[i]));
    delete[] m->mFaces;
    m->mFaces=faces.release();
    m->mNumFaces=static_cast<unsigned>(faceCount);
    m->mPrimitiveTypes=aiPrimitiveType_POLYGON;
    invalidateNormals(m);
    return true;
}
}
CK_DLL_MFUN(model3d_subdivide_catmull_clark) {
    RETURN->v_int=0;
    try {
        RETURN->v_int=rewriteQuads(modelState(SELF,API),GET_NEXT_INT(ARGS),true);
    } catch(...) {}
}
CK_DLL_MFUN(model3d_quadrangulate_mesh) {
    RETURN->v_int=0;
    try {
        RETURN->v_int=rewriteQuads(modelState(SELF,API),GET_NEXT_INT(ARGS),false);
    } catch(...) {}
}
namespace {
template<class T>
std::unique_ptr<T[]> compactVertexData(const T *data,const std::vector<unsigned> &keep) {
    if(!data) return {};
    auto result=std::make_unique<T[]>(keep.size());
    for(size_t i=0;i<keep.size();++i) result[i]=data[keep[i]];
    return result;
}
t_CKINT compactMeshVertices(aiMesh &m,const std::vector<unsigned> &representative,
                            bool preserveNormals) {
    std::vector<unsigned> keep;
    std::vector<unsigned> indices(m.mNumVertices);
    for(unsigned i=0;i<m.mNumVertices;++i) {
        if(representative[i]!=i) continue;
        indices[i]=static_cast<unsigned>(keep.size());
        keep.push_back(i);
    }
    if(keep.size()==m.mNumVertices) return 0;
    auto faces=std::make_unique<aiFace[]>(m.mNumFaces);
    unsigned faceCount=0,primitiveTypes=0;
    std::vector<unsigned> corners;
    std::unordered_set<unsigned> seen;
    for(unsigned i=0;i<m.mNumFaces;++i) {
        const auto &source=m.mFaces[i];
        corners.clear();
        for(unsigned j=0;j<source.mNumIndices;++j) {
            const auto index=source.mIndices[j];
            if(index>=m.mNumVertices) return -1;
            const auto mapped=indices[representative[index]];
            if(corners.empty() || corners.back()!=mapped) corners.push_back(mapped);
        }
        if(corners.size()>1 && corners.front()==corners.back()) corners.pop_back();
        seen.clear();
        seen.insert(corners.begin(),corners.end());
        if(seen.size()<3) continue;
        if(seen.size()!=corners.size()) return -1;
        auto &face=faces[faceCount++];
        face.mIndices=new unsigned[corners.size()];
        face.mNumIndices=static_cast<unsigned>(corners.size());
        std::copy(corners.begin(),corners.end(),face.mIndices);
        primitiveTypes|=face.mNumIndices==3 ? aiPrimitiveType_TRIANGLE : aiPrimitiveType_POLYGON;
    }
    if(!faceCount) return -1;
    auto positions=compactVertexData(m.mVertices,keep);
    auto normals=compactVertexData(preserveNormals ? m.mNormals : nullptr,keep);
    auto tangents=compactVertexData(preserveNormals ? m.mTangents : nullptr,keep);
    auto bitangents=compactVertexData(preserveNormals ? m.mBitangents : nullptr,keep);
    std::array<std::unique_ptr<aiVector3D[]>,AI_MAX_NUMBER_OF_TEXTURECOORDS> uv;
    std::array<std::unique_ptr<aiColor4D[]>,AI_MAX_NUMBER_OF_COLOR_SETS> colors;
    for(size_t i=0;i<uv.size();++i) uv[i]=compactVertexData(m.mTextureCoords[i],keep);
    for(size_t i=0;i<colors.size();++i) colors[i]=compactVertexData(m.mColors[i],keep);
    replaceVertexData(m.mVertices,std::move(positions));
    replaceVertexData(m.mNormals,std::move(normals));
    replaceVertexData(m.mTangents,std::move(tangents));
    replaceVertexData(m.mBitangents,std::move(bitangents));
    for(size_t i=0;i<uv.size();++i) replaceVertexData(m.mTextureCoords[i],std::move(uv[i]));
    for(size_t i=0;i<colors.size();++i) replaceVertexData(m.mColors[i],std::move(colors[i]));
    delete[] m.mFaces;
    m.mFaces=faces.release();
    m.mNumFaces=faceCount;
    m.mPrimitiveTypes=primitiveTypes;
    const auto removed=m.mNumVertices-keep.size();
    m.mNumVertices=static_cast<unsigned>(keep.size());
    return static_cast<t_CKINT>(removed);
}
struct VertexKeyHash {
    size_t operator()(const std::vector<ai_real> &key) const {
        size_t hash=0;
        for(const auto value:key)
            hash^=std::hash<ai_real>{}(value)+0x9e3779b9+(hash<<6)+(hash>>2);
        return hash;
    }
};
}
CK_DLL_MFUN(model3d_merge_vertices) {
    RETURN->v_int=-1;
    try {
        auto *p=modelState(SELF,API);
        const auto mesh=GET_NEXT_INT(ARGS);
        const auto target=GET_NEXT_INT(ARGS);
        auto input=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto *m=editableMesh(p,mesh);
        if(!m || m->mNumBones || m->mNumAnimMeshes || !input ||
           target<0 || static_cast<uint64_t>(target)>=m->mNumVertices) return;
        const auto count=API->object->array_int_size(input);
        if(count<1 || static_cast<uint64_t>(count)>=m->mNumVertices) return;
        std::vector<unsigned> representative(m->mNumVertices);
        for(unsigned i=0;i<m->mNumVertices;++i) representative[i]=i;
        for(t_CKINT i=0;i<count;++i) {
            const auto source=API->object->array_int_get_idx(input,i);
            if(source<0 || static_cast<uint64_t>(source)>=m->mNumVertices ||
               source==target || representative[source]!=source) return;
            representative[source]=static_cast<unsigned>(target);
        }
        RETURN->v_int=compactMeshVertices(*m,representative,false);
    } catch(...) {}
}
t_CKINT weldStaticVertices(aiMesh *m) {
    std::unordered_map<std::vector<ai_real>,unsigned,VertexKeyHash> unique;
    std::vector<unsigned> representative(m->mNumVertices);
    std::vector<ai_real> key;
    for(unsigned i=0;i<m->mNumVertices;++i) {
        key.clear();
        const auto append=[&key,i](const aiVector3D *data) {
            if(data) key.insert(key.end(),{data[i].x,data[i].y,data[i].z});
        };
        append(m->mVertices);
        append(m->mNormals);
        append(m->mTangents);
        append(m->mBitangents);
        for(const auto *uv:m->mTextureCoords) append(uv);
        for(const auto *color:m->mColors)
            if(color) key.insert(key.end(),{color[i].r,color[i].g,color[i].b,color[i].a});
        representative[i]=unique.try_emplace(key,i).first->second;
    }
    return compactMeshVertices(*m,representative,true);
}
CK_DLL_MFUN(model3d_weld_duplicate_vertices) {
    RETURN->v_int=-1;
    try {
        auto *m=editableMesh(modelState(SELF,API),GET_NEXT_INT(ARGS));
        if(!m || m->mNumBones || m->mNumAnimMeshes) return;
        RETURN->v_int=weldStaticVertices(m);
    } catch(...) {}
}
namespace {
bool mergedCoplanarFace(const aiMesh &mesh,const aiFace &left,unsigned leftOffset,
                        const aiFace &right,unsigned rightOffset,aiFace &merged,
                        size_t &budget) {
    if(left.mNumIndices<3 || right.mNumIndices<3 ||
       left.mNumIndices+right.mNumIndices>4098) return false;
    const auto count=left.mNumIndices+right.mNumIndices-2;
    auto corners=std::make_unique<unsigned[]>(count);
    size_t cursor=0;
    std::unordered_set<unsigned> seen;
    const aiFace *faces[]{&left,&right};
    const unsigned offsets[]{leftOffset,rightOffset};
    for(unsigned side=0;side<2;++side) {
        const auto &face=*faces[side];
        for(unsigned j=1;j<face.mNumIndices;++j) {
            const auto vertex=face.mIndices[(offsets[side]+j)%face.mNumIndices];
            if(vertex>=mesh.mNumVertices || !seen.emplace(vertex).second) return false;
            corners[cursor++]=vertex;
        }
    }
    aiFace candidate;
    candidate.mIndices=corners.release();
    candidate.mNumIndices=count;
    std::vector<unsigned> triangles;
    if(!triangulatePolygon(mesh,left,triangles,budget) ||
       !triangulatePolygon(mesh,right,triangles,budget) ||
       !triangulatePolygon(mesh,candidate,triangles,budget)) return false;
    std::swap(candidate.mIndices,merged.mIndices);
    merged.mNumIndices=count;
    return true;
}
}
CK_DLL_MFUN(model3d_dissolve_edge) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        const auto mesh=GET_NEXT_INT(ARGS);
        const auto first=GET_NEXT_INT(ARGS);
        const auto last=GET_NEXT_INT(ARGS);
        auto *m=editableMesh(p,mesh);
        if(!m || first<0 || last<0 || first==last ||
           static_cast<uint64_t>(first)>=m->mNumVertices ||
           static_cast<uint64_t>(last)>=m->mNumVertices) return;
        const auto missing=m->mNumFaces;
        unsigned adjacent[]{missing,missing};
        unsigned offsets[]{0,0};
        for(unsigned i=0;i<m->mNumFaces;++i) {
            const auto &face=m->mFaces[i];
            for(unsigned j=0;j<face.mNumIndices;++j) {
                const auto a=face.mIndices[j],b=face.mIndices[(j+1)%face.mNumIndices];
                if(!((a==first && b==last) || (a==last && b==first))) continue;
                const unsigned direction=a==first ? 0 : 1;
                if(adjacent[direction]!=missing) return;
                adjacent[direction]=i;
                offsets[direction]=j;
            }
        }
        if(adjacent[0]==missing || adjacent[1]==missing || adjacent[0]==adjacent[1]) return;
        const auto &left=m->mFaces[adjacent[0]];
        const auto &right=m->mFaces[adjacent[1]];
        aiFace merged;
        size_t budget=20000000;
        if(!mergedCoplanarFace(*m,left,offsets[0],right,offsets[1],merged,budget)) return;

        const auto replace=std::min(adjacent[0],adjacent[1]);
        const auto remove=std::max(adjacent[0],adjacent[1]);
        auto faces=std::make_unique<aiFace[]>(m->mNumFaces-1);
        unsigned output=0,primitiveTypes=0;
        for(unsigned i=0;i<m->mNumFaces;++i) {
            if(i==remove) continue;
            auto &source=i==replace ? merged : m->mFaces[i];
            auto &face=faces[output++];
            std::swap(face.mIndices,source.mIndices);
            face.mNumIndices=source.mNumIndices;
            primitiveTypes|=face.mNumIndices==3 ? aiPrimitiveType_TRIANGLE : aiPrimitiveType_POLYGON;
        }
        delete[] m->mFaces;
        m->mFaces=faces.release();
        --m->mNumFaces;
        m->mPrimitiveTypes=primitiveTypes;
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_simplify_planar) {
    RETURN->v_int=-1;
    try {
        auto *m=editableMesh(modelState(SELF,API),GET_NEXT_INT(ARGS));
        if(!m) return;
        struct Edge {
            unsigned first,firstOffset,from;
            unsigned last=0,lastOffset=0,incidence=1;
            bool opposite=false;
        };
        std::vector<Edge> edges;
        std::unordered_map<uint64_t,size_t> byIndex;
        size_t corners=0;
        for(unsigned i=0;i<m->mNumFaces;++i) {
            const auto &face=m->mFaces[i];
            corners+=face.mNumIndices;
            if(corners>3000000) return;
            for(unsigned j=0;j<face.mNumIndices;++j) {
                const auto a=face.mIndices[j],b=face.mIndices[(j+1)%face.mNumIndices];
                if(a>=m->mNumVertices || b>=m->mNumVertices) return;
                if(a==b) continue;
                const auto key=(uint64_t(std::min(a,b))<<32)|std::max(a,b);
                const auto entry=byIndex.try_emplace(key,edges.size());
                if(entry.second) {
                    edges.push_back({i,j,a});
                } else {
                    auto &edge=edges[entry.first->second];
                    ++edge.incidence;
                    edge.last=i;
                    edge.lastOffset=j;
                    edge.opposite=edge.from==b && edge.first!=i;
                }
            }
        }
        std::vector<bool> removed(m->mNumFaces);
        auto replacements=std::make_unique<aiFace[]>(m->mNumFaces);
        unsigned merged=0;
        size_t budget=20000000;
        for(const auto &edge:edges) {
            if(edge.incidence!=2 || !edge.opposite || removed[edge.first] || removed[edge.last] ||
               replacements[edge.first].mIndices || replacements[edge.last].mIndices) continue;
            if(!mergedCoplanarFace(*m,m->mFaces[edge.first],edge.firstOffset,
                                   m->mFaces[edge.last],edge.lastOffset,
                                   replacements[edge.first],budget)) {
                if(!budget) return;
                continue;
            }
            removed[edge.last]=true;
            ++merged;
        }
        if(merged) {
            auto faces=std::make_unique<aiFace[]>(m->mNumFaces-merged);
            unsigned output=0,primitives=0;
            for(unsigned i=0;i<m->mNumFaces;++i) {
                if(removed[i]) continue;
                auto &source=replacements[i].mIndices ? replacements[i] : m->mFaces[i];
                auto &face=faces[output++];
                std::swap(face.mIndices,source.mIndices);
                face.mNumIndices=source.mNumIndices;
                primitives|=face.mNumIndices==3 ? aiPrimitiveType_TRIANGLE : aiPrimitiveType_POLYGON;
            }
            delete[] m->mFaces;
            m->mFaces=faces.release();
            m->mNumFaces-=merged;
            m->mPrimitiveTypes=primitives;
        }
        RETURN->v_int=merged;
    } catch(...) {}
}
namespace {
using ProjectionPoint=aiVector3t<double>;
struct ProjectionTriangle {
    ProjectionPoint a,b,c,normal;
    double normalSquared;

    ProjectionPoint closest(const ProjectionPoint &point) const {
        const auto projected=point-normal*((point-a)*normal/normalSquared);
        if(((b-a)^(projected-a))*normal>=0 &&
           ((c-b)^(projected-b))*normal>=0 &&
           ((a-c)^(projected-c))*normal>=0) return projected;
        const ProjectionPoint corners[]{a,b,c};
        auto nearest=a;
        double best=(point-a).SquareLength();
        for(unsigned i=0;i<3;++i) {
            const auto &start=corners[i];
            const auto direction=corners[(i+1)%3]-start;
            const auto fraction=std::clamp((point-start)*direction/direction.SquareLength(),0.0,1.0);
            const auto candidate=start+direction*fraction;
            const auto distance=(point-candidate).SquareLength();
            if(distance<best) {
                nearest=candidate;
                best=distance;
            }
        }
        return nearest;
    }
};
ProjectionPoint projectionPoint(const aiVector3D &v) {
    return {v.x,v.y,v.z};
}
}
CK_DLL_MFUN(model3d_project_topology) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        const auto mesh=GET_NEXT_INT(ARGS);
        auto *surfaceObject=GET_NEXT_OBJECT(ARGS);
        const auto surfaceIndex=GET_NEXT_INT(ARGS);
        const auto maximumDistance=GET_NEXT_FLOAT(ARGS);
        auto *guide=editableMesh(p,mesh);
        if(!guide || guide->mNumBones || guide->mNumAnimMeshes || !surfaceObject ||
           !coordinate(maximumDistance) || maximumDistance<0) return;
        const auto *surface=meshAt(modelState(surfaceObject,API),surfaceIndex);
        if(!surface || surface==guide) return;
        const auto count=triangulatedFaceCount(surface);
        const auto guideCount=triangulatedFaceCount(guide);
        constexpr uint64_t maxPairChecks=8000000;
        if(count<0 || guideCount<0 ||
           uint64_t(count)*guide->mNumVertices>maxPairChecks) return;
        std::vector<unsigned> triangles;
        if(!triangleBuffers(*surface,count,triangles,true)) return;
        std::vector<ProjectionTriangle> targets;
        targets.reserve(count);
        for(size_t i=0;i<triangles.size();i+=3) {
            const auto a=projectionPoint(surface->mVertices[triangles[i]]);
            const auto b=projectionPoint(surface->mVertices[triangles[i+1]]);
            const auto c=projectionPoint(surface->mVertices[triangles[i+2]]);
            const auto normal=(b-a)^(c-a);
            const auto normalSquared=normal.SquareLength();
            if(std::isfinite(normalSquared) && normalSquared>0)
                targets.push_back({a,b,c,normal,normalSquared});
        }
        if(targets.empty()) return;
        aiMesh candidate;
        candidate.mVertices=new aiVector3D[guide->mNumVertices];
        candidate.mNumVertices=guide->mNumVertices;
        for(unsigned i=0;i<guide->mNumVertices;++i) {
            const auto point=projectionPoint(guide->mVertices[i]);
            double best=std::numeric_limits<double>::infinity();
            ProjectionPoint nearest;
            for(const auto &target:targets) {
                const auto position=target.closest(point);
                const auto distance=(position-point).SquareLength();
                if(distance<best) {
                    best=distance;
                    nearest=position;
                }
            }
            if(!std::isfinite(best) || best>maximumDistance*maximumDistance ||
               !coordinate(nearest.x) || !coordinate(nearest.y) || !coordinate(nearest.z)) return;
            candidate.mVertices[i]=aiVector3D(nearest.x,nearest.y,nearest.z);
        }
        size_t budget=20000000;
        for(unsigned i=0;i<guide->mNumFaces;++i) {
            const auto &face=guide->mFaces[i];
            for(unsigned j=0;j<face.mNumIndices;++j)
                if(face.mIndices[j]>=candidate.mNumVertices) return;
            triangles.clear();
            if(!triangulatePolygon(candidate,face,triangles,budget,true)) return;
        }
        std::swap(guide->mVertices,candidate.mVertices);
        invalidateNormals(guide);
        RETURN->v_int=1;
    } catch(...) {}
}
namespace {
struct PlaneIntersection {
    unsigned start,end;
    double fraction;
};
struct PlanePiece {
    std::array<unsigned,4> indices{};
    unsigned count=0;
};
struct PlaneCut {
    const aiMesh &mesh;
    std::vector<double> distances;
    std::vector<PlaneIntersection> intersections;
    std::unordered_map<uint64_t,unsigned> edgeVertices;

    unsigned crossing(unsigned start,unsigned end) {
        const auto low=std::min(start,end),high=std::max(start,end);
        const auto key=(uint64_t(low)<<32)|high;
        const auto index=mesh.mNumVertices+static_cast<unsigned>(intersections.size());
        const auto inserted=edgeVertices.try_emplace(key,index);
        if(inserted.second) {
            const auto fraction=distances[low]/(distances[low]-distances[high]);
            intersections.push_back({low,high,fraction});
        }
        return inserted.first->second;
    }

    aiVector3D point(unsigned index) const {
        if(index<mesh.mNumVertices) return mesh.mVertices[index];
        const auto &edge=intersections[index-mesh.mNumVertices];
        const auto a=projectionPoint(mesh.mVertices[edge.start]);
        const auto b=projectionPoint(mesh.mVertices[edge.end]);
        const auto p=a+(b-a)*edge.fraction;
        return aiVector3D(p.x,p.y,p.z);
    }
};
bool preparePlaneCut(PlaneCut &cut,const ProjectionPoint &origin,const ProjectionPoint &normal,
                     std::vector<unsigned> &triangles) {
    if(!coordinate(origin.x) || !coordinate(origin.y) || !coordinate(origin.z) ||
       !coordinate(normal.x) || !coordinate(normal.y) || !coordinate(normal.z)) return false;
    const auto length=std::hypot(normal.x,normal.y,normal.z);
    if(length==0) return false;
    const ProjectionPoint unit(normal.x/length,normal.y/length,normal.z/length);
    const auto count=triangulatedFaceCount(&cut.mesh);
    if(count<0 || !triangleBuffers(cut.mesh,count,triangles,true)) return false;
    cut.distances.reserve(cut.mesh.mNumVertices);
    for(unsigned i=0;i<cut.mesh.mNumVertices;++i) {
        const auto distance=(projectionPoint(cut.mesh.mVertices[i])-origin)*unit;
        if(!std::isfinite(distance)) return false;
        cut.distances.push_back(std::abs(distance)<=1e-6 ? 0 : distance);
    }
    return true;
}
struct PlanarCutter {
    ProjectionPoint origin,normal;
    std::vector<ProjectionPoint> boundary,inward;

    bool load(const aiMesh *mesh,t_CKINT index) {
        if(!mesh || index<0 || static_cast<uint64_t>(index)>=mesh->mNumFaces) return false;
        const auto &face=mesh->mFaces[index];
        if(face.mNumIndices<3 || face.mNumIndices>64) return false;
        for(unsigned i=0;i<face.mNumIndices;++i) {
            if(face.mIndices[i]>=mesh->mNumVertices) return false;
            boundary.push_back(projectionPoint(mesh->mVertices[face.mIndices[i]]));
        }
        size_t budget=20000000;
        std::vector<unsigned> triangles;
        if(!triangulatePolygon(*mesh,face,triangles,budget)) return false;
        origin=projectionPoint(mesh->mVertices[triangles[0]]);
        normal=(projectionPoint(mesh->mVertices[triangles[1]])-origin)^
               (projectionPoint(mesh->mVertices[triangles[2]])-origin);
        normal/=std::hypot(normal.x,normal.y,normal.z);
        for(size_t i=0;i<boundary.size();++i) {
            auto edge=boundary[(i+1)%boundary.size()]-boundary[i];
            edge/=std::hypot(edge.x,edge.y,edge.z);
            inward.push_back(normal^edge);
            for(const auto &point:boundary)
                if((point-boundary[i])*inward.back()<-1e-6) return false;
        }
        return true;
    }

    bool contains(const ProjectionPoint &point) const {
        for(size_t i=0;i<boundary.size();++i)
            if((point-boundary[i])*inward[i]<-1e-6) return false;
        return true;
    }

    bool clip(ProjectionPoint &a,ProjectionPoint &b) const {
        double begin=0,end=1;
        for(size_t i=0;i<boundary.size();++i) {
            const auto first=(a-boundary[i])*inward[i];
            const auto last=(b-boundary[i])*inward[i];
            if(first<0 && last<0) return false;
            if(first<0) begin=std::max(begin,first/(first-last));
            if(last<0) end=std::min(end,first/(first-last));
            if(begin>=end) return false;
        }
        const auto direction=b-a;
        b=a+direction*end;
        a+=direction*begin;
        return (b-a).SquareLength()>0;
    }
};
bool readPlanarCutter(PlanarCutter &cutter,const aiMesh *target,void *&ARGS,CK_DL_API API) {
    auto *object=GET_NEXT_OBJECT(ARGS);
    const auto mesh=GET_NEXT_INT(ARGS);
    const auto face=GET_NEXT_INT(ARGS);
    const auto *surface=object ? meshAt(modelState(object,API),mesh) : nullptr;
    return surface!=target && cutter.load(surface,face);
}
bool crossesPlane(double a,double b) {
    return (a<0 && b>0) || (b<0 && a>0);
}
template<class T>
std::unique_ptr<T[]> cutVertexData(const T *data,unsigned count,
                                   const std::vector<PlaneIntersection> &intersections) {
    if(!data) return {};
    auto next=std::make_unique<T[]>(count+intersections.size());
    std::copy_n(data,count,next.get());
    for(size_t i=0;i<intersections.size();++i) {
        const auto &edge=intersections[i];
        const auto t=static_cast<ai_real>(edge.fraction);
        next[count+i]=data[edge.start]*(1-t)+data[edge.end]*t;
    }
    return next;
}
}
template<bool useCutter>
void sectionGeometry(Chuck_Object *SELF,void *ARGS,Chuck_DL_Return *RETURN,CK_DL_API API) {
    RETURN->v_int=-1;
    try {
        const auto *m=meshAt(modelState(SELF,API),GET_NEXT_INT(ARGS));
        if(!m) return;
        PlanarCutter cutter;
        if constexpr(useCutter) {
            if(!readPlanarCutter(cutter,m,ARGS,API)) return;
        } else {
            const auto origin=GET_NEXT_VEC3(ARGS);
            const auto normal=GET_NEXT_VEC3(ARGS);
            cutter.origin={origin.x,origin.y,origin.z};
            cutter.normal={normal.x,normal.y,normal.z};
        }
        auto output=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!output) return;
        PlaneCut cut{*m};
        std::vector<unsigned> triangles;
        if(!preparePlaneCut(cut,cutter.origin,cutter.normal,triangles)) return;
        std::vector<std::array<ProjectionPoint,2>> segments;
        std::unordered_set<uint64_t> seen;
        for(size_t i=0;i<triangles.size();i+=3) {
            if(cut.distances[triangles[i]]==0 && cut.distances[triangles[i+1]]==0 &&
               cut.distances[triangles[i+2]]==0) continue;
            std::array<unsigned,3> points{};
            unsigned count=0;
            for(unsigned j=0;j<3;++j) {
                const auto a=triangles[i+j],b=triangles[i+(j+1)%3];
                if(cut.distances[a]==0) points[count++]=a;
                if(crossesPlane(cut.distances[a],cut.distances[b]))
                    points[count++]=cut.crossing(a,b);
            }
            if(count!=2 || points[0]==points[1]) continue;
            const auto lo=std::min(points[0],points[1]),hi=std::max(points[0],points[1]);
            if(!seen.emplace((uint64_t(lo)<<32)|hi).second) continue;
            auto a=projectionPoint(cut.point(lo)),b=projectionPoint(cut.point(hi));
            if(!cutter.clip(a,b)) continue;
            segments.push_back({a,b});
        }
        const auto length=API->object->array_float_size(output);
        if(length!=0 && static_cast<uint64_t>(length)!=6*segments.size()) return;
        if(length) {
            size_t offset=0;
            for(const auto &segment:segments) {
                for(const auto &point:segment) {
                    API->object->array_float_set_idx(output,offset++,point.x);
                    API->object->array_float_set_idx(output,offset++,point.y);
                    API->object->array_float_set_idx(output,offset++,point.z);
                }
            }
        }
        RETURN->v_int=static_cast<t_CKINT>(segments.size());
    } catch(...) {}
}
CK_DLL_MFUN(model3d_section_plane) {
    sectionGeometry<false>(SELF,ARGS,RETURN,API);
}
CK_DLL_MFUN(model3d_intersect_cutter) {
    sectionGeometry<true>(SELF,ARGS,RETURN,API);
}
template<bool useCutter>
void bisectGeometry(Chuck_Object *SELF,void *ARGS,Chuck_DL_Return *RETURN,CK_DL_API API) {
    RETURN->v_int=-1;
    try {
        auto *p=modelState(SELF,API);
        const auto mesh=GET_NEXT_INT(ARGS);
        auto *m=editableMesh(p,mesh);
        if(!m || m->mNumBones || m->mNumAnimMeshes) return;
        PlanarCutter cutter;
        if constexpr(useCutter) {
            if(!readPlanarCutter(cutter,m,ARGS,API)) return;
        } else {
            const auto origin=GET_NEXT_VEC3(ARGS);
            const auto normal=GET_NEXT_VEC3(ARGS);
            cutter.origin={origin.x,origin.y,origin.z};
            cutter.normal={normal.x,normal.y,normal.z};
        }
        PlaneCut cut{*m};
        std::vector<unsigned> triangles;
        if(!preparePlaneCut(cut,cutter.origin,cutter.normal,triangles)) return;
        std::vector<PlanePiece> pieces;
        pieces.reserve(triangles.size()/3);
        unsigned split=0;
        size_t corners=0;
        for(size_t i=0;i<triangles.size();i+=3) {
            PlanePiece positive,negative;
            bool above=false,below=false;
            for(unsigned j=0;j<3;++j) {
                const auto a=triangles[i+j],b=triangles[i+(j+1)%3];
                const auto distance=cut.distances[a];
                above|=distance>0;
                below|=distance<0;
                if(distance>=0) positive.indices[positive.count++]=a;
                if(distance<=0) negative.indices[negative.count++]=a;
                if(crossesPlane(distance,cut.distances[b])) {
                    const auto boundary=cut.crossing(a,b);
                    positive.indices[positive.count++]=boundary;
                    negative.indices[negative.count++]=boundary;
                }
            }
            if(above && below) {
                if constexpr(useCutter) {
                    for(unsigned j=0;j<positive.count;++j) {
                        const auto vertex=positive.indices[j];
                        if((vertex>=m->mNumVertices || cut.distances[vertex]==0) &&
                           !cutter.contains(projectionPoint(cut.point(vertex)))) return;
                    }
                }
                pieces.push_back(positive);
                pieces.push_back(negative);
                corners+=positive.count+negative.count;
                ++split;
            } else {
                pieces.push_back(below ? negative : positive);
                corners+=3;
            }
            if(pieces.size()>1000000 || corners>3000000 ||
               m->mNumVertices+cut.intersections.size()>1000000) return;
        }
        if(!split) { RETURN->v_int=0; return; }
        size_t sceneFaces=pieces.size(),sceneVertices=m->mNumVertices+cut.intersections.size();
        for(unsigned i=0;i<p->generated->mNumMeshes;++i) {
            const auto *other=p->generated->mMeshes[i];
            if(other==m) continue;
            sceneFaces+=other->mNumFaces;
            sceneVertices+=other->mNumVertices;
        }
        if(sceneFaces>1000000 || sceneVertices>1000000) return;
        aiMesh geometry;
        geometry.mNumVertices=static_cast<unsigned>(m->mNumVertices+cut.intersections.size());
        geometry.mVertices=new aiVector3D[geometry.mNumVertices];
        for(unsigned i=0;i<geometry.mNumVertices;++i) geometry.mVertices[i]=cut.point(i);
        auto faces=std::make_unique<aiFace[]>(pieces.size());
        unsigned primitives=0;
        size_t budget=20000000;
        for(size_t i=0;i<pieces.size();++i) {
            const auto &piece=pieces[i];
            auto &face=faces[i];
            face.mIndices=new unsigned[piece.count];
            face.mNumIndices=piece.count;
            std::copy_n(piece.indices.begin(),piece.count,face.mIndices);
            triangles.clear();
            if(!triangulatePolygon(geometry,face,triangles,budget)) return;
            primitives|=piece.count==3 ? aiPrimitiveType_TRIANGLE : aiPrimitiveType_POLYGON;
        }
        std::array<std::unique_ptr<aiVector3D[]>,AI_MAX_NUMBER_OF_TEXTURECOORDS> uv;
        std::array<std::unique_ptr<aiColor4D[]>,AI_MAX_NUMBER_OF_COLOR_SETS> colors;
        for(size_t i=0;i<uv.size();++i)
            uv[i]=cutVertexData(m->mTextureCoords[i],m->mNumVertices,cut.intersections);
        for(size_t i=0;i<colors.size();++i)
            colors[i]=cutVertexData(m->mColors[i],m->mNumVertices,cut.intersections);
        std::swap(geometry.mVertices,m->mVertices);
        m->mNumVertices=geometry.mNumVertices;
        for(size_t i=0;i<uv.size();++i) replaceVertexData(m->mTextureCoords[i],std::move(uv[i]));
        for(size_t i=0;i<colors.size();++i) replaceVertexData(m->mColors[i],std::move(colors[i]));
        delete[] m->mFaces;
        m->mFaces=faces.release();
        m->mNumFaces=static_cast<unsigned>(pieces.size());
        m->mPrimitiveTypes=primitives;
        invalidateNormals(m);
        RETURN->v_int=split;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_bisect_plane) {
    bisectGeometry<false>(SELF,ARGS,RETURN,API);
}
CK_DLL_MFUN(model3d_cut_with_geometry) {
    bisectGeometry<true>(SELF,ARGS,RETURN,API);
}
CK_DLL_MFUN(model3d_bevel_edge) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        const auto mesh=GET_NEXT_INT(ARGS);
        const auto first=GET_NEXT_INT(ARGS);
        const auto last=GET_NEXT_INT(ARGS);
        const auto radius=GET_NEXT_FLOAT(ARGS);
        const auto segments=GET_NEXT_INT(ARGS);
        const auto profile=GET_NEXT_FLOAT(ARGS);
        auto *m=editableMesh(p,mesh);
        if(!m || m->mNumBones || m->mNumAnimMeshes || first<0 || last<0 || first==last ||
           static_cast<uint64_t>(first)>=m->mNumVertices || static_cast<uint64_t>(last)>=m->mNumVertices ||
           !coordinate(radius) || radius<=0 || segments<1 || segments>64 ||
           !std::isfinite(profile) || profile<=0 || profile>1) return;
        const unsigned steps=static_cast<unsigned>(segments);
        const unsigned endpoints[]{static_cast<unsigned>(first),static_cast<unsigned>(last)};
        struct Corner { unsigned face,offset; };
        std::vector<Corner> incident[2];
        size_t totalCorners=6*steps;
        for(unsigned f=0;f<m->mNumFaces;++f) {
            const auto &face=m->mFaces[f];
            totalCorners+=face.mNumIndices;
            if(totalCorners>3000000) return;
            for(unsigned j=0;j<face.mNumIndices;++j) {
                for(unsigned end=0;end<2;++end) {
                    if(face.mIndices[j]!=endpoints[end]) continue;
                    if(incident[end].size()==3) return;
                    incident[end].push_back({f,j});
                }
            }
        }
        if(incident[0].size()!=3 || incident[1].size()!=3) return;
        const auto missing=m->mNumFaces;
        unsigned sideFaces[]{missing,missing},endFaces[]{missing,missing};
        unsigned neighbors[2][2]{};
        for(unsigned end=0;end<2;++end) {
            for(const auto &corner:incident[end]) {
                const auto &face=m->mFaces[corner.face];
                const auto count=face.mNumIndices;
                if(count<3 || count>4096) return;
                const auto before=face.mIndices[(corner.offset+count-1)%count];
                const auto after=face.mIndices[(corner.offset+1)%count];
                if(before>=m->mNumVertices || after>=m->mNumVertices || before==after) return;
                if(before!=endpoints[1-end] && after!=endpoints[1-end]) {
                    if(endFaces[end]!=missing || count+steps>4096) return;
                    endFaces[end]=corner.face;
                    continue;
                }
                const unsigned side=(after==endpoints[1-end]) ? end : 1-end;
                if(sideFaces[side]!=missing && sideFaces[side]!=corner.face) return;
                sideFaces[side]=corner.face;
                neighbors[end][side]=after==endpoints[1-end] ? before : after;
            }
        }
        if(sideFaces[0]==missing || sideFaces[1]==missing || sideFaces[0]==sideFaces[1] ||
           endFaces[0]==missing || endFaces[1]==missing || endFaces[0]==endFaces[1]) return;
        size_t sceneVertices=2*steps,sceneFaces=steps;
        for(unsigned i=0;i<p->generated->mNumMeshes;++i) {
            sceneVertices+=p->generated->mMeshes[i]->mNumVertices;
            sceneFaces+=p->generated->mMeshes[i]->mNumFaces;
        }
        if(sceneVertices>1000000 || sceneFaces>1000000) return;
        const auto vertices=m->mNumVertices;
        const auto row=[&](unsigned end,unsigned step) {
            return step==0 ? endpoints[end] : vertices+end*steps+step-1;
        };
        std::vector<unsigned> vertexSources;
        for(unsigned end=0;end<2;++end)
            vertexSources.insert(vertexSources.end(),steps,endpoints[end]);
        aiMesh geometry;
        geometry.mVertices=duplicateVertexData(m->mVertices,vertices,vertexSources).release();
        geometry.mNumVertices=vertices+2*steps;
        for(unsigned end=0;end<2;++end) {
            const auto original=projectionPoint(m->mVertices[endpoints[end]]);
            ProjectionPoint directions[2];
            for(unsigned side=0;side<2;++side) {
                directions[side]=projectionPoint(m->mVertices[neighbors[end][side]])-original;
                const auto length=std::hypot(directions[side].x,directions[side].y,directions[side].z);
                if(length<=radius) return;
                directions[side]/=length;
            }
            if((directions[0]^directions[1]).SquareLength()<=polygonEpsilon*polygonEpsilon) return;
            for(unsigned step=0;step<=steps;++step) {
                const double t=double(step)/steps;
                const double bend=2*profile*t*(1-t);
                const auto next=original+directions[0]*(radius*(1-t-bend*0.5))+
                    directions[1]*(radius*(t-bend*0.5));
                if(!coordinate(next.x) || !coordinate(next.y) || !coordinate(next.z)) return;
                geometry.mVertices[row(end,step)]=aiVector3D(next.x,next.y,next.z);
            }
        }
        auto faces=std::make_unique<aiFace[]>(m->mNumFaces+steps);
        size_t budget=20000000;
        std::vector<unsigned> triangles,corners;
        const auto stage=[&](aiFace &face) {
            face.mIndices=new unsigned[corners.size()];
            face.mNumIndices=static_cast<unsigned>(corners.size());
            std::copy(corners.begin(),corners.end(),face.mIndices);
            triangles.clear();
            return triangulatePolygon(geometry,face,triangles,budget,true);
        };
        for(const auto f:{sideFaces[0],sideFaces[1],endFaces[0],endFaces[1]}) {
            const auto &source=m->mFaces[f];
            corners.clear();
            for(unsigned j=0;j<source.mNumIndices;++j) {
                const auto v=source.mIndices[j];
                if(v>=vertices) return;
                if(v!=endpoints[0] && v!=endpoints[1]) {
                    corners.push_back(v);
                    continue;
                }
                const unsigned end=v==endpoints[0] ? 0 : 1;
                if(f==sideFaces[0] || f==sideFaces[1]) {
                    corners.push_back(row(end,f==sideFaces[0] ? 0 : steps));
                } else {
                    const auto before=source.mIndices[(j+source.mNumIndices-1)%source.mNumIndices];
                    const auto after=source.mIndices[(j+1)%source.mNumIndices];
                    const bool reverse=before==neighbors[end][1] && after==neighbors[end][0];
                    if(!reverse && !(before==neighbors[end][0] && after==neighbors[end][1])) return;
                    for(unsigned step=0;step<=steps;++step)
                        corners.push_back(row(end,reverse ? steps-step : step));
                }
            }
            if(!stage(faces[f])) return;
        }
        for(unsigned step=0;step<steps;++step) {
            corners={row(1,step),row(0,step),row(0,step+1),row(1,step+1)};
            if(!stage(faces[m->mNumFaces+step])) return;
        }
        std::array<std::unique_ptr<aiVector3D[]>,AI_MAX_NUMBER_OF_TEXTURECOORDS> uv;
        std::array<std::unique_ptr<aiColor4D[]>,AI_MAX_NUMBER_OF_COLOR_SETS> colors;
        for(size_t i=0;i<uv.size();++i) uv[i]=duplicateVertexData(m->mTextureCoords[i],vertices,vertexSources);
        for(size_t i=0;i<colors.size();++i) colors[i]=duplicateVertexData(m->mColors[i],vertices,vertexSources);
        for(unsigned f=0;f<m->mNumFaces;++f) {
            if(faces[f].mIndices) continue;
            std::swap(faces[f].mIndices,m->mFaces[f].mIndices);
            faces[f].mNumIndices=m->mFaces[f].mNumIndices;
        }
        std::swap(geometry.mVertices,m->mVertices);
        m->mNumVertices=geometry.mNumVertices;
        for(size_t i=0;i<uv.size();++i) replaceVertexData(m->mTextureCoords[i],std::move(uv[i]));
        for(size_t i=0;i<colors.size();++i) replaceVertexData(m->mColors[i],std::move(colors[i]));
        delete[] m->mFaces;
        m->mFaces=faces.release();
        m->mNumFaces+=steps;
        m->mPrimitiveTypes|=aiPrimitiveType_POLYGON;
        invalidateNormals(m);
        RETURN->v_int=1;
    } catch(...) {}
}
#ifdef MODEL_SOLID_BOOLEANS
namespace {
bool readSolid(const aiMesh &mesh,t_CKINT count,manifold::Manifold &solid) {
    std::vector<unsigned> triangles;
    if(!triangleBuffers(mesh,count,triangles,true)) return false;
    manifold::MeshGL64 buffers;
    buffers.numProp=9;
    buffers.vertProperties.reserve(9*mesh.mNumVertices);
    for(unsigned i=0;i<mesh.mNumVertices;++i) {
        const auto &v=mesh.mVertices[i];
        const auto uv=mesh.HasTextureCoords(0) ? mesh.mTextureCoords[0][i] : aiVector3D();
        const auto color=mesh.HasVertexColors(0) ? mesh.mColors[0][i] : aiColor4D(1,1,1,1);
        if(!coordinate(v.x) || !coordinate(v.y) || !coordinate(v.z) ||
           !coordinate(uv.x) || !coordinate(uv.y) ||
           !unit(color.r) || !unit(color.g) || !unit(color.b) || !unit(color.a)) return false;
        buffers.vertProperties.insert(buffers.vertProperties.end(),
                                      {v.x,v.y,v.z,uv.x,uv.y,color.r,color.g,color.b,color.a});
    }
    buffers.triVerts.assign(triangles.begin(),triangles.end());
    buffers.Merge();
    solid=manifold::Manifold(buffers);
    return solid.Status()==manifold::Manifold::Error::NoError &&
           !solid.IsEmpty() && solid.Volume()>0;
}
bool writeSolid(ModelState &destination,const manifold::Manifold &solid,bool hasUV,bool hasColors) {
    const auto data=solid.GetMeshGL64();
    if(data.numProp!=9 || data.NumVert()>1000000 || data.NumTri()>1000000) return false;
    std::vector<aiVector3D> positions;
    positions.reserve(data.NumVert());
    for(size_t i=0;i<data.vertProperties.size();i+=data.numProp) {
        const auto *value=data.vertProperties.data()+i;
        if(!coordinate(value[0]) || !coordinate(value[1]) || !coordinate(value[2])) return false;
        positions.emplace_back(value[0],value[1],value[2]);
    }
    std::vector<unsigned> indices;
    indices.reserve(data.triVerts.size());
    for(auto index:data.triVerts) {
        if(index>=positions.size()) return false;
        indices.push_back(static_cast<unsigned>(index));
    }
    ModelState candidate;
    if(!makeMesh(&candidate,positions,indices)) return false;
    auto *mesh=candidate.generated->mMeshes[0];
    if(hasUV) {
        mesh->mTextureCoords[0]=new aiVector3D[positions.size()];
        mesh->mNumUVComponents[0]=2;
    }
    if(hasColors) mesh->mColors[0]=new aiColor4D[positions.size()];
    for(size_t i=0;i<positions.size();++i) {
        const auto *value=data.vertProperties.data()+i*data.numProp;
        if(hasUV) mesh->mTextureCoords[0][i]=aiVector3D(value[3],value[4],0);
        if(hasColors) mesh->mColors[0][i]=aiColor4D(
            std::clamp(value[5],0.0,1.0),std::clamp(value[6],0.0,1.0),
            std::clamp(value[7],0.0,1.0),std::clamp(value[8],0.0,1.0));
    }
    mesh->mNormals=smoothMeshNormals(mesh).release();
    if(!mesh->HasNormals()) return false;
    destination=std::move(candidate);
    return true;
}
}
#endif
CK_DLL_MFUN(model3d_solid_booleans_available) {
#ifdef MODEL_SOLID_BOOLEANS
    RETURN->v_int=1;
#else
    RETURN->v_int=0;
#endif
}
CK_DLL_MFUN(model3d_solid_boolean_from) {
    RETURN->v_int=0;
#ifdef MODEL_SOLID_BOOLEANS
    try {
        auto *destination=modelState(SELF,API);
        auto sources=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto meshes=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        const auto operation=GET_NEXT_INT(ARGS);
        if(!destination || !sources || !meshes || operation<0 || operation>3) return;
        const auto count=API->object->array_int_size(sources);
        if(count<2 || count>16 || API->object->array_int_size(meshes)!=count) return;
        std::vector<manifold::Manifold> operands;
        operands.reserve(count);
        size_t triangleCount=0;
        bool hasUV=false,hasColors=false;
        for(t_CKINT i=0;i<count;++i) {
            auto *object=reinterpret_cast<Chuck_Object*>(
                static_cast<uintptr_t>(API->object->array_int_get_idx(sources,i)));
            if(!object) return;
            const auto index=API->object->array_int_get_idx(meshes,i);
            const auto *mesh=meshAt(modelState(object,API),index);
            const auto triangles=triangulatedFaceCount(mesh);
            if(triangles<0 || mesh->mNumBones || mesh->mNumAnimMeshes) return;
            triangleCount+=triangles;
            if(triangleCount>250000) return;
            hasUV|=mesh->HasTextureCoords(0);
            hasColors|=mesh->HasVertexColors(0);
            operands.emplace_back();
            if(!readSolid(*mesh,triangles,operands.back())) return;
        }
        using manifold::Manifold;
        using manifold::OpType;
        Manifold result;
        if(operation==3) {
            result=operands.front();
            for(size_t i=1;i<operands.size();++i) {
                const auto joined=result+operands[i];
                const auto shared=result^operands[i];
                if(joined.Status()!=Manifold::Error::NoError ||
                   shared.Status()!=Manifold::Error::NoError) return;
                result=joined-shared;
                if(result.Status()!=Manifold::Error::NoError || result.NumTri()>1000000) return;
            }
        } else {
            const OpType operations[]{OpType::Add,OpType::Intersect,OpType::Subtract};
            result=Manifold::BatchBoolean(operands,operations[operation]);
        }
        if(result.Status()!=Manifold::Error::NoError || result.NumTri()>1000000) return;
        if(result.IsEmpty()) {
            *destination=ModelState{};
            RETURN->v_int=2;
        } else {
            RETURN->v_int=writeSolid(*destination,result,hasUV,hasColors);
        }
    } catch(...) {}
#endif
}
namespace {
using CurveArray=Chuck_DL_Api::ArrayVec3;
bool curveBuffers(CurveArray input,CurveArray output,CK_DL_API API,
                  std::vector<ProjectionPoint> &controls,std::vector<t_CKVEC3> &samples) {
    if(!input || !output) return false;
    const auto points=API->object->array_vec3_size(input);
    const auto count=API->object->array_vec3_size(output);
    if(points<2 || points>4096 || count<2 || count>65536) return false;
    controls.reserve(points);
    samples.resize(count);
    for(t_CKINT i=0;i<points;++i) {
        const auto v=API->object->array_vec3_get_idx(input,i);
        if(!coordinate(v.x) || !coordinate(v.y) || !coordinate(v.z)) return false;
        controls.emplace_back(v.x,v.y,v.z);
    }
    return true;
}
template<class Evaluate>
bool sampleCurve(CurveArray output,CK_DL_API API,std::vector<t_CKVEC3> &samples,Evaluate evaluate) {
    for(size_t i=0;i<samples.size();++i) {
        const auto point=evaluate(double(i)/(samples.size()-1));
        if(!coordinate(point.x) || !coordinate(point.y) || !coordinate(point.z)) return false;
        samples[i]={point.x,point.y,point.z};
    }
    for(size_t i=0;i<samples.size();++i) API->object->array_vec3_set_idx(output,i,samples[i]);
    return true;
}
}
CK_DLL_SFUN(model_sample_bezier) {
    RETURN->v_int=0;
    try {
        auto input=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        auto output=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        std::vector<ProjectionPoint> controls;
        std::vector<t_CKVEC3> samples;
        if(!curveBuffers(input,output,API,controls,samples) || controls.size()!=4) return;
        RETURN->v_int=sampleCurve(output,API,samples,[&](double t) {
            const double s=1-t;
            return controls[0]*(s*s*s)+controls[1]*(3*s*s*t)+
                controls[2]*(3*s*t*t)+controls[3]*(t*t*t);
        });
    } catch(...) {}
}
CK_DLL_SFUN(model_sample_polyline) {
    RETURN->v_int=0;
    try {
        auto input=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        auto output=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        std::vector<ProjectionPoint> controls;
        std::vector<t_CKVEC3> samples;
        if(!curveBuffers(input,output,API,controls,samples)) return;
        std::vector<double> lengths(controls.size());
        for(size_t i=1;i<controls.size();++i) {
            const auto edge=controls[i]-controls[i-1];
            lengths[i]=lengths[i-1]+std::hypot(edge.x,edge.y,edge.z);
        }
        if(lengths.back()==0) return;
        size_t next=1;
        RETURN->v_int=sampleCurve(output,API,samples,[&](double t) {
            if(t==1) return controls.back();
            const auto distance=t*lengths.back();
            while(next+1<lengths.size() && lengths[next]<=distance) ++next;
            const auto local=(distance-lengths[next-1])/(lengths[next]-lengths[next-1]);
            return controls[next-1]*(1-local)+controls[next]*local;
        });
    } catch(...) {}
}
bool readNurbsKnots(Chuck_DL_Api::ArrayFloat input,size_t count,t_CKINT degree,
                    CK_DL_API API,std::vector<double> &knots) {
    if(!input || degree<1 || degree>8 || static_cast<size_t>(degree)>=count) return false;
    const auto knotCount=count+degree+1;
    if(API->object->array_float_size(input)!=static_cast<t_CKINT>(knotCount)) return false;
    knots.resize(knotCount);
    size_t repeat=0;
    for(size_t i=0;i<knotCount;++i) {
        knots[i]=API->object->array_float_get_idx(input,i);
        if(!coordinate(knots[i]) || (i && knots[i]<knots[i-1])) return false;
        repeat=i && knots[i]==knots[i-1] ? repeat+1 : 1;
        if(repeat>static_cast<size_t>(degree+1)) return false;
    }
    return knots.front()==knots[degree] && knots.back()==knots[count] &&
           knots[degree]<knots[count];
}

struct NurbsBasis {
    size_t first;
    std::array<double,9> values;
};

NurbsBasis nurbsBasis(const std::vector<double> &knots,size_t degree,double t) {
    const auto count=knots.size()-degree-1;
    const auto begin=knots[degree],end=knots[count];
    const auto parameter=t==1 ? end : begin+(end-begin)*t;
    const auto span=parameter>=end ? count-1 :
        static_cast<size_t>(std::upper_bound(knots.begin(),knots.end(),parameter)-knots.begin()-1);
    NurbsBasis basis{span-degree,{1}};
    std::array<double,9> left{},right{};
    for(size_t order=1;order<=degree;++order) {
        left[order]=parameter-knots[span+1-order];
        right[order]=knots[span+order]-parameter;
        double carry=0;
        for(size_t i=0;i<order;++i) {
            const auto width=right[i+1]+left[order-i];
            const auto value=basis.values[i];
            basis.values[i]=carry+(width>0 ? right[i+1]/width*value : 0);
            carry=width>0 ? left[order-i]/width*value : 0;
        }
        basis.values[order]=carry;
    }
    return basis;
}

CK_DLL_SFUN(model_sample_nurbs) {
    RETURN->v_int=0;
    try {
        auto input=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        auto weightsInput=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto knotsInput=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        const auto degree=GET_NEXT_INT(ARGS);
        auto output=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        std::vector<ProjectionPoint> controls;
        std::vector<t_CKVEC3> samples;
        if(!weightsInput || !curveBuffers(input,output,API,controls,samples)) return;
        const auto count=controls.size();
        std::vector<double> knots;
        if(API->object->array_float_size(weightsInput)!=static_cast<t_CKINT>(count) ||
           !readNurbsKnots(knotsInput,count,degree,API,knots)) return;
        std::vector<double> weights(count);
        for(size_t i=0;i<count;++i) {
            weights[i]=API->object->array_float_get_idx(weightsInput,i);
            if(!coordinate(weights[i]) || weights[i]<1e-9) return;
        }
        RETURN->v_int=sampleCurve(output,API,samples,[&](double t) {
            const auto basis=nurbsBasis(knots,degree,t);
            ProjectionPoint point;
            double mass=0;
            for(t_CKINT j=0;j<=degree;++j) {
                const auto index=basis.first+j;
                const auto weight=basis.values[j]*weights[index];
                point+=controls[index]*weight;
                mass+=weight;
            }
            return point/mass;
        });
    } catch(...) {}
}
CK_DLL_SFUN(model_round_polyline) {
    RETURN->v_int=0;
    try {
        auto input=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        const auto setback=GET_NEXT_FLOAT(ARGS);
        const auto segments=GET_NEXT_INT(ARGS);
        auto output=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        std::vector<ProjectionPoint> controls;
        std::vector<t_CKVEC3> samples;
        if(!coordinate(setback) || setback<=0 || segments<1 || segments>64 ||
           !curveBuffers(input,output,API,controls,samples) || controls.size()<3 ||
           samples.size()!=2+(controls.size()-2)*(segments+1)) return;
        std::vector<ProjectionPoint> directions;
        directions.reserve(controls.size()-1);
        for(size_t i=1;i<controls.size();++i) {
            const auto edge=controls[i]-controls[i-1];
            const auto length=std::hypot(edge.x,edge.y,edge.z);
            const auto used=(i==1 || i+1==controls.size()) ? setback : 2*setback;
            if(length<=used) return;
            directions.push_back(edge/length);
        }
        const auto store=[&samples](size_t index,const ProjectionPoint &point) {
            samples[index]={point.x,point.y,point.z};
        };
        store(0,controls.front());
        size_t index=1;
        for(size_t i=1;i+1<controls.size();++i) {
            const auto &corner=controls[i];
            if(directions[i-1]*directions[i]<=-1+polygonEpsilon) return;
            const auto start=corner-directions[i-1]*setback;
            const auto end=corner+directions[i]*setback;
            for(t_CKINT step=0;step<=segments;++step) {
                const double t=double(step)/segments,s=1-t;
                const auto point=start*(s*s)+corner*(2*s*t)+end*(t*t);
                if(!coordinate(point.x) || !coordinate(point.y) || !coordinate(point.z)) return;
                store(index++,point);
            }
        }
        store(index,controls.back());
        for(size_t i=0;i<samples.size();++i) API->object->array_vec3_set_idx(output,i,samples[i]);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_extrude_profile) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        auto input=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        const auto offset=GET_NEXT_VEC3(ARGS);
        if(!destination || !input || !coordinate(offset.x) ||
           !coordinate(offset.y) || !coordinate(offset.z)) return;
        const auto count=API->object->array_vec3_size(input);
        if(count<3 || count>4097) return;
        std::vector<aiVector3D> vertices;
        vertices.reserve(count);
        for(t_CKINT i=0;i<count;++i) {
            const auto point=API->object->array_vec3_get_idx(input,i);
            if(!coordinate(point.x) || !coordinate(point.y) || !coordinate(point.z)) return;
            vertices.emplace_back(point.x,point.y,point.z);
        }
        if(vertices.front()==vertices.back()) vertices.pop_back();
        if(vertices.size()<3 || vertices.size()>4096) return;
        const auto size=static_cast<unsigned>(vertices.size());
        std::vector<unsigned> indices;
        indices.reserve(2*size);
        for(unsigned i=0;i<size;++i) indices.push_back(i);
        for(unsigned i=size;i>0;--i) indices.push_back(i-1);
        const std::vector<unsigned> sizes{size,size};
        ModelState candidate;
        if(!makeMesh(&candidate,vertices,indices,&sizes)) return;
        auto *mesh=candidate.generated->mMeshes[0];
        size_t budget=20000000;
        std::vector<unsigned> triangles;
        if(!triangulatePolygon(*mesh,mesh->mFaces[0],triangles,budget)) return;
        const auto origin=projectionPoint(vertices[triangles[0]]);
        const auto normal=(projectionPoint(vertices[triangles[1]])-origin)^
                          (projectionPoint(vertices[triangles[2]])-origin);
        const ProjectionPoint direction(offset.x,offset.y,offset.z);
        if(normal*direction<0) {
            for(unsigned i=0;i<2;++i)
                std::reverse(mesh->mFaces[i].mIndices,mesh->mFaces[i].mIndices+size);
        }
        if(!extendFace(&candidate,0,0,direction,0)) return;
        *destination=std::move(candidate);
        RETURN->v_int=1;
    } catch(...) {}
}
bool appendSurfaceTriangle(const std::vector<aiVector3D> &vertices,
                           std::vector<unsigned> &indices,unsigned a,unsigned b,unsigned c) {
    const auto origin=projectionPoint(vertices[a]);
    const auto ab=projectionPoint(vertices[b])-origin;
    const auto ac=projectionPoint(vertices[c])-origin;
    if((ab^ac).SquareLength()==0) return false;
    indices.insert(indices.end(),{a,b,c});
    return true;
}

bool makeSurfaceGrid(ModelState *destination,const std::vector<aiVector3D> &vertices,
                     unsigned columns,unsigned rows,bool closed) {
    const auto spans=closed ? columns : columns-1;
    std::vector<unsigned> indices;
    indices.reserve(6*static_cast<size_t>(rows-1)*spans);
    for(unsigned row=0;row+1<rows;++row) {
        for(unsigned col=0;col<spans;++col) {
            const auto a=row*columns+col;
            const auto b=row*columns+(col+1)%columns;
            const auto c=b+columns;
            const auto d=a+columns;
            if(!appendSurfaceTriangle(vertices,indices,a,b,c) ||
               !appendSurfaceTriangle(vertices,indices,a,c,d)) return false;
        }
    }
    return makeMesh(destination,vertices,indices);
}

// Sections are consecutive rows of corresponding points. Closed rows wrap
// from the last point to the first, without a repeated endpoint.
CK_DLL_MFUN(model3d_loft_profiles) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        auto input=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        const auto width=GET_NEXT_INT(ARGS);
        const bool closed=GET_NEXT_INT(ARGS)!=0;
        if(!destination || !input || width<(closed ? 3 : 2) || width>500000) return;
        const auto count=API->object->array_vec3_size(input);
        if(count<2*width || count>1000000 || count%width) return;
        const auto columns=static_cast<unsigned>(width);
        const auto rows=static_cast<unsigned>(count/width);
        const auto spans=closed ? columns : columns-1;
        const size_t cells=static_cast<size_t>(rows-1)*spans;
        if(cells>500000) return;

        std::vector<aiVector3D> vertices;
        vertices.reserve(count);
        for(t_CKINT i=0;i<count;++i) {
            const auto point=API->object->array_vec3_get_idx(input,i);
            if(!coordinate(point.x) || !coordinate(point.y) || !coordinate(point.z)) return;
            vertices.emplace_back(point.x,point.y,point.z);
        }
        RETURN->v_int=makeSurfaceGrid(destination,vertices,columns,rows,closed);
    } catch(...) {}
}

// Sample the clamped knot domains on a rectangular grid in row-major order.
CK_DLL_MFUN(model3d_create_nurbs_surface) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        auto input=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        auto weights=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto knotsU=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto knotsV=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        const auto controlWidth=GET_NEXT_INT(ARGS);
        const auto degreeU=GET_NEXT_INT(ARGS),degreeV=GET_NEXT_INT(ARGS);
        const auto columns=GET_NEXT_INT(ARGS),rows=GET_NEXT_INT(ARGS);
        if(!destination || !input || !weights || controlWidth<2 ||
           columns<2 || rows<2 || columns>500001 || rows>500001 ||
           static_cast<int64_t>(columns)*rows>1000000 ||
           static_cast<int64_t>(columns-1)*(rows-1)>500000) return;
        const auto count=API->object->array_vec3_size(input);
        if(count<4 || count>1000000 || count%controlWidth ||
           API->object->array_float_size(weights)!=count) return;
        std::vector<double> uKnots,vKnots;
        if(!readNurbsKnots(knotsU,controlWidth,degreeU,API,uKnots) ||
           !readNurbsKnots(knotsV,count/controlWidth,degreeV,API,vKnots)) return;
        std::vector<ProjectionPoint> controls;
        std::vector<double> masses;
        controls.reserve(count);
        masses.reserve(count);
        for(t_CKINT i=0;i<count;++i) {
            const auto point=API->object->array_vec3_get_idx(input,i);
            const auto mass=API->object->array_float_get_idx(weights,i);
            if(!coordinate(point.x) || !coordinate(point.y) || !coordinate(point.z) ||
               !coordinate(mass) || mass<1e-9) return;
            controls.emplace_back(point.x,point.y,point.z);
            masses.push_back(mass);
        }
        std::vector<NurbsBasis> uSamples;
        uSamples.reserve(columns);
        for(t_CKINT col=0;col<columns;++col)
            uSamples.push_back(nurbsBasis(uKnots,degreeU,static_cast<double>(col)/(columns-1)));
        std::vector<aiVector3D> vertices;
        vertices.reserve(static_cast<size_t>(columns)*rows);
        for(t_CKINT row=0;row<rows;++row) {
            const auto v=nurbsBasis(vKnots,degreeV,static_cast<double>(row)/(rows-1));
            for(const auto &u:uSamples) {
                ProjectionPoint point;
                double mass=0;
                for(t_CKINT j=0;j<=degreeV;++j) {
                    const auto start=(v.first+j)*controlWidth+u.first;
                    for(t_CKINT i=0;i<=degreeU;++i) {
                        const auto weight=v.values[j]*u.values[i]*masses[start+i];
                        point+=controls[start+i]*weight;
                        mass+=weight;
                    }
                }
                if(mass<=0) return;
                point/=mass;
                if(!coordinate(point.x) || !coordinate(point.y) || !coordinate(point.z)) return;
                vertices.emplace_back(point.x,point.y,point.z);
            }
        }
        RETURN->v_int=makeSurfaceGrid(destination,vertices,columns,rows,false);
    } catch(...) {}
}
// Sweep an ordered profile around an axis. Full turns share the seam and
// points on the axis use one vertex regardless of angular resolution.
template<bool Screw>
void sweepProfile(Chuck_Object *SELF,void *ARGS,Chuck_DL_Return *RETURN,CK_DL_API API) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        auto input=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        const auto axisOrigin=GET_NEXT_VEC3(ARGS);
        const auto axisDirection=GET_NEXT_VEC3(ARGS);
        const double angle=GET_NEXT_FLOAT(ARGS);
        const auto segments=GET_NEXT_INT(ARGS);
        double rise=0;
        if constexpr(Screw) rise=GET_NEXT_FLOAT(ARGS);
        const double fullTurn=2*std::acos(-1.0);
        if(!destination || !input || !coordinate(axisOrigin.x) ||
           !coordinate(axisOrigin.y) || !coordinate(axisOrigin.z) ||
           !coordinate(axisDirection.x) || !coordinate(axisDirection.y) ||
           !coordinate(axisDirection.z) || !std::isfinite(angle) ||
           angle==0 || std::abs(angle)>(Screw && rise!=0 ? 64*fullTurn : fullTurn) ||
           !coordinate(rise) || segments<1 || segments>500000) return;
        const auto count=API->object->array_vec3_size(input);
        if(count<2 || count>500001 || (count-1)*static_cast<int64_t>(segments)>500000) return;
        // Every sector must subtend less than half a turn.
        if(std::abs(angle)/segments>=fullTurn/2) return;
        const bool closed=rise==0 && std::abs(angle)==fullTurn;
        const auto sectors=static_cast<unsigned>(segments);
        const auto samples=sectors+!closed;
        const ProjectionPoint origin(axisOrigin.x,axisOrigin.y,axisOrigin.z);
        ProjectionPoint axis(axisDirection.x,axisDirection.y,axisDirection.z);
        const auto length=axis.Length();
        if(length==0) return;
        axis/=length;

        std::vector<double> cosines(samples),sines(samples);
        for(unsigned j=0;j<samples;++j) {
            const auto phase=angle*j/sectors;
            cosines[j]=std::cos(phase);
            sines[j]=std::sin(phase);
        }
        struct Ring { unsigned start; bool pole; };
        std::vector<Ring> rings;
        rings.reserve(count);
        std::vector<aiVector3D> vertices;
        for(t_CKINT i=0;i<count;++i) {
            const auto point=API->object->array_vec3_get_idx(input,i);
            if(!coordinate(point.x) || !coordinate(point.y) || !coordinate(point.z)) return;
            const ProjectionPoint position(point.x,point.y,point.z);
            const auto offset=position-origin;
            const auto tangent=axis^offset;
            const bool pole=rise==0 && tangent.SquareLength()<=offset.SquareLength()*1e-24;
            if(vertices.size()+(pole ? 1 : samples)>1000000) return;
            rings.push_back({static_cast<unsigned>(vertices.size()),pole});
            if(pole) {
                vertices.emplace_back(point.x,point.y,point.z);
                continue;
            }
            const auto center=origin+axis*(offset*axis);
            const auto radial=tangent^axis;
            vertices.emplace_back(point.x,point.y,point.z);
            for(unsigned j=1;j<samples;++j) {
                const auto rotated=center+radial*cosines[j]+tangent*sines[j]+axis*(rise*j/sectors);
                if(!coordinate(rotated.x) || !coordinate(rotated.y) || !coordinate(rotated.z)) return;
                vertices.emplace_back(rotated.x,rotated.y,rotated.z);
            }
        }

        std::vector<unsigned> indices;
        indices.reserve(6*sectors*(rings.size()-1));
        const auto triangle=[&](unsigned a,unsigned b,unsigned c) {
            if(angle<0) std::swap(b,c);
            return appendSurfaceTriangle(vertices,indices,a,b,c);
        };
        for(size_t i=1;i<rings.size();++i) {
            const auto lower=rings[i-1],upper=rings[i];
            if(lower.pole && upper.pole) return;
            for(unsigned j=0;j<sectors;++j) {
                const auto next=(j+1)%samples;
                const auto a=lower.start+(lower.pole ? 0 : j);
                const auto b=lower.start+(lower.pole ? 0 : next);
                const auto c=upper.start+(upper.pole ? 0 : next);
                const auto d=upper.start+(upper.pole ? 0 : j);
                if((!lower.pole && !triangle(a,b,c)) ||
                   (!upper.pole && !triangle(a,c,d))) return;
            }
        }
        RETURN->v_int=makeMesh(destination,vertices,indices);
    } catch(...) {}
}
CK_DLL_MFUN(model3d_revolve_profile) {
    sweepProfile<false>(SELF,ARGS,RETURN,API);
}
CK_DLL_MFUN(model3d_screw_profile) {
    sweepProfile<true>(SELF,ARGS,RETURN,API);
}
// Subdivide every cell along the same body diagonal so neighboring
// tetrahedra agree on their shared faces.
bool makeImplicitSurface(ModelState *destination,const std::vector<double> &values,
                         unsigned nx,unsigned ny,unsigned nz,ProjectionPoint start,
                         ProjectionPoint step,double threshold) {
    const auto width=static_cast<unsigned>(nx),stride=static_cast<unsigned>(nx*ny);
    const auto position=[&](unsigned index) {
        return ProjectionPoint(start.x+step.x*(index%width),
                               start.y+step.y*((index%stride)/width),
                               start.z+step.z*(index/stride));
    };
    std::vector<aiVector3D> vertices;
    std::vector<unsigned> indices;
    std::unordered_map<uint64_t,unsigned> crossings;
    const auto crossing=[&](unsigned a,unsigned b) {
        if(values[a]==threshold) b=a;
        else if(values[b]==threshold) a=b;
        const auto key=(static_cast<uint64_t>(std::min(a,b))<<32)|std::max(a,b);
        const auto found=crossings.find(key);
        if(found!=crossings.end()) return found->second;
        const auto pointA=position(a),pointB=position(b);
        const auto fraction=a==b ? 0.0 : (threshold-values[a])/(values[b]-values[a]);
        const auto point=pointA+(pointB-pointA)*fraction;
        const auto index=static_cast<unsigned>(vertices.size());
        vertices.emplace_back(point.x,point.y,point.z);
        crossings.emplace(key,index);
        return index;
    };
    const auto triangle=[&](unsigned a,unsigned b,unsigned c,const ProjectionPoint &outward) {
        const auto origin=projectionPoint(vertices[a]);
        const auto normal=(projectionPoint(vertices[b])-origin)^(projectionPoint(vertices[c])-origin);
        if(normal.SquareLength()==0) return true;
        if(indices.size()>=3000000) return false;
        if(normal*outward<0) std::swap(b,c);
        indices.insert(indices.end(),{a,b,c});
        return true;
    };
    constexpr unsigned tetrahedra[6][4]{
        {0,1,3,7},{0,3,2,7},{0,2,6,7},{0,6,4,7},{0,4,5,7},{0,5,1,7}
    };
    for(unsigned z=0;z+1<nz;++z) {
        for(unsigned y=0;y+1<ny;++y) {
            for(unsigned x=0;x+1<nx;++x) {
                const auto base=z*stride+y*width+x;
                const unsigned cube[]{base,base+1,base+width,base+width+1,
                                      base+stride,base+stride+1,
                                      base+stride+width,base+stride+width+1};
                for(const auto &tet:tetrahedra) {
                    unsigned inside[4],outside[4],in=0,out=0;
                    for(auto corner:tet) {
                        const auto index=cube[corner];
                        if(values[index]>=threshold) inside[in++]=index;
                        else outside[out++]=index;
                    }
                    if(!in || !out) continue;
                    const auto outward=position(outside[0])-position(inside[0]);
                    if(in==2) {
                        const auto a=crossing(inside[0],outside[0]);
                        const auto b=crossing(inside[0],outside[1]);
                        const auto c=crossing(inside[1],outside[1]);
                        const auto d=crossing(inside[1],outside[0]);
                        if(!triangle(a,b,c,outward) || !triangle(a,c,d,outward)) return false;
                    } else {
                        const auto pivot=in==1 ? inside[0] : outside[0];
                        const auto *others=in==1 ? outside : inside;
                        const auto a=crossing(pivot,others[0]);
                        const auto b=crossing(pivot,others[1]);
                        const auto c=crossing(pivot,others[2]);
                        if(!triangle(a,b,c,outward)) return false;
                    }
                    if(vertices.size()>1000000) return false;
                }
            }
        }
    }
    return makeMesh(destination,vertices,indices);
}
CK_DLL_MFUN(model3d_create_implicit_surface) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        auto field=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        const auto nx=GET_NEXT_INT(ARGS),ny=GET_NEXT_INT(ARGS),nz=GET_NEXT_INT(ARGS);
        const auto start=GET_NEXT_VEC3(ARGS),step=GET_NEXT_VEC3(ARGS);
        const double threshold=GET_NEXT_FLOAT(ARGS);
        if(!destination || !field || nx<2 || ny<2 || nz<2 ||
           nx>500000 || ny>500000 || nz>500000 ||
           static_cast<int64_t>(nx)*ny*nz>1000000 || !coordinate(threshold)) return;
        if(!coordinate(start.x) || !coordinate(start.y) || !coordinate(start.z) ||
           !coordinate(step.x) || !coordinate(step.y) || !coordinate(step.z) ||
           step.x<=0 || step.y<=0 || step.z<=0 ||
           !coordinate(start.x+step.x*(nx-1)) || !coordinate(start.y+step.y*(ny-1)) ||
           !coordinate(start.z+step.z*(nz-1))) return;
        const auto count=nx*ny*nz;
        if(API->object->array_float_size(field)!=count) return;
        std::vector<double> values(count);
        for(t_CKINT i=0;i<count;++i) {
            values[i]=API->object->array_float_get_idx(field,i);
            if(!coordinate(values[i])) return;
        }
        RETURN->v_int=makeImplicitSurface(destination,values,nx,ny,nz,
            ProjectionPoint(start.x,start.y,start.z),ProjectionPoint(step.x,step.y,step.z),threshold);
    } catch(...) {}
}
struct TubeSegment {
    ProjectionPoint start,end;
    double startRadius,endRadius;
};

bool makeTubeSurface(ModelState *destination,const std::vector<TubeSegment> &segments,
                     double spacing) {
    if(segments.empty() || !coordinate(spacing) || spacing<=0) return false;
    ProjectionPoint lower(1e9,1e9,1e9),upper(-1e9,-1e9,-1e9);
    for(const auto &segment:segments) {
        const auto radius=std::max(segment.startRadius,segment.endRadius);
        if(!coordinate(radius) || std::min(segment.startRadius,segment.endRadius)<spacing) return false;
        for(unsigned axis=0;axis<3;++axis) {
            lower[axis]=std::min(lower[axis],std::min(segment.start[axis],segment.end[axis])-radius);
            upper[axis]=std::max(upper[axis],std::max(segment.start[axis],segment.end[axis])+radius);
        }
    }
    std::array<unsigned,3> counts{};
    size_t sampleCount=1;
    for(unsigned axis=0;axis<3;++axis) {
        lower[axis]-=1.5*spacing;
        const auto intervals=std::ceil((upper[axis]+1.5*spacing-lower[axis])/spacing);
        if(!coordinate(lower[axis]) || intervals<1 || intervals>=500000 ||
           !coordinate(lower[axis]+intervals*spacing)) return false;
        counts[axis]=static_cast<unsigned>(intervals)+1;
        sampleCount*=counts[axis];
        if(sampleCount>1000000) return false;
    }
    std::vector<double> field(sampleCount,-spacing*spacing);
    size_t budget=30000000;
    for(const auto &segment:segments) {
        std::array<unsigned,3> first{},last{};
        const auto radius=std::max(segment.startRadius,segment.endRadius)+spacing;
        for(unsigned axis=0;axis<3;++axis) {
            const auto low=(std::min(segment.start[axis],segment.end[axis])-radius-lower[axis])/spacing;
            const auto high=(std::max(segment.start[axis],segment.end[axis])+radius-lower[axis])/spacing;
            first[axis]=static_cast<unsigned>(std::max(0.0,std::floor(low)));
            last[axis]=static_cast<unsigned>(std::min(double(counts[axis]-1),std::ceil(high)));
        }
        const size_t visits=static_cast<size_t>(last[0]-first[0]+1)*
                           (last[1]-first[1]+1)*(last[2]-first[2]+1);
        if(visits>budget) return false;
        budget-=visits;
        const auto direction=segment.end-segment.start;
        const auto length=direction.SquareLength();
        for(unsigned z=first[2];z<=last[2];++z) {
            for(unsigned y=first[1];y<=last[1];++y) {
                for(unsigned x=first[0];x<=last[0];++x) {
                    const auto delta=lower+ProjectionPoint(x*spacing,y*spacing,z*spacing)-segment.start;
                    const auto t=length>0 ? std::clamp((delta*direction)/length,0.0,1.0) : 0.0;
                    const auto width=segment.startRadius+(segment.endRadius-segment.startRadius)*t;
                    auto &value=field[(z*counts[1]+y)*counts[0]+x];
                    value=std::max(value,width*width-(delta-direction*t).SquareLength());
                }
            }
        }
    }
    return makeImplicitSurface(destination,field,counts[0],counts[1],counts[2],
                               lower,ProjectionPoint(spacing,spacing,spacing),0);
}

CK_DLL_MFUN(model3d_skin_graph) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        auto vertices=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        auto edges=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto radii=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        const auto spacing=GET_NEXT_FLOAT(ARGS);
        if(!destination || !vertices || !edges || !radii) return;
        const auto count=API->object->array_vec3_size(vertices);
        const auto indexCount=API->object->array_int_size(edges);
        if(count<1 || count>4096 || indexCount<0 || indexCount>16384 || indexCount%2 ||
           API->object->array_float_size(radii)!=count) return;
        std::vector<TubeSegment> segments;
        segments.reserve(count+indexCount/2);
        for(t_CKINT i=0;i<count;++i) {
            const auto point=API->object->array_vec3_get_idx(vertices,i);
            const auto radius=API->object->array_float_get_idx(radii,i);
            if(!coordinate(point.x) || !coordinate(point.y) || !coordinate(point.z) ||
               !coordinate(radius) || radius<=0) return;
            const ProjectionPoint center(point.x,point.y,point.z);
            segments.push_back({center,center,radius,radius});
        }
        for(t_CKINT i=0;i<indexCount;i+=2) {
            const auto a=API->object->array_int_get_idx(edges,i);
            const auto b=API->object->array_int_get_idx(edges,i+1);
            if(a<0 || b<0 || a>=count || b>=count || a==b) return;
            const auto first=segments[a],last=segments[b];
            if((first.start-last.start).SquareLength()==0) return;
            segments.push_back({first.start,last.start,first.startRadius,last.startRadius});
        }
        RETURN->v_int=makeTubeSurface(destination,segments,spacing);
    } catch(...) {}
}

CK_DLL_MFUN(model3d_wireframe_from) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS);
        const auto radius=GET_NEXT_FLOAT(ARGS);
        const auto spacing=GET_NEXT_FLOAT(ARGS);
        if(!destination || !coordinate(radius) || radius<=0) return;
        const auto *mesh=meshAt(source,index);
        std::vector<MeshEdge> edges;
        if(!mesh || !mesh->mVertices || !collectMeshEdges(mesh,edges) || edges.size()>8192) return;
        std::vector<TubeSegment> segments;
        segments.reserve(edges.size());
        for(const auto &edge:edges) {
            const auto a=projectionPoint(mesh->mVertices[edge[0]]);
            const auto b=projectionPoint(mesh->mVertices[edge[1]]);
            if(!coordinate(a.x) || !coordinate(a.y) || !coordinate(a.z) ||
               !coordinate(b.x) || !coordinate(b.y) || !coordinate(b.z) ||
               (a-b).SquareLength()==0) return;
            segments.push_back({a,b,radius,radius});
        }
        RETURN->v_int=makeTubeSurface(destination,segments,spacing);
    } catch(...) {}
}

struct ContourEdge {
    PolygonPoint a,b;
    size_t first,last;
    double xAt(double y) const {
        if(y==a.y) return a.x;
        if(y==b.y) return b.x;
        return a.x+(b.x-a.x)*((y-a.y)/(b.y-a.y));
    }
};

bool simpleContours(const std::vector<ContourEdge> &edges) {
    for(size_t i=0;i<edges.size();++i) {
        const auto &a=edges[i];
        for(size_t j=i+1;j<edges.size();++j) {
            const auto &b=edges[j];
            if(a.first==b.last || a.last==b.first) continue;
            if(polygonSegmentsCross(a.a,a.b,b.a,b.b)) return false;
        }
    }
    return true;
}

bool tessellateContours(const std::vector<ContourEdge> &edges,std::vector<double> levels,
                        std::vector<aiVector3D> &vertices,std::vector<unsigned> &indices,
                        std::vector<PolygonPoint> *precise=nullptr) {
    if(!simpleContours(edges)) return false;
    std::sort(levels.begin(),levels.end());
    levels.erase(std::unique(levels.begin(),levels.end()),levels.end());
    std::map<std::pair<double,double>,unsigned> points;
    const auto vertex=[&](double x,double y) {
        const auto id=static_cast<unsigned>(vertices.size());
        const auto entry=points.emplace(std::make_pair(x,y),id);
        if(entry.second) {
            vertices.emplace_back(x,y,0);
            if(precise) precise->push_back({x,y});
        }
        return entry.first->second;
    };
    const auto rowAt=[&](double y) {
        std::vector<double> row;
        for(const auto &edge:edges) {
            if(edge.a.y==y && edge.b.y==y) {
                row.push_back(edge.a.x);
                row.push_back(edge.b.x);
            } else if(y>=std::min(edge.a.y,edge.b.y) && y<=std::max(edge.a.y,edge.b.y)) {
                row.push_back(edge.xAt(y));
            }
        }
        std::sort(row.begin(),row.end());
        row.erase(std::unique(row.begin(),row.end()),row.end());
        return row;
    };
    auto bottom=rowAt(levels.front());
    for(size_t level=1;level<levels.size();++level) {
        const auto y0=levels[level-1],y1=levels[level],mid=(y0+y1)*0.5;
        auto top=rowAt(y1);
        std::vector<const ContourEdge*> active;
        for(const auto &edge:edges)
            if(mid>std::min(edge.a.y,edge.b.y) && mid<std::max(edge.a.y,edge.b.y))
                active.push_back(&edge);
        std::sort(active.begin(),active.end(),[&](const auto *a,const auto *b) {
            return a->xAt(mid)<b->xAt(mid);
        });
        if(active.size()%2) return false;
        for(size_t i=0;i<active.size();i+=2) {
            const auto &left=*active[i],&right=*active[i+1];
            const auto center=vertex((left.xAt(mid)+right.xAt(mid))*0.5,mid);
            std::vector<unsigned> boundary;
            const auto appendRow=[&](const auto &row,double y,bool reverse) {
                const auto first=std::lower_bound(row.begin(),row.end(),left.xAt(y));
                const auto last=std::upper_bound(first,row.end(),right.xAt(y));
                if(reverse) {
                    for(auto it=last;it!=first;) boundary.push_back(vertex(*--it,y));
                } else {
                    for(auto it=first;it!=last;++it) boundary.push_back(vertex(*it,y));
                }
            };
            appendRow(bottom,y0,false);
            appendRow(top,y1,true);
            if(boundary.size()<3 || vertices.size()>1000000 ||
               indices.size()+3*boundary.size()>3000000) return false;
            for(size_t j=0;j<boundary.size();++j)
                if(!appendSurfaceTriangle(vertices,indices,center,boundary[j],
                                          boundary[(j+1)%boundary.size()])) return false;
        }
        bottom=std::move(top);
    }
    return !indices.empty();
}

bool contourBoundary(const std::vector<unsigned> &indices,std::vector<MeshEdge> &boundary) {
    struct Edge { unsigned from,to; bool interior; };
    std::map<MeshEdge,Edge> edges;
    for(size_t i=0;i<indices.size();i+=3) {
        for(unsigned j=0;j<3;++j) {
            const auto from=indices[i+j],to=indices[i+(j+1)%3];
            const auto result=edges.emplace(MeshEdge{std::min(from,to),std::max(from,to)},
                                            Edge{from,to,false});
            if(!result.second) {
                auto &edge=result.first->second;
                if(edge.interior || edge.from!=to || edge.to!=from) return false;
                edge.interior=true;
            }
        }
    }
    for(const auto &entry:edges)
        if(!entry.second.interior) boundary.push_back({entry.second.from,entry.second.to});
    return true;
}

void appendContourCaps(std::vector<aiVector3D> &vertices,std::vector<unsigned> &indices,
                       ai_real depth) {
    const auto capSize=indices.size();
    const auto offset=static_cast<unsigned>(vertices.size());
    for(unsigned i=0;i<offset;++i) {
        const auto point=vertices[i];
        vertices.emplace_back(point.x,point.y,depth);
    }
    for(size_t i=0;i<capSize;i+=3) {
        const auto a=indices[i],b=indices[i+1],c=indices[i+2];
        indices.insert(indices.end(),{a+offset,b+offset,c+offset});
        std::swap(indices[i+1],indices[i+2]);
    }
}

bool extrudeContourMesh(std::vector<aiVector3D> &vertices,std::vector<unsigned> &indices,
                        ai_real depth) {
    if(vertices.size()>500000 || indices.size()>1500000) return false;
    std::vector<MeshEdge> boundary;
    if(!contourBoundary(indices,boundary) || 2*indices.size()+6*boundary.size()>3000000) return false;
    const auto offset=static_cast<unsigned>(vertices.size());
    vertices.reserve(2*offset);
    indices.reserve(2*indices.size()+6*boundary.size());
    appendContourCaps(vertices,indices,depth);
    for(const auto &edge:boundary) {
        const auto a=edge[0],b=edge[1];
        indices.insert(indices.end(),{a,b,b+offset,a,b+offset,a+offset});
    }
    return true;
}

bool insetContourEdges(const std::vector<ContourEdge> &edges,double radius,
                       std::vector<ContourEdge> &inset,std::vector<double> &levels) {
    if(!simpleContours(edges)) return false;
    std::vector<PolygonPoint> points(edges.size());
    for(size_t first=0;first<edges.size();) {
        auto end=first+1;
        while(edges[end-1].last!=first) ++end;
        double area=0;
        const auto origin=edges[first].a;
        for(size_t i=first;i<end;++i) area+=turn(origin,edges[i].a,edges[i].b);
        if(area==0) return false;
        bool hole=false;
        for(size_t i=0;i<edges.size();++i) {
            if(i>=first && i<end) continue;
            const auto &edge=edges[i];
            if((edge.a.y>origin.y)!=(edge.b.y>origin.y) && edge.xAt(origin.y)>origin.x)
                hole=!hole;
        }
        const double shift=(hole==(area>0)) ? -radius : radius;
        for(size_t i=first;i<end;++i) {
            const auto &previous=edges[i==first ? end-1 : i-1];
            const auto &next=edges[i];
            const auto ax=previous.b.x-previous.a.x,ay=previous.b.y-previous.a.y;
            const auto bx=next.b.x-next.a.x,by=next.b.y-next.a.y;
            const auto aLength=std::hypot(ax,ay),bLength=std::hypot(bx,by);
            const auto dot=(ax/aLength)*(bx/bLength)+(ay/aLength)*(by/bLength);
            if(1+dot<=polygonEpsilon) return false;
            const auto distance=shift/(1+dot);
            const auto x=next.a.x-distance*(ay/aLength+by/bLength);
            const auto y=next.a.y+distance*(ax/aLength+bx/bLength);
            if(!coordinate(x) || !coordinate(y)) return false;
            points[i]={static_cast<ai_real>(x),static_cast<ai_real>(y)};
            levels.push_back(points[i].y);
        }
        first=end;
    }
    for(const auto &edge:edges) {
        const auto a=points[edge.first],b=points[edge.last];
        if((edge.b.x-edge.a.x)*(b.x-a.x)+(edge.b.y-edge.a.y)*(b.y-a.y)<=0) return false;
        inset.push_back({a,b,edge.first,edge.last});
    }
    // Reject offsets that intersect a non-adjacent original edge or sweep
    // a corner across another contour boundary.
    for(size_t i=0;i<edges.size();++i) {
        const auto &edge=edges[i];
        for(size_t j=0;j<edges.size();++j) {
            if(i==j || edge.first==edges[j].last || edge.last==edges[j].first) continue;
            if(polygonSegmentsCross(inset[i].a,inset[i].b,edges[j].a,edges[j].b) ||
               polygonSegmentsCross(edge.a,inset[i].a,edges[j].a,edges[j].b) ||
               polygonSegmentsCross(edge.a,inset[i].a,inset[j].a,inset[j].b) ||
               polygonSegmentsCross(edge.a,inset[i].a,edges[j].a,inset[j].a)) return false;
        }
    }
    return true;
}

bool bevelContourMesh(const std::vector<ContourEdge> &edges,ai_real depth,double radius,
                      unsigned steps,double profile,std::vector<aiVector3D> &vertices,
                      std::vector<unsigned> &indices) {
    std::vector<ContourEdge> inset;
    std::vector<double> levels;
    std::vector<PolygonPoint> precise;
    if(!insetContourEdges(edges,radius,inset,levels) ||
       !tessellateContours(inset,std::move(levels),vertices,indices,&precise)) return false;
    std::vector<MeshEdge> boundary;
    if(!contourBoundary(indices,boundary) || boundary.empty() ||
       boundary.size()*inset.size()>20000000 ||
       2*indices.size()+6*(2*steps+1)*boundary.size()>3000000 ||
       2*vertices.size()+2*steps*boundary.size()>1000000) return false;

    const auto capSize=static_cast<unsigned>(vertices.size());
    std::vector<PolygonPoint> original(capSize);
    std::vector<unsigned> mapped(capSize,capSize), rim;
    for(const auto &edge:boundary) {
        const auto id=edge[0];
        if(mapped[id]!=capSize) return false;
        const auto point=precise[id];
        bool found=false;
        for(size_t i=0;i<inset.size();++i) {
            const auto &line=inset[i];
            const auto dx=line.b.x-line.a.x,dy=line.b.y-line.a.y;
            const auto scale=std::max(std::abs(dx),std::abs(dy));
            if(std::abs(turn(line.a,line.b,point))>polygonEpsilon*scale ||
               !onPolygonSegment(line.a,line.b,point)) continue;
            const auto t=std::clamp(std::abs(dx)>=std::abs(dy) ?
                                    (point.x-line.a.x)/dx : (point.y-line.a.y)/dy,0.0,1.0);
            const auto &source=edges[i];
            original[id]={source.a.x+(source.b.x-source.a.x)*t,
                          source.a.y+(source.b.y-source.a.y)*t};
            found=true;
            break;
        }
        if(!found) return false;
        mapped[id]=static_cast<unsigned>(rim.size());
        rim.push_back(id);
    }
    appendContourCaps(vertices,indices,depth);
    const auto width=static_cast<unsigned>(rim.size());
    const auto row=[&](unsigned layer,unsigned id) {
        if(layer==0) return id;
        if(layer==2*steps+1) return id+capSize;
        return 2*capSize+(layer-1)*width+mapped[id];
    };
    for(unsigned layer=1;layer<=2*steps;++layer) {
        const bool upper=layer>steps;
        const double t=double(upper ? 2*steps+1-layer : layer)/steps;
        const double bend=profile*t*(1-t);
        const double outward=t-bend;
        const double rise=radius*(t+bend);
        for(auto id:rim) {
            const auto a=precise[id],b=original[id];
            vertices.emplace_back(a.x+(b.x-a.x)*outward,a.y+(b.y-a.y)*outward,
                                  upper ? depth-rise : rise);
        }
    }
    for(unsigned layer=0;layer<=2*steps;++layer) {
        for(const auto &edge:boundary) {
            const auto a=row(layer,edge[0]),b=row(layer,edge[1]);
            const auto c=row(layer+1,edge[1]),d=row(layer+1,edge[0]);
            if(!appendSurfaceTriangle(vertices,indices,a,b,c) ||
               !appendSurfaceTriangle(vertices,indices,a,c,d)) return false;
        }
    }
    return true;
}

template<bool Extrude,bool Bevel=false>
void createContourMesh(Chuck_Object *SELF,void *ARGS,Chuck_DL_Return *RETURN,CK_DL_API API) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        auto xy=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto sizes=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!destination || !xy || !sizes) return;
        ai_real depth=0;
        double radius=0,profile=0;
        t_CKINT steps=0;
        if constexpr(Extrude) {
            const auto requested=GET_NEXT_FLOAT(ARGS);
            if(!coordinate(requested) || requested<=0) return;
            depth=static_cast<ai_real>(requested);
            if(depth<=0) return;
        }
        if constexpr(Bevel) {
            radius=GET_NEXT_FLOAT(ARGS);
            steps=GET_NEXT_INT(ARGS);
            profile=GET_NEXT_FLOAT(ARGS);
            if(!coordinate(radius) || radius<=0 || radius>=depth*0.5 ||
               steps<1 || steps>64 || !std::isfinite(profile) || profile<0 || profile>1) return;
        }
        const auto length=API->object->array_float_size(xy);
        const auto loops=API->object->array_int_size(sizes);
        if(length<6 || length>8192 || length%2 || loops<1 || loops>length/6) return;
        std::vector<PolygonPoint> points;
        std::vector<double> levels;
        for(t_CKINT i=0;i<length;i+=2) {
            const auto x=API->object->array_float_get_idx(xy,i);
            const auto y=API->object->array_float_get_idx(xy,i+1);
            if(!coordinate(x) || !coordinate(y)) return;
            points.push_back({x,y});
            levels.push_back(y);
        }
        std::vector<ContourEdge> edges;
        size_t offset=0;
        for(t_CKINT i=0;i<loops;++i) {
            const auto size=API->object->array_int_get_idx(sizes,i);
            if(size<3 || static_cast<size_t>(size)>points.size()-offset) return;
            for(t_CKINT j=0;j<size;++j) {
                const auto a=offset+j,b=offset+(j+1)%size;
                if(points[a].x==points[b].x && points[a].y==points[b].y) return;
                edges.push_back({points[a],points[b],a,b});
            }
            offset+=size;
        }
        if(offset!=points.size()) return;
        std::vector<aiVector3D> vertices;
        std::vector<unsigned> indices;
        if constexpr(Bevel) {
            if(!bevelContourMesh(edges,depth,radius,steps,profile,vertices,indices)) return;
        } else {
            if(!tessellateContours(edges,std::move(levels),vertices,indices)) return;
            if constexpr(Extrude) {
                if(!extrudeContourMesh(vertices,indices,depth)) return;
            }
        }
        RETURN->v_int=makeMesh(destination,vertices,indices);
    } catch(...) {}
}

CK_DLL_MFUN(model3d_create_contour_mesh) {
    createContourMesh<false>(SELF,ARGS,RETURN,API);
}
CK_DLL_MFUN(model3d_extrude_contours) {
    createContourMesh<true>(SELF,ARGS,RETURN,API);
}
CK_DLL_MFUN(model3d_bevel_contours) {
    createContourMesh<true,true>(SELF,ARGS,RETURN,API);
}

CK_DLL_MFUN(model3d_solidify_from) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS);
        const auto thickness=GET_NEXT_FLOAT(ARGS);
        if(!destination || !source || !coordinate(thickness) || thickness<=0) return;
        const auto *mesh=meshAt(source,index);
        const auto count=triangulatedFaceCount(mesh);
        if(count<1 || count>500000 || mesh->mNumVertices>500000 ||
           mesh->mNumBones || mesh->mNumAnimMeshes) return;
        std::vector<unsigned> indices;
        if(!triangleBuffers(*mesh,count,indices)) return;
        std::vector<MeshEdge> boundary;
        if(!contourBoundary(indices,boundary) || 2*indices.size()+6*boundary.size()>3000000) return;
        auto normals=smoothMeshNormals(mesh);
        if(!normals) return;
        const auto width=mesh->mNumVertices;
        std::vector<unsigned> sources;
        sources.reserve(width);
        auto positions=std::make_unique<aiVector3D[]>(2*width);
        for(unsigned i=0;i<width;++i) {
            const auto outer=projectionPoint(mesh->mVertices[i]);
            const auto point=outer-projectionPoint(normals[i])*thickness;
            if(!coordinate(outer.x) || !coordinate(outer.y) || !coordinate(outer.z) ||
               !coordinate(point.x) || !coordinate(point.y) || !coordinate(point.z)) return;
            positions[i]=mesh->mVertices[i];
            positions[i+width]=aiVector3D(point.x,point.y,point.z);
            if(positions[i]==positions[i+width]) return;
            sources.push_back(i);
        }
        ModelState candidate;
        if(!copyStaticMesh(candidate,*source,index,true)) return;
        const auto triangles=indices.size();
        indices.reserve(2*triangles+6*boundary.size());
        for(size_t i=0;i<triangles;i+=3) {
            const auto a=indices[i],b=indices[i+1],c=indices[i+2];
            const auto u=projectionPoint(positions[b])-projectionPoint(positions[a]);
            const auto v=projectionPoint(positions[c])-projectionPoint(positions[a]);
            const auto innerU=projectionPoint(positions[b+width])-projectionPoint(positions[a+width]);
            const auto innerV=projectionPoint(positions[c+width])-projectionPoint(positions[a+width]);
            if(((u^v)*(innerU^innerV))<=0) return;
            indices.insert(indices.end(),{a+width,c+width,b+width});
        }
        for(const auto &edge:boundary) {
            const auto a=edge[0],b=edge[1];
            indices.insert(indices.end(),{b,a,a+width,b,a+width,b+width});
        }
        auto faces=std::make_unique<aiFace[]>(indices.size()/3);
        for(size_t i=0;i<indices.size();i+=3) {
            const auto p=projectionPoint(positions[indices[i]]);
            const auto u=projectionPoint(positions[indices[i+1]])-p;
            const auto v=projectionPoint(positions[indices[i+2]])-p;
            if((u^v).SquareLength()==0) return;
            auto &face=faces[i/3];
            face.mNumIndices=3;
            face.mIndices=new unsigned[3]{indices[i],indices[i+1],indices[i+2]};
        }
        auto *copy=candidate.generated->mMeshes[0];
        for(auto &uv:copy->mTextureCoords)
            replaceVertexData(uv,duplicateVertexData(uv,width,sources));
        for(auto &colors:copy->mColors)
            replaceVertexData(colors,duplicateVertexData(colors,width,sources));
        invalidateNormals(copy);
        replaceVertexData(copy->mVertices,std::move(positions));
        replaceVertexData(copy->mFaces,std::move(faces));
        copy->mNumVertices=2*width;
        copy->mNumFaces=indices.size()/3;
        copy->mPrimitiveTypes=aiPrimitiveType_TRIANGLE;
        *destination=std::move(candidate);
        RETURN->v_int=1;
    } catch(...) {}
}

CK_DLL_MFUN(model3d_build_mesh_from) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS);
        const auto count=GET_NEXT_INT(ARGS);
        if(!destination || !source || count<0) return;
        const auto *mesh=meshAt(source,index);
        if(!mesh || mesh->mNumBones || mesh->mNumAnimMeshes || count>mesh->mNumFaces) return;
        ModelState candidate;
        if(count>0) {
            if(!copyStaticMesh(candidate,*source,index,true)) return;
            auto *copy=candidate.generated->mMeshes[0];
            const auto missing=copy->mNumVertices;
            std::vector<unsigned> remap(missing,missing),keep;
            auto faces=std::make_unique<aiFace[]>(count);
            unsigned types=0;
            size_t corners=0;
            for(t_CKINT i=0;i<count;++i) {
                const auto &original=copy->mFaces[i];
                auto &face=faces[i];
                face.mNumIndices=original.mNumIndices;
                corners+=face.mNumIndices;
                if(corners>3000000) return;
                face.mIndices=new unsigned[face.mNumIndices];
                for(unsigned j=0;j<face.mNumIndices;++j) {
                    const auto vertex=original.mIndices[j];
                    if(vertex>=missing) return;
                    if(remap[vertex]==missing) {
                        remap[vertex]=keep.size();
                        keep.push_back(vertex);
                    }
                    face.mIndices[j]=remap[vertex];
                }
                types|=face.mNumIndices==3 ? aiPrimitiveType_TRIANGLE : aiPrimitiveType_POLYGON;
            }
            for(auto **data:{&copy->mVertices,&copy->mNormals,&copy->mTangents,&copy->mBitangents})
                replaceVertexData(*data,compactVertexData(*data,keep));
            for(auto &uv:copy->mTextureCoords)
                replaceVertexData(uv,compactVertexData(uv,keep));
            for(auto &colors:copy->mColors)
                replaceVertexData(colors,compactVertexData(colors,keep));
            replaceVertexData(copy->mFaces,std::move(faces));
            copy->mNumVertices=keep.size();
            copy->mNumFaces=count;
            copy->mPrimitiveTypes=types;
        }
        *destination=std::move(candidate);
        RETURN->v_int=1;
    } catch(...) {}
}

CK_DLL_MFUN(model3d_remesh_from) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS);
        const double spacing=GET_NEXT_FLOAT(ARGS);
        if(!destination || !source || !coordinate(spacing) || spacing<=0) return;
        const auto *mesh=meshAt(source,index);
        const auto count=triangulatedFaceCount(mesh);
        if(count<1 || count>100000 || mesh->mNumBones || mesh->mNumAnimMeshes) return;
        std::vector<unsigned> corners;
        std::vector<MeshEdge> boundary;
        if(!triangleBuffers(*mesh,count,corners) || !contourBoundary(corners,boundary) ||
           !boundary.empty()) return;
        ProjectionPoint lower(1e9,1e9,1e9),upper(-1e9,-1e9,-1e9);
        std::vector<ProjectionTriangle> triangles;
        triangles.reserve(count);
        for(size_t i=0;i<corners.size();i+=3) {
            const auto a=projectionPoint(mesh->mVertices[corners[i]]);
            const auto b=projectionPoint(mesh->mVertices[corners[i+1]]);
            const auto c=projectionPoint(mesh->mVertices[corners[i+2]]);
            const auto normal=(b-a)^(c-a);
            if(normal.SquareLength()==0) return;
            for(const auto &point:{a,b,c}) {
                for(unsigned axis=0;axis<3;++axis) {
                    if(!coordinate(point[axis])) return;
                    lower[axis]=std::min(lower[axis],point[axis]);
                    upper[axis]=std::max(upper[axis],point[axis]);
                }
            }
            triangles.push_back({a,b,c,normal,normal.SquareLength()});
        }
        std::array<unsigned,3> dims{};
        size_t total=1;
        for(unsigned axis=0;axis<3;++axis) {
            lower[axis]-=1.5*spacing;
            const auto intervals=std::ceil((upper[axis]+1.5*spacing-lower[axis])/spacing);
            if(!coordinate(lower[axis]) || intervals<1 || intervals>=500000 ||
               !coordinate(lower[axis]+intervals*spacing)) return;
            dims[axis]=static_cast<unsigned>(intervals)+1;
            total*=dims[axis];
            if(total>1000000 || total>6000000/static_cast<size_t>(count)) return;
        }
        const auto pi=std::acos(-1.0);
        std::vector<double> field;
        field.reserve(total);
        for(unsigned z=0;z<dims[2];++z) {
            for(unsigned y=0;y<dims[1];++y) {
                for(unsigned x=0;x<dims[0];++x) {
                    const auto point=lower+ProjectionPoint(x*spacing,y*spacing,z*spacing);
                    double winding=0,distance=std::numeric_limits<double>::infinity();
                    for(const auto &tri:triangles) {
                        const auto a=tri.a-point,b=tri.b-point,c=tri.c-point;
                        const auto na=a.Length(),nb=b.Length(),nc=c.Length();
                        winding+=std::atan2(a*(b^c),na*nb*nc+(a*b)*nc+(b*c)*na+(c*a)*nb);
                        distance=std::min(distance,(point-tri.closest(point)).SquareLength());
                    }
                    const auto signedDistance=std::sqrt(distance);
                    field.push_back(std::abs(winding)>pi ? signedDistance : -signedDistance);
                }
            }
        }
        ModelState output,candidate;
        if(!makeImplicitSurface(&output,field,dims[0],dims[1],dims[2],lower,
                                ProjectionPoint(spacing,spacing,spacing),0) ||
           !copyStaticMesh(candidate,*source,index,true)) return;
        std::swap(candidate.generated->mMeshes[0],output.generated->mMeshes[0]);
        *destination=std::move(candidate);
        RETURN->v_int=1;
    } catch(...) {}
}

CK_DLL_MFUN(model3d_decimate_from) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS);
        const double cell=GET_NEXT_FLOAT(ARGS);
        if(!destination || !source || !coordinate(cell) || cell<=0) return;
        ModelState candidate;
        if(!copyStaticMesh(candidate,*source,index,true)) return;
        auto *mesh=candidate.generated->mMeshes[0];
        ProjectionPoint lower(1e9,1e9,1e9);
        for(unsigned i=0;i<mesh->mNumVertices;++i) {
            for(unsigned axis=0;axis<3;++axis) {
                const auto point=mesh->mVertices[i][axis];
                if(!coordinate(point)) return;
                lower[axis]=std::min(lower[axis],double(point));
            }
        }
        std::map<std::array<double,3>,unsigned> clusters;
        std::vector<unsigned> representative(mesh->mNumVertices);
        for(unsigned i=0;i<mesh->mNumVertices;++i) {
            std::array<double,3> key;
            for(unsigned axis=0;axis<3;++axis) {
                const auto bin=(mesh->mVertices[i][axis]-lower[axis])/cell;
                if(!std::isfinite(bin) || bin>0x1p52) return;
                key[axis]=std::floor(bin);
            }
            representative[i]=clusters.try_emplace(key,i).first->second;
        }
        if(compactMeshVertices(*mesh,representative,false)<0) return;
        *destination=std::move(candidate);
        RETURN->v_int=1;
    } catch(...) {}
}

CK_DLL_MFUN(model3d_weld_from) {
    RETURN->v_int=-1;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS);
        if(!destination || !source) return;
        ModelState candidate;
        if(!copyStaticMesh(candidate,*source,index,true)) return;
        const auto removed=weldStaticVertices(candidate.generated->mMeshes[0]);
        if(removed<0) return;
        *destination=std::move(candidate);
        RETURN->v_int=removed;
    } catch(...) {}
}

template<bool Explicit>
void splitModelEdges(Chuck_Object *SELF,void *ARGS,Chuck_DL_Return *RETURN,CK_DL_API API) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS);
        double angle=0;
        Chuck_DL_Api::ArrayInt requested=nullptr;
        if constexpr(Explicit) requested=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        else angle=GET_NEXT_FLOAT(ARGS);
        if(!destination || !source || !std::isfinite(angle) || angle<0 ||
           angle>std::acos(-1.0)) return;
        ModelState candidate;
        if(!copyStaticMesh(candidate,*source,index,true)) return;
        auto *mesh=candidate.generated->mMeshes[0];
        const auto key=[](unsigned a,unsigned b) {
            return (uint64_t(std::min(a,b))<<32)|std::max(a,b);
        };
        std::unordered_set<uint64_t> seams,found;
        if constexpr(Explicit) {
            if(!requested) return;
            const auto count=API->object->array_int_size(requested);
            if(count<0 || count>3000000 || count%2) return;
            for(t_CKINT i=0;i<count;i+=2) {
                const auto a=API->object->array_int_get_idx(requested,i);
                const auto b=API->object->array_int_get_idx(requested,i+1);
                if(a<0 || b<0 || a==b || a>=mesh->mNumVertices || b>=mesh->mNumVertices ||
                   !seams.emplace(key(a,b)).second) return;
            }
        }
        std::vector<unsigned> offsets{0};
        std::vector<ProjectionPoint> normals;
        normals.reserve(mesh->mNumFaces);
        for(unsigned i=0;i<mesh->mNumFaces;++i) {
            const auto &face=mesh->mFaces[i];
            offsets.push_back(offsets.back()+face.mNumIndices);
            if(offsets.back()>3000000) return;
            for(unsigned j=0;j<face.mNumIndices;++j)
                if(face.mIndices[j]>=mesh->mNumVertices) return;
            const auto origin=projectionPoint(mesh->mVertices[face.mIndices[0]]);
            ProjectionPoint normal;
            for(unsigned j=1;j+1<face.mNumIndices;++j) {
                const auto a=projectionPoint(mesh->mVertices[face.mIndices[j]])-origin;
                const auto b=projectionPoint(mesh->mVertices[face.mIndices[j+1]])-origin;
                normal+=a^b;
            }
            const auto length=normal.Length();
            if(!std::isfinite(length) || length==0) return;
            normals.push_back(normal/length);
        }
        std::vector<unsigned> parent(offsets.back());
        for(unsigned i=0;i<parent.size();++i) parent[i]=i;
        const auto root=[&](unsigned corner) {
            while(corner!=parent[corner]) {
                parent[corner]=parent[parent[corner]];
                corner=parent[corner];
            }
            return corner;
        };
        struct EdgeUse { unsigned face,from,to; bool seen; };
        std::map<MeshEdge,EdgeUse> edges;
        const auto threshold=std::cos(angle);
        for(unsigned i=0;i<mesh->mNumFaces;++i) {
            const auto &face=mesh->mFaces[i];
            for(unsigned j=0;j<face.mNumIndices;++j) {
                const auto next=(j+1)%face.mNumIndices;
                const auto a=face.mIndices[j],b=face.mIndices[next];
                if(a==b) return;
                const auto from=offsets[i]+j,to=offsets[i]+next;
                const auto entry=edges.emplace(MeshEdge{std::min(a,b),std::max(a,b)},
                    EdgeUse{i,a<b ? from : to,a<b ? to : from,false});
                bool marked=false;
                if constexpr(Explicit) {
                    const auto edge=key(a,b);
                    marked=seams.count(edge)!=0;
                    if(marked) found.insert(edge);
                }
                if(entry.second) continue;
                auto &other=entry.first->second;
                if(other.seen || other.face==i) return;
                other.seen=true;
                if(Explicit ? !marked : normals[i]*normals[other.face]>=threshold-1e-12) {
                    parent[root(a<b ? from : to)]=root(other.from);
                    parent[root(a<b ? to : from)]=root(other.to);
                }
            }
        }
        if constexpr(Explicit) {
            if(found.size()!=seams.size()) return;
        }
        const auto missing=static_cast<unsigned>(parent.size());
        std::vector<unsigned> mapped(missing,missing),keep;
        for(unsigned i=0;i<mesh->mNumFaces;++i) {
            auto &face=mesh->mFaces[i];
            for(unsigned j=0;j<face.mNumIndices;++j) {
                const auto group=root(offsets[i]+j);
                if(mapped[group]==missing) {
                    if(keep.size()>=1000000) return;
                    mapped[group]=keep.size();
                    keep.push_back(face.mIndices[j]);
                }
                face.mIndices[j]=mapped[group];
            }
        }
        replaceVertexData(mesh->mVertices,compactVertexData(mesh->mVertices,keep));
        for(auto &uv:mesh->mTextureCoords)
            replaceVertexData(uv,compactVertexData(uv,keep));
        for(auto &colors:mesh->mColors)
            replaceVertexData(colors,compactVertexData(colors,keep));
        mesh->mNumVertices=keep.size();
        invalidateNormals(mesh);
        *destination=std::move(candidate);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_edge_split_from) {
    splitModelEdges<false>(SELF,ARGS,RETURN,API);
}
CK_DLL_MFUN(model3d_uv_seams_from) {
    splitModelEdges<true>(SELF,ARGS,RETURN,API);
}

CK_DLL_MFUN(model3d_multires_from) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS),level=GET_NEXT_INT(ARGS);
        if(!destination || !source || level<0 || level>8) return;
        ModelState candidate;
        if(!copyStaticMesh(candidate,*source,index,true)) return;
        for(t_CKINT i=0;i<level;++i)
            if(!rewriteTriangles(&candidate,0,true)) return;
        *destination=std::move(candidate);
        RETURN->v_int=1;
    } catch(...) {}
}

struct PlacementSample {
    ProjectionPoint point,normal;
};

double placementRandom(std::mt19937_64 &random) {
    return static_cast<double>(random()>>11)*0x1p-53;
}

template<class Draw>
bool samplePlacements(t_CKINT count,t_CKINT seed,double separation,Draw draw,
                      std::vector<PlacementSample> &samples) {
    if(count<1 || count>16384 || !coordinate(separation) || separation<0) return false;
    std::mt19937_64 random(static_cast<uint64_t>(seed));
    samples.reserve(count);
    if(separation==0) {
        for(t_CKINT i=0;i<count;++i) samples.push_back(draw(random));
        return true;
    }
    using Cell=std::array<int64_t,3>;
    std::map<Cell,std::vector<unsigned>> cells;
    const auto origin=draw(random);
    const auto distanceSquared=separation*separation;
    if(distanceSquared==0) return false;
    for(t_CKINT attempt=0;attempt<64*count && samples.size()<static_cast<size_t>(count);++attempt) {
        const auto next=attempt==0 ? origin : draw(random);
        const auto offset=next.point-origin.point;
        Cell cell{};
        for(unsigned axis=0;axis<3;++axis) {
            const auto index=std::floor(offset[axis]/separation);
            if(!std::isfinite(index) || std::abs(index)>0x1p50) return false;
            cell[axis]=static_cast<int64_t>(index);
        }
        bool clear=true;
        for(int x=-1;x<=1 && clear;++x) {
            for(int y=-1;y<=1 && clear;++y) {
                for(int z=-1;z<=1 && clear;++z) {
                    const auto found=cells.find({cell[0]+x,cell[1]+y,cell[2]+z});
                    if(found==cells.end()) continue;
                    for(auto i:found->second) {
                        if((samples[i].point-next.point).SquareLength()<distanceSquared) {
                            clear=false;
                            break;
                        }
                    }
                }
            }
        }
        if(clear) {
            cells[cell].push_back(samples.size());
            samples.push_back(next);
        }
    }
    return samples.size()==static_cast<size_t>(count);
}

bool validDeformPoint(const ProjectionPoint &p) {
    return coordinate(p.x) && coordinate(p.y) && coordinate(p.z);
}

CK_DLL_SFUN(model_sample_texture_field) {
    RETURN->v_float=std::numeric_limits<t_CKFLOAT>::quiet_NaN();
    const auto kind=GET_NEXT_INT(ARGS);
    const auto p=GET_NEXT_VEC3(ARGS);
    const auto seed=static_cast<uint64_t>(GET_NEXT_INT(ARGS));
    const auto parameter=GET_NEXT_FLOAT(ARGS);
    if(kind<0 || kind>8 || !coordinate(p.x) || !coordinate(p.y) || !coordinate(p.z) ||
       !coordinate(parameter) || (kind==3 && (parameter<0 || parameter>0.5)) ||
       (kind==8 && (parameter<=0 || parameter>64))) return;
    using namespace media_noise;
    const auto x=static_cast<int64_t>(std::floor(p.x));
    const auto y=static_cast<int64_t>(std::floor(p.y));
    const auto z=static_cast<int64_t>(std::floor(p.z));
    const auto turn=2*std::acos(-1.0);
    double value=0;
    switch(kind) {
        case 0: value=perlin(p.x,p.y,p.z,seed); break;
        case 1: {
            double best=3;
            for(int k=-2;k<=2;++k) for(int j=-2;j<=2;++j) for(int i=-2;i<=2;++i) {
                const auto key=hash(x+i,y+j,z+k,seed);
                const auto dx=(x+i)+media_noise::unit(key)-p.x;
                const auto dy=(y+j)+media_noise::unit(mix(key))-p.y;
                const auto dz=(z+k)+media_noise::unit(mix(mix(key)))-p.z;
                best=std::min(best,dx*dx+dy*dy+dz*dz);
            }
            value=std::sqrt(best/3);
            break;
        }
        case 2: value=0.5+0.5*std::sin(turn*std::remainder(p.x,1.0)+parameter); break;
        case 3: {
            const auto brickX=p.x+0.5*(y%2);
            const auto u=brickX-std::floor(brickX),v=p.y-y;
            value=std::min({u,1-u,v,1-v})>=parameter ? 1.0 : 0.0;
            break;
        }
        case 4: value=std::abs((x+y+z)%2); break;
        case 5: value=std::clamp(p.x,0.0,1.0); break;
        case 6: value=media_noise::unit(hash(x,y,z,seed)); break;
        case 7: value=0.5+0.5*std::sin(turn*p.x+std::cos(turn*p.y+std::sin(turn*p.z+parameter))); break;
        case 8: {
            double sum=0,mass=0;
            for(int k=-1;k<=1;++k) for(int j=-1;j<=1;++j) for(int i=-1;i<=1;++i) {
                const auto key=hash(x+i,y+j,z+k,seed);
                const auto dx=x+i+media_noise::unit(key)-p.x;
                const auto dy=y+j+media_noise::unit(mix(key))-p.y;
                const auto dz=z+k+media_noise::unit(mix(mix(key)))-p.z;
                const auto length=std::hypot(dx,dy,dz);
                if(length>=1) continue;
                const auto envelope=std::exp(-4*length*length)*(1-length);
                const auto angle=turn*media_noise::unit(mix(key+1));
                const auto phase=turn*media_noise::unit(mix(key+2));
                sum+=envelope*std::cos(turn*parameter*(dx*std::cos(angle)+dy*std::sin(angle))+phase);
                mass+=envelope;
            }
            value=mass>0 ? 0.5+0.5*sum/mass : 0.5;
            break;
        }
    }
    RETURN->v_float=std::clamp(value,0.0,1.0);
}

CK_DLL_SFUN(model_sample_box_placements) {
    RETURN->v_int=0;
    try {
        const auto a=GET_NEXT_VEC3(ARGS),b=GET_NEXT_VEC3(ARGS);
        const auto seed=GET_NEXT_INT(ARGS);
        const auto separation=GET_NEXT_FLOAT(ARGS);
        auto output=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        const ProjectionPoint low(a.x,a.y,a.z),high(b.x,b.y,b.z);
        if(!output || !validDeformPoint(low) || !validDeformPoint(high) ||
           low.x>high.x || low.y>high.y || low.z>high.z) return;
        std::vector<PlacementSample> samples;
        const auto span=high-low;
        const auto draw=[&](std::mt19937_64 &random) {
            const auto x=placementRandom(random),y=placementRandom(random),z=placementRandom(random);
            return PlacementSample{low+ProjectionPoint(span.x*x,span.y*y,span.z*z),{}};
        };
        if(!samplePlacements(API->object->array_vec3_size(output),seed,separation,draw,samples)) return;
        for(size_t i=0;i<samples.size();++i) {
            const auto p=samples[i].point;
            API->object->array_vec3_set_idx(output,i,{p.x,p.y,p.z});
        }
        RETURN->v_int=1;
    } catch(...) {}
}

CK_DLL_MFUN(model_sample_surface_placements) {
    RETURN->v_int=0;
    try {
        const auto *source=modelState(SELF,API);
        const auto index=GET_NEXT_INT(ARGS),seed=GET_NEXT_INT(ARGS);
        const auto separation=GET_NEXT_FLOAT(ARGS);
        auto output=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        auto normals=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        if(!output || !normals || output==normals) return;
        const auto outputCount=API->object->array_vec3_size(output);
        if(outputCount<1 || outputCount>16384 || API->object->array_vec3_size(normals)!=outputCount) return;
        const auto *mesh=meshAt(source,index);
        const auto count=triangulatedFaceCount(mesh);
        if(count<1) return;
        std::vector<unsigned> indices;
        if(!triangleBuffers(*mesh,count,indices,true)) return;
        struct Triangle { ProjectionPoint origin,u,v,normal; double areaSum; };
        std::vector<Triangle> triangles;
        triangles.reserve(count);
        double totalArea=0;
        for(size_t i=0;i<indices.size();i+=3) {
            const auto a=projectionPoint(mesh->mVertices[indices[i]]);
            const auto b=projectionPoint(mesh->mVertices[indices[i+1]]);
            const auto c=projectionPoint(mesh->mVertices[indices[i+2]]);
            if(!validDeformPoint(a) || !validDeformPoint(b) || !validDeformPoint(c)) return;
            const auto u=b-a,v=c-a,normal=u^v;
            const auto area=normal.Length();
            if(area==0) continue;
            totalArea+=area;
            triangles.push_back({a,u,v,normal/area,totalArea});
        }
        if(triangles.empty()) return;
        const auto draw=[&](std::mt19937_64 &random) {
            const auto area=placementRandom(random)*totalArea;
            const auto it=std::upper_bound(triangles.begin(),triangles.end(),area,
                [](double value,const Triangle &tri) { return value<tri.areaSum; });
            const auto &tri=it==triangles.end() ? triangles.back() : *it;
            auto u=placementRandom(random),v=placementRandom(random);
            if(u+v>1) { u=1-u; v=1-v; }
            return PlacementSample{tri.origin+tri.u*u+tri.v*v,tri.normal};
        };
        std::vector<PlacementSample> samples;
        if(!samplePlacements(outputCount,seed,separation,draw,samples)) return;
        for(size_t i=0;i<samples.size();++i) {
            const auto p=samples[i].point,n=samples[i].normal;
            API->object->array_vec3_set_idx(output,i,{p.x,p.y,p.z});
            API->object->array_vec3_set_idx(normals,i,{n.x,n.y,n.z});
        }
        RETURN->v_int=1;
    } catch(...) {}
}

CK_DLL_MFUN(model_vertex_placements) {
    RETURN->v_int=0;
    try {
        const auto *source=modelState(SELF,API);
        const auto index=GET_NEXT_INT(ARGS);
        auto output=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        const auto *mesh=meshAt(source,index);
        if(!output || !mesh || !mesh->mVertices || !mesh->mNumVertices ||
           API->object->array_vec3_size(output)!=mesh->mNumVertices) return;
        for(unsigned i=0;i<mesh->mNumVertices;++i)
            if(!validDeformPoint(projectionPoint(mesh->mVertices[i]))) return;
        for(unsigned i=0;i<mesh->mNumVertices;++i) {
            const auto p=mesh->mVertices[i];
            API->object->array_vec3_set_idx(output,i,{p.x,p.y,p.z});
        }
        RETURN->v_int=1;
    } catch(...) {}
}

namespace {
bool copyModel(ModelState &destination,const ModelState &source);
}

template<class Deform>
bool deformMesh(ModelState &destination,const ModelState &source,t_CKINT index,
                Deform deform,bool allowSkin=false) {
    ModelState candidate;
    const auto *original=meshAt(&source,index);
    if(!original) return false;
    const bool skinned=allowSkin && original->HasBones();
    if(skinned) {
        // Keep the hierarchy and animation channels for subsequent skin evaluation.
        if(original->mNumAnimMeshes || !original->mVertices ||
           original->mNumVertices>1000000 || !copyModel(candidate,source)) return false;
    } else if(!copyStaticMesh(candidate,source,index,true)) return false;
    auto *mesh=candidate.scene->mMeshes[skinned ? index : 0];
    for(unsigned i=0;i<mesh->mNumVertices;++i) {
        auto point=projectionPoint(mesh->mVertices[i]);
        if(!validDeformPoint(point) || !deform(i,point) || !validDeformPoint(point)) return false;
        mesh->mVertices[i]=aiVector3D(point.x,point.y,point.z);
    }
    invalidateNormals(mesh);
    destination=std::move(candidate);
    return true;
}

template<class Deform>
bool deformStaticMesh(ModelState &destination,const ModelState &source,t_CKINT index,
                      Deform deform) {
    return deformMesh(destination,source,index,deform);
}

CK_DLL_MFUN(model3d_deform_axial_from) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS),mode=GET_NEXT_INT(ARGS),axis=GET_NEXT_INT(ARGS);
        const auto c=GET_NEXT_VEC3(ARGS);
        const auto amount=GET_NEXT_FLOAT(ARGS);
        const ProjectionPoint pivot(c.x,c.y,c.z);
        if(!destination || !source || mode<0 || mode>3 || axis<0 || axis>2 ||
           !validDeformPoint(pivot) || !coordinate(amount) || (mode==3 && amount<=0)) return;
        const auto tangent=(axis+1)%3,other=(axis+2)%3;
        RETURN->v_int=deformStaticMesh(*destination,*source,index,[&](unsigned,ProjectionPoint &p) {
            p-=pivot;
            const auto height=p[axis],x=p[tangent],y=p[other];
            if(mode==0 && amount!=0) {
                const auto angle=amount*height;
                if(1-amount*x<=0 || !coordinate(angle)) return false;
                const auto half=std::sin(angle*0.5);
                p[tangent]=x*std::cos(angle)+2*half*half/amount;
                p[axis]=(1-amount*x)*(std::sin(angle)/amount);
            } else if(mode==1) {
                const auto angle=amount*height;
                if(!coordinate(angle)) return false;
                const auto sine=std::sin(angle),cosine=std::cos(angle);
                p[tangent]=x*cosine-y*sine;
                p[other]=x*sine+y*cosine;
            } else if(mode==2) {
                const auto scale=1+amount*height;
                if(scale<=0) return false;
                p[tangent]*=scale;
                p[other]*=scale;
            } else if(mode==3) {
                p[axis]*=amount;
            }
            p+=pivot;
            return true;
        });
    } catch(...) {}
}

CK_DLL_MFUN(model3d_lattice_from) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS);
        const auto nx=GET_NEXT_INT(ARGS),ny=GET_NEXT_INT(ARGS),nz=GET_NEXT_INT(ARGS);
        const auto base=GET_NEXT_VEC3(ARGS),spacing=GET_NEXT_VEC3(ARGS);
        auto input=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        const ProjectionPoint origin(base.x,base.y,base.z),step(spacing.x,spacing.y,spacing.z);
        if(!destination || !source || !input || nx<2 || ny<2 || nz<2 ||
           nx>128 || ny>128 || nz>128 || nx*ny*nz>1000000 ||
           !validDeformPoint(origin) || !validDeformPoint(step) ||
           step.x<=0 || step.y<=0 || step.z<=0) return;
        const ProjectionPoint span(step.x*(nx-1),step.y*(ny-1),step.z*(nz-1));
        if(!validDeformPoint(origin+span)) return;
        const auto count=nx*ny*nz;
        if(API->object->array_vec3_size(input)!=count) return;
        std::vector<ProjectionPoint> offsets;
        offsets.reserve(count);
        for(t_CKINT i=0;i<count;++i) {
            const auto value=API->object->array_vec3_get_idx(input,i);
            const ProjectionPoint offset(value.x,value.y,value.z);
            if(!validDeformPoint(offset)) return;
            offsets.push_back(offset);
        }
        RETURN->v_int=deformStaticMesh(*destination,*source,index,[&](unsigned,ProjectionPoint &p) {
            const auto relative=p-origin;
            const double uvw[]{relative.x/step.x,relative.y/step.y,relative.z/step.z};
            const t_CKINT sizes[]{nx,ny,nz};
            t_CKINT cell[3];
            double fraction[3];
            for(unsigned axis=0;axis<3;++axis) {
                if(uvw[axis]<0 || uvw[axis]>sizes[axis]-1) return true;
                cell[axis]=std::min(static_cast<t_CKINT>(uvw[axis]),sizes[axis]-2);
                fraction[axis]=uvw[axis]-cell[axis];
            }
            for(int z=0;z<2;++z) for(int y=0;y<2;++y) for(int x=0;x<2;++x) {
                const auto weight=(x ? fraction[0] : 1-fraction[0])*
                                  (y ? fraction[1] : 1-fraction[1])*
                                  (z ? fraction[2] : 1-fraction[2]);
                p+=offsets[((cell[2]+z)*ny+cell[1]+y)*nx+cell[0]+x]*weight;
            }
            return true;
        });
    } catch(...) {}
}

CK_DLL_MFUN(model3d_displace_from) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS);
        auto offsets=reinterpret_cast<CurveArray>(GET_NEXT_OBJECT(ARGS));
        const auto strength=GET_NEXT_FLOAT(ARGS);
        const auto *mesh=meshAt(source,index);
        if(!destination || !mesh || !offsets || !coordinate(strength) ||
           API->object->array_vec3_size(offsets)!=mesh->mNumVertices) return;
        RETURN->v_int=deformMesh(*destination,*source,index,[&](unsigned i,ProjectionPoint &p) {
            const auto value=API->object->array_vec3_get_idx(offsets,i);
            const ProjectionPoint offset(value.x,value.y,value.z);
            if(!validDeformPoint(offset)) return false;
            p+=offset*strength;
            return true;
        },true);
    } catch(...) {}
}

CK_DLL_MFUN(model3d_cast_from) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS),shape=GET_NEXT_INT(ARGS),axis=GET_NEXT_INT(ARGS);
        const auto c=GET_NEXT_VEC3(ARGS);
        const auto radius=GET_NEXT_FLOAT(ARGS),strength=GET_NEXT_FLOAT(ARGS);
        const ProjectionPoint center(c.x,c.y,c.z);
        if(!destination || !source || shape<0 || shape>2 || axis<0 || axis>2 ||
           !validDeformPoint(center) || !coordinate(radius) || radius<=0 ||
           !std::isfinite(strength) || strength<0 || strength>1) return;
        RETURN->v_int=deformStaticMesh(*destination,*source,index,[&](unsigned,ProjectionPoint &p) {
            auto delta=p-center;
            if(shape==1) delta[axis]=0;
            const auto distance=shape==2 ? std::max({std::abs(delta.x),std::abs(delta.y),std::abs(delta.z)})
                                         : delta.Length();
            if(distance>0) p+=(delta/distance*radius-delta)*strength;
            return true;
        });
    } catch(...) {}
}

CK_DLL_MFUN(model3d_warp_from) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS);
        const auto a=GET_NEXT_VEC3(ARGS),b=GET_NEXT_VEC3(ARGS);
        const auto radius=GET_NEXT_FLOAT(ARGS),strength=GET_NEXT_FLOAT(ARGS);
        const ProjectionPoint center(a.x,a.y,a.z),target(b.x,b.y,b.z);
        if(!destination || !source || !validDeformPoint(center) || !validDeformPoint(target) ||
           !coordinate(radius) || radius<=0 || !coordinate(strength)) return;
        const auto movement=(target-center)*strength;
        RETURN->v_int=deformStaticMesh(*destination,*source,index,[&](unsigned,ProjectionPoint &p) {
            const auto distance=(p-center).Length();
            if(distance<radius) p+=movement*(1-distance/radius);
            return true;
        });
    } catch(...) {}
}

CK_DLL_MFUN(model3d_wave_from) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS),travel=GET_NEXT_INT(ARGS),height=GET_NEXT_INT(ARGS);
        const auto amplitude=GET_NEXT_FLOAT(ARGS),wavelength=GET_NEXT_FLOAT(ARGS),phase=GET_NEXT_FLOAT(ARGS);
        if(!destination || !source || travel<0 || travel>2 || height<0 || height>2 || travel==height ||
           !coordinate(amplitude) || !coordinate(wavelength) || wavelength<=0 || !coordinate(phase)) return;
        const auto fullTurn=2*std::acos(-1.0);
        RETURN->v_int=deformStaticMesh(*destination,*source,index,[&](unsigned,ProjectionPoint &p) {
            p[height]+=amplitude*std::sin(fullTurn*(std::remainder(p[travel],wavelength)/wavelength)+phase);
            return true;
        });
    } catch(...) {}
}

enum class SculptMode { draw,smooth,flatten,crease,inflate,grab };

CK_DLL_MFUN(model3d_refine_sculpt_from) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS);
        const auto center=GET_NEXT_VEC3(ARGS);
        const auto radius=GET_NEXT_FLOAT(ARGS),edgeLength=GET_NEXT_FLOAT(ARGS);
        const auto passes=GET_NEXT_INT(ARGS);
        const LocalRefinement region{{center.x,center.y,center.z},radius,edgeLength};
        if(!destination || !source || !validDeformPoint(region.center) ||
           !coordinate(radius) || radius<=0 || !coordinate(edgeLength) || edgeLength<=0 ||
           passes<1 || passes>8) return;
        ModelState candidate;
        if(!copyStaticMesh(candidate,*source,index,true)) return;
        for(t_CKINT i=0;i<passes;++i) {
            const auto previous=candidate.generated->mMeshes[0]->mNumVertices;
            if(!rewriteTriangles(&candidate,0,true,&region)) return;
            if(candidate.generated->mMeshes[0]->mNumVertices==previous) break;
        }
        *destination=std::move(candidate);
        RETURN->v_int=1;
    } catch(...) {}
}

double sculptFalloff(double distance,double radius,t_CKINT profile) {
    const auto weight=std::max(0.0,1-distance/radius);
    if(profile==1) return weight*weight*(3-2*weight);
    if(profile==2) return weight*weight;
    return weight;
}

template<bool Symmetry>
void sculptFrom(Chuck_Object *SELF,void *ARGS,Chuck_DL_Return *RETURN,CK_DL_API API) {
    RETURN->v_int=0;
    try {
        auto *destination=modelState(SELF,API);
        const auto *source=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto index=GET_NEXT_INT(ARGS),operation=GET_NEXT_INT(ARGS);
        const auto centerArg=GET_NEXT_VEC3(ARGS);
        const auto radius=GET_NEXT_FLOAT(ARGS),strength=GET_NEXT_FLOAT(ARGS);
        const auto directionArg=GET_NEXT_VEC3(ARGS);
        const auto profile=GET_NEXT_INT(ARGS);
        if(!destination || !source || operation<0 || operation>5 || profile<0 || profile>2 ||
           !coordinate(radius) || radius<=0 || !coordinate(strength)) return;
        const auto mode=static_cast<SculptMode>(operation);
        const ProjectionPoint center(centerArg.x,centerArg.y,centerArg.z);
        ProjectionPoint direction(directionArg.x,directionArg.y,directionArg.z);
        if(!validDeformPoint(center) || !validDeformPoint(direction)) return;
        if(mode==SculptMode::draw || mode==SculptMode::flatten || mode==SculptMode::crease) {
            const auto length=direction.Length();
            if(length==0) return;
            direction/=length;
        }
        if((mode==SculptMode::smooth || mode==SculptMode::flatten) &&
           (strength<0 || strength>1)) return;
        if(mode==SculptMode::crease && strength<0) return;

        struct Brush { ProjectionPoint center,direction; };
        std::vector<Brush> brushes{{center,direction}};
        if constexpr(Symmetry) {
            const auto axes=GET_NEXT_INT(ARGS);
            const auto reference=GET_NEXT_VEC3(ARGS);
            const ProjectionPoint pivot(reference.x,reference.y,reference.z);
            if(axes<0 || axes>7 || !validDeformPoint(pivot)) return;
            for(unsigned mask=1;mask<=7;++mask) {
                if((mask&axes)!=mask) continue;
                Brush brush{center,direction};
                for(unsigned axis=0;axis<3;++axis) {
                    if(!(mask&(1u<<axis))) continue;
                    brush.center[axis]=2*pivot[axis]-brush.center[axis];
                    brush.direction[axis]=-brush.direction[axis];
                }
                if(!validDeformPoint(brush.center)) return;
                brushes.push_back(brush);
            }
        }

        const auto *mesh=meshAt(source,index);
        if(!mesh || !mesh->mVertices || mesh->mNumVertices>1000000 ||
           mesh->mNumBones || mesh->mNumAnimMeshes) return;
        std::unique_ptr<aiVector3D[]> normals;
        std::vector<ProjectionPoint> neighborSums;
        std::vector<unsigned> neighborCounts;
        if(mode==SculptMode::inflate) {
            normals=smoothMeshNormals(mesh,true);
            if(!normals) return;
        } else if(mode==SculptMode::smooth) {
            std::vector<MeshEdge> edges;
            if(!collectMeshEdges(mesh,edges)) return;
            neighborSums.resize(mesh->mNumVertices);
            neighborCounts.resize(mesh->mNumVertices);
            for(const auto &edge:edges) {
                const auto a=edge[0],b=edge[1];
                neighborSums[a]+=projectionPoint(mesh->mVertices[b]);
                neighborSums[b]+=projectionPoint(mesh->mVertices[a]);
                ++neighborCounts[a];
                ++neighborCounts[b];
            }
        }
        const auto displacement=[&](unsigned i,const ProjectionPoint &p,const Brush &brush,double weight) {
            const auto delta=p-brush.center;
            const auto &direction=brush.direction;
            const auto amount=weight*strength;
            switch(mode) {
                case SculptMode::draw:
                case SculptMode::grab:
                    return direction*amount;
                case SculptMode::smooth:
                    return neighborCounts[i] ?
                        (neighborSums[i]/double(neighborCounts[i])-p)*amount : ProjectionPoint{};
                case SculptMode::flatten:
                    return direction*(-(delta*direction)*amount);
                case SculptMode::crease: {
                    const auto tangent=delta-direction*(delta*direction);
                    const auto pinch=std::min(0.5,0.5*amount/radius);
                    return -(direction*(amount*weight)+tangent*pinch);
                }
                case SculptMode::inflate:
                    return projectionPoint(normals[i])*amount;
            }
            return ProjectionPoint{};
        };
        RETURN->v_int=deformStaticMesh(*destination,*source,index,[&](unsigned i,ProjectionPoint &p) {
            double strongest=0;
            unsigned ties=0;
            ProjectionPoint offset;
            for(const auto &brush:brushes) {
                const auto weight=sculptFalloff((p-brush.center).Length(),radius,profile);
                if(weight==0 || weight<strongest) continue;
                if(weight>strongest) {
                    strongest=weight;
                    offset=ProjectionPoint{};
                    ties=0;
                }
                offset+=displacement(i,p,brush,weight);
                ++ties;
            }
            if(ties) p+=offset/double(ties);
            return true;
        });
    } catch(...) {}
}
CK_DLL_MFUN(model3d_sculpt_from) {
    sculptFrom<false>(SELF,ARGS,RETURN,API);
}
CK_DLL_MFUN(model3d_sculpt_symmetric_from) {
    sculptFrom<true>(SELF,ARGS,RETURN,API);
}

CK_DLL_MFUN(model3d_transform_mesh) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API); auto mesh=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto *m=editableMesh(p,mesh);
        AffineMatrix matrix;
        std::vector<aiVector3D> next;
        if(!m || !readAffine(a,matrix,API) || !transformedVertices(m,matrix,next)) return;
        std::copy(next.begin(),next.end(),m->mVertices);
        invalidateNormals(m); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_export_transformed_vertices) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto index=GET_NEXT_INT(ARGS);
        auto input=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto output=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        const auto *mesh=meshAt(p,index);
        if(!mesh || !output ||
           API->object->array_float_size(output)!=static_cast<int64_t>(mesh->mNumVertices)*3) return;
        AffineMatrix matrix;
        std::vector<aiVector3D> vertices;
        if(!readAffine(input,matrix,API) || !transformedVertices(mesh,matrix,vertices)) return;
        for(size_t i=0;i<vertices.size();++i) {
            API->object->array_float_set_idx(output,3*i,vertices[i].x);
            API->object->array_float_set_idx(output,3*i+1,vertices[i].y);
            API->object->array_float_set_idx(output,3*i+2,vertices[i].z);
        }
        RETURN->v_int=1;
    } catch(...) {}
}
template<bool Weighted>
void computeModelNormals(Chuck_Object *SELF,void *ARGS,Chuck_DL_Return *RETURN,CK_DL_API API) {
    RETURN->v_int=0;
    try {
        auto *m=editableMesh(modelState(SELF,API),GET_NEXT_INT(ARGS));
        const auto weighting=Weighted ? GET_NEXT_INT(ARGS) : 0;
        if(weighting<0 || weighting>2) return;
        auto next=smoothMeshNormals(m,false,static_cast<int>(weighting));
        if(!next) return;
        invalidateNormals(m); m->mNormals=next.release(); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_compute_normals) {
    computeModelNormals<false>(SELF,ARGS,RETURN,API);
}
CK_DLL_MFUN(model3d_compute_weighted_normals) {
    computeModelNormals<true>(SELF,ARGS,RETURN,API);
}
template<bool readOption>
void exportComputedNormals(Chuck_Object *SELF,void *ARGS,Chuck_DL_Return *RETURN,CK_DL_API API) {
    RETURN->v_int=0;
    try {
        const auto *mesh=meshAt(modelState(SELF,API),GET_NEXT_INT(ARGS));
        auto output=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        const bool allowWarpedQuads=readOption && GET_NEXT_INT(ARGS)!=0;
        if(!mesh || !output ||
           API->object->array_float_size(output)!=static_cast<int64_t>(mesh->mNumVertices)*3)
            return;
        auto normals=smoothMeshNormals(mesh,allowWarpedQuads);
        if(!normals) return;
        for(unsigned i=0;i<mesh->mNumVertices;++i) {
            API->object->array_float_set_idx(output,3*i,normals[i].x);
            API->object->array_float_set_idx(output,3*i+1,normals[i].y);
            API->object->array_float_set_idx(output,3*i+2,normals[i].z);
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_export_computed_normals) {
    exportComputedNormals<false>(SELF,ARGS,RETURN,API);
}
CK_DLL_MFUN(model3d_export_computed_normals_option) {
    exportComputedNormals<true>(SELF,ARGS,RETURN,API);
}
CK_DLL_MFUN(model3d_has_normals) {
    auto *m=meshAt(modelState(SELF,API),GET_NEXT_INT(ARGS));
    RETURN->v_int=m && m->HasNormals();
}
CK_DLL_MFUN(model3d_export_normals) {
    RETURN->v_int=0;
    auto *p=modelState(SELF,API); auto index=GET_NEXT_INT(ARGS);
    auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    auto *m=meshAt(p,index);
    if(!m||!m->HasNormals()||!a||API->object->array_float_size(a)!=static_cast<int64_t>(m->mNumVertices)*3) return;
    for(unsigned i=0;i<m->mNumVertices;++i) {
        auto v=m->mNormals[i];
        API->object->array_float_set_idx(a,3*i,v.x);
        API->object->array_float_set_idx(a,3*i+1,v.y);
        API->object->array_float_set_idx(a,3*i+2,v.z);
    }
    RETURN->v_int=1;
}
void invalidateTangents(aiMesh *mesh) {
    delete[] mesh->mTangents; mesh->mTangents=nullptr;
    delete[] mesh->mBitangents; mesh->mBitangents=nullptr;
}
void replaceUV(aiMesh *mesh,std::unique_ptr<aiVector3D[]> next) {
    replaceVertexData(mesh->mTextureCoords[0],std::move(next));
    mesh->mNumUVComponents[0]=2;
    invalidateTangents(mesh);
}

CK_DLL_MFUN(model3d_set_uv) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API); auto index=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto *m=editableMesh(p,index);
        if(!m||!a||API->object->array_float_size(a)!=static_cast<int64_t>(m->mNumVertices)*2) return;
        auto next=std::make_unique<aiVector3D[]>(m->mNumVertices);
        for(unsigned i=0;i<m->mNumVertices;++i) {
            double u=API->object->array_float_get_idx(a,2*i),v=API->object->array_float_get_idx(a,2*i+1);
            if(!coordinate(u)||!coordinate(v)) return;
            next[i]=aiVector3D(u,v,0);
        }
        replaceUV(m,std::move(next));
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_transform_uv) {
    RETURN->v_int=0;
    try {
        auto *mesh=editableMesh(modelState(SELF,API),GET_NEXT_INT(ARGS));
        auto input=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!mesh || !mesh->HasTextureCoords(0) || mesh->mNumUVComponents[0]!=2 ||
           !input || API->object->array_float_size(input)!=6) return;
        double matrix[6];
        for(unsigned i=0;i<6;++i) {
            matrix[i]=API->object->array_float_get_idx(input,i);
            if(!coordinate(matrix[i])) return;
        }
        auto next=std::make_unique<aiVector3D[]>(mesh->mNumVertices);
        for(unsigned i=0;i<mesh->mNumVertices;++i) {
            const auto uv=mesh->mTextureCoords[0][i];
            const auto u=matrix[0]*uv.x+matrix[1]*uv.y+matrix[2];
            const auto v=matrix[3]*uv.x+matrix[4]*uv.y+matrix[5];
            if(!coordinate(u) || !coordinate(v)) return;
            next[i]=aiVector3D(u,v,0);
        }
        replaceUV(mesh,std::move(next));
        RETURN->v_int=1;
    } catch(...) {}
}

CK_DLL_MFUN(model3d_transfer_attributes) {
    RETURN->v_int=0;
    try {
        auto *destination=editableMesh(modelState(SELF,API),GET_NEXT_INT(ARGS));
        const auto *sourceState=modelState(GET_NEXT_OBJECT(ARGS),API);
        const auto *source=meshAt(sourceState,GET_NEXT_INT(ARGS));
        const auto channels=GET_NEXT_INT(ARGS);
        const auto maxDistance=GET_NEXT_FLOAT(ARGS);
        if(!destination || !source || !destination->mVertices ||
           channels<1 || channels>7 || !coordinate(maxDistance) || maxDistance<0 ||
           ((channels&1) && (!source->HasTextureCoords(0) || source->mNumUVComponents[0]!=2)) ||
           ((channels&2) && !source->HasVertexColors(0)) ||
           ((channels&4) && !source->HasNormals())) return;
        const auto count=triangulatedFaceCount(source);
        if(count<1 || static_cast<uint64_t>(count)*destination->mNumVertices>8000000) return;
        std::vector<unsigned> indices;
        if(!triangleBuffers(*source,count,indices,true)) return;
        struct Triangle {
            ProjectionTriangle geometry;
            std::array<unsigned,3> vertices;
        };
        std::vector<Triangle> triangles;
        triangles.reserve(count);
        for(size_t i=0;i<indices.size();i+=3) {
            const auto a=projectionPoint(source->mVertices[indices[i]]);
            const auto b=projectionPoint(source->mVertices[indices[i+1]]);
            const auto c=projectionPoint(source->mVertices[indices[i+2]]);
            const auto normal=(b-a)^(c-a);
            const auto area=normal.SquareLength();
            if(std::isfinite(area) && area>0)
                triangles.push_back({{a,b,c,normal,area},{indices[i],indices[i+1],indices[i+2]}});
        }
        if(triangles.empty()) return;
        std::unique_ptr<aiVector3D[]> uv,normals;
        std::unique_ptr<aiColor4D[]> colors;
        const auto vertices=destination->mNumVertices;
        if(channels&1) uv=std::make_unique<aiVector3D[]>(vertices);
        if(channels&2) colors=std::make_unique<aiColor4D[]>(vertices);
        if(channels&4) normals=std::make_unique<aiVector3D[]>(vertices);
        for(unsigned i=0;i<vertices;++i) {
            const auto vertex=projectionPoint(destination->mVertices[i]);
            double distance=std::numeric_limits<double>::infinity();
            const Triangle *best=nullptr;
            ProjectionPoint point;
            for(const auto &tri:triangles) {
                const auto projected=tri.geometry.closest(vertex);
                const auto next=(projected-vertex).SquareLength();
                if(next<distance) {
                    distance=next;
                    best=&tri;
                    point=projected;
                }
            }
            if(!best || distance>maxDistance*maxDistance) return;
            const auto &g=best->geometry;
            const auto v=std::clamp((((point-g.a)^(g.c-g.a))*g.normal)/g.normalSquared,0.0,1.0);
            const auto w=std::clamp((((g.b-g.a)^(point-g.a))*g.normal)/g.normalSquared,0.0,1.0-v);
            const double weights[]{1-v-w,v,w};
            const auto sampleVector=[&](const aiVector3D *data) {
                ProjectionPoint value;
                for(unsigned j=0;j<3;++j) value+=projectionPoint(data[best->vertices[j]])*weights[j];
                return value;
            };
            if(uv) {
                const auto value=sampleVector(source->mTextureCoords[0]);
                if(!coordinate(value.x) || !coordinate(value.y)) return;
                uv[i]=aiVector3D(value.x,value.y,0);
            }
            if(colors) {
                double values[4]{};
                for(unsigned j=0;j<3;++j) {
                    const auto color=source->mColors[0][best->vertices[j]];
                    const double parts[]{color.r,color.g,color.b,color.a};
                    for(unsigned k=0;k<4;++k) {
                        if(!unit(parts[k])) return;
                        values[k]+=parts[k]*weights[j];
                    }
                }
                colors[i]=aiColor4D(values[0],values[1],values[2],values[3]);
            }
            if(normals) {
                const auto value=sampleVector(source->mNormals);
                const auto length=value.Length();
                if(!std::isfinite(length) || length==0) return;
                normals[i]=aiVector3D(value.x/length,value.y/length,value.z/length);
            }
        }
        if(uv) replaceUV(destination,std::move(uv));
        if(colors) replaceVertexData(destination->mColors[0],std::move(colors));
        if(normals) {
            replaceVertexData(destination->mNormals,std::move(normals));
            invalidateTangents(destination);
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_export_uv) {
    RETURN->v_int=0;
    auto *p=modelState(SELF,API); auto index=GET_NEXT_INT(ARGS);
    auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    auto *m=meshAt(p,index);
    if(!m||!m->HasTextureCoords(0)||m->mNumUVComponents[0]!=2||!a||
       API->object->array_float_size(a)!=static_cast<int64_t>(m->mNumVertices)*2) return;
    for(unsigned i=0;i<m->mNumVertices;++i) {
        API->object->array_float_set_idx(a,2*i,m->mTextureCoords[0][i].x);
        API->object->array_float_set_idx(a,2*i+1,m->mTextureCoords[0][i].y);
    }
    RETURN->v_int=1;
}


CK_DLL_MFUN(model3d_material) {
    RETURN->v_int=-1;
    try {
        auto *p=modelState(SELF,API);
        auto name=GET_NEXT_STRING_SAFE(ARGS);
        auto r=GET_NEXT_FLOAT(ARGS),g=GET_NEXT_FLOAT(ARGS),b=GET_NEXT_FLOAT(ARGS),a=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->generated||name.empty()||name.size()>255||!unit(r)||!unit(g)||!unit(b)||!unit(a)) return;
        auto *scene=p->generated.get(); unsigned n=scene->mNumMaterials;
        if(n>=256) return;
        auto material=std::make_unique<aiMaterial>();
        aiString label(name); aiColor4D color(r,g,b,a); ai_real opacity=a;
        if(material->AddProperty(&label,AI_MATKEY_NAME)!=AI_SUCCESS||
           material->AddProperty(&color,1,AI_MATKEY_COLOR_DIFFUSE)!=AI_SUCCESS||
           material->AddProperty(&opacity,1,AI_MATKEY_OPACITY)!=AI_SUCCESS) return;
        auto list=std::make_unique<aiMaterial*[]>(n+1);
        for(unsigned i=0;i<n;++i) list[i]=scene->mMaterials[i];
        list[n]=material.release();
        delete[] scene->mMaterials; scene->mMaterials=list.release(); scene->mNumMaterials=n+1;
        RETURN->v_int=n;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_material_count) {
    auto *p=modelState(SELF,API);
    RETURN->v_int=p&&p->scene?static_cast<t_CKINT>(p->scene->mNumMaterials):-1;
}
CK_DLL_MFUN(model3d_material_at) {
    auto *m=meshAt(modelState(SELF,API),GET_NEXT_INT(ARGS));
    RETURN->v_int=m?static_cast<t_CKINT>(m->mMaterialIndex):-1;
}
namespace {
const aiMaterial *materialByIndex(ModelState *p,t_CKINT index) {
    if(!p||!p->scene||index<0||static_cast<uint64_t>(index)>=p->scene->mNumMaterials) return nullptr;
    return p->scene->mMaterials[index];
}
}
CK_DLL_MFUN(model3d_export_material) {
    RETURN->v_int=0;
    try {
        auto index=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto *m=materialByIndex(modelState(SELF,API),index);
        if(!m||!a||API->object->array_float_size(a)!=6) return;
        aiColor4D color(1,1,1,1);
        if(m->Get(AI_MATKEY_BASE_COLOR,color)!=AI_SUCCESS)
            if(m->Get(AI_MATKEY_COLOR_DIFFUSE,color)!=AI_SUCCESS) color=aiColor4D(1,1,1,1);
        ai_real opacity=color.a,metallic=0,roughness=1;
        // Assimp opacity may duplicate base-color alpha; do not multiply them.
        if(m->Get(AI_MATKEY_OPACITY,opacity)!=AI_SUCCESS) opacity=color.a;
        if(m->Get(AI_MATKEY_METALLIC_FACTOR,metallic)!=AI_SUCCESS) metallic=0;
        if(m->Get(AI_MATKEY_ROUGHNESS_FACTOR,roughness)!=AI_SUCCESS) roughness=1;
        double values[]={color.r,color.g,color.b,opacity,metallic,roughness};
        for(double v:values) if(!std::isfinite(v)) return;
        for(unsigned i=0;i<6;++i)
            API->object->array_float_set_idx(a,i,std::clamp(values[i],0.0,1.0));
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_set_pbr_material) {
    RETURN->v_int=0;
    try {
        auto *state=modelState(SELF,API);
        const auto index=GET_NEXT_INT(ARGS);
        const auto color=GET_NEXT_VEC3(ARGS);
        const auto metallic=GET_NEXT_FLOAT(ARGS),roughness=GET_NEXT_FLOAT(ARGS);
        const auto emission=GET_NEXT_VEC3(ARGS);
        if(!state || !state->generated || index<0 || index>=state->generated->mNumMaterials ||
           !unit(color.x) || !unit(color.y) || !unit(color.z) || !unit(metallic) ||
           !unit(roughness) || !unit(emission.x) || !unit(emission.y) || !unit(emission.z)) return;
        auto *scene=state->generated.get();
        const auto *original=scene->mMaterials[index];
        if(!original) return;
        aiColor4D old(1,1,1,1);
        if(original->Get(AI_MATKEY_BASE_COLOR,old)!=AI_SUCCESS)
            original->Get(AI_MATKEY_COLOR_DIFFUSE,old);
        const aiColor4D base(color.x,color.y,color.z,old.a);
        const aiColor3D emissive(emission.x,emission.y,emission.z);
        const ai_real metal=metallic,rough=roughness;
        aiMaterial *copy=nullptr;
        Assimp::SceneCombiner::Copy(&copy,original);
        std::unique_ptr<aiMaterial> candidate(copy);
        if(!candidate ||
           candidate->AddProperty(&base,1,AI_MATKEY_BASE_COLOR)!=AI_SUCCESS ||
           candidate->AddProperty(&base,1,AI_MATKEY_COLOR_DIFFUSE)!=AI_SUCCESS ||
           candidate->AddProperty(&metal,1,AI_MATKEY_METALLIC_FACTOR)!=AI_SUCCESS ||
           candidate->AddProperty(&rough,1,AI_MATKEY_ROUGHNESS_FACTOR)!=AI_SUCCESS ||
           candidate->AddProperty(&emissive,1,AI_MATKEY_COLOR_EMISSIVE)!=AI_SUCCESS) return;
        delete scene->mMaterials[index];
        scene->mMaterials[index]=candidate.release();
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_export_material_lighting) {
    RETURN->v_int=0;
    try {
        auto index=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto *m=materialByIndex(modelState(SELF,API),index);
        if(!m||!a||API->object->array_float_size(a)!=8) return;
        aiColor3D emission(0,0,0),specular(0.2f,0.2f,0.2f);
        ai_real shine=64;
        int twoSided=0;
        if(m->Get(AI_MATKEY_COLOR_EMISSIVE,emission)!=AI_SUCCESS) emission=aiColor3D(0,0,0);
        if(m->Get(AI_MATKEY_COLOR_SPECULAR,specular)!=AI_SUCCESS) specular=aiColor3D(0.2f,0.2f,0.2f);
        if(m->Get(AI_MATKEY_SHININESS,shine)!=AI_SUCCESS) shine=64;
        if(m->Get(AI_MATKEY_TWOSIDED,twoSided)!=AI_SUCCESS) twoSided=0;
        double values[]={emission.r,emission.g,emission.b,specular.r,specular.g,specular.b,shine,twoSided?1.0:0.0};
        for(double v:values) if(!std::isfinite(v)) return;
        for(unsigned i=0;i<6;++i) values[i]=std::clamp(values[i],0.0,1.0);
        values[6]=std::clamp(values[6],0.0,10000.0);
        for(unsigned i=0;i<8;++i) API->object->array_float_set_idx(a,i,values[i]);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_base_texture_count) {
    RETURN->v_int=-1;
    auto *m=materialByIndex(modelState(SELF,API),GET_NEXT_INT(ARGS));
    if(!m) return;
    auto n=m->GetTextureCount(aiTextureType_BASE_COLOR);
    RETURN->v_int=n?n:m->GetTextureCount(aiTextureType_DIFFUSE);
}
namespace {
// Resolve only local relative paths beneath the model's canonical directory.
// Embedded resources, absolute paths, URLs and traversal are not accepted.
std::string externalBaseTexture(ModelState *p,t_CKINT index,t_CKINT slot) {
    auto *m=materialByIndex(p,index);
    if(!m||p->sourceDirectory.empty()||slot<0) return {};
    auto kind=m->GetTextureCount(aiTextureType_BASE_COLOR)?aiTextureType_BASE_COLOR:aiTextureType_DIFFUSE;
    if(static_cast<uint64_t>(slot)>=m->GetTextureCount(kind)) return {};
    aiString value;
    unsigned uvIndex=0;
    aiTextureMapping mapping=aiTextureMapping_UV;
    if(m->GetTexture(kind,static_cast<unsigned>(slot),&value,&mapping,&uvIndex)!=AI_SUCCESS||
       mapping!=aiTextureMapping_UV||uvIndex!=0) return {};
    std::string name(value.C_Str());
    if(name.empty()||name[0]=='*'||name.find(':')!=std::string::npos) return {};
    std::replace(name.begin(),name.end(),'\\','/');
    fs::path relative(name);
    if(relative.is_absolute()||relative.has_root_path()) return {};
    for(const auto &part:relative) if(part=="..") return {};
    auto candidate=fs::canonical(p->sourceDirectory/relative);
    auto root=p->sourceDirectory;
    auto a=root.begin(),b=candidate.begin();
    for(;a!=root.end();++a,++b)
        if(b==candidate.end()||*a!=*b) return {};
    if(!fs::is_regular_file(candidate)) return {};
    return candidate.string();
}
}
CK_DLL_MFUN(model3d_base_texture_path) {
    std::string result;
    try {
        auto index=GET_NEXT_INT(ARGS),slot=GET_NEXT_INT(ARGS);
        result=externalBaseTexture(modelState(SELF,API),index,slot);
    } catch(...) {}
    RETURN->v_string=API->object->create_string(VM,result.c_str(),FALSE);
}
namespace {
const aiTexture *embeddedBaseTexture(ModelState *p,t_CKINT index,t_CKINT slot) {
    auto *m=materialByIndex(p,index);
    if(!m||slot<0) return nullptr;
    auto kind=m->GetTextureCount(aiTextureType_BASE_COLOR)?aiTextureType_BASE_COLOR:aiTextureType_DIFFUSE;
    if(static_cast<uint64_t>(slot)>=m->GetTextureCount(kind)) return nullptr;
    aiString value;
    unsigned uvIndex=0;
    aiTextureMapping mapping=aiTextureMapping_UV;
    if(m->GetTexture(kind,static_cast<unsigned>(slot),&value,&mapping,&uvIndex)!=AI_SUCCESS||
       mapping!=aiTextureMapping_UV||uvIndex!=0) return nullptr;
    return p->scene->GetEmbeddedTexture(value.C_Str());
}
// Compressed payloads are copied verbatim; raw texels are encoded as PPM
// only when opaque (PPM cannot preserve alpha).
std::string embeddedFormat(const aiTexture *tex) {
    if(!tex||!tex->pcData||!tex->mWidth) return {};
    if(tex->mHeight) {
        uint64_t count=uint64_t(tex->mWidth)*tex->mHeight;
        if(count>16000000) return {};
        for(uint64_t i=0;i<count;++i) if(tex->pcData[i].a!=255) return {};
        return "ppm";
    }
    if(tex->mWidth>64*1024*1024) return {};
    const auto *bytes=reinterpret_cast<const unsigned char*>(tex->pcData);
    if(tex->mWidth>=8&&bytes[0]==137&&bytes[1]==80&&bytes[2]==78&&bytes[3]==71&&
       bytes[4]==13&&bytes[5]==10&&bytes[6]==26&&bytes[7]==10) return "png";
    if(tex->mWidth>=3&&bytes[0]==255&&bytes[1]==216&&bytes[2]==255) return "jpg";
    return {};
}
bool writeEmbedded(const aiTexture *tex,const std::string &path) {
    auto format=embeddedFormat(tex);
    if(format.empty()) return false;
    auto ext=extension(path);
    if(ext!="."+format&&!(format=="jpg"&&ext==".jpeg")) return false;
    // Prepare allocations before reserving the destination.
    std::vector<unsigned char> rgb;
    std::string header;
    if(tex->mHeight) {
        auto count=uint64_t(tex->mWidth)*tex->mHeight;
        rgb.resize(count*3);
        for(uint64_t i=0;i<count;++i) {
            rgb[3*i]=tex->pcData[i].r; rgb[3*i+1]=tex->pcData[i].g; rgb[3*i+2]=tex->pcData[i].b;
        }
        header="P6\n"+std::to_string(tex->mWidth)+" "+std::to_string(tex->mHeight)+"\n255\n";
    }
    FILE *file=mediaio::openNew(path.c_str());
    if(!file) return false;
    bool ok;
    if(tex->mHeight) {
        ok=std::fwrite(header.data(),1,header.size(),file)==header.size()&&
           std::fwrite(rgb.data(),1,rgb.size(),file)==rgb.size();
    } else {
        ok=std::fwrite(tex->pcData,1,tex->mWidth,file)==tex->mWidth;
    }
    if(std::fclose(file)!=0) ok=false;
    if(!ok) std::remove(path.c_str());
    return ok;
}
}
CK_DLL_MFUN(model3d_embedded_texture_format) {
    std::string result;
    try {
        auto index=GET_NEXT_INT(ARGS),slot=GET_NEXT_INT(ARGS);
        result=embeddedFormat(embeddedBaseTexture(modelState(SELF,API),index,slot));
    } catch(...) {}
    RETURN->v_string=API->object->create_string(VM,result.c_str(),FALSE);
}
CK_DLL_MFUN(model3d_export_embedded_texture) {
    RETURN->v_int=0;
    try {
        auto index=GET_NEXT_INT(ARGS),slot=GET_NEXT_INT(ARGS);
        auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(path.empty()||path.find('\0')!=std::string::npos) return;
        RETURN->v_int=writeEmbedded(embeddedBaseTexture(modelState(SELF,API),index,slot),path);
    } catch(...) {}
}
CK_DLL_MFUN(model3d_assign_material) {
    RETURN->v_int=0;
    auto *p=modelState(SELF,API); auto mesh=GET_NEXT_INT(ARGS),material=GET_NEXT_INT(ARGS);
    auto *m=editableMesh(p,mesh);
    if(!m||material<0||static_cast<uint64_t>(material)>=p->generated->mNumMaterials) return;
    m->mMaterialIndex=material; RETURN->v_int=1;
}
CK_DLL_MFUN(model3d_set_colors) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API); auto mesh=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto *m=editableMesh(p,mesh);
        if(!m||!a||API->object->array_float_size(a)!=static_cast<int64_t>(m->mNumVertices)*4) return;
        auto next=std::make_unique<aiColor4D[]>(m->mNumVertices);
        for(unsigned i=0;i<m->mNumVertices;++i) {
            double v[4];
            for(int j=0;j<4;++j) { v[j]=API->object->array_float_get_idx(a,4*i+j); if(!unit(v[j])) return; }
            next[i]=aiColor4D(v[0],v[1],v[2],v[3]);
        }
        delete[] m->mColors[0]; m->mColors[0]=next.release(); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_export_colors) {
    RETURN->v_int=0;
    auto *p=modelState(SELF,API); auto mesh=GET_NEXT_INT(ARGS);
    auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    auto *m=meshAt(p,mesh);
    if(!m||!m->HasVertexColors(0)||!a||API->object->array_float_size(a)!=static_cast<int64_t>(m->mNumVertices)*4) return;
    for(unsigned i=0;i<m->mNumVertices;++i) {
        auto c=m->mColors[0][i];
        API->object->array_float_set_idx(a,4*i,c.r);
        API->object->array_float_set_idx(a,4*i+1,c.g);
        API->object->array_float_set_idx(a,4*i+2,c.b);
        API->object->array_float_set_idx(a,4*i+3,c.a);
    }
    RETURN->v_int=1;
}
bool readSkinWeights(const aiMesh &mesh,t_CKINT count,Chuck_DL_Api::ArrayFloat input,
                     CK_DL_API API,std::vector<std::vector<aiVertexWeight>> &weights) {
    if(count<1 || count>64 || !input ||
       static_cast<uint64_t>(mesh.mNumVertices)*count>16000000 ||
       API->object->array_float_size(input)!=static_cast<int64_t>(mesh.mNumVertices)*count)
        return false;
    weights.resize(count);
    for(unsigned i=0;i<mesh.mNumVertices;++i) {
        double sum=0,values[64];
        int nonzero=0;
        for(int j=0;j<count;++j) {
            const auto value=API->object->array_float_get_idx(input,static_cast<int64_t>(i)*count+j);
            if(!unit(value)) return false;
            values[j]=value;
            sum+=value;
            if(value>0) ++nonzero;
        }
        if(sum<=0 || nonzero>4) return false;
        for(int j=0;j<count;++j)
            if(values[j]>0) weights[j].emplace_back(i,static_cast<ai_real>(values[j]/sum));
    }
    return true;
}

// Minimal flat bind-pose skeleton: identity child nodes, identity inverse bind matrices.
CK_DLL_MFUN(model3d_set_skin) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API); auto mesh=GET_NEXT_INT(ARGS),count=GET_NEXT_INT(ARGS);
        auto input=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto *m=editableMesh(p,mesh);
        std::vector<std::vector<aiVertexWeight>> weights;
        if(!m || m->HasBones() || !readSkinWeights(*m,count,input,API,weights)) return;
        auto *root=p->generated->mRootNode;
        std::vector<std::unique_ptr<aiBone>> bones;
        std::vector<std::unique_ptr<aiNode>> nodes;
        for(int j=0;j<count;++j) {
            if(weights[j].empty()) return;
            aiString name("Skin_"+std::to_string(mesh)+"_"+std::to_string(j));
            if(root->FindNode(name)) return;
            auto bone=std::make_unique<aiBone>(); bone->mName=name;
            bone->mWeights=new aiVertexWeight[weights[j].size()];
            bone->mNumWeights=static_cast<unsigned>(weights[j].size());
            std::copy(weights[j].begin(),weights[j].end(),bone->mWeights);
            auto node=std::make_unique<aiNode>(); node->mName=name; node->mParent=root;
            bones.push_back(std::move(bone)); nodes.push_back(std::move(node));
        }
        auto boneList=std::make_unique<aiBone*[]>(count);
        auto childList=std::make_unique<aiNode*[]>(root->mNumChildren+count);
        for(unsigned j=0;j<root->mNumChildren;++j) childList[j]=root->mChildren[j];
        for(int j=0;j<count;++j) {
            boneList[j]=bones[j].release(); childList[root->mNumChildren+j]=nodes[j].release();
        }
        delete[] root->mChildren; root->mChildren=childList.release(); root->mNumChildren+=count;
        m->mBones=boneList.release(); m->mNumBones=count;
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_set_skin_weights) {
    RETURN->v_int=0;
    try {
        auto *mesh=editableMesh(modelState(SELF,API),GET_NEXT_INT(ARGS));
        auto input=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        std::vector<std::vector<aiVertexWeight>> weights;
        if(!mesh || !mesh->HasBones() || !readSkinWeights(*mesh,mesh->mNumBones,input,API,weights)) return;
        std::vector<std::unique_ptr<aiVertexWeight[]>> next(weights.size());
        for(size_t i=0;i<weights.size();++i) {
            if(!mesh->mBones[i]) return;
            if(weights[i].empty()) continue;
            next[i]=std::make_unique<aiVertexWeight[]>(weights[i].size());
            std::copy(weights[i].begin(),weights[i].end(),next[i].get());
        }
        for(size_t i=0;i<weights.size();++i) {
            auto *bone=mesh->mBones[i];
            replaceVertexData(bone->mWeights,std::move(next[i]));
            bone->mNumWeights=weights[i].size();
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_bones) {
    auto *m=meshAt(modelState(SELF,API),GET_NEXT_INT(ARGS));
    RETURN->v_int=m?static_cast<t_CKINT>(m->mNumBones):-1;
}
CK_DLL_MFUN(model3d_export_weights) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API); auto mesh=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto *m=meshAt(p,mesh);
        if(!m||!m->HasBones()||!a) return;
        uint64_t n=static_cast<uint64_t>(m->mNumVertices)*m->mNumBones;
        if(n>16000000||API->object->array_float_size(a)!=static_cast<t_CKINT>(n)) return;
        std::vector<double> data(n,0);
        for(unsigned b=0;b<m->mNumBones;++b) for(unsigned j=0;j<m->mBones[b]->mNumWeights;++j) {
            auto w=m->mBones[b]->mWeights[j];
            if(w.mVertexId>=m->mNumVertices||!unit(w.mWeight)) return;
            data[static_cast<size_t>(w.mVertexId)*m->mNumBones+b]+=w.mWeight;
        }
        for(size_t i=0;i<data.size();++i) API->object->array_float_set_idx(a,i,data[i]);
        RETURN->v_int=1;
    } catch(...) {}
}


namespace {
// Generated skeletons have identity bind transforms. Pose matrices are local
// to their parent, and weighted positions are evaluated without mutating rest vertices.
aiNode *skinNode(ModelState *p,t_CKINT mesh,t_CKINT bone) {
    auto *m=editableMesh(p,mesh);
    if(!m||bone<0||static_cast<uint64_t>(bone)>=m->mNumBones) return nullptr;
    return p->generated->mRootNode->FindNode(m->mBones[bone]->mName);
}
// Imported scenes remain immutable; sampled local transforms live in an overlay.
const aiNode *uniqueNode(const aiNode *root,const aiString &name) {
    const aiNode *found=nullptr;
    std::vector<const aiNode*> pending{root};
    while(!pending.empty()) {
        auto *n=pending.back(); pending.pop_back();
        if(n->mName==name) { if(found) return nullptr; found=n; }
        for(unsigned i=0;i<n->mNumChildren;++i) pending.push_back(n->mChildren[i]);
    }
    return found;
}
const aiNode *uniqueMeshNode(const aiNode *root,unsigned mesh) {
    const aiNode *found=nullptr;
    std::vector<const aiNode*> pending{root};
    while(!pending.empty()) {
        auto *n=pending.back(); pending.pop_back();
        for(unsigned i=0;i<n->mNumMeshes;++i) if(n->mMeshes[i]==mesh) {
            if(found) return nullptr; found=n;
        }
        for(unsigned i=0;i<n->mNumChildren;++i) pending.push_back(n->mChildren[i]);
    }
    return found;
}
bool finiteMatrix(const aiMatrix4x4 &m) {
    for(unsigned i=0;i<4;++i) for(unsigned j=0;j<4;++j)
        if(!coordinate(m[i][j])) return false;
    return true;
}
bool importedWorld(ModelState *p,const aiNode *node,aiMatrix4x4 &world) {
    if(!node) return false;
    world=aiMatrix4x4(); unsigned depth=0;
    while(node) {
        if(++depth>1024) return false;
        auto it=p->importedPose.find(node);
        world=(it==p->importedPose.end()?node->mTransformation:it->second)*world;
        if(!finiteMatrix(world)) return false;
        if(node==p->scene->mRootNode) return true;
        node=node->mParent;
    }
    return false;
}
bool skinWorld(ModelState *p,aiNode *node,aiMatrix4x4 &world) {
    auto *root=p->generated->mRootNode;
    world=aiMatrix4x4();
    unsigned depth=0;
    while(node&&node!=root) {
        if(++depth>64) return false;
        world=node->mTransformation*world;
        if(!finiteMatrix(world)) return false;
        node=node->mParent;
    }
    return node==root;
}
}
namespace {
struct SceneNodeEntry { const aiNode *node; t_CKINT parent; };
// Preorder indices are valid until the scene's topology changes.
bool sceneNodes(const ModelState *p,std::vector<SceneNodeEntry> &out) {
    if(!p||!p->scene||!p->scene->mRootNode) return false;
    std::vector<SceneNodeEntry> pending{{p->scene->mRootNode,-1}};
    while(!pending.empty()) {
        auto entry=pending.back(); pending.pop_back();
        if(!entry.node||out.size()>=1000000) return false;
        auto index=static_cast<t_CKINT>(out.size());
        out.push_back(entry);
        for(unsigned j=entry.node->mNumChildren;j>0;--j)
            pending.push_back({entry.node->mChildren[j-1],index});
    }
    return true;
}
bool copyModel(ModelState &destination,const ModelState &source) {
    if(!source.scene) return false;
    if(&destination==&source) return true;

    ModelState candidate;
    aiScene *scene=nullptr;
    aiCopyScene(source.scene,&scene);
    (source.generated ? candidate.generated : candidate.copiedImport).reset(scene);
    if(!scene || !scene->mRootNode) return false;
    candidate.scene=scene;
    candidate.sourceDirectory=source.sourceDirectory;
    candidate.controls=source.controls;
    candidate.playback=source.playback;

    if(!source.importedPose.empty()) {
        std::vector<SceneNodeEntry> original, copied;
        if(!sceneNodes(&source,original) || !sceneNodes(&candidate,copied)
           || original.size()!=copied.size()) return false;
        for(size_t i=0;i<original.size();++i) {
            if(original[i].parent!=copied[i].parent) return false;
            auto pose=source.importedPose.find(original[i].node);
            if(pose!=source.importedPose.end())
                candidate.importedPose.emplace(copied[i].node,pose->second);
        }
        if(candidate.importedPose.size()!=source.importedPose.size()) return false;
    }
    destination=std::move(candidate);
    return true;
}
bool nodeIndex(const std::vector<SceneNodeEntry> &nodes,t_CKINT i) {
    return i>=0&&static_cast<uint64_t>(i)<nodes.size();
}
template<size_t Count>
t_CKINT exportSceneComponent(const ModelState *state,const aiString &name,
                              const std::array<double,Count> &values,
                              Chuck_DL_Api::ArrayFloat output,CK_DL_API API) {
    if(!output || API->object->array_float_size(output)!=Count ||
       !std::all_of(values.begin(),values.end(),[](double v){ return std::isfinite(v); }))
        return -1;
    std::vector<SceneNodeEntry> nodes;
    if(!sceneNodes(state,nodes)) return -1;
    t_CKINT index=-1;
    for(size_t i=0;i<nodes.size();++i) {
        if(nodes[i].node->mName!=name) continue;
        if(index>=0) return -1;
        index=static_cast<t_CKINT>(i);
    }
    if(index<0) return -1;
    for(size_t i=0;i<Count;++i) API->object->array_float_set_idx(output,i,values[i]);
    return index;
}
bool writeNodeMatrix(ModelState *p,t_CKINT index,Chuck_DL_Api::ArrayFloat a,
                     bool world,CK_DL_API API) {
    if(!a||API->object->array_float_size(a)!=16) return false;
    std::vector<SceneNodeEntry> nodes;
    if(!sceneNodes(p,nodes)||!nodeIndex(nodes,index)) return false;
    const auto *node=nodes[index].node;
    aiMatrix4x4 matrix;
    if(world) {
        // Imported-world helper also handles generated nodes (empty overlay).
        if(!importedWorld(p,node,matrix)) return false;
    } else {
        auto it=p->importedPose.find(node);
        matrix=it==p->importedPose.end()?node->mTransformation:it->second;
    }
    if(!finiteMatrix(matrix)) return false;
    for(unsigned r=0;r<4;++r)
        for(unsigned c=0;c<4;++c)
            API->object->array_float_set_idx(a,4*r+c,matrix[r][c]);
    return true;
}
template<typename Real>
bool writeDecomposedTRS(const aiMatrix4x4t<Real> &matrix,
                        Chuck_DL_Api::ArrayFloat output,CK_DL_API API) {
    if(!output || API->object->array_float_size(output)!=10) return false;
    for(unsigned r=0;r<4;++r) for(unsigned c=0;c<4;++c)
        if(!std::isfinite(matrix[r][c])) return false;
    aiVector3t<Real> scale,pos;
    aiQuaterniont<Real> rotation;
    matrix.Decompose(scale,rotation,pos);
    if(std::abs(scale.x)<1e-8 || std::abs(scale.y)<1e-8 || std::abs(scale.z)<1e-8)
        return false;
    rotation.Normalize();
    aiMatrix4x4t<Real> t,s;
    aiMatrix4x4t<Real>::Translation(pos,t);
    aiMatrix4x4t<Real>::Scaling(scale,s);
    auto reconstructed=t*aiMatrix4x4t<Real>(rotation.GetMatrix())*s;
    // Reject shear and perspective instead of silently approximating them.
    for(unsigned r=0;r<4;++r) for(unsigned c=0;c<4;++c)
        if(!std::isfinite(reconstructed[r][c]) ||
           std::abs(double(matrix[r][c])-reconstructed[r][c])>
           1e-5*std::max(1.0,std::abs(double(matrix[r][c])))) return false;
    const double values[]={pos.x,pos.y,pos.z,rotation.x,rotation.y,rotation.z,
                           rotation.w,scale.x,scale.y,scale.z};
    for(double v:values) if(!coordinate(v)) return false;
    for(unsigned i=0;i<10;++i) API->object->array_float_set_idx(output,i,values[i]);
    return true;
}

aiMatrix4x4t<double> expandAffine(const AffineMatrix &matrix) {
    return {matrix[0],matrix[1],matrix[2],matrix[3],
            matrix[4],matrix[5],matrix[6],matrix[7],
            matrix[8],matrix[9],matrix[10],matrix[11],
            0,0,0,1};
}
}
CK_DLL_SFUN(model_relative_transform) {
    RETURN->v_int=0;
    auto world=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    auto parent=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    auto output=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    AffineMatrix worldMatrix,parentMatrix;
    if(!readAffine(world,worldMatrix,API) || !readAffine(parent,parentMatrix,API)) return;
    auto parentTransform=expandAffine(parentMatrix);
    double axisVolume=1;
    for(size_t i=0;i<3;++i) {
        const double length=std::hypot(parentMatrix[i],parentMatrix[4+i],parentMatrix[8+i]);
        if(length<1e-8) return;
        axisVolume*=length;
    }
    if(std::abs(parentTransform.Determinant())<=1e-8*axisVolume) return;
    RETURN->v_int=writeDecomposedTRS(parentTransform.Inverse()*expandAffine(worldMatrix),output,API);
}
CK_DLL_MFUN(model3d_copy_from) {
    RETURN->v_int=0;
    auto *destination=modelState(SELF,API);
    auto *object=GET_NEXT_OBJECT(ARGS);
    if(!destination || !object) return;
    auto *source=modelState(object,API);
    try {
        if(source && copyModel(*destination,*source)) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_remove_mesh) {
    RETURN->v_int=0;
    try {
        auto *state=modelState(SELF,API);
        const auto index=GET_NEXT_INT(ARGS);
        const auto *mesh=meshAt(state,index);
        if(!mesh || !state->generated || mesh->HasBones() ||
           mesh->mNumAnimMeshes || state->generated->mNumAnimations) return;

        std::vector<SceneNodeEntry> nodes;
        if(!sceneNodes(state,nodes)) return;
        auto *scene=state->generated.get();
        const auto removed=static_cast<unsigned>(index);
        for(const auto &entry:nodes) {
            auto *node=const_cast<aiNode *>(entry.node);
            unsigned kept=0;
            for(unsigned i=0;i<node->mNumMeshes;++i) {
                const auto ref=node->mMeshes[i];
                if(ref!=removed) node->mMeshes[kept++]=ref-(ref>removed);
            }
            node->mNumMeshes=kept;
        }
        delete scene->mMeshes[removed];
        std::move(scene->mMeshes+removed+1,scene->mMeshes+scene->mNumMeshes,
                  scene->mMeshes+removed);
        scene->mMeshes[--scene->mNumMeshes]=nullptr;
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_node_count) {
    RETURN->v_int=-1;
    try {
        std::vector<SceneNodeEntry> nodes;
        if(sceneNodes(modelState(SELF,API),nodes)) RETURN->v_int=nodes.size();
    } catch(...) {}
}
CK_DLL_MFUN(model3d_camera_count) {
    auto *p=modelState(SELF,API);
    RETURN->v_int=p && p->scene ? static_cast<t_CKINT>(p->scene->mNumCameras) : -1;
}
CK_DLL_MFUN(model3d_light_count) {
    auto *p=modelState(SELF,API);
    RETURN->v_int=p && p->scene ? static_cast<t_CKINT>(p->scene->mNumLights) : -1;
}
CK_DLL_MFUN(model3d_export_camera) {
    RETURN->v_int=-1;
    auto *p=modelState(SELF,API);
    auto index=GET_NEXT_INT(ARGS);
    auto output=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    if(!p || !p->scene || index<0 || static_cast<uint64_t>(index)>=p->scene->mNumCameras) return;
    const auto *camera=p->scene->mCameras[index];
    if(!camera) return;
    const auto &pos=camera->mPosition, &direction=camera->mLookAt, &up=camera->mUp;
    const std::array<double,14> values{{pos.x,pos.y,pos.z,direction.x,direction.y,direction.z,
        up.x,up.y,up.z,camera->mHorizontalFOV,camera->mAspect,camera->mClipPlaneNear,
        camera->mClipPlaneFar,camera->mOrthographicWidth}};
    try {
        RETURN->v_int=exportSceneComponent(p,camera->mName,values,output,API);
    } catch(...) {}
}
CK_DLL_MFUN(model3d_export_light) {
    RETURN->v_int=-1;
    auto *p=modelState(SELF,API);
    auto index=GET_NEXT_INT(ARGS);
    auto output=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    if(!p || !p->scene || index<0 || static_cast<uint64_t>(index)>=p->scene->mNumLights) return;
    const auto *light=p->scene->mLights[index];
    if(!light) return;
    const auto &pos=light->mPosition, &direction=light->mDirection;
    const auto &color=light->mColorDiffuse;
    const bool spot=light->mType==aiLightSource_SPOT;
    const std::array<double,15> values{{static_cast<double>(light->mType),pos.x,pos.y,pos.z,
        direction.x,direction.y,direction.z,color.r,color.g,color.b,light->mAttenuationConstant,
        light->mAttenuationLinear,light->mAttenuationQuadratic,
        spot ? light->mAngleInnerCone : 0.0,spot ? light->mAngleOuterCone : 0.0}};
    try {
        RETURN->v_int=exportSceneComponent(p,light->mName,values,output,API);
    } catch(...) {}
}
CK_DLL_MFUN(model3d_node_parent) {
    RETURN->v_int=-2;
    try {
        auto index=GET_NEXT_INT(ARGS);
        std::vector<SceneNodeEntry> nodes;
        if(sceneNodes(modelState(SELF,API),nodes)&&nodeIndex(nodes,index))
            RETURN->v_int=nodes[index].parent;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_node_mesh_count) {
    RETURN->v_int=-1;
    try {
        auto index=GET_NEXT_INT(ARGS);
        std::vector<SceneNodeEntry> nodes;
        if(sceneNodes(modelState(SELF,API),nodes)&&nodeIndex(nodes,index))
            RETURN->v_int=nodes[index].node->mNumMeshes;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_node_mesh_at) {
    RETURN->v_int=-1;
    try {
        auto index=GET_NEXT_INT(ARGS),slot=GET_NEXT_INT(ARGS);
        auto *p=modelState(SELF,API);
        std::vector<SceneNodeEntry> nodes;
        if(!sceneNodes(p,nodes)||!nodeIndex(nodes,index)||slot<0) return;
        const auto *node=nodes[index].node;
        if(static_cast<uint64_t>(slot)>=node->mNumMeshes) return;
        auto mesh=node->mMeshes[slot];
        if(mesh<p->scene->mNumMeshes) RETURN->v_int=mesh;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_node_local_matrix) {
    RETURN->v_int=0;
    try {
        auto index=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        RETURN->v_int=writeNodeMatrix(modelState(SELF,API),index,a,false,API);
    } catch(...) {}
}
CK_DLL_MFUN(model3d_node_world_matrix) {
    RETURN->v_int=0;
    try {
        auto index=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        RETURN->v_int=writeNodeMatrix(modelState(SELF,API),index,a,true,API);
    } catch(...) {}
}
CK_DLL_MFUN(model3d_export_node_trs) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto index=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        std::vector<SceneNodeEntry> nodes;
        if(!a||API->object->array_float_size(a)!=10||!sceneNodes(p,nodes)||!nodeIndex(nodes,index)) return;
        auto *node=nodes[index].node;
        auto it=p->importedPose.find(node);
        const auto &matrix=it==p->importedPose.end()?node->mTransformation:it->second;
        RETURN->v_int=writeDecomposedTRS(matrix,a,API);
    } catch(...) {}
}
CK_DLL_MFUN(model3d_bone_parent) {
    RETURN->v_int=-2;
    auto *p=modelState(SELF,API);
    auto mesh=GET_NEXT_INT(ARGS),bone=GET_NEXT_INT(ARGS);
    auto *node=skinNode(p,mesh,bone);
    if(!node) return;
    if(node->mParent==p->generated->mRootNode) { RETURN->v_int=-1; return; }
    auto *m=editableMesh(p,mesh);
    for(unsigned i=0;i<m->mNumBones;++i)
        if(skinNode(p,mesh,i)==node->mParent) { RETURN->v_int=i; return; }
}
CK_DLL_MFUN(model3d_bone_node_index) {
    RETURN->v_int=-1;
    try {
        auto *p=modelState(SELF,API);
        const auto mesh=GET_NEXT_INT(ARGS);
        const auto bone=GET_NEXT_INT(ARGS);
        const auto *m=meshAt(p,mesh);
        if(!m || bone<0 || static_cast<uint64_t>(bone)>=m->mNumBones ||
           !m->mBones || !m->mBones[bone]) return;
        const auto *node=p->generated ? skinNode(p,mesh,bone) :
            uniqueNode(p->scene->mRootNode,m->mBones[bone]->mName);
        std::vector<SceneNodeEntry> nodes;
        if(!node || !sceneNodes(p,nodes)) return;
        for(size_t i=0;i<nodes.size();++i) {
            if(nodes[i].node!=node) continue;
            RETURN->v_int=i;
            return;
        }
    } catch(...) {}
}
CK_DLL_MFUN(model3d_set_bone_parent) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto mesh=GET_NEXT_INT(ARGS),bone=GET_NEXT_INT(ARGS),parent=GET_NEXT_INT(ARGS);
        auto *node=skinNode(p,mesh,bone);
        if(!node||parent< -1||parent==bone) return;
        auto *target=parent==-1?p->generated->mRootNode:skinNode(p,mesh,parent);
        if(!target) return;
        // Refuse cycles and preserve local transforms (not world-space pose).
        for(auto *q=target;q;q=q->mParent) if(q==node) return;
        auto *old=node->mParent;
        if(!old) return;
        if(old==target) { RETURN->v_int=1; return; }
        auto oldList=std::make_unique<aiNode*[]>(old->mNumChildren-1);
        auto newList=std::make_unique<aiNode*[]>(target->mNumChildren+1);
        unsigned n=0;
        for(unsigned i=0;i<old->mNumChildren;++i)
            if(old->mChildren[i]!=node) {
                if(n>=old->mNumChildren-1) return;
                oldList[n++]=old->mChildren[i];
            }
        if(n!=old->mNumChildren-1) return;
        for(unsigned i=0;i<target->mNumChildren;++i) newList[i]=target->mChildren[i];
        newList[target->mNumChildren]=node;
        delete[] old->mChildren; old->mChildren=oldList.release(); --old->mNumChildren;
        delete[] target->mChildren; target->mChildren=newList.release(); ++target->mNumChildren;
        node->mParent=target; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_bone_pose) {
    RETURN->v_int=0;
    auto *p=modelState(SELF,API);
    auto mesh=GET_NEXT_INT(ARGS),bone=GET_NEXT_INT(ARGS);
    auto x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS),z=GET_NEXT_FLOAT(ARGS);
    auto ax=GET_NEXT_FLOAT(ARGS),ay=GET_NEXT_FLOAT(ARGS),az=GET_NEXT_FLOAT(ARGS);
    auto *node=skinNode(p,mesh,bone);
    if(!node||!coordinate(x)||!coordinate(y)||!coordinate(z)||
       !coordinate(ax)||!coordinate(ay)||!coordinate(az)) return;
    constexpr double rad=3.14159265358979323846/180.0;
    aiMatrix4x4 t,rx,ry,rz;
    aiMatrix4x4::Translation(aiVector3D(x,y,z),t);
    aiMatrix4x4::RotationX(std::remainder(ax,360.0)*rad,rx);
    aiMatrix4x4::RotationY(std::remainder(ay,360.0)*rad,ry);
    aiMatrix4x4::RotationZ(std::remainder(az,360.0)*rad,rz);
    node->mTransformation=t*rz*ry*rx;
    RETURN->v_int=1;
}
CK_DLL_MFUN(model3d_reset_pose) {
    RETURN->v_int=0;
    auto *p=modelState(SELF,API); auto mesh=GET_NEXT_INT(ARGS);
    auto *m=editableMesh(p,mesh);
    if(!m||!m->HasBones()) return;
    for(unsigned b=0;b<m->mNumBones;++b) if(!skinNode(p,mesh,b)) return;
    for(unsigned b=0;b<m->mNumBones;++b) skinNode(p,mesh,b)->mTransformation=aiMatrix4x4();
    RETURN->v_int=1;
}
static void solveIk(Chuck_Object *SELF,void *ARGS,Chuck_DL_Return *RETURN,CK_DL_API API,
                    bool bounded) {
    RETURN->v_int=0;
    try {
        auto *state=modelState(SELF,API);
        const auto mesh=GET_NEXT_INT(ARGS), root=GET_NEXT_INT(ARGS), tip=GET_NEXT_INT(ARGS);
        const auto goal=GET_NEXT_VEC3(ARGS);
        const auto iterations=GET_NEXT_INT(ARGS);
        const auto tolerance=GET_NEXT_FLOAT(ARGS);
        const auto limits=bounded ?
            reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS)) : nullptr;
        if(!state || !state->generated || root==tip || iterations<1 || iterations>256 ||
           !coordinate(goal.x) || !coordinate(goal.y) || !coordinate(goal.z) ||
           !(tolerance>=1e-6 && tolerance<=1.0)) return;
        auto *first=skinNode(state,mesh,root);
        auto *last=skinNode(state,mesh,tip);
        if(!first || !last) return;

        struct Joint { aiNode *node; aiMatrix4x4 local, world; };
        std::vector<Joint> chain;
        for(auto *node=last;node && chain.size()<64;node=node->mParent) {
            chain.push_back({node,node->mTransformation,{}});
            if(node==first) break;
        }
        if(chain.back().node!=first) return;
        std::reverse(chain.begin(),chain.end());
        std::vector<double> maxAngles;
        if(bounded) {
            if(!limits || API->object->array_float_size(limits)!=chain.size()-1) return;
            constexpr double radians=3.14159265358979323846/180.0;
            for(size_t i=0;i+1<chain.size();++i) {
                const auto angle=API->object->array_float_get_idx(limits,i);
                if(!(angle>=0.0 && angle<=180.0)) return;
                maxAngles.push_back(angle*radians);
            }
        }
        aiMatrix4x4 parent;
        if(!skinWorld(state,first->mParent,parent)) return;
        auto update=[&](size_t start) {
            for(size_t i=start;i<chain.size();++i)
                chain[i].world=(i ? chain[i-1].world : parent)*chain[i].local;
        };
        update(0);
        const aiVector3D target(goal.x,goal.y,goal.z);
        const auto position=[](const aiMatrix4x4 &m) { return aiVector3D(m.a4,m.b4,m.c4); };
        const auto constrain=[&](size_t i) {
            if(!bounded) return;
            auto &local=chain[i].local;
            aiQuaternion rotation{aiMatrix3x3(local)};
            rotation.Normalize();
            const aiVector3D vector(rotation.x,rotation.y,rotation.z);
            const auto sine=vector.Length();
            if(2.0*std::atan2(sine,std::abs(rotation.w))<=maxAngles[i]) return;
            const auto offset=position(local);
            aiMatrix4x4::Rotation(maxAngles[i],vector*(rotation.w<0 ? -1/sine : 1/sine),local);
            local.a4=offset.x; local.b4=offset.y; local.c4=offset.z;
        };
        if(bounded) {
            for(size_t i=0;i+1<chain.size();++i) constrain(i);
            update(0);
        }
        const auto reached=[&] {
            return (position(chain.back().world)-target).SquareLength()<=tolerance*tolerance;
        };
        for(t_CKINT pass=0;pass<iterations && !reached();++pass) {
            for(size_t i=chain.size()-1;i-- > 0 && !reached();) {
                auto inverse=chain[i].world;
                if(std::abs(inverse.Determinant())<1e-8) return;
                inverse.Inverse();
                auto current=inverse*position(chain.back().world);
                auto desired=inverse*target;
                if(current.SquareLength()<1e-14 || desired.SquareLength()<1e-14) continue;
                current.Normalize(); desired.Normalize();
                const auto cosine=std::clamp(current*desired,ai_real(-1),ai_real(1));
                auto axis=current^desired;
                const auto sine=axis.Length();
                if(sine<1e-8) {
                    if(cosine>=0) continue;
                    axis=current^(std::abs(current.x)<0.8 ? aiVector3D(1,0,0) : aiVector3D(0,1,0));
                }
                aiMatrix4x4 turn;
                aiMatrix4x4::Rotation(std::atan2(sine,cosine),axis.Normalize(),turn);
                chain[i].local=chain[i].local*turn;
                if(!finiteMatrix(chain[i].local)) return;
                constrain(i);
                update(i);
            }
        }
        if(!reached()) return;
        for(const auto &joint:chain) joint.node->mTransformation=joint.local;
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_solve_ik) { solveIk(SELF,ARGS,RETURN,API,false); }
CK_DLL_MFUN(model3d_solve_ik_limited) { solveIk(SELF,ARGS,RETURN,API,true); }
namespace {
// One traversal of the skin weights and joint transforms, for either or both
// output streams. All validation precedes writes into ChucK arrays.
struct SkinSum { double x=0,y=0,z=0; };
bool deformSkin(ModelState *p,t_CKINT mesh,
                Chuck_DL_Api::ArrayFloat positions,Chuck_DL_Api::ArrayFloat normals,
                CK_DL_API API) {
    auto *m=meshAt(p,mesh);
    if(!m||!m->HasBones()||(!positions&&!normals)||
       (positions&&normals&&positions==normals)||
       (positions&&API->object->array_float_size(positions)!=static_cast<int64_t>(m->mNumVertices)*3)||
       (normals&&(!m->HasNormals()||API->object->array_float_size(normals)!=static_cast<int64_t>(m->mNumVertices)*3))) return false;
    aiMatrix4x4 inverseMesh;
    if(!p->generated) {
        if(!importedWorld(p,uniqueMeshNode(p->scene->mRootNode,static_cast<unsigned>(mesh)),inverseMesh)) return false;
        auto det=inverseMesh.Determinant();
        if(!std::isfinite(det)||det==0) return false;
        inverseMesh.Inverse();
        if(!finiteMatrix(inverseMesh)) return false;
    }
    // Allocate only the requested sums; joint transforms and weights are shared.
    std::vector<SkinSum> xyz(positions?m->mNumVertices:0),nrm(normals?m->mNumVertices:0);
    std::vector<double> weights(m->mNumVertices,0);
    auto accumulate=[](SkinSum &sum,const aiVector3D &v,double w) {
        sum.x+=double(v.x)*w; sum.y+=double(v.y)*w; sum.z+=double(v.z)*w;
    };
    for(unsigned b=0;b<m->mNumBones;++b) {
        aiMatrix4x4 world;
        if(p->generated) {
            if(!skinWorld(p,skinNode(p,mesh,b),world)) return false;
        } else {
            if(!importedWorld(p,uniqueNode(p->scene->mRootNode,m->mBones[b]->mName),world)) return false;
            world=inverseMesh*world;
        }
        world=world*m->mBones[b]->mOffsetMatrix;
        if(!finiteMatrix(world)) return false;
        aiMatrix3x3 normalMatrix;
        if(normals) {
            normalMatrix=aiMatrix3x3(world);
            auto det=normalMatrix.Determinant();
            if(!std::isfinite(det)||det==0) return false;
            normalMatrix.Inverse().Transpose();
        }
        for(unsigned j=0;j<m->mBones[b]->mNumWeights;++j) {
            auto weight=m->mBones[b]->mWeights[j];
            auto i=weight.mVertexId;
            double w=weight.mWeight;
            if(i>=m->mNumVertices||!unit(w)) return false;
            if(positions) accumulate(xyz[i],world*m->mVertices[i],w);
            if(normals) accumulate(nrm[i],normalMatrix*m->mNormals[i],w);
            weights[i]+=w;
        }
    }
    for(unsigned i=0;i<m->mNumVertices;++i) {
        double w=weights[i];
        if(w==0&&!p->generated) {
            if(positions) { auto v=m->mVertices[i]; xyz[i]={v.x,v.y,v.z}; }
            if(normals) { auto v=m->mNormals[i]; nrm[i]={v.x,v.y,v.z}; }
            w=1;
        }
        if(w<=0) return false;
        if(positions) {
            auto &q=xyz[i]; q.x/=w; q.y/=w; q.z/=w;
            if(!coordinate(q.x)||!coordinate(q.y)||!coordinate(q.z)) return false;
        }
        if(normals) {
            auto &q=nrm[i]; double len=std::hypot(q.x,q.y,q.z);
            if(!std::isfinite(len)||len<=1e-12) return false;
            q.x/=len; q.y/=len; q.z/=len;
        }
    }
    for(unsigned i=0;i<m->mNumVertices;++i) {
        if(positions) {
            const auto &q=xyz[i];
            API->object->array_float_set_idx(positions,3*i,q.x);
            API->object->array_float_set_idx(positions,3*i+1,q.y);
            API->object->array_float_set_idx(positions,3*i+2,q.z);
        }
        if(normals) {
            const auto &q=nrm[i];
            API->object->array_float_set_idx(normals,3*i,q.x);
            API->object->array_float_set_idx(normals,3*i+1,q.y);
            API->object->array_float_set_idx(normals,3*i+2,q.z);
        }
    }
    return true;
}
}
CK_DLL_MFUN(model3d_export_posed) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API); auto mesh=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(a) RETURN->v_int=deformSkin(p,mesh,a,nullptr,API);
    } catch(...) {}
}
CK_DLL_MFUN(model3d_export_posed_normals) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API); auto mesh=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(a) RETURN->v_int=deformSkin(p,mesh,nullptr,a,API);
    } catch(...) {}
}
CK_DLL_MFUN(model3d_export_posed_geometry) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API); auto mesh=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto b=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(a&&b) RETURN->v_int=deformSkin(p,mesh,a,b,API);
    } catch(...) {}
}


namespace {
const aiAnimation *animationAt(ModelState *p,t_CKINT index) {
    return p&&p->scene&&index>=0&&static_cast<uint64_t>(index)<p->scene->mNumAnimations
        ? p->scene->mAnimations[index] : nullptr;
}
}
// Generated clips use seconds as ticks and a shared time grid for all bones.
// Each frame stores six values per bone: local XYZ and Euler XYZ in degrees.
CK_DLL_MFUN(model3d_add_animation) {
    RETURN->v_int=-1;
    try {
        auto *p=modelState(SELF,API);
        auto mesh=GET_NEXT_INT(ARGS);
        auto name=GET_NEXT_STRING_SAFE(ARGS);
        auto times=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto poses=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto *m=editableMesh(p,mesh);
        if(!m||!m->HasBones()||!times||!poses||name.empty()||name.size()>255||
           name.find('\0')!=std::string::npos||p->generated->mNumAnimations>=256) return;
        auto count=API->object->array_float_size(times);
        if(count<2||count>10000||uint64_t(count)*m->mNumBones*6>6000000||
           API->object->array_float_size(poses)!=count*m->mNumBones*6) return;
        auto *scene=p->generated.get();
        for(unsigned i=0;i<scene->mNumAnimations;++i)
            if(scene->mAnimations[i]->mName==aiString(name)) return;
        std::vector<double> t(count);
        for(unsigned i=0;i<t.size();++i) {
            t[i]=API->object->array_float_get_idx(times,i);
            if(!std::isfinite(t[i])||t[i]>1e6||
               (i==0?t[i]!=0:t[i]<=t[i-1])) return;
        }
        auto clip=std::make_unique<aiAnimation>();
        clip->mName=aiString(name); clip->mTicksPerSecond=1; clip->mDuration=t.back();
        clip->mChannels=new aiNodeAnim*[m->mNumBones]();
        clip->mNumChannels=m->mNumBones;
        constexpr double rad=3.14159265358979323846/180.0;
        for(unsigned b=0;b<m->mNumBones;++b) {
            if(!skinNode(p,mesh,b)) return;
            auto channel=std::make_unique<aiNodeAnim>();
            channel->mNodeName=m->mBones[b]->mName;
            channel->mPositionKeys=new aiVectorKey[count];
            channel->mRotationKeys=new aiQuatKey[count];
            channel->mScalingKeys=new aiVectorKey[count];
            channel->mNumPositionKeys=channel->mNumRotationKeys=channel->mNumScalingKeys=count;
            for(unsigned k=0;k<t.size();++k) {
                double v[6];
                for(unsigned j=0;j<6;++j) {
                    v[j]=API->object->array_float_get_idx(poses,(uint64_t(k)*m->mNumBones+b)*6+j);
                    if(!coordinate(v[j])) return;
                }
                aiMatrix4x4 rx,ry,rz;
                aiMatrix4x4::RotationX(std::remainder(v[3],360.0)*rad,rx);
                aiMatrix4x4::RotationY(std::remainder(v[4],360.0)*rad,ry);
                aiMatrix4x4::RotationZ(std::remainder(v[5],360.0)*rad,rz);
                auto q=aiQuaternion(aiMatrix3x3(rz*ry*rx));
                q.Normalize();
                if(k) {
                    const auto &prev=channel->mRotationKeys[k-1].mValue;
                    if(prev.w*q.w+prev.x*q.x+prev.y*q.y+prev.z*q.z<0)
                        q=aiQuaternion(-q.w,-q.x,-q.y,-q.z);
                }
                channel->mPositionKeys[k]=aiVectorKey(t[k],aiVector3D(v[0],v[1],v[2]));
                channel->mRotationKeys[k]=aiQuatKey(t[k],q);
                channel->mScalingKeys[k]=aiVectorKey(t[k],aiVector3D(1,1,1));
            }
            clip->mChannels[b]=channel.release();
        }
        auto list=std::make_unique<aiAnimation*[]>(scene->mNumAnimations+1);
        for(unsigned i=0;i<scene->mNumAnimations;++i) list[i]=scene->mAnimations[i];
        list[scene->mNumAnimations]=clip.release();
        delete[] scene->mAnimations; scene->mAnimations=list.release();
        RETURN->v_int=scene->mNumAnimations++;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_animations) {
    auto *p=modelState(SELF,API);
    RETURN->v_int=p&&p->scene?static_cast<t_CKINT>(p->scene->mNumAnimations):-1;
}
CK_DLL_MFUN(model3d_animation_duration) {
    auto *p=modelState(SELF,API);
    auto *a=animationAt(p,GET_NEXT_INT(ARGS));
    RETURN->v_float=a&&a->mTicksPerSecond>0?a->mDuration/a->mTicksPerSecond:-1;
}
namespace {
template<class Key,class Value,class Interpolate>
bool sampleKeys(const Key *keys,unsigned n,double t,Value &out,Interpolate interpolate) {
    if(!n||!keys) return false;
    for(unsigned i=0;i<n;++i)
        if(!std::isfinite(keys[i].mTime)||(i&&keys[i].mTime<=keys[i-1].mTime)) return false;
    if(t<=keys[0].mTime) out=keys[0].mValue;
    else if(t>=keys[n-1].mTime) out=keys[n-1].mValue;
    else {
        auto hi=std::upper_bound(keys,keys+n,t,[](double v,const Key &k){return v<k.mTime;});
        auto lo=hi-1;
        out=interpolate(lo->mValue,hi->mValue,static_cast<ai_real>((t-lo->mTime)/(hi->mTime-lo->mTime)));
    }
    return true;
}
bool validQuaternion(const aiQuaternion &q) {
    double n=double(q.w)*q.w+double(q.x)*q.x+double(q.y)*q.y+double(q.z)*q.z;
    return std::isfinite(n)&&n>0;
}
struct LocalTRS { aiVector3D position; aiQuaternion rotation; aiVector3D scale; };
using ClipPose=std::unordered_map<const aiNode*,LocalTRS>;
using MatrixPose=std::unordered_map<const aiNode*,aiMatrix4x4>;
aiMatrix4x4 composeTRS(const LocalTRS &v) {
    aiMatrix4x4 m(v.rotation.GetMatrix()),s;
    aiMatrix4x4::Scaling(v.scale,s); m=m*s;
    m.a4=v.position.x; m.b4=v.position.y; m.c4=v.position.z;
    return m;
}
bool evaluateClip(ModelState *p,t_CKINT index,double seconds,t_CKINT loop,ClipPose &next) {
        auto *a=animationAt(p,index);
        if(!a||!std::isfinite(seconds)||(loop!=0&&loop!=1)||
           !std::isfinite(a->mDuration)||a->mDuration<=0||
           !std::isfinite(a->mTicksPerSecond)||a->mTicksPerSecond<=0||
           !a->mNumChannels||a->mNumMeshChannels||a->mNumMorphMeshChannels) return false;
        double duration=a->mDuration/a->mTicksPerSecond;
        if(!std::isfinite(duration)||duration<=0) return false;
        double t=seconds;
        if(loop) { t=std::fmod(t,duration); if(t<0) t+=duration; }
        else t=std::clamp(t,0.0,duration);
        t*=a->mTicksPerSecond;
        auto linear=[](const aiVector3D &x,const aiVector3D &y,ai_real u){return x+(y-x)*u;};
        auto spherical=[](const aiQuaternion &x,const aiQuaternion &y,ai_real u){
            aiQuaternion q; aiQuaternion::Interpolate(q,x,y,u); return q;
        };
        for(unsigned i=0;i<a->mNumChannels;++i) {
            auto *c=a->mChannels[i];
            if(!c) return false;
            auto *node=uniqueNode(p->scene->mRootNode,c->mNodeName);
            if(!node) return false;
            aiVector3D v,scale;
            aiQuaternion q;
            if(!sampleKeys(c->mPositionKeys,c->mNumPositionKeys,t,v,linear)||
               !sampleKeys(c->mRotationKeys,c->mNumRotationKeys,t,q,spherical)||
               !sampleKeys(c->mScalingKeys,c->mNumScalingKeys,t,scale,linear)||
               !validQuaternion(q)) return false;
            q.Normalize();
            aiMatrix4x4 matrix(q.GetMatrix()),s;
            aiMatrix4x4::Scaling(scale,s);
            matrix=matrix*s;
            matrix.a4=v.x; matrix.b4=v.y; matrix.c4=v.z;
            if(!finiteMatrix(matrix)||!next.emplace(node,LocalTRS{v,q,scale}).second) return false;
        }
    return true;
}
void applyClip(ModelState *p,MatrixPose &next) {
    if(p->generated) {
        for(const auto &item:next) const_cast<aiNode*>(item.first)->mTransformation=item.second;
    } else p->importedPose.swap(next);
}
}
CK_DLL_MFUN(model3d_sample_animation) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto index=GET_NEXT_INT(ARGS);
        double seconds=GET_NEXT_FLOAT(ARGS);
        auto loop=GET_NEXT_INT(ARGS);
        ClipPose pose; MatrixPose next;
        if(!evaluateClip(p,index,seconds,loop,pose)) return;
        for(const auto &item:pose) next.emplace(item.first,composeTRS(item.second));
        applyClip(p,next);
        p->playback=ModelState::Playback{};
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_save_bvh) {
    RETURN->v_int=0;
    try {
        auto *state=modelState(SELF,API);
        const auto rootIndex=GET_NEXT_INT(ARGS),clip=GET_NEXT_INT(ARGS);
        const auto fps=GET_NEXT_FLOAT(ARGS);
        const auto path=GET_NEXT_STRING_SAFE(ARGS);
        const auto *animation=animationAt(state,clip);
        if(!animation || !(fps>=1 && fps<=240) || path.find('\0')!=std::string::npos ||
           extension(path)!=".bvh" || !(animation->mTicksPerSecond>0)) return;
        const double seconds=animation->mDuration/animation->mTicksPerSecond;
        const double intervals=std::ceil(seconds*fps);
        if(!(intervals>=1 && intervals<10000)) return;
        const auto frames=static_cast<unsigned>(intervals)+1;
        std::vector<SceneNodeEntry> nodes;
        if(!sceneNodes(state,nodes) || !nodeIndex(nodes,rootIndex)) return;
        std::ostringstream data;
        data.imbue(std::locale::classic());
        data<<std::setprecision(10)<<"HIERARCHY\n";
        std::vector<const aiNode*> joints;
        std::unordered_set<std::string> names;
        const auto hierarchy=[&](auto &&self,const aiNode *node,unsigned level) -> bool {
            std::string name=node->mName.C_Str();
            if(level>64 || joints.size()>=256 || name.empty() || !names.insert(name).second ||
               !std::all_of(name.begin(),name.end(),[](unsigned char c) {
                   return std::isalnum(c) || c=='_' || c=='-' || c=='.';
               })) return false;
            joints.push_back(node);
            const std::string tab(2*level,' ');
            data<<tab<<(level ? "JOINT " : "ROOT ")<<name<<"\n"<<tab<<"{\n"
                <<tab<<"  OFFSET 0 0 0\n"
                <<tab<<"  CHANNELS 6 Xposition Yposition Zposition Zrotation Yrotation Xrotation\n";
            if(!node->mNumChildren) data<<tab<<"  End Site\n"<<tab<<"  {\n"
                                         <<tab<<"    OFFSET 0 0 0\n"<<tab<<"  }\n";
            for(unsigned i=0;i<node->mNumChildren;++i)
                if(!self(self,node->mChildren[i],level+1)) return false;
            data<<tab<<"}\n";
            return bool(data);
        };
        if(!hierarchy(hierarchy,nodes[rootIndex].node,0) || frames*joints.size()>1000000) return;
        data<<"MOTION\nFrames: "<<frames<<"\nFrame Time: "<<1.0/fps<<"\n";
        const double degrees=180.0/std::acos(-1.0);
        for(unsigned frame=0;frame<frames;++frame) {
            ClipPose pose;
            if(!evaluateClip(state,clip,frame/fps,0,pose)) return;
            bool animated=false;
            for(const auto *joint:joints) {
                LocalTRS local;
                const auto found=pose.find(joint);
                if(found==pose.end()) {
                    if(!finiteMatrix(joint->mTransformation)) return;
                    joint->mTransformation.Decompose(local.scale,local.rotation,local.position);
                } else {
                    local=found->second;
                    animated=true;
                }
                if(!validQuaternion(local.rotation) ||
                   !(std::abs(local.scale.x-1)<1e-5 && std::abs(local.scale.y-1)<1e-5 &&
                     std::abs(local.scale.z-1)<1e-5) ||
                   !validDeformPoint(projectionPoint(local.position))) return;
                local.rotation.Normalize();
                const auto rotation=local.rotation.GetMatrix();
                const double pitch=std::asin(std::clamp(-double(rotation.c1),-1.0,1.0));
                const bool singular=std::abs(rotation.c1)>=1-1e-7;
                const double yaw=singular ? std::atan2(-rotation.a2,rotation.b2)
                                          : std::atan2(rotation.b1,rotation.a1);
                const double roll=singular ? 0 : std::atan2(rotation.c2,rotation.c3);
                data<<local.position.x<<' '<<local.position.y<<' '<<local.position.z<<' '
                    <<yaw*degrees<<' '<<pitch*degrees<<' '<<roll*degrees<<' ';
            }
            if(!animated || !data) return;
            data<<'\n';
        }
        const auto payload=data.str();
        auto *file=mediaio::openNew(path.c_str());
        if(!file) return;
        const bool written=std::fwrite(payload.data(),1,payload.size(),file)==payload.size();
        const bool closed=std::fclose(file)==0;
        if(!written || !closed) {
            std::error_code error;
            fs::remove(path,error);
            return;
        }
        RETURN->v_int=1;
    } catch(...) {}
}
// Blend local TRS, never already-skinned positions or matrix coefficients.
// Require matching channel sets so missing tracks cannot depend on prior pose.
CK_DLL_MFUN(model3d_blend_animations) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto first=GET_NEXT_INT(ARGS);
        double firstTime=GET_NEXT_FLOAT(ARGS);
        auto second=GET_NEXT_INT(ARGS);
        double secondTime=GET_NEXT_FLOAT(ARGS);
        double weight=GET_NEXT_FLOAT(ARGS);
        auto loop=GET_NEXT_INT(ARGS);
        if(!unit(weight)) return;
        ClipPose x,y; MatrixPose next;
        if(!evaluateClip(p,first,firstTime,loop,x)||!evaluateClip(p,second,secondTime,loop,y)||x.size()!=y.size()) return;
        ai_real u=static_cast<ai_real>(weight);
        for(const auto &item:x) {
            auto it=y.find(item.first);
            if(it==y.end()) return;
            const auto &a=item.second; const auto &b=it->second;
            LocalTRS v;
            v.position=a.position+(b.position-a.position)*u;
            v.scale=a.scale+(b.scale-a.scale)*u;
            aiQuaternion::Interpolate(v.rotation,a.rotation,b.rotation,u);
            if(!validQuaternion(v.rotation)) return;
            v.rotation.Normalize();
            auto matrix=composeTRS(v);
            if(!finiteMatrix(matrix)) return;
            next.emplace(item.first,matrix);
        }
        applyClip(p,next);
        p->playback=ModelState::Playback{};
        RETURN->v_int=1;
    } catch(...) {}
}
namespace {
double playbackDuration(ModelState *p,t_CKINT clip) {
    auto *a=animationAt(p,clip);
    if(!a||!std::isfinite(a->mDuration)||!std::isfinite(a->mTicksPerSecond)||
       a->mDuration<=0||a->mTicksPerSecond<=0) return -1;
    double d=a->mDuration/a->mTicksPerSecond;
    return std::isfinite(d)&&d>0?d:-1;
}
double playbackCursor(double t,double d,t_CKINT loop) {
    if(!loop) return std::clamp(t,0.0,d);
    double u=std::fmod(t,d); return u<0?u+d:u;
}
bool playbackPose(ModelState *p,const ModelState::Playback &v) {
    ClipPose a,b; MatrixPose next;
    if(!evaluateClip(p,v.clip,v.cursor,v.loop,a)) return false;
    if(v.target>=0) {
        if(!evaluateClip(p,v.target,v.targetCursor,v.loop,b)||a.size()!=b.size()) return false;
        auto u=static_cast<ai_real>(std::clamp(v.elapsed/v.fade,0.0,1.0));
        for(auto &item:a) {
            auto it=b.find(item.first); if(it==b.end()) return false;
            auto &x=item.second; const auto &y=it->second;
            x.position=x.position+(y.position-x.position)*u;
            x.scale=x.scale+(y.scale-x.scale)*u;
            aiQuaternion q;
            aiQuaternion::Interpolate(q,x.rotation,y.rotation,u);
            if(!validQuaternion(q)) return false;
            q.Normalize(); x.rotation=q;
        }
    }
    for(const auto &item:a) {
        auto matrix=composeTRS(item.second);
        if(!finiteMatrix(matrix)) return false;
        next.emplace(item.first,matrix);
    }
    applyClip(p,next); return true;
}
}
CK_DLL_MFUN(model3d_play) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto clip=GET_NEXT_INT(ARGS),loop=GET_NEXT_INT(ARGS);
        if(!p||(loop!=0&&loop!=1)||playbackDuration(p,clip)<=0) return;
        ModelState::Playback v; v.clip=clip; v.loop=loop;
        if(!playbackPose(p,v)) return;
        p->playback=v; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_playback_speed) {
    RETURN->v_int=0;
    auto *p=modelState(SELF,API); double speed=GET_NEXT_FLOAT(ARGS);
    if(!p||p->playback.clip<0||!std::isfinite(speed)||speed<0.0625||speed>16) return;
    p->playback.speed=speed; RETURN->v_int=1;
}
CK_DLL_MFUN(model3d_playback_pause) {
    RETURN->v_int=0;
    auto *p=modelState(SELF,API); auto paused=GET_NEXT_INT(ARGS);
    if(!p||p->playback.clip<0||(paused!=0&&paused!=1)) return;
    p->playback.paused=paused; RETURN->v_int=1;
}
CK_DLL_MFUN(model3d_playback_seek) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API); double position=GET_NEXT_FLOAT(ARGS);
        if(!p||p->playback.clip<0||p->playback.target>=0||!std::isfinite(position)) return;
        auto v=p->playback; double d=playbackDuration(p,v.clip);
        if(d<=0) return;
        v.cursor=playbackCursor(position,d,v.loop); v.ended=!v.loop&&v.cursor>=d;
        if(!playbackPose(p,v)) return;
        p->playback=v; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_playback_fade) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto clip=GET_NEXT_INT(ARGS); double fade=GET_NEXT_FLOAT(ARGS);
        if(!p||p->playback.clip<0||p->playback.target>=0||clip==p->playback.clip||
           !std::isfinite(fade)||fade<=0||fade>3600||playbackDuration(p,clip)<=0) return;
        auto v=p->playback;
        v.target=clip; v.targetCursor=0; v.fade=fade; v.elapsed=0; v.ended=0;
        if(!playbackPose(p,v)) return;
        p->playback=v; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_playback_advance) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API); double delta=GET_NEXT_FLOAT(ARGS);
        if(!p||p->playback.clip<0||!std::isfinite(delta)||delta<0||delta>86400) return;
        auto v=p->playback;
        if(v.paused||v.ended) { RETURN->v_int=1; return; }
        double d=playbackDuration(p,v.clip);
        if(d<=0) return;
        v.cursor=playbackCursor(v.cursor+delta*v.speed,d,v.loop);
        if(v.target>=0) {
            double targetDuration=playbackDuration(p,v.target); if(targetDuration<=0) return;
            v.targetCursor=playbackCursor(v.targetCursor+delta*v.speed,targetDuration,v.loop);
            v.elapsed=std::min(v.fade,v.elapsed+delta);
            if(v.elapsed>=v.fade) {
                v.clip=v.target; v.cursor=v.targetCursor; v.target=-1;
                v.fade=0; v.elapsed=0; v.ended=!v.loop&&v.cursor>=targetDuration;
            }
        } else v.ended=!v.loop&&v.cursor>=d;
        if(!playbackPose(p,v)) return;
        p->playback=v; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_playback_time) {
    auto *p=modelState(SELF,API);
    RETURN->v_float=p&&p->playback.clip>=0?p->playback.cursor:-1;
}
CK_DLL_MFUN(model3d_playback_clip) {
    auto *p=modelState(SELF,API); RETURN->v_int=p?p->playback.clip:-1;
}
CK_DLL_MFUN(model3d_playback_ended) {
    auto *p=modelState(SELF,API); RETURN->v_int=p&&p->playback.clip>=0&&p->playback.ended;
}
CK_DLL_MFUN(model3d_playback_stop) {
    auto *p=modelState(SELF,API);
    if(p) p->playback=ModelState::Playback{};
}
CK_DLL_MFUN(model3d_reset_animation) {
    RETURN->v_int=0;
    auto *p=modelState(SELF,API);
    if(!p||!p->scene||p->generated) return;
    p->importedPose.clear(); p->playback=ModelState::Playback{}; RETURN->v_int=1;
}

CK_DLL_MFUN(model3d_create_silhouette) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto threshold=GET_NEXT_INT(ARGS);
        double depth=GET_NEXT_FLOAT(ARGS);
        if(!p||!a||w<1||w>256||h<1||h>256||threshold<1||threshold>255||
           !std::isfinite(depth)||depth<0.0001||depth>1000000||
           API->object->array_int_size(a)!=w*h) return;
        std::vector<unsigned char> mask(w*h);
        for(size_t i=0;i<mask.size();++i) {
            auto v=API->object->array_int_get_idx(a,i);
            if(v<0||v>255) return;
            mask[i]=v>=threshold;
        }
        auto solid=[&](int x,int y){return x>=0&&x<w&&y>=0&&y<h&&mask[y*w+x];};
        std::vector<aiVector3D> verts,normals;
        std::vector<unsigned> indices;
        auto quad=[&](aiVector3D a,aiVector3D b,aiVector3D c,aiVector3D d,aiVector3D n) {
            unsigned i=static_cast<unsigned>(verts.size());
            verts.insert(verts.end(),{a,b,c,d});
            normals.insert(normals.end(),4,n);
            indices.insert(indices.end(),{i,i+1,i+2,i,i+2,i+3});
        };
        ai_real z=static_cast<ai_real>(depth/2);
        for(int y=0;y<h;++y) for(int x=0;x<w;++x) if(solid(x,y)) {
            ai_real l=x-w/2.0,r=l+1,t=h/2.0-y,b=t-1;
            aiVector3D A(l,b,z),B(r,b,z),C(r,t,z),D(l,t,z);
            aiVector3D E(l,b,-z),F(r,b,-z),G(r,t,-z),H(l,t,-z);
            quad(A,B,C,D,{0,0,1}); quad(E,H,G,F,{0,0,-1});
            if(!solid(x-1,y)) quad(E,A,D,H,{-1,0,0});
            if(!solid(x+1,y)) quad(B,F,G,C,{1,0,0});
            if(!solid(x,y-1)) quad(D,C,G,H,{0,1,0});
            if(!solid(x,y+1)) quad(E,F,B,A,{0,-1,0});
            if(verts.size()>1000000||indices.size()>3000000) return;
        }
        if(verts.empty()) return;
        auto shading=std::make_unique<aiVector3D[]>(normals.size());
        std::copy(normals.begin(),normals.end(),shading.get());
        if(!makeMesh(p,verts,indices)) return;
        p->generated->mMeshes[0]->mNormals=shading.release();
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_create_heightmap) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        double step=GET_NEXT_FLOAT(ARGS),scale=GET_NEXT_FLOAT(ARGS);
        if(!p||!a||w<2||h<2||w>512||h>512||
           !std::isfinite(step)||step<0.0001||step>1000000||
           !std::isfinite(scale)||scale<0||scale>1000000||
           API->object->array_float_size(a)!=w*h) return;
        size_t n=w*h;
        std::vector<aiVector3D> verts;
        verts.reserve(n);
        auto uv=std::make_unique<aiVector3D[]>(n);
        for(int y=0;y<h;++y) for(int x=0;x<w;++x) {
            size_t i=y*w+x;
            double v=API->object->array_float_get_idx(a,i);
            if(!std::isfinite(v)||v<0||v>1) return;
            verts.emplace_back((x-(w-1)*0.5)*step,((h-1)*0.5-y)*step,v*scale);
            uv[i]=aiVector3D(double(x)/(w-1),1.0-double(y)/(h-1),0);
        }
        std::vector<unsigned> indices;
        indices.reserve(6*(w-1)*(h-1));
        for(int y=0;y<h-1;++y) for(int x=0;x<w-1;++x) {
            unsigned i=y*w+x,j=i+static_cast<unsigned>(w);
            indices.insert(indices.end(),{i,j,i+1,i+1,j,j+1});
        }
        struct Sum { double x=0,y=0,z=0; };
        std::vector<Sum> sums(n);
        for(size_t i=0;i<indices.size();i+=3) {
            auto A=verts[indices[i]],B=verts[indices[i+1]],C=verts[indices[i+2]];
            double ux=double(B.x)-A.x,uy=double(B.y)-A.y,uz=double(B.z)-A.z;
            double vx=double(C.x)-A.x,vy=double(C.y)-A.y,vz=double(C.z)-A.z;
            Sum cross{uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx};
            for(size_t k=i;k<i+3;++k) {
                auto &s=sums[indices[k]];
                s.x+=cross.x; s.y+=cross.y; s.z+=cross.z;
            }
        }
        auto normals=std::make_unique<aiVector3D[]>(n);
        for(size_t i=0;i<n;++i) {
            auto s=sums[i]; double len=std::hypot(s.x,s.y,s.z);
            if(!std::isfinite(len)||len<=0) return;
            normals[i]=aiVector3D(s.x/len,s.y/len,s.z/len);
        }
        if(!makeMesh(p,verts,indices)) return;
        auto *mesh=p->generated->mMeshes[0];
        mesh->mNormals=normals.release();
        mesh->mTextureCoords[0]=uv.release(); mesh->mNumUVComponents[0]=2;
        RETURN->v_int=1;
    } catch(...) {}
}
namespace {
void renderOrthographicFrame(Chuck_Object *SELF, CK_DL_API API, void *ARGS, Chuck_DL_Return *RETURN, bool opaque) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto index=GET_NEXT_INT(ARGS),w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        double span=GET_NEXT_FLOAT(ARGS);
        auto rgb=GET_NEXT_INT(ARGS);
        auto background=opaque?GET_NEXT_INT(ARGS):0;
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto *m=meshAt(p,index);
        if(!m||!a||w<1||h<1||w>2048||h>2048||w*h>4194304||
           !std::isfinite(span)||span<0.0001||span>1e9||rgb<0||rgb>0xffffff||background<0||background>0xffffff||
           m->mNumVertices>1000000||m->mNumFaces>1000000||
           API->object->array_int_size(a)!=w*h*4) return;
        aiMatrix4x4 t,rx,ry,rz,s;
        constexpr double rad=3.14159265358979323846/180.0;
        auto &c=p->controls;
        aiMatrix4x4::Translation(aiVector3D(c[0],c[1],c[2]),t);
        aiMatrix4x4::RotationX(static_cast<ai_real>(std::remainder(c[3],360.0)*rad),rx);
        aiMatrix4x4::RotationY(static_cast<ai_real>(std::remainder(c[4],360.0)*rad),ry);
        aiMatrix4x4::RotationZ(static_cast<ai_real>(std::remainder(c[5],360.0)*rad),rz);
        aiMatrix4x4::Scaling(aiVector3D(c[6],c[7],c[8]),s);
        auto transform=t*rz*ry*rx*s;
        struct V { double x,y,z; };
        std::vector<V> verts;
        verts.reserve(m->mNumVertices);
        double factor=h/span;
        for(unsigned i=0;i<m->mNumVertices;++i) {
            auto v=transform*m->mVertices[i];
            if(!std::isfinite(v.x)||!std::isfinite(v.y)||!std::isfinite(v.z)) return;
            verts.push_back({w*0.5+v.x*factor,h*0.5-v.y*factor,v.z});
        }
        auto edge=[](V a,V b,double x,double y) {
            return (b.x-a.x)*(y-a.y)-(b.y-a.y)*(x-a.x);
        };
        std::vector<double> depth(w*h,-std::numeric_limits<double>::infinity());
        std::vector<unsigned char> pixels(w*h*4,0);
        if(opaque) for(size_t i=0;i<pixels.size();i+=4) {
            for(int c=0;c<3;++c) pixels[i+c]=(background>>(16-8*c))&255;
            pixels[i+3]=255;
        }
        uint64_t work=0;
        for(unsigned f=0;f<m->mNumFaces;++f) {
            const auto &face=m->mFaces[f];
            if(face.mNumIndices!=3) return;
            for(unsigned k=0;k<3;++k) if(face.mIndices[k]>=verts.size()) return;
            V A=verts[face.mIndices[0]],B=verts[face.mIndices[1]],C=verts[face.mIndices[2]];
            double area=edge(A,B,C.x,C.y);
            if(!std::isfinite(area)||area==0) continue;
            double minX=std::min({A.x,B.x,C.x}),maxX=std::max({A.x,B.x,C.x});
            double minY=std::min({A.y,B.y,C.y}),maxY=std::max({A.y,B.y,C.y});
            if(maxX<0.5||maxY<0.5||minX>w-0.5||minY>h-0.5) continue;
            int x0=static_cast<int>(std::max(0.0,std::ceil(minX-0.5)));
            int y0=static_cast<int>(std::max(0.0,std::ceil(minY-0.5)));
            int x1=static_cast<int>(std::min(double(w-1),std::floor(maxX-0.5)));
            int y1=static_cast<int>(std::min(double(h-1),std::floor(maxY-0.5)));
            if(x1<x0||y1<y0) continue;
            work+=uint64_t(x1-x0+1)*(y1-y0+1);
            if(work>100000000) return;
            double ux=(B.x-A.x)/factor,uy=-(B.y-A.y)/factor,uz=B.z-A.z;
            double vx=(C.x-A.x)/factor,vy=-(C.y-A.y)/factor,vz=C.z-A.z;
            double nx=uy*vz-uz*vy,ny=uz*vx-ux*vz,nz=ux*vy-uy*vx;
            double len=std::hypot(nx,ny,nz);
            if(!std::isfinite(len)||len<=0) continue;
            double light=0.25+0.75*std::clamp(nz/len,0.0,1.0);
            unsigned char colors[3];
            for(int k=0;k<3;++k) colors[k]=static_cast<unsigned char>(
                std::lround(((rgb>>(16-8*k))&255)*light));
            for(int y=y0;y<=y1;++y) for(int x=x0;x<=x1;++x) {
                double px=x+0.5,py=y+0.5;
                double u=edge(B,C,px,py)/area,v=edge(C,A,px,py)/area,q=edge(A,B,px,py)/area;
                if(u< -1e-12||v< -1e-12||q< -1e-12) continue;
                double z=u*A.z+v*B.z+q*C.z;
                size_t i=static_cast<size_t>(y)*w+x;
                if(z<=depth[i]) continue;
                depth[i]=z;
                for(int k=0;k<3;++k) pixels[4*i+k]=colors[k];
                pixels[4*i+3]=255;
            }
        }
        for(size_t i=0;i<pixels.size();++i) API->object->array_int_set_idx(a,i,pixels[i]);
        RETURN->v_int=1;
    } catch(...) {}
}
}
CK_DLL_MFUN(model3d_render_orthographic) {
    renderOrthographicFrame(SELF,API,ARGS,RETURN,false);
}
CK_DLL_MFUN(model3d_render_orthographic_opaque) {
    renderOrthographicFrame(SELF,API,ARGS,RETURN,true);
}
CK_DLL_MFUN(model3d_project_triangles) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto index=GET_NEXT_INT(ARGS),w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        double span=GET_NEXT_FLOAT(ARGS);
        auto rgb=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto *m=meshAt(p,index);
        if(!m||!a||w<1||h<1||w>4096||h>4096||
           !std::isfinite(span)||span<0.0001||span>1e9||rgb<0||rgb>0xffffff||
           m->mNumVertices>1000000||m->mNumFaces<1||m->mNumFaces>4096||
           API->object->array_float_size(a)!=static_cast<t_CKINT>(m->mNumFaces)*7) return;
        aiMatrix4x4 t,rx,ry,rz,s;
        constexpr double rad=3.14159265358979323846/180.0;
        auto &c=p->controls;
        aiMatrix4x4::Translation(aiVector3D(c[0],c[1],c[2]),t);
        aiMatrix4x4::RotationX(static_cast<ai_real>(std::remainder(c[3],360.0)*rad),rx);
        aiMatrix4x4::RotationY(static_cast<ai_real>(std::remainder(c[4],360.0)*rad),ry);
        aiMatrix4x4::RotationZ(static_cast<ai_real>(std::remainder(c[5],360.0)*rad),rz);
        aiMatrix4x4::Scaling(aiVector3D(c[6],c[7],c[8]),s);
        auto transform=t*rz*ry*rx*s;
        struct V { double x,y,z; };
        std::vector<V> verts;
        verts.reserve(m->mNumVertices);
        double factor=h/span;
        for(unsigned i=0;i<m->mNumVertices;++i) {
            auto v=transform*m->mVertices[i];
            double x=w*0.5+v.x*factor,y=h*0.5-v.y*factor;
            if(!std::isfinite(x)||!std::isfinite(y)||std::abs(x)>1000000||std::abs(y)>1000000||!std::isfinite(v.z)) return;
            verts.push_back({x,y,v.z});
        }
        struct Triangle { double depth; std::array<double,7> values; };
        std::vector<Triangle> out;
        out.reserve(m->mNumFaces);
        for(unsigned f=0;f<m->mNumFaces;++f) {
            const auto &face=m->mFaces[f];
            if(face.mNumIndices!=3) return;
            for(unsigned k=0;k<3;++k) if(face.mIndices[k]>=verts.size()) return;
            V A=verts[face.mIndices[0]],B=verts[face.mIndices[1]],C=verts[face.mIndices[2]];
            double ux=(B.x-A.x)/factor,uy=-(B.y-A.y)/factor,uz=B.z-A.z;
            double vx=(C.x-A.x)/factor,vy=-(C.y-A.y)/factor,vz=C.z-A.z;
            double nx=uy*vz-uz*vy,ny=uz*vx-ux*vz,nz=ux*vy-uy*vx;
            double len=std::hypot(nx,ny,nz);
            if(!std::isfinite(len)) return;
            double light=0.25+0.75*(len>0?std::clamp(nz/len,0.0,1.0):0.0);
            unsigned color=0;
            for(int k=0;k<3;++k) color=(color<<8)|static_cast<unsigned>(
                std::lround(((rgb>>(16-8*k))&255)*light));
            out.push_back({(A.z+B.z+C.z)/3.0,{A.x,A.y,B.x,B.y,C.x,C.y,double(color)}});
        }
        std::stable_sort(out.begin(),out.end(),[](const Triangle &a,const Triangle &b){
            return a.depth<b.depth;
        });
        for(size_t i=0;i<out.size();++i) for(size_t k=0;k<7;++k)
            API->object->array_float_set_idx(a,7*i+k,out[i].values[k]);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_export_audio) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto index=GET_NEXT_INT(ARGS),axis=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto *m=meshAt(p,index);
        if(!m||!a||axis<0||axis>2||m->mNumVertices<1||m->mNumVertices>1000000) return;
        auto count=API->object->array_float_size(a);
        if(count<1||count>33554432) return;
        std::vector<double> values;
        values.reserve(m->mNumVertices);
        double lo=std::numeric_limits<double>::infinity(),hi=-lo;
        for(unsigned i=0;i<m->mNumVertices;++i) {
            const auto &v=m->mVertices[i];
            double sample=axis==0?v.x:axis==1?v.y:v.z;
            if(!std::isfinite(sample)) return;
            lo=std::min(lo,sample); hi=std::max(hi,sample);
            values.push_back(sample);
        }
        // Normalize coordinate range to bipolar PCM; constant axes are silent.
        double mid=lo*0.5+hi*0.5,half=hi*0.5-lo*0.5;
        for(auto &v:values) v=half>0?std::clamp((v-mid)/half,-1.0,1.0):0.0;
        // Uniformly sample the vertex sequence, preserving both endpoints.
        for(t_CKINT i=0;i<count;++i) {
            double position=count==1?0.0:double(i)*(values.size()-1)/(count-1);
            size_t left=std::min(static_cast<size_t>(position),values.size()-1);
            size_t right=std::min(left+1,values.size()-1);
            double mix=position-left;
            double sample=values[left]*(1.0-mix)+values[right]*mix;
            API->object->array_float_set_idx(a,i,std::clamp(sample,-1.0,1.0));
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_export_pitches) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto index=GET_NEXT_INT(ARGS),axis=GET_NEXT_INT(ARGS);
        auto low=GET_NEXT_INT(ARGS),high=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto *m=meshAt(p,index);
        if(!m||!a||axis<0||axis>2||low<0||high>127||low>high||
           m->mNumVertices<1||m->mNumVertices>1000000) return;
        auto n=API->object->array_int_size(a);
        if(n<1||n>100000) return;
        std::vector<double> values;
        values.reserve(m->mNumVertices);
        double lo=std::numeric_limits<double>::infinity(),hi=-lo;
        for(unsigned i=0;i<m->mNumVertices;++i) {
            const auto &v=m->mVertices[i];
            double x=axis==0?v.x:axis==1?v.y:v.z;
            if(!std::isfinite(x)) return;
            lo=std::min(lo,x); hi=std::max(hi,x);
            values.push_back(x);
        }
        double mid=lo*0.5+hi*0.5,half=hi*0.5-lo*0.5;
        for(auto &v:values)
            v=half>0?std::clamp(0.5+0.5*((v-mid)/half),0.0,1.0):0.5;
        for(t_CKINT i=0;i<n;++i) {
            double pos=n==1?0.0:double(i)*(values.size()-1)/(n-1);
            size_t left=std::min(static_cast<size_t>(pos),values.size()-1);
            size_t right=std::min(left+1,values.size()-1);
            double mix=pos-left;
            double v=values[left]*(1-mix)+values[right]*mix;
            API->object->array_int_set_idx(a,i,low+std::lround(std::clamp(v,0.0,1.0)*(high-low)));
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(model3d_create_boxes) {
    RETURN->v_int=0;
    try {
        auto *p=modelState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!p||!a) return;
        auto n=API->object->array_float_size(a);
        if(n<6||n>4096*6||n%6) return;
        std::vector<aiVector3D> vertices;
        std::vector<unsigned> indices;
        vertices.reserve(n/6*24); indices.reserve(n/6*36);
        // Separate vertices per face retain sharp edges and face normals.
        constexpr unsigned corners[6][4]={{0,3,2,1},{4,5,6,7},{0,1,5,4},
                                         {3,7,6,2},{0,4,7,3},{1,2,6,5}};
        const aiVector3D normals[6]={{0,0,-1},{0,0,1},{0,-1,0},{0,1,0},{-1,0,0},{1,0,0}};
        auto ns=std::make_unique<aiVector3D[]>(n/6*24);
        auto uv=std::make_unique<aiVector3D[]>(n/6*24);
        const aiVector3D faceUV[4]={{0,0,0},{1,0,0},{1,1,0},{0,1,0}};
        for(t_CKINT i=0;i<n;i+=6) {
            double v[6];
            for(int k=0;k<6;++k) {
                v[k]=API->object->array_float_get_idx(a,i+k);
                if(!coordinate(v[k])) return;
            }
            for(int k=0;k<3;++k)
                if(!(static_cast<ai_real>(v[k])<static_cast<ai_real>(v[k+3]))) return;
            ai_real x0=v[0],y0=v[1],z0=v[2],x1=v[3],y1=v[4],z1=v[5];
            aiVector3D box[8]={{x0,y0,z0},{x1,y0,z0},{x1,y1,z0},{x0,y1,z0},
                                {x0,y0,z1},{x1,y0,z1},{x1,y1,z1},{x0,y1,z1}};
            for(unsigned f=0;f<6;++f) {
                unsigned offset=static_cast<unsigned>(vertices.size());
                for(unsigned k=0;k<4;++k) {
                    vertices.push_back(box[corners[f][k]]);
                    ns[offset+k]=normals[f]; uv[offset+k]=faceUV[k];
                }
                indices.insert(indices.end(),{offset,offset+1,offset+2,offset,offset+2,offset+3});
            }
        }
        if(!makeMesh(p,vertices,indices)) return;
        auto *mesh=p->generated->mMeshes[0];
        mesh->mNormals=ns.release(); mesh->mTextureCoords[0]=uv.release();
        mesh->mNumUVComponents[0]=2;
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_SFUN(model_cryptomatte_available) {
#ifdef MODEL_CRYPTOMATTE
    RETURN->v_int=1;
#else
    RETURN->v_int=0;
#endif
}

#ifdef MODEL_CRYPTOMATTE
CK_DLL_SFUN(model_cryptomatte_hash) {
    RETURN->v_int=-1;
    try {
        const auto name=GET_NEXT_STRING_SAFE(ARGS);
        if(!name.empty() && name.size()<=4096)
            RETURN->v_int=model_cryptomatte::hash(name);
    } catch(...) {}
}

CK_DLL_SFUN(model_save_cryptomatte) {
    RETURN->v_int=0;
    try {
        const auto path=GET_NEXT_STRING_SAFE(ARGS),layer=GET_NEXT_STRING_SAFE(ARGS);
        const auto width=GET_NEXT_INT(ARGS),height=GET_NEXT_INT(ARGS),samples=GET_NEXT_INT(ARGS);
        auto ids=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto hashes=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(extension(path)!=".exr" || path.find('\0')!=std::string::npos ||
           layer.empty() || layer.size()>48 || width<1 || height<1 || width>8192 ||
           height>8192 || samples<1 || samples>64 || !ids || !hashes ||
           !std::all_of(layer.begin(),layer.end(),[](unsigned char value) {
               return (value>='A' && value<='Z') || (value>='a' && value<='z') ||
                      (value>='0' && value<='9') || value=='_';
           })) return;
        const auto count=width*height;
        const auto hashCount=API->object->array_int_size(hashes);
        if(count>4000000 || count*samples>32000000 || hashCount<1 || hashCount>4096 ||
           API->object->array_int_size(ids)!=count*samples || fs::exists(path)) return;
        std::vector<float> encoded(hashCount+1);
        std::unordered_set<float> used;
        for(t_CKINT i=0;i<hashCount;++i) {
            const auto value=API->object->array_int_get_idx(hashes,i);
            if(value<0 || static_cast<uint64_t>(value)>UINT32_MAX) return;
            encoded[i+1]=model_cryptomatte::encode(static_cast<uint32_t>(value));
            if(!used.insert(encoded[i+1]).second) return;
        }

        std::vector<std::array<float,12>> pixels(count);
        for(t_CKINT pixel=0;pixel<count;++pixel) {
            std::array<t_CKINT,64> sorted{};
            for(t_CKINT sample=0;sample<samples;++sample) {
                sorted[sample]=API->object->array_int_get_idx(ids,pixel*samples+sample);
                if(sorted[sample]<0 || sorted[sample]>hashCount) return;
            }
            std::sort(sorted.begin(),sorted.begin()+samples);
            std::array<std::pair<t_CKINT,t_CKINT>,64> ranked{};
            size_t ranks=0;
            for(t_CKINT begin=0;begin<samples;) {
                auto end=begin+1;
                while(end<samples && sorted[end]==sorted[begin]) ++end;
                if(sorted[begin]) ranked[ranks++]={end-begin,sorted[begin]};
                begin=end;
            }
            std::sort(ranked.begin(),ranked.begin()+ranks,std::greater<>());
            for(size_t rank=0;rank<std::min<size_t>(6,ranks);++rank) {
                pixels[pixel][2*rank]=encoded[ranked[rank].second];
                pixels[pixel][2*rank+1]=static_cast<float>(ranked[rank].first)/samples;
            }
        }
        const fs::path directory=path+".writing";
        if(!fs::create_directory(directory)) return;
        const auto temporary=directory/"image.exr";
        std::error_code error;
        try {
            model_cryptomatte::write(temporary,layer,width,height,pixels);
            fs::create_hard_link(temporary,path);
            RETURN->v_int=1;
        } catch(...) {}
        fs::remove(temporary,error);
        fs::remove(directory,error);
    } catch(...) {}
}
#endif

CK_DLL_QUERY(ModelIO) {
    QUERY->setname(QUERY, "ModelIO");
    QUERY->begin_class(QUERY, "ModelIO", "Object");
    QUERY->add_sfun(QUERY,model_cryptomatte_available,"int","cryptomatteAvailable");
#ifdef MODEL_CRYPTOMATTE
    QUERY->add_sfun(QUERY,model_cryptomatte_hash,"int","cryptomatteHash");
    QUERY->add_arg(QUERY,"string","name");
    QUERY->add_sfun(QUERY,model_save_cryptomatte,"int","saveCryptomatte");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"string","layer");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","samples");
    QUERY->add_arg(QUERY,"int[]","sampleIds");
    QUERY->add_arg(QUERY,"int[]","hashes");
#endif
    QUERY->add_sfun(QUERY,model_sample_texture_field,"float","sampleTextureField");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"vec3","position");
    QUERY->add_arg(QUERY,"int","seed");
    QUERY->add_arg(QUERY,"float","parameter");
    QUERY->add_sfun(QUERY,model_sample_box_placements,"int","sampleBoxPlacements");
    QUERY->add_arg(QUERY,"vec3","minimum");
    QUERY->add_arg(QUERY,"vec3","maximum");
    QUERY->add_arg(QUERY,"int","seed");
    QUERY->add_arg(QUERY,"float","minimumDistance");
    QUERY->add_arg(QUERY,"vec3[]","positions");
    QUERY->add_sfun(QUERY,model_sample_bezier,"int","sampleBezier");
    QUERY->add_arg(QUERY,"vec3[]","controls");
    QUERY->add_arg(QUERY,"vec3[]","samples");
    QUERY->add_sfun(QUERY,model_sample_polyline,"int","samplePolyline");
    QUERY->add_arg(QUERY,"vec3[]","controls");
    QUERY->add_arg(QUERY,"vec3[]","samples");
    QUERY->add_sfun(QUERY,model_sample_nurbs,"int","sampleNurbs");
    QUERY->add_arg(QUERY,"vec3[]","controls");
    QUERY->add_arg(QUERY,"float[]","weights");
    QUERY->add_arg(QUERY,"float[]","knots");
    QUERY->add_arg(QUERY,"int","degree");
    QUERY->add_arg(QUERY,"vec3[]","samples");
    QUERY->add_sfun(QUERY,model_round_polyline,"int","roundPolyline");
    QUERY->add_arg(QUERY,"vec3[]","controls");
    QUERY->add_arg(QUERY,"float","setback");
    QUERY->add_arg(QUERY,"int","segments");
    QUERY->add_arg(QUERY,"vec3[]","samples");
    QUERY->add_sfun(QUERY,model_compose_transform,"int","composeTransform");
    QUERY->add_arg(QUERY,"vec3","translation");
    QUERY->add_arg(QUERY,"vec4","rotation");
    QUERY->add_arg(QUERY,"vec3","scale");
    QUERY->add_arg(QUERY,"vec3","pivot");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_sfun(QUERY,model_multiply_transforms,"int","multiplyTransforms");
    QUERY->add_arg(QUERY,"float[]","left");
    QUERY->add_arg(QUERY,"float[]","right");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_sfun(QUERY,model_relative_transform,"int","relativeTransform");
    QUERY->add_arg(QUERY,"float[]","world");
    QUERY->add_arg(QUERY,"float[]","parent");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_sfun(QUERY, model_valid, "int", "valid");
    QUERY->add_arg(QUERY, "string", "path");
    QUERY->add_sfun(QUERY, model_meshes, "int", "meshes");
    QUERY->add_arg(QUERY, "string", "path");
    QUERY->add_sfun(QUERY, model_vertices, "int", "vertices");
    QUERY->add_arg(QUERY, "string", "path");
    QUERY->add_sfun(QUERY, model_convert, "int", "convert");
    QUERY->add_arg(QUERY, "string", "source");
    QUERY->add_arg(QUERY, "string", "destination");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"Model3D","Object");
    modelOffset=QUERY->add_mvar(QUERY,"int","@modelNative",FALSE);
    if(modelOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,model3d_ctor);
    QUERY->add_dtor(QUERY,model3d_dtor);
    QUERY->add_mfun(QUERY,model3d_load,"int","load");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,model3d_save,"int","save");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,model3d_loaded,"int","loaded");
    QUERY->add_mfun(QUERY,model3d_meshes,"int","meshes");
    QUERY->add_mfun(QUERY,model3d_vertices,"int","vertices");
    QUERY->add_mfun(QUERY,model3d_reset,"void","reset");
    QUERY->add_mfun(QUERY,model3d_clear,"void","clear");
    QUERY->add_mfun(QUERY,model3d_copy_from,"int","copyFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_mfun(QUERY,model3d_copy_mesh_from,"int","copyMeshFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_array_mesh_from,"int","arrayMeshFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","count");
    QUERY->add_arg(QUERY,"vec3","step");
    QUERY->add_mfun(QUERY,model3d_mirror_mesh_from,"int","mirrorMeshFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","axis");
    QUERY->add_arg(QUERY,"float","plane");
    QUERY->add_mfun(QUERY,model3d_place_mesh_from,"int","placeMeshFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"vec3[]","positions");
    QUERY->add_mfun(QUERY,model_sample_surface_placements,"int","sampleSurfacePlacements");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","seed");
    QUERY->add_arg(QUERY,"float","minimumDistance");
    QUERY->add_arg(QUERY,"vec3[]","positions");
    QUERY->add_arg(QUERY,"vec3[]","normals");
    QUERY->add_mfun(QUERY,model_vertex_placements,"int","vertexPlacements");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"vec3[]","positions");
    QUERY->add_mfun(QUERY,model3d_solid_booleans_available,"int","solidBooleansAvailable");
    QUERY->add_mfun(QUERY,model3d_solid_boolean_from,"int","solidBooleanFrom");
    QUERY->add_arg(QUERY,"Model3D[]","sources");
    QUERY->add_arg(QUERY,"int[]","meshes");
    QUERY->add_arg(QUERY,"int","operation");
    QUERY->add_mfun(QUERY,model3d_get_x,"float","x");
    QUERY->add_mfun(QUERY,model3d_set_x,"float","x");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,model3d_get_y,"float","y");
    QUERY->add_mfun(QUERY,model3d_set_y,"float","y");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,model3d_get_z,"float","z");
    QUERY->add_mfun(QUERY,model3d_set_z,"float","z");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,model3d_get_rotationX,"float","rotationX");
    QUERY->add_mfun(QUERY,model3d_set_rotationX,"float","rotationX");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,model3d_get_rotationY,"float","rotationY");
    QUERY->add_mfun(QUERY,model3d_set_rotationY,"float","rotationY");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,model3d_get_rotationZ,"float","rotationZ");
    QUERY->add_mfun(QUERY,model3d_set_rotationZ,"float","rotationZ");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,model3d_get_scaleX,"float","scaleX");
    QUERY->add_mfun(QUERY,model3d_set_scaleX,"float","scaleX");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,model3d_get_scaleY,"float","scaleY");
    QUERY->add_mfun(QUERY,model3d_set_scaleY,"float","scaleY");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,model3d_get_scaleZ,"float","scaleZ");
    QUERY->add_mfun(QUERY,model3d_set_scaleZ,"float","scaleZ");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,model3d_export_pitches,"int","exportPitches");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","axis");
    QUERY->add_arg(QUERY,"int","lowPitch");
    QUERY->add_arg(QUERY,"int","highPitch");
    QUERY->add_arg(QUERY,"int[]","pitches");
    QUERY->add_mfun(QUERY,model3d_export_audio,"int","exportAudioSamples");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","axis");
    QUERY->add_arg(QUERY,"float[]","samples");
    QUERY->add_mfun(QUERY,model3d_project_triangles,"int","projectTriangles");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float","verticalSpan");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float[]","triangles");
    QUERY->add_mfun(QUERY,model3d_render_orthographic_opaque,"int","renderOrthographic");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float","verticalSpan");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"int","backgroundRGB");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,model3d_render_orthographic,"int","renderOrthographic");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float","verticalSpan");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,model3d_create_heightmap,"int","createHeightmap");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float[]","heights");
    QUERY->add_arg(QUERY,"float","spacing");
    QUERY->add_arg(QUERY,"float","heightScale");
    QUERY->add_mfun(QUERY,model3d_create_silhouette,"int","createSilhouette");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int[]","alpha");
    QUERY->add_arg(QUERY,"int","threshold");
    QUERY->add_arg(QUERY,"float","depth");
    QUERY->add_mfun(QUERY,model3d_create_mesh,"int","createMesh");
    QUERY->add_arg(QUERY,"float[]","xyz");
    QUERY->add_arg(QUERY,"int[]","triangles");
    QUERY->add_mfun(QUERY,model3d_create_polygon_mesh,"int","createPolygonMesh");
    QUERY->add_arg(QUERY,"float[]","xyz");
    QUERY->add_arg(QUERY,"int[]","faceSizes");
    QUERY->add_arg(QUERY,"int[]","corners");
    QUERY->add_mfun(QUERY,model3d_create_boxes,"int","createBoxes");
    QUERY->add_arg(QUERY,"float[]","boxes");
    QUERY->add_mfun(QUERY,model3d_create_box,"int","createBox");
    QUERY->add_arg(QUERY,"float","width");
    QUERY->add_arg(QUERY,"float","height");
    QUERY->add_arg(QUERY,"float","depth");
    QUERY->add_mfun(QUERY,model3d_create_icosphere,"int","createIcosphere");
    QUERY->add_arg(QUERY,"float","radius");
    QUERY->add_arg(QUERY,"int","subdivisions");
    QUERY->add_mfun(QUERY,model3d_mesh_vertices,"int","meshVertices");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_faces,"int","faces");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_triangulated_faces,"int","triangulatedFaces");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_export_triangulated_indices,"int","exportTriangulatedIndices");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int[]","indices");
    QUERY->add_mfun(QUERY,model3d_export_triangulated_indices_option,"int","exportTriangulatedIndices");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int[]","indices");
    QUERY->add_arg(QUERY,"int","allowWarpedQuads");
    QUERY->add_mfun(QUERY,model3d_edges,"int","edges");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_export_edges,"int","exportEdges");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int[]","indices");
    QUERY->add_mfun(QUERY,model3d_vertex,"float","vertexAt");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","axis");
    QUERY->add_mfun(QUERY,model3d_face_size,"int","faceSize");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","face");
    QUERY->add_mfun(QUERY,model3d_face_index,"int","faceIndex");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","face");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,model3d_set_face_indices,"int","setFaceIndices");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","face");
    QUERY->add_arg(QUERY,"int[]","indices");
    QUERY->add_mfun(QUERY,model3d_fill_face,"int","fillFace");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int[]","indices");
    QUERY->add_mfun(QUERY,model3d_duplicate_faces,"int","duplicateFaces");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int[]","faces");
    QUERY->add_mfun(QUERY,model3d_connect_face_vertices,"int","connectFaceVertices");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","face");
    QUERY->add_arg(QUERY,"int","startVertex");
    QUERY->add_arg(QUERY,"int","endVertex");
    QUERY->add_mfun(QUERY,model3d_extrude_face,"int","extrudeFace");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","face");
    QUERY->add_arg(QUERY,"vec3","offset");
    QUERY->add_mfun(QUERY,model3d_extrude_profile,"int","extrudeProfile");
    QUERY->add_arg(QUERY,"vec3[]","profile");
    QUERY->add_arg(QUERY,"vec3","offset");
    QUERY->add_mfun(QUERY,model3d_inset_face,"int","insetFace");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","face");
    QUERY->add_arg(QUERY,"float","distance");
    QUERY->add_mfun(QUERY,model3d_bridge_loops,"int","bridgeLoops");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int[]","startLoop");
    QUERY->add_arg(QUERY,"int[]","endLoop");
    QUERY->add_mfun(QUERY,model3d_triangulate_mesh,"int","triangulateMesh");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_subdivide_mesh,"int","subdivideMesh");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_subdivide_catmull_clark,"int","subdivideCatmullClark");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_quadrangulate_mesh,"int","quadrangulateMesh");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_merge_vertices,"int","mergeVertices");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","target");
    QUERY->add_arg(QUERY,"int[]","sources");
    QUERY->add_mfun(QUERY,model3d_weld_duplicate_vertices,"int","weldDuplicateVertices");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_dissolve_edge,"int","dissolveEdge");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","firstVertex");
    QUERY->add_arg(QUERY,"int","lastVertex");
    QUERY->add_mfun(QUERY,model3d_simplify_planar,"int","simplifyPlanar");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_project_topology,"int","projectTopology");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"Model3D","surface");
    QUERY->add_arg(QUERY,"int","surfaceMesh");
    QUERY->add_arg(QUERY,"float","maximumDistance");
    QUERY->add_mfun(QUERY,model3d_section_plane,"int","sectionPlane");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"vec3","origin");
    QUERY->add_arg(QUERY,"vec3","normal");
    QUERY->add_arg(QUERY,"float[]","segments");
    QUERY->add_mfun(QUERY,model3d_bisect_plane,"int","bisectPlane");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"vec3","origin");
    QUERY->add_arg(QUERY,"vec3","normal");
    QUERY->add_mfun(QUERY,model3d_intersect_cutter,"int","intersectCutter");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"Model3D","cutter");
    QUERY->add_arg(QUERY,"int","cutterMesh");
    QUERY->add_arg(QUERY,"int","cutterFace");
    QUERY->add_arg(QUERY,"float[]","segments");
    QUERY->add_mfun(QUERY,model3d_cut_with_geometry,"int","cutWithGeometry");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"Model3D","cutter");
    QUERY->add_arg(QUERY,"int","cutterMesh");
    QUERY->add_arg(QUERY,"int","cutterFace");
    QUERY->add_mfun(QUERY,model3d_bevel_edge,"int","bevelEdge");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","firstVertex");
    QUERY->add_arg(QUERY,"int","lastVertex");
    QUERY->add_arg(QUERY,"float","radius");
    QUERY->add_arg(QUERY,"int","segments");
    QUERY->add_arg(QUERY,"float","profile");
    QUERY->add_mfun(QUERY,model3d_set_vertex,"int","setVertex");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"float","z");
    QUERY->add_mfun(QUERY,model3d_export_vertices,"int","exportVertices");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float[]","xyz");
    QUERY->add_mfun(QUERY,model3d_export_triangles,"int","exportTriangles");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int[]","triangles");
    QUERY->add_mfun(QUERY,model3d_add_mesh,"int","addMesh");
    QUERY->add_arg(QUERY,"float[]","xyz");
    QUERY->add_arg(QUERY,"int[]","triangles");
    QUERY->add_mfun(QUERY,model3d_remove_mesh,"int","removeMesh");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_set_mesh_vertex,"int","setVertex");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"float","z");
    QUERY->add_mfun(QUERY,model3d_loft_profiles,"int","loftProfiles");
    QUERY->add_arg(QUERY,"vec3[]","sections");
    QUERY->add_arg(QUERY,"int","pointsPerSection");
    QUERY->add_arg(QUERY,"int","closed");
    QUERY->add_mfun(QUERY,model3d_create_nurbs_surface,"int","createNurbsSurface");
    QUERY->add_arg(QUERY,"vec3[]","controls");
    QUERY->add_arg(QUERY,"float[]","weights");
    QUERY->add_arg(QUERY,"float[]","knotsU");
    QUERY->add_arg(QUERY,"float[]","knotsV");
    QUERY->add_arg(QUERY,"int","controlWidth");
    QUERY->add_arg(QUERY,"int","degreeU");
    QUERY->add_arg(QUERY,"int","degreeV");
    QUERY->add_arg(QUERY,"int","columns");
    QUERY->add_arg(QUERY,"int","rows");
    QUERY->add_mfun(QUERY,model3d_revolve_profile,"int","revolveProfile");
    QUERY->add_arg(QUERY,"vec3[]","profile");
    QUERY->add_arg(QUERY,"vec3","axisOrigin");
    QUERY->add_arg(QUERY,"vec3","axisDirection");
    QUERY->add_arg(QUERY,"float","angle");
    QUERY->add_arg(QUERY,"int","segments");
    QUERY->add_mfun(QUERY,model3d_screw_profile,"int","screwProfile");
    QUERY->add_arg(QUERY,"vec3[]","profile");
    QUERY->add_arg(QUERY,"vec3","axisOrigin");
    QUERY->add_arg(QUERY,"vec3","axisDirection");
    QUERY->add_arg(QUERY,"float","angle");
    QUERY->add_arg(QUERY,"int","segments");
    QUERY->add_arg(QUERY,"float","rise");
    QUERY->add_mfun(QUERY,model3d_solidify_from,"int","solidifyFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float","thickness");
    QUERY->add_mfun(QUERY,model3d_skin_graph,"int","skinGraph");
    QUERY->add_arg(QUERY,"vec3[]","vertices");
    QUERY->add_arg(QUERY,"int[]","edgePairs");
    QUERY->add_arg(QUERY,"float[]","radii");
    QUERY->add_arg(QUERY,"float","spacing");
    QUERY->add_mfun(QUERY,model3d_wireframe_from,"int","wireframeFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float","radius");
    QUERY->add_arg(QUERY,"float","spacing");
    QUERY->add_mfun(QUERY,model3d_build_mesh_from,"int","buildMeshFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","faceCount");
    QUERY->add_mfun(QUERY,model3d_create_implicit_surface,"int","createImplicitSurface");
    QUERY->add_arg(QUERY,"float[]","field");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","depth");
    QUERY->add_arg(QUERY,"vec3","origin");
    QUERY->add_arg(QUERY,"vec3","spacing");
    QUERY->add_arg(QUERY,"float","threshold");
    QUERY->add_mfun(QUERY,model3d_create_contour_mesh,"int","createContourMesh");
    QUERY->add_arg(QUERY,"float[]","xy");
    QUERY->add_arg(QUERY,"int[]","contourSizes");
    QUERY->add_mfun(QUERY,model3d_extrude_contours,"int","extrudeContours");
    QUERY->add_arg(QUERY,"float[]","xy");
    QUERY->add_arg(QUERY,"int[]","contourSizes");
    QUERY->add_arg(QUERY,"float","depth");
    QUERY->add_mfun(QUERY,model3d_bevel_contours,"int","bevelContours");
    QUERY->add_arg(QUERY,"float[]","xy");
    QUERY->add_arg(QUERY,"int[]","contourSizes");
    QUERY->add_arg(QUERY,"float","depth");
    QUERY->add_arg(QUERY,"float","radius");
    QUERY->add_arg(QUERY,"int","segments");
    QUERY->add_arg(QUERY,"float","profile");
    QUERY->add_mfun(QUERY,model3d_remesh_from,"int","remeshFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float","spacing");
    QUERY->add_mfun(QUERY,model3d_decimate_from,"int","decimateFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float","cellSize");
    QUERY->add_mfun(QUERY,model3d_weld_from,"int","weldFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_edge_split_from,"int","edgeSplitFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float","angle");
    QUERY->add_mfun(QUERY,model3d_uv_seams_from,"int","uvSeamsFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int[]","edges");
    QUERY->add_mfun(QUERY,model3d_multires_from,"int","multiresFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","level");
    QUERY->add_mfun(QUERY,model3d_deform_axial_from,"int","deformAxialFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_arg(QUERY,"int","axis");
    QUERY->add_arg(QUERY,"vec3","pivot");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_mfun(QUERY,model3d_lattice_from,"int","latticeFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","depth");
    QUERY->add_arg(QUERY,"vec3","origin");
    QUERY->add_arg(QUERY,"vec3","spacing");
    QUERY->add_arg(QUERY,"vec3[]","offsets");
    QUERY->add_mfun(QUERY,model3d_displace_from,"int","displaceFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"vec3[]","offsets");
    QUERY->add_arg(QUERY,"float","strength");
    QUERY->add_mfun(QUERY,model3d_cast_from,"int","castFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","shape");
    QUERY->add_arg(QUERY,"int","axis");
    QUERY->add_arg(QUERY,"vec3","center");
    QUERY->add_arg(QUERY,"float","radius");
    QUERY->add_arg(QUERY,"float","strength");
    QUERY->add_mfun(QUERY,model3d_warp_from,"int","warpFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"vec3","center");
    QUERY->add_arg(QUERY,"vec3","target");
    QUERY->add_arg(QUERY,"float","radius");
    QUERY->add_arg(QUERY,"float","strength");
    QUERY->add_mfun(QUERY,model3d_wave_from,"int","waveFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","travelAxis");
    QUERY->add_arg(QUERY,"int","heightAxis");
    QUERY->add_arg(QUERY,"float","amplitude");
    QUERY->add_arg(QUERY,"float","wavelength");
    QUERY->add_arg(QUERY,"float","phase");
    QUERY->add_mfun(QUERY,model3d_sculpt_from,"int","sculptFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","operation");
    QUERY->add_arg(QUERY,"vec3","center");
    QUERY->add_arg(QUERY,"float","radius");
    QUERY->add_arg(QUERY,"float","strength");
    QUERY->add_arg(QUERY,"vec3","direction");
    QUERY->add_arg(QUERY,"int","falloff");
    QUERY->add_mfun(QUERY,model3d_refine_sculpt_from,"int","refineSculptFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"vec3","center");
    QUERY->add_arg(QUERY,"float","radius");
    QUERY->add_arg(QUERY,"float","edgeLength");
    QUERY->add_arg(QUERY,"int","passes");
    QUERY->add_mfun(QUERY,model3d_sculpt_symmetric_from,"int","sculptSymmetricFrom");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","operation");
    QUERY->add_arg(QUERY,"vec3","center");
    QUERY->add_arg(QUERY,"float","radius");
    QUERY->add_arg(QUERY,"float","strength");
    QUERY->add_arg(QUERY,"vec3","direction");
    QUERY->add_arg(QUERY,"int","falloff");
    QUERY->add_arg(QUERY,"int","axes");
    QUERY->add_arg(QUERY,"vec3","pivot");
    QUERY->add_mfun(QUERY,model3d_transform_mesh,"int","transformMesh");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_mfun(QUERY,model3d_export_transformed_vertices,"int","exportTransformedVertices");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_arg(QUERY,"float[]","vertices");
    QUERY->add_mfun(QUERY,model3d_compute_normals,"int","computeNormals");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_compute_weighted_normals,"int","computeWeightedNormals");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","weighting");
    QUERY->add_mfun(QUERY,model3d_export_computed_normals,"int","exportComputedNormals");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float[]","normals");
    QUERY->add_mfun(QUERY,model3d_export_computed_normals_option,"int","exportComputedNormals");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float[]","normals");
    QUERY->add_arg(QUERY,"int","allowWarpedQuads");
    QUERY->add_mfun(QUERY,model3d_has_normals,"int","hasNormals");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_export_normals,"int","exportNormals");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float[]","xyz");
    QUERY->add_mfun(QUERY,model3d_set_uv,"int","setUV");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float[]","uv");
    QUERY->add_mfun(QUERY,model3d_export_uv,"int","exportUV");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float[]","uv");
    QUERY->add_mfun(QUERY,model3d_transform_uv,"int","transformUV");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_mfun(QUERY,model3d_transfer_attributes,"int","transferAttributes");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"Model3D","source");
    QUERY->add_arg(QUERY,"int","sourceMesh");
    QUERY->add_arg(QUERY,"int","channels");
    QUERY->add_arg(QUERY,"float","maximumDistance");
    QUERY->add_mfun(QUERY,model3d_material,"int","addMaterial");
    QUERY->add_arg(QUERY,"string","name");
    QUERY->add_arg(QUERY,"float","red");
    QUERY->add_arg(QUERY,"float","green");
    QUERY->add_arg(QUERY,"float","blue");
    QUERY->add_arg(QUERY,"float","opacity");
    QUERY->add_mfun(QUERY,model3d_material_count,"int","materials");
    QUERY->add_mfun(QUERY,model3d_material_at,"int","materialAt");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_export_material,"int","exportMaterial");
    QUERY->add_arg(QUERY,"int","materialIndex");
    QUERY->add_arg(QUERY,"float[]","properties");
    QUERY->add_mfun(QUERY,model3d_export_material_lighting,"int","exportMaterialLighting");
    QUERY->add_arg(QUERY,"int","materialIndex");
    QUERY->add_arg(QUERY,"float[]","properties");
    QUERY->add_mfun(QUERY,model3d_set_pbr_material,"int","setPbrMaterial");
    QUERY->add_arg(QUERY,"int","material");
    QUERY->add_arg(QUERY,"vec3","color");
    QUERY->add_arg(QUERY,"float","metallic");
    QUERY->add_arg(QUERY,"float","roughness");
    QUERY->add_arg(QUERY,"vec3","emission");
    QUERY->add_mfun(QUERY,model3d_base_texture_count,"int","baseColorTextures");
    QUERY->add_arg(QUERY,"int","materialIndex");
    QUERY->add_mfun(QUERY,model3d_base_texture_path,"string","baseColorTexturePath");
    QUERY->add_arg(QUERY,"int","materialIndex");
    QUERY->add_arg(QUERY,"int","slot");
    QUERY->add_mfun(QUERY,model3d_embedded_texture_format,"string","embeddedBaseColorFormat");
    QUERY->add_arg(QUERY,"int","materialIndex");
    QUERY->add_arg(QUERY,"int","slot");
    QUERY->add_mfun(QUERY,model3d_export_embedded_texture,"int","exportEmbeddedBaseColor");
    QUERY->add_arg(QUERY,"int","materialIndex");
    QUERY->add_arg(QUERY,"int","slot");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,model3d_assign_material,"int","assignMaterial");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","material");
    QUERY->add_mfun(QUERY,model3d_set_colors,"int","setColors");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float[]","rgba");
    QUERY->add_mfun(QUERY,model3d_export_colors,"int","exportColors");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float[]","rgba");
    QUERY->add_mfun(QUERY,model3d_set_skin,"int","setSkin");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","boneCount");
    QUERY->add_arg(QUERY,"float[]","weights");
    QUERY->add_mfun(QUERY,model3d_bones,"int","bones");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_export_weights,"int","exportWeights");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float[]","weights");
    QUERY->add_mfun(QUERY,model3d_set_skin_weights,"int","setSkinWeights");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float[]","weights");
    QUERY->add_mfun(QUERY,model3d_node_count,"int","nodes");
    QUERY->add_mfun(QUERY,model3d_camera_count,"int","cameras");
    QUERY->add_mfun(QUERY,model3d_light_count,"int","lights");
    QUERY->add_mfun(QUERY,model3d_export_camera,"int","exportCamera");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_mfun(QUERY,model3d_export_light,"int","exportLight");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_mfun(QUERY,model3d_node_parent,"int","nodeParent");
    QUERY->add_arg(QUERY,"int","nodeIndex");
    QUERY->add_mfun(QUERY,model3d_node_mesh_count,"int","nodeMeshes");
    QUERY->add_arg(QUERY,"int","nodeIndex");
    QUERY->add_mfun(QUERY,model3d_node_mesh_at,"int","nodeMeshAt");
    QUERY->add_arg(QUERY,"int","nodeIndex");
    QUERY->add_arg(QUERY,"int","slot");
    QUERY->add_mfun(QUERY,model3d_node_local_matrix,"int","exportNodeLocalMatrix");
    QUERY->add_arg(QUERY,"int","nodeIndex");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_mfun(QUERY,model3d_node_world_matrix,"int","exportNodeWorldMatrix");
    QUERY->add_arg(QUERY,"int","nodeIndex");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_mfun(QUERY,model3d_export_node_trs,"int","exportNodeTRS");
    QUERY->add_arg(QUERY,"int","nodeIndex");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_mfun(QUERY,model3d_bone_parent,"int","boneParent");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","bone");
    QUERY->add_mfun(QUERY,model3d_bone_node_index,"int","boneNodeIndex");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","bone");
    QUERY->add_mfun(QUERY,model3d_set_bone_parent,"int","setBoneParent");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","bone");
    QUERY->add_arg(QUERY,"int","parent");
    QUERY->add_mfun(QUERY,model3d_bone_pose,"int","setBonePose");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","bone");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"float","z");
    QUERY->add_arg(QUERY,"float","rotationX");
    QUERY->add_arg(QUERY,"float","rotationY");
    QUERY->add_arg(QUERY,"float","rotationZ");
    QUERY->add_mfun(QUERY,model3d_reset_pose,"int","resetPose");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_mfun(QUERY,model3d_solve_ik,"int","solveIK");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","rootBone");
    QUERY->add_arg(QUERY,"int","tipBone");
    QUERY->add_arg(QUERY,"vec3","target");
    QUERY->add_arg(QUERY,"int","iterations");
    QUERY->add_arg(QUERY,"float","tolerance");
    QUERY->add_mfun(QUERY,model3d_solve_ik_limited,"int","solveIK");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"int","rootBone");
    QUERY->add_arg(QUERY,"int","tipBone");
    QUERY->add_arg(QUERY,"vec3","target");
    QUERY->add_arg(QUERY,"int","iterations");
    QUERY->add_arg(QUERY,"float","tolerance");
    QUERY->add_arg(QUERY,"float[]","maxLocalDegrees");
    QUERY->add_mfun(QUERY,model3d_export_posed,"int","exportPosedVertices");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float[]","xyz");
    QUERY->add_mfun(QUERY,model3d_export_posed_normals,"int","exportPosedNormals");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float[]","xyz");
    QUERY->add_mfun(QUERY,model3d_export_posed_geometry,"int","exportPosedGeometry");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"float[]","xyz");
    QUERY->add_arg(QUERY,"float[]","normals");
    QUERY->add_mfun(QUERY,model3d_add_animation,"int","addAnimation");
    QUERY->add_arg(QUERY,"int","mesh");
    QUERY->add_arg(QUERY,"string","name");
    QUERY->add_arg(QUERY,"float[]","times");
    QUERY->add_arg(QUERY,"float[]","poses");
    QUERY->add_mfun(QUERY,model3d_animations,"int","animations");
    QUERY->add_mfun(QUERY,model3d_animation_duration,"float","animationDuration");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,model3d_blend_animations,"int","blendAnimations");
    QUERY->add_arg(QUERY,"int","clipA");
    QUERY->add_arg(QUERY,"float","firstSeconds");
    QUERY->add_arg(QUERY,"int","clipB");
    QUERY->add_arg(QUERY,"float","secondSeconds");
    QUERY->add_arg(QUERY,"float","weight");
    QUERY->add_arg(QUERY,"int","loop");
    QUERY->add_mfun(QUERY,model3d_play,"int","playAnimation");
    QUERY->add_arg(QUERY,"int","clip");
    QUERY->add_arg(QUERY,"int","loop");
    QUERY->add_mfun(QUERY,model3d_playback_speed,"int","playbackSpeed");
    QUERY->add_arg(QUERY,"float","speed");
    QUERY->add_mfun(QUERY,model3d_playback_pause,"int","pauseAnimation");
    QUERY->add_arg(QUERY,"int","paused");
    QUERY->add_mfun(QUERY,model3d_playback_seek,"int","seekAnimation");
    QUERY->add_arg(QUERY,"float","position");
    QUERY->add_mfun(QUERY,model3d_playback_fade,"int","fadeAnimation");
    QUERY->add_arg(QUERY,"int","clip");
    QUERY->add_arg(QUERY,"float","duration");
    QUERY->add_mfun(QUERY,model3d_playback_advance,"int","advanceAnimation");
    QUERY->add_arg(QUERY,"float","delta");
    QUERY->add_mfun(QUERY,model3d_playback_time,"float","playbackTime");
    QUERY->add_mfun(QUERY,model3d_playback_clip,"int","playbackClip");
    QUERY->add_mfun(QUERY,model3d_playback_ended,"int","playbackEnded");
    QUERY->add_mfun(QUERY,model3d_playback_stop,"void","stopAnimation");
    QUERY->add_mfun(QUERY,model3d_reset_animation,"int","resetAnimation");
    QUERY->add_mfun(QUERY,model3d_sample_animation,"int","sampleAnimation");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","seconds");
    QUERY->add_arg(QUERY,"int","loop");
    QUERY->add_mfun(QUERY,model3d_save_bvh,"int","saveBvh");
    QUERY->add_arg(QUERY,"int","rootNode");
    QUERY->add_arg(QUERY,"int","clip");
    QUERY->add_arg(QUERY,"float","fps");
    QUERY->add_arg(QUERY,"string","path");
    return QUERY->end_class(QUERY);
}
