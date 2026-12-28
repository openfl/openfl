package;

import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.Shape;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.errors.TypeError;
import openfl.events.MouseEvent;
import openfl.filters.DropShadowFilter;
import openfl.geom.ColorTransform;
import openfl.geom.Rectangle;
import utest.Assert;
import utest.Test;

class SimpleButtonTest extends Test
{
	public function test_new_()
	{
		var button = new SimpleButton();

		Assert.isTrue(button.enabled);
		Assert.isTrue(button.useHandCursor);
		Assert.isTrue(button.tabEnabled);

		Assert.isFalse(button.trackAsMenu);

		#if flash
		Assert.isFalse(button.hasEventListener(MouseEvent.MOUSE_DOWN));
		Assert.isFalse(button.hasEventListener(MouseEvent.MOUSE_OUT));
		Assert.isFalse(button.hasEventListener(MouseEvent.MOUSE_OVER));
		Assert.isFalse(button.hasEventListener(MouseEvent.MOUSE_UP));
		#else
		Assert.isTrue(button.hasEventListener(MouseEvent.MOUSE_DOWN));
		Assert.isTrue(button.hasEventListener(MouseEvent.MOUSE_OUT));
		Assert.isTrue(button.hasEventListener(MouseEvent.MOUSE_OVER));
		Assert.isTrue(button.hasEventListener(MouseEvent.MOUSE_UP));
		#end
	}

	public function test_downState()
	{
		var down = new Sprite();

		var button = new SimpleButton();

		Assert.isNull(button.downState);

		button.downState = down;

		Assert.equals(down, cast(button.downState, Sprite));
	}

	public function test_enabled()
	{
		var button = new SimpleButton();

		Assert.isTrue(button.enabled);

		button.enabled = false;

		Assert.isFalse(button.enabled);
	}

	public function test_filters()
	{
		// AIR 32 gives these pixels
		var up = createSquare(0xFF0000);
		var button = new SimpleButton(up, up, up, up);
		var parent = new Sprite();
		parent.addChild(button);
		Assert.equals("FFFF0000 FFFF0000 0 0 0", draw(parent));

		button.filters = [new DropShadowFilter(6, 45, 0x0000FF, 1, 0, 0, 1, 1)];
		Assert.equals("FFFF0000 FFFF0000 FF0000FF 0 0", draw(parent));

		up.graphics.clear();
		up.graphics.beginFill(0x00FF00);
		up.graphics.drawRect(0, 0, 14, 14);
		Assert.equals("FF00FF00 FF00FF00 FF00FF00 FF0000FF 0", draw(parent));

		button.upState = createSquare(0xFFFF00);
		Assert.equals("FFFFFF00 FFFFFF00 FF0000FF 0 0", draw(parent));

		button.x = 6;
		button.y = 6;
		Assert.equals("0 0 FFFFFF00 FF0000FF 0", draw(parent));

		button.filters = null;
		Assert.equals("0 0 FFFFFF00 0 0", draw(parent));

		button.x = 0;
		button.y = 0;
		button.transform.colorTransform = new ColorTransform(1, 0.5, 1, 1, 0, 0, 0x40);
		Assert.equals("FFFF7F40 FFFF7F40 0 0 0", draw(parent));

		button.transform.colorTransform = new ColorTransform();
		button.upState = createSquare(0xFF0000);
		button.scrollRect = new Rectangle(2, 2, 4, 4);
		button.filters = [new DropShadowFilter(6, 45, 0x0000FF, 1, 0, 0, 1, 1)];
		Assert.equals("FFFF0000 FF0000FF 0 0 0", draw(parent));
	}

