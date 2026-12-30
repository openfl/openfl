package;

import openfl.Lib;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.events.MouseEvent;
import utest.Assert;
import utest.Test;

/**
	Which of its states a button shows, and what the states hear of it. All that is expected here is
	what AIR 32 said to the same objects. A test can't move the mouse in Flash, so there it was moved
	by the system.
**/
@:access(openfl.display.Stage)
class SimpleButtonStateTest extends Test
{
	private static inline var X:Int = 40;
	private static inline var Y:Int = 30;

	private var stage:Stage;
	private var log:Array<String>;
	private var holder:Sprite;
	private var button:SimpleButton;
	private var up:Sprite;
	private var over:Sprite;
	private var down:Sprite;
	private var hit:Sprite;
	private var other:Sprite;

	public function setup():Void
	{
		stage = Lib.current == null ? null : Lib.current.stage;
		log = [];
		up = box("up");
		over = box("over");
		down = box("down");
		hit = box("hit");
		other = box("other");
		button = new SimpleButton(up, over, down, hit);
		button.name = "button";
		watch(button);
		holder = new Sprite();
		holder.name = "holder";
		watch(holder);
		log = [];
	}

	public function teardown():Void
	{
		if (stage == null) return;
		if (canMoveMouse()) moveAway();
		stage.focus = null;
		if (holder.parent != null) Lib.current.removeChild(holder);
	}

	// What is on the stage

	public function test_new():Void
	{
		var events = [];
		up.addEventListener(Event.ADDED, function(event:Event):Void
		{
			events.push(nameOf(event.currentTarget));
		});

		new SimpleButton(up, over, down, hit);
		Assert.equals("up", events.join(" "));
		expectOnStage("");
	}

	public function test_addedToStage():Void
	{
		if (hasNoStage()) return;

		holder.addChild(button);
		log = [];
		Lib.current.addChild(holder);
		expect(["added holder", "addedToStage holder", "addedToStage button", "addedToStage up", "addedToStage upChild"]);
		expectOnStage("up");
		Assert.isNull(up.parent);
		Assert.equals(Lib.current, up.root);
		Assert.isNull(over.root);

		holder.removeChild(button);
		expect([
			"removed button",
			"removed holder<button",
			"removedFromStage button",
			"removedFromStage up",
			"removedFromStage upChild"
		]);
		expectOnStage("");
		Assert.isNull(up.root);
	}

	public function test_setOnStage():Void
	{
		if (hasNoStage()) return;

		show();
		button.upState = other;
		expect(leaves("up").concat(comes("other")));
		expectOnStage("other");

		// It comes back even if it is the same
		button.upState = other;
		expect(leaves("other").concat(comes("other")));

		button.upState = null;
		expect(leaves("other"));
		expectOnStage("");

		button.upState = up;
		expect(comes("up"));
		expectOnStage("up");
	}

	public function test_setWhatIsNotShown():Void
	{
		if (hasNoStage()) return;

		show();
		button.overState = other;
		button.downState = other;
		button.hitTestState = other;
		button.hitTestState = up;
		button.enabled = false;
		expect([]);
		expectOnStage("up");
	}

	public function test_setOffStage():Void
	{
		button.upState = other;
		expect(["removed up", "removed button<up", "added other", "added button<other"]);
		Assert.isNull(other.stage);

		var parent = new Sprite();
		parent.addChild(up);
		log = [];
		button.upState = up;
		expect([
			"removed other",
			"removed button<other",
			"removed up",
			"added up",
			"added button<up"
		]);
		Assert.isNull(up.parent);
		Assert.equals(0, parent.numChildren);
	}

	public function test_oneObjectForAll():Void
	{
		button = new SimpleButton(up, up, up, up);

		if (hasNoStage()) return;

		show();
		button.overState = other;
		button.downState = other;
		expect([]);
		expectOnStage("up");
	}

	// An object is in one place only

	public function test_shownStateAddedToContainer():Void
	{
		if (hasNoStage()) return;

		show();
		Lib.current.addChild(up);
		expect(leaves("up").concat(["added up", "addedToStage up", "addedToStage upChild"]));
		Assert.equals(Lib.current, up.parent);
		Assert.equals(0.0, button.width);

		Lib.current.removeChild(up);
		expect(["removed up", "removedFromStage up", "removedFromStage upChild"]);
		Assert.equals(0.0, button.width);
		Assert.equals(up, cast(button.upState, Sprite));

		button.upState = up;
		expect(comes("up"));
		Assert.equals(80.0, button.width);
	}

