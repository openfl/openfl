package;

#if lime_cffi
import openfl.display3D.Context3DTextureFormat;
import openfl.geom.Rectangle;
#end
import utest.Assert;
import utest.Test;

#if lime_cffi
@:access(openfl.display3D.Context3D)
#end
class Context3DScissorTest extends Test
{
	#if lime_cffi
	private var stub:Context3DStub;

	public function teardown():Void
	{
		if (stub != null) stub.end();
		stub = null;
	}

	private function scissor(isStage3D:Bool, scale:Float, bestResolution:Bool, inTexture:Bool):Array<String>
	{
		if (stub != null) stub.end();
		stub = new Context3DStub(isStage3D, scale);
		var context = stub.context;
		context.__backBufferWantsBestResolution = bestResolution;
		if (inTexture) context.__state.renderToTexture = context.createTexture(256, 256, Context3DTextureFormat.BGRA, true);
		context.setScissorRectangle(new Rectangle(10, 20, 30, 40));
		stub.gl.calls = [];
		context.__flushGLScissor();
		return stub.gl.named("scissor");
	}

	public function test_renderTextureOfStage3DHasPixelsOfItsOwn()
	{
		Assert.same(["scissor(10, 20, 30, 40)"], scissor(true, 1, true, true));
		Assert.same(["scissor(10, 20, 30, 40)"], scissor(true, 2, true, true));
		Assert.same(["scissor(10, 20, 30, 40)"], scissor(true, 1.5, true, true));
		Assert.same(["scissor(10, 20, 30, 40)"], scissor(true, 2, false, true));
	}

	public function test_backBufferOfStage3DHasTheScaleOfTheScreen()
	{
		Assert.same(["scissor(20, 40, 60, 80)"], scissor(true, 2, true, false));
		Assert.same(["scissor(10, 20, 30, 40)"], scissor(true, 2, false, false));
	}

	// OpenGLRenderer divides by the scale before it sets the rectangle, for a texture too
	public function test_displayListCountsOnTheScale()
	{
		Assert.same(["scissor(20, 40, 60, 80)"], scissor(false, 2, true, true));
		Assert.same(["scissor(20, 80, 60, 80)"], scissor(false, 2, true, false));
	}
	#else
	@Ignored
	public function test_scissor() {}
	#end
}
