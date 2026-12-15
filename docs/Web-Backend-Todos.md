# Web Backend Remaining Work

## Priority

1. Context-loss recovery
2. Framebuffer feedback-loop validation
3. True streaming and orphan buffer behavior
4. Cross-backend diagnostics

## 1. Context-Loss Recovery

- [ ] Detect `webglcontextlost` and prevent submissions while context is lost.
- [ ] Detect `webglcontextrestored`.
- [ ] Define backend-neutral recreation records for programs, buffers, textures, and framebuffers.
- [ ] Recreate programs and restore reflected uniform/setter state.
- [ ] Recreate vertex/index buffers and restore uploaded vertex/index data.
- [ ] Recreate textures and reupload CPU-backed texture data.
- [ ] Recreate framebuffer attachments and depth renderbuffers.
- [ ] Restore active framebuffer, viewport, scissor, blend, depth, and clear state.
- [ ] Resume the application frame loop only after restoration is complete.
- [ ] Add tests for loss during draw, loss with bound resources, and loss/restoration while idle.

Exit criteria:

- Losing and restoring context never produces stale GPU IDs or silent no-op rendering.
- All resources owned by the Web renderer are recreated deterministically.
- Native behavior is unchanged.

## 2. Framebuffer Feedback-Loop Validation

- [ ] Reject binding a framebuffer while one of its attachments is also bound to an active texture sampler.
- [ ] Reject sampling a framebuffer texture that is attached to the active framebuffer.
- [ ] Reject binding a framebuffer as a feedback target for one of its own texture attachments.
- [ ] Preserve nested framebuffer binding and restoration.
- [ ] Validate duplicate, missing, and incompatible attachments.
- [ ] Validate color attachment draw buffers and depth/stencil attachment combinations.
- [ ] Add tests for direct feedback, nested feedback, and stale/invalid attachments.

Exit criteria:

- No submitted draw can create a framebuffer feedback loop.
- Feedback-loop and attachment errors are explicit.
- Framebuffer behavior remains equivalent across native and Web backends.

## 3. True Streaming and Orphan Buffer Behavior

- [ ] Add reserved vertex and index capacity to Web buffers.
- [ ] Track uploaded byte counts separately for VBO and EBO resources.
- [ ] Use `bufferSubData()` for compatible dynamic uploads.
- [ ] Implement orphaning with capacity-compatible `bufferData(..., STREAM_DRAW)`.
- [ ] Reject vertex or index data that exceeds reserved capacity.
- [ ] Preserve stale-data behavior and disposal semantics.
- [ ] Add diagnostics for buffer mode, capacity, uploads, and orphan operations.
- [ ] Add tests for capacity growth, exact/full-fit uploads, and overflow.

Exit criteria:

- Streaming behavior is explicit and predictable.
- Frequent uploads avoid allocation unless capacity is exceeded.
- Native and Web APIs expose the same public behavior.

## 4. Cross-Backend Diagnostics

- [ ] Define a backend-neutral diagnostics export contract.
- [ ] Export frame count and active frame state.
- [ ] Export draw calls and indexed/non-indexed draw counts.
- [ ] Export submitted vertex/index counts and primitive estimates.
- [ ] Export live program, buffer, texture, and framebuffer counts.
- [ ] Export buffer uploads, streaming uploads, and orphan uploads.
- [ ] Export uniform and texture binding counts.
- [ ] Export scissor, viewport, blend, depth, and framebuffer state changes.
- [ ] Export context-loss/restoration events for Web.
- [ ] Add deterministic tests for cumulative and resettable diagnostics.

Exit criteria:

- Native and Web diagnostics expose matching fields and semantics.
- Application code can export or inspect diagnostics without backend imports.
