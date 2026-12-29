package;

import openfl.Lib;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.Graphics;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.text.TextField;
import utest.Assert;
import utest.Test;

/**
	The `dropTarget` of what is dragged.
	A test can't move the mouse in Flash. All that is expected here is what AIR 32 said to the same
	objects, with the mouse moved by the system.
**/
@:access(openfl.display.Stage)
class DragTest extends Test
{
	private var stage:Stage;
	private var root:Sprite;
	private var dragged:Sprite;

	public function setup():Void
	{
		stage = Lib.current == null ? null : Lib.current.stage;
		root = new Sprite();
		dragged = new Sprite();
		draw(dragged.graphics, 30);
		dragged.x = dragged.y = 10;
		root.addChild(dragged);

		if (!isSupported()) return;

		Lib.current.addChild(root);
		move(20, 20);
	}

	public function teardown():Void
	{
		if (!isSupported()) return;

		dragged.stopDrag();
		if (root.parent != null) Lib.current.removeChild(root);
	}

	public function test_dropTarget():Void
	{
		if (!isSupported()) return done();

		var sprite = put(new Sprite(), "sprite", 100, 0);
		draw(sprite.graphics);
		var withShape = put(new Sprite(), "withShape", 200, 0);
		shape("shape", 0, 0, withShape);
		var withBitmap = put(new Sprite(), "withBitmap", 300, 0);
		put(new Bitmap(new BitmapData(80, 80)), "bitmap", 0, 0, withBitmap);
		var text = new TextField();
		text.width = 80;
		text.height = 30;
		put(text, "text", 0, 100);
		var off = put(new Sprite(), "off", 100, 100);
		draw(off.graphics);
		off.mouseEnabled = false;
		shape("hidden", 200, 100).visible = false;
		var closed = put(new Sprite(), "closed", 0, 200);
		draw(closed.graphics);
		closed.mouseChildren = false;
		shape("inClosed", 10, 10, closed);
		shape("clear", 100, 200).alpha = 0;
		var masked = shape("masked", 200, 200);
		masked.mask = shape("mask", 230, 200);

		// What it drags along is no target either
		root.addChild(dragged);
		shape("inDragged", 0, 0, dragged);
		dragged.startDrag();

		Assert.equals("sprite", targetAt(140, 40));
		Assert.equals("shape", targetAt(240, 40));
		Assert.equals("bitmap", targetAt(340, 40));
		Assert.equals("text", targetAt(20, 110));
		Assert.equals("off", targetAt(140, 140));
		Assert.equals("null", targetAt(240, 140));
		Assert.equals("inClosed", targetAt(40, 240));
		Assert.equals("clear", targetAt(140, 240));
		Assert.equals("null", targetAt(215, 240));
		Assert.equals("masked", targetAt(260, 240));
		Assert.equals("sprite", targetAt(140, 40));

		// It stays when the object was dropped
		dragged.stopDrag();
		move(240, 40);
		Assert.equals("sprite", nameOf(dragged.dropTarget));
	}

	private function targetAt(x:Int, y:Int):String
	{
		move(x, y);
		return nameOf(dragged.dropTarget);
	}

	private function nameOf(object:DisplayObject):String
	{
		return object == null ? "null" : object.name;
	}

	private function draw(graphics:Graphics, size:Int = 80):Void
	{
		graphics.beginFill(0xFF0000);
		graphics.drawRect(0, 0, size, size);
	}

	private function shape(name:String, x:Float, y:Float, parent:Sprite = null):Shape
	{
		var shape = put(new Shape(), name, x, y, parent);
		draw(shape.graphics);
		return shape;
	}

	private function put<T:DisplayObject>(object:T, name:String, x:Float, y:Float, parent:Sprite = null):T
	{
		object.name = name;
		object.x = x;
		object.y = y;
		(parent == null ? root : parent).addChild(object);
		return object;
	}

	private function move(x:Int, y:Int):Void
	{
		#if (!flash && lime)
		stage.window.onMouseMove.dispatch(x, y);
		// The stage keeps moves back until then
		stage.application.onUpdate.dispatch(0);
		#end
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
