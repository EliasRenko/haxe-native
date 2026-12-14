package backend.web;

import api.IRenderer;
import haxe.io.UInt8Array;
import js.lib.Uint8Array;
import js.html.webgl.WebGL2RenderingContext;
import js.html.webgl.RenderingContext;
import js.html.webgl.Program;
import js.html.webgl.Shader;
import math.Matrix;
import data.AttributeInfo;
import data.UniformInfo;
import data.Shader as ShaderData;
import data.TextureData;
import data.Vertices;
import data.Indices;
import types.AttributeFormat;
import types.UniformFormat;
import types.BlendFactors;
import types.BlendMode;
import types.DrawingMode;
import Framebuffer;

import js.html.webgl.Buffer;
import js.html.webgl.Renderbuffer;
import js.html.webgl.VertexArrayObject;
import js.html.webgl.UniformLocation;

private typedef ShaderDefinition = {
    final name:String;
    final vertexSource:String;
    final fragmentSource:String;
}

private class WebBuffers {
    public var vbo:Buffer;
    public var ebo:Buffer;
    public var vao:VertexArrayObject;
    public var programInfo:ProgramInfo;
    public var capacity:Int = 0;

    public function new(vbo:Buffer, ebo:Buffer, vao:VertexArrayObject, programInfo:ProgramInfo) {
        this.vbo = vbo;
        this.ebo = ebo;
        this.vao = vao;
        this.programInfo = programInfo;
    }
}

private class WebTextureResource {
    public var texture:js.html.webgl.Texture;

    public function new(texture:js.html.webgl.Texture) {
        this.texture = texture;
    }
}

private class WebFramebufferResource {
    public var framebuffer:js.html.webgl.Framebuffer;
    public var depthRenderbuffer:Renderbuffer;
    public var width:Int;
    public var height:Int;
    public var textureConfigs:Array<FramebufferTextureConfig>;
    public var textures:Array<FramebufferTextureAttachment>;

    public function new(width:Int, height:Int, textureConfigs:Array<FramebufferTextureConfig>) {
        this.width = width;
        this.height = height;
        this.textureConfigs = textureConfigs;
        this.textures = [];
    }
}

@:build(macros.ShaderRegistryMacro.build("shaders"))
class Renderer implements IRenderer {
    public var frameCount(get, never):Int;
    public var scissorEnabled(get, never):Bool;
    public var released(get, never):Bool;
    public var frameActive(get, never):Bool;
    public var matrix:Matrix = new Matrix();

    private var __runtime:Runtime;
    private var __context:WebGL2RenderingContext;
    private var __frameCount:Int = 0;
    private var __frameActive:Bool = false;
    private var __released:Bool = false;
    private var __scissorEnabled:Bool = false;
    private var __clearRed:Float = 0.1;
    private var __clearGreen:Float = 0.1;
    private var __clearBlue:Float = 0.15;
    private var __clearAlpha:Float = 1.0;
    private var __viewportWidth:Int = 0;
    private var __viewportHeight:Int = 0;
    private var __scissorX:Int = 0;
    private var __scissorY:Int = 0;
    private var __scissorWidth:Int = 0;
    private var __scissorHeight:Int = 0;
    private var __programInfos:Array<ProgramInfo> = [];
    private var __programs:Map<Int, Program> = new Map();
    private var __activeProgram:Null<Program>;
    private var __nextProgramId:Int = 1;
    private var __nextBufferId:Int = 1;
    private var __nextTextureId:Int = 1;
    private var __nextFramebufferId:Int = 1;
    private var __buffers:Map<Int, WebBuffers> = new Map();
    private var __textures:Map<Int, WebTextureResource> = new Map();
    private var __framebuffers:Map<Int, WebFramebufferResource> = new Map();
    private var __activeFramebufferId:Int = -1;
    private var __uniformLocations:Map<String, UniformLocation> = new Map();

    public function new(runtime:Runtime) {
        __runtime = runtime;
        if (runtime.context == null) throw "Cannot create a WebGL2 renderer before Runtime.init()";
        __context = runtime.context;
        var size = runtime.window.pixelSize;
        __viewportWidth = size.x;
        __viewportHeight = size.y;
        for (definition in definitions) {
            createProgramInfo(definition.name, definition.vertexSource, definition.fragmentSource);
        }
        setDepthTest(true);
        setDepthWrite(true);
        setBlendMode(true);
    }

    public function beginFrame():Void {
        if (__released) throw "Cannot begin a frame on a released Renderer";
        if (__frameActive) throw "Renderer frame is already active";
        __frameActive = true;
        __frameCount++;
        __activeProgram = null;
    }

    public function endFrame():Void {
        if (__released) throw "Cannot end a frame on a released Renderer";
        if (!__frameActive) throw "Cannot end a frame when no Renderer frame is active";
        __frameActive = false;
    }

    public function render():Void {
        beginFrame();
    }

    public function release():Void {
        if (__released) return;
        for (programInfo in __programInfos) {
            if (programInfo != null && !programInfo.released) disposeProgramInfo(programInfo);
        }
        for (bufferId in __buffers.keys()) deleteBuffers(bufferId);
        for (framebufferId in __framebuffers.keys()) disposeFramebuffer(framebufferId);
        for (textureId in __textures.keys()) {
            var resource = __textures.get(textureId);
            if (resource != null) __context.deleteTexture(resource.texture);
        }
        __programInfos = null;
        __activeProgram = null;
        __frameActive = false;
        __released = true;
    }

