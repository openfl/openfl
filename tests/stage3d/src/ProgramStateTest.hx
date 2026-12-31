package;

#if lime_cffi
import openfl.display3D.Context3D;
#end
import utest.Assert;
import utest.Test;

/**
	What a program changes in the state of its context.
**/
#if lime_cffi
@:access(openfl.display3D.Context3D)
#end
class ProgramStateTest extends Test
{
	#if lime_cffi
	private var stub:Context3DStub;
	private var context:Context3D;

	public function setup():Void
	{
		stub = new Context3DStub();
		context = stub.context;
	}

	public function teardown():Void
	{
		stub.end();
	}

	private function flush():Array<String>
	{
		stub.gl.calls = [];
		context.__flushGLProgram();
		return stub.gl.named("useProgram");
	}

	public function test_uploadOnTheProgramThatIsSet()
	{
		var program = stub.upload(context.createProgram(), "mov oc, fc0");
		context.setProgram(program);
		var first = flush();
		Assert.equals(1, first.length);
		Assert.same([], flush());

		// AIR 32 draws with the new shaders at once
		stub.upload(program, "mov oc, fc1");
		var second = flush();
		Assert.equals(1, second.length);
		Assert.notEquals(first[0], second[0]);
		Assert.same([], flush());
	}

	public function test_uploadOnAnotherProgram()
	{
		context.setProgram(stub.upload(context.createProgram(), "mov oc, fc0"));
		flush();
		stub.upload(context.createProgram(), "mov oc, fc1");
		Assert.same([], flush());
	}

	public function test_uploadSourcesOnTheProgramThatIsSet()
	{
		var program = context.createProgram(GLSL);
		var vertex = "attribute vec4 position; void main() { gl_Position = position; }";
		program.uploadSources(vertex, "void main() { gl_FragColor = vec4(1.0); }");
		context.setProgram(program);
		var first = flush();
		program.uploadSources(vertex, "void main() { gl_FragColor = vec4(0.5); }");
		context.__flushGLProgram();
		var calls = stub.gl.named("useProgram");
		Assert.notEquals(first[0], calls[calls.length - 1]);
		Assert.notEquals("useProgram(null)", calls[calls.length - 1]);
	}

	// The filter that OpenGL gets for the texture at each draw, with a program that is the first to use the sampler
	private function filters(ignoreSampler:Bool):Array<String>
	{
		var texture = context.createTexture(8, 8, BGRA, false);
		context.setProgram(stub.upload(context.createProgram(), "tex oc, v0, fs0 <2d, " + (ignoreSampler ? "ignoresampler" : "clamp, linear, mipnone") + ">"));
		context.setTextureAt(0, texture);
		return [
			for (filter in ["linear", "nearest", "linear"])
			{
				context.setSamplerStateAt(0, CLAMP, filter, MIPNONE);
				stub.gl.calls = [];
				context.__flushGLTextures();
				var calls = stub.gl.named("texParameteri");
				var gl = stub.gl;
				var last = "none";
				for (call in calls)
				{
					if (call == 'texParameteri(${gl.TEXTURE_2D}, ${gl.TEXTURE_MAG_FILTER}, ${gl.LINEAR})') last = "linear";
					if (call == 'texParameteri(${gl.TEXTURE_2D}, ${gl.TEXTURE_MAG_FILTER}, ${gl.NEAREST})') last = "nearest";
				}
				last;
			}
		];
	}

	public function test_samplerStateOfATexture()
	{
		Assert.same(["linear", "nearest", "linear"], filters(false));
	}

	public function test_samplerStateOfATextureWithIgnoreSampler()
	{
		Assert.same(["linear", "nearest", "linear"], filters(true));
	}

	public function test_ignoreSamplerKeepsTheStateThatIsSet()
	{
		context.setSamplerStateAt(0, REPEAT, LINEAR, MIPLINEAR);
		context.setProgram(stub.upload(context.createProgram(), "tex oc, v0, fs0 <2d, clamp, nearest, ignoresampler>"));
		Assert.equals("linear", (context.__state.samplerStates[0].filter : String));

		context.setProgram(stub.upload(context.createProgram(), "tex oc, v0, fs0 <2d, clamp, nearest>"));
		Assert.equals("nearest", (context.__state.samplerStates[0].filter : String));
	}
	#else
	@Ignored
	public function test_state() {}
	#end
}
