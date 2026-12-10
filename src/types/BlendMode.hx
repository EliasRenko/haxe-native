package types;

enum abstract BlendMode(Int) from Int to Int {
    var None = 0;
    var Alpha = 1;
    var Additive = 2;
    var Premultiplied = 3;
}
