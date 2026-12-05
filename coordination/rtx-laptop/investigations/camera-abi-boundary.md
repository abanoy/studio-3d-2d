# HASRTX01 camera ABI review

Source-only review of the original helper/packer/detached utility and OpenRemix `c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44`, compared with Godot4.6 `89cea143987d564363e15d207438530651d943ac`. No helper/code/build/package/GPU changes or Main reservation. Existing CPU evidence is described at its actual scope; no new tests ran.

## Wire and projection

HASRTX01 camera data is position, right, up, forward (12 floats), vertical_fov, near and far (3 floats). Width/height are frame header fields; aspect is not independently serialized. Both packer and helper require finite unit-length mutually orthogonal axes (tolerance1e-4), FOV1..175 degrees, near0.001..10000, far0.002..1e6, near<far. They do **not** check the sign of the camera frame determinant.

helper.cpp38–42 maps these fields to [CameraInfoParameterizedEXT](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/public/include/remix/remix_c.h#L441), with aspect=float(outputWidth)/outputHeight. SetupCamera uses the extension instead of raw Godot view/projection matrices.

[instances.cpp17–69](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/src/native/scene/instances.cpp#L17) normalizes each basis vector, inverts the basis and builds view translation from world position. Its projection uses y=cot(verticalFOV/2),x=y/aspect, positive camera-forward Z, clip W=Z, and depth mapping near→0/far→1. The helper's stricter orthogonality checks mean OpenRemix's general invertible-basis acceptance is not the packet contract.

At76–90 it flips framebuffer Y once and computes a separate reversed clip-depth row as W-Z before view multiplication. At170–175 the stored projection also receives the Y flip for inverse-projection ray generation. [gbuffer.vert70–71](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/src/native/pathtrace/shaders/gbuffer.vert#L70) uses the camera for position and the separate reversed-depth row for raster Z. Do not add a second Y flip or copy Godot's reverse-Z projection wholesale into this parameterized path.

## Godot pose/FOV agreement and admission gaps

The detached utility camera(world,vertical_fov,near,far) explicitly expects an **already-derived** vertical FOV. It returns right=world.basis.x, up=basis.y, forward=-basis.z and world origin; it does not sample Camera3D or implement its lifecycle/admission checks.

For an ordinary proper rotation, that preserves Godot world axes and the -Z camera look direction. The runtime basis inversion converts the supplied forward to its positive-forward view coordinates; no global world/mesh Z reflection is needed. Unit/orthogonality checks reject raw scaled/sheared camera bases rather than matching Godot's orthonormalization automatically. A mirrored unit camera frame can still pass the packet checks; reflected-camera behavior is not qualified and should not be silently accepted as ordinary pose parity.

Coordinator's pinned Godot source inspection:
- [Camera3D.cpp253–283](https://github.com/godotengine/godot/blob/89cea143987d564363e15d207438530651d943ac/scene/3d/camera_3d.cpp#L253): actual adjusted camera transform is orthonormalized, h_offset/v_offset translate along its right/up axes, and get_camera_transform may use physics-interpolated global pose. Raw global_transform can differ from the actual rendered pose.
- Projection uses the actual viewport visible-rect aspect and passes keep_aspect==KEEP_WIDTH into set_perspective. [Projection.cpp252–275](https://github.com/godotengine/godot/blob/89cea143987d564363e15d207438530651d943ac/core/math/projection.cpp#L252) converts the FOV accordingly. KEEP_HEIGHT means authored fov is vertical; KEEP_WIDTH means horizontal, requiring vertical=2*atan(tan(horizontal/2)/aspect). Default KEEP_HEIGHT is a source default, not an observed scene setting.
- Orthographic/frustum projection, frustum_offset, h/v offsets, stretch/letterbox/crop policy and interpolation cannot be inferred from raw camera.fov/global_transform. Main must supply the evaluated mutually consistent pose and effective output aspect/FOV, or refuse the unsupported configuration.

DOF, lens shifts, crop windows, orthographic/frustum cameras, stereo and physical-camera/exposure behavior have no fields in this ABI. The utility's comments already delegate centered-perspective admission to Main; it does not enforce those saved-intent checks itself.

## Near/far caveat by primary mode

The numeric near/far parameters are transported exactly within float32 bounds, but this alone is not clipping parity for every rendering path.

[Ray generation2121–2125](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/src/native/pathtrace/shaders/pathtrace.comp#L2121) unprojects clip Z0 and0.99999, puts the ray origin at the near-plane point and derives a direction. The pure traced cameraHit path789–802 calls closest whose default maximum is1e30 at778; it does not use far-plane distance as the query maximum. Therefore a far-plane value in the packet is **not proof of finite far rejection in the pure traced-primary path**.

The pinned options default rasterPrimary=true (options.h390), and the helper does not explicitly set it. Raster-primary G-buffer geometry follows raster clip/depth behavior; tracing fallbacks and other surfaces are separate. This note does not claim the failed laptop trial used pure traced primaries or rendered beyond far. Effective mode and boundary images remain unobserved. Do not silently relax or change clipping settings based on this source caveat.

## Aspect, sampling and image origin

The helper zero-initializes StartupInfo and does not request windowWidth/windowHeight. [window.cpp91–107](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/src/native/platform/window.cpp#L91) defaults an owned window to1280x720 and enables resizing/high pixel density. GetWindowState returns drawable pixels; the helper's projection aspect remains the packet outputW/H rather than following the current window.

[readPresentedImage1881–1927](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/src/native/runtime/presentation.cpp#L1881) obtains the last presented image, reports its actual extent, and nearest-scales each row/column into requested output dimensions. It performs BGRA swizzling and alpha255, with no vertical row reversal. Helper BMP output uses a negative height, explicitly top-down.

Source-derived origin agreement: shader pixel-center coordinates map row0 through NDC Y≈-1, the runtime's Y-flipped projection maps that to camera-up, readback retains row order, and the BMP declares row0 top. This is coherent top-left output; an asymmetric real image fixture has not qualified it. Existing CPU mock output cannot prove physical window/readback orientation.

The different rendering extent does not automatically imply a wrong final geometric aspect (projection uses the intended output aspect), but it does mean no one-to-one render/output pixel guarantee. Nearest resampling, jitter/AA/postprocessing and actual drawable size can affect output. Receipt output dimensions alone do not certify viewport framing or pixel parity; presented dimensions must remain distinct.

## Mesh orientation and existing evidence

The surface utility bakes world positions and inverse-transpose normalized normals. It swaps triangle indices1/2 when the model determinant is positive, and retains the already-reversed winding for a negative determinant, reconciling Godot CW fronts with the world-space CCW payload. Helper mesh instances use identity transforms. [tlas_policy.h35–49](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/src/native/pathtrace/tlas_policy.h#L35) chooses positive-determinant CCW fronts. This conversion is separate from camera forward; do not fix one by globally reflecting the other or forcing double-sided materials.

Existing check_snapshot_cpu.gd/log confirms identity/reflected triangle winding, a translated/nonuniform-X reflected position, an axis-aligned normal, singular-transform refusal, default camera forward/right and detached generation41 payload. That normal fixture is not a general oblique-normal accuracy test. The log also records a denied incidental Godot editor-settings save; no settings were changed. It contains no rendered projection/FOV/near-far/handedness/origin proof. No test was repeated for this note.

## Review conclusion

Source-backed compatible subset: centered perspective, effective vertical FOV and output aspect supplied by Main, actual evaluated proper rigid camera pose, mutually consistent scene coordinates, and the deliberate mesh normal/winding conversion. Concrete limits to carry into review are actual Godot camera-pose/FOV derivation, unvalidated reflection sign, source-sized render versus rescaled output and mode-dependent far clipping. Keep unsupported camera features refused; do not invent matrix/lens/crop conversions or claim pixel parity from CPU math.