    public function clearScreen():Void {
        ensureUsable();
        __context.clearColor(__clearRed, __clearGreen, __clearBlue, __clearAlpha);
        __context.clear(RenderingContext.COLOR_BUFFER_BIT | RenderingContext.DEPTH_BUFFER_BIT);
    }

    public function setClearColor(red:Float, green:Float, blue:Float, alpha:Float = 1.0):Void {
        __clearRed = red;
        __clearGreen = green;
        __clearBlue = blue;
        __clearAlpha = alpha;
    }

    public function readPixels(x:Int, y:Int, width:Int, height:Int):UInt8Array {
        ensureUsable();
        var pixels = new js.lib.Uint8Array(width * height * 4);
        var glY = __viewportHeight - y - height;
        __context.readPixels(x, glY, width, height, RenderingContext.RGBA, RenderingContext.UNSIGNED_BYTE, pixels);
        return cast pixels;
    }

    public function setBlendFunction(source:Int, destination:Int):Void {
        ensureUsable();
        __context.blendFunc(source, destination);
    }

    public function setBlendMode(enabled:Bool):Void {
        ensureUsable();
        if (enabled) __context.enable(RenderingContext.BLEND);
        else __context.disable(RenderingContext.BLEND);
    }

    public function setBlendModeByType(mode:BlendMode):Void {
        switch (mode) {
            case BlendMode.None:
                setBlendMode(false);
            case BlendMode.Alpha:
                setBlendMode(true);
                setBlendFunction(RenderingContext.SRC_ALPHA, RenderingContext.ONE_MINUS_SRC_ALPHA);
            case BlendMode.Additive:
                setBlendMode(true);
                setBlendFunction(RenderingContext.SRC_ALPHA, RenderingContext.ONE);
            case BlendMode.Premultiplied:
                setBlendMode(true);
                setBlendFunction(RenderingContext.ONE, RenderingContext.ONE_MINUS_SRC_ALPHA);
        }
    }

    public function setDepthTest(enabled:Bool):Void {
        ensureUsable();
        if (enabled) __context.enable(RenderingContext.DEPTH_TEST);
        else __context.disable(RenderingContext.DEPTH_TEST);
    }

    public function setDepthWrite(enabled:Bool):Void {
        ensureUsable();
        __context.depthMask(enabled);
    }

    public function setViewport(x:Int, y:Int, width:Int, height:Int):Void {
        ensureUsable();
        __viewportWidth = width;
        __viewportHeight = height;
        __context.viewport(x, __viewportHeight - y - height, width, height);
    }

    public function resetViewport():Void {
        ensureUsable();
        var size = __runtime.window.pixelSize;
        __viewportWidth = size.x;
        __viewportHeight = size.y;
        __context.viewport(0, 0, size.x, size.y);
    }

    public function updateRenderTargetSize(width:Int, height:Int):Void {
        __viewportWidth = width;
        __viewportHeight = height;
    }

    public function setScissor(x:Int, y:Int, width:Int, height:Int):Void {
        ensureUsable();
        __scissorEnabled = true;
        __scissorX = x;
        __scissorY = y;
        __scissorWidth = width;
        __scissorHeight = height;
        __context.enable(RenderingContext.SCISSOR_TEST);
        __context.scissor(x, __viewportHeight - y - height, width, height);
    }

    public function disableScissor():Void {
        ensureUsable();
        __scissorEnabled = false;
        __context.disable(RenderingContext.SCISSOR_TEST);
    }