	public function test_shownStateOfAnotherButton():Void
	{
		if (hasNoStage()) return;

		show();
		var second = new SimpleButton(up);
		expect(leaves("up").concat(["added up"]));
		Assert.equals(0.0, button.width);
		Assert.equals(80.0, second.width);
		expectOnStage("");

		second.upState = other;
		log = [];
		button.upState = up;
		expect(comes("up"));
		Assert.equals(80.0, button.width);
	}

	#if !flash
	public function test_listenerThatSetsAnother():Void
	{
		// AIR 32 ends with the same state, but reports error 2094 as well
		if (hasNoStage()) return;

		show();
		var third = box("third");
		var isFirst = true;
		up.addEventListener(Event.REMOVED_FROM_STAGE, function(_):Void
		{
			if (!isFirst) return;
			isFirst = false;
			button.upState = third;
		});
		button.upState = other;
		Assert.isNull(up.stage);
		Assert.isNull(other.stage);
		Assert.notNull(third.stage);
		Assert.equals(third, cast(button.upState, Sprite));
	}

	// What the mouse does

	public function test_overAndOut():Void
	{
		if (skip()) return;

		show();
		move();
		expectShown("over", ["rollOver", "mouseOver"]);
		moveAway();
		expectShown("up", ["mouseOut", "rollOut"]);
	}

	public function test_press():Void
	{
		if (skip()) return;

		show();
		move();
		press();
		log = [];
		drag();
		expectShown("down", []);
		moveAway();
		expectShown("over", ["mouseOut", "rollOut"]);
		move();
		expectShown("down", ["rollOver", "mouseOver"]);
		release();
		expectShown("over", ["mouseUp", "click"]);
	}

	public function test_releaseOutside():Void
	{
		if (skip()) return;

		show();
		var heard = [];
		var last:MouseEvent = null;

		var objects:Array<DisplayObject> = [button, holder, stage];
		var object_onReleaseOutside = function(event:MouseEvent):Void
		{
			heard.push((event.currentTarget == stage ? "stage" : nameOf(event.currentTarget)) + " " + shown());
			last = event;
		};
		for (object in objects) object.addEventListener(MouseEvent.RELEASE_OUTSIDE, object_onReleaseOutside);

		holder.x = 5;
		move();
		press();
		moveAway();
		log = [];
		release();
		for (object in objects) object.removeEventListener(MouseEvent.RELEASE_OUTSIDE, object_onReleaseOutside);
		expectShown("up", ["releaseOutside"]);
		Assert.equals("button up,holder up,stage up", heard.join(","));
		Assert.equals(button, cast(last.target, SimpleButton));
		Assert.isFalse(last.buttonDown);
		Assert.equals(200.0, last.stageX);
		Assert.equals(195.0, last.localX);
		Assert.equals(200.0, last.localY);
		Assert.isNull(last.relatedObject);
	}

	public function test_releaseOutsideComesAfterMouseUp():Void
	{
		if (skip()) return;

		show();
		var heard = [];

		var types = [MouseEvent.MOUSE_UP, MouseEvent.RELEASE_OUTSIDE, MouseEvent.CLICK];
		var stage_onMouse = function(event:MouseEvent):Void
		{
			heard.push(event.type);
		};
		for (type in types) stage.addEventListener(type, stage_onMouse);

		move();
		press();
		moveAway();
		release();
		for (type in types) stage.removeEventListener(type, stage_onMouse);
		Assert.equals("mouseUp,releaseOutside", heard.join(","));
	}

	public function test_pressElsewhere():Void
	{
		if (skip()) return;

		show();
		moveAway();
		press(200, 200);
		move();
		expectShown("up", ["rollOver", "mouseOver"]);

		// The Stage was pressed, so it hears that the button was released on something else
		var released:Dynamic = null;
		var stage_onReleaseOutside = function(event:MouseEvent):Void
		{
			released = event.target;
		};
		stage.addEventListener(MouseEvent.RELEASE_OUTSIDE, stage_onReleaseOutside);
		release();
		stage.removeEventListener(MouseEvent.RELEASE_OUTSIDE, stage_onReleaseOutside);
		expectShown("over", ["mouseUp"]);
		Assert.isTrue(released == stage);
	}

	public function test_trackAsMenu():Void
	{
		if (skip()) return;

		show();
		button.trackAsMenu = true;
		moveAway();
		press(200, 200);
		move();
		expectShown("down", ["rollOver", "mouseOver"]);
		moveAway();
		expectShown("up", ["mouseOut", "rollOut"]);
		move();
		log = [];
		release();
		expectShown("over", ["mouseUp", "click"]);

		press();
		expectShown("down", ["mouseDown"]);
		moveAway();
		expectShown("up", ["mouseOut", "rollOut"]);
		release(200, 200);
		expectShown("up", ["releaseOutside"]);
	}

