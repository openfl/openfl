package;

import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.errors.ArgumentError;
import openfl.errors.IllegalOperationError;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.MouseEvent;
import openfl.text.engine.ContentElement;
import openfl.text.engine.ElementFormat;
import openfl.text.engine.FontDescription;
import openfl.text.engine.GraphicElement;
import openfl.text.engine.GroupElement;
import openfl.text.engine.TextBlock;
import openfl.text.engine.TextElement;
import openfl.text.engine.TextLine;
import openfl.text.engine.TextRotation;
import openfl.text.engine.TextLineMirrorRegion;
import utest.Assert;

/**
	Which regions a line has for the event mirrors of its elements, and the events these get.
	The values are what AIR 32 gives.
**/
class TextLineMirrorRegionTest extends EngineTest
{
	private var format:ElementFormat = new ElementFormat(new FontDescription("Arial"), 14);
	private var log:Array<String>;

	public function setup()
	{
		log = [];
	}

	private function makeMirror(name:String, types:Array<String>):EventDispatcher
	{
		var mirror = new EventDispatcher();
		for (type in types)
		{
			mirror.addEventListener(type, function(event:Event)
			{
				var isLine = #if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (event.target, TextLine);
				log.push(name + ":" + event.type + (isLine && event.target == event.currentTarget ? "" : "?") + event.eventPhase);
			});
		}
		return mirror;
	}

	private function text(value:String, mirror:EventDispatcher = null):TextElement
	{
		return new TextElement(value, format, mirror);
	}

	private function group(elements:Array<ContentElement>, mirror:EventDispatcher = null):GroupElement
	{
		return new GroupElement(list(elements), null, mirror);
	}

	private function takeLog():String
	{
		var text = log.join(" ");
		log = [];
		return text;
	}

	private function getMouseEvent(type:String, line:TextLine, atom:Int, bubbles:Bool = true):MouseEvent
	{
		var bounds = line.getAtomBounds(atom);
		return new MouseEvent(type, bubbles, false, bounds.x + 2, -2);
	}

	public function test_none()
	{
		var line = new TextBlock(text("ab")).createTextLine();
		Assert.isNull(line.mirrorRegions);
		#if !flash
		// a call of getMirrorRegion() is error 1009 in AIR 32 then
		Assert.isNull(line.getMirrorRegion(new EventDispatcher()));
		#end
	}

	public function test_regions()
	{
		var first = new EventDispatcher(), second = new EventDispatcher(), outer = new EventDispatcher();
		var one = text("ab ", first), two = text("cd"), three = text("ef  ", second);
		var middle = group([two, three], outer);
		var line = new TextBlock(group([one, middle])).createTextLine();
		var regions = line.mirrorRegions;
		Assert.isTrue(line.mirrorRegions == regions);

		var names = [];
		for (region in regions)
		{
			names.push((region.mirror == first ? "first" : region.mirror == second ? "second" : "outer") + " "
				+ (region.element == one ? "one" : region.element == three ? "three" : region.element == middle ? "middle" : "?"));
			Assert.isTrue(region.textLine == line);
		}
		Assert.equals("first one, outer middle, outer middle, second three", names.join(", "));

		// spaces at the end of the line are not in them
		var last = regions[regions.length - 1].bounds, atom = line.getAtomBounds(line.atomCount - 3);
		Assert.floatEquals(atom.right, last.right);
		Assert.floatEquals(-line.ascent, last.y);
		Assert.floatEquals(line.textHeight, last.height);

		Assert.isTrue(line.getMirrorRegion(outer) == regions[1]);
		Assert.isNull(line.getMirrorRegion(null));
		Assert.isNull(line.getMirrorRegion(new EventDispatcher()));
		Assert.isTrue(regions[1].bounds == regions[1].bounds);
	}

	public function test_graphics()
	{
		var mirror = new EventDispatcher();
		var count = function(element:GraphicElement):Int
		{
			var regions = new TextBlock(group([text("ab"), element, text("cd")])).createTextLine().mirrorRegions;
			return regions == null ? 0 : regions.length;
		}
		Assert.equals(1, count(new GraphicElement(new Shape(), 10, 10, format, mirror)));
		Assert.equals(0, count(new GraphicElement(null, 10, 10, format, mirror)));
		Assert.equals(1, count(new GraphicElement(new Shape(), 0, 0, format, mirror)));
	}