    public function createProgramInfo(name:String, vertexSource:String, fragmentSource:String):ProgramInfo {
        ensureUsable();
        var vertexShader = compileShader(RenderingContext.VERTEX_SHADER, vertexSource);
        var fragmentShader = compileShader(RenderingContext.FRAGMENT_SHADER, fragmentSource);
        var program = __context.createProgram();
        __context.attachShader(program, vertexShader);
        __context.attachShader(program, fragmentShader);
        __context.linkProgram(program);
        if (!__context.getProgramParameter(program, RenderingContext.LINK_STATUS)) {
            throw "Failed to link WebGL2 program '" + name + "': " + __context.getProgramInfoLog(program);
        }

        var id = __nextProgramId++;
        __programs.set(id, program);

        var attributeInfos:Array<AttributeInfo> = [];
        var vertexStride = 0;
        var attributeCount:Int = __context.getProgramParameter(program, RenderingContext.ACTIVE_ATTRIBUTES);
        for (i in 0...attributeCount) {
            var active = __context.getActiveAttrib(program, i);
            var location = __context.getAttribLocation(program, active.name);
            var format = AttributeFormat.fromGLType(active.type);
            var size = attributeFormatSize(format) * active.size;
            var offset = vertexStride;
            vertexStride += size * 4;
            attributeInfos.push({
                name: active.name,
                format: format,
                size: active.size,
                stride: vertexStride,
                offset: offset,
                location: location
            });
        }

        var uniformInfos:Array<UniformInfo> = [];
        var uniformCount:Int = __context.getProgramParameter(program, RenderingContext.ACTIVE_UNIFORMS);
        var samplers:Array<UniformInfo> = [];
        for (i in 0...uniformCount) {
            var active = __context.getActiveUniform(program, i);
            var name = active.name;
            if (StringTools.endsWith(name, "[0]")) name = name.substr(0, name.length - 3);
            var format = UniformFormat.fromGLType(active.type);
            if (format == UniformFormat.Unsupported) throw "Unsupported uniform type " + active.type + " for '" + name + "'";
            if (active.size > 1) throw "Uniform arrays are not yet supported: '" + name + "'";
            var location = __context.getUniformLocation(program, name);
            var isSampler = format == UniformFormat.Sampler2D || format == UniformFormat.SamplerCube;
            var uniform:UniformInfo = {
                name: name,
                format: format,
                setter: isSampler ? null : createUniformSetter(format, location),
                location: i,
                textureUnit: -1
            };
            setUniformAt(uniformInfos, ShaderData.getUniformId(canonicalUniformName(name)), uniform);
            __uniformLocations.set(id + "|" + name, location);
            if (isSampler) samplers.push(uniform);
        }

        if (fragmentSource != null && samplers.length > 1) {
            samplers.sort(function(a, b) {
                var posA = fragmentSource.indexOf(a.name);
                var posB = fragmentSource.indexOf(b.name);
                if (posA < 0) posA = 0x7fffffff;
                if (posB < 0) posB = 0x7fffffff;
                return posA - posB;
            });
        }
        for (i in 0...samplers.length) {
            var sampler = samplers[i];
            sampler.textureUnit = i;
            if (sampler.location == null || sampler.location < 0) throw "Sampler uniform '" + sampler.name + "' has no WebGL location";
            var location = __uniformLocations.get(id + "|" + sampler.name);
            if (location == null) throw "Sampler uniform '" + sampler.name + "' has no WebGL location";
            sampler.setter = createUniformSetter(sampler.format, location, i);
        }

        __context.useProgram(program);
        for (sampler in samplers) {
            var location = __uniformLocations.get(id + "|" + sampler.name);
            if (location != null) __context.uniform1i(location, sampler.textureUnit);
        }
        __context.useProgram(null);

        var programInfo = new ProgramInfo(name, id, -1, attributeInfos, uniformInfos, vertexStride, this);
        __programInfos.push(programInfo);
        __context.deleteShader(vertexShader);
        __context.deleteShader(fragmentShader);
        return programInfo;
    }

    public function disposeProgramInfo(programInfo:ProgramInfo):Void {
        if (programInfo == null || programInfo.released) return;
        var program = __programs.get(programInfo.program);
        if (program != null) __context.deleteProgram(program);
        __programs.remove(programInfo.program);
        programInfo.markReleased();
    }

    public function useProgram(programInfo:ProgramInfo):Void {
        ensureUsable();
        if (programInfo == null || programInfo.released) throw "Cannot use a null or released ProgramInfo";
        var program = __programs.get(programInfo.program);
        if (program == null) throw "ProgramInfo does not belong to this WebGL2 renderer";
        __context.useProgram(program);
        __activeProgram = program;
    }

    public function getProgramInfo(index:Int):ProgramInfo {
        if (index < 0 || index >= __programInfos.length) throw "ProgramInfo index is out of range";
        return __programInfos[index];
    }

    public function renderUniforms(programInfo:ProgramInfo, shader:Null<ShaderData>):Void {
        if (shader == null) return;
        var program = __programs.get(programInfo.program);
        if (program == null) throw "ProgramInfo does not belong to this WebGL2 renderer";
        for (uniform in shader.getUniforms()) {
            var uniformInfo = programInfo.uniformInfos[uniform.nameId];
            if (uniformInfo == null) continue;
            if (uniformInfo.setter == null) throw "Uniform setter is missing for program uniform '" + uniformInfo.name + "'";
            uniformInfo.setter(uniform.value);
        }
    }
    public function drawElements(mode:Int, count:Int):Void {
        ensureUsable();
        __context.drawElements(mode, count, RenderingContext.UNSIGNED_INT, 0);
    }
    public function drawArrays(mode:Int, first:Int, count:Int):Void {
        ensureUsable();
        __context.drawArrays(mode, first, count);
    }
    public function submit(programInfo:ProgramInfo, shader:ShaderData, bufferId:Int, mode:DrawingMode, count:Int, source:BlendFactors, destination:BlendFactors, indexed:Bool = true, first:Int = 0):Void {
        ensureUsable();
        if (programInfo == null || programInfo.released) throw "Cannot submit with a released ProgramInfo";
        if (shader == null) throw "Cannot submit without a Shader";
        if (count <= 0) throw "Draw count must be positive";
        if (first < 0) throw "Draw first vertex must not be negative";
        useProgram(programInfo);
        bindBuffers(bufferId, programInfo.vertexStride);
        setBlendFunction(source, destination);
        renderUniforms(programInfo, shader);
        if (indexed) {
            var buffer = __buffers.get(bufferId);
            if (buffer == null || buffer.ebo == null) throw "Indexed buffer submission requires an index buffer";
            drawElements(mode, count);
        } else {
            drawArrays(mode, first, count);
        }
    }

