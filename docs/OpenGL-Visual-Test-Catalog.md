# OpenGL 2D Primitive Visual Test Catalog

This is the initial 2D-only visual test catalog for `haxe-native`. It focuses on
primitives and renderer behavior needed for the existing 2D image, tile,
framebuffer, scissor, GUI, and post-processing APIs.

Tests marked **A** can be checked with deterministic pixel readback or image
comparison. Tests marked **V** require a human to judge appearance or motion.
Most tests should support both an automated assertion and a visual preview.

## 1. Window and frame setup

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| WIN-01 | Solid clear | Clear to red, green, blue, black, and white. | Every pixel in the target has the exact clear color. | A |
| WIN-02 | Window resize | Resize across several sizes and aspect ratios. | Viewport and 2D scene remain valid and do not stretch unexpectedly. | A/V |
| WIN-03 | Minimize / restore | Minimize, restore, and move the window. | Rendering resumes without stale frames or exceptions. | V |
| WIN-04 | HiDPI scale | Render a 1-pixel grid and fixed-size shapes at multiple scales. | Logical layout and backing pixels remain consistent. | A/V |
| WIN-05 | Frame timing | Present a fixed scene over several frames. | Frames are stable and diagnostics count valid submissions. | A/V |

## 2. Color clear and buffer masks

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| CLR-01 | Full clear | Clear color and depth with known values. | Target has the expected color and depth values. | A |
| CLR-02 | Color-only clear | Clear color while preserving depth. | Color changes and depth remains unchanged. | A |
| CLR-03 | Depth-only clear | Clear depth while preserving color. | Color remains and depth resets to the configured value. | A |
| CLR-04 | Clear under scissor | Clear with an active scissor rectangle. | Only the clipped region changes. | A |

## 3. Basic geometry

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| GEO-01 | Points | Draw points of several sizes and colors. | Points appear at the exact requested coordinates. | A/V |
| GEO-02 | Horizontal/vertical lines | Draw axis-aligned and diagonal lines. | Endpoints and pixel coverage match the reference. | A/V |
| GEO-03 | Line strip | Draw a connected open polyline. | Consecutive vertices connect without a closing edge. | A |
| GEO-04 | Line loop | Draw a closed polyline. | The first and last points are connected. | A |
| GEO-05 | Single triangle | Draw a red/green/blue vertex-colored triangle. | Triangle coverage and interpolation match the reference. | A |
| GEO-06 | Triangle strip | Draw a strip of alternating triangles. | Strip coverage is complete with no extra or missing triangles. | A |
| GEO-07 | Triangle fan | Draw triangles around a shared vertex. | Fan shape uses the expected winding and center vertex. | A |
| GEO-08 | Quad | Draw a quad by indexed triangles. | Quad matches the four-vertex reference and has no gaps. | A |
| GEO-09 | Indexed vs arrays | Render the same quad with indexed and non-indexed draws. | Both paths produce the same pixels. | A |
| GEO-10 | Degenerate geometry | Include duplicate vertices and zero-area triangles. | Degenerate primitives produce no unintended pixels. | A |

## 4. Vertex layouts and shaders

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| SHD-01 | Solid-color shader | Draw a shape with a constant fragment color. | Output is exact and attribute data is unused. | A |
| SHD-02 | Vertex colors | Interpolate RGB/RGBA vertex attributes. | Sample points match the expected interpolation. | A |
| SHD-03 | Position-only layout | Draw from x/y/z or x/y layout. | Position fields read with the expected stride. | A |
| SHD-04 | Position/UV layout | Draw a textured quad using x/y/z/u/v. | UV and position fields do not shift or corrupt. | A |
| SHD-05 | Alternate strides | Switch between layouts with different attribute strides. | No stale VAO or vertex-binding state remains. | A |
| SHD-06 | Scalar/vector uniforms | Set float and 2/3/4-component vector uniforms. | Shader output matches every submitted value. | A |
| SHD-07 | Matrix uniform | Apply 2D matrices to a quad. | Matrix order, translation, scale, and rotation are correct. | A |
| SHD-08 | Uniform arrays | Set arrays of supported scalar/vector values. | Every array element maps to the correct shader location. | A |
| SHD-09 | Invalid shader | Use invalid vertex and fragment source. | Shader stage/link errors are clear and resources are cleaned up. | A |
| SHD-10 | Program switching | Alternate solid, vertex-color, and textured programs. | Program, VAO, buffers, and uniforms switch correctly. | A |

