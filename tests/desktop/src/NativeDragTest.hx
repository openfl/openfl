package;

import lime.app.Future;
import lime.app.Promise;
import lime.graphics.Image;
import lime.system.ClipboardFormat;
import lime.ui.DragData;
import lime.ui.DropAction;
import openfl.Lib;
import openfl.desktop.Clipboard;
import openfl.desktop.ClipboardFormats;
import openfl.desktop.NativeDragActions;
import openfl.desktop.NativeDragManager;
import openfl.desktop.NativeDragOptions;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.InteractiveObject;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.display.Window;
import openfl.events.EventType;
import openfl.events.MouseEvent;
import openfl.events.NativeDragEvent;
import openfl.events.UncaughtErrorEvent;
import openfl.geom.Point;
import openfl.ui.Mouse;
import utest.Assert;
import utest.Test;

/**
	A window that is not one of the system's, and notes the drags it is asked for.
**/
private class DragWindow extends Window
{
	public var calls:Array<{data:DragData, image:Image, x:Int, y:Int, actions:DropAction}>;

	public override function doDragDrop(data:DragData, image:Image = null, offsetX:Int = 0, offsetY:Int = 0, actions:DropAction = COPY):Future<DropAction>
	{
		calls.push({data: data, image: image, x: offsetX, y: offsetY, actions: actions});
		return Future.withValue(DropAction.NONE);
	}
}

/**
	The data of a drag with a text and a picture, which notes what is read of it.
**/
private class CountedData extends DragData
{
	public var image:Image;
	public var reads:Array<Int>;

	public override function getData(format:ClipboardFormat):Dynamic
	{
		reads.push(format);
		return format == ClipboardFormat.IMAGE ? image : "text";
	}

	public override function hasFormat(format:ClipboardFormat):Bool
	{
		return format == ClipboardFormat.TEXT || format == ClipboardFormat.IMAGE;
	}
}

/**
	Drags over a stage without a window, with what the system would do played by
	the tests. The order and contents of the events are those AIR 32 gave for the
	same drags, with the same two objects side by side.
**/
@:access(lime.ui.DragData)
@:access(openfl.desktop.NativeDragManager)
@:access(openfl.display.Stage)
@:access(openfl.events.MouseEvent)
@:access(openfl.ui.Mouse)
class NativeDragTest extends Test
{
	private static var TYPES:Array<EventType<NativeDragEvent>> = [
		NativeDragEvent.NATIVE_DRAG_START, NativeDragEvent.NATIVE_DRAG_UPDATE, NativeDragEvent.NATIVE_DRAG_ENTER, NativeDragEvent.NATIVE_DRAG_OVER,
		NativeDragEvent.NATIVE_DRAG_EXIT, NativeDragEvent.NATIVE_DRAG_DROP, NativeDragEvent.NATIVE_DRAG_COMPLETE
	];

	private var a:Sprite;
	private var b:Sprite;
	private var cursor:Bool;
	private var log:Array<String>;
	private var onDrag:NativeDragEvent->Void;
	private var root:Sprite;
	private var stage:Stage;
	private var startDrag:Stage->DragData->Int->Int->DropAction->Future<DropAction>;

	public function setup()
	{
		// There is no window whose pointer could be changed
		cursor = Mouse.__hidden;
		Mouse.__hidden = true;
		stage = TestStage.get();
		root = new Sprite();
		root.name = "root";
		a = box(root, "a", 0);
		b = box(root, "b", 200);
		stage.addChild(root);
		log = [];
		onDrag = null;

		for (type in TYPES)
		{
			stage.addEventListener(type, stage_onDrag);
		}

		startDrag = NativeDragManager.__startDrag;
	}

	public function teardown()
	{
		for (type in TYPES)
		{
			stage.removeEventListener(type, stage_onDrag);
		}

		stage.removeChild(root);
		Mouse.__hidden = cursor;
		NativeDragManager.__startDrag = startDrag;
		MouseEvent.__buttonDown = false;
		MouseEvent.__controlKey = MouseEvent.__ctrlKey = MouseEvent.__altKey = MouseEvent.__shiftKey = MouseEvent.__commandKey = false;
	}

	private function box(parent:Sprite, name:String, x:Float):Sprite
	{
		var sprite = new Sprite();
		sprite.graphics.beginFill(0xFF0000);
		sprite.graphics.drawRect(0, 0, 200, 300);
		sprite.name = name;
		sprite.x = x;
		parent.addChild(sprite);
		return sprite;
	}