    public function bindBuffers(bufferId:Int, stride:Int):Void {
        ensureUsable();
        var buffer = __buffers.get(bufferId);
        if (buffer == null) throw "Buffers not found for bufferId: " + bufferId;
        __context.bindVertexArray(buffer.vao);
        __context.bindBuffer(RenderingContext.ARRAY_BUFFER, buffer.vbo);
        __context.bindBuffer(RenderingContext.ELEMENT_ARRAY_BUFFER, buffer.ebo);
    }
    public function createBuffers(programInfoIndex:Int):Int {
        ensureUsable();
        if (programInfoIndex < 0 || programInfoIndex >= __programInfos.length) throw "ProgramInfo index out of range";
        var programInfo = __programInfos[programInfoIndex];
        var vbo = __context.createBuffer();
        var ebo = __context.createBuffer();
        var vao = __context.createVertexArray();
        if (vbo == null || ebo == null || vao == null) throw "Failed to allocate WebGL2 buffers";

        __context.bindVertexArray(vao);
        __context.bindBuffer(RenderingContext.ARRAY_BUFFER, vbo);

        var offset = 0;
        for (attribute in programInfo.attributeInfos) {
            if (attribute.location < 0) continue;
            var componentCount = attributeFormatSize(attribute.format);
            var glType = attributeFormatGLType(attribute.format);
            __context.enableVertexAttribArray(attribute.location);
            if (attribute.format == AttributeFormat.Int || attribute.format == AttributeFormat.UnsignedInt
                || attribute.format == AttributeFormat.Byte || attribute.format == AttributeFormat.UnsignedByte
                || attribute.format == AttributeFormat.Short || attribute.format == AttributeFormat.UnsignedShort) {
                __context.vertexAttribIPointer(attribute.location, componentCount, glType, programInfo.vertexStride, offset);
            } else {
                __context.vertexAttribPointer(attribute.location, componentCount, glType, false, programInfo.vertexStride, offset);
            }
            offset += componentCount * 4;
        }
        __context.bindBuffer(RenderingContext.ELEMENT_ARRAY_BUFFER, ebo);
        __context.bindVertexArray(null);
        __context.bindBuffer(RenderingContext.ARRAY_BUFFER, null);
        __context.bindBuffer(RenderingContext.ELEMENT_ARRAY_BUFFER, null);

        var id = __nextBufferId++;
        __buffers.set(id, new WebBuffers(vbo, ebo, vao, programInfo));
        return id;
    }
    public function uploadData(bufferId:Int, vertices:Vertices, indices:Indices):Void {
        ensureUsable();
        uploadBufferData(bufferId, vertices, indices, RenderingContext.DYNAMIC_DRAW);
    }
    public function uploadStreamingData(bufferId:Int, vertices:Vertices, indices:Indices, capacity:Int):Void {
        ensureUsable();
        if (capacity <= 0) throw "Streaming buffer size must be positive";
        var vertexBytes = vertices == null ? 0 : vertices.length * 4;
        var indexBytes = indices == null ? 0 : indices.length * 4;
        if (vertexBytes > capacity || indexBytes > capacity) throw "Streaming data exceeds reserved buffer capacity";
        uploadBufferData(bufferId, vertices, indices, RenderingContext.STREAM_DRAW);
    }
    public function orphanAndUploadData(bufferId:Int, vertices:Vertices, indices:Indices, maxBufferSize:Int):Void {
        uploadStreamingData(bufferId, vertices, indices, maxBufferSize);
    }
    public function deleteBuffers(bufferId:Int):Void {
        var buffer = __buffers.get(bufferId);
        if (buffer == null) return;
        __context.deleteBuffer(buffer.vbo);
        __context.deleteBuffer(buffer.ebo);
        __context.deleteVertexArray(buffer.vao);
        __buffers.remove(bufferId);
    }