## 5. 2D transforms

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| T2D-01 | Translation | Move an image or quad on X and Y. | Position changes by the exact logical units. | A |
| T2D-02 | Scale | Uniformly and non-uniformly scale a quad. | Size and aspect behavior match the transform. | A |
| T2D-03 | Rotation | Rotate at 0, 90, 180, 270, and arbitrary angles. | Rotation follows the documented coordinate and angle convention. | A/V |
| T2D-04 | Pivot/origin | Rotate and scale around top-left, center, and custom origins. | The selected pivot remains fixed. | A |
| T2D-05 | Nested transforms | Compose parent and child 2D transforms. | Child position, scale, and rotation inherit correctly. | A/V |
| T2D-06 | Negative scale | Mirror an object horizontally or vertically. | Mirroring and UV direction remain correct. | A |
| T2D-07 | Matrix cache | Change transform fields repeatedly. | Each frame uses the latest matrix with no stale cache. | A |
| T2D-08 | Pixel snap | Render fixed-size shapes at integer and fractional positions. | The chosen snapping policy is consistent. | A/V |

## 6. Blending and alpha

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| BLN-01 | Blending disabled | Draw translucent geometry over opaque geometry. | Source replaces the destination. | A |
| BLN-02 | Standard alpha | Draw translucent geometry over a solid background. | Output matches `SRC_ALPHA, ONE_MINUS_SRC_ALPHA`. | A |
| BLN-03 | Additive | Use additive blend factors. | Destination brightens using the selected factors. | A |
| BLN-04 | Blend factor matrix | Exercise several source/destination factor combinations. | Output matches a small reference table. | A |
| BLN-05 | Premultiplied alpha | Compare straight and premultiplied RGBA textures. | The chosen semantics are documented and visually correct. | A/V |
| BLN-06 | Overlapping alpha | Render several translucent quads in different orders. | Draw order and result are predictable. | A/V |
| BLN-07 | Per-draw blending switch | Alternate blending enabled and disabled. | No blend state leaks between draws. | A |

## 7. Depth testing

This remains useful for 2D sorting, depth-only passes, and future integration,
but should not introduce 3D mesh or lighting requirements.

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| DEP-01 | Depth disabled | Draw near and far shapes in different orders. | Draw order determines visibility. | A |
| DEP-02 | Depth less | Draw overlapping shapes with the depth comparison enabled. | The closer shape wins. | A |
| DEP-03 | Depth writes enabled | Render into depth and color. | Overlapping pixels update depth as configured. | A |
| DEP-04 | Depth writes disabled | Test depth with writes disabled. | Depth test works while existing depth remains unchanged. | A |
| DEP-05 | Depth-clear interaction | Clear depth and rerender 2D shapes. | Previously occluded geometry appears after reset. | A |
| DEP-06 | Z-fighting | Draw coplanar shapes at close and identical depths. | Identical depths follow a documented stable rule. | A/V |

## 8. Scissor and clipping

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| SCI-01 | Full-window clip | Enable a clip covering the whole target. | Equivalent to no effective clipping. | A |
| SCI-02 | Half-window clip | Draw a large quad through a half-window clip. | Exactly the clipped half is visible. | A |
| SCI-03 | Nested clips | Push overlapping and inset clips. | Result is the intersection of nested clips. | A |
| SCI-04 | Disjoint clips | Push clips that do not overlap. | Result is empty and renders nothing. | A |
| SCI-05 | Pop clip | Push, draw, pop, and draw again. | Previous clip is restored exactly. | A |
| SCI-06 | Empty clip | Use zero-size and fully offscreen clips. | Enabled empty clip renders no pixels. | A |
| SCI-07 | Offscreen clipping | Partially and fully place a clip outside the target. | Rectangles are clamped without leaking pixels. | A |
| SCI-08 | Clip resize | Resize with an active clip. | Recomputed/clamped behavior follows the documented policy. | A |
| SCI-09 | Clip + clear | Clear through nested and popped clips. | Clear affects only the active clip. | A |
| SCI-10 | Clip + blend | Blend a quad inside a clip. | Outside pixels remain unchanged. | A |