	/** An element of which a line has only the spaces at its end has no region there. **/
	public function test_spacesAtTheEnd()
	{
		function check(expected:String, texts:Array<String>, width:Float, ?pos:haxe.PosInfos)
		{
			var elements = [for (value in texts) text(value, new EventDispatcher())];
			var block = new TextBlock(group([for (element in elements) (element : ContentElement)])), line = block.createTextLine(null, width), found = [];
			while (line != null)
			{
				var regions = line.mirrorRegions, places = [];
				if (regions != null) for (region in regions) places.push(Std.string(elements.indexOf(cast region.element)));
				found.push(places.length == 0 ? "none" : places.join(" "));
				if (regions != null) Assert.floatEquals(line.textWidth, regions[regions.length - 1].bounds.right, 0.01, null, pos);
				line = block.createTextLine(line, width);
			}
			Assert.equals(expected, found.join(", "), pos);
		}
		check("0", ["ab", " "], 1000);
		check("none", [" "], 1000);
		check("0, 2", ["mm", "  ", "mm"], 35);
		check("0 1 2", ["mm", "  ", "mm"], 1000);
		check("0", ["ab ", "\n"], 1000);
	}

	/** A graphic that has no place above or below the line still has one along it. **/
	public function test_graphicWithoutAPlace()
	{
		var shifted = format.clone();
		shifted.baselineShift = Math.NaN;
		var element = new GraphicElement(new Shape(), 10, 40, shifted, new EventDispatcher());
		var line = new TextBlock(group([new GraphicElement(new Shape(), 20, 40, format), element])).createTextLine();
		var bounds = line.mirrorRegions[0].bounds;
		Assert.equals(20.0, bounds.x);
		Assert.equals(10.0, bounds.width);
		Assert.isFalse(Math.isNaN(bounds.y));
		Assert.isFalse(Math.isNaN(bounds.height));
	}

	/** In twips: each edge is cut toward zero, and a graphic with another one after it has no height. **/
	public function test_boundsOfGraphics()
	{
		function check(expected:String, rotation:TextRotation, ?pos:haxe.PosInfos)
		{
			var mirror = new EventDispatcher();
			var block = new TextBlock(group([
				new GraphicElement(new Shape(), 20.07, 10, format, mirror),
				new GraphicElement(new Shape(), 20.07, 20.07, format, mirror)
			]));
			block.lineRotation = rotation;
			var regions = block.createTextLine().mirrorRegions, found = [];
			for (i in 0...regions.length)
			{
				var bounds = regions[i].bounds;
				found.push([for (value in [bounds.x, bounds.y, bounds.right, bounds.bottom]) Math.round(value * 20)].join(" "));
				Assert.floatEquals(Math.round(bounds.x * 20) / 20, bounds.x);
				Assert.floatEquals(Math.round(bounds.bottom * 20) / 20, bounds.bottom);
			}
			Assert.equals(expected, found.join(", "), pos);
		}
		check("0 0 401 0, 401 -401 802 0", TextRotation.ROTATE_0);
		check("0 0 0 401, 0 401 401 802", TextRotation.ROTATE_90);
		check("-401 0 0 0, -802 0 -401 401", TextRotation.ROTATE_180);
		check("0 -401 0 0, -401 -802 0 -401", TextRotation.ROTATE_270);
	}

	public function test_regionsOfLines()
	{
		var mirror = new EventDispatcher(), other = new EventDispatcher();
		var block = new TextBlock(group([text("mm mm mm ", mirror), text("mm", other)]));
		var first = block.createTextLine(null, 30), second = block.createTextLine(first, 30), third = block.createTextLine(second, 60);
		var region = second.getMirrorRegion(mirror);
		Assert.isTrue(region.previousRegion == first.getMirrorRegion(mirror));
		Assert.isTrue(region.nextRegion == third.getMirrorRegion(mirror));
		Assert.isTrue(first.getMirrorRegion(mirror).nextRegion == region);
		Assert.isNull(first.getMirrorRegion(mirror).previousRegion);
		Assert.isNull(third.getMirrorRegion(mirror).nextRegion);
		Assert.isNull(third.getMirrorRegion(other).previousRegion);

		// they stay in a line that is released, but for the element
		block.releaseLines(second, second);
		Assert.isTrue(region.previousRegion == first.getMirrorRegion(mirror));
		Assert.isTrue(region.textLine == second);
		Assert.isTrue(region.mirror == mirror);
		Assert.isTrue(region.bounds.width > 10);
		assertError(IllegalOperationError, 2160, function() log.push(Std.string(region.element)));
	}

