# HASRTX01 sphere-light transport boundary

Pinned source review only: OpenRemix `c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44`, Godot4.6 stable `89cea143987d564363e15d207438530651d943ac`. No ABI, helper, package, pin, Main file or GPU changes. These are source-derived semantics, not measured HAS/Godot appearance parity or a calibrated conversion.

## Current wire/helper contract

HASRTX01 carries each light as position.xyz, positive radius, radiance.rgb only (seven float32 values). scene_pack.py and helper.cpp refuse radius outside[0.001,1000] and RGB outside[0,1e6], including nonfinite values. There is no energy/lumens field, per-light reach, attenuation exponent, shadow switch/mask, temperature, negative-light flag or animated-light update in this ABI. The helper creates one SphereEXT per light once, directly copies these values, uses stable handles, and draws each handle every frame.

Helper configuration explicitly sets rtx.native.pathtrace.localRange=0. It does not explicitly pin localIntensity or softSphereLights; [source defaults](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/src/native/pathtrace/options.h#L104) are1 andfalse respectively. Defaults are not an observation of the laptop's effective settings. Fresh owned profile configuration reduces inheritance but does not certify all runtime state.

## API → emitter → shader

[SphereEXT](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/public/include/remix/remix_c.h#L649) has position/radius; LightInfo760 has RGB radiance. In [lights.cpp183–223,268–278,313–316](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/src/native/scene/lights.cpp#L183), the ordinary sphere path validates finite nonnegative values and copies RGB directly into SphereLight. It does not decode an encoded color, convert lumens or normalize intensity by radius.

At397–400 the radius is scaled by the maximum transform-axis length and the emitter is added only for radius>0. The helper uses the basic sphere path with unit axes, so its radius is already in scene coordinates. A zero-radius upstream sphere is omitted; it is not a supported point-light limit. HASRTX01 refuses it earlier. Never silently clamp an authored zero source radius into an invented finite emitter.

[light_gather.cpp31–39](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/src/native/scene/light_gather.cpp#L31) collects sphere emitters each frame. [light_bvh.cpp13–28,56–76](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/src/native/scene/light_bvh.cpp#L13) uses radius² times RGB luminance for relative selection power and copies radius/radiance into GPU records. Its common4π² cancellation comment establishes relative sphere-power scaling, not a measured lumen/watt calibration for HAS.

[light_bvh.glsl379–410](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/src/native/pathtrace/shaders/light_bvh.glsl#L379) samples the finite sphere:
- Solid mode, outside distance d>r: measure=2*(1-sqrt(1-r²/d²)); inside it covers the whole sphere.
- Optional soft mode: measure=r²/(d²+r²), with altered near/inside sampling.
- The candidate is multiplied by emitter radiance, measure, receiving cosine, attenuation and global localIntensity, then material response and visibility. This is not raw Godot light_energy.

Therefore **constant radiance plus larger radius increases effective emitted power/output**; it is not an energy-preserving shadow-softness control. Both formulas approach r²/d² far away. A radius-dependent normalization could preserve a chosen far-field reference under specific assumptions but is not automatically present, not exact near the emitter and not a calibrated recommendation here. No universal Godot energy→radiance constant is established.

## Range, zero override and shadows

[Shader63–79](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/src/native/pathtrace/shaders/light_bvh.glsl#L63) multiplies two independent windows:
1. Global localRange:<=0 returns1 (no global cutoff). Positive reach preserves the inner75% then applies a smooth cutoff at reach.
2. Optional per-sphere RangeEXT:<=0 returns1; positive R applies max(1-(d/R)^4,0)^2.

[Native RangeEXT56–68](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/public/include/remix/remix_native_ext.h#L56) explicitly says zero means unbounded path-traced reach, with separate Forward+ cutoff behavior. HASRTX01 sends NO RangeEXT. Its global0 therefore removes that artificial cutoff and leaves finite-sphere geometric falloff; it does **not** make brightness distance-independent, disable the light, or transport Godot's finite omni_range.

[Shadow sampling283–288,468–470](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/src/native/pathtrace/shaders/light_bvh.glsl#L281) evaluates visibility to the sampled emitter endpoint. Radius alters emitter direction/endpoint distribution and shadow softness. Optional shadow-clearance and hold-distance extensions have separate near-source semantics, but the current ABI carries neither. A clearance is not a per-light shadow-disable switch.

## Godot comparison: no silent conversion

Pinned Godot RD [light_storage.cpp838–903](https://github.com/godotengine/godot/blob/89cea143987d564363e15d207438530651d943ac/servers/rendering/renderer_rd/storage_rd/light_storage.cpp#L838) decodes authored color from sRGB and derives rendering energy from light_energy, sign and camera-distance fade. With physical units enabled it additionally uses intensity (Omni luminous power divided by4π); with physical units disabled it applies a differentπ scaling. Camera exposure normalization can also participate. Coordinator additionally inspected scene/3d/light_3d.cpp and Main's existing lighting assignment; those findings are source review, not an observed current project physical-unit setting.

Godot [shader428–434](https://github.com/godotengine/godot/blob/89cea143987d564363e15d207438530651d943ac/servers/rendering/renderer_rd/shaders/scene_forward_lights_inc.glsl#L428) computes the finite-range window times max(d,0.0001)^(-decay). At465 onward light_size affects angular source/shadow/specular approximations. It does not become the radiance sphere's automatically normalized total power.

| Authored field/intent | Current HASRTX01 correspondence |
|---|---|
| Evaluated world position | Available if Main supplies a mutually consistent coordinate/unit snapshot; no global unit calibration proved. |
| Encoded picker color | Must not be copied as encoded radiance. OpenRemix ordinary light RGB is used directly in linear lighting arithmetic; Godot decodes authored color. Exact primaries/temperature/exposure/absolute photometry remain uncalibrated. |
| light_energy / physical intensity / negative light | No exact conversion. Energy alone omits other Godot factors. Negative radiance is refused. |
| source_radius / light_size | No exact conversion. Godot angular size behavior differs from a finite sphere whose output grows with radius. Zero cannot be silently substituted. |
| omni_range and decay/attenuation | Absent. Runtime has an optional range window, but current ABI does not send it and sphere geometry is not an arbitrary d^-decay law. |
| shadow_enabled, per-light masks, shadow bias/opacity/quality | Absent. Traced scene visibility is not Godot shadow-map admission/settings. Do not pretend an authored shadow-disabled light has been preserved. |
| camera-distance lighting/shadow fade | Absent; should not be mistaken for emitter-to-receiver attenuation. |
| temperature, specular/indirect/volumetric controls | No exact current transport; current package admits no volumes. |

## Admission and remaining evidence

For the existing experimental wire format, only explicitly authored scene-space finite radiance spheres are represented honestly. General saved Godot lamps need a reviewed policy: refuse unsupported intent or expose a clearly separate explicit transport, rather than silently replacing field meanings. No new Main reservation or UI policy is chosen here.

Outstanding evidence: actual effective runtime settings, coordinate/unit agreement, photometric/color conversion, near/inside and far receiver response, radius/energy sensitivity, finite cutoff and shadow admission/image correctness. Original neutral fixtures and eventual approved serial GPU qualification can measure these, but this note authorizes no run or package change. Nominal SDR output also does not establish exact color-transfer parity.