## 9. Viewport and coordinates

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| VP-01 | Full viewport | Draw across the full target. | Geometry spans the documented 2D range. | A |
| VP-02 | Split viewport | Divide the target into left/right regions. | Each region receives the expected scene. | A |
| VP-03 | Offset viewport | Place a viewport away from the origin. | Geometry maps to the requested offset. | A |
| VP-04 | Y-axis convention | Compare top-left and bottom-left coordinates. | Coordinate origin is consistent across transforms and texture UVs. | A |
| VP-05 | Render-target viewport | Switch between window and framebuffer targets. | Viewport resets to each target's bounds. | A |
| VP-06 | HiDPI viewport | Compare logical and backing-pixel sizes. | No unintended scale or clipping mismatch. | A/V |

## 10. Textures

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| TEX-01 | 1x1/2x2 textures | Upload small RGBA textures. | Pixel values upload and sample exactly. | A |
| TEX-02 | Checkerboard | Sample a checkerboard at several scales. | Grid colors and boundaries match the UV calculations. | A/V |
| TEX-03 | Texture atlas | Render adjacent atlas regions. | No bleeding or stale UV regions appear. | A |
| TEX-04 | Sprite UV update | Change a quad's UV region at runtime. | New region appears after vertex/UV update. | A |
| TEX-05 | Nearest filtering | Magnify and minify a texture. | Pixels remain unfiltered. | A/V |
| TEX-06 | Linear filtering | Magnify and minify a texture. | Sampling blends as configured. | A/V |
| TEX-07 | Repeat wrapping | Sample UV values outside `0..1`. | Texture repeats in the configured pattern. | A |
| TEX-08 | Clamp to edge | Sample UV values outside `0..1`. | Edge pixels repeat instead of wrapped seam pixels. | A |
| TEX-09 | Mirrored repeat | Test mirrored UV wrapping if supported. | Mirroring matches the reference. | A |
| TEX-10 | 1/2/3/4 channels | Upload red, RG, RGB, and RGBA data. | Channel interpretation and alpha are correct. | A |
| TEX-11 | Odd-width alignment | Upload 1/3-channel rows not divisible by four. | Rows do not shift or corrupt. | A |
| TEX-12 | NPOT texture | Upload a non-power-of-two texture. | Upload and supported wrap/filter modes remain valid. | A |
| TEX-13 | Texture resize/reupload | Replace or resize an existing texture. | Old dimensions and data do not remain. | A |
| TEX-14 | Texture disposal | Dispose and reupload textures repeatedly. | No stale bindings or recycled-ID collisions. | A |
| TEX-15 | Multiple texture units | Sample from two textures in one shader. | Each texture reads from the correct unit. | A |

## 11. Images and UV regions

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| IMG-01 | Full image | Render an image at native size. | Texture appears once with no UV distortion. | A |
| IMG-02 | Resized image | Scale an image wider, taller, and smaller. | Pixel filtering and dimensions match policy. | A/V |
| IMG-03 | Partial UV | Render only a subsection of an image. | Exactly the requested UV region appears. | A |
| IMG-04 | Tinted image | Apply vertex/fragment color tint. | RGB tint and alpha are correct. | A |
| IMG-05 | Rotated image | Rotate an image around different origins. | UV and quad transform remain synchronized. | A/V |
| IMG-06 | Mirrored image | Flip UV coordinates horizontally and vertically. | Image content mirrors and no transform leaks occur. | A |