    public function uploadTexture(textureData:TextureData):Texture {
        ensureUsable();
        if (textureData == null) throw "Cannot upload null texture data";
        if (!textureData.allocated || textureData.bytes == null) throw "Cannot upload disposed or unallocated texture data";
        if (textureData.width <= 0 || textureData.height <= 0) throw "Texture dimensions must be positive";
        if (textureData.bytesPerPixel < 1 || textureData.bytesPerPixel > 4) throw "Unsupported texture format";
        var expected = textureData.width * textureData.height * textureData.bytesPerPixel;
        if (textureData.bytes.length != expected) throw "Texture byte length mismatch";

        var glTexture = __context.createTexture();
        if (glTexture == null) throw "Failed to allocate WebGL2 texture";
        __context.bindTexture(RenderingContext.TEXTURE_2D, glTexture);
        __context.texParameteri(RenderingContext.TEXTURE_2D, RenderingContext.TEXTURE_WRAP_S, RenderingContext.CLAMP_TO_EDGE);
        __context.texParameteri(RenderingContext.TEXTURE_2D, RenderingContext.TEXTURE_WRAP_T, RenderingContext.CLAMP_TO_EDGE);
        __context.texParameteri(RenderingContext.TEXTURE_2D, RenderingContext.TEXTURE_MIN_FILTER, RenderingContext.NEAREST);
        __context.texParameteri(RenderingContext.TEXTURE_2D, RenderingContext.TEXTURE_MAG_FILTER, RenderingContext.NEAREST);

        var format = switch (textureData.bytesPerPixel) {
            case 1: WebGL2RenderingContext.RED;
            case 2: WebGL2RenderingContext.RG;
            case 3: RenderingContext.RGB;
            default: RenderingContext.RGBA;
        };
        var pixels = new js.lib.Uint8Array(expected);
        for (i in 0...expected) pixels[i] = textureData.bytes[i];
        var rowBytes = textureData.width * textureData.bytesPerPixel;
        __context.pixelStorei(RenderingContext.UNPACK_ALIGNMENT, rowBytes % 4 == 0 ? 4 : 1);
        __context.texImage2D(RenderingContext.TEXTURE_2D, 0, format, textureData.width, textureData.height, 0, format, RenderingContext.UNSIGNED_BYTE, pixels, 0);
        __context.pixelStorei(RenderingContext.UNPACK_ALIGNMENT, 4);
        __context.bindTexture(RenderingContext.TEXTURE_2D, null);

        var id = __nextTextureId++;
        __textures.set(id, new WebTextureResource(glTexture));
        var texture:Texture = {
            id: id,
            width: textureData.width,
            height: textureData.height,
            bpp: textureData.bytesPerPixel,
            target: RenderingContext.TEXTURE_2D,
            src: textureData.src,
            disposed: false,
            owner: this
        };
        return texture;
    }
    public function createRenderTargetTexture(width:Int, height:Int, internalFormat:Int, format:Int, type:Int):Texture {
        ensureUsable();
        if (width <= 0 || height <= 0) throw "Render-target texture dimensions must be positive";
        var glTexture = __context.createTexture();
        if (glTexture == null) throw "Failed to allocate render-target texture";
        __context.bindTexture(RenderingContext.TEXTURE_2D, glTexture);
        __context.texParameteri(RenderingContext.TEXTURE_2D, RenderingContext.TEXTURE_WRAP_S, RenderingContext.CLAMP_TO_EDGE);
        __context.texParameteri(RenderingContext.TEXTURE_2D, RenderingContext.TEXTURE_WRAP_T, RenderingContext.CLAMP_TO_EDGE);
        __context.texParameteri(RenderingContext.TEXTURE_2D, RenderingContext.TEXTURE_MIN_FILTER, RenderingContext.LINEAR);
        __context.texParameteri(RenderingContext.TEXTURE_2D, RenderingContext.TEXTURE_MAG_FILTER, RenderingContext.LINEAR);
        var bpp = format == RenderingContext.RGBA ? 4 : format == RenderingContext.RGB ? 3 : format == WebGL2RenderingContext.RG ? 2 : 1;
        var pixels = new js.lib.Uint8Array(width * height * bpp);
        __context.texImage2D(RenderingContext.TEXTURE_2D, 0, internalFormat, width, height, 0, format, type, pixels, 0);
        __context.bindTexture(RenderingContext.TEXTURE_2D, null);

        var id = __nextTextureId++;
        __textures.set(id, new WebTextureResource(glTexture));
        return {
            id: id,
            width: width,
            height: height,
            bpp: format == RenderingContext.RGBA ? 4 : format == RenderingContext.RGB ? 3 : format == WebGL2RenderingContext.RG ? 2 : 1,
            target: RenderingContext.TEXTURE_2D,
            src: "",
            disposed: false,
            owner: this
        };
    }
    public function disposeTexture(texture:Texture):Void {
        if (texture == null || texture.disposed == true) return;
        if (texture.owner != null && texture.owner != this) throw "Cannot dispose a texture owned by another Renderer";
        var resource = __textures.get(texture.id);
        if (resource != null) {
            __context.deleteTexture(resource.texture);
            __textures.remove(texture.id);
        }
        texture.disposed = true;
        texture.id = 0;
    }