	private function nameOf(object:DisplayObject):String
	{
		return object == null ? "null" : object == stage ? "stage" : object.name;
	}

	private function stage_onDrag(event:NativeDragEvent):Void
	{
		var type = event.type.substr("nativeDrag".length);
		log.push([
			type,
			nameOf(cast event.target),
			event.localX + "," + event.localY,
			event.stageX + "," + event.stageY,
			nameOf(event.relatedObject),
			(event.dropAction : String),
			(NativeDragManager.dropAction : String)
		].join(" "));
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.isTrue(NativeDragManager.isDragging);
		Assert.equals(type != "Complete", event.buttonDown);
		if (onDrag != null) onDrag(event);
	}

	private function check(expected:Array<String>, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(expected.join("\n"), log.join("\n"), null, pos);
		log = [];
	}

	// Linux has no drags without X11
	private function skip():Bool
	{
		if (NativeDragManager.isSupported) return false;
		Assert.pass();
		return true;
	}

	private function over(x:Float, y:Float):Void
	{
		stage.__onLimeDragOver(stage.window, x, y);
	}

	private function enter(data:DragData, x:Float, y:Float):Void
	{
		stage.window.dropAction = DropAction.NONE;
		stage.__onLimeDragEnter(stage.window, data, x, y);
	}

	private function leave():Void
	{
		stage.__onLimeDragLeave(stage.window);
	}

	private function drop(data:DragData):DropAction
	{
		stage.__onLimeDrop(stage.window, data, 0, 0);
		return stage.window.dropAction;
	}

	private function press(x:Float, y:Float):Void
	{
		stage.__onMouse(MouseEvent.MOUSE_DOWN, x * stage.window.scale, y * stage.window.scale, 0);
	}

	private function text(value:String, actions:DropAction = COPY):DragData
	{
		var data = new DragData();
		data.setData(ClipboardFormat.TEXT, value);
		data.allowedActions = actions;
		return data;
	}

	private function accept(object:InteractiveObject, action:NativeDragActions = null):Void
	{
		onDrag = function(event)
		{
			if (event.type == NativeDragEvent.NATIVE_DRAG_ENTER && event.target == object)
			{
				NativeDragManager.acceptDragDrop(object);
				if (action != null) NativeDragManager.dropAction = action;
			}
		}
	}

	// Presses the button over a, whose listener starts a drag, and plays the system's part of it
	private function drag(system:DragData->DropAction, ?clipboard:Clipboard, ?image:BitmapData, ?offset:Point, ?options:NativeDragOptions):Void
	{
		if (clipboard == null)
		{
			clipboard = new Clipboard();
			clipboard.setData(ClipboardFormats.TEXT_FORMAT, "hello");
		}

		var starts = 0;
		NativeDragManager.__startDrag = function(_, data, _, _, _)
		{
			starts++;
			return Future.withValue(system(data));
		}

		var a_onMouseDown = function(_)
		{
			NativeDragManager.doDrag(a, clipboard, image, offset, options);
			// The drag only begins once the listener has returned
			Assert.equals(0, starts);
			Assert.equals(0, log.length);
			Assert.isTrue(NativeDragManager.isDragging);
			Assert.equals(a, NativeDragManager.dragInitiator);
			Assert.equals(NativeDragActions.NONE, NativeDragManager.dropAction);
		}
		a.addEventListener(MouseEvent.MOUSE_DOWN, a_onMouseDown);
		press(99, 100);
		a.removeEventListener(MouseEvent.MOUSE_DOWN, a_onMouseDown);

		Assert.equals(1, starts);
		Assert.isFalse(NativeDragManager.isDragging);
		Assert.isNull(NativeDragManager.dragInitiator);
		Assert.equals(NativeDragActions.NONE, NativeDragManager.dropAction);
	}

