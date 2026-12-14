# WebGL2 Port and Platform Abstraction Plan

## Purpose

This document defines the planned architecture for running `haxe-native` and
`haxe-application` in a browser with WebGL2, while preserving the native SDL3
and OpenGL implementation.

This is a planning document. It does not describe implementation work that has
already been completed.

## Scope

The initial WebGL2 target is a browser implementation of the existing 2D
framework.

In scope:

- WebGL2 renderer implementing `IRenderer`
- Browser runtime and canvas lifecycle
- Browser window, resize, HiDPI, and pixel-size behavior
- Browser input and resource loading
- Web Audio implementation
- Platform-independent logging
- Backend-neutral renderer resources
- Context-loss handling
- Native and WebGL2 regression coverage
- A browser build target for `haxe-application`

Out of scope:

- WebGL1 or WebGPU
- Replacing the scene graph or display-object model
- Moving object-specific rendering into `Renderer`
- General path, circle, or text tessellation beyond existing 2D behavior
- Native application feature parity on every browser
- Deferred or speculative cross-backend batching redesign

## Current Assumption

The existing `haxe-native` data and geometry types are already largely reusable.
The main native leakage is concentrated in platform, graphics, and lifecycle
classes.

The first priority is to make application code depend on backend-neutral
interfaces. The WebGL2 implementation should then become a parallel
implementation, not an in-place replacement of the native renderer.

The native implementation must remain buildable and unchanged at the public
behavior level while the abstractions are introduced.

## Recommended Architecture

Use backend interfaces at application boundaries and concrete implementations
at runtime composition:

```text
haxe-application
  App
    IRuntime
    IWindow
    IInput
    IResources
    IRenderer
    IAudio
    ILogger
    IPromise already remains platform-independent

Native backend
  SDLRuntime
  SDLWindow
  SDLInput
  NativeResources
  OpenGLRenderer
  SDLAudio
  SDLLogger

Web backend
  BrowserRuntime
  CanvasWindow
  BrowserInput
  BrowserResources
  WebGL2Renderer
  WebAudio
  ConsoleLogger
```

Concrete names are proposals and can be adjusted once the initial interfaces
are designed. The important rule is that application code must not import SDL,
GL, native pointers, or C++ types.

## Platform Boundaries

### Runtime

`Runtime` owns the application loop and platform startup. Its native
implementation currently also initializes SDL, audio, joystick/gamepad/haptic
subsystems, the GL context, and the window.

Create an interface that owns:

- initialization and release
- running state
- frame count
- application-loop or browser requestAnimationFrame scheduling
- ticks/time
- byte loading and saving
- quit behavior
- window access

The browser implementation should use `requestAnimationFrame` and browser
callbacks rather than a synchronous native loop.

Native-only SDL and C++ details remain inside the native implementation.

### App

`App` is the composition root and should construct the backend implementations
for the active target.

For native:

- SDL browser/runtime implementation
- OpenGL renderer
- SDL audio
- SDL/resource loading
- native input

For Web:

- browser runtime
- WebGL2 renderer
- Web Audio
- Fetch/XHR resource loading
- browser input

No application state or renderer-independent display code should test concrete
backend class names.

### Window

The window abstraction should return:

- logical size
- backing-pixel size
- pixel scale
- fullscreen state
- resize events

Coordinate policy remains:

- application layout coordinates are logical CSS pixels
- backing framebuffer coordinates are backing pixels
- `Renderer.matrix` and all 2D drawing use backing-pixel units, unless a later
  migration introduces an explicit logical-coordinate API
- viewport and scissor origin is top-left
- HiDPI callers obtain pixel dimensions through the window service

The native and browser implementations must update viewport and render-target
sizes on resize.

### Input

Keyboard and mouse classes should be backend-neutral where application code
uses them.

The native implementation remains SDL-backed. The browser implementation maps:

- DOM keyboard events
- pointer/mouse events
- canvas focus and pointer capture
- browser wheel events
- touch if later exposed by the interface

No application code should depend on SDL event structures.

### Resources

Keep `TextureData`, `Vertices`, `Indices`, `SoundData`, shader source text,
and JSON/text resources backend-independent.

The resource loader interface should own target-specific reading. Native
`Resources` may use `Runtime.loadBytes`; browser resources may use `fetch`.

Promise behavior and cache semantics should remain consistent across backends.

### Audio

Create an `IAudio` or audio service contract for:

- loading bytes or `SoundData`
- creating and disposing sounds
- playback, pause, stop, loop, volume, and position if already exposed

