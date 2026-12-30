package;

import openfl.display.BitmapData;
import openfl.display.Shader;
import openfl.display.ShaderJob;
import openfl.errors.Error;
import openfl.events.Event;
import openfl.events.ShaderEvent;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import openfl.Lib;
import openfl.Vector;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives, for the same shaders written as Pixel Bender byte code. Where
	OpenFL has no OpenGL to run them, as on a machine without a window, only what comes before is checked.
**/
class ShaderJobTest extends Test
{
	// AIR drops a job that nothing holds
	private static var jobs:Array<ShaderJob> = [];

	public function test_new_()
	{
		var job = new ShaderJob();

		Assert.isNull(job.shader);
		Assert.isNull(job.target);
		Assert.equals(0, job.width);
		Assert.equals(0, job.height);
		Assert.isTrue(Math.isNaN(job.progress));

		var shader = new Shader();
		var target = new Vector<Float>();
		job = new ShaderJob(shader, target, 3, 4);

		Assert.isTrue(job.shader == shader);
		Assert.isTrue(job.target == target);
		Assert.equals(3, job.width);
		Assert.equals(4, job.height);

		job.shader = null;
		job.target = "any object";
		job.width = -5;
		job.height = 6;

		Assert.isNull(job.shader);
		Assert.equals("any object", job.target);
		Assert.equals(-5, job.width);
		Assert.equals(6, job.height);
	}

	public function test_start_errors()
	{
		var shader = TestShaders.make("coord");
		var bitmapData = new BitmapData(2, 2);

		refuses(2007, "TypeError", new ShaderJob(null, bitmapData));
		refuses(2007, "TypeError", new ShaderJob(shader, null));
		refuses(2171, "ArgumentError", new ShaderJob(new Shader(), bitmapData));
		refuses(2004, "ArgumentError", new ShaderJob(shader, "a string", 2, 2));
		refuses(2004, "ArgumentError", new ShaderJob(shader, [1.0], 2, 2));
		refuses(2004, "ArgumentError", new ShaderJob(shader, new ByteArray()));
		refuses(2004, "ArgumentError", new ShaderJob(shader, new ByteArray(), 2, 0));
		refuses(2004, "ArgumentError", new ShaderJob(shader, new ByteArray(), 0, 2));
		refuses(2004, "ArgumentError", new ShaderJob(shader, new Vector<Float>(), -2, -2));

		bitmapData.dispose();
		refuses(2004, "ArgumentError", new ShaderJob(shader, bitmapData));
	}

	public function test_input_errors()
	{
		var bitmapData = new BitmapData(2, 2);
		var shader = TestShaders.make("src");

		refuses(2164, "ArgumentError", new ShaderJob(shader, bitmapData));

		shader.data.src.input = Vector.ofArray([1.0, 2, 3, 4]);
		refuses(2166, "ArgumentError", new ShaderJob(shader, bitmapData));

		shader.data.src.width = 1;
		refuses(2166, "ArgumentError", new ShaderJob(shader, bitmapData));

		shader.data.src.width = 0;
		shader.data.src.height = 1;
		refuses(2166, "ArgumentError", new ShaderJob(shader, bitmapData));

		shader.data.src.width = 5;
		refuses(2165, "ArgumentError", new ShaderJob(shader, bitmapData));

		shader.data.src.width = 2;
		shader.data.src.height = 3;
		refuses(2165, "ArgumentError", new ShaderJob(shader, bitmapData));

		var bytes = new ByteArray();
		for (i in 0...19) bytes.writeByte(0);
		shader.data.src.input = bytes;
		refuses(2165, "ArgumentError", new ShaderJob(shader, bitmapData));

		#if !flash
		// AIR refuses another object when it is set
		shader.data.src.input = "a string";
		refuses(2164, "ArgumentError", new ShaderJob(shader, bitmapData));
		#end
	}