    public function createFramebuffer(width:Int, height:Int, textureConfigs:Array<FramebufferTextureConfig>, useDepthRenderbuffer:Bool = false):Int {
        ensureUsable();
        if (width <= 0 || height <= 0) throw "Framebuffer dimensions must be positive";
        if (textureConfigs == null) throw "Framebuffer texture configurations cannot be null";
        if (textureConfigs.length == 0 && !useDepthRenderbuffer) throw "Framebuffer requires at least one attachment";

        var framebuffer = __context.createFramebuffer();
        if (framebuffer == null) throw "Failed to create WebGL2 framebuffer";
        var resource = new WebFramebufferResource(width, height, textureConfigs.copy());
        resource.framebuffer = framebuffer;
        __context.bindFramebuffer(RenderingContext.FRAMEBUFFER, framebuffer);

        try {
            for (i in 0...textureConfigs.length) {
                var config = textureConfigs[i];
                var glTexture = __context.createTexture();
                __context.bindTexture(RenderingContext.TEXTURE_2D, glTexture);
                __context.texParameteri(RenderingContext.TEXTURE_2D, RenderingContext.TEXTURE_MIN_FILTER, RenderingContext.LINEAR);
                __context.texParameteri(RenderingContext.TEXTURE_2D, RenderingContext.TEXTURE_MAG_FILTER, RenderingContext.LINEAR);
                __context.texParameteri(RenderingContext.TEXTURE_2D, RenderingContext.TEXTURE_WRAP_S, RenderingContext.CLAMP_TO_EDGE);
                __context.texParameteri(RenderingContext.TEXTURE_2D, RenderingContext.TEXTURE_WRAP_T, RenderingContext.CLAMP_TO_EDGE);
                var bpp = config.format == RenderingContext.RGBA ? 4 : config.format == RenderingContext.RGB ? 3 : config.format == WebGL2RenderingContext.RG ? 2 : 1;
                var pixels:js.lib.ArrayBufferView;
                if (config.type == RenderingContext.UNSIGNED_INT) {
                    pixels = new js.lib.Uint32Array(width * height);
                } else {
                    pixels = new js.lib.Uint8Array(width * height * bpp);
                }
                __context.texImage2D(RenderingContext.TEXTURE_2D, 0, config.internalFormat, width, height, 0, config.format, config.type, pixels, 0);
                __context.framebufferTexture2D(RenderingContext.FRAMEBUFFER, config.attachment, RenderingContext.TEXTURE_2D, glTexture, 0);

                var textureId = __nextTextureId++;
                __textures.set(textureId, new WebTextureResource(glTexture));
                resource.textures.push({
                    attachment: config.attachment,
                    texture: {
                        id: textureId,
                        width: width,
                        height: height,
                        bpp: config.format == RenderingContext.RGBA ? 4 : config.format == RenderingContext.RGB ? 3 : 1,
                        target: RenderingContext.TEXTURE_2D,
                        src: "",
                        disposed: false,
                        owner: this
                    }
                });
            }

            if (useDepthRenderbuffer) {
                resource.depthRenderbuffer = __context.createRenderbuffer();
                __context.bindRenderbuffer(RenderingContext.RENDERBUFFER, resource.depthRenderbuffer);
                __context.renderbufferStorage(RenderingContext.RENDERBUFFER, RenderingContext.DEPTH_COMPONENT16, width, height);
                __context.framebufferRenderbuffer(RenderingContext.FRAMEBUFFER, RenderingContext.DEPTH_ATTACHMENT, RenderingContext.RENDERBUFFER, resource.depthRenderbuffer);
            }

            var status = __context.checkFramebufferStatus(RenderingContext.FRAMEBUFFER);
            if (status != RenderingContext.FRAMEBUFFER_COMPLETE) throw "Framebuffer is incomplete: " + status;
        } catch (error:Dynamic) {
            __context.bindFramebuffer(RenderingContext.FRAMEBUFFER, null);
            __context.deleteFramebuffer(framebuffer);
            throw error;
        }
        __context.bindFramebuffer(RenderingContext.FRAMEBUFFER, null);

        var id = __nextFramebufferId++;
        __framebuffers.set(id, resource);
        return id;
    }
    public function createColorFramebuffer(width:Int, height:Int, useDepthRenderbuffer:Bool = false):Int {
        return createFramebuffer(width, height, [{
            attachment: RenderingContext.COLOR_ATTACHMENT0,
            internalFormat: WebGL2RenderingContext.RGBA8,
            format: RenderingContext.RGBA,
            type: RenderingContext.UNSIGNED_BYTE
        }], useDepthRenderbuffer);
    }
    public function getFramebufferTexture(frameBufferId:Int, attachment:Int):Texture {
        var resource = __framebuffers.get(frameBufferId);
        if (resource == null) throw "Framebuffer not found: " + frameBufferId;
        for (texture in resource.textures) if (texture.attachment == attachment) return texture.texture;
        throw "Framebuffer " + frameBufferId + " has no texture at attachment " + attachment;
    }
    public function resizeFramebuffer(frameBufferId:Int, width:Int, height:Int):Void {
        if (width <= 0 || height <= 0) throw "Framebuffer dimensions must be positive";
        var resource = __framebuffers.get(frameBufferId);
        if (resource == null) throw "Framebuffer not found: " + frameBufferId;
        if (__activeFramebufferId == frameBufferId) throw "Cannot resize a bound framebuffer";
        for (texture in resource.textures) {
            var textureResource = __textures.get(texture.texture.id);
            if (textureResource != null) __context.deleteTexture(textureResource.texture);
            __textures.remove(texture.texture.id);
        }
        if (resource.depthRenderbuffer != null) __context.deleteRenderbuffer(resource.depthRenderbuffer);
        __context.deleteFramebuffer(resource.framebuffer);
        __framebuffers.remove(frameBufferId);
        var replacementId = createFramebuffer(width, height, resource.textureConfigs, resource.depthRenderbuffer != null);
        if (replacementId != frameBufferId) {
            var replacement = __framebuffers.get(replacementId);
            __framebuffers.remove(replacementId);
            __framebuffers.set(frameBufferId, replacement);
        }
    }
    public function bindFramebuffer(frameBufferId:Int):Void {
        ensureUsable();
        var resource = __framebuffers.get(frameBufferId);
        if (resource == null) throw "Framebuffer not found: " + frameBufferId;
        __context.bindFramebuffer(RenderingContext.FRAMEBUFFER, resource.framebuffer);
        __activeFramebufferId = frameBufferId;
        __viewportWidth = resource.width;
        __viewportHeight = resource.height;
        __context.viewport(0, 0, resource.width, resource.height);
    }
    public function unbindFramebuffer(frameBufferId:Int):Void {
        ensureUsable();
        __context.bindFramebuffer(RenderingContext.FRAMEBUFFER, null);
        __activeFramebufferId = -1;
        resetViewport();
    }
    public function withFramebuffer(frameBufferId:Int, draw:Void->Void):Void {
        if (draw == null) throw "Framebuffer draw callback cannot be null";
        var previous = __activeFramebufferId;
        bindFramebuffer(frameBufferId);
        try {
            draw();
        } catch (error:Dynamic) {
            unbindFramebuffer(frameBufferId);
            throw error;
        }
        unbindFramebuffer(frameBufferId);
        if (previous >= 0) bindFramebuffer(previous);
    }
    public function disposeFramebuffer(frameBufferId:Int):Void {
        var resource = __framebuffers.get(frameBufferId);
        if (resource == null) return;
        if (__activeFramebufferId == frameBufferId) throw "Cannot dispose a bound framebuffer";
        for (texture in resource.textures) {
            var textureResource = __textures.get(texture.texture.id);
            if (textureResource != null) __context.deleteTexture(textureResource.texture);
            __textures.remove(texture.texture.id);
            texture.texture.disposed = true;
            texture.texture.id = 0;
        }
        if (resource.depthRenderbuffer != null) __context.deleteRenderbuffer(resource.depthRenderbuffer);
        __context.deleteFramebuffer(resource.framebuffer);
        __framebuffers.remove(frameBufferId);
    }

