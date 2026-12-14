import js.Browser;
import js.lib.Uint8Array;
import js.html.webgl.RenderingContext;
import types.DrawingMode;
import types.BlendFactors;

class WebRuntimeSmoke extends Runtime {
    private var renderer:backend.web.Renderer;
    public var smokeBufferId:Int = -1;
    public var smokeProgramIndex:Int = -1;
    public var smokeShader:data.Shader;

    private static function check(condition:Bool, message:String):Void {
        if (!condition) throw message;
    }

    static function main():Void {
        var runtime = new WebRuntimeSmoke();
        runtime.init();
        check(runtime.canvas.parentElement.id == "canvas", "Canvas was not attached");
        check(runtime.canvas.width == 640 && runtime.canvas.height == 480, "Incorrect canvas size");
        check(runtime.context != null, "WebGL2 context was not created");
        check(runtime.window != null, "Browser window was not created");
        check(runtime.window.pixelSize.x == 640 && runtime.window.pixelSize.y == 480, "Incorrect backing-pixel size");
        check(Logger.logHistory.indexOf("Context created successfully") >= 0, "Runtime log was not recorded");
        runtime.renderer = new backend.web.Renderer(runtime);
        var program = runtime.renderer.createProgramInfo(
            "Smoke",
            "#version 300 es\nprecision highp float;\nlayout(location=0) in vec2 position;\nvoid main(){ gl_Position = vec4(position, 0.0, 1.0); }",
            "#version 300 es\nprecision highp float;\nuniform vec4 uColor;\nout vec4 outColor;\nvoid main(){ outColor = uColor; }"
        );
        check(program != null && !program.released, "WebGL2 program reflection failed");
        var bufferId = runtime.renderer.createBuffers(0);
        runtime.smokeBufferId = bufferId;
        runtime.smokeProgramIndex = 0;
        runtime.renderer.uploadData(
            bufferId,
            new data.Vertices([-0.5, -0.5, 0.5, -0.5, 0.0, 0.5]),
            new data.Indices([0, 1, 2])
        );
        var shader = new data.Shader();
        shader.setUniform("uColor", [1.0, 0.0, 0.0, 1.0]);
        runtime.smokeShader = shader;
        runtime.run();
        check(runtime.running, "Runtime did not start");
    }

    override function render():Void {
        renderer.beginFrame();
        renderer.setClearColor(0, 0, 1, 1);
        renderer.clearScreen();
        renderer.submit(
            renderer.getProgramInfo(smokeProgramIndex),
            smokeShader,
            smokeBufferId,
            types.DrawingMode.TRIANGLES,
            3,
            types.BlendFactors.ONE,
            types.BlendFactors.ZERO
        );
        var pixel = renderer.readPixels(320, 240, 1, 1);
        check(pixel[0] == 255 && pixel[1] == 0 && pixel[2] == 0 && pixel[3] == 255, "WebGL triangle readback failed");
        check(frameCount == 1, "Frame count was not incremented");
        renderer.endFrame();
        var element = canvas;
        renderer.release();
        release();
        check(!running && element.parentNode == null, "Release did not stop the runtime and remove its canvas");
        Browser.document.getElementById("result").textContent = "PASS";
    }
}