Native remains `SDLMixer`-backed. Browser remains Web Audio-backed.
`SoundData` should stay independent of native mixer and C++ types.

`haxe-application` code should depend on `IAudio` and not `MIX_*` types.

### Logger

Logger should become either:

- a backend-independent static API with backend-specific output adapters, or
- an injectable `ILogger` owned by `App`

Preserve `LogPriority`, `LogCategory`, history, debug filtering, and callback
behavior. Native output can use SDL logging; browser output can use
`console.trace/debug/info/warn/error`.

No C++ callback or native log output should remain in application-facing APIs.

## Graphics Boundary

### IRenderer

`IRenderer` remains the primary graphics contract. It should continue covering:

- frame lifecycle
- program and submission operations
- buffers
- textures
- state
- scissor and viewport
- render targets
- readback
- diagnostics
- lifecycle and release

Before implementing WebGL2, remove or isolate native/GL-shaped values from the
public contract:

- raw attachment and internal-format integers
- native texture/filter/wrap integers
- blend factors supplied directly from `GL.*`
- raw program, buffer, texture, framebuffer, and VAO IDs
- native-owned resource classes

Drawing mode and blend preset enums can remain typed. Raw GL constants remain
valid in a native advanced escape hatch, but browser application code must not
require them.

### Resource Handles

Programs, buffers, textures, and framebuffers should use opaque handles or
backend-neutral objects.

Recommended lifecycle properties:

- exactly one owner renderer
- disposal idempotent
- stale handle invalid
- cross-renderer use rejected
- use after renderer release rejected
- disposed bound resources handled predictably
- framebuffer textures cannot participate in feedback loops
- context loss makes existing GPU resources invalid and restores them only when
  explicitly recreated or reuploaded

The WebGL2 implementation may contain internal maps from opaque IDs or
generation-tagged handles to `WebGLBuffer`, `WebGLTexture`, `WebGLProgram`,
`WebGLVertexArrayObject`, and `WebGLFramebuffer`.

Native resource classes may implement the same abstractions or remain as
native-specific internals behind IRenderer.

### Program and Shader Interface

Native shader reflection is not portable to WebGL2.

The WebGL2 port should distinguish the VAO itself from
`ARB_vertex_attrib_binding`:

- WebGL2 includes VAO support in the core API.
- `WebGL2RenderingContext.createVertexArray()` and
  `bindVertexArray()` replace the native OpenGL VAO calls.
- WebGL2 does not require `OES_vertex_array_object`.
- The native `GL_ARB_vertex_attrib_binding` separated binding APIs
  (`bindVertexBuffer`, `vertexAttribFormat`, and `vertexAttribBinding`) are
  not available through WebGL2.
- The native renderer also uses classic binding when
  `GL_ARB_vertex_attrib_binding` is unavailable, providing a working fallback
  and a direct implementation reference for WebGL2.
- Native builds can force the classic path with
  `-D force_classic_vertex_attrib_binding`, even when the extension is loaded.
- WebGL2 VAOs must store classic vertex-buffer pointer configuration using
  `bindBuffer`, `vertexAttribPointer`/`vertexAttribIPointer`, and
  `enableVertexAttribArray`.

This is not a blocker for WebGL2, but it prevents a direct call-for-call port
of the native program-resource setup. The WebGL2 implementation should record
attribute layout and buffer ownership internally, then configure each VAO using
WebGL2's classic per-attribute APIs.

Define a backend-neutral shader layout containing:

- program name
- vertex attributes
- uniforms
- uniform types
- uniform array sizes
- sampler assignments

`IRenderer.createProgramInfo` may compile sources, but shader introspection
should be performed by the backend.

WebGL2 should use `WebGL2RenderingContext` reflection:

- `getProgramParameter`
- `getActiveAttrib`
- `getActiveUniform`
- `getUniformLocation`
- `getAttribLocation`

A WebGL2 vertex-array object is supported but should remain internal to buffer/
program layout state.

### Typed Data Formats

Keep vertex and index data as backend-neutral Haxe data.

Need to define:

- attribute scalar, vector, and matrix formats
- integer, unsigned integer, float, and boolean uniform formats
- vertex data stride and byte offsets
- index width
- texture pixel channel format
- texture filtering and wrapping

WebGL2 has no native GL enum dependency. Map these descriptions to WebGL2
constants inside the renderer.

### Submission

Keep `submit()` as the central validated draw operation.

