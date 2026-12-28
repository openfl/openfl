package openfl.text.engine;

#if !flash
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.Graphics;
import openfl.display.NativeMenu;
import openfl.errors.IllegalOperationError;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.EventPhase;
import openfl.events.MouseEvent;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.text._internal.TextBreaks;
import openfl.text._internal.TextComposer;
import openfl.text._internal.TextLineDrawing;
import openfl.text._internal.TextParagraph;
import openfl.text._internal.TextStyle;
import openfl.text.engine._internal.EngineError;
import openfl.text.engine._internal.LineDump;
import openfl.Vector;

/**
	The TextLine class shows one line of a TextBlock. A line is made by
	`TextBlock.createTextLine()`, never with `new`.

	The line is a display object whose y 0 is the baseline of its text, so that most of the
	text is above it. What it shows does not change any more. After a change of the text,
	`validity` tells that the line has to be made again.

	A line consists of atoms: one for each letter with its marks, and one for each graphic.
	They are numbered in the order in which they stand, from the left, which in right to
	left text is not that of the text. The methods whose names begin with `getAtom` tell
	about each of them.

	The properties `contextMenu`, `tabChildren`, `tabEnabled` and `tabIndex` can't be set
	on a line: that throws an IllegalOperationError (#2181).

	@see `openfl.text.engine.TextBlock`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.Graphics)
@:access(openfl.events.Event)
@:access(openfl.events.EventDispatcher)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Rectangle)
@:access(openfl.text.engine.ContentElement)
@:access(openfl.text.engine.GraphicElement)
@:access(openfl.text.engine.TextBlock)
@:access(openfl.text.engine.TextLineMirrorRegion)
@:final class TextLine extends DisplayObjectContainer
{
	/**
		The greatest width that a line can be asked for, in pixels.
	**/
	public static inline var MAX_LINE_WIDTH:Int = 1000000;

	/**
		How far the text reaches above y 0, in pixels, as the font of its largest letters has
		it. Graphics don't count.
	**/
	public var ascent(get, never):Float;

	/**
		The number of atoms on the line, with the spaces at its end.
	**/
	public var atomCount(get, never):Int;

	/**
		How far the text reaches below y 0, in pixels, as the font of its largest letters has
		it. Graphics don't count.
	**/
	public var descent(get, never):Float;

	/**
		Whether there is a GraphicElement on the line.
	**/
	public var hasGraphicElement(get, never):Bool;

	/**
		Whether there is a tab on the line.
	**/
	public var hasTabs(get, never):Bool;

	/**
		The parts of the line whose events go to the `eventMirror` of their element too, or
		`null` if there are none.
	**/
	public var mirrorRegions(get, never):Vector<TextLineMirrorRegion>;

	/**
		The line after this one in the text block, or `null`.
	**/
	public var nextLine(get, never):TextLine;

	/**
		The line before this one in the text block, or `null`.
	**/
	public var previousLine(get, never):TextLine;

	/**
		The number of characters of the text that the line has.
	**/
	public var rawTextLength(get, never):Int;

	/**
		The width that the line was asked for, in pixels.
	**/
	public var specifiedWidth(get, never):Float;

	/**
		The text block of the line, or `null` if the line was released or is static.
	**/
	public var textBlock(get, never):TextBlock;

	/**
		The index of the line's first character in the text of the text block.
	**/
	public var textBlockBeginIndex(get, never):Int;

	/**
		The sum of `ascent` and `descent`.
	**/
	public var textHeight(get, never):Float;

	/**
		The width of the text without the spaces at its end, in pixels.
	**/
	public var textWidth(get, never):Float;

	/**
		How far the line reaches above y 0, with its graphics.
	**/
	public var totalAscent(get, never):Float;

	/**
		How far the line reaches below y 0, with its graphics.
	**/
	public var totalDescent(get, never):Float;

	/**
		The sum of `totalAscent` and `totalDescent`.
	**/
	public var totalHeight(get, never):Float;

	/**
		The width that the text would have if the line was not justified.
	**/
	public var unjustifiedTextWidth(get, never):Float;

	/**
		Any data that the program wants to keep with the line. OpenFL does not use it.
	**/
	public var userData:Dynamic;

	/**
		Whether the line still shows what the text block says, one of the constants of the
		TextLineValidity class.

		You can set a valid line to `TextLineValidity.INVALID`, or to `TextLineValidity.STATIC`
		if the text block shall forget about it. An invalid line gets valid only by
		`TextBlock.recreateTextLine()`.

		@throws ArgumentError The line can't be set to this value (#2008).
		@throws TypeError     The value is `null` (#2007).
	**/
	public var validity(get, set):TextLineValidity;

	@:noCompletion private static var __isCreating:Bool = false;

	// Where the baseline that the text block puts at y 0 is, measured from the roman one
	@:noCompletion private var __baselineY:Float;

	@:noCompletion private var __beginIndex:Int;
	@:noCompletion private var __composed:ComposedLine;

	// The elements of the text block by the index of their style in the paragraph
	@:noCompletion private var __elements:Array<ContentElement>;

	// Whether the text block counts this among its lines
	@:noCompletion private var __isLinked:Bool;

	@:noCompletion private var __lineRotation:TextRotation;
	@:noCompletion private var __mirrorRegions:Vector<TextLineMirrorRegion>;
	@:noCompletion private var __nextLine:TextLine;
	// the text block that has the line among its own. A static line is still there, though it no longer tells
	@:noCompletion private var __owner:TextBlock;
	@:noCompletion private var __textBlock:TextBlock;
	@:noCompletion private var __previousLine:TextLine;
	@:noCompletion private var __rawLength:Int;
	@:noCompletion private var __specifiedWidth:Float;
	@:noCompletion private var __validity:TextLineValidity;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		var names = [
			"ascent", "atomCount", "descent", "hasGraphicElement", "hasTabs", "mirrorRegions", "nextLine", "previousLine", "rawTextLength", "specifiedWidth",
			"textBlock", "textBlockBeginIndex", "textHeight", "textWidth", "totalAscent", "totalDescent", "totalHeight", "unjustifiedTextWidth"
		];
		for (name in names)
		{
			untyped global.Object.defineProperty(TextLine.prototype, name, {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("(function (n) { return function () { return this[n] (); }; }) ({0})", "get_" + name)
			});
		}
		untyped global.Object.defineProperty(TextLine.prototype, "validity", {
			get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_validity (); }"),
			set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_validity (v); }")
		});
	}
	#end

	/**
		Lines are made by `TextBlock.createTextLine()`.

		@throws ArgumentError Always (#2012).
	**/
	public function new()
	{
		super();
		if (!__isCreating) throw EngineError.noInstance("TextLine$");
		// drawn like a Sprite, its graphics first and then its children
		__drawableType = SPRITE;
		__tabChildren = false;
		focusRect = null;
	}

	/**
		Describes the glyphs, graphics and atoms of the line as an XML document, to find out
		why a line looks as it does. A program should not depend on it.

		It is `null` for a line that is not valid. The numbers of the glyphs in their font are 0
		in a browser, which does not tell them.
	**/
	public function dump():String
	{
		return __validity == VALID ? LineDump.HEADER + LineDump.getLine(this, "") : null;
	}

	/**
		Tells that the atoms won't be asked for any more. OpenFL keeps them, since the line is
		drawn from them.
	**/
	public function flushAtomData():Void {}

	/**
		The embedding level of an atom, by the Unicode Bidirectional Algorithm: odd where the
		text goes from right to left.

		@throws RangeError There is no such atom (#2006).
	**/
	public function getAtomBidiLevel(atomIndex:Int):Int
	{
		__checkAtom(atomIndex);
		return __composed.levels[atomIndex];
	}

	/**
		The box of an atom, in the coordinates of the line.

		@throws RangeError There is no such atom (#2006).
	**/
	public function getAtomBounds(atomIndex:Int):Rectangle
	{
		__checkAtom(atomIndex);
		var bounds = __getTextBounds(atomIndex);
		__turn(bounds);
		return bounds;
	}

	/**
		Where the middle of an atom is along the line, in pixels from its start.

		@throws RangeError There is no such atom (#2006).
	**/
	public function getAtomCenter(atomIndex:Int):Float
	{
		__checkAtom(atomIndex);
		var center = __composed.centers[atomIndex];
		return __lineRotation == ROTATE_180 || __lineRotation == ROTATE_270 ? -center : center;
	}

	/**
		The graphic of an atom, or `null` if that is text.

		@throws RangeError There is no such atom (#2006).
	**/
	public function getAtomGraphic(atomIndex:Int):DisplayObject
	{
		__checkAtom(atomIndex);
		var element = __getElement(atomIndex);
		return __isGraphic(element) ? (cast element : GraphicElement).graphic : null;
	}

	/**
		The atom that a character of the text block belongs to, or -1 if that is not on this
		line.
	**/
	public function getAtomIndexAtCharIndex(charIndex:Int):Int
	{
		var paragraph = __composed.paragraph;
		for (i in 0...atomCount)
		{
			var atom = __composed.atoms[i];
			if (charIndex >= paragraph.atomBegins[atom] && charIndex < paragraph.atomBegins[atom + 1]) return i;
		}
		return -1;
	}

	/**
		The atom at a point of the Stage, or -1 if there is none.
	**/
	public function getAtomIndexAtPoint(stageX:Float, stageY:Float):Int
	{
		var point = globalToLocal(new Point(__cutToTwip(stageX), __cutToTwip(stageY)));
		return __getAtomAt(point.x, point.y);
	}

	/**
		The index in the text block where the text of an atom begins.

		@throws RangeError There is no such atom (#2006).
	**/
	public function getAtomTextBlockBeginIndex(atomIndex:Int):Int
	{
		__checkAtom(atomIndex);
		return __composed.paragraph.atomBegins[__composed.atoms[atomIndex]];
	}

	/**
		The index in the text block after the text of an atom.

		@throws RangeError There is no such atom (#2006).
	**/
	public function getAtomTextBlockEndIndex(atomIndex:Int):Int
	{
		__checkAtom(atomIndex);
		return __composed.paragraph.atomBegins[__composed.atoms[atomIndex] + 1];
	}

	/**
		How an atom is turned, by its line and its element together. It is one of the constants
		of the TextRotation class.

		@throws RangeError There is no such atom (#2006).
	**/
	public function getAtomTextRotation(atomIndex:Int):TextRotation
	{
		__checkAtom(atomIndex);
		var turns = __getTurns(__lineRotation) + __getTurns(__getElement(atomIndex).textRotation);
		return switch (turns & 3)
		{
			case 1: ROTATE_90;
			case 2: ROTATE_180;
			case 3: ROTATE_270;
			default: ROTATE_0;
		}
	}

	/**
		Whether a word begins or ends on the left of an atom.

		@throws RangeError There is no such atom (#2006).
	**/
	public function getAtomWordBoundaryOnLeft(atomIndex:Int):Bool
	{
		__checkAtom(atomIndex);
		return __isWordBoundary(atomIndex, true);
	}

	/**
		Where a baseline of the line is, in pixels below y 0.

		@param baseline One of the constants of the TextBaseline class, except
		                `USE_DOMINANT_BASELINE`.
		@throws ArgumentError The baseline is no accepted constant (#2008).
		@throws TypeError     The baseline is `null` (#2007).
	**/
	public function getBaselinePosition(baseline:TextBaseline):Float
	{
		if (baseline == null) throw EngineError.missing("baseline");
		switch (baseline)
		{
			case ROMAN, ASCENT, DESCENT, IDEOGRAPHIC_TOP, IDEOGRAPHIC_CENTER, IDEOGRAPHIC_BOTTOM:
			default:
				throw EngineError.constant("dominantBaseline", baseline);
		}
		return TextStyle.getBaseline(TextBlock.__getBaseline(baseline), __composed.ascent, __composed.descent) - __baselineY;
	}

	/**
		The first part of the line whose events go to `mirror`, or `null`.
	**/
	public function getMirrorRegion(mirror:EventDispatcher):TextLineMirrorRegion
	{
		// AIR 32 fails with a TypeError here on a line without any
		if (__mirrorRegions == null) return null;
		for (region in __mirrorRegions) if (region.mirror == mirror) return region;
		return null;
	}

	public override function hasEventListener(type:String):Bool
	{
		if (super.hasEventListener(type)) return true;
		if (__mirrorRegions == null) return false;
		if (type == MouseEvent.MOUSE_MOVE || type == MouseEvent.ROLL_OUT) return true;
		for (region in __mirrorRegions) if (region.mirror.hasEventListener(type)) return true;
		return false;
	}

	@:noCompletion private function __checkAtom(index:Int):Void
	{
		if (index < 0 || index >= __composed.atoms.length) throw EngineError.index();
	}

	@:noCompletion private static function __create():TextLine
	{
		__isCreating = true;
		var line = new TextLine();
		__isCreating = false;
		return line;
	}

	// Calls the listeners of the line, in whatever phase the event is, and then those of the mirrors
	@:noCompletion private override function __dispatch(event:Event):Bool
	{
		var result = super.__dispatch(event);
		__mirror(event);
		return result && !event.isDefaultPrevented();
	}

	@:noCompletion private override function __dispatchEvent(event:Event):Bool
	{
		if (__mirrorRegions == null) return super.__dispatchEvent(event);

		// the mirrors come before the parents
		var parent = event.bubbles ? this.parent : null;
		if (event.target == null) event.target = this;
		var result = __dispatch(event);
		if (parent == null || event.__isCanceled) return result;

		event.eventPhase = EventPhase.BUBBLING_PHASE;
		return parent.__dispatchEvent(event) && result;
	}

	// The atom at a point of the line. The edges belong to it, and one between two atoms to the first
	@:noCompletion private function __getAtomAt(x:Float, y:Float):Int
	{
		var along = x, across = y;
		switch (__lineRotation)
		{
			case ROTATE_90:
				along = y;
				across = -x;
			case ROTATE_180:
				along = -x;
				across = -y;
			case ROTATE_270:
				along = -y;
				across = x;
			default:
		}
		for (i in 0...atomCount)
		{
			var bounds = __getTextBounds(i);
			if (along >= bounds.x - 0.0005 && along <= bounds.right + 0.0005 && across >= bounds.y - 0.0005 && across <= bounds.bottom + 0.0005) return i;
		}
		return -1;
	}

	@:noCompletion private function __getElement(place:Int):ContentElement
	{
		return __elements[__composed.paragraph.atomStyles[__composed.atoms[place]]];
	}

	// The box of an atom as if the line was not turned
	@:noCompletion private function __getTextBounds(place:Int):Rectangle
	{
		var top = -ascent, bottom = descent;
		var graphic = __composed.hasGraphic ? __getGraphicAt(place) : -1;
		if (graphic != -1)
		{
			var paragraph = __composed.paragraph;
			var style = paragraph.styles[paragraph.atomStyles[__composed.atoms[graphic]]];
			var y = __composed.getOffset(style) - __baselineY;
			top = Math.min(top, y - style.height);
			bottom = Math.max(bottom, y);
		}
		return new Rectangle(__composed.xs[place], top, __composed.atomWidths[place], bottom - top);
	}

	// The place of the graphic that makes the box of an atom higher, or -1. AIR 32 takes the last one that begins in
	// the atom's width, its edges too, and then only if it begins where the atom does and has no space of its own there.
	// So a graphic that another one follows has a box no higher than the text, and an atom may have that of its neighbour
	@:noCompletion private function __getGraphicAt(place:Int):Int
	{
		var paragraph = __composed.paragraph, atoms = __composed.atoms, xs = __composed.xs;
		var begin = xs[place], end = begin + __composed.atomWidths[place];
		var left = Math.min(begin, end) - 0.0005, right = Math.max(begin, end) + 0.0005, found = -1;
		for (i in 0...atomCount)
		{
			if (paragraph.atomKinds[atoms[i]] == TextParagraph.GRAPHIC && xs[i] >= left && xs[i] <= right) found = i;
		}
		if (found == -1 || Math.abs(xs[found] - begin) > 0.0005) return -1;
		// the first atom has no space on its left
		return found == 0 || paragraph.styles[paragraph.atomStyles[atoms[found]]].trackingLeft == 0 ? found : -1;
	}

	@:noCompletion private static function __getTurns(rotation:TextRotation):Int
	{
		return switch (rotation)
		{
			case ROTATE_90: 1;
			case ROTATE_180: 2;
			case ROTATE_270: 3;
			default: 0;
		}
	}

	@:noCompletion private override function __hitTest(x:Float, y:Float, shapeFlag:Bool, stack:Array<DisplayObject>, interactiveOnly:Bool,
			hitObject:DisplayObject):Bool
	{
		if (!hitObject.visible || __isMask || (interactiveOnly && !mouseEnabled && !mouseChildren)) return false;
		if (mask != null && !mask.__hitTestMask(x, y)) return false;
		if (__isClippedAt(x, y)) return false;

		if (super.__hitTest(x, y, shapeFlag, stack, interactiveOnly, hitObject)) return stack == null || interactiveOnly;

		// all of the box counts, also between the letters
		if (!__isInBox(x, y)) return false;
		if (stack != null && (!interactiveOnly || mouseEnabled)) stack.push(hitObject);
		return true;
	}

	@:noCompletion private override function __hitTestMask(x:Float, y:Float):Bool
	{
		return super.__hitTestMask(x, y) || __isInBox(x, y);
	}

	// Whether a point of the Stage is in the box of the text
	@:noCompletion private function __isInBox(x:Float, y:Float):Bool
	{
		__getRenderTransform();
		var point = __getHitPoint(x, y);
		return point != null && __graphics.__logicalBounds.containsPoint(point);
	}

	@:noCompletion private static function __isGraphic(element:ContentElement):Bool
	{
		return #if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (element, GraphicElement);
	}

	// Whether a word begins or ends on one side of an atom
	@:noCompletion private function __isWordBoundary(place:Int, onLeft:Bool):Bool
	{
		var paragraph = __composed.paragraph, atom = __composed.atoms[place];
		// what stands left of right to left text comes after it
		var isAfter = (__composed.levels[place] & 1 == 1) == onLeft;
		return TextBreaks.isWordBoundary(paragraph.units, paragraph.atomBegins[isAfter ? atom + 1 : atom]);
	}

	// Gives an event that the line has got to the mirrors of the regions that it is in
	@:noCompletion private function __mirror(event:Event):Void
	{
		// what the line stops does not get further
		if (__mirrorRegions == null || __validity != VALID || event.__isCanceled) return;

		var regions = __mirrorRegions.concat();
		event.currentTarget = this;

		if (!#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (event, MouseEvent))
		{
			for (region in regions)
			{
				region.__dispatch(event);
				if (event.__isCanceledNow) return;
			}
			return;
		}

		var mouseEvent:MouseEvent = cast event, point:Point = null;
		switch (event.type)
		{
			case MouseEvent.MOUSE_OVER, MouseEvent.MOUSE_OUT, MouseEvent.ROLL_OVER:
				// these are of the line as a whole. A region has its own
				return;
			case MouseEvent.ROLL_OUT:
				if (event.target != this) return;
			default:
				point = new Point(mouseEvent.localX, mouseEvent.localY);
				if (event.target != this) point = globalToLocal((cast event.target : DisplayObject).localToGlobal(point));
				for (region in regions)
				{
					if (region.__contains(point.x, point.y)) region.__dispatch(event);
					if (event.__isCanceledNow) break;
				}
				if (event.type != MouseEvent.MOUSE_MOVE) return;
		}
		for (region in regions) region.__setOver(point != null && region.__contains(point.x, point.y), mouseEvent);
	}

	@:noCompletion private function __release():Void
	{
		__unlink();
		__owner = null;
		__textBlock = null;
	}

	// Makes the line as good as new, but in the place that it has in its parent
	@:noCompletion private function __reset():Void
	{
		removeChildren();
		__eventMap = null;
		__iterators = null;
		transform.matrix = new Matrix();
		transform.colorTransform = new ColorTransform();
		alpha = 1;
		blendMode = NORMAL;
		cacheAsBitmap = false;
		doubleClickEnabled = false;
		filters = null;
		mask = null;
		mouseChildren = true;
		mouseEnabled = true;
		opaqueBackground = null;
		scrollRect = null;
		userData = null;
		visible = true;
	}

	@:noCompletion private function __set(owner:TextBlock, composed:ComposedLine, width:Float, beginIndex:Int):Void
	{
		var paragraph = composed.paragraph;
		__owner = owner;
		__textBlock = owner;
		__isLinked = true;
		__composed = composed;
		__specifiedWidth = width;
		__beginIndex = beginIndex;
		__rawLength = paragraph.atomBegins[composed.endAtom] - beginIndex;
		__validity = VALID;
		__lineRotation = owner.__lineRotation;
		__baselineY = TextStyle.getBaseline(TextBlock.__getBaseline(owner.__baselineZero), composed.ascent, composed.descent);
		__elements = owner.__styledElements;

		__setGraphics();
		__setMirrorRegions();

		if (__graphics == null) __graphics = new Graphics(this);
		__graphics.clear();

		var bounds = new Rectangle(0, -ascent, textWidth, textHeight);
		__turn(bounds);
		__graphics.__logicalBounds = __toTwips(bounds);

		// letters can reach out of their line, by what their fonts say, and to the sides
		var top = ascent, bottom = descent, side = 0.0;
		for (atom in composed.firstAtom...composed.endAtom)
		{
			var style = paragraph.styles[paragraph.atomStyles[atom]];
			var y = composed.getOffset(style) - __baselineY;
			if (Math.isNaN(y)) continue;
			top = Math.max(top, style.getAscent() + style.size / 4 - y);
			bottom = Math.max(bottom, style.getDescent() + style.size / 4 + y);
			side = Math.max(side, style.size / 2);
		}
		bounds = new Rectangle(-side, -top, textWidth + side * 2, top + bottom);
		__turn(bounds);
		__graphics.__bounds = bounds;
		__graphics.__commands.drawGlyphs(new TextLineDrawing(composed, __baselineY, __getTurns(__lineRotation)));
		__graphics.__visible = true;
		__setRenderDirty();
	}

	// Puts each graphic where the line has its room, those on the left first
	@:noCompletion private function __setGraphics():Void
	{
		var paragraph = __composed.paragraph;
		for (place in 0...atomCount)
		{
			var atom = __composed.atoms[place];
			if (paragraph.atomKinds[atom] != TextParagraph.GRAPHIC) continue;

			var element:GraphicElement = cast __getElement(place);
			var style = paragraph.styles[paragraph.atomStyles[atom]];
			var x = __composed.glyphXs[place], y = __composed.getOffset(style) - __baselineY - style.height;
			var sprite = element.__container;
			sprite.x = __cutToTwip(switch (__lineRotation)
			{
				case ROTATE_90: -y;
				case ROTATE_180: -x;
				case ROTATE_270: y;
				default: x;
			});
			sprite.y = __cutToTwip(switch (__lineRotation)
			{
				case ROTATE_90: x;
				case ROTATE_180: -y;
				case ROTATE_270: -x;
				default: y;
			});
			sprite.rotation = switch (__lineRotation)
			{
				case ROTATE_90: 90;
				case ROTATE_180: 180;
				case ROTATE_270: -90;
				default: 0;
			}
			addChild(sprite);
		}
	}

	@:noCompletion private function __setMirrorRegions():Void
	{
		__mirrorRegions = null;
		var paragraph = __composed.paragraph;
		var count = atomCount;

		// each stretch of atoms of one element, in the order of the text
		var stretches:Array<{element:ContentElement, first:Int, last:Int}> = [];
		var place = 0;
		while (place < count)
		{
			var element = __getElement(place), first = place;
			while (place + 1 < count && __getElement(place + 1) == element) place++;
			stretches.push({element: element, first: first, last: place});
			place++;
		}
		stretches.sort(function(a, b) return __composed.atoms[a.first] - __composed.atoms[b.first]);

		// where the spaces begin that the line ends with. A zero width space before them is none
		var spaces = __composed.contentEnd;
		while (spaces < __composed.endAtom && __composed.paragraph.isInvisibleAtom(spaces)) spaces++;

		for (stretch in stretches)
		{
			// from the outermost group to the element
			var chain = [], element = stretch.element;
			while (element != null)
			{
				if (element.eventMirror != null) chain.unshift(element);
				element = element.groupElement;
			}
			// a GraphicElement without a graphic has no region in AIR 32 either
			if (chain.length == 0 || (__isGraphic(stretch.element) && (cast stretch.element : GraphicElement).graphic == null)) continue;

			var bounds:Rectangle = null;
			for (i in stretch.first...stretch.last + 1)
			{
				if (__composed.atoms[i] >= spaces) continue;
				var box = getAtomBounds(i);
				bounds = bounds == null ? box : bounds.union(box);
			}
			// only spaces that the line ends with
			if (bounds == null) continue;
			if (__isGraphic(stretch.element))
			{
				var x = __cutToTwip(bounds.x), y = __cutToTwip(bounds.y);
				bounds = new Rectangle(x, y, __cutToTwip(bounds.right) - x, __cutToTwip(bounds.bottom) - y);
			}

			if (__mirrorRegions == null) __mirrorRegions = new Vector();
			for (element in chain) __mirrorRegions.push(TextLineMirrorRegion.__create(this, element, bounds));
		}
	}

	// Flash keeps places, and the point it looks for, in whole twips, cut toward zero
	@:noCompletion private static function __cutToTwip(value:Float):Float
	{
		if (Math.isNaN(value)) return 0;
		return (value < 0 ? Math.fceil(value * 20 - 0.0001) : Math.ffloor(value * 20 + 0.0001)) / 20;
	}

	// The smallest box of whole twips around another one
	@:noCompletion private static function __toTwips(rect:Rectangle):Rectangle
	{
		var left = Math.floor(rect.x * 20 + 0.0001) / 20, top = Math.floor(rect.y * 20 + 0.0001) / 20;
		return new Rectangle(left, top, Math.ceil(rect.right * 20 - 0.0001) / 20 - left, Math.ceil(rect.bottom * 20 - 0.0001) / 20 - top);
	}

	// Turns a box around 0, 0 as the line is turned
	@:noCompletion private function __turn(rect:Rectangle):Void
	{
		var x = rect.x, y = rect.y, width = rect.width, height = rect.height;
		switch (__lineRotation)
		{
			case ROTATE_90:
				rect.setTo(-y - height, x, height, width);
			case ROTATE_180:
				rect.setTo(-x - width, -y - height, width, height);
			case ROTATE_270:
				rect.setTo(y, -x - width, height, width);
			default:
		}
	}

	// Takes lines that follow each other out of those of their text block. They stay together, and still tell the block
	@:noCompletion private static function __cutOff(first:TextLine, last:TextLine):Void
	{
		if (first.__previousLine != null) first.__previousLine.__nextLine = null;
		if (last.__nextLine != null) last.__nextLine.__previousLine = null;
		first.__previousLine = null;
		last.__nextLine = null;
		var line = first;
		while (line != null)
		{
			line.__isLinked = false;
			line.__validity = INVALID;
			line = line.__nextLine;
		}
	}

	// Takes the line out of the lines of its text block, which it still names
	@:noCompletion private function __unlink():Void
	{
		__isLinked = false;
		__validity = INVALID;
		__previousLine = null;
		__nextLine = null;
	}

	// Getters & Setters

	@:noCompletion private function get_ascent():Float
	{
		return __composed.ascent + __baselineY;
	}

	@:noCompletion private function get_atomCount():Int
	{
		return __composed.atoms.length;
	}

	@:noCompletion private override function set_contextMenu(value:NativeMenu):NativeMenu
	{
		throw __noProperty();
	}

	@:noCompletion private function get_descent():Float
	{
		return __composed.descent - __baselineY;
	}

	@:noCompletion private function get_hasGraphicElement():Bool
	{
		return __composed.hasGraphic;
	}

	@:noCompletion private function get_hasTabs():Bool
	{
		return __composed.hasTabs;
	}

	@:noCompletion private function get_mirrorRegions():Vector<TextLineMirrorRegion>
	{
		return __mirrorRegions;
	}

	@:noCompletion private function get_nextLine():TextLine
	{
		return __nextLine;
	}

	@:noCompletion private function get_previousLine():TextLine
	{
		return __previousLine;
	}

	@:noCompletion private function get_rawTextLength():Int
	{
		return __rawLength;
	}

	@:noCompletion private function get_specifiedWidth():Float
	{
		return __specifiedWidth;
	}

	@:noCompletion private override function set_tabChildren(value:Bool):Bool
	{
		throw __noProperty();
	}

	@:noCompletion private override function set_tabEnabled(value:Bool):Bool
	{
		throw __noProperty();
	}

	@:noCompletion private override function set_tabIndex(value:Int):Int
	{
		throw __noProperty();
	}

	@:noCompletion private static function __noProperty():IllegalOperationError
	{
		return new IllegalOperationError("Error #2181: The TextLine class does not implement this property or method.", 2181);
	}

	@:noCompletion private function get_textBlock():TextBlock
	{
		return __textBlock;
	}

	@:noCompletion private function get_textBlockBeginIndex():Int
	{
		return __beginIndex;
	}

	@:noCompletion private function get_textHeight():Float
	{
		return __composed.ascent + __composed.descent;
	}

	@:noCompletion private function get_textWidth():Float
	{
		return __composed.textWidth;
	}

	@:noCompletion private function get_totalAscent():Float
	{
		return __composed.totalAscent + __baselineY;
	}

	@:noCompletion private function get_totalDescent():Float
	{
		return __composed.totalDescent - __baselineY;
	}

	@:noCompletion private function get_totalHeight():Float
	{
		return __composed.totalAscent + __composed.totalDescent;
	}

	@:noCompletion private function get_unjustifiedTextWidth():Float
	{
		return __composed.unjustifiedWidth;
	}

	@:noCompletion private function get_validity():TextLineValidity
	{
		return __validity;
	}

	@:noCompletion private function set_validity(value:TextLineValidity):TextLineValidity
	{
		var isAllowed = switch (value)
		{
			case STATIC: true;
			case INVALID: __validity != STATIC;
			case null, POSSIBLY_INVALID: false;
			// a valid line takes a word of the program's own in AIR 32 too
			default: __validity != STATIC && __validity != INVALID && __validity != POSSIBLY_INVALID;
		}
		if (!isAllowed) throw EngineError.constant("validity", value);
		if (value == STATIC) __textBlock = null;
		return __validity = value;
	}
}
#else
typedef TextLine = flash.text.engine.TextLine;
#end
