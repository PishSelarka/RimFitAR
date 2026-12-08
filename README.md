# RimFit AR

**See new rims on your car before you buy them.** Point your iPhone at a car, tap a wheel, and a full 3D wheel appears on it. Change the spoke style, finish, size and brake colour live, then take a snapshot to share.

Built with **RealityKit**, **ARKit** and **SwiftUI** in Swift 6. There are no 3D model files: every wheel is generated in code.

<p align="center">
  <img src="docs/screenshots/turbine-chrome.png" width="260" alt="Chrome turbine rims in the 3D studio">
  <img src="docs/screenshots/turbine-gold.png" width="260" alt="Gold turbine rims in the 3D studio">
</p>

## Features

- **AR try-on**: tap the centre of a wheel to place a rim on it. On LiDAR iPhones, ARKit scene reconstruction lets the tap land on the actual car body. Drag to move, pinch to resize and twist to rotate. Place one on every wheel.
- **3D Studio**: a lit turntable view that works anywhere, including the Simulator. Drag to turn the wheel.
- **5 spoke styles**: 5-Spoke, Split, 10-Spoke, Turbine and Mesh.
- **6 finishes**: Chrome, Gunmetal, Gloss Black, Gold, Bronze and White, all physically based materials with clear coat.
- **Sizes 17"–22"**: shown at real-world scale, with the overall wheel diameter.
- **Brake caliper colours**: the caliper is fixed to the car, so it stays still while the wheel spins.
- **Snapshot and share**: capture the AR or studio view and share it with a ready-written caption.
- **Realistic reflections**: in AR, chrome reflects the real surroundings through ARKit environment texturing. In the studio, it reflects a studio light environment drawn in code.

## How it works

### Wheels made in code
`RimBuilder` puts together each wheel from simple shapes:

| Part | How it's made |
|---|---|
| Tyre and rim lip | `TubeMesh`: a custom ring mesh with an elliptical cross-section, built as raw vertices, normals and triangles, then loaded with `MeshDescriptor` |
| Spokes | Rounded boxes placed by `SpokeLayout`, which sets the number of groups, split angle, width, **twist** (turbine blades) and **concavity** (dished spokes) |
| Brake disc, hub, centre cap, lug nuts | Cylinders turned to the wheel's axis |
| Caliper | A separate child of the mount, so it doesn't spin |

Adding a new style is one `case` with a `SpokeLayout`. There's no 3D modelling to do.

### AR placement
`PlacementMath` decides where a tapped rim goes and which way it faces:
- On a **vertical surface** (the side of a car), the rim faces out of the surface and toward you.
- On a **floor**, or when nothing is detected yet, it faces the camera.
- The rim always stays upright and sits a few centimetres off the surface so it doesn't sink into the body.

If ARKit can't find a surface yet, the rim drops about a metre in front of you so you can drag it onto the wheel.

### Studio lighting
`StudioEnvironment` draws a 360° image of a studio (gradient walls with soft-box lights) using CoreGraphics. It turns that into a RealityKit `EnvironmentResource`, so metal finishes reflect something without bundling an HDR file.

## Project structure

```
RimFitAR/
├── App/          App entry point
├── Model/        RimSpec, RimStyle, SpokeLayout, RimFinish, CaliperColor
├── Geometry/     TubeMesh, PlacementMath (pure Swift + simd, unit tested)
├── Scene/        RimBuilder, RimSceneController (ARView, gestures, spin, snapshot), StudioEnvironment
└── Views/        ContentView, CustomizerPanel, SnapshotSheet
RimFitARTests/    Swift Testing suites
```

The geometry and placement maths don't depend on RealityKit, so they're tested on their own. The tests check vertex and index counts, unit normals, outward-facing triangles, spoke angles, inch-to-metre conversion and AR orientation cases.

## Requirements

- Xcode 16 or later, iOS 18 or later
- AR mode needs an iPhone with an A12 chip or newer. LiDAR is used when available. The Simulator runs Studio mode.

## Getting started

```bash
brew install xcodegen   # the Xcode project is generated from project.yml
xcodegen generate
open RimFitAR.xcodeproj
```

Run the **RimFitAR** scheme on your iPhone for AR, or on any simulator for the 3D Studio.

```bash
xcodebuild test -scheme RimFitAR -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Roadmap

- [ ] Detect wheels automatically with a Vision / Core ML model
- [ ] Occlusion, so the wheel-arch hides the top of the tyre
- [ ] Ride-height and tyre-profile sliders
- [ ] Before/after split-screen snapshot

## License

MIT. See [LICENSE](LICENSE).
