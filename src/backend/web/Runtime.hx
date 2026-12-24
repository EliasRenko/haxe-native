package backend.web;

import js.Browser;
import js.html.CanvasElement;
import js.html.KeyboardEvent;
import js.html.MouseEvent;
import js.html.WheelEvent;
import js.html.TouchEvent;
import js.html.ClipboardEvent;
import js.html.webgl.WebGL2RenderingContext;
import haxe.io.Bytes;
import Logger;
import types.LogCategory;
import ScanCode;

class Runtime {
    public static inline var WINDOW_TITLE:String = "Runtime";
    public static inline var WINDOW_WIDTH:Int = 640;
    public static inline var WINDOW_HEIGHT:Int = 480;

    public var running(get, never):Bool;
    public var frameCount(get, never):Int;
    public var canvas(default, null):CanvasElement;
    public var context(default, null):WebGL2RenderingContext;
    public var window(get, never):backend.web.Window;

    private var __running:Bool = false;
    private var __frameCount:Int = 0;
    private var __request:Null<Int>;
    private var __window:backend.web.Window;
    private var __onKeyDown:KeyboardEvent->Void;
    private var __onKeyUp:KeyboardEvent->Void;
    private var __onMouseDown:MouseEvent->Void;
    private var __onMouseUp:MouseEvent->Void;
    private var __onMouseMove:MouseEvent->Void;
    private var __onMouseWheel:WheelEvent->Void;
    private var __onTouchStart:TouchEvent->Void;
    private var __onTouchEnd:TouchEvent->Void;
    private var __onTouchMove:TouchEvent->Void;
    private var __onPaste:Dynamic->Void;
    private var __onWindowFocus:Dynamic->Void;
    private var __onWindowBlur:Dynamic->Void;
    private var __onVisibility:Dynamic->Void;

    public function new() {}

    public function init():Void {
        if (canvas != null) throw "Runtime is already initialized";
        var parent = Browser.document.getElementById("canvas");
        if (parent == null) throw 'Canvas parent element with id "canvas" has not been found';

        var element = Browser.document.createCanvasElement();
        element.width = WINDOW_WIDTH;
        element.height = WINDOW_HEIGHT;
        var gl = element.getContextWebGL2({antialias: false, alpha: false, depth: true});
        if (gl == null) throw "Failed to create a WebGL2 context";

        #if debug
        Logger.initialize(true);
        #else
        Logger.initialize(false);
        #end
        
        parent.appendChild(element);
        canvas = element;
        context = gl;
        __window = new backend.web.Window(element);
        Browser.document.title = WINDOW_TITLE;
        context.viewport(0, 0, __window.pixelSize.x, __window.pixelSize.y);
        registerEvents(element);
        Logger.logInfo(LogCategory.RUNTIME, "[WebGL2] Context created successfully.");
    }

    public function run():Void {
        if (context == null) throw "Runtime is not initialized";
        if (__running) throw "Runtime is already running";
        __running = true;
        __request = Browser.window.requestAnimationFrame(__loop);
    }

    private function __loop(timestamp:Float):Void {
        __request = null;
        if (!__running) return;
        __frameCount++;
        update();
        if (!__running) return;
        render();
        if (__running) __request = Browser.window.requestAnimationFrame(__loop);
    }

    public function update():Void {}
    public function render():Void {}

    public function getTicks():Float {
        return Browser.window.performance.now();
    }

    public function loadBytes(path:String):Bytes {
        var xhr = new js.html.XMLHttpRequest();
        xhr.open("GET", path, false);
        xhr.overrideMimeType("text/plain; charset=x-user-defined");
        xhr.send();
        if (xhr.status != 200 && xhr.status != 0) {
            throw 'Failed to load file: $path (HTTP ${xhr.status})';
        }
        var response = xhr.responseText;
        var bytes = Bytes.alloc(response.length);
        for (i in 0...response.length) bytes.set(i, response.charCodeAt(i) & 0xFF);
        return bytes;
    }

    public function saveBytes(path:String, data:String):Bool {
        var blob = new js.html.Blob([data], {type: "text/plain"});
        var url = js.html.URL.createObjectURL(blob);
        var link = cast Browser.document.createElement("a");
        link.href = url;
        link.download = path;
        link.click();
        js.html.URL.revokeObjectURL(url);
        return true;
    }

