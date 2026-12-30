package openfl.display._internal;

#if !flash
import openfl.display.Graphics;
import openfl.geom.Rectangle;

/**
	Places thin lines on whole pixels, as Flash does.

	A straight line that runs along the pixels of the screen, and is one, two or
	three pixels wide there, covers whole pixels in Flash wherever it is. Others,
	such as wider or slanted lines and curves, stay where they are.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display._internal.DrawCommandBuffer)
@:access(openfl.display._internal.DrawCommandReader)
@:access(openfl.display.DisplayObject)
@:access(openfl.display.Graphics)
@SuppressWarnings("checkstyle:FieldDocComment")
class StrokeSnapping
{
	private static var reader:DrawCommandReader = new DrawCommandReader(null);

	private static var values:Array<Float>;

	// that of the last line style, or 0 for lines that stay where they are
	private static var width:Int;

	// from the shape's space to the pixels of its bitmap
	private static var scaleX:Float;
	private static var scaleY:Float;
	private static var translateX:Float;
	private static var translateY:Float;

	// whether those pixels run the other way on the screen, where the shape is mirrored or turned
	private static var flippedX:Bool;
	private static var flippedY:Bool;

	// where the path began, and where it has got to: as they were, and where they are in `values`
	private static var startX:Float;
	private static var startY:Float;
	private static var startIndex:Int;
	private static var x:Float;
	private static var y:Float;
	private static var index:Int;

	/**
		To be called before a shape is drawn, whose lines have no style yet.
	**/
	public static function reset():Void
	{
		width = 0;
	}

	/**
		Changes the points of the commands that a line is about to be drawn with.
		`closed` is whether the end of the path is joined to its start.
	**/
	public static function apply(commands:DrawCommandBuffer, graphics:Graphics, closed:Bool):Void
	{
		#if !openfl_disable_graphics_pixel_snapping
		if (commands.length == 0 || !canSnap(graphics)) return;

		var data = reader;
		data.reset();
		data.buffer = commands;

		// the arrays are shared with other buffers until they are written to
		commands.prepareWrite(DrawCommandBuffer.COW_TYPES | DrawCommandBuffer.COW_F);

		switch (commands.types[0])
		{
			case MOVE_TO, MOVE_TO_INTERNAL:
			default:
				// without a moveTo(), a path starts at 0, 0
				commands.types.unshift(MOVE_TO_INTERNAL);
				for (i in 0...4) commands.f.unshift(0);
		}

		values = commands.f;

		var transform = graphics.__renderTransform;
		var screenTransform = graphics.__screenTransform;
		flippedX = screenTransform.a + screenTransform.b < 0;
		flippedY = screenTransform.c + screenTransform.d < 0;

		scaleX = transform.a;
		scaleY = transform.d;
		translateX = transform.tx - graphics.__renderBounds.x * scaleX;
		translateY = transform.ty - graphics.__renderBounds.y * scaleY;

		index = startIndex = -1;
		x = y = startX = startY = 0;

		for (type in commands.types)
		{
			switch (type)
			{
				case LINE_STYLE:
					var c = data.readLineStyle();
					width = c.thickness == null ? 0 : getWholeWidth(graphics.__getLineWidth(c.thickness, c.scaleMode, scaleX, scaleY));

				case MOVE_TO:
					var c = data.readMoveTo();
					index = startIndex = data.fPos;
					x = startX = c.x;
					y = startY = c.y;

				case MOVE_TO_INTERNAL:
					var c = data.readMoveToInternal();
					index = data.fPos;
					x = c.moveX;
					y = c.moveY;
					startIndex = index + 2;
					startX = c.fillX;
					startY = c.fillY;

				case LINE_TO:
					var c = data.readLineTo();
					lineTo(c.x, c.y, data.fPos, true);

				case CURVE_TO:
					var c = data.readCurveTo();
					lineTo(c.anchorX, c.anchorY, data.fPos + 2, false);

				case CUBIC_CURVE_TO:
					var c = data.readCubicCurveTo();
					lineTo(c.anchorX, c.anchorY, data.fPos + 4, false);

				case DRAW_RECT:
					var c = data.readDrawRect();
					snapRect(data.fPos);
					index = startIndex = -1;

				case DRAW_ROUND_RECT:
					var c = data.readDrawRoundRect();
					snapRect(data.fPos);
					index = startIndex = -1;

				case DRAW_CIRCLE, DRAW_ELLIPSE:
					data.skip(type);
					index = startIndex = -1;

				default:
					data.skip(type);
			}
		}

		if (closed && startIndex != -1 && (x != startX || y != startY))
		{
			lineTo(startX, startY, startIndex, true);
		}

		data.destroy();
		values = null;
		#end
	}

	/**
		The width in whole pixels of a line that is to be placed on them, or 0.
	**/
	public static function getWholeWidth(width:Float):Int
	{
		var whole = Math.round(width);
		return whole >= 1 && whole <= 3 && Math.abs(width - whole) <= 0.125 ? whole : 0;
	}

	// Whether the pixels of the shape's bitmap are those of the screen
	private static function canSnap(graphics:Graphics):Bool
	{
		var transform = graphics.__screenTransform;
		if (graphics.__renderIn3D || transform == null || graphics.__owner.__worldScale9Grid != null) return false;

		return (isZero(transform.b) && isZero(transform.c) && isZero(Math.abs(transform.a) - 1) && isZero(Math.abs(transform.d) - 1))
			|| (isZero(transform.a) && isZero(transform.d) && isZero(Math.abs(transform.b) - 1) && isZero(Math.abs(transform.c) - 1));
	}

	private static inline function isZero(value:Float):Bool
	{
		return Math.abs(value) < 0.00001;
	}

	private static function lineTo(toX:Float, toY:Float, toIndex:Int, straight:Bool):Void
	{
		if (straight && index != -1 && width > 0)
		{
			if (toX == x && toY != y)
			{
				values[index] = values[toIndex] = snapX(x);
			}
			else if (toY == y && toX != x)
			{
				values[index + 1] = values[toIndex + 1] = snapY(y);
			}
		}

		if (startIndex != -1 && toIndex != startIndex && toX == startX && toY == startY)
		{
			// the path is back at its start, which has to stay one point
			if (values[toIndex] == toX) values[toIndex] = values[startIndex];
			else values[startIndex] = values[toIndex];

			if (values[toIndex + 1] == toY) values[toIndex + 1] = values[startIndex + 1];
			else values[startIndex + 1] = values[toIndex + 1];
		}

		x = toX;
		y = toY;
		index = toIndex;
	}

	private static function snapRect(at:Int):Void
	{
		if (width == 0) return;

		var left = snapX(values[at]);
		var top = snapY(values[at + 1]);
		values[at + 2] = snapX(values[at] + values[at + 2]) - left;
		values[at + 3] = snapY(values[at + 1] + values[at + 3]) - top;
		values[at] = left;
		values[at + 1] = top;
	}

	private static inline function snapX(value:Float):Float
	{
		return (snap(value * scaleX + translateX, flippedX) - translateX) / scaleX;
	}

	private static inline function snapY(value:Float):Float
	{
		return (snap(value * scaleY + translateY, flippedY) - translateY) / scaleY;
	}

	// The middle of a line that is an even number of pixels wide is between two of them. Flash knows a place to a quarter
	// of a pixel, which it rounds first.
	private static function snap(value:Float, flipped:Bool):Float
	{
		if (flipped) return -snap(-value, false);
		return width % 2 == 0 ? Math.ffloor(value + 0.625) : Math.ffloor(value + 0.125) + 0.5;
	}
}
#end
