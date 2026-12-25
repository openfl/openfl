package;

#if (!flash && lime)
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.display.Window;
import openfl.errors.Error;
import openfl.events.Event;
import openfl.events.IMEEvent;
import openfl.events.TextEvent;
import openfl.geom.Rectangle;
import openfl.Lib;
import openfl.system.IME;
import openfl.system.System;
import openfl.text.ime.CompositionAttributeRange;
import openfl.text.ime.IIMEClient;
import openfl.Vector;
import utest.Assert;
import utest.Test;
#if (js && html5)
import lime._internal.backend.html5.HTML5Window as WindowBackend;
#else
import lime._internal.backend.native.NativeWindow as WindowBackend;
#end

/**
	What a composition with an IME does, as the window reports it. No IME could be
	used with Adobe AIR for these, so they follow the ActionScript 3.0 reference.
**/
@:access(lime.ui.Window)
@:access(openfl.display.Stage)
@:access(openfl.display.Window)
@:access(openfl.events.UncaughtErrorEvents)
class CompositionTest extends Test
{
	private var a:Sprite;
	private var b:Sprite;
	private var client:ClientRecorder;
	private var log:Array<String>;
	private var stage:Stage;
	private var window:Window;

	private function setup():Void
	{
		log = [];
		window = Type.createEmptyInstance(Window);
		var backend:InputRecorder = Type.createEmptyInstance(InputRecorder);
		backend.log = write;
		#if (js && html5)
		@:privateAccess backend.parent = window;
		#end
		window.__backend = backend;
		window.__scale = 1;
		window.__width = 400;
		window.__height = 300;
		stage = new Stage(window);
		stage.name = "stage";
		window.stage = stage;
		client = new ClientRecorder(write);
		a = add("a");
		b = add("b");
		stage.focus = a;
		System.ime.addEventListener(IMEEvent.IME_COMPOSITION, onComposition);
		log = [];
	}

	private function teardown():Void
	{
		// Ends a composition that a test left
		stage.__onLimeTextEdit(window, "", 0, 0);
		System.ime.removeEventListener(IMEEvent.IME_COMPOSITION, onComposition);
		stage.focus = null;
		stage.removeChild(a);
		stage.removeChild(b);
		// A stage takes it when no other has, and the tests of an application's stage look for one there
		if (Lib.current.parent == stage) stage.removeChild(Lib.current);
	}

	private function add(name:String):Sprite
	{
		var sprite = new Sprite();
		sprite.name = name;
		sprite.addEventListener(IMEEvent.IME_START_COMPOSITION, function(event:IMEEvent)
		{
			write(name + " start");
			event.imeClient = client;
		});
		sprite.addEventListener(TextEvent.TEXT_INPUT, function(event:TextEvent) write(name + " input " + event.text));
		stage.addChild(sprite);
		return sprite;
	}

	private function onComposition(event:IMEEvent):Void
	{
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isTrue(event.target == System.ime);
		write("composition " + event.text);
	}

	private function write(text:String):Void
	{
		log.push(text);
	}

	private function takeLog():String
	{
		var text = log.join(", ");
		log = [];
		return text;
	}

	private function edit(text:String, start:Int = 0, length:Int = 0):Void
	{
		stage.__onLimeTextEdit(window, text, start, length);
	}

	private function enter(text:String):Void
	{
		stage.__onLimeTextInput(window, text);
	}

	private function getErrorID(call:Void->Void):Int
	{
		try
		{
			call();
		}
		catch (e:Error)
		{
			return e.errorID;
		}
		return 0;
	}

	public function test_composition()
	{
		edit("n", 1);
		Assert.equals("a start, update n [0-1] 1 1", takeLog());
		edit("ni", 2);
		Assert.equals("update ni [0-2] 2 2", takeLog());
		enter("\u4F60");
		Assert.equals("confirm \u4F60 false, composition \u4F60, a input \u4F60", takeLog());
		// It is over
		edit("");
		Assert.equals("", takeLog());
		edit("h", 1);
		Assert.equals("a start, update h [0-1] 1 1", takeLog());
	}

	public function test_canceled()
	{
		edit("n", 1);
		takeLog();
		edit("");
		Assert.equals("confirm  false", takeLog());
		edit("");
		edit(null);
		Assert.equals("", takeLog());
	}

	public function test_withoutComposition()
	{
		enter("x");
		Assert.equals("a input x", takeLog());
	}

