# Renderer improvement TODO

Review scope: [Renderer](../src/Renderer.hx), its resource types and current
display-object, GUI and post-processing callers. This is a proposed backlog, not
implemented behavior. P0 items are correctness/lifecycle risks; P1 defines the
high-level API and its contracts; P2 covers extensions and optimization.

## Recommended outcome

The Renderer is usable for the current native 2D and post-processing flows, but
it is not yet ready to be called a fully reliable framework. The first work
must establish predictable GL state, resource ownership and failure behavior.
Only then should the public 2D API and batching be added.

The high-level framework is missing the following cross-cutting contracts:

- scoped render state for transforms, opacity, blending and clipping;
- scoped render-target operations that restore viewport and state;
- typed immediate drawing for rectangles, lines and textured quads;
- one validated submission path for images, GUI, tile batches and screen passes;
- pixel/HiDPI versus logical-coordinate policy;
- context-loss and renderer-shutdown behavior;
- typed resource handles and stale-resource validation;
- deterministic native GL regression tests with pixel readback;
- an explicit and consistent error policy.

Keep raw shader, mesh, buffer, framebuffer and GL-facing APIs as advanced escape
hatches. Do not replace the existing scene graph or force an immediate breaking
change on DisplayObject, GUI or post-processing callers.

## Implementation sequence

1. **Repair P0 correctness and lifetime behavior.** Start with scissor, shader
   failures, state cache invalidation and resource handles.
2. **Add one validated low-level submission path.** Centralize program selection,
   buffer binding, uniforms, blend state and draw submission.
3. **Migrate repeated callers incrementally.** Cover Image, tile batches, GUI
   batches and ScreenPass without changing their visual behavior.
4. **Add the scoped 2D state and render-target API.** Introduce no-global-state
   helpers and preserve the existing matrix workflow.
5. **Add immediate 2D drawing.** Rectangle, line and textured quad only; defer
   path, circle and text tessellation until their ownership is specified.
6. **Add batching and performance measurements.** Define flush boundaries and
   validate that batching preserves visual order.
7. **Complete documentation and native regression coverage.** Every public
   contract should include coordinate, lifetime, error and failure behavior.

## Where to begin

Begin with **empty and nested scissor correctness**. It is a small, isolated
change that exercises viewport, target and stack behavior and immediately
prevents drawing outside its intended region.

After scissor correctness, fix **shader creation failures** and **state/cache
consistency**, because later submission and batching code would otherwise encode
the same invalid assumptions. Then add stale-safe resource lifetimes and texture/
framebuffer validation.

## P0 - Correctness and resource safety

