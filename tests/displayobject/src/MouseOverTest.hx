package;

import openfl.Lib;
import openfl.display.DisplayObject;
import openfl.display.InteractiveObject;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Rectangle;
import utest.Assert;
import utest.Test;

/**
	What the mouse is over changes with the mouse, and with the objects under a mouse that rests.
	A test can't move the mouse in Flash. All that is expected here is what AIR 32 said to the same
	objects, with the mouse moved by the system. It takes a frame more to notice a `scrollRect`, or
	an object that comes from outside the stage.
**/
@:access(openfl.display.Stage)
class MouseOverTest extends Test
{
	private static inline var X:Int = 40;
	private static inline var Y:Int = 30;

	private var stage:Stage;
	private var root:Sprite;
	private var holder:Sprite;
	private var a:Sprite;
	private var cover:Sprite;
	private var log:Array<String>;
	private var watched:Array<InteractiveObject>;

	public function setup():Void
	{
		stage = Lib.current == null ? null : Lib.current.stage;
		log = [];
		watched = [];
		root = new Sprite();
		root.name = "root";
		watch(root);
		holder = new Sprite();
		holder.name = "holder";
		watch(holder);
		a = box("a");
		cover = box("cover");
		holder.addChild(a);
		root.addChild(holder);

		if (!isSupported()) return;

		Lib.current.addChild(root);
		watch(stage);

		// Another test may have left the button down, and the mouse can't leave the window then
		release();
		log = [];
	}

	public function teardown():Void
	{
		if (!isSupported()) return;

		leave();
		Lib.current.removeChild(root);

		for (object in watched)
		{
			for (type in types()) object.removeEventListener(type, object_onMouse);
		}

		stage.removeEventListener(Event.MOUSE_LEAVE, stage_onMouseLeave);
	}

	// Objects that come and go under the mouse

	public function test_nothingChanges():Void
	{
		check(function() {}, []);
	}

	public function test_coverAdded():Void
	{
		check(function() holder.addChild(cover), fromAToCover);
	}

	public function test_coverRemoved():Void
	{
		holder.addChild(cover);
		// What it was in hears nothing, as it is not in there any more
		check(function() holder.removeChild(cover), [
			"mouseOut cover to a",
			"rollOut cover to a",
			"rollOver a from cover",
			"mouseOver a from cover",
			"mouseOver holder<a from cover",
			"mouseOver root<a from cover",
			"mouseOver stage<a from cover"
		]);
	}

	public function test_addedAndRemoved():Void
	{
		check(function()
		{
			holder.addChild(cover);
			holder.removeChild(cover);
		}, []);
		check(function()
		{
			holder.removeChild(a);
			holder.addChild(a);
		}, []);
	}

	public function test_order():Void
	{
		holder.addChildAt(cover, 0);
		check(function() holder.setChildIndex(cover, 1), fromAToCover);
	}

	public function test_childOfTheTarget():Void
	{
		// The mouse stays in the target, so there is no rollOut
		check(function() a.addChild(cover), [
			"mouseOut a to cover",
			"mouseOut holder<a to cover",
			"mouseOut root<a to cover",
			"mouseOut stage<a to cover",
			"rollOver cover from a",
			"mouseOver cover from a",
			"mouseOver a<cover from a",
			"mouseOver holder<cover from a",
			"mouseOver root<cover from a",
			"mouseOver stage<cover from a"
		]);
	}

	public function test_childOfAnother():Void
	{
		var inner = new Sprite();
		inner.name = "inner";
		watch(inner);
		inner.addChild(cover);
		check(function() holder.addChild(inner), [
			"mouseOut a to cover",
			"mouseOut holder<a to cover",
			"mouseOut root<a to cover",
			"mouseOut stage<a to cover",
			"rollOut a to cover",
			"rollOver cover from a",
			"rollOver inner from a",
			"mouseOver cover from a",
			"mouseOver inner<cover from a",
			"mouseOver holder<cover from a",
			"mouseOver root<cover from a",
			"mouseOver stage<cover from a"
		]);
	}