	#if !flash
	public function test_no_context()
	{
		if (!hasContext())
		{
			refuses(2014, "IllegalOperationError", new ShaderJob(TestShaders.make("coord"), new BitmapData(2, 2)));
		}
		Assert.pass();
	}

	// A shader that OpenGL cannot make a program of, which the log shows
	public function test_source_errors()
	{
		var broken = new Shader();
		broken.glFragmentSource = "void main(void) { gl_FragColor = nothing; }";
		var apart = new Shader();
		apart.glVertexSource = "attribute vec4 openfl_Position; varying vec2 a; void main(void) { a = vec2(1.0); gl_Position = openfl_Position; }";
		apart.glFragmentSource = "varying vec3 a; void main(void) { gl_FragColor = vec4(a, 1.0); }";

		for (shader in [broken, apart])
		{
			refuses(0, "", new ShaderJob(shader, new BitmapData(2, 2, true, 0x80FF0000)));
			refuses(0, "", new ShaderJob(shader, new Vector<Float>(), 1, 1));
		}

		if (!hasContext()) return;

		// and others run after it
		@:privateAccess Lib.current.stage.context3D.gl.getError();
		var bitmapData = new BitmapData(1, 1, true, 0);
		new ShaderJob(TestShaders.make("coord"), bitmapData).start(true);
		Assert.equals("ff020200", row(bitmapData, 0));
		Assert.equals(0, @:privateAccess Lib.current.stage.context3D.gl.getError());
	}
	#end

	public function test_BitmapData()
	{
		if (skip()) return;

		var bitmapData = new BitmapData(3, 2, true, 0);
		// the size of a BitmapData is its own
		var job = new ShaderJob(TestShaders.make("coord"), bitmapData, 1, 1);
		var events = 0;
		job.addEventListener(ShaderEvent.COMPLETE, function(_) events++);
		job.start(true);

		Assert.equals(1, job.progress);
		Assert.equals(0, events);
		Assert.equals("ff020200 ff060200 ff0a0200", row(bitmapData, 0));
		Assert.equals("ff020600 ff060600 ff0a0600", row(bitmapData, 1));

		refuses(2172, "ArgumentError", job);
		job.cancel();
		Assert.equals(1, job.progress);
		refuses(2172, "ArgumentError", job);
	}

	public function test_BitmapData_alpha()
	{
		if (skip()) return;

		// colors are premultiplied, for the shader's inputs and its result
		var source = new BitmapData(1, 1, true, 0x80FF0000);
		var shader = TestShaders.make("src");
		shader.data.src.input = source;
		var numbers = new Vector<Float>();
		new ShaderJob(shader, numbers, 1, 1).start(true);

		Assert.equals(4, numbers.length);
		equalNumbers([0.501960813999176, 0, 0, 0.501960813999176], numbers);

		var bitmapData = new BitmapData(1, 1, true, 0);
		new ShaderJob(shader, bitmapData).start(true);
		Assert.equals("80ff0000", row(bitmapData, 0));

		shader = TestShaders.make("constant");
		shader.data.color.value = [0.5, 0, 0, 0.5];
		new ShaderJob(shader, bitmapData).start(true);
		Assert.equals("80ff0000", row(bitmapData, 0));

		#if !flash
		// AIR writes the alpha into an opaque bitmap too, which it can then not show: 80804000
		shader.data.color.value = [0.5, 0.25, 0, 0.5];
		bitmapData = new BitmapData(1, 1, false, 0xFFFFFF);
		new ShaderJob(shader, bitmapData).start(true);
		Assert.equals("ff804000", row(bitmapData, 0));
		#end
	}

