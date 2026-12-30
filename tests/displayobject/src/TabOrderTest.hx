package;

#if (!flash && lime)
import lime.ui.KeyCode;
import lime.ui.KeyModifier;
#end
import openfl.Lib;
import openfl.display.DisplayObject;
import openfl.display.Shape;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.text.TextField;
import openfl.text.TextFieldType;
import utest.Assert;
import utest.Test;

/**
	Where the Tab key goes.
	A test can't press a key in Flash. All that is expected here is what AIR 32 said to the same
	objects, with the key pressed by the system, except where Shift is held.
**/
@:access(openfl.display.Stage)
class TabOrderTest extends Test
{
	private var stage:Stage;
	private var root:Sprite;

	public function setup():Void
	{
		stage = Lib.current == null ? null : Lib.current.stage;
		root = new Sprite();
		root.name = "root";

		if (!isSupported()) return;

		Lib.current.addChild(root);
		forget();
	}

	public function teardown():Void
	{
		if (!isSupported()) return;

		Lib.current.removeChild(root);
		forget();
	}

	public function test_order():Void
	{
		if (!isSupported()) return done();

		input("A", 200, 0);
		input("B", 0, 0);
		input("C", 100, 0);
		input("D", 0, 50);
		input("E", 200, 50);
		Assert.equals("B C A D E B C", tab(7));
	}

	public function test_aRowCountsAsSixColumns():Void
	{
		if (!isSupported()) return done();

		input("A", 0, 10);
		input("B", 59, 0);
		input("C", 61, 0);
		Assert.equals("B A C B", tab(4));

		clear();
		input("A", 0, 100);
		input("B", 599, 0);
		input("C", 601, 0);
		input("D", 300, 50.5);
		input("E", 300, 49.5);
		Assert.equals("E B A C D E", tab(6));

		clear();
		input("A", 0, 10).height = 100;
		input("B", 50, 30);
		input("C", 100, 12);
		input("D", 150, 5);
		Assert.equals("A C D B", tab(4));
	}

	public function test_placeOnTheStage():Void
	{
		if (!isSupported()) return done();

		var first = put(new Sprite(), "first", 0, 0);
		input("A", 100, 0, first);
		input("B", 0, 50, first);
		var second = put(new Sprite(), "second", 50, 0);
		second.scaleX = 0.5;
		input("C", 0, 0, second);
		input("D", 0, 60, second);
		Assert.equals("C A B D", tab(4));

		// The corner of what is drawn, and not the place of the object
		clear();
		input("A", 100, 0).rotation = 90;
		input("B", 70, 0);
		input("C", 85, 0);
		button("D", 100, 0, -90);
		Assert.equals("D B A C", tab(4));
	}

	public function test_samePlace():Void
	{
		if (!isSupported()) return done();

		// Flash leaves out B
		input("A", 0, 0);
		input("B", 0, 0);
		input("C", 1, 0);
		Assert.equals("A B C A", tab(4));
	}

	public function test_whatTakesPart():Void
	{
		if (!isSupported()) return done();

		input("input", 0, 0);
		input("dynamic", 20, 0).type = TextFieldType.DYNAMIC;
		put(new SimpleButton(shape(), shape(), shape(), shape()), "simple", 40, 0);
		box("sprite", 60, 0);
		button("button", 80, 0);
		box("enabled", 100, 0).tabEnabled = true;
		input("hidden", 120, 0).visible = false;
		input("noMouse", 140, 0).mouseEnabled = false;
		input("clear", 160, 0).alpha = 0;
		input("noTab", 180, 0).tabEnabled = false;
		var hidden = put(new Sprite(), "", 200, 0);
		hidden.visible = false;
		input("inHidden", 0, 0, hidden);
		var closed = put(new Sprite(), "", 220, 0);
		closed.mouseChildren = false;
		input("inNoMouse", 0, 0, closed);
		var noChildren = button("noChildren", 240, 0);
		noChildren.tabChildren = false;
		input("inNoChildren", 0, 0, noChildren);
		input("far", 2000, 0);
		put(new Sprite(), "empty", 0, 0).buttonMode = true;
		Assert.equals("input simple button enabled noMouse clear inNoMouse noChildren far empty", tab(10));

		stage.tabChildren = false;
		stage.focus = null;
		Assert.equals("null", tab(1));
		stage.tabChildren = true;
	}