## 12. Batched 2D tiles

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| BAT-01 | Static batch | Add and remove tiles without changing existing tiles. | Batch uploads once and renders every visible tile. | A/V |
| BAT-02 | Dynamic batch | Move, resize, and recolor tiles every frame. | Updates appear without stale geometry or indices. | A/V |
| BAT-03 | Streamed batch | Stream a changing tile buffer. | No corruption or stale upload capacity remains. | A/V |
| BAT-04 | Capacity growth | Grow a batch past its initial capacity. | Geometry and indices expand safely. | A |
| BAT-05 | Empty batch | Clear all tiles and render. | No invalid draw call or stale previous frame. | A |
| BAT-06 | Atlas tile regions | Draw many atlas regions in one batch. | Every tile reads the correct UV region. | A |
| BAT-07 | Mixed tile alpha | Render differing vertex colors and opacity. | Per-tile color and alpha remain correct. | A |
| BAT-08 | Batch state switch | Alternate texture, clip, blend, and shader state. | Flush boundaries prevent state contamination. | A |

## 13. Framebuffers and render targets

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| FBO-01 | Render to texture | Render 2D geometry into a color framebuffer. | Target contains the scene and default framebuffer is untouched. | A |
| FBO-02 | Unbind restore | Bind and unbind a framebuffer repeatedly. | Default binding and viewport are restored. | A |
| FBO-03 | Target clear | Clear a render target to several colors. | Attachment contains exactly the clear color. | A |
| FBO-04 | Target depth | Render 2D geometry with depth inside a target. | Depth occlusion works and writes remain local. | A |
| FBO-05 | MRT | Render different 2D outputs to multiple attachments. | Every attachment contains the expected output. | A |
| FBO-06 | Resize | Resize an active or inactive framebuffer. | Textures, depth, viewport, and uniforms refresh consistently. | A |
| FBO-07 | Dispose | Dispose targets and depth resources. | Live counts and GL handles reach the expected state. | A |
| FBO-08 | Stale handle | Use a deleted or recycled framebuffer ID. | Invalid use fails clearly and cannot address a new target. | A |
| FBO-09 | Incomplete target | Create unsupported attachment combinations or sizes. | Completeness is reported clearly. | A |
| FBO-10 | Feedback loop | Use a target texture as its own shader input. | Feedback is rejected or explicitly handled. | A |

## 14. Readback and pixel correctness

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| PIX-01 | 1x1 readback | Draw a 1x1 target and read it. | Exact RGBA value within the documented format tolerance. | A |
| PIX-02 | Pixel grid | Render a matrix of known colors. | Readback matches the full expected grid. | A |
| PIX-03 | Point samples | Read known points and regions from a 2D scene. | Color, alpha, clip, blend, and depth values are correct. | A |
| PIX-04 | Alpha readback | Inspect RGB and alpha channels independently. | Storage and blend behavior match policy. | A |
| PIX-05 | Texture readback | Download an uploaded texture or render target. | Bytes match the source with correct channel layout. | A |

## 15. Post-processing

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| PP-01 | Passthrough | Render a captured scene through a passthrough shader. | Final pixels match the captured scene. | A |
| PP-02 | Grayscale | Convert RGB to grayscale. | Formula is consistent and alpha is unchanged. | A |
| PP-03 | Invert | Invert RGB channels. | RGB is inverted and alpha is preserved. | A |
| PP-04 | Scanlines | Apply a configurable scanline pattern. | Frequency follows the documented resolution policy. | A/V |
| PP-05 | Blur | Apply horizontal, vertical, or separable blur. | Blur result and edge behavior match the reference. | A/V |
| PP-06 | Color grading | Adjust brightness, contrast, and saturation. | Operations use the documented order. | A/V |
| PP-07 | Vignette | Darken the normalized image border. | Effect is symmetric and tied to UV coordinates. | A/V |
| PP-08 | Ping-pong chain | Chain two or more full-screen passes. | No pass reads and writes the same target. | A |
| PP-09 | Post-process resize | Resize scene and effect targets together. | Resolution and uniforms refresh without stale textures. | A/V |
| PP-10 | Disabled pipeline | Disable post-processing. | Scene renders directly with no stale target or viewport state. | A |
| PP-11 | Empty pipeline | Enable a pipeline with no passes. | Scene renders directly or the lifecycle error is clear. | A |