	#if !flash
	public function test_BitmapData_hardware()
	{
		if (skip()) return;

		var bitmapData = new BitmapData(2, 1, true, 0xFF0000FF);
		bitmapData.disposeImage();
		new ShaderJob(TestShaders.make("coord"), bitmapData).start(true);
		// the shader reads the bitmap that it writes to
		var shader = TestShaders.make("src");
		shader.data.src.input = bitmapData;
		new ShaderJob(shader, bitmapData).start(true);
		var copy = new BitmapData(2, 1, true, 0);
		new ShaderJob(shader, copy).start(true);
		Assert.equals("ff020200 ff060200", row(copy, 0));

		var opaque = new BitmapData(1, 1, false, 0);
		opaque.disposeImage();
		var half = TestShaders.make("constant");
		half.data.color.value = [0.5, 0.25, 0, 0.5];
		new ShaderJob(half, opaque).start(true);
		shader.data.src.input = opaque;
		new ShaderJob(shader, copy).start(true);
		Assert.equals("ff804000", row(copy, 0).split(" ")[0]);
	}
	#end

	public function test_ByteArray()
	{
		if (skip()) return;

		for (endian in [Endian.LITTLE_ENDIAN, Endian.BIG_ENDIAN])
		{
			for (length in [0, 100])
			{
				var bytes = new ByteArray();
				bytes.length = length;
				bytes.endian = endian;
				var shader = TestShaders.make("constant");
				shader.data.color.value = [0.5, -2, 1000, 1];
				new ShaderJob(shader, bytes, 2, 1).start(true);

				Assert.equals(32, bytes.length);
				Assert.equals(32, bytes.position);
				bytes.position = 0;
				equalNumbers([0.5, -2, 1000, 1, 0.5, -2, 1000, 1], Vector.ofArray([for (i in 0...8) bytes.readFloat()]));
			}
		}
	}

	public function test_Vector()
	{
		if (skip()) return;

		for (length in [0, 100])
		{
			var vector = new Vector<Float>(length);
			var shader = TestShaders.make("constant");
			shader.data.color.value = [0.5, -2, 1000, 1];
			new ShaderJob(shader, vector, 1, 2).start(true);

			Assert.equals(8, vector.length);
			equalNumbers([0.5, -2, 1000, 1, 0.5, -2, 1000, 1], vector);
		}
	}

	#if !flash
	public function test_Vector_fixed()
	{
		if (skip()) return;

		// AIR throws this too, and then hangs in the next job
		refuses(1126, "RangeError", new ShaderJob(TestShaders.make("coord"), new Vector<Float>(5, true), 1, 1));

		var vector = new Vector<Float>(4, true);
		new ShaderJob(TestShaders.make("coord"), vector, 1, 1).start(true);
		equalNumbers([0.5 / 64, 0.5 / 64, 0, 1], vector);

		vector = new Vector<Float>(16, true);
		new ShaderJob(TestShaders.make("coord"), vector, 2, 2).start(true);
		equalNumbers([1.5 / 64, 1.5 / 64, 0, 1], vector.slice(12));
	}
	#end

	public function test_numbers()
	{
		if (skip()) return;

		var shader = TestShaders.make("src");
		shader.data.src.input = Vector.ofArray([2.0, 5, 600, -8, 1, 2, 3, 4]);
		shader.data.src.width = 2;
		shader.data.src.height = 1;
		var result = new Vector<Float>();
		new ShaderJob(shader, result, 2, 1).start(true);
		equalNumbers([2, 5, 600, -8, 1, 2, 3, 4], result);

		// the lines of the data are those of the result
		shader.data.src.width = 1;
		shader.data.src.height = 2;
		new ShaderJob(shader, result, 1, 2).start(true);
		equalNumbers([2, 5, 600, -8, 1, 2, 3, 4], result);

		for (endian in [Endian.LITTLE_ENDIAN, Endian.BIG_ENDIAN])
		{
			var bytes = new ByteArray();
			bytes.endian = endian;
			for (number in [3.0, -4, 0.25, 70000]) bytes.writeFloat(number);
			bytes.position = 5;
			shader.data.src.input = bytes;
			shader.data.src.height = 1;
			new ShaderJob(shader, result, 1, 1).start(true);
			equalNumbers([3, -4, 0.25, 70000], result);
			#if !flash
			Assert.equals(5, bytes.position);
			#end
		}
	}