	public function test_dragWithinTheStage_accepted()
	{
		if (skip()) return;

		accept(b);
		var mouse = [];
		stage.addEventListener(MouseEvent.MOUSE_OUT, function(event) mouse.push("out " + nameOf(event.target)));
		stage.addEventListener(MouseEvent.MOUSE_OVER, function(event) mouse.push("over " + nameOf(event.target)));
		stage.addEventListener(MouseEvent.MOUSE_UP, function(event) mouse.push("up " + nameOf(event.target) + " " + NativeDragManager.isDragging));

		drag(function(data)
		{
			check(["Start a 99,100 99,100 a none none"]);
			Assert.equals("hello", data.getData(ClipboardFormat.TEXT));
			mouse = [];

			enter(data, 99, 100);
			check([
				"Update a 99,100 99,100 a none copy",
				"Enter stage 99,100 99,100 a copy copy",
				"Enter root 99,100 99,100 a copy copy",
				"Enter a 99,100 99,100 a copy copy"
			]);
			Assert.equals(DropAction.NONE, stage.window.dropAction);

			over(99, 100);
			check([
				"Update a 99,100 99,100 a none copy",
				"Over stage 99,100 99,100 a copy copy",
				"Over root 99,100 99,100 a copy copy",
				"Over a 99,100 99,100 a copy copy"
			]);
			Assert.equals(DropAction.NONE, stage.window.dropAction);
			Assert.equals("", mouse.join(","));

			over(248, 100);
			check([
				"Update a 248,100 248,100 b none copy",
				"Exit a 248,100 248,100 a copy copy",
				"Enter b 48,100 248,100 a copy copy",
				"Over stage 248,100 248,100 a copy copy",
				"Over root 248,100 248,100 a copy copy"
			]);
			Assert.equals(DropAction.COPY, stage.window.dropAction);
			Assert.equals("out a,over b", mouse.join(","));
			mouse = [];

			over(248, 100);
			check([
				"Update a 248,100 248,100 b none copy",
				"Over stage 248,100 248,100 a copy copy",
				"Over root 248,100 248,100 a copy copy",
				"Over b 48,100 248,100 a copy copy"
			]);
			Assert.equals(DropAction.COPY, stage.window.dropAction);

			var action = drop(data);
			check([
				"Drop b 48,100 248,100 a copy copy",
				"Exit root 248,100 248,100 a copy copy",
				"Exit stage 248,100 248,100 a copy copy"
			]);
			Assert.equals("", mouse.join(","));
			return action;
		});

		check(["Complete a 248,100 248,100 b copy none"]);
		#if (js && html5)
		// Lime releases the button itself there
		Assert.equals("", mouse.join(","));
		#else
		Assert.equals("up b false", mouse.join(","));
		Assert.isFalse(MouseEvent.__buttonDown);
		#end
	}

	public function test_dragWithinTheStage_acceptedWithAnotherAction()
	{
		if (skip()) return;

		accept(b, NativeDragActions.MOVE);
		drag(function(data)
		{
			enter(data, 99, 100);
			over(248, 100);
			Assert.equals("Enter b 48,100 248,100 a copy copy", log[7]);
			Assert.equals("Over stage 248,100 248,100 a move move", log[8]);
			Assert.equals(DropAction.MOVE, stage.window.dropAction);
			log = [];

			var action = drop(data);
			check([
				"Drop b 48,100 248,100 a move move",
				"Exit root 248,100 248,100 a move move",
				"Exit stage 248,100 248,100 a move move"
			]);
			return action;
		});
		check(["Complete a 248,100 248,100 b move none"]);
	}

	public function test_dragWithinTheStage_notAccepted()
	{
		if (skip()) return;

		drag(function(data)
		{
			enter(data, 99, 100);
			over(248, 100);
			log = [];
			leave();
			check([
				"Exit b -201,0 -1,0 a copy copy",
				"Exit root -1,0 -1,0 a copy copy",
				"Exit stage -1,0 -1,0 a copy copy"
			]);
			Assert.equals(DropAction.NONE, stage.window.dropAction);
			return NONE;
		});
		check(["Complete a 248,100 248,100 b none none"]);
	}

	public function test_dragThatEndsAtOnce()
	{
		if (skip()) return;

		drag(function(data) return NONE);
		check(["Start a 99,100 99,100 a none none", "Complete a 99,100 99,100 a none none"]);
	}

	public function test_dragToAnotherApplication()
	{
		if (skip()) return;

		drag(function(data)
		{
			enter(data, 99, 100);
			leave();
			log = [];
			return LINK;
		});
		check(["Complete a 99,100 99,100 null link none"]);
	}