    private function registerEvents(element:CanvasElement):Void {
        element.tabIndex = 0;
        element.focus();
        element.addEventListener("contextmenu", function(event:MouseEvent) event.preventDefault());

        __onKeyDown = function(event:KeyboardEvent):Void {
            onKeyDown(event.keyCode, cast ScanCode.fromWebCode(event.code), event.repeat, keyboardModifiers(event), 0);
            event.preventDefault();
        };
        __onKeyUp = function(event:KeyboardEvent):Void {
            onKeyUp(event.keyCode, cast ScanCode.fromWebCode(event.code), false, keyboardModifiers(event), 0);
        };
        element.addEventListener("keydown", __onKeyDown);
        element.addEventListener("keyup", __onKeyUp);
        element.addEventListener("keypress", function(event:KeyboardEvent):Void {
            if (event.key.length == 1) onTextInput(event.key, 0.0);
        });

        __onMouseDown = function(event:MouseEvent):Void {
            element.focus();
            var pos = canvasPosition(element, event.clientX, event.clientY);
            onMouseButtonDown(pos.x, pos.y, event.button, 0);
            event.preventDefault();
        };
        __onMouseUp = function(event:MouseEvent):Void {
            var pos = canvasPosition(element, event.clientX, event.clientY);
            onMouseButtonUp(pos.x, pos.y, event.button, 0);
        };
        __onMouseMove = function(event:MouseEvent):Void {
            var pos = canvasPosition(element, event.clientX, event.clientY);
            onMouseMotion(pos.x, pos.y, event.movementX, event.movementY, 0);
        };
        __onMouseWheel = function(event:WheelEvent):Void {
            onMouseWheel(event.deltaX, event.deltaY, 0);
            event.preventDefault();
        };
        element.addEventListener("mousedown", __onMouseDown);
        element.addEventListener("mouseup", __onMouseUp);
        element.addEventListener("mousemove", __onMouseMove);
        element.addEventListener("wheel", __onMouseWheel);

        __onTouchStart = function(event:TouchEvent):Void {
            event.preventDefault();
            for (i in 0...event.changedTouches.length) {
                var touch = event.changedTouches.item(i);
                var pos = canvasPosition(element, touch.clientX, touch.clientY);
                onFingerDown(0, touch.identifier, pos.x, pos.y, 0, 0, touch.force);
            }
        };
        __onTouchEnd = function(event:TouchEvent):Void {
            event.preventDefault();
            for (i in 0...event.changedTouches.length) {
                var touch = event.changedTouches.item(i);
                var pos = canvasPosition(element, touch.clientX, touch.clientY);
                onFingerUp(0, touch.identifier, pos.x, pos.y, 0, 0, touch.force);
            }
        };
        __onTouchMove = function(event:TouchEvent):Void {
            event.preventDefault();
            for (i in 0...event.changedTouches.length) {
                var touch = event.changedTouches.item(i);
                var pos = canvasPosition(element, touch.clientX, touch.clientY);
                onFingerMotion(0, touch.identifier, pos.x, pos.y, 0, 0, touch.force);
            }
        };
        element.addEventListener("touchstart", __onTouchStart);
        element.addEventListener("touchend", __onTouchEnd);
        element.addEventListener("touchmove", __onTouchMove);

        __onPaste = function(event:Dynamic):Void {
            var text = event.clipboardData != null ? event.clipboardData.getData("text") : "";
            onClipboardUpdate(text);
        };
        __onWindowFocus = function(_:Dynamic):Void onWindowFocusGained(0);
        __onWindowBlur = function(_:Dynamic):Void onWindowFocusLost(0);
        __onVisibility = function(_:Dynamic):Void {
            if (Browser.document.hidden) willEnterBackground(); else didEnterForeground();
        };
        
        Browser.window.addEventListener("paste", __onPaste);
        Browser.window.addEventListener("focus", __onWindowFocus);
        Browser.window.addEventListener("blur", __onWindowBlur);
        Browser.document.addEventListener("visibilitychange", __onVisibility);
        Browser.window.addEventListener("resize", onResize);

        element.addEventListener("webglcontextlost", function(event:Dynamic):Void {
            event.preventDefault();
            onWindowHidden(0);
        });
        element.addEventListener("webglcontextrestored", function(_:Dynamic):Void {
            onWindowShown(0);
        });
    }

