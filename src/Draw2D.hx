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
        ensureColorResources();
        var color = getColor(options);
        var vertices = new Vertices([
            x, y, 0.0, color[0], color[1], color[2], color[3],
            x + width, y, 0.0, color[0], color[1], color[2], color[3],
            x + width, y + height, 0.0, color[0], color[1], color[2], color[3],
            x, y + height, 0.0, color[0], color[1], color[2], color[3]
        ]);
        var indices = new Indices([0, 1, 2, 0, 2, 3]);
        __renderer.uploadData(__colorBufferId, vertices, indices);
        __colorShader.setUniform("uMatrix", __renderer.matrix.data);
        var programInfo = __renderer.getProgramInfo(__colorShader.programInfoIndex);
        var blend = getBlend(options);
        __renderer.submit(programInfo, __colorShader, __colorBufferId,
            GL.TRIANGLES, indices.length, blend.source, blend.destination);
    }

    public function rectangle(x:Float, y:Float, width:Float, height:Float, ?options:Draw2DOptions):Void {
        rect(x, y, width, height, options);
    }

    public function line(x1:Float, y1:Float, x2:Float, y2:Float, ?options:Draw2DOptions):Void {
        if (__renderer.released) throw "Cannot draw on a released Renderer";
        ensureColorResources();
        var color = getColor(options);
        var vertices = new Vertices([
            x1, y1, 0.0, color[0], color[1], color[2], color[3],
            x2, y2, 0.0, color[0], color[1], color[2], color[3]
        ]);
        __renderer.uploadData(__colorBufferId, vertices, new Indices([]));
        __colorShader.setUniform("uMatrix", __renderer.matrix.data);
        var programInfo = __renderer.getProgramInfo(__colorShader.programInfoIndex);
        var blend = getBlend(options);
        __renderer.submit(programInfo, __colorShader, __colorBufferId,
            GL.LINES, 2, blend.source, blend.destination, false, 0);
    }

    public function sprite(texture:Texture, x:Float, y:Float, width:Float, height:Float,
        regionX:Int = 0, regionY:Int = 0, regionWidth:Int = 0, regionHeight:Int = 0,
        ?options:Draw2DOptions):Void {
        if (__renderer.released) throw "Cannot draw on a released Renderer";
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

    public function flush():Void {}
}
