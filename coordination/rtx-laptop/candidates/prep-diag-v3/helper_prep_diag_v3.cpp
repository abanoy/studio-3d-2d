// HAS experimental OpenRemix client. Original implementation; SDK notices retained upstream.
#include "../upstream/remix_c.h"
#include "../upstream/remix_native_ext.h"
#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <stdexcept>
#include <string>
#include <vector>

namespace fs=std::filesystem;
static void require(bool ok,const char* message){if(!ok)throw std::runtime_error(message);}
static void check(remixapi_ErrorCode code,const char* action){if(code){std::fprintf(stderr,"%s: API 0x%x\n",action,unsigned(code));throw std::runtime_error(action);}}
struct Reader {
  std::ifstream f;
  explicit Reader(const fs::path& p):f(p,std::ios::binary){require(bool(f),"cannot open scene");}
  template<class T>T get(){T t{};f.read(reinterpret_cast<char*>(&t),sizeof(t));require(bool(f),"truncated scene");return t;}
  float value(float lo=-1e6f,float hi=1e6f){float x=get<float>();require(std::isfinite(x)&&x>=lo&&x<=hi,"invalid scene number");return x;}
  remixapi_Float3D vec(float lo=-1e6f,float hi=1e6f){return{value(lo,hi),value(lo,hi),value(lo,hi)};}
};
struct Surface {
  std::vector<remixapi_HardcodedVertex> v;std::vector<uint32_t> i;
  remixapi_Float3D albedo{};float roughness=0,metallic=0;bool doubleSided=false;
  remixapi_MeshHandle mesh=nullptr;remixapi_MaterialHandle material=nullptr;
};
struct Light {remixapi_Float3D position{},radiance{};float radius=0;remixapi_LightHandle handle=nullptr;};
struct Scene {
 uint64_t generation=0;uint32_t width=0,height=0;remixapi_CameraInfoParameterizedEXT camera{};
 std::vector<Surface> surfaces;std::vector<Light> lights;
 explicit Scene(const fs::path& path){
  require(fs::file_size(path)<=32ull*1024*1024,"scene byte budget exceeded");
  Reader r(path);const char magic[]="HASRTX01";for(int i=0;i<8;i++)require(r.get<char>()==magic[i],"scene magic/version mismatch");
  generation=r.get<uint64_t>();width=r.get<uint32_t>();height=r.get<uint32_t>();auto ns=r.get<uint32_t>(),nl=r.get<uint32_t>();
  require(generation>0&&generation<=(1ull<<53)-1&&width>=64&&width<=1920&&height>=64&&height<=1920&&ns>0&&ns<=256&&nl>0&&nl<=32,"scene budget/header invalid");
  camera.sType=REMIXAPI_STRUCT_TYPE_CAMERA_INFO_PARAMETERIZED_EXT;
  camera.position=r.vec();camera.right=r.vec(-1,1);camera.up=r.vec(-1,1);camera.forward=r.vec(-1,1);
  auto dot=[](remixapi_Float3D a,remixapi_Float3D b){return a.x*b.x+a.y*b.y+a.z*b.z;};
  require(std::abs(dot(camera.right,camera.right)-1)<1e-4f&&std::abs(dot(camera.up,camera.up)-1)<1e-4f&&std::abs(dot(camera.forward,camera.forward)-1)<1e-4f&&std::abs(dot(camera.right,camera.up))<1e-4f&&std::abs(dot(camera.right,camera.forward))<1e-4f&&std::abs(dot(camera.up,camera.forward))<1e-4f,"camera axes invalid");
  camera.fovYInDegrees=r.value(1,175);camera.nearPlane=r.value(.001f,10000);camera.farPlane=r.value(.002f,1e6f);camera.aspect=float(width)/height;require(camera.nearPlane<camera.farPlane,"camera clipping invalid");
  surfaces.resize(ns);uint64_t total=0,totalIndices=0;
  for(auto& s:surfaces){auto nv=r.get<uint32_t>(),ni=r.get<uint32_t>(),ds=r.get<uint32_t>();total+=nv;
   totalIndices+=ni;require(nv>=3&&total<=500000&&ni>0&&totalIndices<=3000000&&ni%3==0&&ds<=1,"mesh budget invalid");s.doubleSided=ds;s.albedo=r.vec(0,1);s.roughness=r.value(.02f,1);s.metallic=r.value(0,1);s.v.resize(nv);s.i.resize(ni);
   for(auto& v:s.v){for(auto& a:v.position)a=r.value();for(auto& a:v.normal)a=r.value(-1,1);float len=0;for(auto a:v.normal)len+=a*a;require(std::abs(len-1)<1e-3f,"mesh normal invalid");v.color=0xffffffff;}
   for(auto& i:s.i){i=r.get<uint32_t>();require(i<nv,"mesh index invalid");}
  }
  lights.resize(nl);for(auto& l:lights){l.position=r.vec();l.radius=r.value(.001f,1000);l.radiance=r.vec(0,1e6f);}
  require(r.f.peek()==EOF,"unexpected scene trailing data");
 }
 void create(remixapi_Interface& api){uint64_t id=0x4841530000000000ull;
  for(auto& s:surfaces){remixapi_MaterialInfoOpaqueEXT opaque{};opaque.sType=REMIXAPI_STRUCT_TYPE_MATERIAL_INFO_OPAQUE_EXT;opaque.albedoConstant=s.albedo;opaque.opacityConstant=1;opaque.roughnessConstant=s.roughness;opaque.metallicConstant=s.metallic;opaque.alphaTestType=7;
   remixapi_MaterialInfo m{};m.sType=REMIXAPI_STRUCT_TYPE_MATERIAL_INFO;m.pNext=&opaque;m.hash=++id;check(api.CreateMaterial(&m,&s.material),"CreateMaterial");
   remixapi_MeshInfoSurfaceTriangles t{};t.vertices_values=s.v.data();t.vertices_count=s.v.size();t.indices_values=s.i.data();t.indices_count=s.i.size();t.material=s.material;
   remixapi_MeshInfo mesh{};mesh.sType=REMIXAPI_STRUCT_TYPE_MESH_INFO;mesh.hash=++id;mesh.surfaces_values=&t;mesh.surfaces_count=1;check(api.CreateMesh(&mesh,&s.mesh),"CreateMesh");
  }
  for(auto& l:lights){remixapi_LightInfoSphereEXT shape{};shape.sType=REMIXAPI_STRUCT_TYPE_LIGHT_INFO_SPHERE_EXT;shape.position=l.position;shape.radius=l.radius;remixapi_LightInfo light{};light.sType=REMIXAPI_STRUCT_TYPE_LIGHT_INFO;light.pNext=&shape;light.hash=++id;light.radiance=l.radiance;check(api.CreateLight(&light,&l.handle),"CreateLight");}
 }
 void draw(remixapi_Interface& api){remixapi_CameraInfo info{};info.sType=REMIXAPI_STRUCT_TYPE_CAMERA_INFO;info.pNext=&camera;check(api.SetupCamera(&info),"SetupCamera");
  for(auto& s:surfaces){remixapi_InstanceInfo instance{};instance.sType=REMIXAPI_STRUCT_TYPE_INSTANCE_INFO;instance.mesh=s.mesh;instance.doubleSided=s.doubleSided;for(int i=0;i<3;i++)instance.transform.matrix[i][i]=1;check(api.DrawInstance(&instance),"DrawInstance");}
  for(auto& l:lights)check(api.DrawLightInstance(l.handle),"DrawLightInstance");
 }
 void destroy(remixapi_Interface& api)noexcept{for(auto& l:lights)if(l.handle)api.DestroyLight(l.handle);for(auto& s:surfaces){if(s.mesh)api.DestroyMesh(s.mesh);if(s.material)api.DestroyMaterial(s.material);}}
};
static void bmp(const fs::path& path,uint32_t w,uint32_t h,const std::vector<uint8_t>& data){
 std::ofstream f(path,std::ios::binary|std::ios::trunc);require(bool(f),"cannot create output");auto put=[&](uint32_t n,int bytes){for(int j=0;j<bytes;j++)f.put(char(n>>(8*j)));};
 f.write("BM",2);put(54+uint32_t(data.size()),4);put(0,4);put(54,4);put(40,4);put(w,4);put(uint32_t(-int(h)),4);put(1,2);put(32,2);put(0,4);put(uint32_t(data.size()),4);for(int j=0;j<4;j++)put(0,4);f.write(reinterpret_cast<const char*>(data.data()),data.size());f.close();require(bool(f),"output write failed");
}

