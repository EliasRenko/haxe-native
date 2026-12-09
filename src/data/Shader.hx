package data;

import haxe.ds.IntMap;
import haxe.ds.StringMap;

@:autoBuild(macros.ShaderGenMacro.buildId())
class Shader {

	// Publics
	public var programInfoIndex:Int = -1;

	// Privates
	private var uniforms:IntMap<ShaderUniform> = new IntMap<ShaderUniform>();

	public function new() {}

	public function setUniform(name:String, value:Dynamic):Void {
		var canonicalName = canonicalUniformName(name);
		var targetId = getUniformId(canonicalName);
		var uniform = uniforms.get(targetId);
		if (uniform == null) {
			uniform = new ShaderUniform(targetId, canonicalName, value);
			uniforms.set(targetId, uniform);
		} else {
			uniform.value = value;
		}
	}

	public static function getUniformId(name:String):Int {
		var uniformName:UniformName = name;
		return uniformName.id;
	}

	public static function canonicalUniformName(name:String):String {
		var result = "";
		var index = 0;
		while (index < name.length) {
			if (name.charAt(index) == "[") {
				var end = name.indexOf("]", index + 1);
				if (end >= 0) {
					var digits = name.substring(index + 1, end);
					var isIndex = digits.length > 0;
					for (i in 0...digits.length) {
						var digit = digits.charCodeAt(i);
						if (digit < 48 || digit > 57) {
							isIndex = false;
							break;
						}
					}
					if (isIndex) {
						index = end + 1;
						continue;
					}
				}
			}
			result += name.charAt(index);
			index++;
		}
		return result;
	}

	public inline function getUniforms():Iterator<{ nameId:Int, name:String, value:Dynamic }> {
		return uniforms.iterator();
	}
}

private abstract UniformName(String) from String to String {
	private static var nextId:Int = 0;
	private static var stringToId:StringMap<Int> = new StringMap<Int>();

	public var id(get, never):Int;

	private inline function get_id():Int {
		var name:String = this;
		if (!stringToId.exists(name)) {
			var id = nextId++;
			stringToId.set(name, id);
		}
		return stringToId.get(name);
	}
}

private class ShaderUniform {
	public var nameId:Int;
	public var name:String;
	public var value:Dynamic;

	public function new(nameId:Int, name:String, value:Dynamic) {
		this.nameId = nameId;
		this.name = name;
		this.value = value;
	}
}