	#if !flash
	// GLSL does not say how many channels an input has, so its data does
	public function test_channels()
	{
		if (skip()) return;

		var expected = [[7.0, 0, 0, 1], [7.0, 8, 0, 1], [7.0, 8, 9, 1], [7.0, 8, 9, 10], [7.0, 8, 9, 10]];

		for (i in 0...5)
		{
			var shader = TestShaders.make("src");
			shader.data.src.input = Vector.ofArray([for (j in 0...i + 1) 7.0 + j]);
			shader.data.src.width = 1;
			shader.data.src.height = 1;
			var result = new Vector<Float>();
			new ShaderJob(shader, result, 1, 1).start(true);
			equalNumbers(expected[i], result);
		}

		var shader = TestShaders.make("src");
		shader.data.src.input = Vector.ofArray([7.0, 8, 9, 10]);
		shader.data.src.width = 2;
		shader.data.src.height = 1;
		var result = new Vector<Float>();
		new ShaderJob(shader, result, 2, 1).start(true);
		equalNumbers([7, 8, 0, 1, 9, 10, 0, 1], result);
	}

	public function test_context_state()
	{
		if (skip()) return;

		var context = Lib.current.stage.context3D;
		var state = @:privateAccess context.__state;
		var blend = @:privateAccess context.__contextState.__glBlendEquation;
		var reverse = @:privateAccess context.gl.FUNC_REVERSE_SUBTRACT;
		@:privateAccess context.__setGLBlendEquation(reverse);
		new ShaderJob(TestShaders.make("coord"), new Vector<Float>(), 1, 1).start(true);
		new ShaderJob(TestShaders.make("coord"), new BitmapData(1, 1)).start(true);
		Assert.isTrue(@:privateAccess context.__state == state);
		Assert.equals(reverse, @:privateAccess context.__contextState.__glBlendEquation);
		@:privateAccess context.__setGLBlendEquation(blend);
		Assert.equals(0, @:privateAccess context.gl.getError());
	}
	#end

	@:timeout(20000)
	public function test_start_asynchronous(async:Async)
	{
		if (skip(async)) return;

		var bitmapData = new BitmapData(2, 1, true, 0xFFFFFFFF);
		var shader = TestShaders.make("constant");
		shader.data.color.value = [1, 0, 0, 1];
		var job = new ShaderJob(shader, bitmapData);
		jobs.push(job);

		job.addEventListener(ShaderEvent.COMPLETE, function(event:ShaderEvent)
		{
			Assert.isTrue(event.target == job);
			Assert.isTrue(event.bitmapData == bitmapData);
			Assert.isNull(event.byteArray);
			Assert.isNull(event.vector);
			Assert.equals(1, job.progress);
			Assert.equals("ffff0000 ffff0000", row(bitmapData, 0));
			// this event is the only one
			refuses(2172, "ArgumentError", job);
			finish(async);
		});

		job.start();

		Assert.equals(0, job.progress);
		Assert.equals("ffffffff ffffffff", row(bitmapData, 0));
		refuses(2172, "ArgumentError", job, false);

		// the job runs what it was started with
		shader.data.color.value = [0, 1, 0, 1];
		#if !flash
		shader.data.color.value[0] = 0;
		#end
		job.shader = null;
		job.target = null;
		job.width = 9;
		Assert.isNull(job.shader);
		Assert.isNull(job.target);
		Assert.equals(9, job.width);
	}

	@:timeout(20000)
	public function test_start_asynchronous_ByteArray(async:Async)
	{
		complete(new ByteArray(), async);
	}

	@:timeout(20000)
	public function test_start_asynchronous_Vector(async:Async)
	{
		complete(new Vector<Float>(), async);
	}

