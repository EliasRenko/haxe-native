package types;

enum abstract LogCategory(Int) from Int to Int {
    var APP = 0;
    var ASSERT = 2;
    var SYSTEM = 3;
    var AUDIO = 4;
    var VIDEO = 5;
    var RENDERER = 6;
    var INPUT = 7;
    var TEST = 8;
    var RUNTIME = 19;
    var RESOURCES = 20;
    var STATE = 21;
}
