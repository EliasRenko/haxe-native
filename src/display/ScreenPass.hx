package display;

import Renderer;
import types.BlendFactors;
import types.DrawingMode;
import data.Vertices;
import data.Indices;
import data.Shader;

typedef ScreenPassTextureConfig = {
    final attachment:Int;
    final internalFormat:Int;
    final format:Int;
    final type:Int;
}

abstract class ScreenPass extends DisplayObject {

    public var framebufferId:Int = -1;
    public var width:Int;
    public var height:Int;
    public var label:String;
    private var __released:Bool = false;
    private var __sourceAttachment:Int;

	public function new(renderer:Renderer, width:Int, height:Int, textureConfigs:Array<ScreenPassTextureConfig>, useDepthRenderbuffer:Bool = false, label:String = "Screen Pass", ?sourceAttachment:Int) {
        this.width = width;
        this.height = height;
        this.label = label;
	    if (textureConfigs == null || textureConfigs.length == 0) {
	        throw "ScreenPass requires at least one texture attachment";
	    }
	    __sourceAttachment = sourceAttachment != null ? sourceAttachment : textureConfigs[0].attachment;
        var vertices = new Vertices([
            -1.0,  1.0,  0.0, 1.0,
            -1.0, -1.0,  0.0, 0.0,
             1.0, -1.0,  1.0, 0.0,
             1.0,  1.0,  1.0, 1.0
        ]);

        var indices = new Indices([0, 1, 2, 0, 2, 3]);
        super(renderer, vertices, indices);

        try {
            framebufferId = renderer.createFramebuffer(width, height, textureConfigs, useDepthRenderbuffer);
        } catch (error:Dynamic) {
            release(renderer);
            throw error;
        }
        refreshSourceTexture(renderer);

        mode = DrawingMode.TRIANGLES;

        __needsBufferUpdate = true;
        
        blending = {
            source: BlendFactors.SRC_ALPHA,
            destination: BlendFactors.ONE_MINUS_SRC_ALPHA
        };
    }

    private function assignShader():Shader {
        throw "ScreenPass requires a concrete screen shader";
	}

    public function bindFramebuffer(renderer:Renderer):Void {
        renderer.bindFramebuffer(framebufferId);
    }

    public function unbindFramebuffer(renderer:Renderer):Void {
        renderer.unbindFramebuffer(framebufferId);
    }

    public function resize(renderer:Renderer, width:Int, height:Int):Void {
        if (width <= 0 || height <= 0) {
            return;
        }

        renderer.resizeFramebuffer(framebufferId, width, height);
        this.width = width;
        this.height = height;
        refreshSourceTexture(renderer);
        onFramebufferResized(renderer);
    }

    public function refreshSourceTexture(renderer:Renderer):Void {
        if (__released) throw "Cannot refresh a released screen pass";
        shader.setUniform(
            "uScreenTexture",
            renderer.getFramebufferTexture(framebufferId, __sourceAttachment)
        );
    }

    @:noCompletion
    public function onFramebufferResized(renderer:Renderer):Void {
    }

    public function dispose(renderer:Renderer):Void {
        if (__released) return;
        if (framebufferId >= 0) {
            renderer.disposeFramebuffer(framebufferId);
            framebufferId = -1;
        }
    }

    override public function release(renderer:Renderer):Void {
        if (__released) return;
        dispose(renderer);
        __released = true;
        super.release(renderer);
    }

    override public function updateBuffers(renderer:Renderer):Void {
        super.updateBuffers(renderer);
	}

    public function render(renderer:Renderer):Void {
        updateBuffers(renderer);

        var programInfo = renderer.getProgramInfo(shader.programInfoIndex);
        renderer.submit(
            programInfo,
            shader,
            __bufferId,
            mode,
            indices.length,
            blending.source,
            blending.destination
        );
    }
}