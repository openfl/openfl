package;

#if lime_cffi
import openfl.display3D.Context3D;
#end
import utest.Assert;
import utest.Test;

/**
	`dispose()` a second time, or after that of the context, which AIR 32 lets pass without an error.
**/
class DisposeTest extends Test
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

	public function test_twice()
	{
		var memory = context.totalGPUMemory;
		var vertexBuffer = context.createVertexBuffer(4, 5);
		var indexBuffer = context.createIndexBuffer(6);
		var texture = context.createTexture(8, 8, BGRA, true);
		var program = stub.upload(context.createProgram(), "mov oc, fc0");

		for (i in 0...2)
		{
			vertexBuffer.dispose();
			indexBuffer.dispose();
			texture.dispose();
			program.dispose();
		}

		Assert.equals(2, stub.gl.named("deleteBuffer").length);
		Assert.equals(1, stub.gl.named("deleteTexture").length);
		Assert.equals(2, stub.gl.named("deleteShader").length);
		Assert.equals(memory, context.totalGPUMemory);
	}

	public function test_afterTheContext()
	{
		var vertexBuffer = context.createVertexBuffer(4, 5);
		var indexBuffer = context.createIndexBuffer(6);
		var program = stub.upload(context.createProgram(), "mov oc, fc0");
		var texture = context.createTexture(8, 8, BGRA, true);
		var rectangleTexture = context.createRectangleTexture(5, 3, BGRA, true);
		var cubeTexture = context.createCubeTexture(8, BGRA, true);

		context.dispose(false);
		stub.gl.calls = [];

		for (i in 0...2)
		{
			vertexBuffer.dispose();
			indexBuffer.dispose();
			program.dispose();
			texture.dispose();
			rectangleTexture.dispose();
			cubeTexture.dispose();
			context.dispose(false);
		}

		Assert.same([], stub.gl.calls);
	}
	#else
	@Ignored
	public function test_dispose() {}
	#end
}
