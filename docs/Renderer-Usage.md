# Renderer Usage

## Coordinate system

- 2D coordinates use backing-pixel units.
- Window and framebuffer viewports use top-left-origin coordinates.
- OpenGL scissor and viewport coordinates are converted internally.
- HiDPI callers should use `Window.getWindowSizeInPixels()` for render-target
  dimensions and logical window coordinates for layout where scale is applied
  separately.
- `Renderer.matrix` is the shared 2D projection/view matrix. Existing
  `DisplayObject` instances still own their local transforms.

## Frame lifecycle

- Call `beginFrame()` once per frame. `render()` is retained as a compatibility
  alias.
- Call `endFrame()` after presentation/draw completion; it clears scoped
  clipping and state stacks.
- `beginFrame()` clears scissor and all scoped stacks.
- `release()` invalidates renderer-owned resources and makes renderer use throw.
- The renderer must be used only on the GL context/thread that created it.
- Window minimization/zero-size targets are ignored until a positive size is
  available.

## Drawing

Object-specific rendering remains on `DisplayObject`, `Image`, `TileManager`,
screen passes and application batches. Use `submit()` for the standard
program/buffer/uniform/draw sequence. Use `renderer.draw` for immediate
rectangles, lines and sprites.

Immediate drawing is not batched. Callers requiring batching should continue
using `ColoredBatch`, `LineBatch`, `TileManager` or `UIBatch`.

## Render targets

- `createColorFramebuffer()` provides a simple RGBA8 color target.
- `createFramebuffer()` remains available for MRT and custom attachments.
- `withFramebuffer()` supports nested targets and restores viewport/binding on
  success or failure.
- Framebuffers cannot be resized while bound.
- Feedback loops are invalid: a target texture must not be sampled as input
  while it is the active draw target.

## Scoped state

- `withScissor()` intersects or creates a nested clip and restores it.
- `withFramebuffer()` restores the previous target and viewport.
- `withBlendState()` restores blend enabled/factor state.
- `withDepthState()` restores depth test/write state.
- `renderer.draw.pushOpacity()` / `popOpacity()` / `withOpacity()` scope
  immediate opacity.
- Scoped methods restore state even if the draw action throws.

## Resource ownership

- Programs, buffers, textures and framebuffers belong to the renderer that
  creates them.
- Disposal is idempotent where the resource type exposes disposal/release.
- Recycled low-level buffer/framebuffer slots use generation-tagged handles,
  so stale IDs do not address replacement resources.
- Cross-renderer use throws.
- Use after `Renderer.release()` throws.

## Error policy

- Invalid public arguments and lifecycle transitions throw.
- Disposal of already-disposed resources is idempotent.
- Missing optional resources return only where the API explicitly permits it;
  drawing or binding a released/null resource throws.
- Shader/program compilation errors include program name and stage/log.
- State restoration methods use exceptions plus `try/catch/finally` behavior
  inside scoped helpers.

## Supported drawing

- Drawing modes are typed by `DrawingMode`.
- Blend factors are typed by `BlendFactors`.
- Blend presets are typed by `BlendMode`.
- Advanced callers may continue using raw GL-facing methods and custom shaders.