	private function complete(target:Dynamic, async:Async)
	{
		if (skip(async)) return;

		var job = new ShaderJob(TestShaders.make("coord"), target, 1, 1);
		jobs.push(job);

		job.addEventListener(ShaderEvent.COMPLETE, function(event:ShaderEvent)
		{
			var isVector = !(target is ByteArrayData);
			Assert.isNull(event.bitmapData);
			Assert.equals(!isVector, event.byteArray == target && event.byteArray != null);
			Assert.equals(isVector, event.vector == target && event.vector != null);
			Assert.equals(isVector ? 4 : 16, isVector ? event.vector.length : event.byteArray.length);
			finish(async);
		});

		job.start();
	}

	@:timeout(20000)
	public function test_cancel(async:Async)
	{
		var never = new ShaderJob();
		never.cancel();
		Assert.isTrue(Math.isNaN(never.progress));

		if (skip(async)) return;

		var bitmapData = new BitmapData(1, 1, true, 0xFFFFFFFF);
		var job = new ShaderJob(TestShaders.make("coord"), bitmapData);
		jobs.push(job);
		var events = 0;
		job.addEventListener(ShaderEvent.COMPLETE, function(_) events++);
		job.start();
		job.cancel();
		Assert.equals(0, job.progress);
		job.cancel();
		Assert.equals(0, job.progress);
		refuses(2172, "ArgumentError", job);

		Lib.setTimeout(function()
		{
			Assert.equals(0, events);
			Assert.equals("ffffffff", row(bitmapData, 0));
			async.done();
		}, 500);
	}

	#if !flash
	// The reference says that jobs started together wait for each other and that each completes. In AIR 32
	// only the first one does.
	@:timeout(20000)
	public function test_queue(async:Async)
	{
		if (skip(async)) return;

		var completed = [];
		var bitmaps = [for (i in 0...4) new BitmapData(1, 1, true, 0xFFFFFFFF)];
		var jobs = [for (i in 0...4) new ShaderJob(TestShaders.make("coord"), bitmaps[i])];

		for (i in 0...4)
		{
			jobs[i].addEventListener(ShaderEvent.COMPLETE, function(_)
			{
				// one runs at a time
				if (i < 3) Assert.equals(0, jobs[3].progress);
				completed.push(i);
			});
		}

		for (job in jobs) job.start();
		// the first is waited for, and the others still come
		jobs[0].cancel();
		// the event still comes, as the reference says, without a result
		bitmaps[2].dispose();

		Lib.setTimeout(function()
		{
			Assert.equals("1,2,3", completed.join(","));
			Assert.equals("ffffffff", row(bitmaps[0], 0));
			Assert.equals("ff020200", row(bitmaps[1], 0));
			Assert.equals("ff020200", row(bitmaps[3], 0));
			async.done();
		}, 500);
	}
	#end

	#if !flash
	public function test_unavailable()
	{
		var shader = TestShaders.make("coord");

		if (!hasContext())
		{
			refuses(2014, "IllegalOperationError", new ShaderJob(shader, new BitmapData(1, 1)));
			refuses(2014, "IllegalOperationError", new ShaderJob(shader, new Vector<Float>(), 1, 1));
			return;
		}

		#if (js && html5)
		// Where a texture can hold no numbers, bitmaps still work
		var gl:Dynamic = @:privateAccess Lib.current.stage.context3D.gl;
		gl.checkFramebufferStatus = function(_) return 0;
		refuses(2014, "IllegalOperationError", new ShaderJob(shader, new Vector<Float>(), 1, 1));
		var bitmapData = new BitmapData(1, 1, true, 0);
		new ShaderJob(shader, bitmapData).start(true);
		js.Syntax.delete(gl, "checkFramebufferStatus");
		Assert.equals("ff020200", row(bitmapData, 0));
		#end

		// A job whose context is lost before its turn does nothing
		var job = new ShaderJob(shader, new BitmapData(1, 1, true, 0));
		job.addEventListener(ShaderEvent.COMPLETE, function(_) Assert.fail());
		job.start();
		@:privateAccess job.__context = null;
		@:privateAccess job.__complete();
		job.cancel();
		Assert.equals(0, job.progress);
	}

