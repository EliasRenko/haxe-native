package;

typedef FramebufferTextureConfig = {
    final attachment:Int;
    final internalFormat:Int;
    final format:Int;
    final type:Int;
}

typedef FramebufferTextureAttachment = {
    final attachment:Int;
    final texture:Texture;
}

class Framebuffer {
    public var fbo:UInt = 0;
    public var textureConfigs:Array<FramebufferTextureConfig>;
    public var textures:Array<FramebufferTextureAttachment> = [];
    public var depthRenderbuffer:UInt = 0;
    public var width:Int;
    public var height:Int;
    public var hasDepthRenderbuffer:Bool;
    public var owner:Renderer;

	public function new(width:Int, height:Int, textureConfigs:Array<FramebufferTextureConfig>, useDepthRenderbuffer:Bool, ?owner:Renderer) {
		this.width = width;
		this.height = height;
		this.textureConfigs = textureConfigs;
		this.hasDepthRenderbuffer = useDepthRenderbuffer;
        this.owner = owner;
	}
}