// Diagnostics only: cached observations of existing queries; no API side effects.
struct PreparationTrace {
 uint64_t generation;uint32_t outputWidth,outputHeight;unsigned requestedFrames;
 unsigned submitted=0,ready=0,maxReady=0,transitions=0,changeRecords=0,drawableWidth=0,drawableHeight=0;
 bool seen=false;remixapi_PreparationStatisticsEXT lastPrep{};remixapi_BackendCapabilitiesEXT lastCaps{};std::string reason,prepFailureReason;
 std::chrono::steady_clock::time_point started;
 PreparationTrace(uint64_t g,uint32_t w,uint32_t h,unsigned f,std::chrono::steady_clock::time_point start):generation(g),outputWidth(w),outputHeight(h),requestedFrames(f),started(start){}
 static std::string clean(const char* text,size_t length){std::string result;for(size_t i=0;i<length&&text[i];++i){char ch=text[i];result+=ch<32||ch=='"'?' ':ch;}return result;}
 void emit(const char* kind)const{
  const auto elapsed=std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now()-started).count();
  std::fprintf(stderr,"HAS_PREP_DIAG_V3 kind=%s elapsed_ms=%llu generation=%llu submitted=%u requested_frames=%u ready=%u max_ready=%u transitions=%u pending=%u loading=%u failed=%u pipelines_requested=%llu pipelines_completed=%llu pipelines_failed=%llu backend_requested=%u backend_active=%u supported_bits=%u last_pre_present_drawable_width=%u last_pre_present_drawable_height=%u output_width=%u output_height=%u caps_reason=\"%s\" prep_failure_reason=\"%s\"\n",kind,(unsigned long long)elapsed,(unsigned long long)generation,submitted,requestedFrames,ready,maxReady,transitions,lastPrep.pending,lastPrep.loading,lastPrep.failed,(unsigned long long)lastPrep.pipelinesRequested,(unsigned long long)lastPrep.pipelinesCompleted,(unsigned long long)lastPrep.pipelinesFailed,lastCaps.requestedBackend,lastCaps.activeBackend,lastCaps.supportedBackends,drawableWidth,drawableHeight,outputWidth,outputHeight,reason.c_str(),prepFailureReason.c_str());
 }
 void observe(unsigned s,unsigned r,const remixapi_PreparationStatisticsEXT& p,const remixapi_BackendCapabilitiesEXT& c,uint32_t w,uint32_t h){
  const auto safeReason=clean(c.unavailableReason,sizeof(c.unavailableReason)),safeFailure=clean(p.failureReason,sizeof(p.failureReason));
  bool changed=!seen||p.pending!=lastPrep.pending||p.loading!=lastPrep.loading||p.failed!=lastPrep.failed||p.pipelinesRequested!=lastPrep.pipelinesRequested||p.pipelinesCompleted!=lastPrep.pipelinesCompleted||p.pipelinesFailed!=lastPrep.pipelinesFailed||c.requestedBackend!=lastCaps.requestedBackend||c.activeBackend!=lastCaps.activeBackend||c.supportedBackends!=lastCaps.supportedBackends||w!=drawableWidth||h!=drawableHeight||safeReason!=reason||safeFailure!=prepFailureReason;
  submitted=s;ready=r;maxReady=std::max(maxReady,ready);lastPrep=p;lastCaps=c;drawableWidth=w;drawableHeight=h;reason=safeReason;prepFailureReason=safeFailure;seen=true;
  if(changed){++transitions;if(changeRecords<64){++changeRecords;emit("change");}}
  if(submitted%1000==0)emit("periodic");
 }
 ~PreparationTrace(){if(seen)emit("final");else std::fprintf(stderr,"HAS_PREP_DIAG_V3 kind=final observations=none generation=%llu\n",(unsigned long long)generation);}
};