	public function test_regionsOfOneLine()
	{
		// the letter of the first element in the middle stands apart from its others, and so do those of the second
		var mirror = new EventDispatcher(), other = new EventDispatcher();
		var block = new TextBlock(group([text("ab \u05D0", mirror), text("\u05D1 c", other)]));
		var line = block.createTextLine(), regions = line.mirrorRegions;
		Assert.equals(4, regions.length);
		for (i in [0, 1])
		{
			var first = regions[i * 2], second = regions[i * 2 + 1];
			Assert.isTrue(first.element == second.element);
			Assert.isNull(first.previousRegion);
			Assert.isTrue(first.nextRegion == second);
			Assert.isTrue(second.previousRegion == first);
			Assert.isNull(second.nextRegion);
		}

		// two elements with one mirror have nothing to do with each other
		line = new TextBlock(group([text("ab", mirror), text("cd", mirror)])).createTextLine();
		regions = line.mirrorRegions;
		Assert.equals(2, regions.length);
		for (region in regions)
		{
			Assert.isNull(region.previousRegion);
			Assert.isNull(region.nextRegion);
		}
	}

	public function test_regionsAroundANewLine()
	{
		var mirror = new EventDispatcher(), other = new EventDispatcher();
		var block = new TextBlock(group([text("mm mm mm", mirror), text(" mm ", other), text("mm")]));
		var lines = [], line = block.createTextLine(null, 30);
		while (line != null)
		{
			lines.push(line);
			line = block.createTextLine(line, 30);
		}
		Assert.equals(5, lines.length);

		// its regions follow those of the line before, but those of the line after still follow the ones they did
		var old = lines[1].getMirrorRegion(mirror), next = lines[2].getMirrorRegion(mirror);
		line = block.createTextLine(lines[0], 30);
		Assert.isTrue(lines[2].validity == "valid");
		var region = line.getMirrorRegion(mirror);
		Assert.isTrue(region.previousRegion == lines[0].getMirrorRegion(mirror));
		Assert.isTrue(lines[0].getMirrorRegion(mirror).nextRegion == region);
		Assert.isNull(region.nextRegion);
		Assert.isTrue(next.previousRegion == old);
		Assert.isTrue(old.nextRegion == next);

		// until that line is made again too
		line = block.createTextLine(line, 30);
		Assert.isTrue(line.getMirrorRegion(mirror).previousRegion == region);
		Assert.isTrue(region.nextRegion == line.getMirrorRegion(mirror));
	}

	public function test_mirrorSetLater()
	{
		var element = text("ab"), block = new TextBlock(element), line = block.createTextLine();
		element.eventMirror = new EventDispatcher();
		Assert.isTrue(line.validity == "valid");
		Assert.isNull(line.mirrorRegions);
	}