	/**
		No system drags what has no data that it knows.
	**/
	public function test_dragWithAnOwnFormatOnly()
	{
		if (skip()) return;

		for (serializable in [false, true])
		{
			var card = {name: "card"};
			var clipboard = new Clipboard();
			clipboard.setData("my:card", card, serializable);
			var formats = [];
			var onEnter:NativeDragEvent->Void = null;
			accept(b);
			onEnter = onDrag;
			onDrag = function(event)
			{
				onEnter(event);
				formats.push(event.clipboard.formats.join("+"));
				if (event.type == NativeDragEvent.NATIVE_DRAG_DROP) Assert.equals("card", event.clipboard.getData("my:card").name);
			}

			// the application moves it to another place of its own
			drag(function(data)
			{
				Assert.isTrue(data.hasFormat(ClipboardFormat.TEXT));
				Assert.equals("", data.getData(ClipboardFormat.TEXT));
				enter(data, 99, 100);
				over(248, 100);
				return drop(data);
			}, clipboard);
			Assert.equals("Complete a 248,100 248,100 b copy none", log.pop());
			Assert.equals(0, formats.filter(function(names) return names != "my:card").length);
			log = [];

			// a text field of another application takes nothing, which is no reason to remove the card
			drag(function(data)
			{
				enter(data, 99, 100);
				leave();
				log = [];
				return MOVE;
			}, clipboard);
			check(["Complete a 99,100 99,100 a none none"]);
		}

		// with a text, another application has something to take
		onDrag = null;
		var clipboard = new Clipboard();
		clipboard.setData("my:card", "card", false);
		clipboard.setData(ClipboardFormats.TEXT_FORMAT, "hello");
		drag(function(data)
		{
			Assert.equals("hello", data.getData(ClipboardFormat.TEXT));
			log = [];
			return MOVE;
		}, clipboard);
		check(["Complete a 99,100 99,100 null move none"]);
	}

	public function test_dragThatEndsLater()
	{
		if (skip()) return;

		var promise = new Promise<DropAction>();
		NativeDragManager.__startDrag = function(_, _, _, _, _) return promise.future;
		var clipboard = new Clipboard();
		a.addEventListener(MouseEvent.MOUSE_DOWN, function(_) NativeDragManager.doDrag(a, clipboard));
		press(99, 100);

		Assert.isTrue(NativeDragManager.isDragging);
		check(["Start a 99,100 99,100 a none none"]);

		// Only one drag at a time
		NativeDragManager.doDrag(b, new Clipboard());
		Assert.equals(a, NativeDragManager.dragInitiator);

		promise.complete(COPY);
		Assert.isFalse(NativeDragManager.isDragging);
		check(["Complete a 99,100 99,100 null copy none"]);
	}

	public function test_preventedStart()
	{
		if (skip()) return;

		var starts = 0;
		NativeDragManager.__startDrag = function(_, _, _, _, _)
		{
			starts++;
			return Future.withValue(DropAction.COPY);
		}
		onDrag = function(event) if (event.type == NativeDragEvent.NATIVE_DRAG_START) event.preventDefault();
		a.addEventListener(MouseEvent.MOUSE_DOWN, function(_) NativeDragManager.doDrag(a, new Clipboard()));
		press(99, 100);

		Assert.equals(0, starts);
		Assert.isFalse(NativeDragManager.isDragging);
		check(["Start a 99,100 99,100 a none none", "Complete a 99,100 99,100 a none none"]);
	}

	public function test_eventsShareTheClipboardAndTheOptions()
	{
		if (skip()) return;

		var clipboard = new Clipboard();
		var own:Dynamic = {number: 5};
		clipboard.setData(ClipboardFormats.TEXT_FORMAT, "hello");
		clipboard.setData("com.example.own", own);
		var options = new NativeDragOptions();
		var types = [];

		onDrag = function(event)
		{
			types.push(event.type);
			Assert.equals("air:text,com.example.own", event.clipboard.formats.join(","));
			Assert.equals("hello", event.clipboard.getData(ClipboardFormats.TEXT_FORMAT));
			Assert.isTrue(event.clipboard.getData("com.example.own") == own);
			Assert.equals(options, event.allowedActions);

			var initiators = [NativeDragEvent.NATIVE_DRAG_START, NativeDragEvent.NATIVE_DRAG_UPDATE, NativeDragEvent.NATIVE_DRAG_COMPLETE];
			Assert.equals(initiators.indexOf(event.type) > -1, event.clipboard == clipboard);
			if (event.type == NativeDragEvent.NATIVE_DRAG_ENTER) NativeDragManager.acceptDragDrop(a);
		}
		drag(function(data)
		{
			// Its own formats are not the system's
			Assert.isFalse(data.hasFormat(ClipboardFormat.HTML));
			Assert.equals("hello", data.getData(ClipboardFormat.TEXT));
			enter(new DragData(), 99, 100);
			over(99, 100);
			return drop(new DragData());
		}, clipboard, options);

		for (type in TYPES)
		{
			Assert.isTrue(types.indexOf(type) > -1);
		}
	}

