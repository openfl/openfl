package;

#if (!flash && lime)
import lime.ui.Touch;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.display.Window;
import openfl.events.Event;
import openfl.events.TouchEvent;
import openfl.Lib;
import utest.Assert;
import utest.Test;

@:access(lime.ui.Window)
@:access(openfl.display.Stage)
@:access(openfl.display.Window)
class TouchTargetTest extends Test
{
	private var below:Sprite;
	private var stage:Stage;
	private var top:Sprite;
	private var touched:Array<String>;

	private function setup():Void
	{
		var window:Window = Type.createEmptyInstance(Window);
		window.__scale = 1;
		window.__width = 100;
		window.__height = 100;
		stage = new Stage(window);
		stage.name = "stage";
		window.stage = stage;

		below = new Sprite();
		below.name = "below";
		below.graphics.beginFill(0xFF0000);
		below.graphics.drawRect(0, 0, 60, 60);
		stage.addChild(below);

		top = new Sprite();
		top.name = "top";
		top.graphics.beginFill(0x00FF00);
		top.graphics.moveTo(0, 0);
		top.graphics.lineTo(80, 0);
		top.graphics.lineTo(0, 80);
		stage.addChild(top);

		touched = [];
		for (type in [TouchEvent.TOUCH_BEGIN, TouchEvent.TOUCH_END])
		{
			stage.addEventListener(type, function(event:Event) touched.push(cast(event.target, openfl.display.DisplayObject).name));
		}
	}

	private function teardown():Void
	{
		stage.removeChild(below);
		stage.removeChild(top);
		// A stage takes it when no other has, and the tests of an application's stage look for one there
		if (Lib.current.parent == stage) stage.removeChild(Lib.current);
	}

	private function touch(x:Float, y:Float):String
	{
		touched = [];
		var touch = new Touch(x / 100, y / 100, 7, 0, 0, 1, 0);
		stage.__onTouch(TouchEvent.TOUCH_BEGIN, touch, true, false, 0);
		stage.__onTouch(TouchEvent.TOUCH_END, touch, true, false, 0);
		return touched.join(" ");
	}

	public function test_shape()
	{
		// A touch finds what a click finds: what is drawn, and not its box
		Assert.equals("top top", touch(10, 10));
		Assert.equals("below below", touch(55, 55));
		Assert.equals("stage stage", touch(70, 70));
	}

	public function test_mouseEnabled()
	{
		top.mouseEnabled = false;
		Assert.equals("below below", touch(10, 10));
		Assert.equals("stage stage", touch(70, 5));

		// What takes no mouse leaves the stage to be the target, whatever it is set to itself
		stage.mouseEnabled = false;
		Assert.equals("stage stage", touch(70, 5));
	}
}
#end
