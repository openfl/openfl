package openfl.text.engine;

#if !flash
import openfl.errors.IllegalOperationError;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.MouseEvent;
import openfl.geom.Rectangle;
import openfl.text.engine._internal.EngineError;

/**
	The TextLineMirrorRegion class is the part of a TextLine that shows a ContentElement
	with an `eventMirror`. The events of the line that happen in that part go to the mirror
	too, so that a part of a text, as a link, can have listeners of its own.

	The regions are made with the line. You get them from `TextLine.mirrorRegions`.

	The mirror is called after the listeners of the line, with the line as the `target` of
	the event. Mouse events go to it if they are in the region, and it gets a `mouseOver`
	and a `mouseOut` when the mouse comes into the region and leaves it.

	@see `openfl.text.engine.ContentElement.eventMirror`
	@see `openfl.text.engine.TextLine.mirrorRegions`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.events.Event)
@:access(openfl.events.EventDispatcher)
@:access(openfl.text.engine.TextLine)
@:final class TextLineMirrorRegion
{
	/**
		The box of the region, in the coordinates of the line.
	**/
	public var bounds(get, never):Rectangle;

	/**
		The element whose `eventMirror` this is for.

		@throws Error The line is not valid any more (#2160).
	**/
	public var element(get, never):ContentElement;

	/**
		The object that gets the events.
	**/
	public var mirror(get, never):EventDispatcher;

	/**
		The next region of the same element and mirror, on this line or the one after it, or
		`null`.
	**/
	public var nextRegion(get, never):TextLineMirrorRegion;

	/**
		The region of the same element and mirror before this one, on this line or the one
		before it, or `null`.
	**/
	public var previousRegion(get, never):TextLineMirrorRegion;

	/**
		The line that the region is on.
	**/
	public var textLine(get, never):TextLine;

	@:noCompletion private static var __isCreating:Bool = false;

	@:noCompletion private var __bounds:Rectangle;
	@:noCompletion private var __element:ContentElement;
	@:noCompletion private var __isOver:Bool = false;
	@:noCompletion private var __mirror:EventDispatcher;
	@:noCompletion private var __nextRegion:TextLineMirrorRegion;
	@:noCompletion private var __previousRegion:TextLineMirrorRegion;
	@:noCompletion private var __textLine:TextLine;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		for (name in ["bounds", "element", "mirror", "nextRegion", "previousRegion", "textLine"])
		{
			untyped global.Object.defineProperty(TextLineMirrorRegion.prototype, name, {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("(function (n) { return function () { return this[n] (); }; }) ({0})", "get_" + name)
			});
		}
	}
	#end

	/**
		The regions are made with their line.

		@throws ArgumentError Always (#2012).
	**/
	public function new()
	{
		if (!__isCreating) throw EngineError.noInstance("TextLineMirrorRegion$");
	}

	@:noCompletion private function __contains(x:Float, y:Float):Bool
	{
		return __bounds.contains(x, y);
	}

	@:noCompletion private static function __create(line:TextLine, element:ContentElement, bounds:Rectangle):TextLineMirrorRegion
	{
		__isCreating = true;
		var region = new TextLineMirrorRegion();
		__isCreating = false;
		region.__textLine = line;
		region.__element = element;
		region.__mirror = element.eventMirror;
		region.__bounds = bounds;
		return region;
	}

	// Calls the listeners of the mirror with an event that the line got, as if they were the line's
	@:noCompletion private function __dispatch(event:Event):Void
	{
		if (__mirror.__eventMap == null) return;
		var listeners = __mirror.__eventMap.get(event.type);
		if (listeners == null) return;

		var isCapture = event.eventPhase == CAPTURING_PHASE;
		for (listener in listeners.copy())
		{
			if (listener.useCapture != isCapture) continue;
			var callback = listener.callback;
			#if (js && html5)
			if (listener.weakRefCallback != null) callback = listener.weakRefCallback.deref();
			#end
			if (callback != null) callback(event);
			if (event.__isCanceledNow) break;
		}
	}

	// Links the regions of a line that has got its place with each other and those of its neighbours
	@:noCompletion private static function __link(line:TextLine):Void
	{
		var regions = line.__mirrorRegions;
		if (regions == null) return;

		for (i in 0...regions.length)
		{
			var region = regions[i], previous:TextLineMirrorRegion = null;
			var j = i;
			while (previous == null && --j >= 0) if (region.__isLike(regions[j])) previous = regions[j];
			if (previous == null && line.__previousLine != null && line.__previousLine.__mirrorRegions != null)
			{
				for (other in line.__previousLine.__mirrorRegions) if (region.__isLike(other)) previous = other;
			}
			region.__previousRegion = previous;
			if (previous != null) previous.__nextRegion = region;
		}

		if (line.__nextLine == null || line.__nextLine.__mirrorRegions == null || line.__nextLine.__validity != VALID) return;
		for (region in regions)
		{
			if (region.__nextRegion != null) continue;
			for (other in line.__nextLine.__mirrorRegions)
			{
				if (!region.__isLike(other)) continue;
				region.__nextRegion = other;
				other.__previousRegion = region;
				break;
			}
		}
	}

	@:noCompletion private function __isLike(other:TextLineMirrorRegion):Bool
	{
		return __element == other.__element && __mirror == other.__mirror;
	}

	@:noCompletion private function __setOver(value:Bool, event:MouseEvent):Void
	{
		if (__isOver == value) return;
		__isOver = value;
		var own = new MouseEvent(value ? MouseEvent.MOUSE_OVER : MouseEvent.MOUSE_OUT, event.bubbles, event.cancelable, event.localX, event.localY,
			event.relatedObject, event.ctrlKey, event.altKey, event.shiftKey, event.buttonDown, event.delta);
		own.eventPhase = AT_TARGET;
		own.target = own.currentTarget = __textLine;
		__dispatch(own);
	}

	// Getters & Setters

	@:noCompletion private function get_bounds():Rectangle
	{
		return __bounds;
	}

	@:noCompletion private function get_element():ContentElement
	{
		if (__textLine.__validity != VALID)
		{
			throw new IllegalOperationError("Error #2160: The TextLine is INVALID and cannot be used to access the current state of the TextBlock.", 2160);
		}
		return __element;
	}

	@:noCompletion private function get_mirror():EventDispatcher
	{
		return __mirror;
	}

	@:noCompletion private function get_nextRegion():TextLineMirrorRegion
	{
		return __nextRegion;
	}

	@:noCompletion private function get_previousRegion():TextLineMirrorRegion
	{
		return __previousRegion;
	}

	@:noCompletion private function get_textLine():TextLine
	{
		return __textLine;
	}
}
#else
typedef TextLineMirrorRegion = flash.text.engine.TextLineMirrorRegion;
#end