	public function test_events()
	{
		var types = ["test", MouseEvent.CLICK, MouseEvent.MOUSE_DOWN, MouseEvent.MOUSE_MOVE, MouseEvent.MOUSE_OVER, MouseEvent.MOUSE_OUT, MouseEvent.ROLL_OVER, MouseEvent.ROLL_OUT, Event.ADDED];
		var line = new TextBlock(group([text("ab", makeMirror("a", types)), text("cd"), text("ef", makeMirror("e", types))])).createTextLine();
		line.addEventListener("test", function(event:Event) log.push("line:" + event.type));
		line.addEventListener("test", function(event:Event) log.push("low:" + event.type), false, -1);

		// all of them get what is no mouse event
		Assert.isTrue(line.dispatchEvent(new Event("test")));
		Assert.equals("line:test low:test a:test2 e:test2", takeLog());
		line.dispatchEvent(new Event("test", true));
		Assert.equals("line:test low:test a:test2 e:test2", takeLog());

		// only the one it is over gets a mouse event
		line.dispatchEvent(getMouseEvent(MouseEvent.CLICK, line, 0));
		line.dispatchEvent(getMouseEvent(MouseEvent.CLICK, line, 2));
		line.dispatchEvent(getMouseEvent(MouseEvent.MOUSE_DOWN, line, 5, false));
		Assert.equals("a:click2 e:mouseDown2", takeLog());

		// the moves tell when a region is entered and left
		for (atom in [0, 1, 2, 4]) line.dispatchEvent(getMouseEvent(MouseEvent.MOUSE_MOVE, line, atom));
		line.dispatchEvent(getMouseEvent(MouseEvent.ROLL_OUT, line, 4, false));
		Assert.equals("a:mouseMove2 a:mouseOver2 a:mouseMove2 a:mouseOut2 e:mouseMove2 e:mouseOver2 e:mouseOut2", takeLog());

		for (type in [MouseEvent.MOUSE_OVER, MouseEvent.MOUSE_OUT, MouseEvent.ROLL_OVER]) line.dispatchEvent(getMouseEvent(type, line, 0));
		Assert.equals("", takeLog());

		// nothing while the line is not valid
		line.validity = "invalid";
		line.dispatchEvent(new Event("test"));
		line.dispatchEvent(getMouseEvent(MouseEvent.CLICK, line, 0));
		Assert.equals("line:test low:test", takeLog());
	}

	public function test_bubbling()
	{
		var line = new TextBlock(group([text("ab", makeMirror("a", ["test", Event.ADDED, "up"])), new GraphicElement(new Shape(), 10, 10, format)])).createTextLine();
		var parent = new Sprite();
		for (type in ["test", "up"]) parent.addEventListener(type, function(event:Event) log.push("parent:" + type + event.eventPhase));
		parent.addChild(line);
		Assert.equals("a:added2", takeLog());
		line.dispatchEvent(new Event("test", true));
		line.dispatchEvent(new Event("test", false));
		Assert.equals("a:test2 parent:test3 a:test2", takeLog());
		line.getChildAt(0).dispatchEvent(new Event("up", true));
		Assert.equals("a:up?3 parent:up3", takeLog());
	}