	public function test_doDrag_givesTheSystemEveryStandardFormat()
	{
		if (skip()) return;

		var clipboard = new Clipboard();
		var calls = 0;
		clipboard.setData(ClipboardFormats.HTML_FORMAT, "<b>x</b>");
		clipboard.setData(ClipboardFormats.URL_FORMAT, "https://example.com/");
		clipboard.setDataHandler(ClipboardFormats.TEXT_FORMAT, function():Dynamic return "made" + (++calls));
		clipboard.setData(ClipboardFormats.BITMAP_FORMAT, new BitmapData(3, 2, false, 0x123456));
		drag(function(data)
		{
			Assert.equals("<b>x</b>", data.getData(ClipboardFormat.HTML));
			Assert.equals("https://example.com/", data.getData(ClipboardFormat.URL));
			Assert.equals("made1", data.getData(ClipboardFormat.TEXT));
			Assert.isFalse(data.hasFormat(ClipboardFormat.RICH_TEXT));

			var image:Image = data.getData(ClipboardFormat.IMAGE);
			Assert.equals(3, image.width);
			Assert.equals(2, image.height);
			return NONE;
		}, clipboard);
		Assert.equals(1, calls);
	}

	public function test_doDrag_imageOffsetAndActions()
	{
		if (skip()) return;

		var calls = [];
		NativeDragManager.__startDrag = function(from, _, x, y, actions)
		{
			calls.push([(actions : Int), x, y].join(","));
			Assert.equals(stage, from);
			return Future.withValue(DropAction.NONE);
		}
		var image = new BitmapData(20, 10);
		var clipboard = new Clipboard();

		for (flags in 0...8)
		{
			var options = new NativeDragOptions();
			options.allowCopy = flags & 1 != 0;
			options.allowMove = flags & 2 != 0;
			options.allowLink = flags & 4 != 0;
			NativeDragManager.doDrag(a, clipboard, image, new Point(-5, 8), options);
			press(300, 100);
		}

		NativeDragManager.doDrag(a, clipboard);
		press(300, 100);
		Assert.equals("0,5,-8 1,5,-8 2,5,-8 3,5,-8 4,5,-8 5,5,-8 6,5,-8 7,5,-8 7,0,0", calls.join(" "));
	}

	public function test_doDrag_withoutAnInitiatorOnTheStage()
	{
		if (skip()) return;

		// Without an application there is no window to drag from
		var object = new Sprite();
		var types = [];
		object.addEventListener(NativeDragEvent.NATIVE_DRAG_START, function(event) types.push(event.type));
		object.addEventListener(NativeDragEvent.NATIVE_DRAG_COMPLETE, function(event) types.push(event.type));

		if (lime.app.Application.current == null)
		{
			NativeDragManager.doDrag(object, new Clipboard());
			press(99, 100);
			Assert.equals("nativeDragStart,nativeDragComplete", types.join(","));
			Assert.isFalse(NativeDragManager.isDragging);

			NativeDragManager.doDrag(null, new Clipboard());
			Assert.isTrue(NativeDragManager.isDragging);
			press(99, 100);
			Assert.isFalse(NativeDragManager.isDragging);
			check([]);
		}
		else
		{
			Assert.pass();
		}
	}

	public function test_dropFromAnotherApplication()
	{
		var received = null;
		var clipboards = [];
		onDrag = function(event)
		{
			clipboards.push(event.clipboard);
			Assert.isNull(NativeDragManager.dragInitiator);
			if (event.type == NativeDragEvent.NATIVE_DRAG_ENTER && event.target == a)
			{
				Assert.equals("one", event.clipboard.getData(ClipboardFormats.TEXT_FORMAT));
				NativeDragManager.acceptDragDrop(a);
			}
			if (event.type == NativeDragEvent.NATIVE_DRAG_DROP) received = event.clipboard.getData(ClipboardFormats.TEXT_FORMAT);
		}

		var data = text("one", COPY | LINK);
		enter(data, 99, 100);
		check([
			"Enter stage 99,100 99,100 null copy copy",
			"Enter root 99,100 99,100 null copy copy",
			"Enter a 99,100 99,100 null copy copy"
		]);
		Assert.equals(DropAction.COPY, stage.window.dropAction);
		Assert.isTrue(NativeDragManager.isDragging);

		// The data lent for the drop is what is read then
		Assert.equals(DropAction.COPY, drop(text("two", COPY | LINK)));
		check([
			"Drop a 99,100 99,100 null copy copy",
			"Exit root 99,100 99,100 null copy copy",
			"Exit stage 99,100 99,100 null copy copy"
		]);
		Assert.equals("two", received);
		Assert.isFalse(NativeDragManager.isDragging);
		Assert.equals(NativeDragActions.NONE, NativeDragManager.dropAction);

		// A drag of this application afterwards knows nothing of it
		Assert.isNull(NativeDragManager.__droppedOn);
	}

