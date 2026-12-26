package;

import haxe.Timer;
import openfl.Lib;
import openfl.Vector;
import openfl.display.BitmapData;
#if !flash
import openfl.display.Bitmap;
import openfl.display.OpenGLRenderer;
import openfl.display.Shape;
#end
import openfl.display3D.Context3D;
import openfl.display3D.IndexBuffer3D;
import openfl.display3D.Program3D;
import openfl.display3D.VertexBuffer3D;
import openfl.events.ErrorEvent;
import openfl.events.Event;
import openfl.utils.AGALMiniAssembler;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	A `Context3D` keeps its vertex buffers until they are set again, as AIR 32 does: after `present()`, and also when
	the display list or another `Stage3D` is drawn in between. Where there is no window with a renderer that has
	Stage3D, nothing is checked.
**/
#if !flash
@:access(openfl.display.Stage)
@:access(openfl.display3D.Context3D)
#end
class Context3DVertexBuffersTest extends Test
{
	private static inline var SIZE:Int = 64;

	private var contexts:Array<Context3D> = [];
	private var programs:Array<Program3D> = [];
	private var indexBuffers:Array<IndexBuffer3D> = [];

	@:timeout(20000)
	public function setupClass(async:Async):Void
	{
		#if !flash
		if (Lib.current.stage == null || Lib.current.stage.context3D == null)
		{
			async.done();
			return;
		}
		#end

		request(0, function():Void
		{
			request(1, function():Void async.done());
		});
	}

	private function request(index:Int, callback:Void->Void):Void
	{
		var stage3D = Lib.current.stage.stage3Ds[index];
		var onCreate:Event->Void = null;
		var onError:ErrorEvent->Void = null;
		onCreate = function(_):Void
		{
			stage3D.removeEventListener(Event.CONTEXT3D_CREATE, onCreate);
			stage3D.removeEventListener(ErrorEvent.ERROR, onError);
			prepare(stage3D.context3D);
			callback();
		};
		onError = function(event:ErrorEvent):Void
		{
			stage3D.removeEventListener(Event.CONTEXT3D_CREATE, onCreate);
			stage3D.removeEventListener(ErrorEvent.ERROR, onError);
			callback();
		};
		stage3D.addEventListener(Event.CONTEXT3D_CREATE, onCreate);
		stage3D.addEventListener(ErrorEvent.ERROR, onError);
		stage3D.requestContext3D();
	}

	private function prepare(context:Context3D):Void
	{
		context.configureBackBuffer(SIZE, SIZE, 0, true);
		var program = context.createProgram();
		program.upload(new AGALMiniAssembler().assemble("vertex", "mov op, va0\nmov v0, va1"),
			new AGALMiniAssembler().assemble("fragment", "mov oc, v0"));
		var indexBuffer = context.createIndexBuffer(6);
		indexBuffer.uploadFromVector(Vector.ofArray(([0, 1, 2, 2, 1, 3] : Array<UInt>)), 0, 6);
		contexts.push(context);
		programs.push(program);
		indexBuffers.push(indexBuffer);
	}

	public function setup():Void
	{
		for (i in 0...contexts.length)
		{
			for (j in 0...8)
			{
				contexts[i].setVertexBufferAt(j, null);
			}
			contexts[i].setProgram(programs[i]);
		}
	}

	private function skip():Bool
	{
		if (contexts.length == 2) return false;
		Assert.pass();
		return true;
	}

	private function createBuffer(context:Context3D, data:Array<Float>):VertexBuffer3D
	{
		var data32PerVertex = Std.int(data.length / 4);
		var buffer = context.createVertexBuffer(4, data32PerVertex);
		buffer.uploadFromVector(Vector.ofArray(data), 0, 4);
		return buffer;
	}

	// The left or the right half of the picture
	private function createHalf(context:Context3D, isRight:Bool):VertexBuffer3D
	{
		var x = isRight ? 0 : -1;
		return createBuffer(context, [x, 1, x + 1, 1, x, -1, x + 1, -1]);
	}

