package;

import openfl.Lib;
import openfl.display.InteractiveObject;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.events.FocusEvent;
import openfl.events.SoftKeyboardEvent;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import openfl.text.TextFieldType;
import utest.Assert;
import utest.Test;
#if (!flash && lime)
import openfl.display.Window;
import openfl.events.MouseEvent;
#if (js && html5)
import lime._internal.backend.html5.HTML5Window as WindowBackend;
#else
import lime._internal.backend.native.NativeWindow as WindowBackend;
#end
#end

/**
	What happens without a keyboard on the screen was read from Adobe AIR 32 on
	Windows. The rest follows the ActionScript 3.0 reference, with a keyboard that
	the tests stand in for.
**/
#if (!flash && lime)
@:access(lime.ui.Window)
@:access(openfl.display.Stage)
@:access(openfl.display.Window)
#end
class SoftKeyboardTest extends Test
{
	private var a:Sprite;
	private var b:Sprite;
	private var log:Array<String>;
	private var stage:Stage;
	#if (!flash && lime)
	private var window:Window;
	#end

	private function setup():Void
	{
		log = [];
		#if flash
		stage = Lib.current.stage;
		#else
		window = Type.createEmptyInstance(Window);
		window.__scale = 1;
		window.__width = 400;
		window.__height = 300;
		stage = new Stage(window);
		window.stage = stage;
		#end
		a = add("a");
		b = add("b");
	}

	private function teardown():Void
	{
		stage.focus = null;
		stage.removeChild(a);
		stage.removeChild(b);
		#if !flash
		// A stage takes it when no other has, and the tests of an application's stage look for one there
		if (Lib.current.parent == stage) stage.removeChild(Lib.current);
		#end
	}

	private function add(name:String):Sprite
	{
		var sprite = new Sprite();
		sprite.name = name;
		stage.addChild(sprite);
		for (type in [FocusEvent.FOCUS_IN, FocusEvent.FOCUS_OUT]) sprite.addEventListener(type, onEvent);
		listen(sprite);
		return sprite;
	}

	private function listen(object:InteractiveObject):Void
	{
		object.addEventListener(SoftKeyboardEvent.SOFT_KEYBOARD_ACTIVATE, onEvent);
		object.addEventListener(SoftKeyboardEvent.SOFT_KEYBOARD_ACTIVATING, onEvent);
		object.addEventListener(SoftKeyboardEvent.SOFT_KEYBOARD_DEACTIVATE, onEvent);
	}

	private function onEvent(event:Event):Void
	{
		// Only what comes before the keyboard can be prevented
		if (event.type == "softKeyboardActivate" || event.type == "softKeyboardDeactivate") Assert.isFalse(event.cancelable);
		log.push(cast(event.target, InteractiveObject).name + " " + event.type);
	}

	private function takeLog():String
	{
		var text = log.join(", ");
		log = [];
		return text;
	}

	public function test_defaults()
	{
		Assert.isFalse(a.needsSoftKeyboard);
		Assert.isNull(a.softKeyboardInputAreaOfInterest);
		Assert.isTrue(stage.softKeyboardRect.equals(new Rectangle()));
	}

	public function test_request_withoutNeed()
	{
		Assert.isFalse(a.requestSoftKeyboard());
		Assert.isNull(stage.focus);
		Assert.isFalse(stage.requestSoftKeyboard());
		Assert.equals("", takeLog());
	}

	// The object gets the focus even where there is no keyboard to raise
	public function test_request_withoutKeyboard()
	{
		a.needsSoftKeyboard = true;
		Assert.isFalse(a.requestSoftKeyboard());
		Assert.equals(a, stage.focus);
		Assert.equals("a focusIn", takeLog());
		Assert.isFalse(a.requestSoftKeyboard());
		Assert.equals("", takeLog());
	}

	public function test_request_offTheStage()
	{
		var sprite = new Sprite();
		sprite.needsSoftKeyboard = true;
		Assert.isFalse(sprite.requestSoftKeyboard());
		Assert.isNull(stage.focus);
	}

