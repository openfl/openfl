package;

#if (!flash && lime)
import lime.ui.Touch;
#end
import openfl.Lib;
import openfl.display.InteractiveObject;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.events.MouseEvent;
import utest.Assert;
import utest.Test;

/**
	When a second click is a double click.
	A test can't press a button in Flash. All that is expected here is what AIR 32 said to
	the same objects on Windows, with the button pressed by the system.
**/
@:access(openfl.display.Stage)
class ClickTest extends Test
{
	private static inline var X:Int = 40;
	private static inline var Y:Int = 30;

	private var stage:Stage;
	private var root:Sprite;
	private var a:Sprite;
	private var log:Array<String>;

	public function setup():Void
	{
		stage = Lib.current == null ? null : Lib.current.stage;
		log = [];
		root = new Sprite();
		a = box("a");
		a.doubleClickEnabled = true;
		root.addChild(a);

		if (!isSupported()) return;

		Lib.current.addChild(root);
		for (type in types()) stage.addEventListener(type, stage_onEvent);
		forget();
	}

	public function teardown():Void
	{
		if (!isSupported()) return;

		for (type in types()) stage.removeEventListener(type, stage_onEvent);
		Lib.current.removeChild(root);
		forget();
	}

	// Double clicks

	public function test_doubleClickInPlaceOfTheSecondClick():Void
	{
		if (!isSupported()) return done();

		click();
		click();
		Assert.equals("click a, doubleClick a", said());
	}

	public function test_onlyTheSecondClickIsDouble():Void
	{
		if (!isSupported()) return done();

		for (i in 0...6) click();
		Assert.equals("click a, doubleClick a, click a, click a, click a, click a", said());
	}

	public function test_doubleClickAgainAfterAPause():Void
	{
		if (!isSupported()) return done();

		click();
		click();
		wait();
		click();
		click();
		Assert.equals("click a, doubleClick a, click a, doubleClick a", said());
	}

	public function test_slowClicks():Void
	{
		if (!isSupported()) return done();

		click();
		wait();
		click();
		Assert.equals("click a, click a", said());
	}

	public function test_withoutDoubleClickEnabled():Void
	{
		if (!isSupported()) return done();

		a.doubleClickEnabled = false;
		click();
		click();
		Assert.equals("click a, click a", said());
	}

	public function test_doubleClickEnabledOfTheTarget():Void
	{
		if (!isSupported()) return done();

		var child = box("child");
		a.addChild(child);
		click();
		click();
		Assert.equals("click child, click child", said());

		wait();
		child.doubleClickEnabled = true;
		a.doubleClickEnabled = false;
		click();
		click();
		Assert.equals("click child, doubleClick child", said());
	}

	public function test_clicksOnTwoObjects():Void
	{
		if (!isSupported()) return done();

		var b = box("b");
		b.x = 100;
		b.doubleClickEnabled = true;
		root.addChild(b);
		click();
		click(140);
		click();
		Assert.equals("click a, click b, click a", said());
	}

	public function test_mouseThatMovedBetweenTheClicks():Void
	{
		if (!isSupported()) return done();

		click();
		click(X + 1);
		Assert.equals("click a, doubleClick a", said());

		for (place in [[X + 2, Y], [X, Y + 2], [X + 20, Y]])
		{
			wait();
			click();
			click(place[0], place[1]);
			Assert.equals("click a, click a", said());
		}
	}

	public function test_fingerThatMovedBetweenTheTaps():Void
	{
		if (!isSupported()) return done();

		#if (!flash && lime)
		// A finger never comes down on the same pixel again. On html5 the touch ends before the mouse button
		// comes up, and elsewhere it begins after the button went down.
		for (first in [true, false])
		{
			wait();
			tap(X, first);
			tap(X + 15, first);
			Assert.equals("click a, doubleClick a", said());
		}
		#end
	}

	private function types():Array<String>
	{
		return [MouseEvent.CLICK, MouseEvent.DOUBLE_CLICK];
	}

	private function stage_onEvent(event:Event):Void
	{
		log.push(event.type + " " + (event.target == stage ? "stage" : cast(event.target, InteractiveObject).name));
	}

	private function said():String
	{
		var result = log.join(", ");
		log = [];
		return result;
	}

	private function box(name:String):Sprite
	{
		var sprite = new Sprite();
		sprite.name = name;
		sprite.graphics.beginFill(0xFF0000);
		sprite.graphics.drawRect(0, 0, 80, 60);
		return sprite;
	}

	private function click(x:Int = X, y:Int = Y):Void
	{
		#if (!flash && lime)
		stage.window.onMouseMove.dispatch(x, y);
		stage.window.onMouseDown.dispatch(x, y, 0);
		stage.window.onMouseUp.dispatch(x, y, 0);
		#end
	}

	#if (!flash && lime)
	private function tap(x:Int, touchFirst:Bool):Void
	{
		var touch = new Touch(x / stage.window.width, Y / stage.window.height, 1, 0, 0, 1, 0);

		if (touchFirst) Touch.onStart.dispatch(touch);
		stage.window.onMouseDown.dispatch(x, Y, 0);
		if (!touchFirst) Touch.onStart.dispatch(touch);

		if (touchFirst) Touch.onEnd.dispatch(touch);
		stage.window.onMouseUp.dispatch(x, Y, 0);
		if (!touchFirst) Touch.onEnd.dispatch(touch);
	}
	#end

	// As if the last click had been a second ago
	private function wait():Void
	{
		#if (!flash && lime)
		stage.__lastClickTime -= 1000;
		#end
	}

	private function forget():Void
	{
		#if (!flash && lime)
		stage.__lastClickTarget = null;
		#end
		log = [];
	}

	private function isSupported():Bool
	{
		#if (flash || !lime)
		return false;
		#else
		return stage != null && stage.window != null;
		#end
	}

	private function done():Void
	{
		Assert.pass();
	}
}
