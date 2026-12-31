package;

import openfl.Lib;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.Graphics;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.MouseEvent;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import utest.Assert;
import utest.Test;

/**
	`startDrag()`, `stopDrag()` and `dropTarget`.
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

	public function test_mouseMoveSeesTheNewPlace():Void
	{
		if (!isSupported()) return done();

		var said = "";
		var below = put(new Sprite(), "below", 100, 0);
		draw(below.graphics, 80);
		root.addChild(dragged);
		var listener = function(event:MouseEvent) said = place() + " " + (event.target == dragged) + " " + nameOf(dragged.dropTarget);
		stage.addEventListener(MouseEvent.MOUSE_MOVE, listener);
		dragged.startDrag();
		move(140, 40);
		stage.removeEventListener(MouseEvent.MOUSE_MOVE, listener);
		Assert.equals("130,30 true below", said);
	}

	public function test_mouseUpElsewhere():Void
	{
		if (!isSupported()) return done();

		var said = "";
		var listener = function(_) said = place();
		stage.addEventListener(MouseEvent.MOUSE_UP, listener);
		dragged.startDrag();
		#if (!flash && lime)
		stage.window.onMouseUp.dispatch(50, 60, 0);
		#end
		stage.removeEventListener(MouseEvent.MOUSE_UP, listener);
		Assert.equals("40,50", said);
	}

	public function test_lockCenter():Void
	{
		if (!isSupported()) return done();

		dragged.startDrag(true);
		Assert.equals("10,10", place());
		// It doesn't wait for the mouse to move
		frame();
		Assert.equals("20,20", place());

		dragged.x = 100;
		frame();
		Assert.equals("100,20", place());
		move(22, 22);
		Assert.equals("22,22", place());

		root.x = 50;
		frame();
		Assert.equals("22,22", place());
		move(21, 21);
		Assert.equals("-29,21", place());
	}

	public function test_bounds():Void
	{
		if (!isSupported()) return done();

		dragged.startDrag(false, new Rectangle(0, 0, 50, 50));
		move(120, 20);
		Assert.equals("50,10", place());
		move(100, 20);
		Assert.equals("50,10", place());
		move(40, 20);
		Assert.equals("30,10", place());

		dragged.x = 90;
		move(45, 20);
		Assert.equals("50,10", place());
		dragged.stopDrag();

		dragged.startDrag(true, new Rectangle(150, 105, -100, -60));
		frame();
		Assert.equals("50,45", place());
		move(60, 40);
		Assert.equals("60,45", place());
	}

	public function test_placeSetWhileDragged():Void
	{
		if (!isSupported()) return done();

		dragged.startDrag();
		dragged.x = 200;
		frame();
		Assert.equals("200,10", place());
		move(25, 20);
		Assert.equals("205,10", place());
	}

	public function test_parentChangesWhileDragged():Void
	{
		if (!isSupported()) return done();

		dragged.x = 200;
		dragged.startDrag();
		root.x = 50;
		move(30, 20);
		Assert.equals("210,10", place());
		root.scaleX = 2;
		move(40, 20);
		Assert.equals("215,10", place());
		root.scaleX = 1;
		move(50, 20);
		Assert.equals("225,10", place());
	}

	public function test_turnedParent():Void
	{
		if (!isSupported()) return done();

		var turned = turn();
		turned.addChild(dragged);
		dragged.x = 10;
		dragged.y = -20;
		dragged.startDrag();
		move(60, 20);
		Assert.equals("10,-60", place());
		move(60, 60);
		Assert.equals("30,-60", place());
	}

	public function test_otherParent():Void
	{
		if (!isSupported()) return done();

		var turned = turn();
		dragged.startDrag();
		turned.addChild(dragged);
		move(30, 30);
		Assert.equals("15,0", place());
		root.addChild(dragged);
		move(40, 40);
		Assert.equals("25,10", place());

		// In another container that moves to another parent
		var holder = new Sprite();
		root.addChild(holder);
		holder.addChild(dragged);
		Lib.current.addChild(holder);
		move(50, 50);
		Assert.equals("35,20", place());
		Lib.current.removeChild(holder);
	}

	public function test_removed():Void
	{
		if (!isSupported()) return done();

		dragged.startDrag();
		root.removeChild(dragged);
		move(70, 70);
		root.addChild(dragged);
		move(80, 80);
		Assert.equals("10,10", place());

		root.removeChild(dragged);
		dragged.startDrag();
		root.addChild(dragged);
		move(90, 90);
		Assert.equals("10,10", place());
	}

	public function test_oneAtATime():Void
	{
		if (!isSupported()) return done();

		var other = put(new Sprite(), "other", 100, 100);
		dragged.startDrag();
		other.startDrag();
		move(30, 30);
		Assert.equals("10,10", place());
		Assert.equals("110,110", place(other));

		// Any object ends the drag, on the stage or not
		dragged.stopDrag();
		move(40, 40);
		Assert.equals("110,110", place(other));

		other.startDrag();
		new Sprite().stopDrag();
		move(50, 50);
		Assert.equals("110,110", place(other));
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

	public function test_dropTargetOfAMouseThatRests():Void
	{
		if (!isSupported()) return done();

		var below = shape("below", 200, 100);
		root.addChild(dragged);
		move(240, 140);
		Assert.isNull(dragged.dropTarget);
		dragged.startDrag();
		Assert.isNull(dragged.dropTarget);
		frame();
		Assert.equals("below", nameOf(dragged.dropTarget));

		below.x = 300;
		dragged.stopDrag();
		Assert.isNull(dragged.dropTarget);
	}

	private function turn():Sprite
	{
		var turned = put(new Sprite(), "turned", 0, 0);
		turned.rotation = 90;
		turned.scaleX = 2;
		return turned;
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

	private function place(object:DisplayObject = null):String
	{
		if (object == null) object = dragged;
		return Math.round(object.x) + "," + Math.round(object.y);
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

	private function frame():Void
	{
		#if (!flash && lime)
		// The stage also looks again at what is under a mouse that rests
		stage.application.onUpdate.dispatch(0);
		stage.window.onRender.dispatch(stage.window.context);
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
