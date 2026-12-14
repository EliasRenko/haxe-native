package backend.web;

import js.Browser;
import js.html.AudioElement;

@:allow(backend.web.Audio)
class Sound {
    public var playing(get, never):Bool;
    public var paused(get, never):Bool;
    public var volume(get, set):Float;

    private var __owner:backend.web.Audio;
    private var __element:AudioElement;
    private var __loops:Int = 0;

    private function new(owner:backend.web.Audio, element:AudioElement) {
        __owner = owner;
        __element = element;
    }

    public function play():Void {
        __checkActive();
        __element.loop = __loops == -1;
        var promise = __element.play();
        if (promise != null) promise.catchError(function(_:Dynamic):Void {});
    }

    public function pause():Void {
        __checkActive();
        __element.pause();
    }

    public function resume():Void {
        __checkActive();
        var promise = __element.play();
        if (promise != null) promise.catchError(function(_:Dynamic):Void {});
    }

    public function stop():Void {
        __checkActive();
        __element.pause();
        __element.currentTime = 0;
    }

    public function setLoops(loops:Int):Void {
        __checkActive();
        if (loops < -1) throw "Sound loop count must be -1 or greater";
        __loops = loops;
        __element.loop = loops == -1;
    }

    public function release():Void {
        if (__element == null) return;
        __element.pause();
        __element.removeAttribute("src");
        __element.load();
        __element = null;
        __owner.removeSound(this);
        __owner = null;
    }

    private function __checkActive():Void {
        if (__element == null) throw "Sound has been released";
    }

    private function get_playing():Bool {
        __checkActive();
        return !__element.paused;
    }

    private function get_paused():Bool {
        __checkActive();
        return __element.paused;
    }

    private function get_volume():Float {
        __checkActive();
        return __element.volume;
    }

    private function set_volume(value:Float):Float {
        __checkActive();
        if (!Math.isFinite(value) || value < 0 || value > 1) throw "Sound volume must be between 0 and 1";
        __element.volume = value;
        return value;
    }
}