## 16. GUI and display integration

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| GUI-01 | Solid panel | Draw a rectangle through the display/GUI path. | Position, size, color, and alpha are correct. | A |
| GUI-02 | Textured panel | Draw an image panel with tint and opacity. | Texture and transform are synchronized. | A/V |
| GUI-03 | Nested panels | Render parent/child panels. | Inherited transform and layout are correct. | A/V |
| GUI-04 | Panel clipping | Scroll or clip a child inside a parent. | Only in-bounds content appears. | A/V |
| GUI-05 | Draw ordering | Draw overlapping panels in several orders. | Result follows predictable z/order policy. | A/V |
| GUI-06 | Font atlas | Render text at several scales. | Glyph UV regions are correct and seams do not appear. | A/V |
| GUI-07 | Cursor and focus | Render a cursor or selection rectangle. | Position, size, blink, and clipping are stable. | V |
| GUI-08 | HiDPI UI | Render the same UI at several content scales. | Logical layout remains stable and pixel edges are intentional. | V |

## 17. Resource lifecycle

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| RES-01 | Double dispose | Dispose programs, buffers, textures, or framebuffers twice. | Second disposal is harmless or explicitly rejected consistently. | A |
| RES-02 | Stale handle | Reuse a deleted handle after slot recycling. | Stale ID cannot address a new resource. | A |
| RES-03 | Disposal while bound | Dispose an active resource. | Policy is enforced and later draws do not use stale state. | A |
| RES-04 | Use after release | Call methods after renderer release. | Operations fail clearly without GL calls or crashes. | A |
| RES-05 | Cross-renderer use | Use a resource created by another renderer. | It is rejected or migrated safely. | A |
| RES-06 | Allocation failure | Deliberately fail an allocation. | Partial resources are cleaned up and error is actionable. | A |
| RES-07 | Resize failure | Attempt invalid framebuffer resize. | Original target remains usable or rollback is complete. | A |
| RES-08 | Shutdown ordering | Release resources in several valid orders. | No leaked GL resources or double deletes occur. | A |

## 18. Diagnostics

| ID | Test | Description | Pass condition | Type |
| --- | --- | --- | --- | --- |
| DBG-01 | Draw-call count | Submit indexed and array draws. | Counters match successful draw submissions. | A |
| DBG-02 | Primitive counts | Submit points, lines, and triangles. | Counts follow documented primitive rules. | A |
| DBG-03 | Upload counts | Upload dynamic, streamed, and texture data. | Upload and byte counters match operations. | A |
| DBG-04 | State-change count | Switch program, buffer, texture, and framebuffer. | Counted changes match actual transitions. | A |
| DBG-05 | Live resource count | Create, resize, dispose, and recreate resources. | Live counts reflect actual owned resources. | A |
| DBG-06 | Diagnostics toggle | Disable and enable diagnostics across frames. | Frame and cumulative counters follow the contract. | A |

# Suggested test-state layout

The first test state should contain:

1. **Test list**: stable test ID and category.
2. **Active viewport**: current 2D scene.
3. **Reference viewport**: optional expected image, pixel grid, or source data.
4. **Controls**: previous, next, reset, pause, auto-cycle, and screenshot.
5. **Parameters**: live values for size, scale, blend, depth, UV, or target.

Each test should expose:

- Stable ID and name.
- Category.
- Setup and teardown callbacks.
- Optional keyboard/mouse controls.
- Optional fixed resize and frame callback.
- Optional pixel snapshot or readback assertion.
- Visible pass criteria.
- Current test parameters.

# Suggested implementation order

Implement in this order:

1. Clear, viewport, triangle, quad, line, point, and pixel grid.
2. Blending, depth, scissor, coordinate origin, and HiDPI.
3. Textures, UV regions, images, atlases, and filtering.
4. 2D transforms and nested display objects.
5. Framebuffers, resize, readback, and post-processing.
6. Tile batches and state switching.
7. GUI clipping and font atlas integration.
8. Resource lifecycle and diagnostics.