	public function test_dataCanBeReadWhileOver()
	{
		var read = [];
		onDrag = function(event) if (event.type == NativeDragEvent.NATIVE_DRAG_OVER) read.push(event.clipboard.getData(ClipboardFormats.TEXT_FORMAT));

		// The system only lends it while the enter event is dispatched
		var data = DragData.__fromSystem(COPY);
		data.__items = [ClipboardFormat.TEXT => "one"];
		enter(data, 99, 100);
		data.__items = null;
		data.__active = false;
		over(99, 100);
		leave();
		Assert.equals("one,one,one", read.join(","));
	}

	public function test_aPictureIsReadOnlyWhenItIsAskedFor()
	{
		var data:CountedData = Type.createEmptyInstance(CountedData);
		data.allowedActions = COPY;
		data.reads = [];
		data.image = new BitmapData(3, 2).image;
		var clipboard:Clipboard = null;
		onDrag = function(event) clipboard = event.clipboard;
		enter(data, 99, 100);
		Assert.same([(ClipboardFormat.TEXT : Int)], data.reads);

		var picture:BitmapData = clipboard.getData(ClipboardFormats.BITMAP_FORMAT);
		Assert.equals(3, picture.width);
		Assert.same([(ClipboardFormat.TEXT : Int), (ClipboardFormat.IMAGE : Int)], data.reads);
		leave();
	}

	public function test_allowedActionsOfAnotherApplication()
	{
		// The first of copy, move and link that is allowed
		for (expected in ["1 copy true false false", "2 move false true false", "4 link false false true", "6 move false true true", "5 copy true false true", "0 none false false false"])
		{
			var actions:Int = Std.parseInt(expected);
			var given = null;
			onDrag = function(event)
			{
				given = [
					Std.string(actions),
					(event.dropAction : String),
					Std.string(event.allowedActions.allowCopy),
					Std.string(event.allowedActions.allowMove),
					Std.string(event.allowedActions.allowLink)
				].join(" ");
				if (event.type == NativeDragEvent.NATIVE_DRAG_ENTER) NativeDragManager.acceptDragDrop(a);
			}
			enter(text("one", actions), 99, 100);
			Assert.equals(expected, given);
			Assert.equals(actions & -actions, (stage.window.dropAction : Int));
			leave();
		}
	}

	public function test_dropAction_thatIsNotAllowedRefusesTheDrop()
	{
		for (action in (["move", "none", "any", null] : Array<NativeDragActions>))
		{
			onDrag = function(event)
			{
				NativeDragManager.acceptDragDrop(a);
				NativeDragManager.dropAction = action;
			}
			enter(text("one", COPY | LINK), 99, 100);
			Assert.equals(DropAction.NONE, stage.window.dropAction);

			onDrag = function(event) NativeDragManager.dropAction = NativeDragActions.LINK;
			over(99, 100);
			Assert.equals(DropAction.LINK, stage.window.dropAction);
			leave();
		}
	}

	public function test_dropAction_setAsItIsDropped()
	{
		onDrag = function(event)
		{
			NativeDragManager.acceptDragDrop(a);
			if (event.type == NativeDragEvent.NATIVE_DRAG_DROP) NativeDragManager.dropAction = NativeDragActions.LINK;
		}
		enter(text("one", COPY | LINK), 99, 100);
		log = [];
		Assert.equals(DropAction.LINK, drop(text("one", COPY | LINK)));
		check([
			"Drop a 99,100 99,100 null copy copy",
			"Exit root 99,100 99,100 null link link",
			"Exit stage 99,100 99,100 null link link"
		]);
	}

	public function test_acceptance_endsAsTheDragLeavesTheObject()
	{
		accept(b, NativeDragActions.LINK);
		enter(text("one", COPY | LINK), 248, 100);
		Assert.equals(DropAction.LINK, stage.window.dropAction);
		log = [];

		over(99, 100);
		check([
			"Exit b -101,100 99,100 null link link",
			"Enter a 99,100 99,100 null copy copy",
			"Over stage 99,100 99,100 null copy copy",
			"Over root 99,100 99,100 null copy copy"
		]);
		Assert.equals(DropAction.NONE, stage.window.dropAction);

		// Lime does not dispatch this for a drop that is refused, but to be sure
		Assert.equals(DropAction.NONE, drop(text("one")));
		check([
			"Exit a -1,0 -1,0 null copy copy",
			"Exit root -1,0 -1,0 null copy copy",
			"Exit stage -1,0 -1,0 null copy copy"
		]);
		Assert.isFalse(NativeDragManager.isDragging);
	}

