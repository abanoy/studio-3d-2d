# Godot-native Forward+ path tracing — first runnable increment

This branch changes the desktop renderer to Forward+. `python run.py
--compatibility` explicitly retains the older renderer; `--forward-plus` explicitly
selects the new default. Installed Studio, other checkouts and owner-open windows
are untouched. No driver, engine or tool is installed or replaced.

In Lights, expand **Offline path tracing (slow)**. Choose **Godot native
(Forward+, experimental)**, enable final rendering, set samples/bounces/exposure,
and Apply. Render current frame requests the final image. The existing final
capture dispatch also routes movie source frames through this backend, before
the existing independent cel/sequence compositor. Interactive playback continues
to use ordinary Godot rendering. **Native movie/preview agreement is not yet
qualified**; the prepared focused application test is the next graphics scope.

Cycles CPU remains the default backend for existing saved offline settings and
is still available through the same selector. Missing native compute support
receives an actionable error; there is no silent fallback to Cycles or raster.

## Native technique and boundaries

This is original HAS GLSL/GDScript implementing software triangle intersections
on Godot's RenderingDevice compute API. It does not use RTX, hardware ray queries,
Blender, a neural model or the NPU. It needs a compatible Forward+ graphics device;
headless/Compatibility execution explicitly refuses native rendering.

The CPU evaluates the current mesh, skin and blend shapes using the existing
read-only snapshot implementation. A balanced triangle BVH accelerates primary,
shadow and reflected rays. Authored/imported directional, point and spot lights
are collected without removing them. Direct-light shadow rays and diffuse/GGX
glossy paths use configurable 0–32 bounces, fixed deterministic random seeds,
and 1–4096 samples. Zero bounces retains direct light/shadows. A constant ambient
world illuminates escaping paths. There is no denoising or temporal history.

The current shader supports albedo/emission/normal/metallic/roughness maps, UV1
scale/offset/repeat, vertex colors, material culling and alpha. Raster alpha hash
and alpha depth-prepass modes become stochastic ray coverage; they are not
reproductions of Godot's raster sorting/prepass. Mesh shadow-off, double-sided
shadow and shadow-only flags, light shadow toggles and receive-shadow-off are
encoded. These newer flag/normal/alpha/camera-clip paths await graphics regression.

Limits are explicit: 250,000 triangles, 32 lights, 127 texture maps, 8.3 million
pixels. Texture **copies** are resampled to 512×512 layers; no original texture,
mesh, material or saved model data is rewritten. This texture resolution/filtering
is an approximation. Custom/Unshaded shaders, overlays, MultiMesh, active GPU
particles, refraction, clearcoat, subsurface, displacement/detail, triplanar/UV2,
anisotropy, rim/backlight and baked material AO receive specific refusal messages.

Local lights use an artistic 1000-unit inverse-square conversion with finite-range
fade, not pixel parity with Godot raster or Cycles. Shadows are hard; light size,
angular spread, realtime attenuation curves and light masks are not reproduced
(nondefault masks and negative lights refuse). Constant ambient does not translate
sky shaders, HDRI/probes, lightmaps or fog. Output uses exposure, Reinhard mapping
and sRGB, not Godot's/Blender's exact tonemapping. No motion blur or lens effects
are implemented here: camera integration belongs to the primary worker, and this
increment preserves pinhole shot FOV/aspect. Emissive meshes contribute on path
hits; they have no dedicated importance sampler, so convergence can be slow.

GPU work is split into 128×8-pixel dispatches, one sample each, with explicit
sync/cancellation boundaries and periodic UI yields. This avoids submitting an
entire expensive frame in one dispatch; no TDR setting is changed. Worst-case
large-scene throughput and cancellation latency still require measurement.

## Actual evidence on December 1, 2026

- Initial private native compute run: **8 checks pass**, Forward+/Vulkan on Intel
  Arc 140V, actual 192×144 32-sample direct-only and four-bounce images. Images
  show bounced light but are noisy. Initial whole-row scheduling took 9.287/8.810
  seconds. These timings do not describe the subsequently bounded tile scheduler.
  Launcher exit0, job/desktop closed, no foreground child observation.
- Current CPU scene checks: **9 pass**, including BVH leaf containment, combined
  skin/shape inclusion, unsupported-shader refusal and source resource identity.
