# Framework TODO

## IRenderer API direction

The renderer interface should describe a backend-neutral framework contract.
Native OpenGL and future WebGL implementations should expose the same core
operations while keeping backend-specific primitives as advanced escape hatches.

### Core framework API

- [ ] Keep frame lifecycle as `beginFrame()` and `endFrame()` only.
- [ ] Mark `render()` as a compatibility alias and document that it begins a frame.
- [ ] Keep application-level `Draw2D` outside `haxe-native`.
  - It belongs in `haxe-application`, while native provides only renderer primitives.
- [ ] Keep `submit()` as the standard validated draw submission path.
- [ ] Keep scoped framebuffer and opacity state.
- [ ] Define logical versus backing-pixel coordinates consistently.
- [ ] Define top-left screen origin, Y-axis convention, HiDPI scaling, and pixel
      snapping.
- [ ] Define default depth, blending, clipping, layering, and frame behavior.
- [ ] Define explicit behavior for exceptions, nested scopes, frame boundaries,
      and target changes.
- [ ] Keep `DisplayObject.render()` object-specific.
- [ ] Do not move object-specific shader, uniform, batch, or draw-order logic
      into `IRenderer`.

### Advanced escape-hatch API

- [ ] Group and document `useProgram()`, `renderUniforms()`,
      `bindBuffers()`, `drawElements()`, and `drawArrays()`.
- [ ] Mark raw program, buffer, shader, uniform, and mesh APIs as advanced.
- [ ] Move `getBuffers()` behind advanced implementation-only access.
- [ ] Preserve custom shader and custom draw-pipeline support.
- [ ] Document how external raw GL/WebGL calls invalidate renderer state caches.
- [ ] Reject invalid buffer ownership and cross-renderer resource use.
- [ ] Provide typed resource handles instead of exposing raw integer IDs.
- [ ] Keep raw framebuffer attachment APIs as an advanced escape hatch.
- [ ] Keep raw viewport and blend-factor APIs as advanced escape hatches.

### Streaming and upload API

- [ ] Make `uploadStreamingData()` the public streaming method name.
- [ ] Keep `orphanAndUploadData()` as a compatibility alias.
- [ ] Mark streaming as explicit opt-in for frequently rebuilt full buffers.
- [ ] Keep dynamic `uploadData()` as the default.
- [ ] Add coherent capacity/subdata support only after benchmark validation.
- [ ] Add capacity, byte-size, stale-buffer, and EBO validation.
- [ ] Include streaming mode in renderer diagnostics exports.

### Typed API improvements

- [ ] Replace raw integer drawing modes with typed `DrawingMode` parameters.
- [ ] Replace raw integer blend factors with typed `BlendFactors` parameters.
- [ ] Add typed blend presets for alpha, additive, replacement, and premultiplied
      operations.
- [ ] Add typed texture/filter/wrap options.
- [ ] Add typed resource descriptions for programs, buffers, textures, and
      framebuffers.
- [ ] Define typed `Draw2DOptions` fields instead of anonymous option objects.
- [ ] Add an explicit empty/invalid option policy.
- [ ] Add typed coordinates or a geometry type only if it reduces caller error
      without forcing a breaking conversion.

### Resource and lifetime API

- [ ] Define one owner for programs, buffers, textures, and framebuffers.
- [ ] Make disposal idempotent and stale-handle safe.
- [ ] Use generation-tagged handles for buffers and framebuffers.
- [ ] Prevent cross-renderer use.
- [ ] Prevent use after `release()`.
- [ ] Define and test disposal while bound.
- [ ] Define ownership of framebuffer textures and attachments.
- [ ] Define whether attached textures may be disposed independently.
- [ ] Define context-loss and recreate behavior.
- [ ] Define shutdown/release ordering.

### Frame and lifecycle API

- [ ] Require `beginFrame()` before frame drawing.
- [ ] Require `endFrame()` after presentation/draw completion.
- [ ] Remove or deprecate `render()` as the primary lifecycle name.
- [ ] Keep `render()` as a compatibility alias.
- [ ] Reject duplicate `beginFrame()` calls.
- [ ] Reject `endFrame()` without an active frame.
- [ ] Define rendering on one GL context/thread.
- [ ] Define behavior during minimization and zero-sized targets.
- [ ] Define behavior after resize and context loss.
- [ ] Add frame lifecycle regression tests.

### Diagnostics and regression API

- [ ] Keep diagnostics available to native and WebGL implementations.
- [ ] Export per-frame snapshots and cumulative values.
- [ ] Test enable/disable and frame reset behavior.
- [ ] Test draw counts for elements and arrays.
- [ ] Test primitive counts for points, lines, and triangles.
- [ ] Test upload, orphan-upload, byte, and live-resource counts.
- [ ] Add deterministic pixel readback tests.
- [ ] Add clipping, blending, texture, matrix, and framebuffer readback tests.
- [ ] Add resource lifetime, stale handle, and cross-renderer tests.
- [ ] Document graphics-driver requirements and how to run visual tests.

### Batching API

- [x] Batch only compatible 2D draws.
- [ ] Define flush boundaries for target, shader, texture, clip, blend, depth,
      transform, and matrix changes.
- [ ] Preserve draw and transparency order.
- [ ] Preserve custom object render behavior.
- [ ] Keep batching opt-in or scoped, not implicit on advanced callers.
- [ ] Measure draw calls, uploads, frame time, and uploaded bytes.
- [ ] Add static, dynamic, streamed, and mixed UI/tile workloads.

### WebGL portability

- [ ] Implement `IRenderer` for WebGL before replacing native internals.
- [ ] Map native resource handles to WebGL objects safely.
- [x] Add a native classic VAO attribute-binding fallback for systems without
      `ARB_vertex_attrib_binding`, matching the WebGL2 reference model.
- [x] Add `-D force_classic_vertex_attrib_binding` to force the classic VAO
      path for native testing, even when the extension is available.
- [ ] Define WebGL texture format, unpack, filtering, and alpha behavior.
- [ ] Define WebGL framebuffer attachment limitations.
- [ ] Define context-loss restoration for programs, buffers, textures, and
      targets.
- [ ] Keep the public interface independent of OpenGL constants.
- [ ] Keep native-only raw GL calls behind the advanced escape-hatch surface.
- [ ] Provide equivalent WebGL diagnostics and pixel readback.

### Documentation and migration

- [ ] Keep `Renderer Functions.md` synchronized with `IRenderer`.
- [ ] Keep `Renderer-Usage.md` synchronized with public behavior.
- [ ] Document migration from raw GL-facing parameters.
- [ ] Document migration from `orphanAndUploadData()` to
      `uploadStreamingData()`.
- [ ] Document migration from `render()` frame start to `beginFrame()`.
- [ ] Document backward-compatible aliases and their removal plan.
- [ ] Document unsupported or backend-dependent operations clearly.
