package;

import openfl.Lib;
import openfl.display.BitmapData;
import openfl.display3D.Context3D;
import openfl.display3D.Context3DBufferUsage;
import openfl.display3D.Context3DProfile;
import openfl.display3D.IndexBuffer3D;
import openfl.display3D.Program3D;
import openfl.display3D.VertexBuffer3D;
import openfl.events.ErrorEvent;
import openfl.events.Event;
import openfl.utils.AGALMiniAssembler;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import openfl.Vector;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	Expected pixels and errors are what Adobe AIR 32 gives. A quad of 8 by 8 pixels is drawn into the top left of 64 by
	64 pixels, and `cells()` lists which of the 8 by 8 cells have a color. Where there is no window with a renderer that
	has Stage3D, nothing is checked.
**/
class InstancedDrawingTest extends Test
{
	private static inline var MOVE:String = "mul vt0, va1, vc0\nadd op, va0, vt0\nmov v0, va2";
	private static inline var MOVE_WHITE:String = "mul vt0, va1, vc0\nadd op, va0, vt0\nmov v0, va0.wwww";
	private static inline var NUMBERED:String = "mul vt0, iid.x, vc1\nadd op, va0, vt0\nmul vt1, iid.xyzw, vc2\nadd v0, vt1, vc3";

	private var context:Context3D;
	private var indexBuffer:IndexBuffer3D;
	private var quad:VertexBuffer3D;

	private static function isSupported():Bool
	{
		#if flash
		return true;
		#else
		return Lib.current.stage != null && Lib.current.stage.context3D != null;
		#end
	}

	private function request(index:Int, profile:Context3DProfile, callback:Context3D->Void):Void
	{
		if (!isSupported())
		{
			callback(null);
			return;
		}

		var stage3D = Lib.current.stage.stage3Ds[index];
		var onCreate:Event->Void = null;
		var onError:ErrorEvent->Void = null;
		onCreate = function(_)
		{
			stage3D.removeEventListener(Event.CONTEXT3D_CREATE, onCreate);
			stage3D.removeEventListener(ErrorEvent.ERROR, onError);
			callback(stage3D.context3D);
		};
		onError = function(event:ErrorEvent)
		{
			stage3D.removeEventListener(Event.CONTEXT3D_CREATE, onCreate);
			stage3D.removeEventListener(ErrorEvent.ERROR, onError);
			trace("No Context3D for stage3Ds[" + index + "]: " + event.text);
			callback(null);
		};
		stage3D.addEventListener(Event.CONTEXT3D_CREATE, onCreate);
		stage3D.addEventListener(ErrorEvent.ERROR, onError);
		stage3D.requestContext3D(AUTO, profile);
	}

	@:timeout(20000)
	public function setupClass(async:Async):Void
	{
		request(0, STANDARD_EXTENDED, function(created:Context3D)
		{
			context = created;

			if (context != null)
			{
				context.configureBackBuffer(64, 64, 0, true);
				quad = context.createVertexBuffer(4, 2);
				quad.uploadFromArray([-1, 1, -0.75, 1, -1, 0.75, -0.75, 0.75], 0, 4);
				indexBuffer = context.createIndexBuffer(6);
				indexBuffer.uploadFromArray([0, 1, 2, 2, 1, 3], 0, 6);
			}

			async.done();
		});
	}

	public function setup():Void
	{
		if (context == null) return;
		#if !flash
		// One may be left from before, which is not what a test looks for
		@:privateAccess context.gl.getError();
		#end
		context.enableErrorChecking = false;
		// OpenFL ignores constants while a GLSL program is set
		context.setProgram(null);
		for (i in 0...8)
		{
			context.setVertexBufferAt(i, null);
		}
		context.setVertexBufferAt(0, quad, 0, FLOAT_2);
		context.setProgramConstantsFromArray(VERTEX, 0, [1, 1, 0, 0]);
	}

	private function skip():Bool
	{
		if (context != null) return false;
		Assert.pass();
		return true;
	}

	private function createProgram(vertex:String, version:Int = 1):Program3D
	{
		var program = context.createProgram();
		var vertexProgram = new AGALMiniAssembler().assemble("vertex", vertex, version);
		var fragmentProgram = new AGALMiniAssembler().assemble("fragment", "mov oc, v0", version);
		program.upload(vertexProgram, fragmentProgram);
		return program;
	}

	private function createInstances(data:Array<Float>, data32PerVertex:Int, instancesPerElement:Int = 1):VertexBuffer3D
	{
		var numVertices = Std.int(data.length / data32PerVertex);
		var buffer = context.createVertexBufferForInstances(numVertices, data32PerVertex, instancesPerElement);
		buffer.uploadFromArray(data, 0, numVertices);
		return buffer;
	}

	private function cells():String
	{
		var bitmapData = new BitmapData(64, 64, true, 0);
		context.drawToBitmapData(bitmapData);
		var result = [];
		for (y in 0...8)
		{
			for (x in 0...8)
			{
				var color = bitmapData.getPixel(x * 8 + 4, y * 8 + 4);
				if (color != 0) result.push(x + "," + y + "=" + StringTools.hex(color, 6));
			}
		}
		bitmapData.dispose();
		return result.join(" ");
	}

	private function drawInstanced(numInstances:Int, firstIndex:Int = 0, numTriangles:Int = -1):String
	{
		context.clear(0, 0, 0, 1);
		context.drawTrianglesInstanced(indexBuffer, numInstances, firstIndex, numTriangles);
		#if !flash
		Assert.equals(0, @:privateAccess context.gl.getError());
		#end
		return cells();
	}

	private function errorOf(call:Void->Void):String
	{
		try
		{
			call();
		}
		catch (e:openfl.errors.Error)
		{
			#if flash
			// AIR starts its message with the number only in a debugger
			return Type.getClassName(Type.getClass(e)).split(".").pop() + " " + e.errorID;
			#else
			Assert.equals("Error #" + e.errorID + ":", e.message.substr(0, ("Error #" + e.errorID + ":").length));
			return e.name + " " + e.errorID;
			#end
		}
		return "none";
	}

	// The error with error checking, after a call without it that must draw nothing
	private function drawError(numInstances:Int, firstIndex:Int = 0, numTriangles:Int = -1):String
	{
		context.enableErrorChecking = false;
		Assert.equals("", drawInstanced(numInstances, firstIndex, numTriangles));
		context.enableErrorChecking = true;
		var error = errorOf(function() drawInstanced(numInstances, firstIndex, numTriangles));
		context.enableErrorChecking = false;
		return error;
	}

	public function test_hasInstancedArrays()
	{
		#if !flash
		function has(isOpenGLES:Bool, version:Float, ?extension:String):Bool
		{
			return @:privateAccess Context3D.__hasInstancedArrays(isOpenGLES, version, extension == null ? [] : ["ARB_sync", extension]);
		}

		Assert.isFalse(has(true, 2));
		Assert.isTrue(has(true, 3));
		Assert.isTrue(has(true, 3.2));
		Assert.isFalse(has(true, 2, "ARB_instanced_arrays"));
		Assert.isFalse(has(false, 3));
		Assert.isFalse(has(false, 3.2));
		Assert.isTrue(has(false, 3.3));
		Assert.isTrue(has(false, 4.6));
		Assert.isTrue(has(false, 2.1, "ARB_instanced_arrays"));
		Assert.isTrue(@:privateAccess Context3D.__hasInstancedArrays(false, 2.1, ["ARB_instanced_arrays"]));
		Assert.isFalse(has(false, 2.1, "ARB_texture_rg"));
		#end
		Assert.pass();
	}