Before every WebGL2 draw it must validate or establish:

- active frame
- released state
- program owner and layout
- buffer owner and layout
- shader-uniform compatibility
- count, first index, and indexed mode
- blend state
- depth state
- active framebuffer
- viewport and scissor state
- texture owner and sampler units

Raw program and buffer APIs remain advanced and must invalidate cached WebGL
state consistently.

### Framebuffers

WebGL2 framebuffer support should cover:

- one or multiple color attachments
- optional depth renderbuffer
- optional combined depth/stencil if required
- resize
- nested binding and restoration
- scoped bind helpers
- feedback-loop rejection
- attachment ownership

Attachment formats should use a backend-neutral texture description. The native
and WebGL2 implementations translate it to backend constants.

### Textures

Texture upload behavior should define:

- dimensions and byte length
- 1/2/3/4 channel source formats
- pixel row alignment
- unpack orientation
- filtering
- wrapping
- mipmap policy
- premultiplied and straight-alpha policy
- render-target formats

For WebGL2, BPP 1/2/3/4 uploads map to:

- RED, RG, RGB, and RGBA
- unsigned-byte storage
- RGBA render targets where applicable

The implementation should not assume power-of-two behavior. WebGL2 supports
NPOT textures, but wrap and mipmap combinations must still be validated.

### Coordinate and State Contract

The WebGL2 implementation must preserve the native 2D contract:

- matrix shared through `IRenderer`
- top-left scissor and viewport coordinates
- backing-pixel geometry
- state stack restoration on exceptions
- frame-scoped state reset
- depth and blend behavior
- clear color and buffer masks
- no drawing after release

The browser implementation must account for canvas CSS size and device pixel
ratio separately.

## Concrete Native Dependencies to Remove

The following native dependencies must remain in native implementation files,
not portable application code:

| Area | Native dependency |
|---|---|
| Runtime | SDL init/events/ticks/window/context |
| GL renderer | GLAD, GL externs, raw GL IDs |
| Window | SDL window pointers and properties |
| Input | SDL keyboard/mouse/gamepad events |
| Audio | SDL_mixer and C++ raw pointers |
| Logger | SDL log priorities and callbacks |
| Resources | native filesystem/SDL file loading |
| Data | C++ pointer and cpp.Float32/UInt32 types |

The native pointer types used by `Vertices`, `Indices`, `TextureData`, and
resource byte arrays should also have verified JS/Haxe data paths.

## Implementation Phases

### Phase 1: Add Contracts and Type the Public Boundary

1. Complete `IRenderer` without changing native behavior.
2. Move application and display code onto `IRenderer` where concrete behavior
   is not required.
3. Introduce backend-neutral resource handles or validated owner objects.
4. Replace public GL constants used by application drawing with typed enums.
5. Separate raw GL APIs into an advanced/native-only escape hatch.
6. Add compile-time browser guards around native-only imports.

Exit criteria:

- Native build passes.
- Native behavior remains unchanged.
- Application code has no required GL or SDL import for graphics and platform
  operations.

### Phase 2: Extract Platform Interfaces

1. Define runtime/window/input/resource/audio/logger contracts.
2. Adapt the native classes as implementations.
3. Rename or alias native implementations so concrete SDL/OpenGL dependencies
  remain isolated.
4. Update `App` to construct implementations through a composition point.

Exit criteria:

- Native `App` operates through backend interfaces.
- Native-only types remain behind native implementation files.
- Browser build targets can compile without native imports.

### Phase 3: Add Browser Runtime and Canvas

1. Create the browser runtime and canvas window.
2. Initialize a WebGL2 context with expected options.
3. Implement frame scheduling and application lifecycle.
4. Implement resize and backing-pixel updates.
5. Implement browser input.
6. Implement fetch-based resource loading.

Exit criteria:

- Browser page initializes and produces one clear frame.
- Resize updates canvas drawing buffer and viewport.
- Browser frame loop and pause/visibility behavior are defined.

### Phase 4: Implement WebGL2 Resources and Programs

1. Compile and link WebGL2 shaders.
2. Reflect attributes and uniforms.
3. Implement buffer and index buffer creation/upload.
4. Implement VAOs internally.
5. Implement texture upload and disposal.
6. Implement framebuffer creation and binding.
7. Implement state caching and submission validation.

Exit criteria:

- Existing simple shaders compile in WebGL2.
- Buffers, textures, programs, and targets have safe ownership/disposal.
- Native and WebGL2 public submissions have equivalent behavior.