	public function test_tabIndex():Void
	{
		if (!isSupported()) return done();

		input("A", 0, 0, null, 3);
		input("B", 50, 0, null, 1);
		input("C", 100, 0);
		input("D", 150, 0, null, 2);
		input("E", 30, 0, null, 1);
		Assert.equals("B E D A B", tab(5));
	}

	public function test_tabIndexTakesPart():Void
	{
		if (!isSupported()) return done();

		// Without tabEnabled or buttonMode
		var a = box("A", 0, 0);
		a.tabIndex = 1;
		Assert.isFalse(a.tabEnabled);
		box("B", 30, 0).tabIndex = 0;
		input("C", 60, 0);
		Assert.equals("B A B", tab(3));

		a.tabEnabled = false;
		input("D", 90, 0, null, 2);
		Assert.equals("D B", tab(2));
	}

	public function test_tabIndexOfHidden():Void
	{
		if (!isSupported()) return done();

		input("A", 0, 0, null, 0).visible = false;
		input("B", 50, 0, null, 1);
		input("C", 100, 0);
		input("D", 150, 0, null, 2);
		Assert.equals("B D B", tab(3));
	}

	public function test_focusOnWhatTakesNoPart():Void
	{
		if (!isSupported()) return done();

		input("A", 0, 0);
		var plain = box("plain", 50, 0);
		input("C", 150, 0);
		input("B", 100, 0);
		stage.focus = plain;
		Assert.equals("B C A", tab(3));

		clear();
		input("C", 200, 0);
		plain = box("plain", 100, 0);
		input("B", 30, 0, plain);
		input("A", 0, 0);
		input("D", 250, 0);
		stage.focus = plain;
		Assert.equals("B C D A", tab(4));
		stage.focus = plain;
		Assert.equals("A D", tab(2, true));

		clear();
		input("A", 0, 0, null, 2);
		input("B", 200, 0, null, 0);
		plain = box("plain", 50, 0);
		input("C", 100, 0, null, 1);
		stage.focus = plain;
		Assert.equals("B C A", tab(3));

		// In an object that takes part, and that is in the same place
		clear();
		var holders = [for (i in 0...3) box("ABC".charAt(i), i * 50, 0)];
		for (holder in holders) holder.tabEnabled = true;
		stage.focus = box("plain", 0, 0, holders[1]);
		Assert.equals("C A B", tab(3));
		stage.focus = input("plain", 5, 5, holders[1]);
		holders[1].tabChildren = false;
		Assert.equals("C A B", tab(3));
	}

	public function test_shift():Void
	{
		if (!isSupported()) return done();

		var a = input("A", 100, 0);
		input("B", 0, 0);
		input("C", 50, 0);
		stage.focus = a;
		Assert.equals("C B A C", tab(4, true));
	}

	private function tab(times:Int, shift:Bool = false):String
	{
		var said = [];
		#if (!flash && lime)
		for (i in 0...times)
		{
			stage.window.onKeyDown.dispatch(KeyCode.TAB, shift ? KeyModifier.LEFT_SHIFT : KeyModifier.NONE);
			said.push(stage.focus == null ? "null" : stage.focus.name);
		}
		#end
		return said.join(" ");
	}

	private function input(name:String, x:Float, y:Float, parent:Sprite = null, tabIndex:Int = -1):TextField
	{
		var field = new TextField();
		field.type = TextFieldType.INPUT;
		field.width = 40;
		field.height = 20;
		if (tabIndex > -1) field.tabIndex = tabIndex;
		return put(field, name, x, y, parent);
	}

	private function box(name:String, x:Float, y:Float, parent:Sprite = null):Sprite
	{
		var sprite = put(new Sprite(), name, x, y, parent);
		sprite.graphics.beginFill(0xFF0000);
		sprite.graphics.drawRect(0, 0, 20, 20);
		return sprite;
	}

	private function button(name:String, x:Float, y:Float, left:Float = 0):Sprite
	{
		var sprite = put(new Sprite(), name, x, y);
		sprite.graphics.beginFill(0xFF0000);
		sprite.graphics.drawRect(left, 0, 20, 20);
		sprite.buttonMode = true;
		return sprite;
	}

	private function shape():Shape
	{
		var shape = new Shape();
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawRect(0, 0, 20, 20);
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

	private function clear():Void
	{
		root.removeChildren();
		forget();
	}

	private function forget():Void
	{
		stage.focus = null;
		#if (!flash && lime)
		stage.__currentTabOrderIndex = 0;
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