	public function test_acceptance_byAnObjectAround()
	{
		accept(root);
		enter(text("one"), 99, 100);
		over(248, 100);
		Assert.equals(DropAction.COPY, stage.window.dropAction);
		log = [];
		drop(text("one"));
		check([
			"Drop root 248,100 248,100 null copy copy",
			"Exit b 48,100 248,100 null copy copy",
			"Exit stage 248,100 248,100 null copy copy"
		]);
	}

	public function test_overNothingButTheStage()
	{
		accept(stage);
		enter(text("one"), 99, 290);
		over(99, 299);
		log = [];
		root.visible = false;
		over(99, 299);
		check([
			"Exit a 99,299 99,299 null copy copy",
			"Exit root 99,299 99,299 null copy copy",
			"Over stage 99,299 99,299 null copy copy"
		]);
		Assert.equals(DropAction.COPY, drop(text("one")));
		check(["Drop stage 99,299 99,299 null copy copy"]);
	}

	public function test_capturingListenersOfTheStage()
	{
		var log:Array<String> = [];
		var note = function(event:NativeDragEvent):Void
		{
			log.push(event.eventPhase + " " + nameOf(cast event.target));
		};
		stage.addEventListener(NativeDragEvent.NATIVE_DRAG_ENTER, note, true);
		enter(text("one"), 99, 100);
		leave();
		stage.removeEventListener(NativeDragEvent.NATIVE_DRAG_ENTER, note, true);
		// As in AIR, they hear what is dispatched on the stage itself too
		Assert.same(["1 stage", "1 root", "1 a"], log);
	}

	public function test_keys()
	{
		var keys = null;
		onDrag = function(event) keys = [event.controlKey, event.ctrlKey, event.altKey, event.shiftKey, event.commandKey].join(" ");
		enter(text("one"), 99, 100);
		Assert.equals("false false false false false", keys);

		MouseEvent.__controlKey = true;
		over(99, 100);
		Assert.equals("true false false false false", keys);
		MouseEvent.__controlKey = false;
		MouseEvent.__ctrlKey = true;
		MouseEvent.__altKey = true;
		over(99, 100);
		Assert.equals("false true true false false", keys);
		MouseEvent.__ctrlKey = false;
		MouseEvent.__altKey = false;
		MouseEvent.__shiftKey = true;
		over(99, 100);
		Assert.equals("false false false true false", keys);
		MouseEvent.__shiftKey = false;
		MouseEvent.__commandKey = true;
		over(99, 100);
		Assert.equals("false false false false true", keys);
		leave();
	}

	public function test_overShapes()
	{
		// As the mouse, a drag is over what is drawn, and a Shape object counts as the object it is in
		var circle = new Sprite();
		circle.name = "circle";
		circle.graphics.beginFill(0x00FF00);
		circle.graphics.drawCircle(100, 100, 100);
		root.addChild(circle);
		var shape = new Shape();
		shape.graphics.beginFill(0x0000FF);
		shape.graphics.drawRect(0, 0, 200, 50);
		b.addChild(shape);

		enter(text("one"), 100, 100);
		Assert.equals("Enter circle 100,100 100,100 null copy copy", log[2]);
		log = [];
		over(4, 4);
		Assert.equals("Enter a 4,4 4,4 null copy copy", log[1]);
		log = [];
		over(300, 20);
		Assert.equals("Enter b 100,20 300,20 null copy copy", log[1]);
		leave();
	}

	public function test_anObjectThatIsRemovedMeanwhile()
	{
		var types = [];
		a.addEventListener(NativeDragEvent.NATIVE_DRAG_EXIT, function(event) types.push(event.type + " " + nameOf(event.target)));
		enter(text("one"), 99, 100);
		log = [];
		root.removeChild(a);
		over(248, 100);
		// It hears that the drag has left it, and what it was in does not, as for any event
		Assert.equals("nativeDragExit a", types.join(","));
		check([
			"Enter b 48,100 248,100 null copy copy",
			"Over stage 248,100 248,100 null copy copy",
			"Over root 248,100 248,100 null copy copy"
		]);
		leave();
	}