	public function test_targetInAnotherParent():Void
	{
		var inner = new Sprite();
		inner.name = "inner";
		watch(inner);
		holder.addChild(inner);
		check(function() inner.addChild(a), []);
		check(function() root.addChild(a), []);
	}

	public function test_movedAway():Void
	{
		check(function() a.x = 200, fromAToNothing);
	}

	public function test_movedWithinReach():Void
	{
		check(function() a.x = 10, []);
	}

	public function test_parentMovedAway():Void
	{
		check(function() holder.x = 200, fromAToNothing);
	}

	public function test_movedIn():Void
	{
		cover.x = 200;
		holder.addChild(cover);
		check(function() cover.x = 0, fromAToCover);
	}

	// Objects that change under the mouse

	public function test_visible():Void
	{
		check(function() a.visible = false, fromAToNothing);
		check(function() a.visible = true, fromNothingToA);
		check(function() holder.visible = false, fromAToNothing);
	}

	public function test_graphics():Void
	{
		check(function() a.graphics.clear(), fromAToNothing);
		cover.graphics.clear();
		holder.addChild(cover);
		check(function() draw(cover), [
			"rollOver cover",
			"rollOver holder",
			"rollOver root",
			"mouseOver cover",
			"mouseOver holder<cover",
			"mouseOver root<cover",
			"mouseOver stage<cover"
		]);
	}

	public function test_mask():Void
	{
		var mask = box("mask");
		mask.x = 200;
		holder.addChild(mask);
		check(function() a.mask = mask, fromAToNothing);
	}

	public function test_scrollRect():Void
	{
		check(function() a.scrollRect = new Rectangle(0, 0, 10, 10), fromAToNothing);
	}

	public function test_coverOfAlpha0():Void
	{
		cover.alpha = 0;
		check(function() holder.addChild(cover), fromAToCover);
	}

	public function test_mouseEnabled():Void
	{
		check(function() a.mouseEnabled = false, fromAToHolder);
	}

	public function test_mouseChildren():Void
	{
		check(function() holder.mouseChildren = false, fromAToHolder);
	}

	public function test_mouseEnabledOfACover():Void
	{
		cover.mouseEnabled = false;
		holder.addChild(cover);
		check(function() cover.mouseEnabled = true, fromAToCover);
	}

	// The events themselves

	public function test_listenersThatChangeObjects():Void
	{
		if (skip()) return;

		// The rest of the events come all the same, and the next frame looks again
		holder.addChild(cover);
		start();
		a.addEventListener(MouseEvent.ROLL_OVER, function(_) a.x = 200);
		frame(function() holder.removeChild(cover));
		expect([
			"mouseOut cover to a",
			"rollOut cover to a",
			"rollOver a from cover",
			"mouseOver a from cover",
			"mouseOver holder<a from cover",
			"mouseOver root<a from cover",
			"mouseOver stage<a from cover"
		]);
		frame();
		expect(fromAToNothing);
		frame();
		expect([]);
	}

	public function test_whenInTheFrame():Void
	{
		if (skip()) return;

		// What a listener of exitFrame does still counts
		start();
		var stage_onExitFrame = null;
		stage_onExitFrame = function(_)
		{
			stage.removeEventListener(Event.EXIT_FRAME, stage_onExitFrame);
			holder.addChild(cover);
		};
		stage.addEventListener(Event.EXIT_FRAME, stage_onExitFrame);
		frame();
		expect(fromAToCover);
	}

	public function test_coordinates():Void
	{
		if (skip()) return;

		// Each of them has those of the object that it goes to
		holder.x = 10;
		a.x = 5;
		move(X, Y);
		var found = [];
		var listener = function(event:MouseEvent)
		{
			var name = nameOf(event.currentTarget);
			found.push(event.type + " " + name + " " + event.stageX + "," + event.stageY + " " + event.localX + "," + event.localY);
		};

		for (type in types())
		{
			holder.addEventListener(type, listener);
			a.addEventListener(type, listener);
		}

		log = [];
		frame(function() a.x = 200);
		Assert.equals("mouseOut a 40,30 -170,30; mouseOut holder 40,30 -170,30; rollOut a 40,30 -170,30; rollOut holder 40,30 30,30", found.join("; "));
		found = [];
		log = [];
		frame(function() a.x = 5);
		Assert.equals("rollOver a 40,30 25,30; rollOver holder 40,30 30,30; mouseOver a 40,30 25,30; mouseOver holder 40,30 25,30", found.join("; "));
	}

