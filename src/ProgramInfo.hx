package;

import data.AttributeInfo;
import data.UniformInfo;

typedef Program = Int;

class ProgramInfo {
	// Publics
	public var program(get, null):Program;
	public var vao(get, null):Int;
	public var attributeInfos(get, null):Array<AttributeInfo>;
	public var uniformInfos(get, null):Array<UniformInfo>;
	public var name(get, null):String;
	public var vertexStride(get, null):UInt;
	public var released(get, null):Bool;
	public var owner(get, null):Renderer;

	// Privates
	private var __vao:Int;
	private var __program:Program;
	private var __name:String;
	private var __attributeInfos:Array<data.AttributeInfo>;
	private var __uniformInfos:Array<data.UniformInfo>;
	private var __vertexStride:UInt;
	private var __released:Bool = false;
	private var __owner:Renderer;

	public function new(name:String, program:Program, vao:Int, attributeInfos:Array<data.AttributeInfo>, uniformInfos:Array<data.UniformInfo>, vertexStride:UInt, ?owner:Renderer) {
		__name = name;
		__program = program;
		__vao = vao;
		__attributeInfos = attributeInfos;
		__uniformInfos = uniformInfos;
		__vertexStride = vertexStride;
		__owner = owner;
	}

	public function release(renderer:Renderer):Void {
		if (__released) return;
		if (__owner != null && __owner != renderer) {
			throw "Cannot release a ProgramInfo owned by another Renderer";
		}
		renderer.disposeProgramInfo(this);
	}

	public function markReleased():Void {
		if (__released) return;
		__released = true;
		__attributeInfos = null;
		__uniformInfos = null;
		__program = -1;
		__vao = -1;
		__vertexStride = 0;
	}

	// Getters and setters
	private function get_attributeInfos():Array<AttributeInfo> {
		return __attributeInfos;
	}

	private function get_program():Program {
		return __program;
	}

	private function get_vao():GL.GlUInt {
		return __vao;
	}

	private function get_name():String {
		return __name;
	}

	private function get_uniformInfos():Array<UniformInfo> {
		return __uniformInfos;
	}

	private function get_released():Bool {
		return __released;
	}

	private function get_owner():Renderer {
		return __owner;
	}

	private function get_vertexStride():UInt {
		return __vertexStride;
	}
}