	public function test_anErrorOfAListener()
	{
		var errors:Array<String> = [];
		var note = function(event:UncaughtErrorEvent):Void
		{
			errors.push(Std.string(event.error));
			event.preventDefault();
		};
		var uncaughtErrorEvents = Lib.current.loaderInfo.uncaughtErrorEvents;
		uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, note);
		onDrag = function(event) if (event.type == NativeDragEvent.NATIVE_DRAG_ENTER && event.target == a) throw "of a listener";
		// The stage catches what its own listeners throw, so an object's are another matter
		root.addEventListener(NativeDragEvent.NATIVE_DRAG_ENTER, function(event) if (event.target == root) throw "of the object's");
		enter(text("one"), 99, 100);
		uncaughtErrorEvents.removeEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, note);
		Assert.equals("of the object's,of a listener", errors.join(","));
		Assert.isTrue(NativeDragManager.isDragging);
		leave();
	}

	public function test_nothingIsKeptOfADragThatIsOver()
	{
		accept(a);
		enter(text("one"), 99, 100);
		over(99, 100);
		drop(text("one"));
		enter(text("one"), 99, 100);
		over(99, 100);
		leave();
		for (kept in ([
			NativeDragManager.__acceptedBy,
			NativeDragManager.__droppedOn,
			NativeDragManager.__overClipboard,
			NativeDragManager.__overStack,
			NativeDragManager.__overStage,
			NativeDragManager.__under
		] : Array<Dynamic>))
		{
			Assert.isNull(kept);
		}
	}

	public function test_dragOverAnotherWindow()
	{
		// Every stage hears of the drags over every window
		var other:Window = Type.createEmptyInstance(Window);
		stage.__onLimeDragEnter(other, text("one"), 99, 100);
		check([]);
		Assert.isFalse(NativeDragManager.isDragging);

		accept(a);
		enter(text("one"), 99, 100);
		log = [];
		stage.__onLimeDragOver(other, 99, 100);
		stage.__onLimeDrop(other, text("one"), 99, 100);
		stage.__onLimeDragLeave(other);
		check([]);
		Assert.isTrue(NativeDragManager.isDragging);
		leave();
	}

	public function test_startDrag_asksTheWindow()
	{
		var window = stage.window;
		var dragWindow:DragWindow = Type.createEmptyInstance(DragWindow);
		dragWindow.calls = [];
		var data = new DragData();
		var bitmapData = new BitmapData(20, 10);
		stage.window = dragWindow;
		startDrag(stage, data, 3, -4, COPY | LINK);
		NativeDragManager.__dragImage = bitmapData;
		startDrag(stage, data, 5, 6, MOVE);
		NativeDragManager.__dragImage = null;
		stage.window = window;

		Assert.equals(2, dragWindow.calls.length);
		var first = dragWindow.calls[0];
		Assert.isTrue(first.data == data);
		Assert.isNull(first.image);
		Assert.equals("3,-4,5", [first.x, first.y, (first.actions : Int)].join(","));
		var second = dragWindow.calls[1];
		Assert.isTrue(second.image == bitmapData.image);
		Assert.equals("5,6,2", [second.x, second.y, (second.actions : Int)].join(","));
	}

	public function test_eventsWithoutADragOver()
	{
		// As for a drag another stage has
		over(99, 100);
		leave();
		drop(text("one"));
		check([]);
		Assert.isFalse(NativeDragManager.isDragging);
	}

	public function test_listeners_haveTheWindowsTakeDrops()
	{
		// What setup() added to the stage did, and any one of these alone does
		Assert.isTrue(NativeDragManager.__listening);

		for (type in [
			NativeDragEvent.NATIVE_DRAG_ENTER,
			NativeDragEvent.NATIVE_DRAG_OVER,
			NativeDragEvent.NATIVE_DRAG_EXIT,
			NativeDragEvent.NATIVE_DRAG_DROP,
			NativeDragEvent.NATIVE_DRAG_UPDATE
		])
		{
			NativeDragManager.__listening = false;
			new Sprite().addEventListener(type, function(_) {});
			Assert.isTrue(NativeDragManager.__listening);
		}

		for (type in [NativeDragEvent.NATIVE_DRAG_START, NativeDragEvent.NATIVE_DRAG_COMPLETE])
		{
			NativeDragManager.__listening = false;
			new Sprite().addEventListener(type, function(_) {});
			Assert.isFalse(NativeDragManager.__listening);
		}

		NativeDragManager.__listening = true;
	}
}