	public function test_mouseMoves():Void
	{
		if (skip()) return;

		// Nothing is under the mouse at first, and the Stage gets no events of its own
		cover.x = 200;
		holder.addChild(cover);
		move(X, 200);
		expect([]);
		move(X, Y);
		expect(fromNothingToA);
		move(200 + X, Y);
		expect(fromAToCover);
		move(X, 200);
		expect([for (line in fromAToNothing) StringTools.replace(line, " a", " cover").split("<a").join("<cover")]);
	}

	public function test_mouseLeaves():Void
	{
		if (skip()) return;

		start();
		leave();
		expect(fromAToNothing.concat(["mouseLeave"]));

		// Nothing is under it any more
		frame(function() holder.addChild(cover));
		expect([]);
		frame(function() holder.removeChild(cover));
		expect([]);

		move(X + 1, Y + 1);
		expect(fromNothingToA);
	}

	public function test_coordinatesOfAMouseThatLeft():Void
	{
		if (skip()) return;

		start();
		var found = null;
		a.addEventListener(MouseEvent.ROLL_OUT, function(event) found = event.stageX + "," + event.stageY + " " + event.localX + "," + event.localY);
		leave();
		Assert.equals("-1,-1 -1,-1", found);
		// The Stage keeps where it was
		Assert.equals(X, stage.mouseX);
		Assert.equals(Y, stage.mouseY);
	}

	private static var fromAToCover:Array<String> = [
		"mouseOut a to cover",
		"mouseOut holder<a to cover",
		"mouseOut root<a to cover",
		"mouseOut stage<a to cover",
		"rollOut a to cover",
		"rollOver cover from a",
		"mouseOver cover from a",
		"mouseOver holder<cover from a",
		"mouseOver root<cover from a",
		"mouseOver stage<cover from a"
	];

	private static var fromAToHolder:Array<String> = [
		"mouseOut a to holder",
		"mouseOut holder<a to holder",
		"mouseOut root<a to holder",
		"mouseOut stage<a to holder",
		"rollOut a to holder",
		"mouseOver holder from a",
		"mouseOver root<holder from a",
		"mouseOver stage<holder from a"
	];

	private static var fromAToNothing:Array<String> = [
		"mouseOut a",
		"mouseOut holder<a",
		"mouseOut root<a",
		"mouseOut stage<a",
		"rollOut a",
		"rollOut holder",
		"rollOut root"
	];

	private static var fromNothingToA:Array<String> = [
		"rollOver a",
		"rollOver holder",
		"rollOver root",
		"mouseOver a",
		"mouseOver holder<a",
		"mouseOver root<a",
		"mouseOver stage<a"
	];

	private function isSupported():Bool
	{
		#if (flash || !lime)
		return false;
		#else
		return stage != null && stage.window != null;
		#end
	}

	private function skip():Bool
	{
		if (isSupported()) return false;

		Assert.pass("There is no window to move the mouse in");
		return true;
	}

	public function test_releaseOutside():Void
	{
		if (skip()) return;

		var heard = [];
		var last:MouseEvent = null;
		var types = [MouseEvent.MOUSE_UP, MouseEvent.RELEASE_OUTSIDE, MouseEvent.CLICK];
		var object_onRelease = function(event:MouseEvent):Void
		{
			heard.push(event.type + " " + nameOf(event.currentTarget) + "<" + nameOf(event.target));
			if (event.type == MouseEvent.RELEASE_OUTSIDE) last = event;
		};
		for (type in types)
		{
			for (object in watched) object.addEventListener(type, object_onRelease);
		}

		holder.x = 5;
		move(X, Y);
		#if (!flash && lime)
		stage.window.onMouseDown.dispatch(X, Y, 0);
		stage.window.onMouseMove.dispatch(200, 200);
		stage.window.onMouseUp.dispatch(200, 200, 0);
		#end

		Assert.equals("mouseUp stage<stage,releaseOutside a<a,releaseOutside holder<a,releaseOutside root<a,releaseOutside stage<a", heard.join(","));
		Assert.isFalse(last.buttonDown);
		Assert.isNull(last.relatedObject);
		Assert.equals(200.0, last.stageX);
		Assert.equals(200.0, last.stageY);
		Assert.equals(195.0, last.localX);
		Assert.equals(200.0, last.localY);

		// The Stage hears of it if it was pressed itself
		heard = [];
		#if (!flash && lime)
		stage.window.onMouseDown.dispatch(200, 200, 0);
		stage.window.onMouseMove.dispatch(X, Y);
		stage.window.onMouseUp.dispatch(X, Y, 0);
		#end
		Assert.equals("mouseUp a<a,mouseUp holder<a,mouseUp root<a,mouseUp stage<a,releaseOutside stage<stage", heard.join(","));

		for (type in types)
		{
			for (object in watched) object.removeEventListener(type, object_onRelease);
		}
	}

