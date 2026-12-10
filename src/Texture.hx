package;

typedef Texture = {
    width:Int,
    height:Int,
    bpp:Int,
    target:Int,
    id:Int,
    src:String,
    ?disposed:Bool,
    ?owner:Renderer
}