	// The part that is being changed has another attribute than what is before and after it
	public function test_attributes()
	{
		edit("abcd", 0, 4);
		Assert.equals("a start, update abcd [0-4*] 0 4", takeLog());
		edit("abcd", 0, 2);
		Assert.equals("update abcd [0-2*, 2-4] 0 2", takeLog());
		edit("abcd", 1, 2);
		Assert.equals("update abcd [0-1, 1-3*, 3-4] 1 3", takeLog());
		edit("abcd", 2, 2);
		Assert.equals("update abcd [0-2, 2-4*] 2 4", takeLog());
		edit("abcd", 0, 0);
		Assert.equals("update abcd [0-4] 0 0", takeLog());
		// Not beyond the end
		edit("abcd", 3, 5);
		Assert.equals("update abcd [0-3, 3-4*] 3 4", takeLog());
		edit("abcd", -1, 0);
		Assert.equals("update abcd [0-4] 0 0", takeLog());
	}

	// The window counts UTF-16 units, but strings on Neko are in UTF-8
	public function test_indices()
	{
		var text = "\u3042e\u00E9";
		var one = "\u3042".length;
		var two = "\u3042e".length;
		edit(text, 1, 1);
		Assert.equals('a start, update $text [0-$one, $one-$two*, $two-${text.length}] $one $two', takeLog());
		edit(text, 3, 0);
		Assert.equals('update $text [0-${text.length}] ${text.length} ${text.length}', takeLog());
		var pair = #if haxe4 "\u{20000}a" #else "ab" #end;
		var end = pair.length - 1;
		edit(pair, #if haxe4 2 #else 1 #end, 1);
		Assert.equals('update $pair [0-$end, $end-${pair.length}*] $end ${pair.length}', takeLog());
	}

	public function test_event()
	{
		var event:IMEEvent = null;
		var phases = [];
		a.addEventListener(IMEEvent.IME_START_COMPOSITION, function(e:IMEEvent) event = e);
		stage.addEventListener(IMEEvent.IME_START_COMPOSITION, function(_) phases.push("bubbling"));
		stage.addEventListener(IMEEvent.IME_START_COMPOSITION, function(e:IMEEvent) phases.push(cast(e.currentTarget, Stage).name + " capture"), true);
		edit("n", 1);
		Assert.notNull(event);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isTrue(event.target == a);
		Assert.equals("", event.text);
		Assert.same(["stage capture"], phases);
	}

	// The window of the IME opens beside the text, which the client places in the object that has the focus
	public function test_area()
	{
		a.x = 100;
		a.y = 50;
		client.bounds = new Rectangle(1, 2, 3, 4);
		client.compositionStart = 7;
		client.compositionEnd = 8;
		edit("n", 1);
		Assert.equals("a start, update n [0-1] 1 1, bounds 7-8, area 101 52 3 4", takeLog());
	}

	// Without the focus on an object, the stage has it
	public function test_noFocus()
	{
		stage.focus = null;
		log = [];
		var targets = [];
		stage.addEventListener(IMEEvent.IME_START_COMPOSITION, function(event:IMEEvent) targets.push(event.target == stage));
		edit("n", 1);
		enter("x");
		Assert.same([true], targets);
		Assert.equals("composition x", takeLog());
	}

	// Without a client, only the events come
	public function test_noClient()
	{
		client = null;
		edit("n", 1);
		edit("ni", 2);
		enter("x");
		Assert.equals("a start, composition x, a input x", takeLog());
	}

	public function test_focusChange()
	{
		edit("n", 1);
		takeLog();
		stage.focus = b;
		log = [];
		edit("ni", 2);
		Assert.equals("confirm  false, b start, update ni [0-2] 2 2", takeLog());
		enter("x");
		Assert.equals("confirm x false, composition x, b input x", takeLog());
	}

	public function test_compositionAbandoned()
	{
		edit("n", 1);
		takeLog();
		IME.compositionAbandoned();
		Assert.equals("confirm null true, input false, input true", takeLog());
		IME.compositionAbandoned();
		Assert.equals("", takeLog());
		// What was abandoned is not reported as composed
		enter("x");
		Assert.equals("a input x", takeLog());
	}

	public function test_compositionAbandoned_inListener()
	{
		a.addEventListener(IMEEvent.IME_START_COMPOSITION, function(_) IME.compositionAbandoned());
		edit("n", 1);
		Assert.equals("a start, input false, input true", takeLog());
	}

	public function test_compositionAbandoned_inClient()
	{
		client.bounds = new Rectangle(1, 2, 3, 4);
		client.onUpdate = IME.compositionAbandoned;
		edit("n", 1);
		Assert.equals("a start, update n [0-1] 1 1, confirm null true, input false, input true", takeLog());
	}

	// The window cannot do these. AIR throws the same error when an IME does not follow
	public function test_commands()
	{
		edit("n", 1);
		Assert.equals(2063, getErrorID(IME.doConversion));
		Assert.equals(2063, getErrorID(function() IME.setCompositionString("x")));
		IME.compositionSelectionChanged(0, 1);
		enter("x");
		Assert.equals(0, getErrorID(IME.doConversion));
		Assert.equals(0, getErrorID(function() IME.setCompositionString("x")));
	}

	public function test_otherWindow()
	{
		var other:Window = Type.createEmptyInstance(Window);
		stage.__onLimeTextEdit(other, "n", 1, 0);
		Assert.equals("", takeLog());
	}

	public function test_close()
	{
		edit("n", 1);
		takeLog();
		stage.__onLimeWindowClose(window);
		Assert.equals("confirm  false", takeLog().split(", ")[0]);
		// Nothing is composed any more
		Assert.equals(0, getErrorID(IME.doConversion));
	}

	public function test_error()
	{
		var errors = [];
		var listener = function(event:openfl.events.UncaughtErrorEvent):Void
		{
			event.preventDefault();
			errors.push(event.error);
		};
		var uncaughtErrorEvents = Lib.current.loaderInfo.uncaughtErrorEvents;
		var enabled = uncaughtErrorEvents.__enabled;
		uncaughtErrorEvents.addEventListener(openfl.events.UncaughtErrorEvent.UNCAUGHT_ERROR, listener);
		client.onUpdate = function() throw "update";
		client.onConfirm = function() throw "confirm";
		edit("n", 1);
		enter("x");
		uncaughtErrorEvents.removeEventListener(openfl.events.UncaughtErrorEvent.UNCAUGHT_ERROR, listener);
		// Without a listener, the stage of an application would dispatch in another way from now on, also for other tests
		uncaughtErrorEvents.__enabled = enabled;
		Assert.same(["update", "confirm"], errors);
		Assert.equals("a start, update n [0-1] 1 1, confirm x false, a input x", takeLog());
	}
}

private class ClientRecorder implements IIMEClient
{
	public var bounds:Rectangle;
	public var compositionStart:Int = 0;
	public var compositionEnd:Int = 0;
	public var compositionEndIndex(get, never):Int;
	public var compositionStartIndex(get, never):Int;
	public var selectionActiveIndex(get, never):Int;
	public var selectionAnchorIndex(get, never):Int;
	public var verticalTextLayout(get, never):Bool;
	public var onConfirm:Void->Void;
	public var onUpdate:Void->Void;

