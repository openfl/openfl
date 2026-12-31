package;

import openfl.Lib;
import openfl.display.Sprite;
import openfl.events.Event;
import utest.Assert;
import utest.Async;
import utest.Test;
#if (!flash && lime)
import openfl.display.Stage;
import openfl.display.Window;
#end

/**
	What the objects that listen for the events of a frame get when one of them stops or starts listening
	meanwhile. All of it was read from Adobe AIR 32.
**/
#if (!flash && lime)
@:access(lime.ui.Window)
@:access(openfl.display.Stage)
@:access(openfl.display.Window)
#end
class BroadcastEventTest extends Test
{
	private var log:String;
	private var parts:Map<String, Part>;
	#if (!flash && lime)
	private var stage:Stage;
	#end

	private function setup():Void
	{
		log = "";
		parts = new Map();
		#if (!flash && lime)
		var window = Type.createEmptyInstance(Window);
		window.__scale = 1;
		window.__width = 400;
		window.__height = 300;
		stage = new Stage(window);
		window.stage = stage;
		#end
	}

	private function teardown():Void
	{
		for (part in parts) part.stop();
		#if (!flash && lime)
		// A stage takes it when no other has, and the tests of an application's stage look for one there
		if (Lib.current.parent == stage) stage.removeChild(Lib.current);
		#end
	}

	// Lets two frames pass for some objects, of which `name` does something in the first one, and says who was called
	private function check(async:Async, expected:String, names:String, name:String, action:Event->Void, ?pos:haxe.PosInfos):Void
	{
		for (letter in names.split("")) add(letter);
		parts.get(name).action = action;
		frames(async, function()
		{
			Assert.equals(expected, log, null, pos);
			async.done();
		});
	}

	private function add(name:String):Void
	{
		var part = new Part(function(_) log += name);
		parts.set(name, part);
		part.start();
	}

	private function frames(async:Async, done:Void->Void):Void
	{
		#if flash
		async.setTimeout(DisplayObject3DTest.FRAMES_LIMIT);
		var count = 0;
		var onExitFrame:Event->Void = null;
		onExitFrame = function(_)
		{
			// The test may have started after the first event of a frame
			if (count == 0 && log == "") return;

			if (++count == 1)
			{
				log += "|";
				return;
			}

			Lib.current.removeEventListener(Event.EXIT_FRAME, onExitFrame);
			if (!async.timedOut) done();
		}
		Lib.current.addEventListener(Event.EXIT_FRAME, onExitFrame);
		#elseif lime
		stage.__broadcastEvent(new Event(Event.ENTER_FRAME));
		log += "|";
		stage.__broadcastEvent(new Event(Event.ENTER_FRAME));
		done();
		#end
	}

	public function test_removesItself(async:Async)
	{
		check(async, "abc|bc", "abc", "a", function(_) parts.get("a").stop());
	}

	public function test_lastRemovesItself(async:Async)
	{
		check(async, "abc|ab", "abc", "c", function(_) parts.get("c").stop());
	}

	public function test_removesOneBefore(async:Async)
	{
		check(async, "abcd|bcd", "abcd", "b", function(_) parts.get("a").stop());
	}

	public function test_removesOneAfter(async:Async)
	{
		check(async, "abd|abd", "abcd", "a", function(_) parts.get("c").stop());
	}

	public function test_removesAll(async:Async)
	{
		check(async, "ab|", "abcd", "b", function(_) for (part in parts) part.stop());
	}

	public function test_adds(async:Async)
	{
		check(async, "ab|abc", "ab", "a", function(_) add("c"));
	}

	public function test_lastAdds(async:Async)
	{
		check(async, "ab|abc", "ab", "b", function(_) add("c"));
	}

	public function test_removesItselfAndAddsAnother(async:Async)
	{
		check(async, "abc|bcd", "abc", "a", function(_)
		{
			parts.get("a").stop();
			add("d");
		});
	}

	public function test_startsAgain(async:Async)
	{
		check(async, "abc|bca", "abc", "a", function(_)
		{
			parts.get("a").stop();
			parts.get("a").start();
		});
	}

	public function test_startsOneAfterAgain(async:Async)
	{
		check(async, "abc|acb", "abc", "a", function(_)
		{
			parts.get("b").stop();
			parts.get("b").start();
		});
	}

	public function test_stopImmediatePropagation(async:Async)
	{
		check(async, "abc|abc", "abc", "a", function(event) event.stopImmediatePropagation());
	}

	public function test_target(async:Async)
	{
		var seen = [];

		for (name in ["a", "b"])
		{
			add(name);
			var part = parts.get(name);
			part.action = function(event)
			{
				seen.push(name + " " + (event.target == part) + " " + (event.currentTarget == part) + " " + event.eventPhase + " " + event.bubbles);
			};
		}

		frames(async, function()
		{
			Assert.equals("a true true 2 false, b true true 2 false", seen.join(", "));
			async.done();
		});
	}

	public function test_targetOfTheStage(async:Async)
	{
		var stage = #if (!flash && lime) this.stage #else Lib.current.stage #end;
		var seen = [];
		var onEnterFrame = function(event:Event) seen.push((event.target == stage) + " " + (event.currentTarget == stage));
		add("a");
		stage.addEventListener(Event.ENTER_FRAME, onEnterFrame);

		frames(async, function()
		{
			stage.removeEventListener(Event.ENTER_FRAME, onEnterFrame);
			Assert.equals("true true", seen[0]);
			async.done();
		});
	}
}

private class Part extends Sprite
{
	public var action:Event->Void;

	private var call:Event->Void;

	public function new(call:Event->Void)
	{
		super();
		this.call = call;
	}

	public function start():Void
	{
		addEventListener(Event.ENTER_FRAME, onEnterFrame);
	}

	public function stop():Void
	{
		removeEventListener(Event.ENTER_FRAME, onEnterFrame);
	}

	private function onEnterFrame(event:Event):Void
	{
		call(event);

		if (action != null)
		{
			var once = action;
			action = null;
			once(event);
		}
	}
}