    private function uploadBufferData(bufferId:Int, vertices:Vertices, indices:Indices, usage:Int):Void {
        var buffer = __buffers.get(bufferId);
        if (buffer == null) throw "Buffers not found for bufferId: " + bufferId;
        if (vertices == null) throw "Cannot upload null vertex data";
        if (indices == null) throw "Cannot upload null index data";

        __context.bindVertexArray(buffer.vao);
        __context.bindBuffer(RenderingContext.ARRAY_BUFFER, buffer.vbo);
        var vertexData = new js.lib.Float32Array(vertices.length);
        for (i in 0...vertices.length) vertexData[i] = vertices[i];
        __context.bufferData(RenderingContext.ARRAY_BUFFER, vertexData, usage);

        if (indices.length > 0) {
            __context.bindBuffer(RenderingContext.ELEMENT_ARRAY_BUFFER, buffer.ebo);
            var indexData = new js.lib.Uint32Array(indices.length);
            for (i in 0...indices.length) indexData[i] = indices[i];
            __context.bufferData(RenderingContext.ELEMENT_ARRAY_BUFFER, indexData, usage);
        }
        __context.bindVertexArray(null);
        __context.bindBuffer(RenderingContext.ARRAY_BUFFER, null);
        __context.bindBuffer(RenderingContext.ELEMENT_ARRAY_BUFFER, null);
    }

    private function attributeFormatGLType(format:AttributeFormat):Int {
        switch (format) {
            case AttributeFormat.Float, AttributeFormat.Vec2, AttributeFormat.Vec3, AttributeFormat.Vec4:
                return RenderingContext.FLOAT;
            case AttributeFormat.Int:
                return RenderingContext.INT;
            case AttributeFormat.UnsignedInt:
                return RenderingContext.UNSIGNED_INT;
            case AttributeFormat.Byte:
                return RenderingContext.BYTE;
            case AttributeFormat.UnsignedByte:
                return RenderingContext.UNSIGNED_BYTE;
            case AttributeFormat.Short:
                return RenderingContext.SHORT;
            case AttributeFormat.UnsignedShort:
                return RenderingContext.UNSIGNED_SHORT;
            default:
                return RenderingContext.FLOAT;
        }
    }

    private function setUniformAt(uniforms:Array<UniformInfo>, index:Int, uniform:UniformInfo):Void {
        while (uniforms.length <= index) uniforms.push(cast null);
        uniforms[index] = uniform;
    }

    private function canonicalUniformName(name:String):String {
        return StringTools.endsWith(name, "[0]") ? name.substr(0, name.length - 3) : name;
    }