	public function test_trackAsMenuOfMovieClip():Void
	{
		if (skip()) return;

		var clip = new MovieClip();
		clip.name = "clip";
		clip.graphics.beginFill(0xFF);
		clip.graphics.drawRect(0, 0, 80, 80);
		watch(clip);
		holder.addChild(clip);
		Lib.current.addChild(holder);

		for (trackAsMenu in [false, true])
		{
			clip.trackAsMenu = trackAsMenu;
			moveAway();
			press(200, 200);
			move();
			log = [];
			release();
			Assert.equals(trackAsMenu, log.indexOf("click clip") > -1);
		}
	}

	public function test_disabled():Void
	{
		if (skip()) return;

		show();
		button.enabled = false;
		move();
		expectShown("up", ["rollOver", "mouseOver"]);
		press();
		expectShown("up", ["mouseDown"]);
		release();
		expectShown("up", ["mouseUp", "click"]);

		button.enabled = true;
		moveAway();
		move();
		button.enabled = false;
		log = [];
		// It goes on showing the same until the mouse does something
		expectShown("over", []);
		press();
		expectShown("up", ["mouseDown"]);
	}

	public function test_takenOffTheStage():Void
	{
		if (skip()) return;

		show();
		move();
		holder.removeChild(button);
		log = [];
		moveAway();
		Assert.isTrue(log.indexOf("mouseOut button") > -1);
		holder.addChild(button);
		log = [];
		expectShown("over", []);
		move();
		expectShown("over", ["rollOver", "mouseOver"]);
		moveAway();
		expectShown("up", ["mouseOut", "rollOut"]);
	}

	public function test_listenersOfTheButton():Void
	{
		// Flash sets the state before the events, whatever becomes of them
		if (skip()) return;

		show();
		var heard = [];
		var stop = function(event:MouseEvent):Void
		{
			heard.push(shown());
			event.stopPropagation();
		};
		holder.addEventListener(MouseEvent.MOUSE_OVER, stop, true);
		holder.addEventListener(MouseEvent.MOUSE_DOWN, stop, true);
		move();
		Assert.equals("over", shown());
		press();
		Assert.equals("down", shown());
		Assert.equals("over,down", heard.join(","));
		release();
	}