	#if (!flash && lime >= "8.4.0")
	// Gives the stage a keyboard. What the stage asks of the window is logged
	private function useKeyboard(scale:Float = 1):Void
	{
		teardown();
		var backend:WindowRecorder = Type.createEmptyInstance(WindowRecorder);
		backend.log = function(text) log.push(text);
		#if (js && html5)
		@:privateAccess backend.parent = window;
		#end
		window.__scale = scale;
		window.__backend = backend;
		window.__screenKeyboardRect = new lime.math.Rectangle();
		window.onScreenKeyboardShow = new lime.app.Event<Void->Void>();
		window.onScreenKeyboardHide = new lime.app.Event<Void->Void>();
		stage = new KeyboardStage(window);
		window.stage = stage;
		window.onScreenKeyboardShow.add(function() stage.__onLimeScreenKeyboardShow(window));
		window.onScreenKeyboardHide.add(function() stage.__onLimeScreenKeyboardHide(window));
		a = add("a");
		b = add("b");
		a.needsSoftKeyboard = true;
		a.softKeyboardInputAreaOfInterest = new Rectangle(1, 2, 3, 4);
		b.softKeyboardInputAreaOfInterest = new Rectangle(5, 6, 7, 8);
		stage.name = "stage";
	}

	private function show(y:Float = 200):Void
	{
		window.__setScreenKeyboard(true, 0, y, 400, 300 - y);
	}

	private function hide():Void
	{
		window.__setScreenKeyboard(false, 0, 0, 0, 0);
	}

	private function last(type:String):SoftKeyboardEvent
	{
		var result:SoftKeyboardEvent = null;
		stage.addEventListener(type, function(event:SoftKeyboardEvent) result = event);
		switch (type)
		{
			case "softKeyboardActivating": a.requestSoftKeyboard();
			case "softKeyboardActivate": show();
			default: hide();
		}
		return result;
	}

	public function test_request()
	{
		useKeyboard();
		Assert.isTrue(a.requestSoftKeyboard());
		Assert.equals("a focusIn, a softKeyboardActivating, input true, area 1 2 3 4", takeLog());
		Assert.isTrue(stage.softKeyboardRect.isEmpty());
		// It is on its way already
		Assert.isTrue(a.requestSoftKeyboard());
		Assert.equals("", takeLog());

		show();
		Assert.equals("a softKeyboardActivate", takeLog());
		Assert.equals("(x=0, y=200, w=400, h=100)", stage.softKeyboardRect.toString());
		// Another keyboard
		show(150);
		Assert.equals("a softKeyboardActivate", takeLog());
		Assert.equals("(x=0, y=150, w=400, h=150)", stage.softKeyboardRect.toString());

		stage.focus = null;
		Assert.equals("a focusOut, input false", takeLog());
		hide();
		Assert.equals("a softKeyboardDeactivate", takeLog());
		Assert.equals("(x=0, y=0, w=0, h=0)", stage.softKeyboardRect.toString());
	}

