package backend.web;

import js.Browser;
import js.html.CanvasElement;

class Window {
    public var fullscreen(get, set):Bool;
    public var size(get, set):{x:Int, y:Int};
    public var pixelSize(get, never):{x:Int, y:Int};
    public var canvas(default, null):CanvasElement;

    private var __canvas:CanvasElement;
    private var __size:{x:Int, y:Int};
    private var __pixelSize:{x:Int, y:Int};
    private var __fullscreen:Bool = false;

    public function new(canvas:CanvasElement) {
        __canvas = canvas;
        canvas = __canvas;
        updateFromCanvas();
    }

    public function getWindowSizeInPixels():{width:Int, height:Int} {
        return {width: __pixelSize.x, height: __pixelSize.y};
    }

    public function getWindowScale():Float {
        if (__size.x == 0) return 1.0;
        return __pixelSize.x / __size.x;
    }

    public function setPosition(x:Int, y:Int):Void {
        // Browser windows are not positioned by the application.
    }

    public function updateFromCanvas():Void {
        var rect = __canvas.getBoundingClientRect();
        var scale = Browser.window.devicePixelRatio;
        if (scale <= 0) scale = 1.0;

        var logicalWidth = Std.int(rect.width > 0 ? rect.width : __canvas.width);
        var logicalHeight = Std.int(rect.height > 0 ? rect.height : __canvas.height);
        var backingWidth = Std.int(logicalWidth * scale);
        var backingHeight = Std.int(logicalHeight * scale);

        if (backingWidth != __canvas.width || backingHeight != __canvas.height) {
            __canvas.width = backingWidth;
            __canvas.height = backingHeight;
        }

        __size = {x: logicalWidth, y: logicalHeight};
        __pixelSize = {x: backingWidth, y: backingHeight};
    }

    private function get_fullscreen():Bool {
        return __fullscreen;
    }

    private function set_fullscreen(value:Bool):Bool {
        if (value == __fullscreen) return __fullscreen;
        if (value) {
            __canvas.requestFullscreen();
            __fullscreen = true;
        } else {
            Browser.document.exitFullscreen();
            __fullscreen = false;
        }
        updateFromCanvas();
        return __fullscreen;
    }

    private function get_size():{x:Int, y:Int} {
        return {x: __size.x, y: __size.y};
    }

    private function set_size(value:{x:Int, y:Int}):{x:Int, y:Int} {
        __canvas.style.width = value.x + "px";
        __canvas.style.height = value.y + "px";
        updateFromCanvas();
        return get_size();
    }

    private function get_pixelSize():{x:Int, y:Int} {
        return {x: __pixelSize.x, y: __pixelSize.y};
    }
}
