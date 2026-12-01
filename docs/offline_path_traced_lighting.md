# Offline CPU path-traced lighting

This opt-in renderer uses the existing external Blender installation and **Cycles
on the CPU**. It traces reflected light paths; it does not use VoxelGI/SDFGI,
screen-space GI, RTX hardware or a denoiser. No runtime or binary is bundled,
installed or replaced. Tested executable: existing Blender5.1.2 at
`C:/Program Files/Blender Foundation/Blender 5.1/blender.exe`; set `HYBRID_BLENDER`
before launching Studio to use another existing installation.

## Use

Launch `python run.py` from this checkout. Import a scene/model, choose **Lit**,
open **Lights → Offline CPU path tracing (slow)**, enable final CPU rendering,
choose samples/bounces/exposure, then **Apply offline settings**. Start with
64 samples and 6 maximum bounces. **Render current frame…** displays the final
image. Ordinary playback remains the interactive Godot renderer. Export movie or
PNG sequence uses the same CPU path and then the normal cel/sequence compositor
and encoder. More samples reduce noise; more bounces permit longer indirect
paths. Zero bounces gives direct illumination and shadows. Cancel export stops
the owned Blender process; closing during export requests the same cancellation.

Settings are optional per-sequence lighting data. Apply is one Undo/Redo command;
normal project saving and portable HAS reopening retain the settings. Each frame
snapshots evaluated visible geometry, joint poses, blend shapes, effective PBR
materials, the shot camera, imported/authored lights and ambient fill into a
new private temporary folder. Original meshes, materials and saved model data
are not modified. Render snapshots/logs are preserved under the isolated Studio
user-data folder's `offline-render` directory, including on failure/cancellation.

## Why the earlier box was black

The VoxelGI occlusion fixture deliberately used an almost-black material
`Color(.01,.01,.01)` and no direct light on the box. It was designed to measure
the model blocking the floor's indirect illumination. That VoxelGI implementation
also explicitly disabled its optional extra bounce; it was not a path tracer.
Increasing bounce count cannot make a strongly absorbing material reflect as
much as a gray one. The new original CPU fixture uses a gray box so the indirect
light on its shadowed faces is easy to measure without altering an imported asset.

Cycles supplies actual bounded light paths. The total/diffuse/glossy/transmission
limits follow the selected 0–32 bounce count; transparent pass-through is a
separate limit, at least eight, as in Cycles' documented distinction. Sampling is
deterministic for a fixed snapshot, with seed7, no adaptive sampling or denoising.
It uses four CPU threads to leave capacity for Studio and other work.

## First-version differences and explicit limits

- StandardMaterial3D PBR triangle surfaces, perspective cameras and ordinary
  visible MeshInstance3D geometry are supported. CPU skinning uses Studio's final
  pose palette and applies shape weights first. Tangents are regenerated from the
  evaluated geometry/UVs. Width-locked camera FOV is converted to vertical glTF FOV.
- ShaderMaterial, Unshaded materials, non-triangle ArrayMeshes, active GPU particles,
  MultiMesh instances and non-perspective cameras receive actionable refusals.
  Provide an explicit supported PBR/triangle asset or disable that unsupported
  content. Studio never silently substitutes a material to make it receive light.
- Godot light energy is artistic, not a portable physical watt measurement.
  Sun energy maps1:1; point/spot energy maps to1000W per Godot energy unit. Local
  light radius is0.05 scene units and sun angular size0.5°. Exposure is adjustable.
  These are documented conversion choices, not pixel parity with realtime Godot.
- All lamps cast physical shadows and use physical falloff. Realtime shadow-off,
  finite range, attenuation curves and light masks are not reproduced. Imported
  lights are included, without modifying or removing their scene nodes.
- Ambient fill becomes an illuminating constant world. Sky shaders, HDRI/probe
  contents, fog, native custom effects, shader displacement and baked lightmaps
  are not translated. Nonstandard materials/textures and large native maps need
  separate qualification; the first tests use original procedural PBR fixtures.
- Moving frames snapshot the evaluated pose independently. There is no motion
  blur, temporal denoising or cached animation export. CPU rendering and repeated
  per-frame import can take seconds or minutes per frame; 1080p/large scenes and
  high-sample throughput have not been benchmarked.
- Pre-encode PNGs can match final CPU previews exactly; H.264 remains lossy.
  This is an optional final renderer, not realtime ray tracing.

## Focused checks

`python -B tests/verify_offline_lighting.py --render --app` uses headless Godot
for scene/UI logic and existing Blender in hidden CPU background mode. It checks
real image rendering, bounce response, combined skin/shape deformation against
an independent vertex calculation, invalid settings, original-data preservation,
Neon/Classic controls and Undo/Redo, animated captures and 2D composition, real
movies, actual cancellation/missing-renderer refusal and fresh-process portable
HAS reopening. It does not claim physical mouse/UI visual acceptance or a new
complete-suite pass. Graphical UI tests must still use the existing private
desktop launcher and the coordinated GPU slot.

Qualification on November30: **64 CPU checks** (snapshot16, app40, cold reader8)
and **12 private graphical checks** pass. Routed controls/preview work in Neon and
Classic; switching CPU rendering off returns the exact original native raster
frame. The Compatibility/Intel Arc private job closed without foreground focus.
Actual point, directional and spot Cycles CPU renders all produce illumination.
The shadowed gray face's mean red channel rises from0.00026 at zero bounces to
0.06693 at one and0.08627 at four (32samples,192×144 original fixture).
Both movie probes are H.264,960×540,24fps,two frames. Full native maps, physical
owner acceptance, high-resolution throughput and other Blender versions are not
qualified. Blender5.1.2 emits a future6.0 `World.use_nodes` deprecation warning;
current renders succeed. The first CPU packet's pending-GUI note is historical;
the follow-up GUI packet records its completed result.

Reproduce the GUI scope with `python -B tests/verify_offline_lighting.py --gui`
only when the serial GPU slot is assigned. The runner uses the existing private
desktop launcher; it has no visible fallback. See
[`offline_pathtrace_gui_2026-11-30.json`](benchmarks/offline_pathtrace_gui_2026-11-30.json)
and the earlier CPU packet for compact evidence; raw images/movies stay private.

Research references: [Cycles light paths and bounce controls](https://docs.blender.org/manual/en/4.5/render/cycles/render_settings/light_paths.html),
[Godot glTF export](https://docs.godotengine.org/en/4.6/classes/class_gltfdocument.html),
[Godot camera FOV conventions](https://docs.godotengine.org/en/4.6/classes/class_camera3d.html).
The official MeshInstance3D bake helper ignores blend shapes and does not copy
materials; the snapshot therefore combines CPU shapes and the existing final
joint palette explicitly instead of claiming the helper covers both.

## Integration boundaries

New modules: `offline_lighting_document.gd`, `offline_scene_snapshot.gd`,
`offline_lighting_runtime.gd`, `offline_lighting_editor.gd` and
`tools/offline_cycles.py`. Existing lighting document validation gains one optional
key. The existing Lights editor builds/refreshes the new folded section. Renderer
dispatches final backgrounds to CPU before its existing compositor; its native
owner-bound raster waits remain inline. App changes only cancel-button and
close-during-export hooks. Adopt these hunks into current primary files; do not
replace a newer app, renderer or lighting editor wholesale.
