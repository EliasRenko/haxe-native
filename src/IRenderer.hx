package;

import haxe.io.UInt8Array;
import data.Indices;
import data.Shader;
import data.TextureData;
import data.Vertices;
import math.Matrix;
import types.BlendFactors;
import Framebuffer;
import types.BlendMode;
import types.DrawingMode;
import types.BlendFactors;

interface IRenderer {
    // Frame and lifecycle
    var frameCount(get, never):Int;
    var scissorEnabled(get, never):Bool;
    var released(get, never):Bool;
    var frameActive(get, never):Bool;
    var draw(get, never):Draw2D;
    var matrix:Matrix;

    function beginFrame():Void;
    function endFrame():Void;
    function render():Void;
    function release():Void;

    // Programs and submission
    function useProgram(programInfo:ProgramInfo):Void;
    function getProgramInfo(index:Int):ProgramInfo;
    function renderUniforms(programInfo:ProgramInfo, shader:Null<Shader>):Void;
    function drawElements(mode:Int, count:Int):Void;
    function drawArrays(mode:Int, first:Int, count:Int):Void;
	function submit(programInfo:ProgramInfo, shader:Shader, bufferId:Int, mode:DrawingMode, count:Int, source:BlendFactors, destination:BlendFactors,
		indexed:Bool = true, first:Int = 0):Void;

    // Program resources
    function createProgramInfo(name:String, vertexSource:String, fragmentSource:String):ProgramInfo;
    function disposeProgramInfo(programInfo:ProgramInfo):Void;

    // Buffer resources
    function bindBuffers(bufferId:Int, stride:Int):Void;
    function createBuffers(programInfoIndex:Int):Int;
    function uploadData(bufferId:Int, vertices:Vertices, indices:Indices):Void;
    function uploadStreamingData(bufferId:Int, vertices:Vertices, indices:Indices, capacity:Int):Void;
    function orphanAndUploadData(bufferId:Int, vertices:Vertices, indices:Indices, maxBufferSize:Int):Void;
    function deleteBuffers(bufferId:Int):Void;

    // Texture resources
    function uploadTexture(textureData:TextureData):Texture;
    function createRenderTargetTexture(width:Int, height:Int, internalFormat:Int, format:Int, type:Int):Texture;
    function disposeTexture(texture:Texture):Void;

    // Clear, readback and render state
    function clearScreen():Void;
    function setClearColor(red:Float, green:Float, blue:Float, alpha:Float = 1.0):Void;
    function readPixels(x:Int, y:Int, width:Int, height:Int):UInt8Array;
    function setBlendFunction(source:Int, destination:Int):Void;
    function setBlendMode(enabled:Bool):Void;
    function setBlendModeByType(mode:BlendMode):Void;
    function setDepthTest(enabled:Bool):Void;
    function setDepthWrite(enabled:Bool):Void;

    // Scissor state
    function setScissor(x:Int, y:Int, width:Int, height:Int):Void;
    function disableScissor():Void;

    // Render targets
    function createFramebuffer(width:Int, height:Int, textureConfigs:Array<FramebufferTextureConfig>, useDepthRenderbuffer:Bool = false):Int;
    function createColorFramebuffer(width:Int, height:Int, useDepthRenderbuffer:Bool = false):Int;
    function getFramebufferTexture(frameBufferId:Int, attachment:Int):Texture;
    function resizeFramebuffer(frameBufferId:Int, width:Int, height:Int):Void;
    function bindFramebuffer(frameBufferId:Int):Void;
    function unbindFramebuffer(frameBufferId:Int):Void;
    function withFramebuffer(frameBufferId:Int, draw:Void->Void):Void;
    function disposeFramebuffer(frameBufferId:Int):Void;

    // Viewport
    function setViewport(x:Int, y:Int, width:Int, height:Int):Void;
    function resetViewport():Void;
    function updateRenderTargetSize(width:Int, height:Int):Void;
}