	private function createColor(context:Context3D, red:Float, green:Float, blue:Float):VertexBuffer3D
	{
		var data = [];
		for (i in 0...4)
		{
			data.push(red);
			data.push(green);
			data.push(blue);
		}
		return createBuffer(context, data);
	}

	// The colors of the left and of the right half
	private function draw(index:Int):String
	{
		var context = contexts[index];
		context.clear(0, 0, 0, 1);
		context.drawTriangles(indexBuffers[index]);
		var bitmapData = new BitmapData(SIZE, SIZE, false, 0x808080);
		context.drawToBitmapData(bitmapData);
		return StringTools.hex(bitmapData.getPixel(16, 32), 6) + " " + StringTools.hex(bitmapData.getPixel(48, 32), 6);
	}

	// Draws a frame of the display list, whose shaders use the same inputs of OpenGL
	private function drawStage():Void
	{
		#if !flash
		var stage = Lib.current.stage;
		var shape = new Shape();
		shape.graphics.beginFill(0x00FFFF);
		shape.graphics.drawRect(0, 0, 10, 10);
		shape.graphics.drawRect(20, 0, 10, 10);
		var bitmap = new Bitmap(new BitmapData(10, 10, false, 0xFFFF00));
		stage.addChild(shape);
		stage.addChild(bitmap);
		stage.__render(stage.window.context);
		stage.removeChild(shape);
		stage.removeChild(bitmap);
		#end
	}

	public function test_keptAfterPresent()
	{
		if (skip()) return;

		var context = contexts[0];
		context.setVertexBufferAt(0, createHalf(context, true), 0, FLOAT_2);
		context.setVertexBufferAt(1, createColor(context, 1, 0, 0), 0, FLOAT_3);
		Assert.equals("000000 FF0000", draw(0));
		context.present();
		drawStage();
		Assert.equals("000000 FF0000", draw(0));
		context.present();
		context.present();
		drawStage();
		drawStage();
		Assert.equals("000000 FF0000", draw(0));
	}

	@:timeout(20000)
	public function test_keptOverFrames(async:Async)
	{
		if (skip())
		{
			async.done();
			return;
		}

		var context = contexts[0];
		context.setVertexBufferAt(0, createHalf(context, false), 0, FLOAT_2);
		context.setVertexBufferAt(1, createColor(context, 1, 1, 0), 0, FLOAT_3);
		Assert.equals("FFFF00 000000", draw(0));
		context.present();

		// several frames are drawn meanwhile
		Timer.delay(function():Void
		{
			Assert.equals("FFFF00 000000", draw(0));
			async.done();
		}, 200);
	}

	public function test_oneOfThemSetAgain()
	{
		if (skip()) return;

		var context = contexts[0];
		context.setVertexBufferAt(0, createHalf(context, false), 0, FLOAT_2);
		context.setVertexBufferAt(1, createColor(context, 0, 1, 0), 0, FLOAT_3);
		Assert.equals("00FF00 000000", draw(0));
		context.present();
		drawStage();
		context.setVertexBufferAt(0, createHalf(context, true), 0, FLOAT_2);
		Assert.equals("000000 00FF00", draw(0));
		context.present();
		drawStage();
		context.setVertexBufferAt(1, createColor(context, 0, 0, 1), 0, FLOAT_3);
		Assert.equals("000000 0000FF", draw(0));
	}

	public function test_offsetAndFormatAreKept()
	{
		if (skip()) return;

		// one value that is not used, the color and the position
		var context = contexts[0];
		var data:Array<Float> = [];
		for (position in [[-1, 1], [0, 1], [-1, -1], [0, -1]])
		{
			for (value in [7, 1, 0, 1, position[0], position[1]])
			{
				data.push(value);
			}
		}
		var buffer = createBuffer(context, data);
		context.setVertexBufferAt(0, buffer, 4, FLOAT_2);
		context.setVertexBufferAt(1, buffer, 1, FLOAT_3);
		Assert.equals("FF00FF 000000", draw(0));
		context.present();
		drawStage();
		Assert.equals("FF00FF 000000", draw(0));
	}