	public function test_types()
	{
		// A program is both of its sources
		var part = new Shader();
		@:privateAccess part.__glFragmentSource = null;
		@:privateAccess part.__glVertexSource = "attribute vec4 openfl_Position; void main(void) { gl_Position = openfl_Position; }";
		refuses(2171, "ArgumentError", new ShaderJob(part, new BitmapData(1, 1)));

		if (skip()) return;

		// Parameters of each type are kept, and those that have no value too
		var bitmapData = new BitmapData(1, 1, true, 0);
		new ShaderJob(TestShaders.make("types"), bitmapData).start(true);
		Assert.equals("ff000000", row(bitmapData, 0));

		var shader = TestShaders.make("types");
		shader.data.flag.value = [true];
		shader.data.number.value = [128];
		new ShaderJob(shader, bitmapData).start(true);
		Assert.equals("ffff8000", row(bitmapData, 0));

		// AIR has numbers for these too, and drops what is behind the point
		for (flag in ([1, 0, 2, 256, -1, 0.9, 1.5, false, null] : Array<Dynamic>))
		{
			shader.data.flag.value = ([flag] : Array<Dynamic>);
			new ShaderJob(shader, bitmapData).start(true);
			Assert.equals(flag == 0 || flag == 0.9 || flag == false || flag == null ? "ff008000" : "ffff8000", row(bitmapData, 0), "flag " + flag);
		}

		// The inputs that OpenFL's own shaders declare may stay without a value
		for (name in ["bitmap", "openfl_Texture"])
		{
			new ShaderJob(TestShaders.make(name), bitmapData).start(true);
			Assert.equals("ff00ff00", row(bitmapData, 0));
		}
	}

	public function test_sources()
	{
		if (skip()) return;

		// What OpenFL's own sources declare is as it is for an object without alpha or color transform, whatever a
		// renderer that drew with the shader left there
		var shader = new Shader();
		shader.glVertexSource = "attribute vec4 openfl_Position;
			attribute float openfl_Alpha;
			attribute vec4 openfl_ColorMultiplier;
			attribute vec4 openfl_ColorOffset;
			uniform mat4 openfl_Matrix;
			varying vec4 values;
			void main(void) {
				values = vec4(openfl_Alpha, openfl_ColorMultiplier.y, openfl_ColorOffset.z, 0.0);
				gl_Position = openfl_Matrix * openfl_Position;
			}";
		shader.glFragmentSource = "varying vec4 values;
			uniform bool openfl_HasColorTransform;
			void main(void) { gl_FragColor = vec4(values.xyz, openfl_HasColorTransform ? 0.0 : 1.0); }";
		shader.data.openfl_Alpha.value = [0.25];
		shader.data.openfl_ColorMultiplier.value = [0.25, 0.25, 0.25, 0.25];
		shader.data.openfl_ColorOffset.value = [0.25, 0.25, 0.25, 0.25];
		shader.data.openfl_HasColorTransform.value = [true];
		var bitmapData = new BitmapData(1, 1, true, 0);
		new ShaderJob(shader, bitmapData).start(true);
		Assert.equals("ffffff00", row(bitmapData, 0));

		// And a shader may leave out all of it
		@:privateAccess Lib.current.stage.context3D.gl.getError();
		shader = new Shader();
		shader.glVertexSource = "attribute vec4 openfl_Position; void main(void) { gl_Position = openfl_Position * vec4(2.0, 2.0, 0.0, 1.0); }";
		shader.glFragmentSource = "void main(void) { gl_FragColor = vec4(0.0, 1.0, 0.0, 1.0); }";
		new ShaderJob(shader, bitmapData).start(true);
		shader = new Shader();
		shader.glVertexSource = "void main(void) { gl_Position = vec4(0.0); }";
		shader.glFragmentSource = "void main(void) { gl_FragColor = vec4(0.0, 1.0, 0.0, 1.0); }";
		new ShaderJob(shader, bitmapData).start(true);
		Assert.equals(0, @:privateAccess Lib.current.stage.context3D.gl.getError());

		#if (js && html5)
		// No attribute stays on, as another program would read it from a buffer that is gone
		var gl = @:privateAccess Lib.current.stage.context3D.gl;
		for (i in 0...4) @:privateAccess gl.disableVertexAttribArray(i);
		new ShaderJob(TestShaders.make("coord"), bitmapData).start(true);
		for (i in 0...4) Assert.isFalse(gl.getVertexAttrib(i, gl.VERTEX_ATTRIB_ARRAY_ENABLED));
		#end
	}

