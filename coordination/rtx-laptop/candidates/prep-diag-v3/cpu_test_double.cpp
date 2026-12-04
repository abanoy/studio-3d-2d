// CPU-only API contract double. Never links Vulkan/SDL or a renderer.
#define REMIX_LIBRARY_EXPORTS
#define REMIX_NO_LIBRARY_LOADER
#include "../upstream/remix_c.h"
#include "../upstream/remix_native_ext.h"
#include <cstdio>
#include <cstdlib>
#include <cstring>
static int frames=0,meshes=0,materials=0,lights=0,draws=0;
static const char* mode(){auto p=std::getenv("HAS_MOCK_MODE");return p?p:"success";}
static remixapi_ErrorCode ok(){if(!std::strcmp(mode(),"hang"))Sleep(1000);return REMIXAPI_ERROR_CODE_SUCCESS;}
static remixapi_ErrorCode start(const remixapi_StartupInfo*){return ok();}
static remixapi_ErrorCode stop(){auto p=std::getenv("HAS_MOCK_LOG");if(p){FILE* f=std::fopen(p,"w");if(f){std::fprintf(f,"CPU MOCK ONLY frames=%d meshes=%d materials=%d lights=%d draws=%d\n",frames,meshes,materials,lights,draws);std::fclose(f);}}return !std::strcmp(mode(),"shutdown")?REMIXAPI_ERROR_CODE_FEATURE_UNAVAILABLE:ok();}
static remixapi_ErrorCode material(const remixapi_MaterialInfo*,remixapi_MaterialHandle* h){*h=reinterpret_cast<remixapi_MaterialHandle>(uintptr_t(++materials));return ok();}
static remixapi_ErrorCode mesh(const remixapi_MeshInfo* info,remixapi_MeshHandle* h){if(!info->surfaces_count||!info->surfaces_values->vertices_count)return REMIXAPI_ERROR_CODE_INVALID_ARGUMENTS;*h=reinterpret_cast<remixapi_MeshHandle>(uintptr_t(++meshes));return ok();}
static remixapi_ErrorCode light(const remixapi_LightInfo*,remixapi_LightHandle* h){*h=reinterpret_cast<remixapi_LightHandle>(uintptr_t(++lights));return ok();}
static remixapi_ErrorCode dm(remixapi_MaterialHandle){--materials;return ok();}
static remixapi_ErrorCode dg(remixapi_MeshHandle){--meshes;return ok();}
static remixapi_ErrorCode dl(remixapi_LightHandle){--lights;return ok();}
static remixapi_ErrorCode camera(const remixapi_CameraInfo*){return ok();}
static remixapi_ErrorCode draw(const remixapi_InstanceInfo*){++draws;return ok();}
static remixapi_ErrorCode drawlight(remixapi_LightHandle){return ok();}
static remixapi_ErrorCode config(const char*,const char*){return ok();}
static remixapi_ErrorCode present(const remixapi_PresentInfo*){++frames;return ok();}
static remixapi_ErrorCode window(remixapi_WindowState* w){*w={};w->drawableWidth=640;w->drawableHeight=360;w->closeRequested=std::strcmp(mode(),"close")==0;return ok();}
extern "C" REMIXAPI remixapi_ErrorCode REMIXAPI_CALL remixapi_InitializeLibrary(const remixapi_InitializeLibraryInfo* init,remixapi_Interface* api){
 if(init->version!=REMIXAPI_VERSION_MAKE(0,1003,0)||!std::strcmp(mode(),"abi"))return REMIXAPI_ERROR_CODE_INCOMPATIBLE_VERSION;
 *api={};api->Shutdown=stop;api->Startup=start;api->CreateMaterial=material;api->DestroyMaterial=dm;api->CreateMesh=mesh;api->DestroyMesh=dg;api->CreateLight=light;api->DestroyLight=dl;api->SetupCamera=camera;api->DrawInstance=draw;api->DrawLightInstance=drawlight;api->SetConfigVariable=config;api->Present=present;api->PumpEvents=ok;api->GetWindowState=window;return ok();
}
extern "C" REMIXAPI remixapi_ErrorCode REMIXAPI_CALL remixapi_GetBackendCapabilitiesEXT(remixapi_BackendCapabilitiesEXT* c){c->supportedBackends=3;c->requestedBackend=1;c->activeBackend=std::strcmp(mode(),"fallback")==0?0:1;std::snprintf(c->unavailableReason,sizeof(c->unavailableReason),"CPU_ONLY capability\n\"fixture\"");return ok();}
extern "C" REMIXAPI remixapi_ErrorCode REMIXAPI_CALL remixapi_GetPreparationStatisticsEXT(remixapi_PreparationStatisticsEXT* s){s->pending=!std::strcmp(mode(),"permanent")||(!std::strcmp(mode(),"alternating")&&frames%2==0)||(!std::strcmp(mode(),"pending")&&frames<3);s->loading=!std::strcmp(mode(),"permanent");s->failed=!std::strcmp(mode(),"failed");s->pipelinesRequested=70;s->pipelinesCompleted=70;s->pipelinesFailed=0;std::snprintf(s->failureReason,sizeof(s->failureReason),"CPU_ONLY prep\n\"fixture\"");return ok();}
extern "C" REMIXAPI remixapi_ErrorCode REMIXAPI_CALL remixapi_ReadPresentedImageEXT(remixapi_PresentedImageEXT* im){if(!std::strcmp(mode(),"readback"))return REMIXAPI_ERROR_CODE_FEATURE_UNAVAILABLE;for(unsigned y=0;y<im->height;y++)for(unsigned x=0;x<im->width;x++){auto p=static_cast<unsigned char*>(im->pixels)+y*im->rowPitch+x*4;p[0]=32;p[1]=64;p[2]=128;p[3]=!std::strcmp(mode(),"alpha")?0:255;}im->presentedWidth=640;im->presentedHeight=360;return ok();}