	public function test_twoContexts()
	{
		if (skip()) return;

		var colors = [[1, 0, 0], [0, 0, 1]];
		for (i in 0...2)
		{
			contexts[i].setVertexBufferAt(0, createHalf(contexts[i], i == 1), 0, FLOAT_2);
			contexts[i].setVertexBufferAt(1, createColor(contexts[i], colors[i][0], colors[i][1], colors[i][2]), 0, FLOAT_3);
		}
		for (i in 0...2)
		{
			Assert.equals("FF0000 000000", draw(0));
			Assert.equals("000000 0000FF", draw(1));
			contexts[0].present();
			contexts[1].present();
			drawStage();
		}
	}

	#if !flash
	// Names the step, as macOS reports errors that no other system does
	private function assertNoGLError(step:String):Void
	{
		var error:Int = contexts[0].gl.getError();
		Assert.equals(0, error, "OpenGL has the error " + error + " after " + step);
	}

	// Draws the display list and names the call of OpenGL that gives an error
	private function assertStageHasNoGLError(step:String):Void
	{
		#if lime_cffi
		var stage = Lib.current.stage;
		var renderer:OpenGLRenderer = cast @:privateAccess stage.__renderer;
		var calls = new OpenGLCalls();
		var contexts = contexts.concat([stage.context3D]);
		var previous = [for (context in contexts) @:privateAccess context.gl];
		var rendererGL = renderer.gl;
		for (context in contexts)
		{
			@:privateAccess context.gl = cast calls;
		}
		renderer.gl = cast calls;
		@:privateAccess renderer.__gl = cast calls;
		drawStage();
		for (i in 0...contexts.length)
		{
			@:privateAccess contexts[i].gl = previous[i];
		}
		renderer.gl = rendererGL;
		@:privateAccess renderer.__gl = rendererGL;
		Assert.equals("", calls.errors.join("\n"), "OpenGL has an error in " + step + ": " + calls.errors.join("\n"));
		#else
		drawStage();
		#end
		assertNoGLError(step);
	}

	private function getEnabledInputs():Array<Bool>
	{
		var gl = contexts[0].gl;
		// Lime gives an Int on native targets
		var values:Array<Dynamic> = [for (i in 0...4) gl.getVertexAttrib(i, gl.VERTEX_ATTRIB_ARRAY_ENABLED)];
		return [for (value in values) value == true || value == 1];
	}
	#end

	public function test_disposedAndRemoved()
	{
		#if !flash
		if (skip()) return;

		var context = contexts[0];
		var gl = context.gl;
		var disposed = createHalf(context, true);
		context.setVertexBufferAt(0, createHalf(context, false), 0, FLOAT_2);
		context.setVertexBufferAt(1, createColor(context, 0, 1, 0), 0, FLOAT_3);
		context.setVertexBufferAt(2, disposed, 0, FLOAT_2);
		context.setVertexBufferAt(3, disposed, 0, FLOAT_2);
		context.setVertexBufferAt(3, null);
		Assert.equals("00FF00 000000", draw(0));
		context.present();
		while (gl.getError() != 0) {}
		var stage = Lib.current.stage;
		stage.__render(stage.window.context);
		assertNoGLError("an empty display list");
		assertStageHasNoGLError("the display list");
		Assert.equals("00FF00 000000", draw(0));
		assertNoGLError("the Stage3D");
		Assert.same([true, true, true, false], getEnabledInputs());

		// OpenGL does not keep an input with a buffer that is gone
		disposed.dispose();
		assertNoGLError("dispose()");
		Assert.same([true, true, false, false], getEnabledInputs());
		context.present();

		// the display list is still drawn while the buffer that is gone is set
		var stageContext = stage.context3D;
		Assert.notEquals(context, stageContext);
		assertStageHasNoGLError("the display list without the buffer");
		Assert.isNull(@:privateAccess stageContext.__contextState.__vertexBuffers[2]);

		// a buffer that is gone is not set again, and neither is one that was taken away
		Assert.equals("00FF00 000000", draw(0));
		assertNoGLError("the Stage3D without the buffer");
		Assert.same([true, true, false, false], getEnabledInputs());
		#else
		Assert.pass();
		#end
	}
}
