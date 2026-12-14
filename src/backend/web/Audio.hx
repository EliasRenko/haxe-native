package backend.web;

import haxe.io.Bytes;
import data.SoundData;
import js.Browser;
import js.html.AudioElement;
import js.html.Blob;

class Audio {
    public var app(get, null):Dynamic;

    private var __app:Dynamic;
    private var __sounds:Array<Sound> = [];

    public function new(app:Dynamic) {
        __app = app;
    }

    public function load(path:String, predecode:Bool = true):Sound {
        if (path == null || path.length == 0) throw "Audio path must not be empty";
        var element:AudioElement = cast Browser.document.createElement("audio");
        element.src = path;
        return createSound(element);
    }

    public function loadBytes(bytes:Bytes, predecode:Bool = true, name:String = "byte data"):Sound {
        if (bytes == null) throw "Audio bytes must not be null";
        if (bytes.length == 0) throw "Audio bytes must not be empty";
        var uint8 = new js.lib.Uint8Array(bytes.length);
        for (i in 0...bytes.length) uint8[i] = bytes.get(i);
        var url = js.html.URL.createObjectURL(new Blob([uint8.buffer], {type: "application/octet-stream"}));
        var element:AudioElement = cast Browser.document.createElement("audio");
        element.src = url;
        return createSound(element);
    }

    public function loadSound(soundData:SoundData, predecode:Bool = true):Sound {
        if (soundData == null) throw "SoundData must not be null";
        if (!soundData.allocated) throw "SoundData has been disposed";
        return loadBytes(soundData.bytes, predecode, soundData.src);
    }

    private function createSound(element:AudioElement):Sound {
        var sound = new Sound(this, element);
        __sounds.push(sound);
        return sound;
    }

    public function release():Void {
        while (__sounds.length > 0) __sounds[__sounds.length - 1].release();
    }

    public function removeSound(sound:Sound):Void {
        __sounds.remove(sound);
    }

    private function get_app():Dynamic return __app;
}
