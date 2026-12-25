package;

#if !flash
import openfl.Lib;
import openfl.display.Shape;
import openfl.display.Stage;
import openfl.display.Stage3D;
import openfl.events.Event;
#end
import utest.Assert;
import utest.Async;
import utest.Test;

// A Stage3D is drawn in each frame, or with the define openfl_stage3d_skip_idle only when something has changed
class Stage3DIdleTest extends Test
{
	#if flash
	public function test_flash()
	{
		Assert.pass();
	}
	#else
	private static inline var IDLE_IS_DRAWN:Bool = #if openfl_stage3d_skip_idle false #else true #end;

	private var stage:Stage;
	private var stage3D:Stage3D;

	// Whether a frame of the stage draws anything
	@:access(openfl.display.Stage)
	private function draws():Bool
	{
		return !stage.__render(stage.window.context);
	}

	@:timeout(20000)
	public function test_idle(async:Async):Void
	{
		stage = Lib.current.stage;

		if (stage == null || stage.context3D == null)
		{
			Assert.pass();
			async.done();
			return;
		}

		stage3D = stage.stage3Ds[1];
		var onCreate:Event->Void = null;
		onCreate = function(_)
		{
			stage3D.removeEventListener(Event.CONTEXT3D_CREATE, onCreate);
			checkIdle();
			async.done();
		};
		stage3D.addEventListener(Event.CONTEXT3D_CREATE, onCreate);
		stage3D.requestContext3D();
	}

	private function checkIdle():Void
	{
		var context = stage3D.context3D;
		context.configureBackBuffer(64, 64, 0, false);
		context.clear(1, 0, 0);
		context.present();
		Assert.isTrue(draws());
		Assert.equals(IDLE_IS_DRAWN, draws());
		Assert.equals(IDLE_IS_DRAWN, draws());

		// A new frame
		context.clear(0, 1, 0);
		Assert.equals(IDLE_IS_DRAWN, draws());
		context.present();
		Assert.isTrue(draws());
		Assert.equals(IDLE_IS_DRAWN, draws());

		// Another place
		stage3D.x = 10;
		Assert.isTrue(draws());
		Assert.equals(IDLE_IS_DRAWN, draws());
		stage3D.y = 10;
		Assert.isTrue(draws());
		stage3D.y = 0;
		Assert.isTrue(draws());
		Assert.equals(IDLE_IS_DRAWN, draws());

		// A change of the display list
		var shape = new Shape();
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawRect(0, 0, 10, 10);
		stage.addChild(shape);
		Assert.isTrue(draws());
		Assert.equals(IDLE_IS_DRAWN, draws());
		stage.removeChild(shape);
		Assert.isTrue(draws());

		// Hidden, with nothing left to draw, and shown again
		stage3D.visible = false;
		#if openfl_stage3d_skip_idle
		Assert.isTrue(draws());
		Assert.isFalse(draws());
		#end
		stage3D.visible = true;
		Assert.isTrue(draws());
		Assert.equals(IDLE_IS_DRAWN, draws());

		stage3D.x = 0;
		context.dispose(false);
	}
	#end
}