	public function test_profile()
	{
		#if !flash
		Assert.equals(isSupported(), context != null);
		#end
		if (skip()) return;
		#if flash
		Assert.equals("standardExtended", Std.string(context.profile));
		#else
		Assert.isTrue(context.profile == STANDARD_EXTENDED);
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_profile_limits()
	{
		#if !flash
		if (skip()) return;

		// The profile promises the constants of AGAL 3, beside the one that OpenFL adds
		@:privateAccess
		{
			var vertex = context.__maxVertexConstants;
			var fragment = context.__maxFragmentConstants;
			Assert.isTrue(vertex > 250);
			Assert.isTrue(fragment >= 200);

			// Not every version of OpenGL knows these, and the number is up to chance then
			var gl = context.gl;
			gl.getError();
			var vectors:Int = gl.getParameter(gl.MAX_VERTEX_UNIFORM_VECTORS);
			if (gl.getError() == 0 && vectors > 0) Assert.equals(vectors, vertex);
			vectors = gl.getParameter(gl.MAX_FRAGMENT_UNIFORM_VECTORS);
			if (gl.getError() == 0 && vectors > 0) Assert.equals(vectors, fragment);

			function profileWith(vertex:Int, fragment:Int, requested:Context3DProfile):Context3DProfile
			{
				context.__maxVertexConstants = vertex;
				context.__maxFragmentConstants = fragment;
				context.__setProfile(requested);
				return context.profile;
			}

			Assert.isTrue(profileWith(251, 200, STANDARD_EXTENDED) == STANDARD_EXTENDED);
			Assert.isTrue(profileWith(250, 200, STANDARD_EXTENDED) == STANDARD);
			Assert.isTrue(profileWith(251, 199, STANDARD_EXTENDED) == STANDARD);
			Assert.isTrue(profileWith(251, 200, BASELINE) == STANDARD);
			Assert.isTrue(profileWith(vertex, fragment, STANDARD_EXTENDED) == STANDARD_EXTENDED);
		}
		#end
		Assert.pass();
	}

	public function test_createVertexBufferForInstances()
	{
		if (skip()) return;

		var memory = context.totalGPUMemory;
		var buffer = context.createVertexBufferForInstances(4, 3, 1);
		Assert.isOfType(buffer, VertexBuffer3D);
		Assert.equals(48, context.totalGPUMemory - memory);
		buffer.dispose();
		Assert.equals(0, context.totalGPUMemory - memory);

		Assert.notNull(context.createVertexBufferForInstances(65535, 1, 0x7FFFFFFF, DYNAMIC_DRAW));
		Assert.notNull(context.createVertexBufferForInstances(1, 64, 1, STATIC_DRAW));
	}

	public function test_createVertexBufferForInstances_errors()
	{
		if (skip()) return;

		function error(numVertices:Int, data32PerVertex:Int, instancesPerElement:Int):String
		{
			return errorOf(function() context.createVertexBufferForInstances(numVertices, data32PerVertex, instancesPerElement));
		}

		Assert.equals("Error 3784", error(4, 4, 0));
		Assert.equals("Error 3784", error(4, 4, -1));
		Assert.equals("ArgumentError 3671", error(0, 4, 1));
		Assert.equals("ArgumentError 3671", error(4, 0, 1));
		Assert.equals("ArgumentError 3670", error(65536, 1, 1));
		Assert.equals("ArgumentError 3670", error(4, 65, 1));
		Assert.equals("Error 2004", error(-1, 4, 1));
		Assert.equals("Error 2004", error(4, -1, 1));

		// The order in which they are checked
		Assert.equals("Error 2004", error(-1, 65, 0));
		Assert.equals("Error 3784", error(0, 0, 0));
		Assert.equals("Error 3784", error(65537, 4, 0));
		Assert.equals("ArgumentError 3670", error(0, 65, 1));
		Assert.equals("ArgumentError 3670", error(65536, 0, 1));
	}

	public function test_drawTrianglesInstanced()
	{
		if (skip()) return;

		var offsets:Array<Float> = [0, 0, 0.25, 0, 0.5, -0.25, 0.75, 0, 1, -0.5, 1.25, 0];
		var colors = createInstances([
			1, 0, 0, 1,
			0, 1, 0, 1,
			0, 0, 1, 1,
			1, 1, 0, 1,
			0, 1, 1, 1,
			1, 0, 1, 1
		], 4);
		var expected = [
			"0,0=FF0000 1,0=00FF00 3,0=FFFF00 5,0=FF00FF 2,1=0000FF 4,2=00FFFF",
			"0,0=FF0000 1,0=0000FF 2,1=00FFFF",
			"0,0=FF0000 1,0=FFFF00"
		];

		context.setVertexBufferAt(2, colors, 0, FLOAT_4);

		for (version in 1...4)
		{
			context.setProgram(createProgram(MOVE, version));

			for (instancesPerElement in 1...4)
			{
				context.setVertexBufferAt(1, createInstances(offsets, 2, instancesPerElement), 0, FLOAT_2);
				Assert.equals(expected[instancesPerElement - 1], drawInstanced(6));
			}
		}

		Assert.equals("0,0=FF0000", drawInstanced(1));
		Assert.equals("", drawInstanced(0));
	}

	public function test_drawTrianglesInstanced_offsetInBuffer()
	{
		if (skip()) return;

		// Two values to skip, then a position, and a color as bytes
		var data = new ByteArray();
		data.endian = Endian.LITTLE_ENDIAN;
		data.writeInt(0);
		for (i in 0...3)
		{
			data.writeFloat(9);
			data.writeFloat(i * 0.5);
			data.writeFloat(i * -0.25);
			for (j in 0...4)
			{
				data.writeByte(j == i || j == 3 ? 0xFF : 0);
			}
		}
		var buffer = context.createVertexBufferForInstances(3, 4, 1);
		buffer.uploadFromByteArray(data, 4, 0, 3);

		context.setProgram(createProgram(MOVE));
		context.setVertexBufferAt(1, buffer, 1, FLOAT_2);
		context.setVertexBufferAt(2, buffer, 3, BYTES_4);
		Assert.equals("0,0=FF0000 2,1=00FF00 4,2=0000FF", drawInstanced(3));
	}

	public function test_drawTrianglesInstanced_triangles()
	{
		if (skip()) return;

		// The quad, and one more below it
		var vertices = context.createVertexBuffer(8, 2);
		vertices.uploadFromArray([-1, 1, -0.75, 1, -1, 0.75, -0.75, 0.75, -1, 0.5, -0.75, 0.5, -1, 0.25, -0.75, 0.25], 0, 8);
		var both = context.createIndexBuffer(12);
		both.uploadFromArray([0, 1, 2, 2, 1, 3, 4, 5, 6, 6, 5, 7], 0, 12);
		context.setProgram(createProgram(MOVE_WHITE));
		context.setVertexBufferAt(0, vertices, 0, FLOAT_2);
		context.setVertexBufferAt(1, createInstances([0, 0, 0.5, 0], 2), 0, FLOAT_2);

		function draw(firstIndex:Int, numTriangles:Int):String
		{
			context.clear(0, 0, 0, 1);
			context.drawTrianglesInstanced(both, 2, firstIndex, numTriangles);
			return cells();
		}

		Assert.equals("0,0=FFFFFF 2,0=FFFFFF 0,2=FFFFFF 2,2=FFFFFF", draw(0, -1));
		Assert.equals("0,0=FFFFFF 2,0=FFFFFF 0,2=FFFFFF 2,2=FFFFFF", draw(0, 4));
		Assert.equals("0,0=FFFFFF 2,0=FFFFFF", draw(0, 2));
		Assert.equals("0,2=FFFFFF 2,2=FFFFFF", draw(6, 2));
		Assert.equals("", draw(0, 0));
		// All triangles, from an index that leaves too few
		Assert.equals("", draw(6, -1));
	}

	public function test_drawTrianglesInstanced_errors()
	{
		if (skip()) return;

		context.setProgram(createProgram(MOVE_WHITE));
		context.setVertexBufferAt(1, createInstances([0, 0, 0.25, 0, 0.5, 0], 2, 2), 0, FLOAT_2);

		// These do not need error checking
		Assert.equals("RangeError 2027", errorOf(function() context.drawTrianglesInstanced(indexBuffer, -1)));
		Assert.equals("RangeError 2027", errorOf(function() context.drawTrianglesInstanced(null, -1)));
		Assert.equals("TypeError 2007", errorOf(function() context.drawTrianglesInstanced(null, 1)));

		Assert.equals("0,0=FFFFFF 1,0=FFFFFF 2,0=FFFFFF", drawInstanced(6));
		Assert.equals("Error 3785", drawError(7));
		Assert.equals("Error 3602", drawError(2, -1));
		Assert.equals("Error 3602", drawError(2, 0, -2));
		Assert.equals("Error 3602", drawError(100, -1, 1));
		Assert.equals("RangeError 3603", drawError(2, 0, 3));
		Assert.equals("RangeError 3603", drawError(2, 4, 1));
		Assert.equals("RangeError 3603", drawError(2, 3));
		Assert.equals("RangeError 3603", drawError(2, 0, 0xFFFFFF));
		Assert.equals("Error 3602", drawError(2, 0, 0x1000000));
		Assert.equals("Error 3602", drawError(2, 0, 0x7FFFFFFF));
		Assert.equals("RangeError 3603", drawError(2, 0xFFFFFF, 0xFFFFFF));
		Assert.equals("Error 3602", drawError(2, 0x1000000, 0));
		Assert.equals("RangeError 3603", drawError(0, 0, 9));
		Assert.equals("RangeError 3603", drawError(100, 0, 9));
		Assert.equals("RangeError 3603", drawError(1, 7, 0));
		Assert.equals("none", drawError(1, 0, 0));
		Assert.equals("none", drawError(1, 6, 0));

		// Errors do not keep later draws from working
		context.enableErrorChecking = true;
		Assert.equals("0,0=FFFFFF 1,0=FFFFFF 2,0=FFFFFF", drawInstanced(6));
	}

	public function test_drawTrianglesInstanced_errorMessages()
	{
		if (skip()) return;

		#if !flash
		function message(numInstances:Int, firstIndex:Int, numTriangles:Int):String
		{
			try
			{
				context.drawTrianglesInstanced(indexBuffer, numInstances, firstIndex, numTriangles);
			}
			catch (e:openfl.errors.Error)
			{
				return e.message;
			}
			return null;
		}

		var instances = createInstances([0, 0], 2);
		context.setProgram(createProgram(MOVE_WHITE));
		context.setVertexBufferAt(1, instances, 0, FLOAT_2);
		context.enableErrorChecking = true;
		Assert.equals("Error #2027: Parameter numInstances must be a non-negative number; got -3.", message(-3, 0, -1));
		Assert.equals("Error #3602: Sanity check on parameters failed, 2 triangles and -4 index offset.", message(1, -4, -1));
		Assert.equals("Error #3603: Not enough indices in this buffer. 9 triangles at offset 3, but there are only 6 indices in buffer.", message(1, 3, 9));
		Assert.equals("Error #3785: Vertex buffer stream 1 does not contain enough elements for number of instances.", message(2, 0, -1));
		context.setVertexBufferAt(0, instances, 0, FLOAT_2);
		Assert.equals("Error #3792: Vertex buffer stream 0 for instances is improperly set at first index.", message(1, 0, -1));
		#end
		Assert.pass();
	}

	public function test_drawTrianglesInstanced_firstStream()
	{
		if (skip()) return;

		var instances = createInstances([0, 0], 2);
		context.setProgram(createProgram(MOVE_WHITE));
		context.setVertexBufferAt(0, instances, 0, FLOAT_2);
		context.setVertexBufferAt(1, quad, 0, FLOAT_2);
		Assert.equals("Error 3792", drawError(1));
		// Before the number of its elements, and after the indices
		Assert.equals("Error 3792", drawError(5));
		Assert.equals("RangeError 3603", drawError(1, 0, 9));
		// The first that is set, not the one at 0
		context.setVertexBufferAt(0, null);
		context.setVertexBufferAt(1, instances, 0, FLOAT_2);
		Assert.equals("Error 3792", drawError(1));
	}

	public function test_drawTrianglesInstanced_invalidStream()
	{
		if (skip()) return;

		context.setProgram(createProgram(MOVE_WHITE));
		var instances = context.createVertexBufferForInstances(1, 2, 1);
		context.setVertexBufferAt(1, instances, 0, FLOAT_2);
		Assert.equals("Error 3608", drawError(1));
		instances.uploadFromArray([0.25, 0], 0, 1);
		context.setVertexBufferAt(1, instances, 0, FLOAT_2);
		Assert.equals("1,0=FFFFFF", drawInstanced(1));
		#if !flash
		// AIR draws with a disposed buffer until another one is set. OpenGL may not.
		instances.dispose();
		Assert.equals("Error 3608", drawError(1));
		#end
	}

	public function test_drawTrianglesInstanced_withoutProgram()
	{
		if (skip()) return;

		var instances = createInstances([0, 0], 2);
		context.setVertexBufferAt(1, instances, 0, FLOAT_2);
		Assert.equals("Error 3600", drawError(1));
		// Before the other parameters and the buffers
		Assert.equals("Error 3600", drawError(0));
		Assert.equals("Error 3600", drawError(1, 0, -2));
		Assert.equals("Error 3600", drawError(1, 0, 9));
		Assert.equals("Error 3600", drawError(9));
		context.setVertexBufferAt(0, instances, 0, FLOAT_2);
		Assert.equals("Error 3600", drawError(1));
		context.setVertexBufferAt(0, quad, 0, FLOAT_2);
		context.setProgram(context.createProgram());
		Assert.equals("Error 3600", drawError(1));

		var program = createProgram(MOVE_WHITE);
		context.setProgram(program);
		Assert.equals("0,0=FFFFFF", drawInstanced(1));
		// A disposed program draws until another one is set
		program.dispose();
		context.enableErrorChecking = true;
		Assert.equals("0,0=FFFFFF", drawInstanced(1));

		// Other draws only have nothing to show
		context.enableErrorChecking = false;
		context.setProgram(null);
		Assert.equals("none", errorOf(function() context.drawTriangles(indexBuffer)));
	}

	public function test_drawTriangles_withoutClear()
	{
		if (skip()) return;

		#if !flash
		// The back buffer is cleared before the first draw of a frame, but a texture is not
		context.setProgram(createProgram("mov op, va0\nmov v0, va0.wwww"));
		for (i in 0...2)
		{
			context.clear(1, 0, 0, 1);
			context.present();
		}
		var texture = context.createTexture(64, 64, BGRA, true);
		context.setRenderToTexture(texture);
		context.clear(0, 1, 0, 1);
		context.present();
		context.setRenderToTexture(texture);
		context.drawTriangles(indexBuffer);
		Assert.isFalse(@:privateAccess context.__cleared);
		var gl = @:privateAccess context.gl;
		var pixel = new lime.utils.UInt8Array(4);
		gl.readPixels(32, 32, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, pixel);
		Assert.equals("0,255,0,255", [pixel[0], pixel[1], pixel[2], pixel[3]].join(","));
		context.setRenderToBackBuffer();
		context.drawTriangles(indexBuffer);
		Assert.isTrue(@:privateAccess context.__cleared);
		Assert.equals("0,0=FFFFFF", cells());
		context.drawTriangles(indexBuffer);
		Assert.equals("0,0=FFFFFF", cells());

		// Only the context of the stage clears the window
		var stage = Lib.current.stage;
		var renderer = @:privateAccess stage.__renderer;
		var cleared = @:privateAccess renderer.__cleared;
		@:privateAccess renderer.__cleared = false;
		context.present();
		context.drawTriangles(indexBuffer);
		Assert.isFalse(@:privateAccess renderer.__cleared);
		@:privateAccess stage.context3D.__prepareDraw();
		Assert.isTrue(@:privateAccess renderer.__cleared);
		#if html5
		// With the color of the stage, which is opaque
		Assert.equals(1, gl.getParameter(gl.COLOR_CLEAR_VALUE)[3]);
		#end
		@:privateAccess renderer.__cleared = cleared;
		#end
		Assert.pass();
	}

	#if !flash
	private function frontPixel():String
	{
		var gl = @:privateAccess context.gl;
		context.setRenderToTexture(@:privateAccess context.__frontBufferTexture);
		@:privateAccess context.__flushGLFramebuffer();
		var pixel = new lime.utils.UInt8Array(4);
		gl.readPixels(32, 32, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, pixel);
		context.setRenderToBackBuffer();
		return [pixel[0], pixel[1], pixel[2], pixel[3]].join(",");
	}

	public function test_presentWithoutClear()
	{
		if (skip()) return;

		// The picture stays, however often present() is called without a clear() or a draw
		context.clear(1, 0, 0, 1);
		context.present();
		Assert.equals("255,0,0,255", frontPixel());
		context.present();
		Assert.equals("255,0,0,255", frontPixel());
		context.present();
		Assert.equals("255,0,0,255", frontPixel());
		context.clear(0, 1, 0, 1);
		context.present();
		Assert.equals("0,255,0,255", frontPixel());

		// New buffers have no picture yet
		context.configureBackBuffer(32, 32, 0, true);
		context.configureBackBuffer(64, 64, 0, true);
		context.present();
		Assert.equals("0,0,0,0", frontPixel());
	}
	#end

	public function test_drawTrianglesInstanced_withoutInstances()
	{
		if (skip()) return;

		var offsets = context.createVertexBuffer(4, 2);
		offsets.uploadFromArray([0.5, 0, 0.5, 0, 0.5, 0, 0.5, 0], 0, 4);
		context.setProgram(createProgram(MOVE_WHITE));
		context.setVertexBufferAt(1, offsets, 0, FLOAT_2);
		Assert.equals("2,0=FFFFFF", drawInstanced(3));
	}

	public function test_drawTriangles_part()
	{
		if (skip()) return;

		// The quad, and one more below it
		var vertices = context.createVertexBuffer(8, 2);
		vertices.uploadFromArray([-1, 1, -0.75, 1, -1, 0.75, -0.75, 0.75, -1, 0.5, -0.75, 0.5, -1, 0.25, -0.75, 0.25], 0, 8);
		var both = context.createIndexBuffer(12);
		both.uploadFromArray([0, 1, 2, 2, 1, 3, 4, 5, 6, 6, 5, 7], 0, 12);
		context.setProgram(createProgram("mov op, va0\nmov v0, va0.wwww"));
		context.setVertexBufferAt(0, vertices, 0, FLOAT_2);

		function draw(firstIndex:Int, numTriangles:Int):String
		{
			context.clear(0, 0, 0, 1);
			context.drawTriangles(both, firstIndex, numTriangles);
			return cells();
		}

		Assert.equals("0,0=FFFFFF 0,2=FFFFFF", draw(0, -1));
		Assert.equals("0,0=FFFFFF", draw(0, 2));
		Assert.equals("0,2=FFFFFF", draw(6, 2));
	}

	public function test_drawTriangles_withInstances()
	{
		if (skip()) return;

		// Each corner moves by an element of its own: the quad becomes slanted
		var instances = createInstances([0.25, 0, 0.5, 0, 0.75, 0, 1, 0], 2);
		context.setProgram(createProgram(MOVE_WHITE));

		function draw():String
		{
			context.clear(0, 0, 0, 1);
			context.drawTriangles(indexBuffer);
			return cells();
		}

		context.setVertexBufferAt(1, instances, 0, FLOAT_2);
		Assert.equals("2,0=FFFFFF 3,0=FFFFFF", draw());
		Assert.equals("1,0=FFFFFF 2,0=FFFFFF 3,0=FFFFFF", drawInstanced(3));
		Assert.equals("2,0=FFFFFF 3,0=FFFFFF", draw());

		// Nothing is left of an instance buffer in the input that it was set for
		var offsets = context.createVertexBuffer(4, 2);
		offsets.uploadFromArray([0.25, 0, 0.5, 0, 0.75, 0, 1, 0], 0, 4);
		context.setVertexBufferAt(1, offsets, 0, FLOAT_2);
		Assert.equals("2,0=FFFFFF 3,0=FFFFFF", drawInstanced(3));
	}

	public function test_instanceID()
	{
		if (skip()) return;

		context.setProgramConstantsFromArray(VERTEX, 1, [0.25, 0, 0, 0, 0.2, 0.2, 0.2, 0, 0, 0, 0, 1]);

		for (version in 1...4)
		{
			context.setProgram(createProgram(NUMBERED, version));
			Assert.equals("1,0=333333 2,0=666666 3,0=999999 4,0=CCCCCC", drawInstanced(5));
		}

		// Each call starts at 0
		context.clear(1, 0, 0, 1);
		context.drawTrianglesInstanced(indexBuffer, 3);
		context.drawTrianglesInstanced(indexBuffer, 2);
		Assert.equals("1,0=333333 2,0=666666 3,0=FF0000", cells().split(" ").slice(0, 3).join(" "));

		#if !flash
		// AIR reads unset memory here
		context.clear(1, 0, 0, 1);
		context.drawTriangles(indexBuffer);
		Assert.equals("1,0=FF0000 2,0=FF0000", cells().split(" ").slice(0, 2).join(" "));
		#end
	}

	public function test_instanceID_components()
	{
		if (skip()) return;

		context.setProgramConstantsFromArray(VERTEX, 1, [0.25, 0, 0, 0, 0.2, 0.2, 0.2, 0, 0, 0, 0, 1]);

		for (component in ["y", "z", "w"])
		{
			context.setProgram(createProgram(StringTools.replace(NUMBERED, "iid.x,", "iid." + component + ","), 3));
			Assert.equals("1,0=333333 2,0=666666", drawInstanced(3));
		}

		// There is only one, whatever the number of its register is, which the assembler does not write
		var vertexProgram = new AGALMiniAssembler().assemble("vertex", NUMBERED, 3);
		vertexProgram[15] = 5;
		var program = context.createProgram();
		program.upload(vertexProgram, new AGALMiniAssembler().assemble("fragment", "mov oc, v0", 3));
		context.setProgram(program);
		Assert.equals("1,0=333333 2,0=666666", drawInstanced(3));
	}

	public function test_instanceID_many()
	{
		if (skip()) return;

		// A tenth of a pixel for each instance: only the numbers from 280 on reach the middle of cell 4
		context.setProgramConstantsFromArray(VERTEX, 1, [0.1 / 32, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1]);
		context.setProgram(createProgram(NUMBERED, 3));
		Assert.equals("0,0=FFFFFF", drawInstanced(2));
		Assert.equals("0,0=FFFFFF 1,0=FFFFFF 2,0=FFFFFF 3,0=FFFFFF", drawInstanced(256));
		Assert.equals("0,0=FFFFFF 1,0=FFFFFF 2,0=FFFFFF 3,0=FFFFFF 4,0=FFFFFF", drawInstanced(300));
		Assert.equals("0,0=FFFFFF", drawInstanced(2));
	}

	public function test_instanceID_asAddress()
	{
		if (skip()) return;

		context.setProgramConstantsFromArray(VERTEX, 4, [0, 0, 0, 0, 0.5, -0.25, 0, 0, 1, -0.5, 0, 0]);
		context.setProgram(createProgram("add op, va0, vc[iid.x+4]\nmov v0, va0.wwww", 3));
		Assert.equals("0,0=FFFFFF 2,1=FFFFFF 4,2=FFFFFF", drawInstanced(3));
	}

	public function test_instanceID_withLastStream()
	{
		if (skip()) return;

		context.setProgramConstantsFromArray(VERTEX, 1, [0.25, 0, 0, 0]);
		context.setProgram(createProgram("mul vt0, iid.x, vc1\nadd op, va0, vt0\nmov v0, va15", 3));
		context.setVertexBufferAt(15, createInstances([1, 0, 0, 1, 0, 1, 0, 1], 4), 0, FLOAT_4);
		Assert.equals("0,0=FF0000 1,0=00FF00", drawInstanced(2));
		context.setVertexBufferAt(15, null);
	}

	public function test_instanceID_beforeLastStream()
	{
		if (skip()) return;

		// A buffer in the last input is read once for each vertex again after a draw that read the instance id
		context.setProgramConstantsFromArray(VERTEX, 1, [0.25, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1]);
		context.setProgram(createProgram(NUMBERED, 3));
		Assert.equals("0,0=FFFFFF 1,0=FFFFFF", drawInstanced(2));

		var offsets = context.createVertexBuffer(4, 2);
		offsets.uploadFromArray([0.25, 0, 0.5, 0, 0.75, 0, 1, 0], 0, 4);
		context.setProgram(createProgram("mul vt0, va15, vc0\nadd op, va0, vt0\nmov v0, va0.wwww", 3));
		context.setVertexBufferAt(15, offsets, 0, FLOAT_2);
		context.clear(0, 0, 0, 1);
		context.drawTriangles(indexBuffer);
		Assert.equals("2,0=FFFFFF 3,0=FFFFFF", cells());
		context.setVertexBufferAt(15, null);
	}

	public function test_instanceID_keepsStreams()
	{
		if (skip()) return;

		context.setProgramConstantsFromArray(VERTEX, 1, [0.25, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1]);
		var moved = createProgram(MOVE);
		var numbered = createProgram("mul vt0, iid.x, vc1\nadd vt0, vt0, va0\nadd op, vt0, va1.zzzz\nmov v0, va2", 3);
		context.setVertexBufferAt(1, createInstances([0, 0, 1, 0], 2), 0, FLOAT_2);
		context.setVertexBufferAt(2, createInstances([1, 0, 0, 1, 0, 1, 0, 1], 4), 0, FLOAT_4);

		context.setProgram(moved);
		Assert.equals("0,0=FF0000 4,0=00FF00", drawInstanced(2));
		context.setProgram(numbered);
		Assert.equals("0,0=FF0000 1,0=00FF00", drawInstanced(2));
		context.setProgram(moved);
		Assert.equals("0,0=FF0000 4,0=00FF00", drawInstanced(2));

		#if !flash
		// Inputs that the program with the instance id does not have. AIR does not draw with them set (error 3607).
		context.setProgram(createProgram(NUMBERED, 3));
		Assert.equals("0,0=FFFFFF 1,0=FFFFFF", drawInstanced(2));
		context.setProgram(moved);
		Assert.equals("0,0=FF0000 4,0=00FF00", drawInstanced(2));
		#end
	}

	public function test_instanceID_withoutInstances()
	{
		if (skip()) return;

		#if !flash
		// 0 for every vertex, also when the last input had a buffer for the program before. AIR reads unset memory.
		context.setProgramConstantsFromArray(VERTEX, 1, [0.25, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1]);
		context.setProgram(createProgram("mul vt0, va15, vc0\nadd op, va0, vt0\nmov v0, va0.wwww", 3));
		var offsets = context.createVertexBuffer(4, 2);
		offsets.uploadFromArray([1, 0, 1, 0, 1, 0, 1, 0], 0, 4);
		context.setVertexBufferAt(15, offsets, 0, FLOAT_2);
		context.clear(0, 0, 0, 1);
		context.drawTriangles(indexBuffer);
		Assert.equals("4,0=FFFFFF", cells());
		context.setProgram(createProgram(NUMBERED, 3));
		context.clear(0, 0, 0, 1);
		context.drawTriangles(indexBuffer);
		Assert.equals("0,0=FFFFFF", cells());
		Assert.equals(0, @:privateAccess context.gl.getError());
		context.setVertexBufferAt(15, null);
		#end
		Assert.pass();
	}

	public function test_upload_part_first()
	{
		if (skip()) return;

		// Neither half replaces the other one
		var instances = context.createVertexBufferForInstances(4, 2, 1);
		context.setProgram(createProgram(MOVE_WHITE));
		instances.uploadFromArray([0, 0, 0.25, 0], 0, 2);
		instances.uploadFromArray([0.5, 0, 0.75, 0], 2, 2);
		context.setVertexBufferAt(1, instances, 0, FLOAT_2);
		Assert.equals("0,0=FFFFFF 1,0=FFFFFF 2,0=FFFFFF 3,0=FFFFFF", drawInstanced(4));
	}

	public function test_upload_part()
	{
		if (skip()) return;

		var instances = context.createVertexBufferForInstances(4, 2, 1);
		context.setProgram(createProgram(MOVE_WHITE));

		function draw():String
		{
			context.setVertexBufferAt(1, instances, 0, FLOAT_2);
			return drawInstanced(4);
		}

		instances.uploadFromArray([0, 0, 0.25, 0, 0.5, 0, 0.75, 0], 0, 4);
		Assert.equals("0,0=FFFFFF 1,0=FFFFFF 2,0=FFFFFF 3,0=FFFFFF", draw());
		instances.uploadFromVector(Vector.ofArray([0.0, -1, 0.25, -1]), 0, 2);
		Assert.equals("2,0=FFFFFF 3,0=FFFFFF 0,4=FFFFFF 1,4=FFFFFF", draw());
		// The data is read from its start
		instances.uploadFromArray([0, -0.5, 0.25, -0.5], 2, 2);
		Assert.equals("0,2=FFFFFF 1,2=FFFFFF 0,4=FFFFFF 1,4=FFFFFF", draw());
		// Only as much of it as is asked for
		instances.uploadFromVector(Vector.ofArray([1, -0.5, 1.25, -0.5, 9, 9]), 1, 2);
		Assert.equals("1,2=FFFFFF 4,2=FFFFFF 5,2=FFFFFF 0,4=FFFFFF", draw());
		instances.uploadFromArray([1, -0.5], 1, 0);
		Assert.equals("1,2=FFFFFF 4,2=FFFFFF 5,2=FFFFFF 0,4=FFFFFF", draw());

		var data = new ByteArray();
		data.endian = Endian.LITTLE_ENDIAN;
		for (value in [9, 9, 1.5, -1.5])
		{
			data.writeFloat(value);
		}
		instances.uploadFromByteArray(data, 8, 3, 1);
		Assert.equals("4,2=FFFFFF 5,2=FFFFFF 0,4=FFFFFF 6,6=FFFFFF", draw());
	}

	public function test_upload_part_ofVertices()
	{
		if (skip()) return;

		// The offsets of the corners, which are all the same once both halves are there
		var offsets = context.createVertexBuffer(4, 2);
		context.setProgram(createProgram(MOVE_WHITE));

		function draw():String
		{
			context.setVertexBufferAt(1, offsets, 0, FLOAT_2);
			context.clear(0, 0, 0, 1);
			context.drawTriangles(indexBuffer);
			return cells();
		}

		offsets.uploadFromArray([0.5, 0, 0.5, 0], 2, 2);
		offsets.uploadFromArray([0.5, 0, 0.5, 0], 0, 2);
		Assert.equals("2,0=FFFFFF", draw());
		offsets.uploadFromVector(Vector.ofArray([1.0, 0, 1, 0, 1, 0, 1, 0]), 0, 4);
		Assert.equals("4,0=FFFFFF", draw());
	}

	public function test_upload_ofNoVertices()
	{
		if (skip()) return;

		context.setProgram(createProgram(MOVE_WHITE));

		for (method in ["vector", "array", "bytes"])
		{
			function upload(buffer:VertexBuffer3D, data:Array<Float>, startVertex:Int, numVertices:Int):Void
			{
				switch (method)
				{
					case "vector":
						buffer.uploadFromVector(Vector.ofArray(data), startVertex, numVertices);
					case "array":
						buffer.uploadFromArray(data, startVertex, numVertices);
					default:
						var bytes = new ByteArray();
						bytes.endian = Endian.LITTLE_ENDIAN;
						for (value in data)
						{
							bytes.writeFloat(value);
						}
						buffer.uploadFromByteArray(bytes, 0, startVertex, numVertices);
				}
			}

			// It changes nothing, also as the first upload
			var instances = context.createVertexBufferForInstances(2, 2, 1);
			upload(instances, [0.5, 0], 0, 0);
			upload(instances, [0.5, 0], 1, 0);
			upload(instances, [0, 0, 0.25, 0], 0, 2);
			context.setVertexBufferAt(1, instances, 0, FLOAT_2);
			Assert.equals("0,0=FFFFFF 1,0=FFFFFF", drawInstanced(2));
			upload(instances, [0.5, 0], 0, 0);
			upload(instances, [0.5, 0], 1, 0);
			Assert.equals("0,0=FFFFFF 1,0=FFFFFF", drawInstanced(2));

			// The least there is to upload
			instances = context.createVertexBufferForInstances(2, 1, 1);
			upload(instances, [0, 0.25], 0, 2);
			upload(instances, [0.5], 0, 1);
			context.setVertexBufferAt(1, instances, 0, FLOAT_1);
			Assert.equals("1,0=FFFFFF 2,0=FFFFFF", drawInstanced(2));
		}
	}

	// A quad for each of the cells of the first two rows, whose number is also the number of the quad
	private function setCells():Void
	{
		var data:Array<Float> = [];
		for (i in 0...16)
		{
			var x = -1 + (i % 8) * 0.25;
			var y = 1 - Std.int(i / 8) * 0.25;
			data = data.concat([x, y, x + 0.25, y, x, y - 0.25, x + 0.25, y - 0.25]);
		}
		var vertices = context.createVertexBuffer(64, 2);
		vertices.uploadFromArray(data, 0, 64);
		context.setProgram(createProgram("mov op, va0\nmov v0, va0.wwww"));
		context.setVertexBufferAt(0, vertices, 0, FLOAT_2);
	}

	private function indicesOf(quads:Array<Int>):Array<UInt>
	{
		var indices:Array<UInt> = [];
		for (i in quads)
		{
			indices = indices.concat([i * 4, i * 4 + 1, i * 4 + 2, i * 4 + 2, i * 4 + 1, i * 4 + 3]);
		}
		return indices;
	}

	private function bytesOf(indices:Array<UInt>, byteOffset:Int):ByteArray
	{
		var bytes = new ByteArray();
		bytes.endian = Endian.LITTLE_ENDIAN;
		for (i in 0...byteOffset)
		{
			bytes.writeByte(5);
		}
		for (index in indices)
		{
			bytes.writeShort(index);
		}
		return bytes;
	}

	private function uploadIndices(buffer:IndexBuffer3D, method:String, quads:Array<Int>, startOffset:Int, count:Int):Void
	{
		var indices = indicesOf(quads);
		switch (method)
		{
			case "vector":
				buffer.uploadFromVector(Vector.ofArray(indices), startOffset, count);
			case "array":
				buffer.uploadFromArray(indices, startOffset, count);
			default:
				buffer.uploadFromByteArray(bytesOf(indices, 0), 0, startOffset, count);
		}
	}

	// The numbers of the quads that are drawn
	private function drawnQuads(buffer:IndexBuffer3D):String
	{
		context.clear(0, 0, 0, 1);
		context.drawTriangles(buffer);
		#if !flash
		Assert.equals(0, @:privateAccess context.gl.getError());
		#end
		return cellNumbers();
	}

	private function cellNumbers():String
	{
		var drawn = cells();
		if (drawn == "") return "";
		return [
			for (cell in drawn.split(" "))
			{
				Assert.equals("=FFFFFF", cell.substr(3));
				Std.parseInt(cell.charAt(0)) + Std.parseInt(cell.charAt(2)) * 8;
			}
		].join(" ");
	}

	public function test_upload_part_ofIndices()
	{
		if (skip()) return;

		setCells();
		var usages:Array<Context3DBufferUsage> = [STATIC_DRAW, DYNAMIC_DRAW];

		for (usage in usages)
		{
			for (method in ["vector", "array", "bytes"])
			{
				var buffer = context.createIndexBuffer(24, usage);

				function draw(quads:Array<Int>, startOffset:Int, count:Int):String
				{
					uploadIndices(buffer, method, quads, startOffset, count);
					return drawnQuads(buffer);
				}

				Assert.equals("0 1 2 3", draw([0, 1, 2, 3], 0, 24));
				Assert.equals("1 2 3 8", draw([8], 0, 6));
				// The data is read from its start
				Assert.equals("1 3 8 9", draw([9], 12, 6));
				Assert.equals("1 8 10 11", draw([10, 11], 12, 12));
				// Only as much of it as is asked for
				Assert.equals("4 8 10 11", draw([4, 5], 6, 6));
				Assert.equals("4 5 10 11", draw([5, 6, 7], 0, 6));
				Assert.equals("4 5 10 11", draw([8], 0, 0));
				Assert.equals("4 5 10 11", draw([8], 6, 0));
				Assert.equals("4 5 10 11", draw([8], 24, 0));
				Assert.equals("0 1 2 3", draw([0, 1, 2, 3, 4], 0, 24));
			}
		}
	}

	public function test_upload_part_ofIndices_fromByteArray()
	{
		if (skip()) return;

		setCells();
		var buffer = context.createIndexBuffer(24);
		uploadIndices(buffer, "bytes", [0, 1, 2, 3], 0, 24);
		// The offset is in bytes, and only of the data
		buffer.uploadFromByteArray(bytesOf(indicesOf([8]), 4), 4, 6, 6);
		Assert.equals("0 2 3 8", drawnQuads(buffer));
		buffer.uploadFromByteArray(bytesOf(indicesOf([8, 9]), 0), 12, 0, 6);
		Assert.equals("2 3 8 9", drawnQuads(buffer));
		buffer.uploadFromByteArray(bytesOf(indicesOf([10]), 2), 2, 18, 6);
		Assert.equals("2 8 9 10", drawnQuads(buffer));
	}

	public function test_upload_part_ofIndices_first()
	{
		if (skip()) return;

		setCells();

		for (method in ["vector", "array", "bytes"])
		{
			var buffer = context.createIndexBuffer(24);
			uploadIndices(buffer, method, [9], 0, 0);
			uploadIndices(buffer, method, [3], 18, 6);
			#if !flash
			// AIR draws nothing before it has every index (error 3601)
			Assert.equals("3", drawnQuads(buffer));
			#end
			uploadIndices(buffer, method, [0], 0, 6);
			#if !flash
			Assert.equals("0 3", drawnQuads(buffer));
			#end
			uploadIndices(buffer, method, [1, 2], 6, 12);
			Assert.equals("0 1 2 3", drawnQuads(buffer));

			buffer = context.createIndexBuffer(24);
			uploadIndices(buffer, method, [0, 1, 2], 0, 18);
			uploadIndices(buffer, method, [8, 9], 12, 12);
			Assert.equals("0 1 8 9", drawnQuads(buffer));
		}

		// Not at the start of a triangle
		var buffer = context.createIndexBuffer(24);
		buffer.uploadFromArray(indicesOf([8, 9, 10, 11]).slice(1), 1, 23);
		buffer.uploadFromArray([32], 0, 1);
		Assert.equals("8 9 10 11", drawnQuads(buffer));
	}

	#if !flash
	public function test_hasUInt32Indices()
	{
		function has(isOpenGLES:Bool, version:Float, ?extension:String):Bool
		{
			return @:privateAccess Context3D.__hasUInt32Indices(isOpenGLES, version, extension == null ? [] : ["ARB_sync", extension]);
		}

		Assert.isTrue(has(false, 2.1));
		Assert.isTrue(has(false, 4.6));
		Assert.isFalse(has(true, 2));
		Assert.isFalse(has(true, 2, "OES_packed_depth_stencil"));
		Assert.isTrue(has(true, 2, "OES_element_index_uint"));
		Assert.isTrue(has(true, 3));
	}

	public function test_indexBufferFormat()
	{
		if (skip()) return;

		if (!@:privateAccess context.__getUInt32Indices())
		{
			var memoryUsage = context.totalGPUMemory;
			Assert.raises(function() context.createIndexBuffer(6, STATIC_DRAW, UINT32), openfl.errors.Error);
			Assert.equals(memoryUsage, context.totalGPUMemory);
			Assert.notNull(context.createIndexBuffer(6, STATIC_DRAW, UINT16));
			return;
		}

		// Quads 0 to 7 are in the first row, and quads 16384 to 16391, whose vertices start at 65536, in the third
		setCells();
		var vertices = context.createVertexBuffer(65536 + 32, 2);
		for (row in 0...2)
		{
			var data:Array<Float> = [];
			for (i in 0...8)
			{
				var x = -1 + i * 0.25;
				var y = 1 - row * 0.5;
				data = data.concat([x, y, x + 0.25, y, x, y - 0.25, x + 0.25, y - 0.25]);
			}
			vertices.uploadFromArray(data, row * 65536, 32);
		}
		context.setVertexBufferAt(0, vertices, 0, FLOAT_2);

		for (method in ["vector", "array", "bytes"])
		{
			var memoryUsage = context.totalGPUMemory;
			var buffer = context.createIndexBuffer(24, STATIC_DRAW, UINT32);
			Assert.equals(memoryUsage + 96, context.totalGPUMemory);

			function draw(quads:Array<Int>, startOffset:Int, count:Int):String
			{
				if (method == "bytes")
				{
					// The offset is in bytes, and need not be a multiple of four
					var bytes = new ByteArray();
					bytes.endian = Endian.LITTLE_ENDIAN;
					bytes.writeShort(5);
					for (index in indicesOf(quads))
					{
						bytes.writeUnsignedInt(index);
					}
					buffer.uploadFromByteArray(bytes, 2, startOffset, count);
				}
				else
				{
					uploadIndices(buffer, method, quads, startOffset, count);
				}
				return drawnQuads(buffer);
			}

			Assert.equals("7", draw([7], 18, 6));
			Assert.equals("0 1 16 17", draw([0, 1, 16384, 16385], 0, 24));
			Assert.equals("0 1 17 18", draw([16386], 12, 6));
			Assert.equals("1 17 18 23", draw([16391], 0, 6));

			// From the second quad on
			context.clear(0, 0, 0, 1);
			context.drawTriangles(buffer, 6, 4);
			Assert.equals("1 18", cellNumbers());

			if (@:privateAccess context.__instancedArrays != null)
			{
				context.clear(0, 0, 0, 1);
				context.drawTrianglesInstanced(buffer, 1, 12, 4);
				Assert.equals("17 18", cellNumbers());
			}

			buffer.dispose();
			Assert.equals(memoryUsage, context.totalGPUMemory);
		}

		#if lime
		var buffer = context.createIndexBuffer(6, STATIC_DRAW, UINT32);
		buffer.uploadFromTypedArray(new lime.utils.UInt32Array([for (index in indicesOf([16387])) index]));
		Assert.equals("19", drawnQuads(buffer));
		#end

		// The default has the low 16 bits of each index, like Flash
		var short = context.createIndexBuffer(6);
		short.uploadFromArray(indicesOf([16387]), 0, 6);
		Assert.equals("3", drawnQuads(short));
	}
	#end

	public function test_upload_part_ofIndices_betweenDraws()
	{
		if (skip()) return;

		// Each draw has the indices of its own time
		setCells();
		var buffer = context.createIndexBuffer(24);
		buffer.uploadFromArray(indicesOf([0, 1, 2, 3]), 0, 24);
		context.clear(0, 0, 0, 1);
		context.drawTriangles(buffer);
		buffer.uploadFromArray(indicesOf([8]), 6, 6);
		context.drawTriangles(buffer);
		buffer.uploadFromArray(indicesOf([9]), 6, 6);
		context.drawTriangles(buffer);
		Assert.equals("0 1 2 3 8 9", cellNumbers());
	}

	#if flash
	@Ignored
	#end
	public function test_upload_slices()
	{
		// AIR refuses a part that goes past the end of the buffer (error 3669). OpenFL takes the slice of the data that
		// starts there, so that an array can be shared by smaller buffers.
		#if !flash
		if (skip()) return;

		setCells();

		for (method in ["vector", "array", "bytes"])
		{
			var slice = context.createIndexBuffer(12);
			uploadIndices(slice, method, [0, 1, 2, 3, 8, 9], 12, 12);
			Assert.equals("2 3", drawnQuads(slice));
			uploadIndices(slice, method, [0, 1, 2, 3, 8, 9], 24, 12);
			Assert.equals("8 9", drawnQuads(slice));
			// The part need not start past the end
			uploadIndices(slice, method, [0, 1, 2, 3, 8, 9], 6, 12);
			Assert.equals("1 2", drawnQuads(slice));
			uploadIndices(slice, method, [0, 1, 2, 3, 8, 9], 18, 6);
			Assert.equals("2 3", drawnQuads(slice));
			// One that ends with the buffer is a part of it
			uploadIndices(slice, method, [10], 6, 6);
			Assert.equals("3 10", drawnQuads(slice));
			Assert.equals(0, @:privateAccess context.gl.getError());
		}

		context.setProgram(createProgram(MOVE_WHITE));
		var offsets:Array<Float> = [0, 0, 0.25, 0, 0.5, 0, 0.75, 0, 0, -0.25, 0.25, -0.25];
		var bytes = new ByteArray();
		bytes.endian = Endian.LITTLE_ENDIAN;
		bytes.writeFloat(9);
		for (value in offsets)
		{
			bytes.writeFloat(value);
		}

		for (method in 0...3)
		{
			var slice = context.createVertexBufferForInstances(2, 2, 1);

			function draw(startVertex:Int, numVertices:Int):String
			{
				if (method == 0) slice.uploadFromVector(Vector.ofArray(offsets), startVertex, numVertices);
				else if (method == 1) slice.uploadFromArray(offsets, startVertex, numVertices);
				else
					slice.uploadFromByteArray(bytes, 4, startVertex, numVertices);
				context.setVertexBufferAt(1, slice, 0, FLOAT_2);
				return drawInstanced(2);
			}

			Assert.equals("2,0=FFFFFF 3,0=FFFFFF", draw(2, 2));
			Assert.equals("0,1=FFFFFF 1,1=FFFFFF", draw(4, 2));
			Assert.equals("1,0=FFFFFF 2,0=FFFFFF", draw(1, 2));
			Assert.equals("2,0=FFFFFF 3,0=FFFFFF", draw(3, 1));
			Assert.equals("0,0=FFFFFF 3,0=FFFFFF", draw(1, 1));
		}
		#end
		Assert.pass();
	}

	public function test_constants()
	{
		if (skip()) return;

		// What AGAL 3 has: 250 constants in a vertex program and 200 in a fragment program
		var program = context.createProgram();
		var fragmentProgram = new AGALMiniAssembler().assemble("fragment", "mov ft0, fc0\nadd ft0, ft0, fc199\nmov oc, ft0", 3);
		context.setProgramConstantsFromArray(VERTEX, 248, [0.25, 0, 0, 0, 0.5, 0, 0, 0]);
		context.setProgramConstantsFromVector(FRAGMENT, 199, Vector.ofArray([1.0, 0, 0, 1]));
		context.setProgramConstantsFromArray(FRAGMENT, 0, [0, 0, 1, 0]);

		program.upload(new AGALMiniAssembler().assemble("vertex", "add op, va0, vc249", 3), fragmentProgram);
		context.setProgram(program);
		Assert.equals("2,0=FF00FF", drawInstanced(1));

		// The number of a constant from a register. AIR takes offsets up to 127.
		for (offset in [2, 100, 127])
		{
			program = context.createProgram();
			program.upload(new AGALMiniAssembler().assemble("vertex", "mov vt1, vc1\nadd op, va0, vc[vt1.x+" + offset + "]", 3), fragmentProgram);
			context.setProgram(program);
			context.setProgramConstantsFromArray(VERTEX, 1, [248 - offset, 0, 0, 0]);
			Assert.equals("1,0=FF00FF", drawInstanced(1), "offset " + offset);
			context.setProgramConstantsFromArray(VERTEX, 1, [249 - offset, 0, 0, 0]);
			Assert.equals("2,0=FF00FF", drawInstanced(1), "offset " + offset);
		}
	}

	public function test_uploadSources()
	{
		if (skip()) return;

		#if !flash
		var program = context.createProgram(GLSL);
		var precision = #if html5 "precision mediump float;\n" #else "" #end;
		program.uploadSources(precision
			+ "attribute vec2 corner;\nattribute vec2 offset;\nattribute vec4 color;\nattribute float iid;\nvarying vec4 tint;\n"
			+ "void main() { tint = color; gl_Position = vec4(corner + offset, 0.0, 1.0); gl_Position.y = iid - gl_Position.y; }",
			precision
			+ "varying vec4 tint;\nvoid main() { gl_FragColor = tint; }");
		context.setVertexBufferAt(0, null);
		context.setProgram(program);
		// Every order of the inputs works
		context.setVertexBufferAt(program.getAttributeIndex("offset"), createInstances([0, 0, 0.5, -0.25], 2), 0, FLOAT_2);
		context.setVertexBufferAt(program.getAttributeIndex("color"), createInstances([1, 0, 0, 1, 0, 1, 0, 1], 4), 0, FLOAT_4);
		context.setVertexBufferAt(program.getAttributeIndex("corner"), quad, 0, FLOAT_2);
		// A name of its own, not the instance id of AGAL
		context.setVertexBufferAt(program.getAttributeIndex("iid"), createInstances([0, 0], 1), 0, FLOAT_1);
		Assert.equals("0,0=FF0000 2,1=00FF00", drawInstanced(2));
		#end
		Assert.pass();
	}

	@:timeout(20000)
	public function test_requestContext3DMatchingProfiles(async:Async)
	{
		if (!isSupported())
		{
			Assert.pass();
			async.done();
			return;
		}

		#if !flash
		// OpenFL gives the same context again
		var stage3D = Lib.current.stage.stage3Ds[0];
		var requests:Array<Vector<Context3DProfile>> = [
			Vector.ofArray(([BASELINE, STANDARD] : Array<Context3DProfile>)),
			Vector.ofArray(([BASELINE, STANDARD_EXTENDED, STANDARD] : Array<Context3DProfile>)),
			null,
			Vector.ofArray(([ENHANCED] : Array<Context3DProfile>))
		];
		var expected:Array<Context3DProfile> = [STANDARD, STANDARD_EXTENDED, STANDARD, STANDARD_EXTENDED];
		var onCreate:Event->Void = null;
		onCreate = function(_)
		{
			Assert.isTrue(stage3D.context3D.profile == expected.shift());
			requests.shift();
			if (requests.length > 0)
			{
				stage3D.requestContext3DMatchingProfiles(requests[0]);
				return;
			}
			stage3D.removeEventListener(Event.CONTEXT3D_CREATE, onCreate);
			async.done();
		};
		stage3D.addEventListener(Event.CONTEXT3D_CREATE, onCreate);
		stage3D.requestContext3DMatchingProfiles(requests[0]);
		#else
		Assert.pass();
		async.done();
		#end
	}

	public function test_dispatchCreate_withoutContext()
	{
		if (skip()) return;

		#if !flash
		// The DOM renderer does this when there is no WebGL
		var stage3D = @:privateAccess new openfl.display.Stage3D(Lib.current.stage);
		var count = 0;
		stage3D.addEventListener(Event.CONTEXT3D_CREATE, function(_) count++);
		@:privateAccess stage3D.__contextRequested = true;
		@:privateAccess stage3D.__dispatchCreate();
		Assert.equals(1, count);
		#end
		Assert.pass();
	}

	@:timeout(20000)
	public function test_dispose(async:Async)
	{
		request(1, STANDARD, function(other:Context3D)
		{
			if (other != null)
			{
				#if flash
				// AIR allows instanced drawing only in the profiles that have it
				Assert.equals("Error 3787", errorOf(function() other.createVertexBufferForInstances(4, 4, 1)));
				Assert.equals("RangeError 2027", errorOf(function() other.drawTrianglesInstanced(null, -1)));
				Assert.equals("Error 3787", errorOf(function() other.drawTrianglesInstanced(null, 1)));
				#else
				Assert.isTrue(other.profile == STANDARD);
				#end

				#if !flash
				// The numbers for the instance id have a buffer, which goes with the context
				var gl = @:privateAccess other.gl;
				@:privateAccess other.__enableInstanceID(15, 2);
				var idBuffer = @:privateAccess other.__instanceIDBuffer;
				Assert.equals(256, @:privateAccess other.__instanceIDCount);
				@:privateAccess other.__enableInstanceID(15, 256);
				Assert.equals(256, @:privateAccess other.__instanceIDCount);
				@:privateAccess other.__enableInstanceID(15, 257);
				Assert.equals(514, @:privateAccess other.__instanceIDCount);
				@:privateAccess other.__enableInstanceID(15, 2);
				Assert.equals(514, @:privateAccess other.__instanceIDCount);
				Assert.isTrue(idBuffer == @:privateAccess other.__instanceIDBuffer);
				@:privateAccess other.__setGLVertexAttribDivisor(15, 0);
				gl.disableVertexAttribArray(15);
				Assert.isTrue(gl.isBuffer(idBuffer));
				#end

				other.enableErrorChecking = true;
				Assert.notEquals("Disposed", other.driverInfo);
				other.dispose(false);
				Assert.equals("Disposed", other.driverInfo);
				#if !flash
				Assert.isFalse(gl.isBuffer(idBuffer));
				#end
				Assert.equals("Error 3787", errorOf(function() other.createVertexBufferForInstances(4, 4, 0)));
				Assert.equals("RangeError 2027", errorOf(function() other.drawTrianglesInstanced(null, -1)));
				Assert.equals("Error 3787", errorOf(function() other.drawTrianglesInstanced(null, 1)));
			}

			Assert.pass();
			async.done();
		});
	}
}