- [x] **Keep GL state and the cache consistent.** `uploadData`,
  `orphanAndUploadData` and program creation bind VAOs and finish with VAO 0,
  but `useProgram` may skip rebinding the previously cached program and VAO.
  Invalidate or restore all affected cached state; include VBO, EBO, stride and
  VAO ownership in the contract. Define how external raw GL calls invalidate
  renderer state. Test draw A, upload/create, draw A again, as well as changing
  stride and alternating programs and buffers.
  ([Renderer](../src/Renderer.hx#L264),
  [uploads](../src/Renderer.hx#L832))
- [x] **Make empty clips actually clip everything.** `setScissor` previously disabled
  clipping for empty or out-of-bounds rectangles, so a disjoint nested
  clip can expose the whole target. The renderer now represents an enabled empty
  clip separately from no clip and resets it at frame boundaries. Nested clip
  stacks are intentionally object-owned; objects must restore their own previous
  clip. Test disjoint, zero-sized, offscreen and nested clips, resize and
  framebuffer switches.
  Deterministic GL pixel-readback coverage is also required.
  ([Renderer](../src/Renderer.hx#L1065))
- [x] **Fail shader creation explicitly.** Compilation/link failure currently
  returns an unregistered `ProgramInfo` with program 0, while callers can try
  to use it. Return a clear error with program name, stage and driver log; clean
  up partial resources and ensure registry and diagnostics stay consistent.
  Test vertex, fragment, link and VAO-creation failures.
  ([Renderer](../src/Renderer.hx#L328))
- [x] **Make program, buffer and texture ownership safe.** Define one owner,
  idempotent disposal and invalid-use errors, including after renderer release.
  `ProgramInfo.release` changes handles to -1, but `disposeProgramInfo` checks
  only for zero; direct disposal also leaves the object registered. Textures
  expose mutable GL IDs, and recycled renderer resource IDs can make stale buffer or
  framebuffer IDs refer to new resources. Use validated handles or an
  equivalent lifetime mechanism; test double disposal, stale handles, deletion
  while bound, cross-renderer use and shutdown ordering.
  ([ProgramInfo](../src/ProgramInfo.hx#L35),
  [Renderer](../src/Renderer.hx#L778),
  [GenerationalSlotArray](../src/ds/GenerationalSlotArray.hx),
  [SlotArray](../src/ds/SlotArray.hx))
- [x] **Validate texture uploads and pixel layout.** Check dimensions, bpp,
  allocation, byte length and any byte-view offset before creating a GL
  texture; clean up on failure. Set and restore appropriate unpack alignment
  for rows not divisible by four. Define channel/swizzle, color-space,
  filtering and alpha semantics, and report actual render-target format rather
  than guessing `bpp`. Test odd-width 1/2/3-channel images, RGBA, invalid data
  and resource cleanup.
  ([Renderer](../src/Renderer.hx#L893),
  [TextureData](../src/data/TextureData.hx))
- [x] **Make framebuffer resize and attachment lifetime predictable.**
  Resize currently destroys old attachments before replacement succeeds; on
  failure it removes the framebuffer. Define transactional failure behavior,
  borrowed attachment invalidation and whether independently disposing an
  attached texture is allowed. Ensure live counters remain correct on failed
  creation/resize. Test failed and successful resize, stale attachments,
  completeness errors and disposal.
  ([Renderer](../src/Renderer.hx#L1166),
  [ScreenPass](../src/display/ScreenPass.hx#L67))
- [x] **Validate uniform and vertex layouts instead of guessing.** Unsupported
  GL types currently default to `Float`; reflected array sizes are ignored,
  vector setters silently ignore short arrays and matrix setters index without
  length checks. Reject unsupported layouts/types with useful errors or
  implement them, including arrays and integer attribute binding where needed.
  Validate sampler type/target and available texture units; replace sampler
  ordering inferred from fragment-source text with an explicit stable mapping.
  Test invalid lengths/types, arrays, integer attributes, multiple samplers and
  optimized-out uniforms.
  ([Renderer](../src/Renderer.hx#L441),
  [uniform reflection](../src/Renderer.hx#L542),
  [AttributeFormat](../src/types/AttributeFormat.hx),
  [UniformFormat](../src/types/UniformFormat.hx))
- [x] **Define correct clear and initial state.** `clearScreen` hardcoded the
  color and clears depth under current GL masks/scissor; cached state also
  assumes initial GL values. Establish state explicitly and make clear color,
  buffers and clipping/mask behavior deliberate. Test clearing after depth
  writes are disabled and while scissoring is active.
  ([Renderer](../src/Renderer.hx#L198),
  [clearScreen](../src/Renderer.hx#L1000))

## P1 - A usable high-level 2D API

- [x] **Define the public drawing model before splitting the class.** Specify
  frame and render-target boundaries, coordinate origin, logical vs pixel
  units/HiDPI, transforms, layering/order, default depth and alpha behavior.
  Decide which operations belong on `Renderer` versus existing
  `DisplayObject`, `Image`, `TileManager` and GUI batches; avoid a competing
  scene graph. Preserve existing behavior during migration.
- [x] **Offer concise immediate 2D drawing.** Design typed commands for
  rectangles, lines and textured quads/sprite regions, with position, size,
  color/tint, opacity, transform and blend options. A basic image or rectangle
  should not require callers to manage GL buffers, program indices or
  uniforms. Define ordering and batch-flush boundaries; demonstrate drawing a
  sprite and a clipped UI panel. Add paths, circles and text only after their
  tessellation/font ownership contracts are specified.
- [x] **Provide scoped drawing state.** Add a clear transform, opacity, blend
  and clipping state model, with push/pop or equivalent scoped restoration and
  explicit behavior on exceptions and frame boundaries. Cover nested
  transforms/clips and render-target changes without leaking state between
  callers. Keep the existing `matrix` users working through an adapter or
  documented migration.
- [x] **Make render targets convenient without removing advanced attachments.**
  Provide a simple color target, optional depth, size and texture access; offer
  a scoped target/pass operation that restores viewport and state even on
  failure. Specify nesting, resize, feedback-loop restrictions and attachment
  ownership; retain an explicit advanced path for existing post-processing.
- [x] **Replace raw GL-facing public parameters with typed descriptions.**
  Use suitable drawing modes, blend modes, texture/filter options and resource
  handles; expose explicit advanced shader/mesh access as an escape hatch.
  Validate counts, offsets, buffer ownership and program/layout compatibility.
  Avoid forcing a breaking change on existing display and GUI consumers.
- [x] **Clarify frame and lifecycle operations.** Rename or wrap `render()`
  according to its actual frame-begin/reset role; document initialization,
  active GL context/thread requirements, window resize/minimization, shutdown,
  and what happens after release or on context loss. Make invalid transitions
  explicit and test them.
  ([Renderer](../src/Renderer.hx#L218))
- [x] **Centralize repeated low-level submission.** Existing
  [Image](../src/display/Image.hx#L86) and
  [ScreenPass](../src/display/ScreenPass.hx#L96) repeat program, buffer, blend,
  uniforms and draw steps. Provide one validated submission path and migrate
  current callers incrementally, including GUI and tile batches. Preserve custom
  shaders, render order and post-processing behavior.
- [x] **Specify errors and documentation.** Replace inconsistent `trace`,
  silent no-ops, null returns and thrown strings with a consistent documented
  policy appropriate to the project. Document supported GL version/extensions,
  state ownership, lifetime rules, limits and examples for simple and advanced
  use. Identify intentional breaking changes and a migration path.
- [ ] **Add renderer regression tests.** Add focused native GL/context tests
  with deterministic pixel readback for clipping, blending, textures,
  transforms and render targets, plus failure/lifetime tests for the P0 cases.
  Include existing image, batch and post-processing flows; document how to run
  them and any graphics-driver requirements. Current native tests cover audio,
  not the renderer.

## P2 - Performance and extensibility

### Upload decision

- **Default:** dynamic uploads via `uploadData`.
- **Explicit streaming:** `orphanAndUploadData` via `TileUpdateMode.Stream`
  or a caller that knowingly rebuilds the full buffer every frame.
- **UI policy:** UI batches may use streaming because they rebuild geometry
  every frame, but dynamic fallback behavior remains correct and should be
  retained until a larger benchmark proves a consistent improvement.
- **Adoption rule:** do not switch a workload to streaming solely because it
  changes frequently. Adopt it only after the benchmark shows lower measured
  uploads/frame cost or better sustained frame time on representative data.

- [x] **Fix streaming uploads and measure them.** `orphanAndUploadData`
  uploads the actual vertex and index arrays with `STREAM_DRAW`, validates the
  vertex capacity, and reports OpenGL upload failures with byte and buffer
  diagnostics. A benchmark test is available as `P2-01` and exports renderer
  snapshots to `renderer-output.txt` and `renderer-snapshot.txt`.
  Current evidence does not show a clear enough winner to replace dynamic
  uploads as the default. Keep streaming explicit for frequently rebuilt
  geometry, and keep dynamic uploads for UI/stable or less frequently changed
  batches until a larger workload shows a stable advantage.
  ([Renderer](../src/Renderer.hx#L853), [GL](../src/GL.hx#L135))
- [ ] **Batch compatible 2D draws without changing visual order.** Specify
  flushes for target, shader, texture capacity, clip, blend and transform
  changes; preserve transparency ordering. Measure draw calls, uploads and
  frame time on representative GUI/sprite/tile workloads before and after.
- [x] **Make diagnostics trustworthy and useful.** Disabling diagnostics calls
  `beginFrame` after setting `enabled` false, so it does not clear frame
  counters. Triangle counts currently use `count / 3` for every draw mode;
  clarify metrics and resource-count units, and test enable/disable, frame
  resets, failure cleanup and non-triangle modes.
  ([RendererDiagnostics](../src/Renderer.hx#L84),
  [draw calls](../src/Renderer.hx#L306))
- [ ] **Separate responsibilities after contracts stabilize.** Extract
  cohesive internal program/reflection, resource/target and render-state
  components as needed, while keeping the public 2D entry point small.
  Avoid exposing raw internals or adding abstractions without a caller.

## P3 - Polishing
- [x] Add a backend-neutral renderer interface
  - [IRenderer](../src/IRenderer.hx) defines the shared lifecycle, drawing,
    resource, state, scissor, viewport, and framebuffer contract.
  - Native [Renderer](../src/Renderer.hx) implements the interface.
  - Future WebGLRenderer implementations can satisfy the same caller-facing API.
- [x] Audit public renderer API names and lifecycle
  - `beginFrame()` / `endFrame()` are the explicit lifecycle.
  - `render()` remains a compatibility alias for existing callers.
  - `frameActive` exposes whether an explicit frame is active.
  - `uploadStreamingData()` is the clear-name streaming alias; `orphanAndUploadData()` remains compatible.
- [x] Polish the Draw2D API and typed options
  - Native TODO: the application-level `Draw2D` convenience API is implemented
    in `haxe-application`, not `haxe-native`.
  - Typed `BlendMode` presets and raw blend-factor overrides are supported.
- [x] Clarify submit() as a low-level submission primitive
  - `submit()` validates one standard program/buffer/blend/uniform/draw sequence.
  - `DisplayObject.render()` remains object-specific and owns its shader, matrix, updates, and ordering.
- [ ] Add focused renderer pixel/readback regression tests
- [ ] Implement compatible 2D batching
- [ ] Split renderer responsibilities internally