int wmain(int argc,wchar_t** argv){
 // --validate never loads a library, starts a window, or queries hardware.
 try{require(argc>=3,"usage: has-openremix --validate scene.bin OR --render scene.bin absolute-runtime.dll output.bmp frames cancel-file");Scene scene(argv[2]);
  if(std::wstring(argv[1])==L"--validate"){std::printf("CPU scene valid; generation=%llu; surfaces=%zu; lights=%zu\n",(unsigned long long)scene.generation,scene.surfaces.size(),scene.lights.size());return 0;}
  require(std::wstring(argv[1])==L"--render"&&argc==8,"invalid render arguments");
  fs::path dll=argv[3],out=argv[4],cancel=argv[6];require(fs::exists(dll)&&dll.is_absolute()&&out.is_absolute()&&cancel.is_absolute(),"paths must be explicit absolute paths");
  auto frames=std::stoul(argv[5]);require(frames>=1&&frames<=4096,"invalid frame limit");require(std::wstring(argv[7])==L"I_ACCEPT_UNTESTED_GPU_EXECUTION","explicit runtime opt-in missing");
  require(!fs::exists(out)&&!fs::exists(out.wstring()+L".json"),"output already exists");
  remixapi_Interface api{};HMODULE library=LoadLibraryExW(dll.c_str(),nullptr,LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR|LOAD_LIBRARY_SEARCH_DEFAULT_DIRS);require(library!=nullptr,"runtime/dependency load failure");
  bool initialized=false;int result=2;
  try{
   auto initialize=reinterpret_cast<PFN_remixapi_InitializeLibrary>(GetProcAddress(library,"remixapi_InitializeLibrary"));require(initialize!=nullptr,"missing InitializeLibrary");
   auto caps=reinterpret_cast<PFN_remixapi_GetBackendCapabilitiesEXT>(GetProcAddress(library,"remixapi_GetBackendCapabilitiesEXT"));
   auto read=reinterpret_cast<PFN_remixapi_ReadPresentedImageEXT>(GetProcAddress(library,"remixapi_ReadPresentedImageEXT"));
   using Prep=remixapi_ErrorCode(REMIXAPI_CALL*)(remixapi_PreparationStatisticsEXT*);auto prep=reinterpret_cast<Prep>(GetProcAddress(library,"remixapi_GetPreparationStatisticsEXT"));require(caps&&read&&prep,"required native capabilities/readback/preparation exports absent");
   remixapi_InitializeLibraryInfo init{};init.sType=REMIXAPI_STRUCT_TYPE_INITIALIZE_LIBRARY_INFO;init.version=REMIXAPI_VERSION_MAKE(0,1003,0);check(initialize(&init,&api),"InitializeLibrary (requires OpenRemix 0.1003.0)");initialized=true;
   require(api.Startup&&api.Shutdown&&api.SetConfigVariable&&api.CreateMesh&&api.DestroyMesh&&api.CreateMaterial&&api.DestroyMaterial&&api.CreateLight&&api.DestroyLight&&api.SetupCamera&&api.DrawInstance&&api.DrawLightInstance&&api.Present&&api.PumpEvents&&api.GetWindowState,"required API entry absent");
   remixapi_StartupInfo start{};start.sType=REMIXAPI_STRUCT_TYPE_STARTUP_INFO;check(api.Startup(&start),"Startup");
   check(api.SetConfigVariable("rtx.native.backend","pathtrace"),"request pathtrace");
   for(const auto& setting:std::vector<std::pair<const char*,const char*>>{
    {"rtx.native.asyncPresent","0"},{"rtx.native.frameGeneration","0"},
    {"rtx.native.hdr","0"},{"rtx.native.pathtrace.upscaler","off"},
    {"rtx.native.pathtrace.dlssRayReconstruction","0"},
    {"rtx.native.pathtrace.overrideLight","0"},{"rtx.native.pathtrace.localRange","0"}})
     check(api.SetConfigVariable(setting.first,setting.second),setting.first);
   scene.create(api);remixapi_BackendCapabilitiesEXT capability{};capability.structSize=sizeof(capability);
   remixapi_PreparationStatisticsEXT preparation{};preparation.structSize=sizeof(preparation);
   auto begun=std::chrono::steady_clock::now();
   unsigned readyFrames=0,submittedFrames=0;
   PreparationTrace trace(scene.generation,scene.width,scene.height,static_cast<unsigned>(frames),begun);
   while(readyFrames<frames&&submittedFrames<20000){
    require(!fs::exists(cancel),"cancelled");require(std::chrono::steady_clock::now()-begun<std::chrono::minutes(10),"render time limit");check(api.PumpEvents(),"PumpEvents");remixapi_WindowState window{};check(api.GetWindowState(&window),"GetWindowState");require(!window.closeRequested,"window closed/cancelled");
    scene.draw(api);check(api.Present(nullptr),"Present");++submittedFrames;check(caps(&capability),"backend capabilities");check(prep(&preparation),"preparation statistics");
    const unsigned observedReady=(capability.supportedBackends&2)&&!preparation.failed&&!preparation.pending&&!preparation.loading&&capability.activeBackend==REMIXAPI_RENDER_BACKEND_PATHTRACE_EXT?readyFrames+1:0;
    trace.observe(submittedFrames,observedReady,preparation,capability,window.drawableWidth,window.drawableHeight);
    require((capability.supportedBackends&2)&&!preparation.failed,"pathtrace unsupported or preparation failed; output refused");
    if(preparation.pending||preparation.loading){readyFrames=0;Sleep(5);continue;}
    require(capability.activeBackend==REMIXAPI_RENDER_BACKEND_PATHTRACE_EXT,"pathtrace unavailable or raster fallback; output refused");++readyFrames;
   }
   require(readyFrames==frames,"pathtrace preparation did not finish; output refused");
   check(prep(&preparation),"preparation statistics");require(!preparation.failed&&!preparation.loading&&!preparation.pending,"render pipelines not ready; output refused");
   std::vector<uint8_t> pixels(size_t(scene.width)*scene.height*4);remixapi_PresentedImageEXT image{scene.width,scene.height,scene.width*4,pixels.data(),0,0};check(read(&image),"ReadPresentedImageEXT");require(image.presentedWidth&&image.presentedHeight,"empty presented source");for(size_t i=3;i<pixels.size();i+=4)require(pixels[i]==255,"readback opacity contract mismatch");require(!fs::exists(cancel),"cancelled before output");
   bmp(out,scene.width,scene.height,pixels);std::ofstream receipt(fs::path(out.wstring()+L".json"));receipt<<"{\"format\":\"has_openremix_receipt_1\",\"generation\":"<<scene.generation<<",\"active_backend\":\"pathtrace\",\"frames\":"<<frames<<",\"presented_width\":"<<image.presentedWidth<<",\"presented_height\":"<<image.presentedHeight<<",\"output_width\":"<<scene.width<<",\"output_height\":"<<scene.height<<",\"encoding\":\"sRGB SDR BGRA8 opaque; nearest scaled\",\"hardware_qualification\":\"not inferred\"}";receipt.close();require(bool(receipt),"receipt write failed");result=0;
  }catch(const std::exception& e){std::fprintf(stderr,"OpenRemix refused: %s\n",e.what());}
  if(initialized){scene.destroy(api);if(api.Shutdown){auto s=api.Shutdown();if(s)result=2;}}FreeLibrary(library);return result;
 }catch(const std::exception& e){std::fprintf(stderr,"HAS helper: %s\n",e.what());return 2;}
}

