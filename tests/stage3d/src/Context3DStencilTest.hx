package;

#if lime_cffi
import openfl.display3D.Context3D;
import openfl.display3D.Context3DTriangleFace;
#end
import utest.Assert;
import utest.Test;

/**
	The stencil actions and the comparison of each side of a triangle, which AIR 32 keeps one beside the other.
**/
#if lime_cffi
@:access(openfl.display3D.Context3D)
#end
class Context3DStencilTest extends Test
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
		context.__flushGLStencil();
		return stub.gl.calls;
	}

	private function operation(face:Int, fail:Int, depthFail:Int, pass:Int):String
	{
		return 'stencilOpSeparate($face, $fail, $depthFail, $pass)';
	}

	public function test_frontAndBackOneAfterTheOther()
	{
		var gl = stub.gl;
		context.setStencilActions(FRONT, ALWAYS, KEEP, DECREMENT_WRAP);
		context.setStencilActions(BACK, ALWAYS, KEEP, INCREMENT_WRAP);
		Assert.same([
			operation(gl.FRONT, gl.KEEP, gl.DECR_WRAP, gl.KEEP),
			operation(gl.BACK, gl.KEEP, gl.INCR_WRAP, gl.KEEP)
		], flush());
		Assert.same([], flush());

		// one of them again
		context.setStencilActions(BACK, ALWAYS, ZERO, SET, INVERT);
		Assert.same([
			operation(gl.FRONT, gl.KEEP, gl.DECR_WRAP, gl.KEEP),
			operation(gl.BACK, gl.INVERT, gl.REPLACE, gl.ZERO)
		], flush());
	}

	public function test_bothFaces()
	{
		var gl = stub.gl;
		Assert.same([], flush());

		context.setStencilActions(FRONT_AND_BACK, EQUAL, INCREMENT_SATURATE);
		Assert.same([
			operation(gl.FRONT_AND_BACK, gl.KEEP, gl.KEEP, gl.INCR),
			'stencilFunc(${gl.EQUAL}, 0, 255)'
		], flush());
		Assert.same([], flush());

		context.setStencilReferenceValue(3, 7, 15);
		Assert.same(['stencilMask(15)', 'stencilFunc(${gl.EQUAL}, 3, 7)'], flush());

		context.setStencilActions();
		Assert.same([
			operation(gl.FRONT_AND_BACK, gl.KEEP, gl.KEEP, gl.KEEP),
			'stencilFunc(${gl.ALWAYS}, 3, 7)'
		], flush());
	}

	// AIR leaves all as it is, but in 9.6 this took back a comparison of both faces
	public function test_noFace()
	{
		var gl = stub.gl;
		context.setStencilActions(FRONT_AND_BACK, EQUAL, INCREMENT_SATURATE);
		flush();

		context.setStencilActions(NONE);
		Assert.same(['stencilFunc(${gl.ALWAYS}, 0, 255)'], flush());

		context.setStencilActions(NONE, NEVER, ZERO, ZERO, ZERO);
		Assert.same(['stencilFunc(${gl.NEVER}, 0, 255)'], flush());
	}

	public function test_compareModeOfOneFace()
	{
		var gl = stub.gl;
		context.setStencilActions(FRONT, NEVER);
		Assert.same([
			'stencilFuncSeparate(${gl.FRONT}, ${gl.NEVER}, 0, 255)',
			'stencilFuncSeparate(${gl.BACK}, ${gl.ALWAYS}, 0, 255)'
		], flush());

		// both have the new number
		context.setStencilReferenceValue(2);
		Assert.same([
			'stencilFuncSeparate(${gl.FRONT}, ${gl.NEVER}, 2, 255)',
			'stencilFuncSeparate(${gl.BACK}, ${gl.ALWAYS}, 2, 255)'
		], flush());

		context.setStencilActions(BACK, NEVER);
		Assert.same(['stencilFunc(${gl.NEVER}, 2, 255)'], flush());
	}
	#else
	@Ignored
	public function test_stencil() {}
	#end
}