    private function createUniformSetter(format:UniformFormat, location:UniformLocation, ?textureUnit:Int):Dynamic {
        switch (format) {
            case UniformFormat.Float:
                return function(value:Float):Void __context.uniform1f(location, value);
            case UniformFormat.Vec2:
                return function(value:Array<Float>):Void {
                    if (value == null || value.length != 2) throw "Float Vec2 uniform requires exactly 2 values";
                    __context.uniform2f(location, value[0], value[1]);
                };
            case UniformFormat.Vec3:
                return function(value:Array<Float>):Void {
                    if (value == null || value.length != 3) throw "Float Vec3 uniform requires exactly 3 values";
                    __context.uniform3f(location, value[0], value[1], value[2]);
                };
            case UniformFormat.Vec4:
                return function(value:Array<Float>):Void {
                    if (value == null || value.length != 4) throw "Float Vec4 uniform requires exactly 4 values";
                    __context.uniform4f(location, value[0], value[1], value[2], value[3]);
                };
            case UniformFormat.Mat2:
                return function(value:Array<Float>):Void {
                    if (value == null || value.length != 4) throw "Float Mat2 uniform requires exactly 4 values";
                    __context.uniformMatrix2fv(location, false, js.lib.Float32Array.from(value));
                };
            case UniformFormat.Mat3:
                return function(value:Array<Float>):Void {
                    if (value == null || value.length != 9) throw "Float Mat3 uniform requires exactly 9 values";
                    __context.uniformMatrix3fv(location, false, js.lib.Float32Array.from(value));
                };
            case UniformFormat.Mat4:
                return function(value:Array<Float>):Void {
                    if (value == null || value.length != 16) throw "Float Mat4 uniform requires exactly 16 values";
                    __context.uniformMatrix4fv(location, false, js.lib.Float32Array.from(value));
                };
            case UniformFormat.Int:
                return function(value:Int):Void __context.uniform1i(location, value);
            case UniformFormat.IntVec2:
                return function(value:Array<Int>):Void {
                    if (value == null || value.length != 2) throw "Int Vec2 uniform requires exactly 2 values";
                    __context.uniform2i(location, value[0], value[1]);
                };
            case UniformFormat.IntVec3:
                return function(value:Array<Int>):Void {
                    if (value == null || value.length != 3) throw "Int Vec3 uniform requires exactly 3 values";
                    __context.uniform3i(location, value[0], value[1], value[2]);
                };
            case UniformFormat.IntVec4:
                return function(value:Array<Int>):Void {
                    if (value == null || value.length != 4) throw "Int Vec4 uniform requires exactly 4 values";
                    __context.uniform4i(location, value[0], value[1], value[2], value[3]);
                };
            case UniformFormat.Bool:
                return function(value:Bool):Void __context.uniform1i(location, value ? 1 : 0);
            case UniformFormat.BoolVec2:
                return function(value:Array<Bool>):Void {
                    if (value == null || value.length != 2) throw "Bool Vec2 uniform requires exactly 2 values";
                    __context.uniform2i(location, value[0] ? 1 : 0, value[1] ? 1 : 0);
                };
            case UniformFormat.BoolVec3:
                return function(value:Array<Bool>):Void {
                    if (value == null || value.length != 3) throw "Bool Vec3 uniform requires exactly 3 values";
                    __context.uniform3i(location, value[0] ? 1 : 0, value[1] ? 1 : 0, value[2] ? 1 : 0);
                };
            case UniformFormat.BoolVec4:
                return function(value:Array<Bool>):Void {
                    if (value == null || value.length != 4) throw "Bool Vec4 uniform requires exactly 4 values";
                    __context.uniform4i(location, value[0] ? 1 : 0, value[1] ? 1 : 0, value[2] ? 1 : 0, value[3] ? 1 : 0);
                };
            case UniformFormat.Sampler2D, UniformFormat.SamplerCube:
                if (textureUnit == null) throw "Sampler uniform requires a texture unit";
                return samplerSetter(location, textureUnit);
            default:
                throw "Unsupported uniform format";
        }
    }

    private function samplerSetter(location:UniformLocation, textureUnit:Int):Texture->Void {
        return function(texture:Texture):Void {
            bindTextureUniform(textureUnit, texture);
            __context.uniform1i(location, textureUnit);
        };
    }

    private function bindTextureUniform(textureUnit:Int, texture:Texture):Void {
        if (texture == null) throw "Texture uniform has no texture value";
        if (__released) throw "Cannot bind textures on a released Renderer";
        if (texture.disposed == true || texture.id <= 0) throw "Cannot bind a disposed Texture";
        if (texture.owner != null && texture.owner != this) throw "Cannot use a texture owned by another Renderer";
        var resource = __textures.get(texture.id);
        if (resource == null) throw "Texture uniform does not belong to this WebGL2 renderer";
        __context.activeTexture(RenderingContext.TEXTURE0 + textureUnit);
        __context.bindTexture(texture.target, resource.texture);
    }

    private function compileShader(type:Int, source:String):Shader {
        var shader = __context.createShader(type);
        __context.shaderSource(shader, source);
        __context.compileShader(shader);
        if (!__context.getShaderParameter(shader, RenderingContext.COMPILE_STATUS)) {
            var log = __context.getShaderInfoLog(shader);
            __context.deleteShader(shader);
            throw "Failed to compile WebGL2 shader: " + log;
        }
        return shader;
    }

    private function attributeFormatSize(format:AttributeFormat):Int {
        switch (format) {
            case AttributeFormat.Vec2: return 2;
            case AttributeFormat.Vec3: return 3;
            case AttributeFormat.Vec4: return 4;
            default: return 1;
        }
    }

    private function ensureUsable():Void {
        if (__released) throw "Cannot use a released Renderer";
    }

    private function get_frameCount():Int return __frameCount;
    private function get_scissorEnabled():Bool return __scissorEnabled;
    private function get_released():Bool return __released;
    private function get_frameActive():Bool return __frameActive;
}