### Phase 5: Port Immediate 2D and Display Objects

1. Port `Draw2D`.
2. Port `Image`.
3. Port colored and line batches.
4. Port tile and GUI rendering.
5. Port screen passes and post-processing.
6. Remove direct GL constants from application-level callers.

Exit criteria:

- Existing native visual tests run from the shared 2D API.
- Browser output matches native behavior for deterministic test cases.

### Phase 6: Context Loss and Recovery

1. Detect `webglcontextlost` and `webglcontextrestored`.
2. Pause rendering and submissions during loss.
3. Preserve backend-neutral CPU resources.
4. Recreate programs, buffers, textures, and framebuffers after restoration.
5. Rebind state and update active targets.

Exit criteria:

- Context loss cannot silently produce stale resources.
- Restored application state can continue rendering.
- Native lifecycle remains unaffected.

### Phase 7: Audio, Logging, and Remaining Services

1. Implement Web Audio.
2. Implement browser resource loading.
3. Implement browser logging adapter.
4. Add browser input and window implementations.

Exit criteria:

- Portable application code runs with Web implementations.
- Native-only SDL and C++ classes are excluded from browser builds.

### Phase 8: Tests, Documentation, and Benchmarking

1. Add a WebGL2 visual smoke page or test target.
2. Add deterministic readback tests.
3. Compare native and WebGL2 pixel output for primitives and framebuffer flows.
4. Export diagnostics in both implementations.
5. Document supported browser and WebGL2 requirements.

## Test Plan

Add tests in two layers:

### Contract and Lifetime Tests

- duplicate begin/end frame
- use after release
- stale resource handles
- cross-renderer use
- disposal while bound
- nested framebuffer and viewport restoration
- nested scissor restoration
- framebuffer resize success/failure
- feedback-loop rejection
- invalid uniform and attribute layouts

### Pixel and Rendering Tests

- clear and clear color
- alpha blending
- premultiplied/additive blending
- texture upload for 1/2/3/4 channels
- odd-width and odd-height textures
- matrix and viewport transforms
- lines and triangles
- clipped rectangles
- nested clips
- simple framebuffer
- MRT or custom attachments where supported
- post-processing pass chain
- HiDPI/canvas resize

Tests should use pixel readback where supported and compare fixed tolerances,
not exact floating-point bytes from every browser driver.

## Build and Source Layout

Recommended additions:

```text
haxe-native/src/
  IRuntime.hx
  IWindow.hx
  IInput.hx
  IAudio.hx
  IRenderer.hx
  Renderer.hx
  web/
    BrowserRuntime.hx
    CanvasWindow.hx
    BrowserInput.hx
    WebAudio.hx
    WebGL2Renderer.hx

haxe-application/build/
  build-native.hxml
  build-web.hxml

haxe-native/docs/
  WebGL2-Port-Plan.md
```

Do not move browser implementations into `haxe-application` unless they are
application-specific. The `haxe-native` package should own renderer and runtime
abstractions plus browser/platform implementations.

The existing web build currently selects `haxe-native` and `Main`; the first
implementation step should verify that target with a minimum browser runtime
before porting all application features.

## Native-First Migration Rule

Implement the abstractions and WebGL2 backend incrementally:

1. Add an interface, but keep native implementation behind it.
2. Add browser implementation only for the smallest isolated surface.
3. Verify native and browser behavior.
4. Migrate the next surface.

Do not remove native APIs until no application code uses them and native
compatibility tests pass.

## Acceptance Criteria

The WebGL2 port is ready for application use when:

- browser startup does not require native SDL/OpenGL imports
- `IRenderer` is implemented and used for all shared 2D draws
- native and browser resources enforce owner/lifetime rules
- color, sprite, batch, GUI, and screen-pass flows work in a browser
- resize and HiDPI behavior are documented and tested
- context loss is handled deterministically
- browser and native tests cover the same core contract
- native build remains working
- raw GL/WebGL APIs are explicitly marked as advanced escape hatches

## Open Items Before Coding

The implementation should begin after these decisions are confirmed:

- interface naming and native class renaming
- whether `IRuntime` or an existing `Runtime` conditional implementation is
  preferred for Haxe source layout
- whether public resource handles are opaque IDs or interface objects
- WebGL2 shader reflection and uniform layout representation
- browser resource loader API and Promise behavior
- Web Audio API expectations
- supported browser context options and color-space behavior
- minimum browser set and context-loss testing process