    private function unregisterEvents():Void {
        if (canvas == null) return;
        canvas.removeEventListener("keydown", __onKeyDown);
        canvas.removeEventListener("keyup", __onKeyUp);
        canvas.removeEventListener("mousedown", __onMouseDown);
        canvas.removeEventListener("mouseup", __onMouseUp);
        canvas.removeEventListener("mousemove", __onMouseMove);
        canvas.removeEventListener("wheel", __onMouseWheel);
        canvas.removeEventListener("touchstart", __onTouchStart);
        canvas.removeEventListener("touchend", __onTouchEnd);
        canvas.removeEventListener("touchmove", __onTouchMove);
        Browser.window.removeEventListener("paste", __onPaste);
        Browser.window.removeEventListener("focus", __onWindowFocus);
        Browser.window.removeEventListener("blur", __onWindowBlur);
        Browser.document.removeEventListener("visibilitychange", __onVisibility);
        Browser.window.removeEventListener("resize", onResize);
    }

    private function keyboardModifiers(event:KeyboardEvent):Int {
        var mod = 0;
        if (event.shiftKey) mod |= 1;
        if (event.ctrlKey) mod |= 64;
        if (event.altKey) mod |= 256;
        if (event.metaKey) mod |= 1024;
        return mod;
    }

    private function canvasPosition(element:CanvasElement, clientX:Float, clientY:Float):{x:Float, y:Float} {
        var rect = element.getBoundingClientRect();
        if (__window == null) return {x: clientX - rect.left, y: clientY - rect.top};
        var size = __window.size;
        return {
            x: (clientX - rect.left) * size.x / rect.width,
            y: (clientY - rect.top) * size.y / rect.height
        };
    }

    // System callbacks
    private function onTermination():Void {}
    private function onLowMemory():Void {}
    private function willEnterBackground():Void {}
    private function didEnterBackground():Void {}
    private function willEnterForeground():Void {}
    private function didEnterForeground():Void {}

    // Window callbacks
    private function onWindowShown(windowId:Int):Void {}
    private function onWindowHidden(windowId:Int):Void {}
    private function onWindowExposed(windowId:Int):Void {}
    private function onWindowMoved(windowId:Int, x:Int, y:Int):Void {}
    private function onWindowResized(windowId:Int, width:Int, height:Int):Void {}
    private function onWindowPixelSizeChanged(windowId:Int, pixelWidth:Int, pixelHeight:Int):Void {}
    private function onWindowMinimized(windowId:Int):Void {}
    private function onWindowMaximized(windowId:Int):Void {}
    private function onWindowRestored(windowId:Int):Void {}
    private function onWindowMouseEnter(windowId:Int):Void {}
    private function onWindowMouseLeave(windowId:Int):Void {}
    private function onWindowFocusGained(windowId:Int):Void {}
    private function onWindowFocusLost(windowId:Int):Void {}
    private function onWindowCloseRequested(windowId:Int):Void {}
    private function onWindowHitTest(windowId:Int, x:Int, y:Int):Void {}
    private function onWindowICCProfileChanged(windowId:Int):Void {}
    private function onWindowDisplayChanged(windowId:Int, displayIndex:Int):Void {}
    private function onWindowDisplayScaleChanged(windowId:Int, scale:Float):Void {}
    private function onWindowSafeAreaChanged(windowId:Int, safeArea:Dynamic):Void {}
    private function onWindowOccluded(windowId:Int):Void {}
    private function onWindowEnterFullscreen(windowId:Int):Void {}
    private function onWindowLeaveFullscreen(windowId:Int):Void {}
    private function onWindowDestroyed(windowId:Int):Void {}
    private function onWindowHDRStateChanged(windowId:Int, hdrEnabled:Bool):Void {}

    // Display callbacks
    private function onDisplayOrientationChanged(displayId:Int, orientation:Int):Void {}
    private function onDisplayAdded(displayId:Int):Void {}
    private function onDisplayRemoved(displayId:Int):Void {}
    private function onDisplayMoved(displayId:Int, x:Int, y:Int):Void {}
    private function onDisplayDesktopModeChanged(displayId:Int, mode:Dynamic):Void {}
    private function onDisplayCurrentModeChanged(displayId:Int, mode:Dynamic):Void {}
    private function onDisplayContentScaleChanged(displayId:Int, scale:Float):Void {}

    // Keyboard callbacks
    private function onKeyDown(keycode:Int, scancode:Int, repeat:Bool, mod:Int, windowId:Int):Void {}
    private function onKeyUp(keycode:Int, scancode:Int, repeat:Bool, mod:Int, windowId:Int):Void {}
    private function onTextInput(text:String, timestamp:Float):Void {}
    private function onTextEditing(text:String, start:Int, length:Int, windowId:Int):Void {}