	public function test_disposed()
	{
		if (skip()) return;

		// Nothing is drawn, which without a texture would be on the window
		var context = Lib.current.stage.context3D;
		var gl = @:privateAccess context.gl;
		var target = new BitmapData(1, 1, true, 0);
		var job = new ShaderJob(TestShaders.make("coord"), target);
		job.start();
		target.dispose();
		context.setRenderToBackBuffer();
		context.clear(0, 0, 1, 1);
		@:privateAccess job.__complete();
		job.cancel();
		Assert.equals(1, job.progress);
		context.setRenderToBackBuffer();
		@:privateAccess context.__flushGLFramebuffer();
		var data = new openfl.utils._internal.UInt8Array(4);
		gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, data);
		Assert.equals("0,0,255", [for (i in 0...3) data[i]].join(","));
	}
	#end

	private static function hasContext():Bool
	{
		#if flash
		return true;
		#else
		return Lib.current.stage != null && Lib.current.stage.context3D != null;
		#end
	}

	private static function skip(async:Async = null):Bool
	{
		if (hasContext()) return false;

		Assert.pass();
		if (async != null) async.done();
		return true;
	}

	// AIR hangs when a job runs, as the next test's would, inside the event of another
	private static function finish(async:Async):Void
	{
		Lib.setTimeout(function() async.done(), 1);
	}

	private static function equalNumbers(expected:Array<Float>, actual:Vector<Float>, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(expected.length, actual.length, pos);
		for (i in 0...expected.length)
		{
			Assert.floatEquals(expected[i], actual[i], 0.000001, pos);
		}
	}

	private static function row(bitmapData:BitmapData, y:Int):String
	{
		return [for (x in 0...bitmapData.width) StringTools.hex(bitmapData.getPixel32(x, y), 8).toLowerCase()].join(" ");
	}

	/**
		AIR throws an error when it starts the job. OpenFL has never thrown one, and does nothing.
	**/
	private static function refuses(id:Int, type:String, job:ShaderJob, isOver:Bool = true, ?pos:haxe.PosInfos):Void
	{
		#if flash
		throws(id, type, function() job.start(true), pos);
		throws(id, type, function() job.start(), pos);
		#else
		var target = describe(job.target);
		var progress = Std.string(job.progress);
		if (isOver) job.addEventListener(ShaderEvent.COMPLETE, function(_) Assert.fail("complete event", pos));

		for (waitForCompletion in [true, false])
		{
			job.start(waitForCompletion);
			Assert.equals(progress, Std.string(job.progress), null, pos);
			Assert.equals(target, describe(job.target), null, pos);
		}
		#end
	}

	#if !flash
	private static function describe(target:Dynamic):String
	{
		if ((target is BitmapData))
		{
			var bitmapData:BitmapData = target;
			if (!@:privateAccess bitmapData.__isValid) return "disposed";
			return [for (y in 0...bitmapData.height) row(bitmapData, y)].join(" ");
		}

		if ((target is ByteArrayData))
		{
			var bytes:ByteArray = target;
			return bytes.length + " " + bytes.position;
		}

		return Std.string(target);
	}
	#end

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
		#if !flash
		Assert.isTrue(StringTools.startsWith(error.message, "Error #" + id + ": "), error.message, pos);
		#end
	}
}