	public function test_eventsSentByHand():Void
	{
		// These do nothing in Flash
		if (skip()) return;

		show();
		button.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_OVER));
		Assert.equals("over", shown());
		button.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN));
		Assert.equals("down", shown());
		button.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP));
		Assert.equals("over", shown());
		button.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_OUT));
		Assert.equals("up", shown());
	}

	public function test_noOverState():Void
	{
		// Flash shows nothing then
		if (skip()) return;

		button.overState = null;
		show();
		move();
		Assert.equals("up", shown());
		button.upState = other;
		Assert.equals("other", shown());
		press();
		Assert.equals("down", shown());
		release();
		Assert.equals("other", shown());
		button.overState = over;
		Assert.equals("over", shown());
	}

	// Clips play in the states

	public function test_clips():Void
	{
		if (skip()) return;

		// Made by hand, as Flash makes clips of more than one frame from a SWF file only. What the frames are was asked with one
		var names = ["up", "over", "down", "hit"];
		var clips = [for (name in names) clip(name)];
		var frames = function():String
		{
			return [for (clip in clips) clip.currentFrame].join(" ");
		};
		button = new SimpleButton(clips[0], clips[1], clips[2], clips[3]);
		button.name = "button";
		watch(button);
		show();
		Assert.equals("1 1 1 1", frames());
		stage.__enterFrame(16);
		Assert.equals("2 2 2 2", frames());
		for (i in 0...3) stage.__enterFrame(16);
		Assert.equals("5 5 5 5", frames());

		// One that comes to be shown begins again
		clips[1].stop();
		log = [];
		move();
		Assert.equals("5 1 5 5", frames());
		Assert.isTrue(clips[1].isPlaying);
		Assert.isTrue(log.indexOf("overAt1") > log.indexOf("added button<over"));
		Assert.isTrue(log.indexOf("overAt1") < log.indexOf("rollOver button"));
		stage.__enterFrame(16);
		Assert.equals("6 2 6 6", frames());

		button.overState = clips[1];
		Assert.equals("6 1 6 6", frames());

		// The clips in it too
		clips[1].addChild(clips[2]);
		button.downState = clips[1];
		press();
		Assert.equals("6 1 1 6", frames());
		release();
	}

	private function clip(name:String):MovieClip
	{
		var clip = new MovieClip();
		clip.name = name;
		clip.graphics.beginFill(0xFF);
		clip.graphics.drawRect(0, 0, 80, 80);
		clip.attachTimeline(new TenFrameTimeline(function():Void
		{
			log.push(name + "At1");
		}));
		return clip;
	}

	private function drag():Void
	{
		stage.window.onMouseMove.dispatch(X + 1, Y);
		stage.application.onUpdate.dispatch(0);
	}

	private function press(x:Int = X, y:Int = Y):Void
	{
		stage.window.onMouseDown.dispatch(x, y, 0);
	}

	private function release(?x:Int, ?y:Int):Void
	{
		stage.window.onMouseUp.dispatch(x != null ? x : Std.int(stage.mouseX), y != null ? y : Std.int(stage.mouseY), 0);
	}

	private function expectShown(state:String, events:Array<String>, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(state, shown(), pos);
		var heard = [
			for (line in log)
				if (line.indexOf(" button") > -1
					&& line.indexOf("<") == -1
					&& line.indexOf("added") == -1
					&& line.indexOf("removed") == -1) line.split(" ")[0]
		];
		Assert.equals(events.join(","), heard.join(","), pos);
		log = [];
	}

	private function move():Void
	{
		stage.window.onMouseMove.dispatch(X, Y);
		stage.application.onUpdate.dispatch(0);
	}
	#end

	private function moveAway():Void
	{
		#if !flash
		stage.window.onMouseMove.dispatch(200, 200);
		stage.application.onUpdate.dispatch(0);
		#end
	}

	private function canMoveMouse():Bool
	{
		#if (flash || !lime)
		return false;
		#else
		return stage != null && stage.window != null;
		#end
	}

	private function hasNoStage():Bool
	{
		if (stage != null) return false;
		Assert.pass();
		return true;
	}

	private function skip():Bool
	{
		if (canMoveMouse()) return false;
		Assert.pass();
		return true;
	}

	private function show():Void
	{
		if (canMoveMouse())
		{
			// Another test may have left the button down
			#if !flash
			release(200, 200);
			#end
			moveAway();
		}

		holder.addChild(button);
		Lib.current.addChild(holder);
		log = [];
	}

	private function shown():String
	{
		return [
			for (state in ([up, over, down, hit, other] : Array<DisplayObject>))
				if (state.stage != null) state.name
		].join(" ");
	}

	private function leaves(name:String):Array<String>
	{
		return [
			"removed " + name,
			"removed button<" + name,
			"removed holder<" + name,
			"removedFromStage " + name,
			"removedFromStage " + name + "Child"
		];
	}

	private function comes(name:String):Array<String>
	{
		return [
			"added " + name,
			"added button<" + name,
			"added holder<" + name,
			"addedToStage " + name,
			"addedToStage " + name + "Child"
		];
	}

	private function expect(expected:Array<String>, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(expected.join("\n"), log.join("\n"), pos);
		log = [];
	}

	private function expectOnStage(expected:String, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(expected, shown(), pos);
	}

	private function box(name:String):Sprite
	{
		var sprite = new Sprite();
		sprite.name = name;
		sprite.graphics.beginFill(0xFF);
		sprite.graphics.drawRect(0, 0, 80, 80);
		var child = new Sprite();
		child.name = name + "Child";
		sprite.addChild(child);
		watch(sprite);
		watch(child);
		return sprite;
	}

	private function nameOf(object:Dynamic):String
	{
		return cast(object, DisplayObject).name;
	}

	private function watch(object:DisplayObject):Void
	{
		for (type in ([
			Event.ADDED,
			Event.ADDED_TO_STAGE,
			Event.REMOVED,
			Event.REMOVED_FROM_STAGE,
			MouseEvent.CLICK,
			MouseEvent.MOUSE_DOWN,
			MouseEvent.MOUSE_OUT,
			MouseEvent.MOUSE_OVER,
			MouseEvent.MOUSE_UP,
			MouseEvent.RELEASE_OUTSIDE,
			MouseEvent.ROLL_OUT,
			MouseEvent.ROLL_OVER
		] : Array<String>))
		{
			object.addEventListener(type, function(event:Event):Void
			{
				var from = event.target != event.currentTarget ? "<" + nameOf(event.target) : "";
				log.push(event.type + " " + nameOf(event.currentTarget) + from);
			});
		}
	}
}

#if !flash
private class TenFrameTimeline extends openfl.display.Timeline
{
	public function new(script:Void->Void)
	{
		super();
		scenes = [new openfl.display.Scene("", [], 10)];
		scripts = [
			new openfl.display.FrameScript(function(_):Void
			{
				script();
			}, 1)
		];
	}
}
#end