	public function test_children()
	{
		var first = makeMirror("a", ["test", MouseEvent.CLICK, MouseEvent.MOUSE_MOVE, MouseEvent.MOUSE_OVER, MouseEvent.MOUSE_OUT]);
		var second = makeMirror("g", ["test", MouseEvent.CLICK, MouseEvent.MOUSE_MOVE, MouseEvent.MOUSE_OVER, MouseEvent.MOUSE_OUT]);
		for (type in ["test", MouseEvent.CLICK]) first.addEventListener(type, function(event:Event) log.push("capture:" + event.type + event.eventPhase), true);
		var line = new TextBlock(group([text("ab", first), new GraphicElement(new Shape(), 10, 10, format, second), text("cd")])).createTextLine();
		line.addEventListener("test", function(event:Event) log.push("line:" + event.eventPhase));
		var child = new Sprite();
		line.addChild(child);
		child.x = 2;

		child.dispatchEvent(new Event("test", true));
		Assert.equals("capture:test1 line:3 a:test?3 g:test?3", takeLog());
		child.dispatchEvent(new Event("test"));
		Assert.equals("capture:test1", takeLog());

		// the place in the line counts, not that in the child
		child.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true, false, 1, -2));
		Assert.equals("capture:click1 a:click?3", takeLog());
		child.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true, false, line.getAtomBounds(2).x + 5 - child.x, -2));
		Assert.equals("g:click?3", takeLog());
		line.getChildAt(0).dispatchEvent(new MouseEvent(MouseEvent.CLICK, true, false, 3, 3));
		Assert.equals("g:click?3", takeLog());

		child.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_MOVE, true, false, 1, -2));
		line.getChildAt(0).dispatchEvent(new MouseEvent(MouseEvent.MOUSE_MOVE, true, false, 3, 3));
		child.dispatchEvent(new MouseEvent(MouseEvent.ROLL_OUT, true, false, 15, -2));
		Assert.equals("a:mouseOver2 a:mouseMove?3 a:mouseOut2 g:mouseOver2 g:mouseMove?3", takeLog());
	}

	public function test_stopPropagation()
	{
		var stopping = new EventDispatcher(), other = makeMirror("b", ["stop", "stopNow", "line", "lineNow"]);
		stopping.addEventListener("stop", function(event:Event) event.stopPropagation());
		stopping.addEventListener("stopNow", function(event:Event) event.stopImmediatePropagation());
		var line = new TextBlock(group([text("ab", stopping), text("cd", other)])).createTextLine();
		line.addEventListener("line", function(event:Event) event.stopPropagation());
		line.addEventListener("lineNow", function(event:Event) event.stopImmediatePropagation());
		var parent = new Sprite();
		parent.addChild(line);
		for (type in ["stop", "stopNow", "line", "lineNow"]) parent.addEventListener(type, function(event:Event) log.push("parent:" + event.type));
		for (type in ["stop", "stopNow", "line", "lineNow"]) line.dispatchEvent(new Event(type, true));
		Assert.equals("b:stop2", takeLog());
	}

	public function test_stopAtTheMirror()
	{
		// for a group and what is in it, and for two listeners of one mirror
		var stopping = makeMirror("a", [MouseEvent.CLICK, "test"]), other = makeMirror("b", [MouseEvent.CLICK, "test"]);
		var types:Array<String> = [MouseEvent.CLICK, "test"];
		for (type in types)
		{
			stopping.addEventListener(type, function(event:Event)
			{
				log.push("second");
				if (event.cancelable) event.stopImmediatePropagation();
			});
			stopping.addEventListener(type, function(_:Event) log.push("third"));
		}
		var line = new TextBlock(group([text("ab", other)], stopping)).createTextLine();
		for (cancelable in [false, true])
		{
			line.dispatchEvent(new Event("test", false, cancelable));
			Assert.equals(cancelable ? "a:test2 second" : "a:test2 second third b:test2", takeLog());
			line.dispatchEvent(new MouseEvent(MouseEvent.CLICK, false, cancelable, 3, -2));
			Assert.equals(cancelable ? "a:click2 second" : "a:click2 second third b:click2", takeLog());
		}
	}

	public function test_preventDefault()
	{
		var parent = new Sprite(), silent = new TextBlock(text("ab", new EventDispatcher())).createTextLine();
		Assert.isTrue(silent.dispatchEvent(new Event("test", true, true)));
		parent.addChild(silent);
		Assert.isTrue(silent.dispatchEvent(new Event("test", true, true)));
		parent.addEventListener("test", function(event:Event) event.preventDefault());
		Assert.isFalse(silent.dispatchEvent(new Event("test", true, true)));
		Assert.isTrue(silent.dispatchEvent(new Event("test", false, true)));

		var mirror = new EventDispatcher();
		mirror.addEventListener("test", function(event:Event) event.preventDefault());
		var line = new TextBlock(text("ab", mirror)).createTextLine();
		Assert.isFalse(line.dispatchEvent(new Event("test", false, true)));
		Assert.isTrue(line.dispatchEvent(new Event("test", false, false)));
	}

	#if !flash
	/** The Stage gives a line an event without a target, as for a touch. **/
	public function test_eventWithoutTarget()
	{
		var mirror = new EventDispatcher(), line = new TextBlock(text("ab", mirror)).createTextLine(), target:Dynamic = null;
		mirror.addEventListener("test", function(event:Event) target = event.target);
		@:privateAccess line.__dispatchEvent(new Event("test"));
		Assert.isTrue(target == line);
	}
	#end

	public function test_hasEventListener()
	{
		var mirror = makeMirror("a", ["test"]), line = new TextBlock(text("ab", mirror)).createTextLine();
		var found = [for (type in ["test", "other", MouseEvent.MOUSE_MOVE, MouseEvent.ROLL_OUT, MouseEvent.CLICK]) line.hasEventListener(type)];
		Assert.equals("true false true true false", found.join(" "));
		line.addEventListener("other", function(_) {});
		Assert.isTrue(line.hasEventListener("other"));
	}

	public function test_noConstructor()
	{
		// neither before the first is made nor after
		new TextBlock(text("ab", new EventDispatcher())).createTextLine();
		assertError(ArgumentError, 2012, function() Type.createInstance(TextLineMirrorRegion, []));
		assertError(ArgumentError, 2012, function() Type.createInstance(TextLine, []));
	}
}