	#if !flash
	@:access(openfl.display.DisplayObject)
	@:access(openfl.display.DisplayObjectRenderer)
	public function test_stateOnStageMarksButton()
	{
		// Once it was drawn on the stage, a state that changes is drawn into the button's bitmap again
		var up = createSquare(0xFF0000);
		var button = new SimpleButton(up, up, up, up);
		var parent = new Sprite();
		parent.addChild(button);
		draw(parent);
		var stage = openfl.Lib.current.stage;
		// Without a display, Lime before 8.4 gives a window that nothing is drawn on
		var isDrawn = stage != null && stage.__renderer != null;
		#if !js
		if (isDrawn && stage.context3D == null && stage.window.context.cairo == null) isDrawn = false;
		#end
		if (!isDrawn)
		{
			Assert.pass();
			return;
		}
		stage.addChild(parent);
		var forceRender = stage.__forceRender;
		stage.__forceRender = true;
		stage.__render(stage.window.context);
		stage.__forceRender = forceRender;
		Assert.isFalse(up.__renderDirty);
		button.__renderDirty = false;
		up.graphics.drawRect(0, 0, 4, 4);
		Assert.isTrue(button.__renderDirty);
		stage.removeChild(parent);
	}
	#end

	private static function createSquare(color:Int):Shape
	{
		var shape = new Shape();
		shape.graphics.beginFill(color);
		shape.graphics.drawRect(0, 0, 10, 10);
		shape.graphics.endFill();
		return shape;
	}

	private static function draw(object:DisplayObject):String
	{
		var bitmapData = new BitmapData(40, 40, true, 0);
		bitmapData.draw(object);
		return [for (i in [1, 5, 12, 16, 22]) StringTools.hex(bitmapData.getPixel32(i, i))].join(" ");
	}

	public function test_hitTestState()
	{
		var hit = new Sprite();

		var button = new SimpleButton();

		#if flash
		Assert.isNull(button.hitTestState);
		#else
		Assert.notNull(button.hitTestState);
		Assert.isOfType(button.hitTestState, DisplayObject);
		#end

		button.hitTestState = hit;

		Assert.equals(hit, cast(button.hitTestState, Sprite));
	}

	public function test_overState()
	{
		var over = new Sprite();

		var button = new SimpleButton();

		Assert.isNull(button.overState);

		button.overState = over;

		Assert.equals(over, cast(button.overState, Sprite));
	}

	public function test_soundTransform()
	{
		var button = new SimpleButton();

		var message = "nothing thrown";

		try
		{
			button.soundTransform = null;
		}
		catch (error:TypeError)
		{
			message = error.message;
		}

		Assert.equals("Error #2007: Parameter sndTransform must be non-null.", message);

		var t1 = button.soundTransform;
		var t2 = button.soundTransform;

		Assert.notNull(t1);
		Assert.notNull(t2);

		Assert.notEquals(t1, t2);

		Assert.equals(t1.volume, t2.volume);
		Assert.equals(t1.pan, t2.pan);
	}

	public function test_tabEnabled()
	{
		var simpleButton = new SimpleButton();
		Assert.isTrue(simpleButton.tabEnabled);

		simpleButton.tabEnabled = false;
		Assert.isFalse(simpleButton.tabEnabled);

		simpleButton.tabEnabled = true;
		Assert.isTrue(simpleButton.tabEnabled);
	}

	public function test_trackAsMenu()
	{
		var button = new SimpleButton();

		Assert.isFalse(button.trackAsMenu);

		button.trackAsMenu = true;

		Assert.isTrue(button.trackAsMenu);
	}

	public function test_upState()
	{
		var up = new Sprite();

		var button = new SimpleButton();

		#if flash
		Assert.isNull(button.upState);
		#else
		Assert.notNull(button.upState);
		Assert.isOfType(button.upState, DisplayObject);
		#end

		button.upState = up;

		Assert.equals(up, cast(button.upState, Sprite));
	}

	public function test_useHandCursor()
	{
		var button = new SimpleButton();

		Assert.isTrue(button.useHandCursor);

		button.useHandCursor = false;

		Assert.isFalse(button.useHandCursor);
	}
}
