package types;

enum abstract TextureFormat(Int) from Int to Int {
    var RGBA8:Int = 32856;
    var RGBA:Int = 6408;
    var RGB:Int = 6407;
    var RG:Int = 33319;
    var RED:Int = 6403;
    var UNSIGNED_BYTE:Int = 5121;
    var UNSIGNED_INT:Int = 5125;
    var DEPTH_COMPONENT:Int = 6402;
    var DEPTH_COMPONENT24:Int = 33190;
}