    // Mouse callbacks
    private function onMouseButtonDown(x:Float, y:Float, button:Int, windowId:Int):Void {}
    private function onMouseButtonUp(x:Float, y:Float, button:Int, windowId:Int):Void {}
    private function onMouseMotion(x:Float, y:Float, xrel:Float, yrel:Float, windowId:Int):Void {}
    private function onMouseWheel(x:Float, y:Float, windowId:Int):Void {}
    private function onMouseAdded(deviceId:Int):Void {}
    private function onMouseRemoved(deviceId:Int):Void {}

    // Joystick callbacks
    private function onJoyAxisMotion(joystickId:Int, axis:Int, value:Int):Void {}
    private function onJoyBallMotion(joystickId:Int, ball:Int, xrel:Int, yrel:Int):Void {}
    private function onJoyHatMotion(joystickId:Int, hat:Int, value:Int):Void {}
    private function onJoyButtonDown(joystickId:Int, button:Int):Void {}
    private function onJoyButtonUp(joystickId:Int, button:Int):Void {}
    private function onJoyDeviceAdded(deviceId:Int):Void {}
    private function onJoyDeviceRemoved(deviceId:Int):Void {}
    private function onJoyBatteryUpdated(joystickId:Int, batteryLevel:Int):Void {}
    private function onJoyUpdateComplete(joystickId:Int):Void {}

    // Gamepad callbacks
    private function onGamepadAxisMotion(gamepadId:Int, axis:Int, value:Int):Void {}
    private function onGamepadButtonDown(gamepadId:Int, button:Int):Void {}
    private function onGamepadButtonUp(gamepadId:Int, button:Int):Void {}
    private function onGamepadDeviceAdded(deviceId:Int):Void {}
    private function onGamepadDeviceRemoved(deviceId:Int):Void {}
    private function onGamepadRemapped(deviceId:Int):Void {}
    private function onGamepadTouchpadDown(deviceId:Int, touchpadId:Int, fingerId:Int, x:Float, y:Float, pressure:Float):Void {}
    private function onGamepadTouchpadUp(deviceId:Int, touchpadId:Int, fingerId:Int, x:Float, y:Float, pressure:Float):Void {}
    private function onGamepadTouchpadMotion(deviceId:Int, touchpadId:Int, fingerId:Int, x:Float, y:Float, pressure:Float):Void {}
    private function onGamepadSensorUpdate(deviceId:Int, sensorId:Int, data1:Float, data2:Float, data3:Float):Void {}
    private function onGamepadUpdateComplete(deviceId:Int):Void {}
    private function onGamepadSteamHandleUpdated(deviceId:Int):Void {}

    // Touch callbacks
    private function onFingerDown(touchId:Int, fingerId:Int, x:Float, y:Float, dx:Float, dy:Float, pressure:Float):Void {}
    private function onFingerUp(touchId:Int, fingerId:Int, x:Float, y:Float, dx:Float, dy:Float, pressure:Float):Void {}
    private function onFingerMotion(touchId:Int, fingerId:Int, x:Float, y:Float, dx:Float, dy:Float, pressure:Float):Void {}
    private function onFingerCanceled(touchId:Int, fingerId:Int, x:Float, y:Float, dx:Float, dy:Float, pressure:Float):Void {}

    // Clipboard callback
    private function onClipboardUpdate(clipboardText:String):Void {}

    public function release():Void {
        __running = false;
        if (__request != null) {
            Browser.window.cancelAnimationFrame(__request);
            __request = null;
        }
        unregisterEvents();
        if (canvas != null && canvas.parentNode != null) canvas.parentNode.removeChild(canvas);
        canvas = null;
        context = null;
        __window = null;
        Logger.release();
    }

    private function onResize(event:Dynamic):Void {
        if (__window == null) return;
        __window.updateFromCanvas();
        var size = __window.pixelSize;
        if (context != null) context.viewport(0, 0, size.x, size.y);
        onWindowResized(0, __window.size.x, __window.size.y);
        onWindowPixelSizeChanged(0, size.x, size.y);
    }

    private function get_running():Bool return __running;
    private function get_frameCount():Int return __frameCount;
    private function get_window():backend.web.Window return __window;
}
