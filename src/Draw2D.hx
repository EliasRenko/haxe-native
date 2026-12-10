package;

import data.Indices;
import data.Vertices;
import math.Matrix;
import shaders.ColoredShader;
import shaders.SpriteShader;
import types.BlendMode;
import types.BlendFactors;

typedef Draw2DOptions = {
    ?color:Array<Float>,
    ?tint:Array<Float>,
    ?opacity:Float,
    ?blend:BlendMode,
    ?source:Int,
    ?destination:Int
}

class Draw2D {
    private var __renderer:Renderer;
    private var __colorShader:ColoredShader;
    private var __colorBufferId:Int = -1;
    private var __spriteShader:SpriteShader;
    private var __spriteBufferId:Int = -1;
    private var __opacity:Float = 1.0;
    private var __opacityStack:Array<Float> = [];
    private var __lineVertices:Vertices = new Vertices([]);
    private var __lineVertexCount:Int = 0;
    private var __lineBlend:{source:Int, destination:Int} = {
        source: GL.SRC_ALPHA,
        destination: GL.ONE_MINUS_SRC_ALPHA
    };

    public function new(renderer:Renderer) {
        __renderer = renderer;
    }

    public function release():Void {
        if (__colorBufferId >= 0) {
            __renderer.deleteBuffers(__colorBufferId);
            __colorBufferId = -1;
        }
        if (__spriteBufferId >= 0) {
            __renderer.deleteBuffers(__spriteBufferId);
            __spriteBufferId = -1;
        }
        __opacityStack = [];
        __opacity = 1.0;
        __lineVertices.dispose();
        __lineVertexCount = 0;
    }

    private function ensureColorResources():Void {
        if (__colorBufferId >= 0) return;
        if (__colorShader == null) __colorShader = new ColoredShader();
        __colorBufferId = __renderer.createBuffers(__colorShader.programInfoIndex);
    }

    private function ensureSpriteResources():Void {
        if (__spriteBufferId >= 0) return;
        if (__spriteShader == null) __spriteShader = new SpriteShader();
        __spriteBufferId = __renderer.createBuffers(__spriteShader.programInfoIndex);
    }

    private function getColor(options:Null<Draw2DOptions>):Array<Float> {
        var color = options != null && options.color != null
            ? options.color
            : [1.0, 1.0, 1.0, 1.0];
        if (color.length != 4) throw "2D draw color must contain RGBA values";
        for (component in color) {
            if (component < 0.0 || component > 1.0) {
                throw "2D draw color components must be between 0 and 1";
            }
        }
        if (options != null && options.opacity != null) {
            if (options.opacity < 0.0 || options.opacity > 1.0) {
                throw "2D draw opacity must be between 0 and 1";
            }
            color = [color[0], color[1], color[2], color[3] * options.opacity];
        }
        color = [color[0], color[1], color[2], color[3] * __opacity];
        return color;
    }

    private function getBlend(options:Null<Draw2DOptions>):{source:Int, destination:Int} {
        var source:Int;
        var destination:Int;
        if (options != null && options.blend != null) {
            switch (options.blend) {
                case None:
                    source = GL.ONE;
                    destination = BlendFactors.ZERO;
                case Alpha:
                    source = GL.SRC_ALPHA;
                    destination = GL.ONE_MINUS_SRC_ALPHA;
                case Additive:
                    source = GL.SRC_ALPHA;
                    destination = GL.ONE;
                case Premultiplied:
                    source = GL.ONE;
                    destination = GL.ONE_MINUS_SRC_ALPHA;
                default:
                    throw "Unsupported Draw2D blend mode";
            }
        } else {
            source = GL.SRC_ALPHA;
            destination = GL.ONE_MINUS_SRC_ALPHA;
        }
        if (options != null && options.source != null) source = options.source;
        if (options != null && options.destination != null) destination = options.destination;
        return {
            source: source,
            destination: destination
        };
    }

    public function setOpacity(opacity:Float):Void {
        if (opacity < 0.0 || opacity > 1.0) throw "2D draw opacity must be between 0 and 1";
        __opacity = opacity;
    }

    public function pushOpacity(opacity:Float):Void {
        if (opacity < 0.0 || opacity > 1.0) throw "2D draw opacity must be between 0 and 1";
        __opacityStack.push(__opacity);
        __opacity = opacity;
    }

    public function popOpacity():Bool {
        if (__opacityStack.length == 0) return false;
        __opacity = __opacityStack.pop();
        return true;
    }

    public function withOpacity(opacity:Float, draw:Void->Void):Void {
        if (draw == null) throw "Opacity draw action cannot be null";
        pushOpacity(opacity);
        try {
            draw();
        } catch (error:Dynamic) {
            popOpacity();
            throw error;
        }
        popOpacity();
    }

