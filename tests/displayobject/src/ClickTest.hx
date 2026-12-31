package;

#if (!flash && lime)
import lime.ui.KeyCode;
import lime.ui.KeyModifier;
import lime.ui.MouseWheelMode;
import lime.ui.Touch;
#end
import openfl.Lib;
import openfl.display.InteractiveObject;
import openfl.display.MovieClip;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.MouseEvent;
import openfl.geom.Matrix;
import openfl.text.TextField;
import utest.Assert;
import utest.Test;

/**
	When the mouse and the keyboard click an object, and when a second click is a double click.
	A test can't press a button or a key in Flash. All that is expected here is what AIR 32 said to
	the same objects on Windows, with the buttons and the keys pressed by the system.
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
		stage.focus = null;
		stage.stageFocusRect = true;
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

	// The Enter key

	public function test_enterClicksAButton():Void
	{
		if (!isSupported()) return done();

		var button = new SimpleButton(box("up"), box("over"), box("down"), box("hit"));
		button.name = "button";
		var clip = new MovieClip();
		clip.name = "clip";
		clip.buttonMode = true;
		clip.enabled = false;
		a.buttonMode = true;

		for (object in ([a, button, clip] : Array<InteractiveObject>))
		{
			root.addChild(object);
			focus(object);
			var name = object.name;
			press();
			Assert.equals('keyDown $name, click $name', said());
			release();
			Assert.equals('keyUp $name', said());
		}
	}

	public function test_enterThatIsHeldClicksAgain():Void
	{
		if (!isSupported()) return done();

		a.buttonMode = true;
		focus(a);
		press();
		press();
		release();
		Assert.equals("keyDown a, click a, keyDown a, click a, keyUp a", said());
	}

	public function test_enterWithoutAButton():Void
	{
		if (!isSupported()) return done();

		focus(a);
		press();
		Assert.equals("keyDown a", said());

		// Not the button that the focused object is in
		var child = box("child");
		a.buttonMode = true;
		a.addChild(child);
		focus(child);
		press();
		Assert.equals("keyDown child", said());

		focus(null);
		press();
		Assert.equals("keyDown stage", said());
	}

	public function test_enterOnAButtonThatTakesNoMouse():Void
	{
		if (!isSupported()) return done();

		a.buttonMode = true;
		a.mouseEnabled = false;
		focus(a);
		press();
		Assert.equals("keyDown a", said());

		a.mouseEnabled = true;
		a.visible = false;
		focus(a);
		press();
		Assert.equals("keyDown a", said());

		a.visible = true;
		a.alpha = 0;
		a.tabEnabled = false;
		root.mouseChildren = false;
		focus(a);
		press();
		Assert.equals("keyDown a, click a", said());
	}

	public function test_enterAndTheFocusRect():Void
	{
		if (!isSupported()) return done();

		var button = new SimpleButton(box("up"), box("over"), box("down"), box("hit"));
		button.name = "button";
		root.addChild(button);
		a.buttonMode = true;

		focus(a);
		for (value in [true, false])
		{
			a.focusRect = value;
			press();
			Assert.equals("keyDown a, click a", said());
		}

		focus(button);
		button.focusRect = false;
		press();
		Assert.equals("keyDown button", said());

		stage.stageFocusRect = false;
		button.focusRect = null;
		press();
		Assert.equals("keyDown button", said());

		focus(a);
		a.focusRect = null;
		press();
		Assert.equals("keyDown a", said());
	}

	public function test_enterThatAListenerStops():Void
	{
		if (!isSupported()) return done();

		var act:Event->Void = null;
		var listener = function(event:Event) act(event);
		a.buttonMode = true;
		a.addEventListener(KeyboardEvent.KEY_DOWN, listener);
		focus(a);

		act = function(event) event.preventDefault();
		press();
		Assert.equals("keyDown a", said());

		act = function(event) event.stopImmediatePropagation();
		press();
		Assert.equals("", said());

		act = function(event) event.stopPropagation();
		press();
		Assert.equals("click a", said());
	}

	public function test_enterAfterAListenerMovedTheFocus():Void
	{
		if (!isSupported()) return done();

		var b = box("b");
		b.buttonMode = true;
		root.addChild(b);
		a.buttonMode = true;
		a.addEventListener(KeyboardEvent.KEY_DOWN, function(_) stage.focus = b);
		focus(a);
		press();
		Assert.equals("keyDown a, click b", said());

		a.addEventListener(KeyboardEvent.KEY_DOWN, function(_) root.removeChild(a));
		focus(a);
		press();
		// The listener above has moved the focus before
		Assert.equals("keyDown a, click b", said());
	}

	// The wheel

	public function test_placeOfTheWheelOnAScaledStage():Void
	{
		if (!isSupported()) return done();

		#if (!flash && lime)
		var said = "";
		var listener = function(event:MouseEvent)
		{
			said += '${event.type} ${Math.round(event.localX)},${Math.round(event.localY)} ${Math.round(event.stageX)},${Math.round(event.stageY)} ';
		};
		var matrix = stage.__displayMatrix;
		stage.__displayMatrix = new Matrix(2, 0, 0, 2, 10, 20);
		a.x = 5;
		a.y = 3;
		for (type in [MouseEvent.MOUSE_DOWN, MouseEvent.MOUSE_WHEEL]) a.addEventListener(type, listener);
		stage.window.onMouseDown.dispatch(70, 60, 0);
		stage.window.onMouseWheel.dispatch(0, 1, MouseWheelMode.LINES);
		stage.window.onMouseUp.dispatch(70, 60, 0);
		stage.__displayMatrix = matrix;
		Assert.equals("mouseDown 25,17 30,20 mouseWheel 25,17 30,20 ", said);
		#end
	}

	private function types():Array<String>
	{
		return [MouseEvent.CLICK, MouseEvent.DOUBLE_CLICK, KeyboardEvent.KEY_DOWN, KeyboardEvent.KEY_UP];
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

	private function focus(object:InteractiveObject):Void
	{
		stage.focus = object;
		log = [];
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

	private function press():Void
	{
		#if (!flash && lime)
		stage.window.onKeyDown.dispatch(KeyCode.RETURN, KeyModifier.NONE);
		#end
	}

	private function release():Void
	{
		#if (!flash && lime)
		stage.window.onKeyUp.dispatch(KeyCode.RETURN, KeyModifier.NONE);
		#end
	}

	// As if the last click had been a second ago
	private function wait():Void
	{
		#if (!flash && lime)
		stage.__lastClickTime -= 1000;
		#end
	}

	public function testScaleKeepsWholePixels():Void
	{
		#if (!flash && lime)
		if (!isSupported()) return done();

		var before = stage.__displayMatrix.clone();
		// What a window has whose scale is a tiny bit more than 1
		stage.__displayMatrix.setTo(1 + 1 / 600000000, 0, 0, 1 + 1 / 600000000, 0, 0);
		var field = new TextField();
		field.name = "field";
		field.x = 294;
		field.y = 210;
		root.addChild(field);
		stage.__onMouse(MouseEvent.MOUSE_DOWN, 294, 210, 0);
		var x = stage.mouseX, y = stage.mouseY;
		stage.__onMouse(MouseEvent.MOUSE_UP, 294, 210, 0);
		var clicked = said();
		stage.__onMouse(MouseEvent.MOUSE_MOVE, 294.25, 210.5, 0);
		var between = stage.mouseX;
		stage.__displayMatrix.copyFrom(before);

		Assert.equals(294.0, x);
		Assert.equals(210.0, y);
		Assert.isTrue(clicked.indexOf("click field") >= 0, clicked);
		Assert.floatEquals(294.25, between, 0.0001);
		#else
		done();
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