	public function test_events()
	{
		useKeyboard();
		var event = last("softKeyboardActivating");
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.equals(a, event.target);
		Assert.equals(a, event.relatedObject);
		Assert.equals("contentTriggered", (event.triggerType : String));
		event = last("softKeyboardActivate");
		Assert.isTrue(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.equals("contentTriggered", (event.triggerType : String));
		// The object has the focus still, so that it was the user who closed the keyboard
		event = last("softKeyboardDeactivate");
		Assert.isTrue(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.equals("userTriggered", (event.triggerType : String));
	}

	public function test_deactivatedByTheProgram()
	{
		useKeyboard();
		a.requestSoftKeyboard();
		show();
		stage.focus = null;
		Assert.equals("contentTriggered", (last("softKeyboardDeactivate").triggerType : String));
	}

	public function test_focus()
	{
		useKeyboard();
		stage.focus = a;
		Assert.equals("a focusIn, a softKeyboardActivating, input true, area 1 2 3 4", takeLog());
		stage.focus = b;
		Assert.equals("a focusOut, b focusIn, input false", takeLog());
		stage.focus = null;
		Assert.equals("b focusOut", takeLog());
	}

	public function test_prevented()
	{
		useKeyboard();
		a.addEventListener(SoftKeyboardEvent.SOFT_KEYBOARD_ACTIVATING, function(event) event.preventDefault());
		Assert.isFalse(a.requestSoftKeyboard());
		Assert.equals(a, stage.focus);
		Assert.equals("a focusIn, a softKeyboardActivating", takeLog());

		// The object before it had the keyboard
		b.needsSoftKeyboard = true;
		b.requestSoftKeyboard();
		takeLog();
		stage.focus = a;
		Assert.equals("b focusOut, a focusIn, a softKeyboardActivating, input false", takeLog());
	}

	// A listener that moves the focus on decides who has the keyboard
	public function test_focusMovedByAListener()
	{
		useKeyboard();
		b.needsSoftKeyboard = true;
		a.addEventListener(SoftKeyboardEvent.SOFT_KEYBOARD_ACTIVATING, function(_) stage.focus = b);
		Assert.isFalse(a.requestSoftKeyboard());
		Assert.equals("a focusIn, a softKeyboardActivating, a focusOut, b focusIn, b softKeyboardActivating, input true, area 5 6 7 8", takeLog());

		stage.focus = null;
		takeLog();
		var c = add("c");
		c.needsSoftKeyboard = true;
		c.addEventListener(FocusEvent.FOCUS_IN, function(_) stage.focus = b);
		stage.focus = c;
		Assert.equals("c focusIn, c focusOut, b focusIn, b softKeyboardActivating, input true, area 5 6 7 8", takeLog());
	}

	// The keyboard stays, and changes hands
	public function test_betweenObjects()
	{
		useKeyboard();
		b.needsSoftKeyboard = true;
		a.requestSoftKeyboard();
		show();
		takeLog();
		b.requestSoftKeyboard();
		Assert.equals("a focusOut, b focusIn, b softKeyboardActivating, input true, area 5 6 7 8, a softKeyboardDeactivate, b softKeyboardActivate", takeLog());
		hide();
		Assert.equals("input false, b softKeyboardDeactivate", takeLog());
	}

	// A listener of the object that loses it may move the focus on
	public function test_betweenObjects_focusMoved()
	{
		useKeyboard();
		b.needsSoftKeyboard = true;
		a.requestSoftKeyboard();
		show();
		var moved = false;
		a.addEventListener(SoftKeyboardEvent.SOFT_KEYBOARD_DEACTIVATE, function(_)
		{
			if (moved) return;
			moved = true;
			stage.focus = a;
		});
		takeLog();
		b.requestSoftKeyboard();
		Assert.equals("a focusOut, b focusIn, b softKeyboardActivating, input true, area 5 6 7 8, a softKeyboardDeactivate, b focusOut, a focusIn, "
			+ "a softKeyboardActivating, input true, area 1 2 3 4, b softKeyboardDeactivate, a softKeyboardActivate",
			takeLog());
	}

	public function test_closedByTheUser()
	{
		useKeyboard();
		a.requestSoftKeyboard();
		show();
		takeLog();
		hide();
		Assert.equals("input false, a softKeyboardDeactivate", takeLog());
		Assert.equals(a, stage.focus);
		// and raised again
		Assert.isTrue(a.requestSoftKeyboard());
		Assert.equals("a softKeyboardActivating, input true, area 1 2 3 4", takeLog());
	}

	public function test_touch()
	{
		useKeyboard();
		for (object in [a, b])
		{
			object.graphics.beginFill(0);
			object.graphics.drawRect(0, 0, 50, 50);
			object.tabEnabled = true;
		}
		b.x = 100;
		var triggers = [];

		// Nothing there takes the focus
		stage.__onMouse(MouseEvent.MOUSE_DOWN, 300, 10, 0);
		Assert.isNull(stage.focus);
		stage.addEventListener(SoftKeyboardEvent.SOFT_KEYBOARD_ACTIVATING, function(event:SoftKeyboardEvent) triggers.push((event.triggerType : String)));

		stage.__onMouse(MouseEvent.MOUSE_DOWN, 10, 10, 0);
		Assert.equals("a focusIn, a softKeyboardActivating, input true, area 1 2 3 4", takeLog());
		show();
		hide();
		takeLog();
		// The object has the focus still
		stage.__onMouse(MouseEvent.MOUSE_DOWN, 10, 10, 0);
		Assert.equals("a softKeyboardActivating, input true, area 1 2 3 4", takeLog());
		show();
		takeLog();
		stage.__onMouse(MouseEvent.MOUSE_DOWN, 110, 10, 0);
		Assert.equals("a focusOut, b focusIn, input false", takeLog());
		Assert.equals("userTriggered", (last("softKeyboardDeactivate").triggerType : String));
		takeLog();
		stage.__onMouse(MouseEvent.MOUSE_DOWN, 110, 10, 0);
		Assert.equals("", takeLog());
		stage.__onMouse(MouseEvent.MOUSE_DOWN, 300, 10, 0);
		Assert.equals("b focusOut", takeLog());
		Assert.isNull(stage.focus);
		Assert.equals("userTriggered,userTriggered", triggers.join(","));
	}

	// A TextField turns text input on by itself, as it gets the focus
	public function test_textField()
	{
		useKeyboard();
		var field = new TextField();
		field.name = "field";
		field.type = TextFieldType.INPUT;
		listen(field);
		stage.addChild(field);
		stage.__focus = field;
		stage.__focusTrigger = "userTriggered";
		var event:SoftKeyboardEvent = null;
		field.addEventListener(SoftKeyboardEvent.SOFT_KEYBOARD_ACTIVATING, function(e:SoftKeyboardEvent) event = e);
		show();
		Assert.equals("field softKeyboardActivating, field softKeyboardActivate", takeLog());
		Assert.isFalse(event.cancelable);
		Assert.equals("userTriggered", (event.triggerType : String));
		show(100);
		Assert.equals("field softKeyboardActivate", takeLog());
		hide();
		Assert.equals("field softKeyboardDeactivate", takeLog());

		// From a sprite to the field, which keeps text input on
		stage.__focus = null;
		a.requestSoftKeyboard();
		show();
		takeLog();
		stage.__focus = field;
		stage.__updateSoftKeyboard("contentTriggered");
		Assert.equals("a softKeyboardDeactivate, field softKeyboardActivate", takeLog());
		// It takes care of text input also when it is said to need the keyboard
		field.needsSoftKeyboard = true;
		stage.__updateSoftKeyboard("contentTriggered");
		Assert.equals("", takeLog());
		stage.__focus = null;
	}

	// One that is not for input is like any other object
	public function test_textField_notInput()
	{
		useKeyboard();
		var field = new TextField();
		field.name = "field";
		field.needsSoftKeyboard = true;
		field.softKeyboardInputAreaOfInterest = new Rectangle(1, 1, 1, 1);
		listen(field);
		stage.addChild(field);
		Assert.isTrue(field.requestSoftKeyboard());
		Assert.equals("field softKeyboardActivating, input true, area 1 1 1 1", takeLog());
	}

	public function test_shownWithoutFocus()
	{
		useKeyboard();
		listen(stage);
		show();
		Assert.equals("stage softKeyboardActivating, stage softKeyboardActivate", takeLog());
		hide();
		Assert.equals("stage softKeyboardDeactivate", takeLog());
	}

	// From the window's points to the stage, and back
	public function test_scale()
	{
		useKeyboard(2);
		stage.__displayMatrix.setTo(4, 0, 0, 2, 40, 20);
		a.softKeyboardInputAreaOfInterest = new Rectangle(10, 20, 30, 40);
		a.requestSoftKeyboard();
		Assert.equals("a focusIn, a softKeyboardActivating, input true, area 40 30 60 40", takeLog());
		window.__setScreenKeyboard(true, 40, 30, 60, 40);
		Assert.equals("(x=10, y=20, w=30, h=40)", stage.softKeyboardRect.toString());
	}

	// Without an area of its own, the object is kept clear of the keyboard
	public function test_area()
	{
		useKeyboard();
		a.softKeyboardInputAreaOfInterest = null;
		a.graphics.beginFill(0);
		a.graphics.drawRect(0, 0, 50, 60);
		a.x = 7;
		a.requestSoftKeyboard();
		Assert.equals("a focusIn, a softKeyboardActivating, input true, area 7 0 50 60", takeLog());
	}

	public function test_anotherWindow()
	{
		useKeyboard();
		var other:Window = Type.createEmptyInstance(Window);
		listen(stage);
		stage.__onLimeScreenKeyboardShow(other);
		stage.window = null;
		stage.__onLimeScreenKeyboardShow(null);
		stage.__setTextInput(true);
		Assert.equals("", takeLog());

		stage.window = window;
		show();
		takeLog();
		stage.__onLimeScreenKeyboardHide(other);
		stage.window = null;
		stage.__onLimeScreenKeyboardHide(null);
		Assert.equals("", takeLog());
		Assert.equals(200.0, stage.softKeyboardRect.y);
		stage.window = window;
		hide();
		Assert.equals("stage softKeyboardDeactivate", takeLog());
	}

	public function test_hiddenWithoutBeingShown()
	{
		useKeyboard();
		listen(stage);
		stage.__onLimeScreenKeyboardHide(window);
		Assert.equals("", takeLog());
	}
	#end
}

#if (!flash && lime >= "8.4.0")
private class KeyboardStage extends Stage
{
	private override function __supportsSoftKeyboard():Bool
	{
		return true;
	}
}

private class WindowRecorder extends WindowBackend
{
	public var log:String->Void;

	public override function setTextInputEnabled(value:Bool):Bool
	{
		log("input " + value);
		return value;
	}

	public override function setTextInputRect(value:lime.math.Rectangle):lime.math.Rectangle
	{
		log("area " + value.x + " " + value.y + " " + value.width + " " + value.height);
		return value;
	}
}
#end
