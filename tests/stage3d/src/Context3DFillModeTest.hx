package;

import openfl.display.BitmapData;
import openfl.display.Shape;
import openfl.display3D.Context3D;
import openfl.display3D.Context3DFillMode;
import openfl.display3D.Context3DProgramType;
import openfl.display3D.Context3DVertexBufferFormat;
import openfl.errors.Error;
import openfl.events.ErrorEvent;
import openfl.events.Event;
import openfl.utils.AGALMiniAssembler;
import openfl.Lib;
import openfl.Vector;
#if !flash
import openfl.utils._internal.UInt8Array;
#end
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	Expected values are Adobe AIR 32's. Without a Context3D only the constants are tested.
**/
class Context3DFillModeTest extends Test
{
	private var context:Context3D;

	public function test_test()
	{
		switch (Context3DFillMode.SOLID)
		{
			case Context3DFillMode.SOLID, Context3DFillMode.WIREFRAME:
				Assert.isTrue(true);
		}

		Assert.equals("solid", (Context3DFillMode.SOLID : String));
		Assert.equals("wireframe", (Context3DFillMode.WIREFRAME : String));
		Assert.isTrue(("solid" : Context3DFillMode) == Context3DFillMode.SOLID);
		Assert.isTrue(("wireframe" : Context3DFillMode) == Context3DFillMode.WIREFRAME);
	}

	@:timeout(20000)
	public function test_setFillMode(async:Async)
	{
		withContext(async, function()
		{
			// All of the triangle at first
			Assert.equals(1326, draw());

			context.setFillMode(Context3DFillMode.WIREFRAME);

			if (hasWireframe())
			{
				// The three edges only
				Assert.equals(153, draw());
				// It stays set
				Assert.equals(153, draw());
			}
			else
			{
				Assert.equals(1326, draw());
			}

			context.setFillMode(Context3DFillMode.SOLID);
			Assert.equals(1326, draw());
		});
	}

	@:timeout(20000)
	public function test_errors(async:Async)
	{
		withContext(async, function()
		{
			context.setFillMode(Context3DFillMode.WIREFRAME);
			var pixels = draw();
			throws(2007, "TypeError", function() context.setFillMode(null));
			// An enum of numbers makes null of it
			#if (flash || openfljs)
			throws(2008, "ArgumentError", function() context.setFillMode("bogus"));
			throws(2008, "ArgumentError", function() context.setFillMode("Wireframe"));
			#else
			throws(2007, "TypeError", function() context.setFillMode("bogus"));
			#end
			// The mode is as it was
			Assert.equals(pixels, draw());
			context.setFillMode(Context3DFillMode.SOLID);
		});
	}

	#if !flash
	@:timeout(20000)
	public function test_displayList(async:Async)
	{
		withContext(async, function()
		{
			// What the stage draws in the same OpenGL context is filled all the same
			context.setFillMode(Context3DFillMode.WIREFRAME);
			draw();

			var shape = new Shape();
			shape.graphics.beginFill(0xFF0000);
			shape.graphics.drawRect(0, 0, 64, 64);
			var stageContext = Lib.current.stage.context3D;
			var texture = stageContext.createRectangleTexture(64, 64, BGRA, true);
			BitmapData.fromTexture(texture).draw(shape);

			var pixel = new UInt8Array(4);
			stageContext.setRenderToTexture(texture);
			@:privateAccess stageContext.__flushGLFramebuffer();
			var gl = @:privateAccess stageContext.gl;
			gl.readPixels(20, 40, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, pixel);
			stageContext.setRenderToBackBuffer();
			Assert.equals(0xFF, pixel[0]);
			Assert.equals(0xFF, pixel[3]);

			if (hasWireframe()) Assert.equals(153, draw());
			context.setFillMode(Context3DFillMode.SOLID);
		});
	}
	#end

	// Runs a test with a Context3D, or passes it where there is none
	private function withContext(async:Async, test:Void->Void):Void
	{
		#if !flash
		if (Lib.current.stage == null || Lib.current.stage.context3D == null)
		{
			Assert.pass();
			async.done();
			return;
		}
		#end

		var stage3D = Lib.current.stage.stage3Ds[0];
		var onCreate:Event->Void = null;
		var onError:ErrorEvent->Void = null;

		onCreate = function(_)
		{
			stage3D.removeEventListener(Event.CONTEXT3D_CREATE, onCreate);
			stage3D.removeEventListener(ErrorEvent.ERROR, onError);
			context = stage3D.context3D;
			context.configureBackBuffer(64, 64, 0, true);
			test();
			async.done();
		};
		onError = function(_)
		{
			stage3D.removeEventListener(Event.CONTEXT3D_CREATE, onCreate);
			stage3D.removeEventListener(ErrorEvent.ERROR, onError);
			Assert.pass();
			async.done();
		};
		stage3D.addEventListener(Event.CONTEXT3D_CREATE, onCreate);
		stage3D.addEventListener(ErrorEvent.ERROR, onError);
		stage3D.requestContext3D();
	}

	private function hasWireframe():Bool
	{
		#if flash
		// AIR fills without a GPU
		return context.driverInfo.indexOf("Software") == -1;
		#elseif (lime >= "8.4.0")
		return lime.graphics.opengl.GL.supportsPolygonMode;
		#else
		return false;
		#end
	}

	// Draws a triangle and counts its pixels
	private function draw():Int
	{
		context.clear(0, 0, 0, 1);

		var vertices = context.createVertexBuffer(3, 2);
		vertices.uploadFromVector(new Vector([-0.8, -0.8, 0.8, -0.8, -0.8, 0.8]), 0, 3);
		var indices = context.createIndexBuffer(3);
		indices.uploadFromVector(new Vector<UInt>([0, 1, 2]), 0, 3);
		var assembler = new AGALMiniAssembler();
		var program = context.createProgram();
		var vertexProgram = assembler.assemble("vertex", "mov op, va0");
		var fragmentProgram = assembler.assemble("fragment", "mov oc, fc0");
		program.upload(vertexProgram, fragmentProgram);

		context.setProgram(program);
		context.setProgramConstantsFromVector(Context3DProgramType.FRAGMENT, 0, new Vector([1.0, 0, 0, 1]));
		context.setVertexBufferAt(0, vertices, 0, Context3DVertexBufferFormat.FLOAT_2);
		context.drawTriangles(indices);

		var bitmapData = new BitmapData(64, 64, true, 0);
		context.drawToBitmapData(bitmapData);
		context.setVertexBufferAt(0, null);
		context.setProgram(null);
		vertices.dispose();
		indices.dispose();
		program.dispose();

		var count = 0;

		for (y in 0...64)
		{
			for (x in 0...64)
			{
				if (bitmapData.getPixel(x, y) != 0) count++;
			}
		}

		return count;
	}

	private static function throws(id:Int, type:String, method:Void->Void, ?pos:haxe.PosInfos):Void
	{
		var error:Error = null;

		try
		{
			method();
		}
		catch (e:Error)
		{
			error = e;
		}

		Assert.notNull(error, "no error thrown", pos);
		if (error == null) return;
		Assert.equals(id, error.errorID, pos);
		Assert.equals(type, error.name, pos);
	}
}