- Current headless application settings: **12 writer + 4 cold reader pass** in
  Neon/Classic: Apply, Undo/Redo, backend validation, portable HAS save/reopen,
  and explicit unavailable-device refusal.
- Actual evaluated imported Miku/street: 86,628 triangles, 7 texture layers;
  Junko/street: 128,151 triangles, 23 layers. Both native CPU BVH preparations pass.
  Junko originally refused raster alpha prepass; supporting stochastic alpha
  coverage fixes that observed preparation failure. Actual native imported-asset
  images are **pending**, not proved by successful BVH construction.
- The prepared native application test parses; graphics preview, animated capture,
  cold image equality, cancellation/resource closure and real MP4 remain pending.
  The main worker owns the serial private graphics slot for acceptance now.
- Separate finished Cycles CPU renders of actual SFM Junko and PMD Miku with the
  imported street are both 1280×720,1024 samples,8 bounces, no denoiser. They are
  Cycles images, not evidence of this native kernel. Junko took916.56s; Miku1285.86s
  (Miku initially lower priority/concurrent). Original Miku project hash/nsmtime
  remain exact. Private artwork/render files stay under ignored output, not Git.

Focused commands: `python -B tests/verify_native_trace.py` for CPU scene checks;
`--graphics` for the native compute images; `--app` for the prepared private app,
movie and cold-reader checks. Graphics must use the assigned serial slot and
existing private-desktop launcher, with approved host execution if necessary.
No complete-suite or physical owner acceptance is claimed.

## Integration and next increment

New native scene/runtime/shader modules are separate. Shared hooks are confined to
offline settings validation, backend dispatch/cancellation and the existing folded
offline editor, plus project/launcher defaults. `app.gd`, `renderer.gd`, world runtime
and primary camera modules are unchanged. Adopt individual hunks into the current
primary source; do not overwrite its newer numeric controls/capture/camera fixes.

Next: qualify current tiles and flags, render the real imported scenes, then run
native final preview/save/cold/movie checks and fix observed failures. Improve
environment/emissive importance sampling and sample convergence after that usable
increment, before adding more material/lens effects.

Research: [Godot 4.6 compute shaders](https://docs.godotengine.org/en/4.6/tutorials/shaders/compute_shaders.html),
[RenderingDevice](https://docs.godotengine.org/en/4.6/classes/class_renderingdevice.html),
and [renderers](https://docs.godotengine.org/en/4.6/tutorials/rendering/renderers.html).
The owner's [HK-SHAO demo](https://github.com/HK-SHAO/Godot-RayTracing-Demo) was inspected
at f651243c6d34243e9056ea8bb5218301fac93ca8 (MIT). Its hard-coded SDF shapes and camera
controls informed research; no demo artwork, camera input code or shader was copied.

## Follow-up: responsive preparation and frozen shots

BVH construction now runs on a worker touching only the frame-owned CPU arrays;
scene/pose/material extraction stays on the main thread. Preparation and sample
progress appear during final preview. Cancellation during BVH construction remains
responsive but waits for that bounded worker to finish; no unsafe thread kill is
used. Native settings, camera/FOV/aspect/clips, output size and ambient are frozen
before the first asynchronous wait, preventing a later editor camera update from
mixing with earlier geometry. A prepared graphics regression deliberately moves
the camera during preparation and compares the final image; it has not run yet.

Current CPU check is **10 scene/thread checks plus one actual Cycles CPU regression**
(192×144,2samples,2bounces through the shared runtime). Threaded BVH bytes equal the
synchronous result. Actual imported Miku preparation took1.181s on the main thread
and7.820s total, with964 UI process frames while building; Junko took3.746s main and
17.482s total, with1989 UI frames. These are single headless observations under
other work, not FPS or throughput benchmarks. Both retain the previous exact
triangle/texture counts. Settings writer12 passes again. New runtime/progress/
cancellation paths still need the coordinated private graphics run.

Current shader CPU import/compilation also passes in a fresh isolated headless
Godot4.6 project:47,364SPIR-V bytes, empty compute error. This uses the engine
glslang importer, with no graphics device or owner desktop. It does not prove
GPU execution/image agreement. The initial tiny-project attempt omitted isolated
user directories and emitted denied editor-settings writes; it is retained as a
failed attempt, followed by the clean isolated successor. See
docs/benchmarks/native_trace_compile_2026-12-01.json. No compiled binary is committed.