    public function rect(x:Float, y:Float, width:Float, height:Float, ?options:Draw2DOptions):Void {
        if (__renderer.released) throw "Cannot draw on a released Renderer";
        if (width < 0 || height < 0) throw "Rectangle dimensions cannot be negative";
        line(x, y, x + width, y, options);
        line(x + width, y, x + width, y + height, options);
        line(x + width, y + height, x, y + height, options);
        line(x, y + height, x, y, options);
    }

    public function rectangle(x:Float, y:Float, width:Float, height:Float, ?options:Draw2DOptions):Void {
        rect(x, y, width, height, options);
    }

    public function line(x1:Float, y1:Float, x2:Float, y2:Float, ?options:Draw2DOptions):Void {
        if (__renderer.released) throw "Cannot draw on a released Renderer";
        var color = getColor(options);
        var blend = getBlend(options);
        if (__lineVertexCount > 0
            && (blend.source != __lineBlend.source
                || blend.destination != __lineBlend.destination)) {
            flush();
        }
        __lineBlend = blend;
        __lineVertices.push(x1);
        __lineVertices.push(y1);
        __lineVertices.push(0.0);
        __lineVertices.push(color[0]);
        __lineVertices.push(color[1]);
        __lineVertices.push(color[2]);
        __lineVertices.push(color[3]);
        __lineVertices.push(x2);
        __lineVertices.push(y2);
        __lineVertices.push(0.0);
        __lineVertices.push(color[0]);
        __lineVertices.push(color[1]);
        __lineVertices.push(color[2]);
        __lineVertices.push(color[3]);
        __lineVertexCount += 2;
    }

    private function flushLines():Void {
        if (__lineVertexCount == 0) return;
        ensureColorResources();
        __renderer.uploadData(__colorBufferId, __lineVertices, new Indices([]));
        __colorShader.setUniform("uMatrix", __renderer.matrix.data);
        var programInfo = __renderer.getProgramInfo(__colorShader.programInfoIndex);
        __renderer.submit(
            programInfo,
            __colorShader,
            __colorBufferId,
            GL.LINES,
            __lineVertexCount,
            __lineBlend.source,
            __lineBlend.destination,
            false,
            0
        );
        __lineVertices.dispose();
        __lineVertexCount = 0;
    }

    public function sprite(texture:Texture, x:Float, y:Float, width:Float, height:Float,
        regionX:Int = 0, regionY:Int = 0, regionWidth:Int = 0, regionHeight:Int = 0,
        ?options:Draw2DOptions):Void {
        if (__renderer.released) throw "Cannot draw on a released Renderer";
        flushLines();
        if (texture == null || texture.disposed == true || texture.id <= 0) {
            throw "Cannot draw a disposed or null texture";
        }
        if (texture.owner != null && texture.owner != __renderer) {
            throw "Cannot draw a texture owned by another Renderer";
        }
        if (width < 0 || height < 0) throw "Sprite dimensions cannot be negative";

        var rw = regionWidth > 0 ? regionWidth : texture.width - regionX;
        var rh = regionHeight > 0 ? regionHeight : texture.height - regionY;
        if (regionX < 0 || regionY < 0 || rw <= 0 || rh <= 0
            || regionX + rw > texture.width || regionY + rh > texture.height) {
            throw "Invalid sprite region";
        }

        ensureSpriteResources();
        var u1 = regionX / texture.width;
        var v1 = regionY / texture.height;
        var u2 = (regionX + rw) / texture.width;
        var v2 = (regionY + rh) / texture.height;
        var vertices = new Vertices([
            x, y, 0.0, u1, v1,
            x + width, y, 0.0, u2, v1,
            x + width, y + height, 0.0, u2, v2,
            x, y + height, 0.0, u1, v2
        ]);
        var indices = new Indices([0, 1, 2, 0, 2, 3]);
        __renderer.uploadData(__spriteBufferId, vertices, indices);

        var tint = options != null && options.tint != null ? options.tint : [1.0, 1.0, 1.0, 1.0];
        if (tint.length != 4) throw "2D sprite tint must contain RGBA values";
        for (component in tint) {
            if (component < 0.0 || component > 1.0) {
                throw "2D sprite tint components must be between 0 and 1";
            }
        }
        var opacity = options != null && options.opacity != null ? options.opacity : 1.0;
        if (opacity < 0.0 || opacity > 1.0) throw "2D draw opacity must be between 0 and 1";
        opacity *= __opacity;

        __spriteShader.setUniform("uMatrix", __renderer.matrix.data);
        __spriteShader.setUniform("uTexture", texture);
        __spriteShader.setUniform("uTint", tint);
        __spriteShader.setUniform("uAlpha", opacity);
        var programInfo = __renderer.getProgramInfo(__spriteShader.programInfoIndex);
        var blend = getBlend(options);
        __renderer.submit(programInfo, __spriteShader, __spriteBufferId,
            GL.TRIANGLES, indices.length, blend.source, blend.destination);
    }

    public function flush():Void {
        flushLines();
    }
}
