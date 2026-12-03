# Image and lighting report

- Format: has_rtx_image_report_1
- Role: 03-image
- Run/report ID: 20261203T163441Z-image-f73c
- Observed UTC timestamp: 2026-12-03T16:34:41Z
- State: blocked
- Authoritative coordination commit read: `2e1d253c7120c7f1e3d792709bf7413cb6bfd118` on `rtx-laptop-coordination-20261203`. [Pinned status](https://github.com/abanoy/studio-3d-2d/blob/2e1d253c7120c7f1e3d792709bf7413cb6bfd118/coordination/rtx-laptop/status.json)
- GPU execution performed by this worker: NO
- Dependent role01 run: `rtx-20261203T161444Z`. Gate revision 1 records `blocked`. Report commit and path are null. No dependent image, receipt or result digest is available.
- Short sanitized blocker: Worker 01 reported setup failures. The coordinator has no passing runtime report tied to exact render artifacts. Schema validation of a runtime report and artifact hash verification could not run. [Worker 01 blocker](https://github.com/abanoy/studio-3d-2d/issues/3#issuecomment-7384556727)
- Exact images inspected and measured results: unavailable. Pixel measurements and subjective inspection both pending.
- Owned resources and cleanup: generated local CPU fixture inputs only. No GPU lease, renderer job or GPU probe.
- Supersedes: none.

## Reviewed inputs and patch

No renderer or adapter patch. Runtime source commit `c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44`, API `0.1003.0`. The full frozen runtime, archive, helper and launcher pins are in the immutable [pins.json](https://github.com/abanoy/studio-3d-2d/blob/2e1d253c7120c7f1e3d792709bf7413cb6bfd118/coordination/rtx-laptop/pins.json). These are expected pins. Worker 03 did not execute or attest the binaries. For a coordinator-approved recovery v2 run, verify its exact launcher and schema as well as the requested runtime checks.

| Reviewed local input | SHA-256 |
| --- | --- |
| neutral-room.json | f23dbceacfce03d3bb111b28d91682bb445ec6d03745bf0d7ecc7b8cd04e7df4 |
| neutral-room.hasrtx | 3d326cba8c0b8c0a32d7bc5bd8465be150512eee71e7ff3de1ebd4f7f0524ba4 |
| scene_pack.py | 59b409935dffaf733fb1ca1abf978206fcc66ea4fa49010c90117979e3769412 |
| openremix_snapshot.gd | 2ef564c2f83e4feaa883cceae95c121ebe788b436a05e540e95020fb73fcedc2 |
| helper.cpp | d9ec36dc5a15d947a331d893367465c67f577262a0da7cbaf017afd78a3bb685 |

## Source expectations

The payload stores world-space CCW triangles. The candidate exporter uses inverse-transpose normals and normalizes them, reversing Godot's clockwise order when the world basis determinant is positive. A mirrored basis already changes winding. The helper forwards the supplied camera axes, vertical FOV and width/height aspect, plus explicit sphere radius and RGB radiance. Fixtures use scene units and explicit linear radiance; there is no calibrated HAS light-energy mapping. Capture is SDR sRGB with possible nearest scaling, so luminance measurements are display-code comparisons.

## CPU assertions performed

Python 3.10 repacked the original room JSON byte-for-byte and checked that all ten triangle cross products agree with their supplied normals. The centered room camera is at (0,1.5,4), looks down −Z, with +Y up and +X right. At 640×360 and 55° vertical FOV the central panel has ideal continuous raster edges x=272.46–367.54, y=214.58–309.67, with top-left edge coordinates. The room has inward-facing sides, an up-facing floor and a +Z back wall. The original sphere is at (0,2.6,0.3), radius 0.15, RGB radiance (90,90,90). The panel blocks light towards negative Z; camera visibility and indirect light can limit the apparent shadow.

The synthetic triangles passed geometric normal agreement after winding correction and inverse-transpose scaling. The deliberately reversed control yielded −1 agreement. The ideal receiver shadow center is (201.57,120), while the occluder projects to (187.71,120), leaving a visible shadow probe away from the occluder. These are geometry predictions. Fixture packing does not exercise Godot export, culling, camera setup or light transport in the renderer.

## Image acceptance pending exact artifacts

1. Require immutable role01 report and matching pins, actual GPU execution on pathtrace, exit 0 and completed=true, generation/dimensions/BMP/opaque alpha checks and owned process cleanup. Verify the original image, receipt and result SHA-256 against the report. For any published derivative verify manifest hashes, sizes, dimensions and the link to the source BMP. Missing bytes keep the image check blocked.
2. Record original image dimensions, per-channel range and quantiles, and center/receiver/shadow region statistics. A constant image, absent panel or wrong floor/wall placement fails. Inspect the panel against projected edges with an initial ±3 px allowance for resampling. Check plausible illumination and inspect inside surfaces for holes, flipped faces or shading inconsistent with the expected normals. Record camera/geometry measurements separately from visual judgment.
3. If controlled fixtures are needed, compare front and reversed triangles against the same background under fixed settings. Front coverage should follow the projected triangle beyond a 3 px edge band, with reversed coverage absent. The nonuniform and mirrored pair should give reflected silhouettes and comparable interior shading under the centered lamp. A visibly clipped, missing or wrongly oriented front fails. These baked fixtures isolate renderer input behavior; an actual adapter export must be checked independently.
4. Compare a 5×5 receiver ROI centered at (202,120) in the clear and small-shadow cases. Require a darker median in the occluded case exceeding repeat-run variation, with little change in a symmetric unoccluded control ROI near (118,120). Inspect the transition across y=120 outside the occluder mask. Increased radius should widen the transition where measurable. At fixed radius, increased radiance should brighten an unsaturated receiver region beyond repeat-run variation under fixed exposure. If clipping, auto exposure, denoising or noise prevents attribution, record the check as inconclusive. No linear HDR, energy-preservation or authored HAS point/spot falloff conclusion.

## Reproducible request to 01 and coordinator

First supply the passed neutral-room report and read-only original BMP, receipt and result for the exact hashed room payload. Reuse the passing run only with matching runtime, helper, fixture, camera, light and capture provenance. If the neutral-room artifacts leave culling, camera or shadow behavior ambiguous, review the following separate fixture request. Use one fresh committed serial grant per run, executed and cleaned up by 01 only. Start with the front/reversed and clear/small-shadow controls. Use the remaining variants only for the unresolved comparisons.

Requested launcher settings are the exact ASCII below with no trailing newline. SHA-256 `d9d1a24966430c4ac8c77c97afc52d282f18f9ab68d2e65a7b53328da28d84cc`. Use the approved launcher with `--scene <packed-fixture> --frames 64 --timeout 600 --run`, pinned runtime root/helper/manifest and per-run output. Record actual capture dimensions, presentation scaling and exposure/tonemapping settings. Keep those fixed across comparison pairs, and identify repeats under separate grants if needed to estimate variation.

```json
{"frames":64,"timeout_seconds":600,"width":320,"height":240,"backend":"pathtrace","capture":"sRGB SDR BGRA8 opaque; nearest scaled"}
```

| Variant | Generation | JSON SHA-256 | Packed input SHA-256 |
| --- | ---: | --- | --- |
| triangle-front | 100 | 053c9944a1ca69ab3ae899827b233da489c4e616a3538cd788302b04bf6e51bb | fe281ab88a7835c803743a47c905afeb3d7291cf6faa3ce7d3d5d499dc2024eb |
| triangle-reversed | 101 | 627e7344c5345bf0b1239a8dfc833286f1989d703e98682cc7f75a6112d4a206 | 287cc02d7a4f004bdf9c7bc2b41e6f171d5fc0c56cce757fa87221a430fc808e |
| triangle-nonuniform | 102 | 26df69d7a8792b48697cdd871c4d382f6336622af094c273f067357d14da1b54 | c9d5faf77d07e535a772f3766ec20a8c2ee837ea13031ce384e16de340e0145a |
| triangle-mirrored | 103 | 1ca2f5cd3fcb418137c672ab8c44ace0e49aacc3e8ed0248a065d22ab08d30c5 | be42538373c969e625bcf210104d9087314f7440e5909189b8195b826f6e5580 |
| receiver-clear | 104 | a42323c67b63362b123604cf807b520fc247041462723f94da99a9db1066aeb6 | c69c2276a0ed045f1da193e600c8c9057ded60c0455e8b9a7821c514e4995376 |
| shadow-small | 105 | 084eff2cef3f2fefea1a53ea6b00b714897a26dd0dbfce7510d416d000be1c7c | f10e3712a8d61b39f3d46c738cec96829d901c1a09c734159a1a1ffb3b2de4ee |
| shadow-large | 106 | 8bf7ce81ea6eb3f780855498c248c774abd95a17cfd200afe6831cf41b35dcb9 | 4c452f3d63ba8cfcfb5c60abac0157b6c1ebd28e660cbd60c309f0a1822dab28 |
| shadow-brighter | 107 | c554dd0c99dd80dd8806dcbf304b54c58f4a68ab0e733c67cb741f1a7f25448c | 13c8d47bff0d30971e94afbc50df5336c93f940805f529e6d496667b0470f7c0 |

Run the following recipe locally with Python 3.10, passing the frozen source directory containing scene_pack.py, the original fixture directory and a new output directory. Generated packed inputs stay local or transfer out of band.

```python
import copy
import hashlib
import json
import math
import sys
from pathlib import Path

source, original, output = map(Path, sys.argv[1:])
sys.path.insert(0, str(source))
from scene_pack import pack

def digest(data):
    return hashlib.sha256(data).hexdigest()

def subtract(a, b):
    return [x-y for x, y in zip(a, b)]

def dot(a, b):
    return sum(x*y for x, y in zip(a, b))

def cross(a, b):
    x, y, z = a
    u, v, w = b
    return [y*w-z*v, z*u-x*w, x*v-y*u]

def unit(a):
    return [x/math.sqrt(dot(a, a)) for x in a]

def mesh(points, normal, indices):
    return dict(positions=points, normals=[normal]*len(points), indices=indices,
                albedo=[0.55]*3, roughness=0.65, metallic=0, double_sided=False)

def square(cx, h, z):
    return mesh([[cx-h,-h,z],[cx+h,-h,z],[cx+h,h,z],[cx-h,h,z]],
                [0,0,1], [0,1,2,0,2,3])

room = json.loads((original/'neutral-room.json').read_bytes())
assert pack(room) == (original/'neutral-room.hasrtx').read_bytes()
for surface in room['surfaces']:
    for i in range(0, len(surface['indices']), 3):
        a,b,c = [surface['positions'][j] for j in surface['indices'][i:i+3]]
        assert dot(unit(cross(subtract(b,a), subtract(c,a))), surface['normals'][0]) > .999999
focal = 180 / math.tan(math.radians(55/2))
print('Room panel raster edges:', [round(x, 2) for x in (
    320-focal*.55/4, 320+focal*.55/4, 180+focal*.4/4, 180+focal*1.5/4)])

camera = dict(room['camera'], position=[0,0,4], vertical_fov=60)
base = dict(format=room['format'], width=320, height=240, camera=camera)
points = [[-.6,-.5,-.3],[.6,-.5,.3],[-.2,.6,-.1]]
normal = unit([-.5,0,1])
fixtures = []
for name, scale, indices in (
    ('triangle-front',[1,1,1],[0,1,2]),
    ('triangle-reversed',[1,1,1],[0,2,1]),
    ('triangle-nonuniform',[1.5,.7,.5],[0,1,2]),
    ('triangle-mirrored',[-1.5,.7,.5],[0,2,1]),
):
    vertices = [[x*s for x,s in zip(p, scale)] for p in points]
    transformed = unit([x/s for x,s in zip(normal, scale)])
    a,b,c = [vertices[j] for j in indices]
    agreement = dot(unit(cross(subtract(b,a), subtract(c,a))), transformed)
    assert abs(agreement - (-1 if name == 'triangle-reversed' else 1)) < 1e-9
    fixtures.append((name, [mesh(vertices, transformed, indices)], .15, 30))
receiver = square(0, 1.4, 0)
occluder = square(.4, .14, 1)
fixtures.extend([
    ('receiver-clear', [receiver], .08, 30),
    ('shadow-small', [receiver, occluder], .08, 30),
    ('shadow-large', [receiver, occluder], .24, 30),
    ('shadow-brighter', [receiver, occluder], .08, 60),
])
assert abs(.4*2-.8) < 1e-9
focal = 120 / math.tan(math.radians(30))
print('Shadow center, occluder center:', round(160+focal*.8/4,2), round(160+focal*.4/3,2))
output.mkdir(parents=True, exist_ok=True)
for generation, (name, surfaces, radius, intensity) in enumerate(fixtures, 100):
    frame = dict(base, generation=generation, surfaces=surfaces,
                 lights=[dict(position=[0,0,2], radius=radius, radiance=[intensity]*3)])
    data = (json.dumps(frame, sort_keys=True, separators=(',', ':'))+'\n').encode('ascii')
    payload = pack(frame)
    (output/(name+'.json')).write_bytes(data)
    (output/(name+'.hasrtx')).write_bytes(payload)
    print(name, generation, digest(data), digest(payload))
```

## Untested scope

Real image formation, front-face behavior, transformed normals in rendered output, camera/axes, near receiver, shadows, radius and radiance response remain untested. HAS integration, authored light/falloff parity, broader camera models, linear HDR radiometry, energy preservation, performance, VRAM and hardware-family qualification remain untested. Frozen prototype scope excludes textures, cels, particles, sprites, volumes, transparent composition and movies.