	private function check(change:Void->Void, expected:Array<String>, ?pos:haxe.PosInfos):Void
	{
		if (skip()) return;

		start();
		frame(change);
		expect(expected, pos);
		// and nothing twice
		frame();
		expect([], pos);
	}

	private function start():Void
	{
		log = [];
		frame();
		move(X, Y);
		log = [];
	}

	private function expect(expected:Array<String>, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(expected.join("\n"), log.join("\n"), pos);
		log = [];
	}

	private function move(x:Int, y:Int):Void
	{
		#if (!flash && lime)
		stage.window.onMouseMove.dispatch(x, y);
		stage.application.onUpdate.dispatch(0);
		#end
	}

	private function frame(?change:Void->Void):Void
	{
		#if (!flash && lime)
		var stage_onEnterFrame = function(_) if (change != null) change();
		// Nothing is said before the listeners of the frame are through
		var stage_onExitFrame = function(_) Assert.equals(0, log.length);
		stage.addEventListener(Event.ENTER_FRAME, stage_onEnterFrame);
		stage.addEventListener(Event.EXIT_FRAME, stage_onExitFrame);
		stage.application.onUpdate.dispatch(0);
		stage.window.onRender.dispatch(stage.window.context);
		stage.removeEventListener(Event.ENTER_FRAME, stage_onEnterFrame);
		stage.removeEventListener(Event.EXIT_FRAME, stage_onExitFrame);
		#end
	}

	private function release():Void
	{
		#if (!flash && lime)
		stage.window.onMouseUp.dispatch(X, 200, 0);
		#end
	}

	private function leave():Void
	{
		#if (!flash && lime)
		stage.window.onLeave.dispatch();
		#end
	}

	private function box(name:String):Sprite
	{
		var sprite = new Sprite();
		sprite.name = name;
		draw(sprite);
		watch(sprite);
		return sprite;
	}

	private function draw(sprite:Sprite):Void
	{
		sprite.graphics.beginFill(0x336699);
		sprite.graphics.drawRect(0, 0, 80, 80);
	}

	private function types():Array<String>
	{
		return [MouseEvent.ROLL_OVER, MouseEvent.ROLL_OUT, MouseEvent.MOUSE_OVER, MouseEvent.MOUSE_OUT];
	}

	private function watch(object:InteractiveObject):Void
	{
		for (type in types()) object.addEventListener(type, object_onMouse);

		watched.push(object);
		if (object == stage) stage.addEventListener(Event.MOUSE_LEAVE, stage_onMouseLeave);
	}

	private function nameOf(object:Dynamic):String
	{
		return object == stage ? "stage" : cast(object, DisplayObject).name;
	}

	private function object_onMouse(event:MouseEvent):Void
	{
		var line = event.type + " " + nameOf(event.currentTarget);
		if (event.target != event.currentTarget) line += "<" + nameOf(event.target);

		if (event.relatedObject != null)
		{
			line += (event.type == MouseEvent.ROLL_OVER || event.type == MouseEvent.MOUSE_OVER ? " from " : " to ") + nameOf(event.relatedObject);
		}

		log.push(line);
	}

	private function stage_onMouseLeave(event:Event):Void
	{
		log.push("mouseLeave");
	}
}