	private var log:String->Void;

	public function new(log:String->Void)
	{
		this.log = log;
	}

	public function confirmComposition(text:String = null, preserveSelection:Bool = false):Void
	{
		log("confirm " + text + " " + preserveSelection);
		if (onConfirm != null) onConfirm();
	}

	public function getTextBounds(startIndex:Int, endIndex:Int):Rectangle
	{
		if (bounds != null) log("bounds " + startIndex + "-" + endIndex);
		return bounds;
	}

	public function getTextInRange(startIndex:Int, endIndex:Int):String
	{
		return null;
	}

	public function selectRange(anchorIndex:Int, activeIndex:Int):Void {}

	public function updateComposition(text:String, attributes:Vector<CompositionAttributeRange>, compositionStartIndex:Int, compositionEndIndex:Int):Void
	{
		var ranges = [];
		for (range in attributes)
		{
			ranges.push(range.relativeStart + "-" + range.relativeEnd + (range.selected ? "*" : "") + (range.converted ? "!" : ""));
		}
		log("update " + text + " [" + ranges.join(", ") + "] " + compositionStartIndex + " " + compositionEndIndex);
		if (onUpdate != null) onUpdate();
	}

	private function get_compositionEndIndex():Int
	{
		return compositionEnd;
	}

	private function get_compositionStartIndex():Int
	{
		return compositionStart;
	}

	private function get_selectionActiveIndex():Int
	{
		return 0;
	}

	private function get_selectionAnchorIndex():Int
	{
		return 0;
	}

	private function get_verticalTextLayout():Bool
	{
		return false;
	}
}

private class InputRecorder extends WindowBackend
{
	public var log:String->Void;

	public override function setTextInputEnabled(value:Bool):Bool
	{
		log("input " + value);
		return value;
	}

	#if (lime >= "8.0.0")
	public override function setTextInputRect(value:lime.math.Rectangle):lime.math.Rectangle
	{
		log("area " + value.x + " " + value.y + " " + value.width + " " + value.height);
		return value;
	}
	#end
}
#end
