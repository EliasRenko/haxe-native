package backend.web;

import js.html.webgl.RenderingContext;
import js.html.webgl.WebGL2RenderingContext;

class GL {
    public static inline var POINTS:Int = 0;
    public static inline var LINES:Int = 1;
    public static inline var LINE_LOOP:Int = 2;
    public static inline var LINE_STRIP:Int = 3;
    public static inline var TRIANGLES:Int = 4;
    public static inline var TRIANGLE_STRIP:Int = 5;
    public static inline var TRIANGLE_FAN:Int = 6;

    public static inline var COLOR_BUFFER_BIT:Int = 16384;
    public static inline var DEPTH_BUFFER_BIT:Int = 256;

    public static inline var SRC_ALPHA:Int = 770;
    public static inline var ONE:Int = 1;
    public static inline var ONE_MINUS_SRC_ALPHA:Int = 771;

    public static inline var FRAMEBUFFER:Int = 36160;
    public static inline var COLOR_ATTACHMENT0:Int = 36064;
    public static inline var DEPTH_ATTACHMENT:Int = 36096;
    public static inline var DEPTH_STENCIL_ATTACHMENT:Int = 33306;

    public static inline var RGBA8:Int = 32856;
    public static inline var RGBA:Int = 6408;
    public static inline var RGB:Int = 6407;
    public static inline var RG:Int = 33319;
    public static inline var RED:Int = 6403;
    public static inline var UNSIGNED_BYTE:Int = 5121;
    public static inline var UNSIGNED_INT:Int = 5125;
    public static inline var DEPTH_COMPONENT:Int = 6402;
    public static inline var DEPTH_COMPONENT24:Int = 33190;

    public static inline var TEXTURE_2D:Int = 3553;
    public static inline var TEXTURE0:Int = 33984;

    public static function viewport(x:Int, y:Int, width:Int, height:Int):Void {}
    public static function glClearColor(r:Float, g:Float, b:Float, a:Float):Void {}
    public static function glClear(mask:Int):Void {}
    public static function glDepthMask(enabled:Bool):Void {}
    public static function glPointSize(size:Float):Void {}
}
