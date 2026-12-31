package openfl.display._internal;

#if !flash
import openfl.display._internal.DrawCommandBuffer;
import openfl.display._internal.DrawCommandReader;
import openfl.display.BitmapData;
import openfl.display.CanvasRenderer;
import openfl.display.CapsStyle;
import openfl.display.GradientType;
import openfl.display.Graphics;
import openfl.display.InterpolationMethod;
import openfl.display.LineScaleMode;
import openfl.display.SpreadMethod;
import openfl.display.TriangleCulling;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.Vector;
#if lime
import lime._internal.graphics.ImageCanvasUtil; // TODO
import lime.graphics.Image;
#end
#if (js && html5)
import js.html.CanvasElement;
import js.html.CanvasGradient;
import js.html.CanvasPattern;
import js.html.CanvasRenderingContext2D;
import js.html.CanvasWindingRule;
import js.Browser;
import js.html.DOMMatrix;
import js.html.Path2D;
#end

@:access(openfl.display.DisplayObject)
@:access(openfl.display.BitmapData)
@:access(openfl.display.Graphics)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Point)
@:access(openfl.geom.Rectangle)
@SuppressWarnings("checkstyle:FieldDocComment")
class CanvasGraphics
{
	private static inline var SIN45:Float = 0.70710678118654752440084436210485;
	private static inline var TAN22:Float = 0.4142135623730950488016887242097;
	private static inline var KAPPA = 0.5522848;
	private static var allowSmoothing:Bool;
	private static var bitmapRepeat:Bool;
	private static var bounds:Rectangle;
	private static var renderOrHitTestReader:DrawCommandReader = new DrawCommandReader(null);
	private static var playCommandsReader:DrawCommandReader = new DrawCommandReader(null);
	private static var fillCommands:DrawCommandBuffer = new DrawCommandBuffer();
	private static var bitmapFill:BitmapData;
	private static var fillScale9Bounds:Scale9GridBounds;
	private static var graphics:Graphics;
	private static var hasFill:Bool;
	private static var joinedFills:Int = 0;
	private static var hasStroke:Bool;
	private static var hitTesting:Bool;
	private static var hitTestX:Float;
	private static var hitTestY:Float;
	// whether a part of the stroke that is finished, and no longer in the path, was hit
	private static var hitTestStroke:Bool;
	private static var inversePendingMatrix:Matrix;
	private static var pendingMatrix:Matrix;
	private static var pendingMatrixCopy:Matrix = new Matrix();
	private static var strokeCommands:DrawCommandBuffer = new DrawCommandBuffer();
	private static var strokePattern:#if (js && html5) CanvasPattern #else Dynamic #end;
	private static var bitmapStroke:BitmapData;
	// whether the matrix of what a line is drawn with is for the shape's own space, and not for one that starts where the bounds do
	private static var strokeFromOrigin:Bool;
	private static var strokeWidth:Float;
	// whether a line is drawn in a space that is stretched, which the line itself is not
	private static var strokeStretched:Bool;
	// where the part of the path that is not closed yet began, and how many lines and curves it has
	private static var openPathX:Float;
	private static var openPathY:Float;
	private static var openPathLength:Int;
	// how often a gradient is drawn at most when it is repeated
	private static inline var MAX_GRADIENT_TURNS:Int = 200;
	private static var bitmapStrokeMatrix:Matrix;
	private static var bitmapStrokeMatrixCopy:Matrix = new Matrix();
	private static var strokeScale9Bounds:Scale9GridBounds;
	@SuppressWarnings("checkstyle:Dynamic") private static var windingRule:#if (js && html5) CanvasWindingRule #else Dynamic #end;
	private static var worldAlpha:Float;
	#if (js && html5)
	private static var context:CanvasRenderingContext2D;
	private static var hitTestCanvas:CanvasElement;
	private static var hitTestContext:CanvasRenderingContext2D;
	private static var extendedCanvas:CanvasElement;
	private static var extendedContext:CanvasRenderingContext2D;
	// the copies made last, the oldest first, and how many pixels all of them have
	private static var extendedFills:Array<ExtendedBitmapFill> = [];
	private static var extendedFillsSize:Int = 0;
	private static var fillBoundsReader:DrawCommandReader = new DrawCommandReader(null);
	// how many pixels the copy of a bitmap with more of its edges may have, and all that are kept together
	private static inline var MAX_EXTENDED_SIZE:Int = 8388608;
	// how far a fill looks beside its shape at most, in pixels of the bitmap. One that needs more is far smaller than its
	// bitmap, or a triangle that is nearly on edge, and shows nothing of it
	private static inline var MAX_EXTENDED_MARGIN:Int = 64;
	// how many pixels of copies were made since when, in milliseconds
	private static var extendedFillsMade:Float = 0;
	private static var extendedFillsSince:Float = 0;
	#end

	#if (js && html5)
	private static function __init__():Void
	{
		hitTestCanvas = Browser.supported ? cast Browser.document.createElement("canvas") : null;
		hitTestContext = Browser.supported ? hitTestCanvas.getContext("2d") : null;
	}
	#end

	// A DrawCommandReader gives the matrices of all commands in one object, which the next command changes
	private static function copyMatrix(matrix:Matrix, copy:Matrix):Matrix
	{
		if (matrix == null) return null;
		copy.copyFrom(matrix);
		return copy;
	}

	#if (js && html5)
	private static function drawStroke():Void
	{
		// What is under a line stays under it
		joinedFills = 0;

		if (strokeStretched && strokePattern == null)
		{
			// The path keeps the space it was set in. What a line is drawn with would not, so only a colour is drawn like this.
			context.save();
			var pen = graphics.__strokePen;
			if (pen == null) context.setTransform(1, 0, 0, 1, 0, 0);
			else context.setTransform(pen.a, pen.b, pen.c, pen.d, 0, 0);
			context.lineWidth = strokeWidth;
			context.stroke();
			context.restore();
			return;
		}

		if (strokeFromOrigin) context.translate(-bounds.x, -bounds.y);
		context.stroke();
		if (strokeFromOrigin) context.translate(bounds.x, bounds.y);
	}

	private static function setLineWidth(thickness:Float, scaleMode:LineScaleMode):Void
	{
		strokeStretched = false;

		if (hitTesting)
		{
			context.lineWidth = (thickness > 0 ? thickness : 1);
			return;
		}

		var scaleX = graphics.__renderTransform.a;
		var scaleY = graphics.__renderTransform.d;
		strokeWidth = graphics.__getLineWidth(thickness, scaleMode, scaleX, scaleY);
		var wholeWidth = StrokeSnapping.getWholeWidth(strokeWidth);
		if (wholeWidth > 0) strokeWidth = wholeWidth;

		strokeStretched = Math.abs(scaleX - scaleY) > 0.0001 || graphics.__strokePen != null;
		context.lineWidth = strokeWidth / Math.sqrt((scaleX * scaleX + scaleY * scaleY) / 2);
	}
	#end

	private static function startOpenPath(x:Float, y:Float):Void
	{
		openPathX = x;
		openPathY = y;
		openPathLength = 0;
	}

	// A line that ends where it began has a corner there like its others, and not two ends
	private static function joinOpenPath(x:Float, y:Float):Void
	{
		#if (js && html5)
		if (openPathLength > 1 && x == openPathX && y == openPathY)
		{
			context.closePath();
		}
		#end
	}

	private static function closePath(strokeBefore:Bool = false):Void
	{
		#if (js && html5)
		if (context.strokeStyle == null)
		{
			return;
		}

		if (!strokeBefore)
		{
			context.closePath();
		}

		if (!hitTesting && strokePattern != null)
		{
			var scale9Grid:Rectangle = graphics.__owner.__scale9Grid;
			#if (openfl_legacy_scale9grid && !canvas)
			var hasScale9Grid:Bool = false;
			#else
			// no scale9Grid for masks
			// no scale9Grid for rotation 0.02 degrees or higher (less than 0.02 is allowed in flash)
			var hasScale9Grid = scale9Grid != null && !graphics.__owner.__isMask && graphics.__owner.__isUpright();
			#end

			if (bitmapStrokeMatrix != null || (hasScale9Grid && strokeScale9Bounds != null && bitmapStroke != null))
			{
				var matrix = Matrix.__pool.get();
				if (bitmapStrokeMatrix != null)
				{
					matrix.copyFrom(bitmapStrokeMatrix);
				}
				else
				{
					matrix.identity();
				}
				if (hasScale9Grid && strokeScale9Bounds != null && bitmapStroke != null)
				{
					var scaleX = strokeScale9Bounds.getScaleX();
					var scaleY = strokeScale9Bounds.getScaleY();
					if (scaleX > 0.0 && scaleY > 0.0)
					{
						matrix.scale(scaleX, scaleY);
					}
				}

				var strokePatternMatrix = new DOMMatrix([matrix.a, matrix.b, matrix.c, matrix.d, matrix.tx, matrix.ty]);
				strokePattern.setTransform(cast strokePatternMatrix);

				Matrix.__pool.release(matrix);
			}
		}

		if (!hitTesting)
		{
			drawStroke();
		}
		else if ((context : Dynamic).isPointInStroke(hitTestX, hitTestY))
		{
			hitTestStroke = true;
		}

		if (strokeBefore)
		{
			context.closePath();
		}

		context.beginPath();
		#end
	}

	@SuppressWarnings("checkstyle:Dynamic")
	private static function createBitmapFill(bitmap:BitmapData, bitmapRepeat:Bool, smooth:Bool):#if (js && html5) CanvasPattern #else Dynamic #end
	{
		#if (js && html5 && lime)
		ImageCanvasUtil.convertToCanvas(bitmap.image);
		setSmoothing(smooth);
		return context.createPattern(bitmap.image.src, bitmapRepeat ? "repeat" : "no-repeat");
		#else
		return null;
		#end
	}

	#if (js && html5)
	/**
		Flash goes on with the pixels at the edges of a bitmap that is not repeated, which a pattern of a canvas can't do.
		So this makes one of a copy that has as much of them round it as the fill needs. Without them, the edges of a
		bitmap that is scaled or lies between two pixels would be half transparent too.
	**/
	private static function createExtendedBitmapFill(bitmap:BitmapData, matrix:Matrix, smooth:Bool, commands:DrawCommandBuffer):CanvasPattern
	{
		ImageCanvasUtil.convertToCanvas(bitmap.image);
		setSmoothing(smooth);

		var image = bitmap.image;
		var width = bitmap.width;
		var height = bitmap.height;

		// From the shape to the bitmap
		var inverse = Matrix.__pool.get();
		if (matrix != null) inverse.copyFrom(matrix);
		else inverse.identity();
		inverse.invert();
		var area = getFillBounds(commands, inverse);

		// The middle of a pixel that the shape covers in part is up to half a pixel outside, which can be many pixels of the
		// bitmap. Smoothing mixes a pixel with the next one, which is half a pixel of the bitmap more.
		var transform = graphics.__renderTransform;
		var pixelWidth = transform.a != 0 ? Math.abs(1 / transform.a) : 1;
		var pixelHeight = transform.d != 0 ? Math.abs(1 / transform.d) : 1;
		var marginX = Math.min(0.5 + (Math.abs(inverse.a) * pixelWidth + Math.abs(inverse.c) * pixelHeight) / 2, MAX_EXTENDED_MARGIN);
		var marginY = Math.min(0.5 + (Math.abs(inverse.b) * pixelWidth + Math.abs(inverse.d) * pixelHeight) / 2, MAX_EXTENDED_MARGIN);
		Matrix.__pool.release(inverse);

		var left = Math.max(0, Math.ceil(marginX - area.x));
		var top = Math.max(0, Math.ceil(marginY - area.y));
		var right = Math.max(0, Math.ceil(area.right + marginX - width));
		var bottom = Math.max(0, Math.ceil(area.bottom + marginY - height));
		Rectangle.__pool.release(area);

		// Nor is there anything to draw with a matrix that is not a number
		if (!(left + top + right + bottom > 0)) return context.createPattern(image.src, "no-repeat");

		if ((width + left + right) * (height + top + bottom) > MAX_EXTENDED_SIZE)
		{
			left = Math.min(left, 1);
			top = Math.min(top, 1);
			right = Math.min(right, 1);
			bottom = Math.min(bottom, 1);
		}

		// A shape is often drawn again and again with a bitmap that stays the same
		for (fill in extendedFills)
		{
			if (fill.image != image) continue;

			extendedFills.remove(fill);

			if (fill.version == image.version)
			{
				if (fill.left >= left && fill.top >= top && fill.right >= right && fill.bottom >= bottom)
				{
					extendedFills.push(fill);
					return fill.pattern;
				}

				// Large enough for the shapes before as well, or two of them would take turns in making it anew. A shape that
				// moves over its bitmap needs more each time, so there is some to spare.
				var moreLeft = extendEdge(fill.left, left);
				var moreTop = extendEdge(fill.top, top);
				var moreRight = extendEdge(fill.right, right);
				var moreBottom = extendEdge(fill.bottom, bottom);

				if ((width + moreLeft + moreRight) * (height + moreTop + moreBottom) <= MAX_EXTENDED_SIZE)
				{
					left = moreLeft;
					top = moreTop;
					right = moreRight;
					bottom = moreBottom;
				}
			}

			extendedFillsSize -= fill.size;
			break;
		}

		// Fills that take turns in needing more than can be kept would fill the memory of the browser within seconds, as it
		// frees the copies late. They do without the edges until the second is over.
		var now = Browser.window.performance.now();

		if (now - extendedFillsSince > 1000)
		{
			extendedFillsSince = now;
			extendedFillsMade = 0;
		}

		if (extendedFillsMade > MAX_EXTENDED_SIZE * 4) return context.createPattern(image.src, "no-repeat");

		extendedFillsMade += (width + left + right) * (height + top + bottom);

		var source = image.src;

		if (extendedCanvas == null)
		{
			extendedCanvas = cast Browser.document.createElement("canvas");
			extendedContext = extendedCanvas.getContext("2d");
		}

		// This clears it as well
		extendedCanvas.width = Std.int(width + left + right);
		extendedCanvas.height = Std.int(height + top + bottom);
		extendedContext.imageSmoothingEnabled = false;

		// From each column and row of three: where it begins in the bitmap, how wide it is, and the same in the copy
		var columns = [[0, 1, 0, left], [0, width, left, width], [width - 1, 1, left + width, right]];
		var rows = [[0, 1, 0, top], [0, height, top, height], [height - 1, 1, top + height, bottom]];

		for (row in rows)
		{
			for (column in columns)
			{
				if (row[3] == 0 || column[3] == 0) continue;
				extendedContext.drawImage(source, column[0], row[0], column[1], row[1], column[2], row[2], column[3], row[3]);
			}
		}

		var pattern = context.createPattern(extendedCanvas, "no-repeat");
		pattern.setTransform(cast new DOMMatrix([1, 0, 0, 1, -left, -top]));

		var size = extendedCanvas.width * extendedCanvas.height;
		extendedFillsSize += size;

		while (extendedFillsSize > MAX_EXTENDED_SIZE && extendedFills.length > 0)
		{
			extendedFillsSize -= extendedFills.shift().size;
		}

		extendedFills.push({
			image: image,
			version: image.version,
			left: left,
			top: top,
			right: right,
			bottom: bottom,
			size: size,
			pattern: pattern
		});

		return pattern;
	}

	private static function extendEdge(before:Float, needed:Float):Float
	{
		if (needed <= before) return before;
		return needed <= 2 ? needed : Math.ceil(needed / 32) * 32;
	}

	// All that the path of a fill can reach, in the space that the matrix leads to. Each point is taken there by itself, as
	// the bounds of a path reach much further than the path once they are turned.
	private static function getFillBounds(commands:DrawCommandBuffer, matrix:Matrix):Rectangle
	{
		var data = fillBoundsReader;
		data.buffer = commands;
		data.reset();
		var left = Math.POSITIVE_INFINITY;
		var top = Math.POSITIVE_INFINITY;
		var right = Math.NEGATIVE_INFINITY;
		var bottom = Math.NEGATIVE_INFINITY;

		// Where the fill before ended, and where it began: that matters only to a path that goes on from there
		var goesOn = false;
		var moveX = 0.0;
		var moveY = 0.0;
		var fillX = 0.0;
		var fillY = 0.0;

		function add(pathX:Float, pathY:Float):Void
		{
			var x = matrix.__transformX(pathX, pathY);
			var y = matrix.__transformY(pathX, pathY);
			if (x < left) left = x;
			if (x > right) right = x;
			if (y < top) top = y;
			if (y > bottom) bottom = y;
		}

		function addRectangle(x:Float, y:Float, width:Float, height:Float):Void
		{
			add(x, y);
			add(x + width, y);
			add(x, y + height);
			add(x + width, y + height);
		}

		function goOn():Void
		{
			if (!goesOn) return;
			goesOn = false;
			add(moveX, moveY);
			add(fillX, fillY);
		}

		for (type in commands.types)
		{
			switch (type)
			{
				case MOVE_TO:
					var c = data.readMoveTo();
					goesOn = false;
					add(c.x, c.y);

				case LINE_TO:
					var c = data.readLineTo();
					goOn();
					add(c.x, c.y);

				case CURVE_TO:
					var c = data.readCurveTo();
					goOn();
					add(c.controlX, c.controlY);
					add(c.anchorX, c.anchorY);

				case CUBIC_CURVE_TO:
					var c = data.readCubicCurveTo();
					goOn();
					add(c.controlX1, c.controlY1);
					add(c.controlX2, c.controlY2);
					add(c.anchorX, c.anchorY);

				case DRAW_RECT:
					var c = data.readDrawRect();
					addRectangle(c.x, c.y, c.width, c.height);

				case DRAW_ROUND_RECT:
					var c = data.readDrawRoundRect();
					addRectangle(c.x, c.y, c.width, c.height);

				case DRAW_ELLIPSE:
					var c = data.readDrawEllipse();
					addRectangle(c.x, c.y, c.width, c.height);

				case DRAW_CIRCLE:
					var c = data.readDrawCircle();
					addRectangle(c.x - c.radius, c.y - c.radius, c.radius * 2, c.radius * 2);

				case MOVE_TO_INTERNAL:
					var c = data.readMoveToInternal();
					goesOn = true;
					moveX = c.moveX;
					moveY = c.moveY;
					fillX = c.fillX;
					fillY = c.fillY;

				default:
					data.skip(type);
			}
		}

		data.buffer = null;

		var bounds = Rectangle.__pool.get();
		if (right >= left) bounds.setTo(left, top, right - left, bottom - top);
		else bounds.setTo(0, 0, 0, 0);
		return bounds;
	}

	private static function addColorStops(gradient:CanvasGradient, stops:GradientStops):Void
	{
		var ended = false;

		for (i in 0...stops.colors.length)
		{
			var ratio = stops.ratios[i] / 0xFF;

			// In Flash, a gradient ends with the first stop at ratio 255: the ones after it never show,
			// while a canvas would pad with the last one
			if (ratio == 1)
			{
				if (ended) continue;
				ended = true;
			}

			gradient.addColorStop(ratio, getRGBA(stops.colors[i], stops.alphas[i]));
		}
	}

	// For a gradient as long as `count` of them, the first of which is that many away from the one of the matrix
	private static function addRepeatedColorStops(gradient:CanvasGradient, stops:GradientStops, reflect:Bool, first:Int, count:Int):Void
	{
		var last = stops.colors.length - 1;

		for (i in 0...count)
		{
			// the colours between the ends of one and its first and last stop are those of the stops
			var backwards = reflect && (first + i) & 1 != 0;
			var start = getRGBA(stops.colors[0], stops.alphas[0]);
			var end = getRGBA(stops.colors[last], stops.alphas[last]);
			gradient.addColorStop(i / count, backwards ? end : start);

			for (j in 0...last + 1)
			{
				var stop = backwards ? last - j : j;
				var ratio = stops.ratios[stop] / 0xFF;
				gradient.addColorStop((i + (backwards ? 1 - ratio : ratio)) / count, getRGBA(stops.colors[stop], stops.alphas[stop]));
			}

			gradient.addColorStop((i + 1) / count, backwards ? start : end);
		}
	}

	// The corners of what is drawn, in the space of a gradient's matrix
	private static function getGradientCorners(matrix:Matrix):Array<Point>
	{
		var width = bounds.width * graphics.__bitmapScaleX;
		var height = bounds.height * graphics.__bitmapScaleY;
		var inverse = matrix.clone();
		inverse.invert();
		return [
			for (corner in [new Point(0, 0), new Point(width, 0), new Point(0, height), new Point(width, height)])
				inverse.transformPoint(corner.add(bounds.topLeft))
		];
	}
	#end

	@SuppressWarnings("checkstyle:Dynamic")
	private static function createGradientPattern(type:GradientType, colors:Array<Int>, alphas:Array<Float>, ratios:Array<Int>, matrix:Matrix,
			spreadMethod:SpreadMethod, interpolationMethod:InterpolationMethod, focalPointRatio:Float,
			isStroke:Bool = false):#if (js && html5) CanvasPattern #else Void #end
	{
		#if (js && html5)
		var gradientFill:CanvasGradient = null,
			point:Point = null,
			point2:Point = null,
			releaseMatrix = false;
		var stops = new GradientStops(colors, alphas, ratios, interpolationMethod, graphics.__renderTransform);

		if (matrix == null)
		{
			matrix = Matrix.__pool.get();
			matrix.identity();
			releaseMatrix = true;
		}

		switch (type)
		{
			case RADIAL:
				focalPointRatio = focalPointRatio > 1.0 ? 1.0 : focalPointRatio < -1.0 ? -1.0 : focalPointRatio;

				// the centre of the gradient's circle and the ends of its two radii, where the shape is drawn
				point = Point.__pool.get();
				point.setTo(0.0, 0.0);
				matrix.__transformPoint(point);

				point2 = Point.__pool.get();
				point2.setTo(819.2, 0.0);
				matrix.__transformPoint(point2);

				var point3 = Point.__pool.get();
				point3.setTo(0.0, 819.2);
				matrix.__transformPoint(point3);

				var scale9Grid:Rectangle = graphics.__owner.__scale9Grid;
				#if (openfl_legacy_scale9grid && !canvas)
				var hasScale9Grid:Bool = false;
				#else
				// no scale9Grid for masks
				// no scale9Grid for rotation 0.02 degrees or higher (less than 0.02 is allowed in flash)
				var hasScale9Grid = scale9Grid != null && !graphics.__owner.__isMask && graphics.__owner.__isUpright();
				#end
				if (hasScale9Grid)
				{
					toScale9Point(point, scale9Grid);
					toScale9Point(point2, scale9Grid);
					toScale9Point(point3, scale9Grid);
				}
				point.offset(stops.offsetX, stops.offsetY);
				point2.offset(stops.offsetX, stops.offsetY);
				point3.offset(stops.offsetX, stops.offsetY);

				var dx = point2.x - point.x;
				var dy = point2.y - point.y;
				var gradientMatrix = new Matrix(dx / 819.2, dy / 819.2, (point3.x - point.x) / 819.2, (point3.y - point.y) / 819.2, point.x, point.y);
				var isDegenerate = gradientMatrix.a * gradientMatrix.d - gradientMatrix.b * gradientMatrix.c == 0;

				// a canvas only goes on with the last colour, so a gradient that is repeated is made as large as the shape
				var turns = 1;
				if (spreadMethod != PAD && !isDegenerate)
				{
					var distance = 0.0;
					for (corner in getGradientCorners(gradientMatrix)) distance = Math.max(distance, corner.length / 819.2);
					// its circles are not around one point, but further from the focal point the larger they are
					var focal = Math.min(Math.abs(focalPointRatio), 0.99);
					turns = Math.ceil(Math.max(1, Math.min(MAX_GRADIENT_TURNS, (distance - focal) / (1 - focal))));
				}

				if (!isStroke && !isDegenerate)
				{
					// As in Flash, a matrix scaled more on one axis gives an ellipse, which a canvas gradient cannot be:
					// it is made as a circle in its own space, and the fill is drawn through the matrix that leads there.
					// With a scale9Grid, that matrix maps the centre and the two radii where they are drawn.
					gradientFill = context.createRadialGradient(focalPointRatio * 819.2, 0.0, 0.0, focalPointRatio * 819.2 * (1 - turns), 0.0, 819.2 * turns);
					pendingMatrix = gradientMatrix;
					inversePendingMatrix = gradientMatrix.clone();
					inversePendingMatrix.invert();
				}
				else
				{
					// A stroke cannot be drawn through the matrix, which would change its thickness too: it gets a circle.
					// So does a degenerate matrix, whose circle is as good as a point, its last colour all around it.
					var radius = isDegenerate ? 0.001 : Math.sqrt(dx * dx + dy * dy);
					var focalX = isDegenerate ? point.x : point.x + dx * focalPointRatio;
					var focalY = isDegenerate ? point.y : point.y + dy * focalPointRatio;
					gradientFill = context.createRadialGradient(focalX, focalY, 0.0, focalX + (point.x - focalX) * turns, focalY + (point.y - focalY) * turns, radius * turns);
					pendingMatrix = null;
					inversePendingMatrix = null;
				}

				if (turns > 1) addRepeatedColorStops(gradientFill, stops, spreadMethod == REFLECT, 0, turns);
				else addColorStops(gradientFill, stops);

				Point.__pool.release(point);
				Point.__pool.release(point2);
				Point.__pool.release(point3);
				if (releaseMatrix) Matrix.__pool.release(matrix);

				return cast(gradientFill);

			case LINEAR:
				point = Point.__pool.get();
				point.setTo(-819.2, 0);
				matrix.__transformPoint(point);

				point2 = Point.__pool.get();
				// As in Flash, the colour follows the first coordinate of the inverse matrix. Lines of one colour run
				// along the matrix's y axis, so the gradient goes across them: along its x axis only when not skewed.
				var determinant = matrix.a * matrix.d - matrix.b * matrix.c;
				if (determinant != 0)
				{
					var gradientX = matrix.d / determinant;
					var gradientY = -matrix.c / determinant;
					var length = 1638.4 / (gradientX * gradientX + gradientY * gradientY);
					point2.setTo(point.x + gradientX * length, point.y + gradientY * length);
				}
				else
				{
					point2.setTo(819.2, 0);
					matrix.__transformPoint(point2);
				}

				var scale9Grid:Rectangle = graphics.__owner.__scale9Grid;
				#if (openfl_legacy_scale9grid && !canvas)
				var hasScale9Grid:Bool = false;
				#else
				// no scale9Grid for masks
				// no scale9Grid for rotation 0.02 degrees or higher (less than 0.02 is allowed in flash)
				var hasScale9Grid = scale9Grid != null && !graphics.__owner.__isMask && graphics.__owner.__isUpright();
				#end
				if (hasScale9Grid)
				{
					point.x = bounds.x
						+ toScale9Position(point.x - bounds.x, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, graphics.__owner.scaleX);
					point.y = bounds.y
						+ toScale9Position(point.y - bounds.y, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, graphics.__owner.scaleY);
					point2.x = bounds.x
						+ toScale9Position(point2.x - bounds.x, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, graphics.__owner.scaleX);
					point2.y = bounds.y
						+ toScale9Position(point2.y - bounds.y, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, graphics.__owner.scaleY);
				}
				point.offset(stops.offsetX, stops.offsetY);
				point2.offset(stops.offsetX, stops.offsetY);

				var dx = point2.x - point.x;
				var dy = point2.y - point.y;

				if (spreadMethod != PAD && dx * dx + dy * dy > 0)
				{
					// a canvas only goes on with the colours at the ends, so a gradient that is repeated is made as long as the shape
					var first = Math.POSITIVE_INFINITY;
					var last = Math.NEGATIVE_INFINITY;
					for (corner in getGradientCorners(new Matrix(dx, dy, -dy, dx, point.x, point.y)))
					{
						first = Math.min(first, corner.x);
						last = Math.max(last, corner.x);
					}
					var start = Math.floor(first);
					var count = Math.ceil(Math.max(1, Math.min(MAX_GRADIENT_TURNS, last - start)));

					gradientFill = context.createLinearGradient(point.x + dx * start, point.y + dy * start, point.x + dx * (start + count),
						point.y + dy * (start + count));
					addRepeatedColorStops(gradientFill, stops, spreadMethod == REFLECT, start, count);
				}
				else
				{
					gradientFill = context.createLinearGradient(point.x, point.y, point2.x, point2.y);
					addColorStops(gradientFill, stops);
				}

				pendingMatrix = null;
				inversePendingMatrix = null;

				if (point != null) Point.__pool.release(point);
				if (point2 != null) Point.__pool.release(point2);
				if (releaseMatrix) Matrix.__pool.release(matrix);

				return cast(gradientFill);
		}

		#end
	}

	private static function getRGBA(color:UInt, alpha:Float):String
	{
		var r:UInt = (color & 0xFF0000) >>> 16;
		var g:UInt = (color & 0x00FF00) >>> 8;
		var b:UInt = (color & 0x0000FF);

		return "rgba(" + r + ", " + g + ", " + b + ", " + alpha + ")";
	}

	private static function createTempPatternCanvas(bitmap:BitmapData, repeat:Bool, width:Int, height:Int):#if (js && html5) CanvasElement #else Void #end
	{
		// TODO: Don't create extra canvas elements like this

		#if (js && html5)
		var canvas:CanvasElement = cast Browser.document.createElement("canvas");
		var context = canvas.getContext("2d");

		canvas.width = width;
		canvas.height = height;

		context.fillStyle = context.createPattern(bitmap.image.src, repeat ? "repeat" : "no-repeat");
		context.beginPath();
		context.moveTo(0, 0);
		context.lineTo(0, height);
		context.lineTo(width, height);
		context.lineTo(width, 0);
		context.lineTo(0, 0);
		context.closePath();
		if (!hitTesting) context.fill(windingRule);
		return canvas;
		#end
	}

	/**
		Draws a rectangle that starts and stops at the top-left corner.
	**/
	private static function drawRect(x:Float, y:Float, width:Float, height:Float, ?scale9Grid:Rectangle, ?bounds:Rectangle, ?scaleX:Float, ?scaleY:Float):Void
	{
		#if (js && html5)
		if (scale9Grid != null)
		{
			var scaledLeft = toScale9Position(x, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, graphics.__owner.scaleX);
			var scaledTop = toScale9Position(y, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, graphics.__owner.scaleY);
			var scaledRight = toScale9Position(x + width, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, graphics.__owner.scaleX);
			var scaledBottom = toScale9Position(y + height, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, graphics.__owner.scaleY);

			if ((fillScale9Bounds != null && bitmapFill != null) || (strokeScale9Bounds != null && bitmapStroke != null))
			{
				applyScale9GridUnscaledX(x);
				applyScale9GridUnscaledY(y);
				applyScale9GridUnscaledX(x + width);
				applyScale9GridUnscaledY(y + height);
				applyScale9GridScaledX(scaledLeft);
				applyScale9GridScaledY(scaledTop);
				applyScale9GridScaledX(scaledRight);
				applyScale9GridScaledY(scaledBottom);
			}

			var scaledWidth = scaledRight - scaledLeft;
			var scaledHeight = scaledBottom - scaledTop;
			if (scaledWidth != 0.0 || scaledHeight != 0.0)
			{
				// flash doesn't draw the rectangle if both the width
				// and height are zero
				context.rect(scaledLeft, scaledTop, scaledWidth, scaledHeight);
			}
		}
		else if (width != 0.0 || height != 0.0)
		{
			context.rect(x, y, width, height);
		}
		#end
	}

	/**
		Draws a rounded rectangle that starts and stops at the bottom-right
		corner, just above the ellipse height.
	**/
	private static function drawRoundRect(x:Float, y:Float, width:Float, height:Float, ellipseWidth:Float, ellipseHeight:Null<Float>, ?scale9Grid:Rectangle,
			?bounds:Rectangle, ?scaleX:Float, ?scaleY:Float):Void
	{
		#if (js && html5)
		if (ellipseHeight == null) ellipseHeight = ellipseWidth;

		ellipseWidth *= 0.5;
		ellipseHeight *= 0.5;

		if (ellipseWidth > width / 2) ellipseWidth = width / 2;
		if (ellipseHeight > height / 2) ellipseHeight = height / 2;

		var xe = x + width,
			ye = y + height,
			cx1 = -ellipseWidth + (ellipseWidth * SIN45),
			cx2 = -ellipseWidth + (ellipseWidth * TAN22),
			cy1 = -ellipseHeight + (ellipseHeight * SIN45),
			cy2 = -ellipseHeight + (ellipseHeight * TAN22);

		if (scale9Grid != null)
		{
			var scaledX = toScale9Position(x, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledY = toScale9Position(y, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);

			var scaledXe = toScale9Position(xe, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledYe = toScale9Position(ye, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);

			var scaledXeMinusEw = toScale9Position(xe - ellipseWidth, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledYeMinusEh = toScale9Position(ye - ellipseHeight, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);

			var scaledXePlusCx1 = toScale9Position(xe + cx1, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledYePlusCy1 = toScale9Position(ye + cy1, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);
			var scaledXePlusCx2 = toScale9Position(xe + cx2, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledYePlusCy2 = toScale9Position(ye + cy2, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);

			var scaledXPlusEw = toScale9Position(x + ellipseWidth, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledYPlusEh = toScale9Position(y + ellipseHeight, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);

			var scaledXMinusCx1 = toScale9Position(x - cx1, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledYMinusCy1 = toScale9Position(y - cy1, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);
			var scaledXMinusCx2 = toScale9Position(x - cx2, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledYMinusCy2 = toScale9Position(y - cy2, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);

			if ((fillScale9Bounds != null && bitmapFill != null) || (strokeScale9Bounds != null && bitmapStroke != null))
			{
				applyScale9GridUnscaledX(x);
				applyScale9GridUnscaledY(y);
				applyScale9GridUnscaledX(xe);
				applyScale9GridUnscaledY(ye);
				applyScale9GridScaledX(scaledX);
				applyScale9GridScaledY(scaledY);
				applyScale9GridScaledX(scaledXe);
				applyScale9GridScaledY(scaledYe);
			}

			context.moveTo(scaledXe, scaledYeMinusEh);
			context.quadraticCurveTo(scaledXe, scaledYePlusCy2, scaledXePlusCx1, scaledYePlusCy1);
			context.quadraticCurveTo(scaledXePlusCx2, scaledYe, scaledXeMinusEw, scaledYe);
			context.lineTo(scaledXPlusEw, scaledYe);
			context.quadraticCurveTo(scaledXMinusCx2, scaledYe, scaledXMinusCx1, scaledYePlusCy1);
			context.quadraticCurveTo(scaledX, scaledYePlusCy2, scaledX, scaledYeMinusEh);
			context.lineTo(scaledX, scaledYPlusEh);
			context.quadraticCurveTo(scaledX, scaledYMinusCy2, scaledXMinusCx1, scaledYMinusCy1);
			context.quadraticCurveTo(scaledXMinusCx2, scaledY, scaledXPlusEw, scaledY);
			context.lineTo(scaledXeMinusEw, scaledY);
			context.quadraticCurveTo(scaledXePlusCx2, scaledY, scaledXePlusCx1, scaledYMinusCy1);
			context.quadraticCurveTo(scaledXe, scaledYMinusCy2, scaledXe, scaledYPlusEh);
			context.lineTo(scaledXe, scaledYeMinusEh);
		}
		else
		{
			context.moveTo(xe, ye - ellipseHeight);
			context.quadraticCurveTo(xe, ye + cy2, xe + cx1, ye + cy1);
			context.quadraticCurveTo(xe + cx2, ye, xe - ellipseWidth, ye);
			context.lineTo(x + ellipseWidth, ye);
			context.quadraticCurveTo(x - cx2, ye, x - cx1, ye + cy1);
			context.quadraticCurveTo(x, ye + cy2, x, ye - ellipseHeight);
			context.lineTo(x, y + ellipseHeight);
			context.quadraticCurveTo(x, y - cy2, x - cx1, y - cy1);
			context.quadraticCurveTo(x - cx2, y, x + ellipseWidth, y);
			context.lineTo(xe - ellipseWidth, y);
			context.quadraticCurveTo(xe + cx2, y, xe + cx1, y - cy1);
			context.quadraticCurveTo(xe, y - cy2, xe, y + ellipseHeight);
			context.lineTo(xe, ye - ellipseHeight);
		}
		#end
	}

	/**
		Draws an ellipse that starts and stops at the right-most point, centered
		vertically.
	**/
	private static function drawEllipse(x:Float, y:Float, width:Float, height:Float, ?scale9Grid:Rectangle, ?bounds:Rectangle, ?scaleX:Float,
			?scaleY:Float):Void
	{
		#if (js && html5)
		if (width == 0.0 && height == 0.0)
		{
			// flash doesn't draw the ellipse if both the width and height are zero
			return;
		}

		var ox = (width / 2) * KAPPA; // control point offset horizontal
		var oy = (height / 2) * KAPPA; // control point offset vertical
		var xe = x + width; // x-end
		var ye = y + height; // y-end
		var xm = x + width / 2; // x-middle
		var ym = y + height / 2; // y-middle

		if (scale9Grid != null)
		{
			var scaledX = toScale9Position(x, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledY = toScale9Position(y, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);
			var scaledXe = toScale9Position(xe, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledYe = toScale9Position(ye, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);
			var scaledXm = toScale9Position(xm, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledYm = toScale9Position(ym, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);
			var scaledXmPlusOx = toScale9Position(xm + ox, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledYmPlusOy = toScale9Position(ym + oy, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);
			var scaledXmMinuxOx = toScale9Position(xm - ox, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledYmMinuxOy = toScale9Position(ym - oy, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);

			if ((fillScale9Bounds != null && bitmapFill != null) || (strokeScale9Bounds != null && bitmapStroke != null))
			{
				applyScale9GridUnscaledX(x);
				applyScale9GridUnscaledY(y);
				applyScale9GridUnscaledX(xe);
				applyScale9GridUnscaledY(ye);
				applyScale9GridScaledX(scaledX);
				applyScale9GridScaledY(scaledY);
				applyScale9GridScaledX(scaledXe);
				applyScale9GridScaledY(scaledYe);
			}

			// TODO: Flash seems to use more curves than this
			context.moveTo(scaledXe, scaledYm);
			context.bezierCurveTo(scaledXe, scaledYmPlusOy, scaledXmPlusOx, scaledYe, scaledXm, scaledYe);
			context.bezierCurveTo(scaledXmMinuxOx, scaledYe, scaledX, scaledYmPlusOy, scaledX, scaledYm);
			context.bezierCurveTo(scaledX, scaledYmMinuxOy, scaledXmMinuxOx, scaledY, scaledXm, scaledY);
			context.bezierCurveTo(scaledXmPlusOx, scaledY, scaledXe, scaledYmMinuxOy, scaledXe, scaledYm);
		}
		else
		{
			context.moveTo(xe, ym);
			context.bezierCurveTo(xe, ym + oy, xm + ox, ye, xm, ye);
			context.bezierCurveTo(xm - ox, ye, x, ym + oy, x, ym);
			context.bezierCurveTo(x, ym - oy, xm - ox, y, xm, y);
			context.bezierCurveTo(xm + ox, y, xe, ym - oy, xe, ym);
		}
		#end
	}

	/**
		Draws a circle that starts and stops at the right-most point, centered
		vertically.
	**/
	private static function drawCircle(x:Float, y:Float, radius:Float, ?scale9Grid:Rectangle, ?bounds:Rectangle, ?scaleX:Float, ?scaleY:Float):Void
	{
		#if (js && html5)
		if (radius == 0.0)
		{
			// flash doesn't draw the circle if the radius is zero
			return;
		}

		if (scale9Grid != null)
		{
			x -= radius;
			y -= radius;
			var width = radius * 2;
			var height = radius * 2;
			var ox = radius * KAPPA; // control point offset horizontal
			var oy = radius * KAPPA; // control point offset vertical
			var xe = x + width; // x-end
			var ye = y + height; // y-end
			var xm = x + radius; // x-middle
			var ym = y + radius; // y-middle

			var scaledX = toScale9Position(x, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledY = toScale9Position(y, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);
			var scaledXe = toScale9Position(xe, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledYe = toScale9Position(ye, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);
			var scaledXm = toScale9Position(xm, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledYm = toScale9Position(ym, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);
			var scaledXmPlusOx = toScale9Position(xm + ox, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledYmPlusOy = toScale9Position(ym + oy, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);
			var scaledXmMinuxOx = toScale9Position(xm - ox, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledYmMinuxOy = toScale9Position(ym - oy, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);

			if ((fillScale9Bounds != null && bitmapFill != null) || (strokeScale9Bounds != null && bitmapStroke != null))
			{
				applyScale9GridUnscaledX(x);
				applyScale9GridUnscaledY(y);
				applyScale9GridUnscaledX(xe);
				applyScale9GridUnscaledY(ye);
				applyScale9GridScaledX(scaledX);
				applyScale9GridScaledY(scaledY);
				applyScale9GridScaledX(scaledXe);
				applyScale9GridScaledY(scaledYe);
			}

			// TODO: Flash seems to use more curves than this
			context.moveTo(scaledXe, scaledYm);
			context.bezierCurveTo(scaledXe, scaledYmPlusOy, scaledXmPlusOx, scaledYe, scaledXm, scaledYe);
			context.bezierCurveTo(scaledXmMinuxOx, scaledYe, scaledX, scaledYmPlusOy, scaledX, scaledYm);
			context.bezierCurveTo(scaledX, scaledYmMinuxOy, scaledXmMinuxOx, scaledY, scaledXm, scaledY);
			context.bezierCurveTo(scaledXmPlusOx, scaledY, scaledXe, scaledYmMinuxOy, scaledXe, scaledYm);
		}
		else
		{
			context.moveTo(x + radius, y);
			context.arc(x, y, radius, 0, Math.PI * 2);
		}
		#end
	}

	private static function endFill():Void
	{
		#if (js && html5)
		context.beginPath();
		playCommands(fillCommands, false);
		#end
	}

	private static function endStroke():Void
	{
		#if (js && html5)
		context.beginPath();
		if (!hitTesting) StrokeSnapping.apply(strokeCommands, graphics, hasFill || bitmapFill != null);
		playCommands(strokeCommands, true);
		context.closePath();
		#end
	}

	private static function toScale9Point(point:Point, scale9Grid:Rectangle):Void
	{
		point.x = bounds.x + toScale9Position(point.x - bounds.x, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, graphics.__owner.scaleX);
		point.y = bounds.y + toScale9Position(point.y - bounds.y, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, graphics.__owner.scaleY);
	}

	private static function toScale9Position(pos:Float, scale9Start:Float, scale9Center:Float, unscaledSize:Float, scale:Float):Float
	{
		if (scale == 0.0)
		{
			// doesn't render at all if scale is zero
			return 0.0;
		}

		if (scale < 0.0)
		{
			// work with positive coordinates only
			// it will get flipped later for rendering
			scale = -scale;
		}

		var scale9End = unscaledSize - scale9Center - scale9Start;
		var size = unscaledSize * scale;
		var center = size - scale9Start - scale9End;
		if (pos <= scale9Start)
		{
			// start region
			if (center < 0.0)
			{
				return pos * (scale9Start + scale9End + center) / (scale9Start + scale9End);
			}
			return pos;
		}
		if (pos >= (scale9Start + scale9Center))
		{
			// end region
			if (center < 0.0)
			{
				return (scale9Start + (pos - scale9Start - scale9Center)) * (scale9Start + scale9End + center) / (scale9Start + scale9End);
			}
			return scale9Start + center + (pos - scale9Start - scale9Center);
		}
		// center region
		if (center < 0.0)
		{
			return scale9Start * (scale9Start + scale9End + center) / (scale9Start + scale9End);
		}
		return scale9Start + center * (pos - scale9Start) / scale9Center;
	}

	private static function applyScale9GridUnscaledX(x:Float):Void
	{
		if (fillScale9Bounds != null && bitmapFill != null)
		{
			fillScale9Bounds.applyUnscaledX(x);
		}
		if (strokeScale9Bounds != null && bitmapStroke != null)
		{
			strokeScale9Bounds.applyUnscaledX(x);
		}
	}

	private static function applyScale9GridUnscaledY(y:Float):Void
	{
		if (fillScale9Bounds != null && bitmapFill != null)
		{
			fillScale9Bounds.applyUnscaledY(y);
		}
		if (strokeScale9Bounds != null && bitmapStroke != null)
		{
			strokeScale9Bounds.applyUnscaledY(y);
		}
	}

	private static function applyScale9GridScaledX(x:Float):Void
	{
		if (fillScale9Bounds != null && bitmapFill != null)
		{
			fillScale9Bounds.applyScaledX(x);
		}
		if (strokeScale9Bounds != null && bitmapStroke != null)
		{
			strokeScale9Bounds.applyScaledX(x);
		}
	}

	private static function applyScale9GridScaledY(y:Float):Void
	{
		if (fillScale9Bounds != null && bitmapFill != null)
		{
			fillScale9Bounds.applyScaledY(y);
		}
		if (strokeScale9Bounds != null && bitmapStroke != null)
		{
			strokeScale9Bounds.applyScaledY(y);
		}
	}

	public static function hitTest(graphics:Graphics, x:Float, y:Float):Bool
	{
		#if (js && html5)
		bounds = graphics.__bounds;
		CanvasGraphics.graphics = graphics;

		if (graphics.__commands.length == 0 || bounds == null || bounds.width <= 0 || bounds.height <= 0)
		{
			CanvasGraphics.graphics = null;
			return false;
		}
		else
		{
			hitTesting = true;

			var pointX = x;
			var pointY = y;
			var isFilling = false;
			var isColorFill = false;

			x -= bounds.x;
			y -= bounds.y;

			var scale9Grid:Rectangle = graphics.__owner.__scale9Grid;
			#if (openfl_legacy_scale9grid && !canvas)
			var hasScale9Grid:Bool = false;
			#else
			// no scale9Grid for masks
			// no scale9Grid for rotation 0.02 degrees or higher (less than 0.02 is allowed in flash)
			var hasScale9Grid = scale9Grid != null && !graphics.__owner.__isMask && graphics.__owner.__isUpright();
			#end
			if (hasScale9Grid)
			{
				x *= graphics.__owner.scaleX;
				y *= graphics.__owner.scaleY;
			}

			var transform = graphics.__renderTransform;

			var px = transform.__transformX(x, y);
			var py = transform.__transformY(x, y);

			x = px;
			y = py;

			hitTestX = x;
			hitTestY = y;
			hitTestStroke = false;

			var cacheCanvas = graphics.__canvas;
			var cacheContext = graphics.__context;
			graphics.__canvas = hitTestCanvas;
			graphics.__context = hitTestContext;

			context = graphics.__context;
			context.setTransform(transform.a, transform.b, transform.c, transform.d, transform.tx, transform.ty);

			fillCommands.clear();
			strokeCommands.clear();

			hasFill = false;
			hasStroke = false;
			bitmapFill = null;
			bitmapRepeat = false;

			windingRule = CanvasWindingRule.EVENODD;

			var data = renderOrHitTestReader;
			data.reset();
			data.buffer = graphics.__commands;

			for (type in graphics.__commands.types)
			{
				switch (type)
				{
					case CUBIC_CURVE_TO:
						var c = data.readCubicCurveTo();
						fillCommands.cubicCurveTo(c.controlX1, c.controlY1, c.controlX2, c.controlY2, c.anchorX, c.anchorY);
						strokeCommands.cubicCurveTo(c.controlX1, c.controlY1, c.controlX2, c.controlY2, c.anchorX, c.anchorY);

					case CURVE_TO:
						var c = data.readCurveTo();
						fillCommands.curveTo(c.controlX, c.controlY, c.anchorX, c.anchorY);
						strokeCommands.curveTo(c.controlX, c.controlY, c.anchorX, c.anchorY);

					case LINE_TO:
						var c = data.readLineTo();
						fillCommands.lineTo(c.x, c.y);
						strokeCommands.lineTo(c.x, c.y);

					case MOVE_TO:
						var c = data.readMoveTo();
						fillCommands.moveTo(c.x, c.y);
						strokeCommands.moveTo(c.x, c.y);

					case LINE_STYLE:
						endStroke();

						if (hitTestStroke || (hasStroke && (context : Dynamic).isPointInStroke(x, y)))
						{
							data.destroy();
							graphics.__canvas = cacheCanvas;
							graphics.__context = cacheContext;
							CanvasGraphics.graphics = null;
							return true;
						}

						var c = data.readLineStyle();
						strokeCommands.lineStyle(c.thickness, c.color, 1, c.pixelHinting, c.scaleMode, c.caps, c.joints, c.miterLimit);

					case LINE_GRADIENT_STYLE:
						var c = data.readLineGradientStyle();
						strokeCommands.lineGradientStyle(c.type, c.colors, c.alphas, c.ratios, c.matrix, c.spreadMethod, c.interpolationMethod,
							c.focalPointRatio);

					case LINE_BITMAP_STYLE:
						var c = data.readLineBitmapStyle();
						strokeCommands.lineBitmapStyle(c.bitmap, c.matrix, c.repeat, c.smooth);

					case END_FILL:
						data.readEndFill();
						isFilling = false;
						endFill();

						if (hasFill && context.isPointInPath(x, y, windingRule))
						{
							data.destroy();
							graphics.__canvas = cacheCanvas;
							graphics.__context = cacheContext;
							CanvasGraphics.graphics = null;
							return true;
						}

						endStroke();

						if (hitTestStroke || (hasStroke && (context : Dynamic).isPointInStroke(x, y)))
						{
							data.destroy();
							graphics.__canvas = cacheCanvas;
							graphics.__context = cacheContext;
							CanvasGraphics.graphics = null;
							return true;
						}

						hasFill = false;
						bitmapFill = null;

					case BEGIN_BITMAP_FILL, BEGIN_FILL, BEGIN_GRADIENT_FILL, BEGIN_SHADER_FILL:
						isFilling = true;
						isColorFill = type == BEGIN_FILL;
						endFill();

						if (hasFill && context.isPointInPath(x, y, windingRule))
						{
							data.destroy();
							graphics.__canvas = cacheCanvas;
							graphics.__context = cacheContext;
							CanvasGraphics.graphics = null;
							return true;
						}

						endStroke();

						if (hitTestStroke || (hasStroke && (context : Dynamic).isPointInStroke(x, y)))
						{
							data.destroy();
							graphics.__canvas = cacheCanvas;
							graphics.__context = cacheContext;
							CanvasGraphics.graphics = null;
							return true;
						}

						if (type == BEGIN_BITMAP_FILL)
						{
							var c = data.readBeginBitmapFill();
							fillCommands.beginBitmapFill(c.bitmap, c.matrix, c.repeat, c.smooth);
							strokeCommands.beginBitmapFill(c.bitmap, c.matrix, c.repeat, c.smooth);
						}
						else if (type == BEGIN_GRADIENT_FILL)
						{
							var c = data.readBeginGradientFill();
							fillCommands.beginGradientFill(c.type, c.colors, c.alphas, c.ratios, c.matrix, c.spreadMethod, c.interpolationMethod,
								c.focalPointRatio);
							strokeCommands.beginGradientFill(c.type, c.colors, c.alphas, c.ratios, c.matrix, c.spreadMethod, c.interpolationMethod,
								c.focalPointRatio);
						}
						else if (type == BEGIN_SHADER_FILL)
						{
							var c = data.readBeginShaderFill();
							fillCommands.beginShaderFill(c.shaderBuffer, c.matrix);
							strokeCommands.beginShaderFill(c.shaderBuffer, c.matrix);
						}
						else
						{
							var c = data.readBeginFill();
							fillCommands.beginFill(c.color, 1);
							strokeCommands.beginFill(c.color, 1);
						}

					case DRAW_CIRCLE:
						var c = data.readDrawCircle();
						fillCommands.drawCircle(c.x, c.y, c.radius);
						strokeCommands.drawCircle(c.x, c.y, c.radius);

					case DRAW_ELLIPSE:
						var c = data.readDrawEllipse();
						fillCommands.drawEllipse(c.x, c.y, c.width, c.height);
						strokeCommands.drawEllipse(c.x, c.y, c.width, c.height);

					case DRAW_RECT:
						var c = data.readDrawRect();
						fillCommands.drawRect(c.x, c.y, c.width, c.height);
						strokeCommands.drawRect(c.x, c.y, c.width, c.height);

					case DRAW_ROUND_RECT:
						var c = data.readDrawRoundRect();
						fillCommands.drawRoundRect(c.x, c.y, c.width, c.height, c.ellipseWidth, c.ellipseHeight);
						strokeCommands.drawRoundRect(c.x, c.y, c.width, c.height, c.ellipseWidth, c.ellipseHeight);

					case DRAW_TRIANGLES:
						var c = data.readDrawTriangles();
						// Nothing is drawn for a color with uvtData
						if (isFilling && !(isColorFill && c.uvtData != null) && isInTriangles(c.vertices, c.indices, c.culling, pointX, pointY))
						{
							data.destroy();
							fillCommands.clear();
							strokeCommands.clear();
							graphics.__canvas = cacheCanvas;
							graphics.__context = cacheContext;
							CanvasGraphics.graphics = null;
							return true;
						}

					case WINDING_EVEN_ODD:
						data.readWindingEvenOdd();
						fillCommands.windingEvenOdd();

					case WINDING_NON_ZERO:
						data.readWindingNonZero();
						fillCommands.windingNonZero();

					default:
						data.skip(type);
				}
			}

			var hitTest = false;

			if (fillCommands.length > 0)
			{
				endFill();
			}

			if (hasFill && context.isPointInPath(x, y, windingRule))
			{
				hitTest = true;
			}

			if (strokeCommands.length > 0)
			{
				endStroke();
			}

			if (hitTestStroke || (hasStroke && (context : Dynamic).isPointInStroke(x, y)))
			{
				hitTest = true;
			}

			data.destroy();

			fillCommands.clear();
			strokeCommands.clear();

			graphics.__canvas = cacheCanvas;
			graphics.__context = cacheContext;
			CanvasGraphics.graphics = null;
			return hitTest;
		}
		#end

		return false;
	}

	private static inline function isCCW(x1:Float, y1:Float, x2:Float, y2:Float, x3:Float, y3:Float):Bool
	{
		return ((x2 - x1) * (y3 - y1) - (y2 - y1) * (x3 - x1)) < 0;
	}

	private static function isInTriangles(vertices:Vector<Float>, indices:Vector<Int>, culling:TriangleCulling, x:Float, y:Float):Bool
	{
		for (i in 0...Std.int(indices.length / 3))
		{
			var a = indices[i * 3] * 2;
			var b = indices[i * 3 + 1] * 2;
			var c = indices[i * 3 + 2] * 2;
			var x1 = vertices[a], y1 = vertices[a + 1];
			var x2 = vertices[b], y2 = vertices[b + 1];
			var x3 = vertices[c], y3 = vertices[c + 1];
			if (isCulled(x1, y1, x2, y2, x3, y3, culling)) continue;
			// A point or a line has no inside
			if ((x2 - x1) * (y3 - y1) == (y2 - y1) * (x3 - x1)) continue;

			// The point is on one side of all three edges
			var isLeft = isCCW(x1, y1, x2, y2, x, y);
			if (isLeft == isCCW(x2, y2, x3, y3, x, y) && isLeft == isCCW(x3, y3, x1, y1, x, y)) return true;
		}
		return false;
	}

	private static inline function isCulled(x1:Float, y1:Float, x2:Float, y2:Float, x3:Float, y3:Float, culling:TriangleCulling):Bool
	{
		return (culling == TriangleCulling.POSITIVE && !isCCW(x1, y1, x2, y2, x3, y3))
			|| (culling == TriangleCulling.NEGATIVE && isCCW(x1, y1, x2, y2, x3, y3));
	}

	private static function normalizeUVT(uvt:Vector<Float>, skipT:Bool = false):NormalizedUVT
	{
		var max:Float = Math.NEGATIVE_INFINITY;
		var tmp = Math.NEGATIVE_INFINITY;
		var len = uvt.length;

		for (t in 1...len + 1)
		{
			if (skipT && t % 3 == 0)
			{
				continue;
			}

			tmp = uvt[t - 1];

			if (max < tmp)
			{
				max = tmp;
			}
		}

		if (!skipT)
		{
			return {max: max, uvt: uvt};
		}

		var result = new Vector<Float>();

		for (t in 1...len + 1)
		{
			if (skipT && t % 3 == 0)
			{
				continue;
			}

			result.push(uvt[t - 1]);
		}

		return {max: max, uvt: result};
	}

	#if (js && html5)
	private static function fillPath():Void
	{
		// Fills that do not overlap share the pixels between them
		var joined = joinedFills > 0;
		if (joined)
		{
			joinedFills--;
			context.globalCompositeOperation = "lighter";
		}

		context.fill(windingRule);

		if (joined) context.globalCompositeOperation = "source-over";
	}
	#end

	private static function playCommands(commands:DrawCommandBuffer, stroke:Bool = false):Void
	{
		#if (js && html5)
		if (commands.length == 0) return;

		// a previous call to playCommands() may have saved its internal state,
		// but if there are no additional commands, we can return early.
		if (commands.length == 1 && commands.types[0] == MOVE_TO_INTERNAL) return;

		bounds = hitTesting ? graphics.__bounds : graphics.__renderBounds;

		var offsetX = bounds.x;
		var offsetY = bounds.y;

		var positionX = 0.0;
		var positionY = 0.0;

		startOpenPath(0, 0);
		var startX = 0.0;
		var startY = 0.0;
		var setStart = false;

		windingRule = CanvasWindingRule.EVENODD;
		setSmoothing(true);

		var hasPath:Bool = false;

		var scale9Grid:Rectangle = graphics.__owner.__scale9Grid;
		#if (openfl_legacy_scale9grid && !canvas)
		var hasScale9Grid:Bool = false;
		#else
		// no scale9Grid for masks
		// no scale9Grid for rotation 0.02 degrees or higher (less than 0.02 is allowed in flash)
		var hasScale9Grid = scale9Grid != null && !graphics.__owner.__isMask && graphics.__owner.__isUpright();
		#end
		if (!hasScale9Grid)
		{
			scale9Grid = null;
			if (fillScale9Bounds != null)
			{
				fillScale9Bounds.clear();
			}
			if (strokeScale9Bounds != null)
			{
				strokeScale9Bounds.clear();
			}
		}

		var data = playCommandsReader;
		data.reset();
		data.buffer = commands;

		var r:Int;
		var g:Int;
		var b:Int;
		var optimizationUsed:Bool;
		var canOptimizeMatrix:Bool;
		var st:Float;
		var sr:Float;
		var sb:Float;
		var sl:Float;
		var stl:Point = null;
		var sbr:Point = null;

		for (type in commands.types)
		{
			switch (type)
			{
				case CUBIC_CURVE_TO:
					var c = data.readCubicCurveTo();
					if (!hasPath && !setStart)
					{
						context.moveTo(-offsetX, -offsetY);
					}
					hasPath = true;

					if (hasScale9Grid)
					{
						var scaledControlX1 = toScale9Position(c.controlX1 - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width,
							graphics.__owner.scaleX);
						var scaledControlY1 = toScale9Position(c.controlY1 - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height,
							graphics.__owner.scaleY);
						var scaledControlX2 = toScale9Position(c.controlX2 - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width,
							graphics.__owner.scaleX);
						var scaledControlY2 = toScale9Position(c.controlY2 - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height,
							graphics.__owner.scaleY);
						var scaledAnchorX = toScale9Position(c.anchorX - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width,
							graphics.__owner.scaleX);
						var scaledAnchorY = toScale9Position(c.anchorY - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height,
							graphics.__owner.scaleY);

						if ((fillScale9Bounds != null && bitmapFill != null) || (strokeScale9Bounds != null && bitmapStroke != null))
						{
							applyScale9GridUnscaledX(c.anchorX - offsetX);
							applyScale9GridUnscaledY(c.anchorY - offsetY);
							applyScale9GridScaledX(scaledAnchorX);
							applyScale9GridScaledY(scaledAnchorY);
						}

						context.bezierCurveTo(scaledControlX1, scaledControlY1, scaledControlX2, scaledControlY2, scaledAnchorX, scaledAnchorY);
					}
					else
					{
						context.bezierCurveTo(c.controlX1
							- offsetX, c.controlY1
							- offsetY, c.controlX2
							- offsetX, c.controlY2
							- offsetY, c.anchorX
							- offsetX,
							c.anchorY
							- offsetY);
					}

					positionX = c.anchorX;
					positionY = c.anchorY;
					openPathLength++;

				case CURVE_TO:
					var c = data.readCurveTo();
					if (!hasPath && !setStart)
					{
						context.moveTo(-offsetX, -offsetY);
					}
					hasPath = true;

					if (hasScale9Grid)
					{
						var scaledControlX = toScale9Position(c.controlX - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width,
							graphics.__owner.scaleX);
						var scaledControlY = toScale9Position(c.controlY - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height,
							graphics.__owner.scaleY);
						var scaledAnchorX = toScale9Position(c.anchorX - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width,
							graphics.__owner.scaleX);
						var scaledAnchorY = toScale9Position(c.anchorY - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height,
							graphics.__owner.scaleY);

						if ((fillScale9Bounds != null && bitmapFill != null) || (strokeScale9Bounds != null && bitmapStroke != null))
						{
							applyScale9GridUnscaledX(c.anchorX - offsetX);
							applyScale9GridUnscaledY(c.anchorY - offsetY);
							applyScale9GridScaledX(scaledAnchorX);
							applyScale9GridScaledY(scaledAnchorY);
						}

						context.quadraticCurveTo(scaledControlX, scaledControlY, scaledAnchorX, scaledAnchorY);
					}
					else
					{
						context.quadraticCurveTo(c.controlX - offsetX, c.controlY - offsetY, c.anchorX - offsetX, c.anchorY - offsetY);
					}

					positionX = c.anchorX;
					positionY = c.anchorY;
					openPathLength++;

				case DRAW_CIRCLE:
					var c = data.readDrawCircle();
					if (stroke) joinOpenPath(positionX, positionY);
					hasPath = true;
					drawCircle(c.x - offsetX, c.y - offsetY, c.radius, scale9Grid, bounds, graphics.__owner.scaleX, graphics.__owner.scaleY);

					// the right-most point of the circle, centered vertically
					positionX = c.x + c.radius;
					positionY = c.y;

					// treat the position after drawCircle() similarly to
					// when moveTo() is called: it's the start of a new shape!
					startOpenPath(positionX, positionY);
					startX = positionX;
					startY = positionY;
					setStart = true;

				case DRAW_ELLIPSE:
					var c = data.readDrawEllipse();
					if (stroke) joinOpenPath(positionX, positionY);
					hasPath = true;
					drawEllipse(c.x - offsetX, c.y - offsetY, c.width, c.height, scale9Grid, bounds, graphics.__owner.scaleX, graphics.__owner.scaleY);

					// the right-most point of the ellipse, centered vertically
					positionX = c.x + c.width;
					positionY = c.y + c.height / 2;

					// treat the position after drawEllipse() similarly to
					// when moveTo() is called: it's the start of a new shape!
					startOpenPath(positionX, positionY);
					startX = positionX;
					startY = positionY;
					setStart = true;

				case DRAW_ROUND_RECT:
					var c = data.readDrawRoundRect();
					if (stroke) joinOpenPath(positionX, positionY);
					hasPath = true;
					drawRoundRect(c.x - offsetX, c.y - offsetY, c.width, c.height, c.ellipseWidth, c.ellipseHeight, scale9Grid, bounds,
						graphics.__owner.scaleX, graphics.__owner.scaleY);

					// bottom-right corner of the rectangle, above the radius
					positionX = c.x + c.width;
					positionY = c.y + c.height - (c.ellipseHeight != null ? c.ellipseHeight : c.ellipseWidth);

					// treat the position after drawRoundRect() similarly to
					// when moveTo() is called: it's the start of a new shape!
					startOpenPath(positionX, positionY);
					startX = positionX;
					startY = positionY;
					setStart = true;

				case LINE_TO:
					var c = data.readLineTo();
					if (!hasPath && !setStart)
					{
						context.moveTo(-offsetX, -offsetY);
					}
					hasPath = true;

					if (hasScale9Grid)
					{
						var scaledX = toScale9Position(c.x - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width, graphics.__owner.scaleX);
						var scaledY = toScale9Position(c.y - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height, graphics.__owner.scaleY);

						if ((fillScale9Bounds != null && bitmapFill != null) || (strokeScale9Bounds != null && bitmapStroke != null))
						{
							applyScale9GridUnscaledX(c.x - offsetX);
							applyScale9GridUnscaledY(c.y - offsetY);
							applyScale9GridScaledX(scaledX);
							applyScale9GridScaledY(scaledY);
						}

						if (positionX != c.x || positionY != c.y)
						{
							context.lineTo(scaledX, scaledY);
						}
					}
					else
					{
						if (positionX != c.x || positionY != c.y)
						{
							// flash doesn't draw the line if the previous
							// position is equal to the new position
							context.lineTo(c.x - offsetX, c.y - offsetY);
						}
					}

					if (positionX != c.x || positionY != c.y) openPathLength++;
					positionX = c.x;
					positionY = c.y;

				case MOVE_TO:
					var c = data.readMoveTo();
					if (stroke) joinOpenPath(positionX, positionY);
					startOpenPath(c.x, c.y);

					if (hasScale9Grid)
					{
						var scaledX = toScale9Position(c.x - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width, graphics.__owner.scaleX);
						var scaledY = toScale9Position(c.y - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height, graphics.__owner.scaleY);

						if ((fillScale9Bounds != null && bitmapFill != null) || (strokeScale9Bounds != null && bitmapStroke != null))
						{
							applyScale9GridUnscaledX(c.x - offsetX);
							applyScale9GridUnscaledY(c.y - offsetY);
							applyScale9GridScaledX(scaledX);
							applyScale9GridScaledY(scaledY);
						}

						context.moveTo(scaledX, scaledY);
					}
					else
					{
						context.moveTo(c.x - offsetX, c.y - offsetY);
					}

					positionX = c.x;
					positionY = c.y;

					startX = positionX;
					startY = positionY;
					setStart = true;

				case MOVE_TO_INTERNAL:
					var c = data.readMoveToInternal();

					var moveX = c.moveX;
					var moveY = c.moveY;
					startOpenPath(moveX, moveY);
					if (hasScale9Grid)
					{
						var scaledX = toScale9Position(moveX - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width, graphics.__owner.scaleX);
						var scaledY = toScale9Position(moveY - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height, graphics.__owner.scaleY);

						if ((fillScale9Bounds != null && bitmapFill != null) || (strokeScale9Bounds != null && bitmapStroke != null))
						{
							applyScale9GridUnscaledX(moveX - offsetX);
							applyScale9GridUnscaledY(moveY - offsetY);
							applyScale9GridScaledX(scaledX);
							applyScale9GridScaledY(scaledY);
						}

						context.moveTo(scaledX, scaledY);
					}
					else
					{
						context.moveTo(moveX - offsetX, moveY - offsetY);
					}

					positionX = moveX;
					positionY = moveY;
					startX = c.fillX;
					startY = c.fillY;
					setStart = true;

				case LINE_STYLE:
					var c = data.readLineStyle();
					if (stroke && hasStroke)
					{
						joinOpenPath(positionX, positionY);
						closePath(true);
					}
					startOpenPath(positionX, positionY);

					if (hasScale9Grid)
					{
						var scaledX = toScale9Position(positionX - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width, graphics.__owner.scaleX);
						var scaledY = toScale9Position(positionY - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height, graphics.__owner.scaleY);
						context.moveTo(scaledX, scaledY);
					}
					else
					{
						context.moveTo(positionX - offsetX, positionY - offsetY);
					}

					if (c.thickness == null)
					{
						hasStroke = false;
					}
					else
					{
						hasStroke = true;

						setLineWidth(c.thickness, c.scaleMode);

						context.lineJoin = (c.joints == null ? "round" : Std.string(c.joints).toLowerCase());
						context.lineCap = (c.caps == null ? "round" : switch (c.caps)
						{
							case CapsStyle.NONE: "butt";
							// a line of one pixel has no round ends in Flash
							case CapsStyle.ROUND if (!hitTesting && strokeWidth <= graphics.__pixelRatio): "butt";
							default: Std.string(c.caps).toLowerCase();
						});

						context.miterLimit = c.miterLimit;

						if (c.alpha == 1)
						{
							context.strokeStyle = "#" + StringTools.hex(c.color & 0x00FFFFFF, 6);
						}
						else
						{
							r = (c.color & 0xFF0000) >>> 16;
							g = (c.color & 0x00FF00) >>> 8;
							b = (c.color & 0x0000FF);

							context.strokeStyle = "rgba(" + r + ", " + g + ", " + b + ", " + c.alpha + ")";
						}

						setSmoothing(true);
					}

					strokePattern = null;
					strokeFromOrigin = false;
					bitmapStroke = null;
					bitmapStrokeMatrix = null;

				case LINE_GRADIENT_STYLE:
					var c = data.readLineGradientStyle();
					if (stroke && hasStroke)
					{
						joinOpenPath(positionX, positionY);
						closePath(true);
					}
					startOpenPath(positionX, positionY);

					if (hasScale9Grid)
					{
						var scaledX = toScale9Position(positionX - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width, graphics.__owner.scaleX);
						var scaledY = toScale9Position(positionY - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height, graphics.__owner.scaleY);
						context.moveTo(scaledX, scaledY);
					}
					else
					{
						context.moveTo(positionX - offsetX, positionY - offsetY);
					}

					strokePattern = createGradientPattern(c.type, c.colors, c.alphas, c.ratios, c.matrix, c.spreadMethod, c.interpolationMethod,
						c.focalPointRatio, true);
					context.strokeStyle = strokePattern;

					setSmoothing(true);
					hasStroke = true;

					strokeFromOrigin = true;
					bitmapStroke = null;
					bitmapStrokeMatrix = null;

				case LINE_BITMAP_STYLE:
					var c = data.readLineBitmapStyle();
					if (stroke && hasStroke)
					{
						joinOpenPath(positionX, positionY);
						closePath(true);
					}
					startOpenPath(positionX, positionY);

					if (hasScale9Grid)
					{
						var scaledX = toScale9Position(positionX - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width, graphics.__owner.scaleX);
						var scaledY = toScale9Position(positionY - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height, graphics.__owner.scaleY);
						context.moveTo(scaledX, scaledY);
					}
					else
					{
						context.moveTo(positionX - offsetX, positionY - offsetY);
					}

					if (c.bitmap.readable)
					{
						strokePattern = createBitmapFill(c.bitmap, c.repeat, c.smooth);
						context.strokeStyle = strokePattern;
						strokeFromOrigin = !hasScale9Grid;
						bitmapStroke = c.bitmap;
						bitmapStrokeMatrix = copyMatrix(c.matrix, bitmapStrokeMatrixCopy);
					}
					else
					{
						// if it's hardware-only BitmapData, fall back to
						// drawing solid black because we have no software
						// pixels to work with
						context.strokeStyle = "#" + StringTools.hex(0, 6);
						strokePattern = null;
						strokeFromOrigin = false;
						bitmapStroke = null;
						bitmapStrokeMatrix = null;
					}

					if (strokeScale9Bounds != null)
					{
						strokeScale9Bounds.clear();
					}
					else if (hasScale9Grid && bitmapStroke != null)
					{
						strokeScale9Bounds = new Scale9GridBounds();
					}

					hasStroke = true;

				case LINE_SHADER_STYLE:
					var c = data.readLineShaderStyle();
					// only the commands of a stroke have this one
					joinOpenPath(positionX, positionY);
					closePath(true);
					startOpenPath(positionX, positionY);

					if (hasScale9Grid)
					{
						var scaledX = toScale9Position(positionX - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width, graphics.__owner.scaleX);
						var scaledY = toScale9Position(positionY - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height, graphics.__owner.scaleY);
						context.moveTo(scaledX, scaledY);
					}
					else
					{
						context.moveTo(positionX - offsetX, positionY - offsetY);
					}

					var shaderStroke = new ShaderStroke(graphics, c.shader, c.matrix);

					if (shaderStroke.bitmapData != null)
					{
						strokePattern = createBitmapFill(shaderStroke.bitmapData, shaderStroke.repeat, shaderStroke.smooth);
						var strokeMatrix = shaderStroke.matrix;
						strokePattern.setTransform(cast new DOMMatrix([
							strokeMatrix.a,
							strokeMatrix.b,
							strokeMatrix.c,
							strokeMatrix.d,
							strokeMatrix.tx,
							strokeMatrix.ty
						]));
						context.strokeStyle = strokePattern;
						strokeFromOrigin = false;
						bitmapStroke = null;
						bitmapStrokeMatrix = null;
					}

				case BEGIN_BITMAP_FILL:
					var c = data.readBeginBitmapFill();
					if (c.bitmap.readable)
					{
						context.fillStyle = c.repeat || hasScale9Grid || hitTesting ? createBitmapFill(c.bitmap, c.repeat,
							c.smooth) : createExtendedBitmapFill(c.bitmap, c.matrix, c.smooth, commands);
						bitmapFill = c.bitmap;
					}
					else
					{
						// if it's hardware-only BitmapData, fall back to
						// drawing solid black because we have no software
						// pixels to work with
						context.fillStyle = "#" + StringTools.hex(0, 6);
						bitmapFill = null;
					}

					bitmapRepeat = c.repeat;

					hasFill = true;

					if (fillScale9Bounds != null)
					{
						fillScale9Bounds.clear();
					}
					else if (hasScale9Grid && bitmapFill != null)
					{
						fillScale9Bounds = new Scale9GridBounds();
					}

					if (c.matrix != null)
					{
						pendingMatrix = copyMatrix(c.matrix, pendingMatrixCopy);
						inversePendingMatrix = pendingMatrix.clone();
						inversePendingMatrix.invert();
					}
					else
					{
						pendingMatrix = null;
						inversePendingMatrix = null;
					}

				case BEGIN_FILL:
					var c = data.readBeginFill();
					if (c.alpha < 0.005)
					{
						hasFill = false;
					}
					else
					{
						if (c.alpha == 1)
						{
							context.fillStyle = "#" + StringTools.hex(c.color & 0xFFFFFF, 6);
						}
						else
						{
							r = (c.color & 0xFF0000) >>> 16;
							g = (c.color & 0x00FF00) >>> 8;
							b = (c.color & 0x0000FF);

							context.fillStyle = "rgba(" + r + ", " + g + ", " + b + ", " + c.alpha + ")";
						}
						hasFill = true;

						setSmoothing(true);
					}

					bitmapFill = null;

					if (fillScale9Bounds != null)
					{
						fillScale9Bounds.clear();
					}

				case BEGIN_GRADIENT_FILL:
					var c = data.readBeginGradientFill();
					context.fillStyle = createGradientPattern(c.type, c.colors, c.alphas, c.ratios, c.matrix, c.spreadMethod, c.interpolationMethod,
						c.focalPointRatio);

					hasFill = true;
					bitmapFill = null;
					setSmoothing(true);

					if (fillScale9Bounds != null)
					{
						fillScale9Bounds.clear();
					}

				case BEGIN_SHADER_FILL:
					var c = data.readBeginShaderFill();
					var shaderBuffer = c.shaderBuffer;

					if (shaderBuffer.inputCount > 0)
					{
						bitmapFill = shaderBuffer.inputs[0];
						if (bitmapFill.readable)
						{
							context.fillStyle = createBitmapFill(bitmapFill, shaderBuffer.inputWrap[0] != CLAMP, shaderBuffer.inputFilter[0] != NEAREST);
						}
						else
						{
							// if it's hardware-only BitmapData, fall back to
							// drawing solid black because we have no software
							// pixels to work with
							context.fillStyle = "#" + StringTools.hex(0, 6);
						}
						hasFill = true;

						if (c.matrix != null)
						{
							pendingMatrix = copyMatrix(c.matrix, pendingMatrixCopy);
							inversePendingMatrix = pendingMatrix.clone();
							inversePendingMatrix.invert();
						}
						else
						{
							pendingMatrix = null;
							inversePendingMatrix = null;
						}
					}

					if (fillScale9Bounds != null)
					{
						fillScale9Bounds.clear();
					}

				case DRAW_QUADS:
					var c = data.readDrawQuads();
					var rects = c.rects;
					var indices = c.indices;
					var transforms = c.transforms;

					var hasIndices = (indices != null);
					var transformABCD = false, transformXY = false;

					var length = hasIndices ? indices.length : Math.floor(rects.length / 4);
					if (length == 0) return;

					if (transforms != null)
					{
						if (transforms.length >= length * 6)
						{
							transformABCD = true;
							transformXY = true;
						}
						else if (transforms.length >= length * 4)
						{
							transformABCD = true;
						}
						else if (transforms.length >= length * 2)
						{
							transformXY = true;
						}
					}

					var tileRect = Rectangle.__pool.get();
					var tileTransform = Matrix.__pool.get();

					var transform = graphics.__renderTransform;
					// var roundPixels = renderer.__roundPixels;
					var alpha = CanvasGraphics.worldAlpha;

					var ri:Int;
					var ti:Int;

					context.save(); // TODO: Restore transform without save/restore

					for (i in 0...length)
					{
						ri = (hasIndices ? (indices[i] * 4) : i * 4);
						if (ri < 0) continue;

						if (hasScale9Grid)
						{
							var tileX = rects[ri];
							var tileY = rects[ri + 1];
							var tileWidth = rects[ri + 2];
							var tileHeight = rects[ri + 3];
							var scaledLeft = offsetX
								+ toScale9Position(tileX - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width, graphics.__owner.scaleX);
							var scaledTop = offsetY
								+ toScale9Position(tileY - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height, graphics.__owner.scaleY);
							var scaledRight = offsetX
								+ toScale9Position(tileX + tileWidth - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width,
									graphics.__owner.scaleX);
							var scaledBottom = offsetY
								+ toScale9Position(tileY + tileHeight - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height,
									graphics.__owner.scaleY);

							var scaledWidth = scaledRight - scaledLeft;
							var scaledHeight = scaledBottom - scaledTop;
							tileRect.setTo(scaledLeft, scaledTop, scaledWidth, scaledHeight);
						}
						else
						{
							tileRect.setTo(rects[ri], rects[ri + 1], rects[ri + 2], rects[ri + 3]);
						}

						if (tileRect.width <= 0 || tileRect.height <= 0)
						{
							continue;
						}

						if (transformABCD && transformXY)
						{
							ti = i * 6;
							tileTransform.setTo(transforms[ti], transforms[ti + 1], transforms[ti + 2], transforms[ti + 3], transforms[ti + 4],
								transforms[ti + 5]);
						}
						else if (transformABCD)
						{
							ti = i * 4;
							tileTransform.setTo(transforms[ti], transforms[ti + 1], transforms[ti + 2], transforms[ti + 3], tileRect.x, tileRect.y);
						}
						else if (transformXY)
						{
							ti = i * 2;
							tileTransform.tx = transforms[ti];
							tileTransform.ty = transforms[ti + 1];
						}
						else
						{
							tileTransform.tx = tileRect.x;
							tileTransform.ty = tileRect.y;
						}

						tileTransform.tx += positionX - offsetX;
						tileTransform.ty += positionY - offsetY;
						tileTransform.concat(transform);

						// if (roundPixels) {

						// 	tileTransform.tx = Math.round (tileTransform.tx);
						// 	tileTransform.ty = Math.round (tileTransform.ty);

						// }

						context.setTransform(tileTransform.a, tileTransform.b, tileTransform.c, tileTransform.d, tileTransform.tx, tileTransform.ty);

						if (bitmapFill != null && bitmapFill.readable)
						{
							context.drawImage(bitmapFill.image.src, tileRect.x, tileRect.y, tileRect.width, tileRect.height, 0, 0, tileRect.width,
								tileRect.height);
						}
						else
						{
							context.fillRect(0, 0, tileRect.width, tileRect.height);
						}
					}

					Rectangle.__pool.release(tileRect);
					Matrix.__pool.release(tileTransform);

					context.restore();

				case DRAW_TRIANGLES:
					var c = data.readDrawTriangles();
					var v = c.vertices;
					var ind = c.indices;
					var uvt = c.uvtData;
					var pattern:CanvasElement = null;
					var colorFill = bitmapFill == null;

					if (!hasFill || (colorFill && uvt != null))
					{
						continue;
					}

					if (!colorFill && uvt != null)
					{
						var skipT = uvt.length != v.length;
						var normalizedUVT = normalizeUVT(uvt, skipT);
						var maxUVT = normalizedUVT.max;
						uvt = normalizedUVT.uvt;

						if (maxUVT > 1)
						{
							pattern = createTempPatternCanvas(bitmapFill, bitmapRepeat, Std.int(bounds.width), Std.int(bounds.height));
						}
						else
						{
							pattern = createTempPatternCanvas(bitmapFill, bitmapRepeat, bitmapFill.width, bitmapFill.height);
						}
					}

					var i = 0;
					var l = ind.length;

					var a_:Int, b_:Int, c_:Int;
					var iax:Int, iay:Int, ibx:Int, iby:Int, icx:Int, icy:Int;
					var x1:Float, y1:Float, x2:Float, y2:Float, x3:Float, y3:Float;
					var uvx1:Float, uvy1:Float, uvx2:Float, uvy2:Float, uvx3:Float, uvy3:Float;
					var denom:Float;
					var t1:Float, t2:Float, t3:Float, t4:Float;
					var dx:Float, dy:Float;

					while (i < l)
					{
						a_ = i;
						b_ = i + 1;
						c_ = i + 2;

						iax = ind[a_] * 2;
						iay = ind[a_] * 2 + 1;
						ibx = ind[b_] * 2;
						iby = ind[b_] * 2 + 1;
						icx = ind[c_] * 2;
						icy = ind[c_] * 2 + 1;

						if (hasScale9Grid)
						{
							var scaledX1 = toScale9Position(v[iax] - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width, graphics.__owner.scaleX);
							var scaledY1 = toScale9Position(v[iay] - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height,
								graphics.__owner.scaleY);
							var scaledX2 = toScale9Position(v[ibx] - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width, graphics.__owner.scaleX);
							var scaledY2 = toScale9Position(v[iby] - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height,
								graphics.__owner.scaleY);
							var scaledX3 = toScale9Position(v[icx] - offsetX, scale9Grid.x - offsetX, scale9Grid.width, bounds.width, graphics.__owner.scaleX);
							var scaledY3 = toScale9Position(v[icy] - offsetY, scale9Grid.y - offsetY, scale9Grid.height, bounds.height,
								graphics.__owner.scaleY);

							if ((fillScale9Bounds != null && bitmapFill != null) || (strokeScale9Bounds != null && bitmapStroke != null))
							{
								applyScale9GridUnscaledX(v[iax] - offsetX);
								applyScale9GridUnscaledY(v[iay] - offsetY);
								applyScale9GridUnscaledX(v[ibx] - offsetX);
								applyScale9GridUnscaledY(v[iby] - offsetY);
								applyScale9GridUnscaledX(v[icx] - offsetX);
								applyScale9GridUnscaledY(v[icy] - offsetY);
								applyScale9GridScaledX(scaledX1);
								applyScale9GridScaledY(scaledY1);
								applyScale9GridScaledX(scaledX2);
								applyScale9GridScaledY(scaledY2);
								applyScale9GridScaledX(scaledX3);
								applyScale9GridScaledY(scaledY3);
							}

							x1 = scaledX1;
							y1 = scaledY1;
							x2 = scaledX2;
							y2 = scaledY2;
							x3 = scaledX3;
							y3 = scaledY3;
						}
						else
						{
							x1 = v[iax] - offsetX;
							y1 = v[iay] - offsetY;
							x2 = v[ibx] - offsetX;
							y2 = v[iby] - offsetY;
							x3 = v[icx] - offsetX;
							y3 = v[icy] - offsetY;
						}

						switch (c.culling)
						{
							case POSITIVE:
								if (!isCCW(x1, y1, x2, y2, x3, y3))
								{
									i += 3;
									continue;
								}

							case NEGATIVE:
								if (isCCW(x1, y1, x2, y2, x3, y3))
								{
									i += 3;
									continue;
								}

							default:
						}

						if (colorFill || uvt == null)
						{
							context.beginPath();
							context.moveTo(x1, y1);
							context.lineTo(x2, y2);
							context.lineTo(x3, y3);
							context.closePath();

							var inverseTranslateX = 0.0;
							var inverseTranslateY = 0.0;
							var inverseScaleX = 1.0;
							var inverseScaleY = 1.0;
							if (!hitTesting && hasScale9Grid && fillScale9Bounds != null && bitmapFill != null)
							{
								var scaleX = fillScale9Bounds.getScaleX();
								var scaleY = fillScale9Bounds.getScaleY();

								if (scaleX > 0.0 && scaleY > 0.0)
								{
									context.scale(scaleX, scaleY);
									inverseScaleX = 1.0 / scaleX;
									inverseScaleY = 1.0 / scaleY;

									var remX = fillScale9Bounds.unscaledMinX % bitmapFill.width;
									var remY = fillScale9Bounds.unscaledMinY % bitmapFill.height;

									var adjustedRemX = (fillScale9Bounds.scale9MinX % (bitmapFill.width * scaleX)) / scaleX;
									var adjustedRemY = (fillScale9Bounds.scale9MinY % (bitmapFill.height * scaleY)) / scaleY;

									var translateX = adjustedRemX - remX;
									var translateY = adjustedRemY - remY;
									context.translate(translateX, translateY);
									inverseTranslateX = -translateX;
									inverseTranslateY = -translateY;
								}
							}

							if (!hitTesting) context.fill(windingRule);

							if (!hitTesting && hasScale9Grid && fillScale9Bounds != null && bitmapFill != null)
							{
								context.translate(inverseTranslateX, inverseTranslateY);
								context.scale(inverseScaleX, inverseScaleY);
							}

							i += 3;
							continue;
						}

						uvx1 = uvt[iax] * pattern.width;
						uvx2 = uvt[ibx] * pattern.width;
						uvx3 = uvt[icx] * pattern.width;
						uvy1 = uvt[iay] * pattern.height;
						uvy2 = uvt[iby] * pattern.height;
						uvy3 = uvt[icy] * pattern.height;

						denom = uvx1 * (uvy3 - uvy2) - uvx2 * uvy3 + uvx3 * uvy2 + (uvx2 - uvx3) * uvy1;

						if (denom == 0)
						{
							i += 3;
							context.restore();
							continue;
						}

						context.save();
						context.beginPath();
						context.moveTo(x1, y1);
						context.lineTo(x2, y2);
						context.lineTo(x3, y3);
						context.closePath();
						context.clip();

						t1 = -(uvy1 * (x3 - x2) - uvy2 * x3 + uvy3 * x2 + (uvy2 - uvy3) * x1) / denom;
						t2 = (uvy2 * y3 + uvy1 * (y2 - y3) - uvy3 * y2 + (uvy3 - uvy2) * y1) / denom;
						t3 = (uvx1 * (x3 - x2) - uvx2 * x3 + uvx3 * x2 + (uvx2 - uvx3) * x1) / denom;
						t4 = -(uvx2 * y3 + uvx1 * (y2 - y3) - uvx3 * y2 + (uvx3 - uvx2) * y1) / denom;
						dx = (uvx1 * (uvy3 * x2 - uvy2 * x3) + uvy1 * (uvx2 * x3 - uvx3 * x2) + (uvx3 * uvy2 - uvx2 * uvy3) * x1) / denom;
						dy = (uvx1 * (uvy3 * y2 - uvy2 * y3) + uvy1 * (uvx2 * y3 - uvx3 * y2) + (uvx3 * uvy2 - uvx2 * uvy3) * y1) / denom;

						context.transform(t1, t2, t3, t4, dx, dy);
						context.drawImage(pattern, 0, 0, pattern.width, pattern.height);
						context.restore();

						i += 3;
					}

				case DRAW_RECT:
					var c = data.readDrawRect();
					if (stroke) joinOpenPath(positionX, positionY);
					optimizationUsed = false;

					if (bitmapFill != null && bitmapFill.readable && !hitTesting && !hasScale9Grid)
					{
						st = 0;
						sr = 0;
						sb = 0;
						sl = 0;

						canOptimizeMatrix = true;

						if (pendingMatrix != null)
						{
							if (pendingMatrix.b != 0 || pendingMatrix.c != 0)
							{
								canOptimizeMatrix = false;
							}
							else
							{
								if (stl == null) stl = Point.__pool.get();
								if (sbr == null) sbr = Point.__pool.get();

								stl.setTo(c.x, c.y);
								inversePendingMatrix.__transformPoint(stl);

								sbr.setTo(c.x + c.width, c.y + c.height);
								inversePendingMatrix.__transformPoint(sbr);

								st = stl.y;
								sl = stl.x;
								sb = sbr.y;
								sr = sbr.x;
							}
						}
						else
						{
							st = c.y;
							sl = c.x;
							sb = c.y + c.height;
							sr = c.x + c.width;
						}

						if (canOptimizeMatrix && st >= 0 && sl >= 0 && sr <= bitmapFill.width && sb <= bitmapFill.height)
						{
							optimizationUsed = true;
							if (!hitTesting)
							{
								context.drawImage(bitmapFill.image.src, sl, st, sr - sl, sb - st, c.x - offsetX, c.y - offsetY, c.width, c.height);
							}
						}
					}

					if (!optimizationUsed)
					{
						hasPath = true;
						drawRect(c.x - offsetX, c.y - offsetY, c.width, c.height, scale9Grid, bounds, graphics.__owner.scaleX, graphics.__owner.scaleY);
					}

					// top-left corner of the rectangle
					positionX = c.x;
					positionY = c.y;

					// treat the position after drawRect() similarly to
					// when moveTo() is called: it's the start of a new shape!
					startOpenPath(positionX, positionY);
					startX = positionX;
					startY = positionY;
					setStart = true;

				case WINDING_EVEN_ODD:
					windingRule = CanvasWindingRule.EVENODD;

				case WINDING_NON_ZERO:
					windingRule = CanvasWindingRule.NONZERO;

				default:
					data.skip(type);
			}
		}

		if (stl != null) Point.__pool.release(stl);
		if (sbr != null) Point.__pool.release(sbr);

		data.destroy();

		if (hasPath)
		{
			if (stroke && hasStroke)
			{
				if ((hasFill || bitmapFill != null) && (positionX != startX || positionY != startY))
				{
					context.lineTo(startX - offsetX, startY - offsetY);
					openPathLength++;
					joinOpenPath(startX, startY);
				}
				else
				{
					joinOpenPath(positionX, positionY);
				}

				if (!hitTesting
					&& strokePattern != null
					&& (bitmapStrokeMatrix != null || (hasScale9Grid && strokeScale9Bounds != null && bitmapStroke != null)))
				{
					var matrix = Matrix.__pool.get();
					if (bitmapStrokeMatrix != null)
					{
						matrix.copyFrom(bitmapStrokeMatrix);
					}
					else
					{
						matrix.identity();
					}
					if (hasScale9Grid && strokeScale9Bounds != null && bitmapStroke != null)
					{
						var scaleX = strokeScale9Bounds.getScaleX();
						var scaleY = strokeScale9Bounds.getScaleY();
						if (scaleX > 0.0 && scaleY > 0.0)
						{
							matrix.scale(scaleX, scaleY);
						}
					}

					var strokePatternMatrix = new DOMMatrix([matrix.a, matrix.b, matrix.c, matrix.d, matrix.tx, matrix.ty]);
					strokePattern.setTransform(cast strokePatternMatrix);

					Matrix.__pool.release(matrix);
				}

				if (!hitTesting) drawStroke();
			}

			if (!stroke)
			{
				if (hasFill || bitmapFill != null)
				{
					context.translate(-bounds.x, -bounds.y);

					var inverseTranslateX = 0.0;
					var inverseTranslateY = 0.0;
					var inverseScaleX = 1.0;
					var inverseScaleY = 1.0;
					if (!hitTesting && hasScale9Grid && fillScale9Bounds != null && bitmapFill != null)
					{
						var scaleX = fillScale9Bounds.getScaleX();
						var scaleY = fillScale9Bounds.getScaleY();

						if (scaleX > 0.0 && scaleY > 0.0)
						{
							context.scale(scaleX, scaleY);
							inverseScaleX = 1.0 / scaleX;
							inverseScaleY = 1.0 / scaleY;

							// the scale9 bounds start at the bounds of the graphics, and the bitmap at 0, 0
							var remX = (fillScale9Bounds.unscaledMinX + bounds.x) % bitmapFill.width;
							var remY = (fillScale9Bounds.unscaledMinY + bounds.y) % bitmapFill.height;

							var adjustedRemX = ((fillScale9Bounds.scale9MinX + bounds.x) % (bitmapFill.width * scaleX)) / scaleX;
							var adjustedRemY = ((fillScale9Bounds.scale9MinY + bounds.y) % (bitmapFill.height * scaleY)) / scaleY;

							var translateX = adjustedRemX - remX;
							var translateY = adjustedRemY - remY;
							context.translate(translateX, translateY);
							inverseTranslateX = -translateX;
							inverseTranslateY = -translateY;
						}
					}

					if (pendingMatrix != null)
					{
						context.transform(pendingMatrix.a, pendingMatrix.b, pendingMatrix.c, pendingMatrix.d, pendingMatrix.tx, pendingMatrix.ty);
						if (!hitTesting) fillPath();
						context.transform(inversePendingMatrix.a, inversePendingMatrix.b, inversePendingMatrix.c, inversePendingMatrix.d,
							inversePendingMatrix.tx, inversePendingMatrix.ty);
					}
					else
					{
						if (!hitTesting) fillPath();
					}

					if (!hitTesting && hasScale9Grid && fillScale9Bounds != null && bitmapFill != null)
					{
						context.translate(inverseTranslateX, inverseTranslateY);
						context.scale(inverseScaleX, inverseScaleY);
					}

					context.translate(bounds.x, bounds.y);
					context.closePath();
				}
			}
		}

		commands.clear();
		// we may need to restore these positions if playCommands() gets called
		// again for the same buffer.
		commands.moveToInternal(positionX, positionY, startX, startY);
		#end
	}

	public static function render(graphics:Graphics, renderer:CanvasRenderer):Void
	{
		#if (js && html5)
		CanvasGraphics.graphics = graphics;
		CanvasGraphics.allowSmoothing = renderer.__allowSmoothing;
		CanvasGraphics.worldAlpha = renderer.__getAlpha(graphics.__owner.__worldAlpha);

		#if (openfl_disable_hdpi || openfl_disable_hdpi_graphics)
		var pixelRatio = 1;
		#else
		var pixelRatio = renderer.__pixelRatio;
		#end

		graphics.__update(renderer.__worldTransform, pixelRatio, renderer.__inDraw);

		if (!graphics.__softwareDirty || graphics.__managed)
		{
			CanvasGraphics.graphics = null;
			return;
		}

		var scale9Grid:Rectangle = graphics.__owner.__scale9Grid;
		#if (openfl_legacy_scale9grid && !canvas)
		var hasScale9Grid:Bool = false;
		#else
		// no scale9Grid for masks
		// no scale9Grid for rotation 0.02 degrees or higher (less than 0.02 is allowed in flash)
		var hasScale9Grid = scale9Grid != null && !graphics.__owner.__isMask && graphics.__owner.__isUpright();
		#end
		if (hasScale9Grid)
		{
			graphics.__bitmapScaleX = Math.abs(graphics.__owner.scaleX);
			graphics.__bitmapScaleY = Math.abs(graphics.__owner.scaleY);
		}
		else
		{
			graphics.__bitmapScaleX = 1;
			graphics.__bitmapScaleY = 1;
		}

		hitTesting = false;

		bounds = graphics.__renderBounds;

		var width = graphics.__width;
		var height = graphics.__height;

		if (!graphics.__visible || graphics.__commands.length == 0 || bounds == null || width < 1 || height < 1)
		{
			graphics.__canvas = null;
			graphics.__context = null;
			graphics.__disposeBitmap();
		}
		else
		{
			if (graphics.__canvas == null)
			{
				graphics.__canvas = cast Browser.document.createElement("canvas");
				graphics.__context = graphics.__canvas.getContext("2d");
			}

			context = graphics.__context;
			var transform = graphics.__renderTransform;
			var canvas = graphics.__canvas;

			var scale = renderer.__pixelRatio;
			var scaledWidth = Std.int(width * scale);
			var scaledHeight = Std.int(height * scale);

			renderer.__setBlendModeContext(context, NORMAL);

			if (renderer.__isDOM)
			{
				if (canvas.width == scaledWidth && canvas.height == scaledHeight)
				{
					context.clearRect(0, 0, scaledWidth, scaledHeight);
				}
				else
				{
					canvas.width = scaledWidth;
					canvas.height = scaledHeight;
					canvas.style.width = width + "px";
					canvas.style.height = height + "px";
				}

				var transform = graphics.__renderTransform;
				context.setTransform(transform.a * scale, transform.b * scale, transform.c * scale, transform.d * scale, transform.tx * scale,
					transform.ty * scale);
			}
			else
			{
				if (canvas.width == scaledWidth && canvas.height == scaledHeight)
				{
					context.closePath();
					context.setTransform(1, 0, 0, 1, 0, 0);
					context.clearRect(0, 0, scaledWidth, scaledHeight);
				}
				else
				{
					canvas.width = width;
					canvas.height = height;
				}

				context.setTransform(transform.a, transform.b, transform.c, transform.d, transform.tx, transform.ty);
			}

			var commands = GraphicsTint.getCommands(graphics);
			if (graphics.__tint != null) worldAlpha = 1;
			joinedFills = graphics.__joinedFills;

			fillCommands.clear();
			strokeCommands.clear();

			hasFill = false;
			hasStroke = false;
			bitmapFill = null;
			bitmapRepeat = false;
			strokeFromOrigin = false;
			strokeStretched = false;
			StrokeSnapping.reset();

			var hasLineStyle = false;
			var initStrokeX:Null<Float> = null;
			var initStrokeY:Null<Float> = null;
			var initMoveX = 0.0;
			var initMoveY = 0.0;
			var penX = 0.0;
			var penY = 0.0;
			var isBitmapFill = false;

			windingRule = CanvasWindingRule.EVENODD;

			var data = renderOrHitTestReader;
			data.reset();
			data.buffer = commands;

			for (type in commands.types)
			{
				switch (type)
				{
					case CUBIC_CURVE_TO:
						var c = data.readCubicCurveTo();
						fillCommands.cubicCurveTo(c.controlX1, c.controlY1, c.controlX2, c.controlY2, c.anchorX, c.anchorY);
						penX = c.anchorX;
						penY = c.anchorY;

						if (hasLineStyle)
						{
							strokeCommands.cubicCurveTo(c.controlX1, c.controlY1, c.controlX2, c.controlY2, c.anchorX, c.anchorY);
						}
						else
						{
							initStrokeX = c.anchorX;
							initStrokeY = c.anchorY;
						}

					case CURVE_TO:
						var c = data.readCurveTo();
						fillCommands.curveTo(c.controlX, c.controlY, c.anchorX, c.anchorY);
						penX = c.anchorX;
						penY = c.anchorY;

						if (hasLineStyle)
						{
							strokeCommands.curveTo(c.controlX, c.controlY, c.anchorX, c.anchorY);
						}
						else
						{
							initStrokeX = c.anchorX;
							initStrokeY = c.anchorY;
						}

					case LINE_TO:
						var c = data.readLineTo();
						fillCommands.lineTo(c.x, c.y);
						penX = c.x;
						penY = c.y;

						if (hasLineStyle)
						{
							strokeCommands.lineTo(c.x, c.y);
						}
						else
						{
							initStrokeX = c.x;
							initStrokeY = c.y;
						}

					case MOVE_TO:
						var c = data.readMoveTo();
						fillCommands.moveTo(c.x, c.y);
						penX = c.x;
						penY = c.y;

						if (hasLineStyle)
						{
							strokeCommands.moveTo(c.x, c.y);
						}
						else
						{
							initStrokeX = c.x;
							initStrokeY = c.y;
						}
						initMoveX = c.x;
						initMoveY = c.y;

					case END_FILL:
						data.readEndFill();
						endFill();
						endStroke();
						hasFill = false;
						bitmapFill = null;
						initStrokeX = null;
						initStrokeY = null;

					case LINE_GRADIENT_STYLE:
						var c = data.readLineGradientStyle();

						if (!hasLineStyle && initStrokeX != null && initStrokeY != null)
						{
							// the stroke commands won't be populated yet because
							// there was no line style until now. we need the
							// current position, and the previous moveTo()
							// position because, if there was a fill, we may
							// need to automatically extend the stroke to the
							// start of that fill.
							strokeCommands.moveToInternal(initStrokeX, initStrokeY, initMoveX, initMoveY);
							initStrokeX = null;
							initStrokeY = null;
						}

						hasLineStyle = true;
						strokeCommands.lineGradientStyle(c.type, c.colors, c.alphas, c.ratios, c.matrix, c.spreadMethod, c.interpolationMethod,
							c.focalPointRatio);

					case LINE_BITMAP_STYLE:
						var c = data.readLineBitmapStyle();

						if (!hasLineStyle && initStrokeX != null && initStrokeY != null)
						{
							// the stroke commands won't be populated yet because
							// there was no line style until now. we need the
							// current position, and the previous moveTo()
							// position because, if there was a fill, we may
							// need to automatically extend the stroke to the
							// start of that fill.
							strokeCommands.moveToInternal(initStrokeX, initStrokeY, initMoveX, initMoveY);
							initStrokeX = null;
							initStrokeY = null;
						}

						hasLineStyle = true;
						strokeCommands.lineBitmapStyle(c.bitmap, c.matrix, c.repeat, c.smooth);

					case LINE_SHADER_STYLE:
						var c = data.readLineShaderStyle();

						// as in Flash, there is a line to draw only after lineStyle(), so that hasLineStyle stays as it is
						strokeCommands.lineShaderStyle(c.shader, c.matrix);

					case LINE_STYLE:
						var c = data.readLineStyle();

						if (!hasLineStyle && c.thickness != null)
						{
							if (initStrokeX != null && initStrokeY != null)
							{
								// the stroke commands won't be populated yet because
								// there was no line style until now. we need the
								// current position, and the previous moveTo()
								// position because, if there was a fill, we may
								// need to automatically extend the stroke to the
								// start of that fill.
								strokeCommands.moveToInternal(initStrokeX, initStrokeY, initMoveX, initMoveY);
								initStrokeX = null;
								initStrokeY = null;
							}
						}

						hasLineStyle = c.thickness != null;
						strokeCommands.lineStyle(c.thickness, c.color, c.alpha, c.pixelHinting, c.scaleMode, c.caps, c.joints, c.miterLimit);

					case BEGIN_BITMAP_FILL, BEGIN_FILL, BEGIN_GRADIENT_FILL, BEGIN_SHADER_FILL:
						endFill();
						endStroke();
						isBitmapFill = type == BEGIN_BITMAP_FILL;

						if (type == BEGIN_BITMAP_FILL)
						{
							var c = data.readBeginBitmapFill();
							fillCommands.beginBitmapFill(c.bitmap, c.matrix, c.repeat, c.smooth);
							strokeCommands.beginBitmapFill(c.bitmap, c.matrix, c.repeat, c.smooth);
						}
						else if (type == BEGIN_GRADIENT_FILL)
						{
							var c = data.readBeginGradientFill();
							fillCommands.beginGradientFill(c.type, c.colors, c.alphas, c.ratios, c.matrix, c.spreadMethod, c.interpolationMethod,
								c.focalPointRatio);
							strokeCommands.beginGradientFill(c.type, c.colors, c.alphas, c.ratios, c.matrix, c.spreadMethod, c.interpolationMethod,
								c.focalPointRatio);
						}
						else if (type == BEGIN_SHADER_FILL)
						{
							var c = data.readBeginShaderFill();
							fillCommands.beginShaderFill(c.shaderBuffer, c.matrix);
							strokeCommands.beginShaderFill(c.shaderBuffer, c.matrix);
						}
						else
						{
							var c = data.readBeginFill();
							fillCommands.beginFill(c.color, c.alpha);
							strokeCommands.beginFill(c.color, c.alpha);
						}

					case DRAW_CIRCLE:
						var c = data.readDrawCircle();
						fillCommands.drawCircle(c.x, c.y, c.radius);

						if (hasLineStyle)
						{
							strokeCommands.drawCircle(c.x, c.y, c.radius);
						}

						// the right-most point of the circle, centered vertically
						initMoveX = c.x + c.radius;
						initMoveY = c.y;

					case DRAW_ELLIPSE:
						var c = data.readDrawEllipse();
						fillCommands.drawEllipse(c.x, c.y, c.width, c.height);

						if (hasLineStyle)
						{
							strokeCommands.drawEllipse(c.x, c.y, c.width, c.height);
						}

						// the right-most point of the ellipse, centered vertically
						initMoveX = c.x + c.width;
						initMoveY = c.y + c.height / 2;

					case DRAW_RECT:
						var c = data.readDrawRect();
						fillCommands.drawRect(c.x, c.y, c.width, c.height);

						if (hasLineStyle)
						{
							strokeCommands.drawRect(c.x, c.y, c.width, c.height);
						}

						// top-left corner of the rectangle
						initMoveX = c.x;
						initMoveY = c.y;

					case DRAW_ROUND_RECT:
						var c = data.readDrawRoundRect();
						fillCommands.drawRoundRect(c.x, c.y, c.width, c.height, c.ellipseWidth, c.ellipseHeight);

						if (hasLineStyle)
						{
							strokeCommands.drawRoundRect(c.x, c.y, c.width, c.height, c.ellipseWidth, c.ellipseHeight);
						}

						// bottom-right corner of the rectangle, above the radius
						initMoveX = c.x + c.width;
						initMoveY = c.y + c.height - (c.ellipseHeight != null ? c.ellipseHeight : c.ellipseWidth);

					case DRAW_QUADS:
						var c = data.readDrawQuads();
						fillCommands.drawQuads(c.rects, c.indices, c.transforms);

					case DRAW_TRIANGLES:
						var c = data.readDrawTriangles();
						fillCommands.drawTriangles(c.vertices, c.indices, c.uvtData, c.culling);

						// as in Flash, nothing is drawn for a color with uvtData
						if (hasLineStyle && (c.uvtData == null || isBitmapFill))
						{
							strokeCommands.drawTriangleLines(c.vertices, c.indices, c.culling, penX, penY);
						}

					case DRAW_GLYPHS:
						var c = data.readDrawGlyphs();
						c.drawing.renderCanvas(context, -bounds.x, -bounds.y);

					case OVERRIDE_BLEND_MODE:
						var c = data.readOverrideBlendMode();
						renderer.__setBlendModeContext(context, c.blendMode);

					case WINDING_EVEN_ODD:
						data.readWindingEvenOdd();
						fillCommands.windingEvenOdd();
						windingRule = CanvasWindingRule.EVENODD;

					case WINDING_NON_ZERO:
						data.readWindingNonZero();
						fillCommands.windingNonZero();
						windingRule = CanvasWindingRule.NONZERO;

					default:
						data.skip(type);
				}
			}

			if (fillCommands.length > 0)
			{
				endFill();
			}

			if (strokeCommands.length > 0)
			{
				endStroke();
			}

			data.destroy();
			GraphicsTint.release();

			if (graphics.__bitmap == null)
			{
				graphics.__bitmap = BitmapData.fromCanvas(graphics.__canvas);
			}
			else if (graphics.__bitmap.width != graphics.__canvas.width || graphics.__bitmap.height != graphics.__canvas.height)
			{
				graphics.__disposeBitmap();
				graphics.__bitmap = BitmapData.fromCanvas(graphics.__canvas);
			}
			else
			{
				// optimization: if the size of the canvas hasn't changed,
				// we can re-use the same BitmapData.
				graphics.__bitmap.image.version++;
			}
		}

		fillCommands.clear();
		strokeCommands.clear();

		graphics.__softwareDirty = false;
		graphics.__dirty = false;
		CanvasGraphics.graphics = null;
		#end
	}

	public static function renderMask(graphics:Graphics, renderer:CanvasRenderer):Void
	{
		#if (js && html5)
		// TODO: Move to normal render method, browsers appear to support more than
		// one path in clipping now

		if (graphics.__commands.length != 0)
		{
			context = cast renderer.context;

			var positionX = 0.0;
			var positionY = 0.0;

			var offsetX = 0;
			var offsetY = 0;

			var data = renderOrHitTestReader;
			data.reset();
			data.buffer = graphics.__commands;

			for (type in graphics.__commands.types)
			{
				switch (type)
				{
					case CUBIC_CURVE_TO:
						var c = data.readCubicCurveTo();
						context.bezierCurveTo(c.controlX1
							- offsetX, c.controlY1
							- offsetY, c.controlX2
							- offsetX, c.controlY2
							- offsetY, c.anchorX
							- offsetX,
							c.anchorY
							- offsetY);
						positionX = c.anchorX;
						positionY = c.anchorY;

					case CURVE_TO:
						var c = data.readCurveTo();
						context.quadraticCurveTo(c.controlX - offsetX, c.controlY - offsetY, c.anchorX - offsetX, c.anchorY - offsetY);
						positionX = c.anchorX;
						positionY = c.anchorY;

					case DRAW_CIRCLE:
						var c = data.readDrawCircle();
						context.arc(c.x - offsetX, c.y - offsetY, c.radius, 0, Math.PI * 2, true);

						// the right-most point of the circle, centered vertically
						positionX = c.x + c.radius;
						positionY = c.y;

					case DRAW_ELLIPSE:
						var c = data.readDrawEllipse();
						drawEllipse(c.x - offsetX, c.y - offsetY, c.width, c.height);

						// the right-most point of the ellipse, centered vertically
						positionX = c.x + c.width;
						positionY = c.y + c.height / 2;

					case DRAW_RECT:
						var c = data.readDrawRect();
						drawRect(c.x - offsetX, c.y - offsetY, c.width, c.height);

						// top-left corner of the rectangle
						positionX = c.x;
						positionY = c.y;

					case DRAW_ROUND_RECT:
						var c = data.readDrawRoundRect();
						drawRoundRect(c.x - offsetX, c.y - offsetY, c.width, c.height, c.ellipseWidth, c.ellipseHeight);

						// bottom-right corner of the rectangle, above the radius
						positionX = c.x + c.width;
						positionY = c.y + c.height - (c.ellipseHeight != null ? c.ellipseHeight : c.ellipseWidth);

					case LINE_TO:
						var c = data.readLineTo();
						context.lineTo(c.x - offsetX, c.y - offsetY);
						positionX = c.x;
						positionY = c.y;

					case MOVE_TO:
						var c = data.readMoveTo();
						context.moveTo(c.x - offsetX, c.y - offsetY);
						positionX = c.x;
						positionY = c.y;

					default:
						data.skip(type);
				}
			}

			data.destroy();
		}
		#end
	}

	private static function setSmoothing(smooth:Bool):Void
	{
		#if (js && html5)
		if (!allowSmoothing)
		{
			smooth = false;
		}

		if (context.imageSmoothingEnabled != smooth)
		{
			context.imageSmoothingEnabled = smooth;
		}
		#end
	}
}

private typedef NormalizedUVT =
{
	max:Float,
	uvt:Vector<Float>
}

private class Scale9GridBounds
{
	public var scale9MinX(default, null):Null<Float> = null;
	public var scale9MinY(default, null):Null<Float> = null;

	private var scale9MaxX:Null<Float> = null;
	private var scale9MaxY:Null<Float> = null;

	public var unscaledMinX(default, null):Null<Float> = null;
	public var unscaledMinY(default, null):Null<Float> = null;

	private var unscaledMaxX:Null<Float> = null;
	private var unscaledMaxY:Null<Float> = null;

	public function new() {}

	public function getScaleX():Float
	{
		if (scale9MaxX == null || unscaledMaxX == null)
		{
			return 1.0;
		}
		var unscaledWidth = unscaledMaxX - unscaledMinX;
		if (unscaledWidth == 0.0)
		{
			return 1.0;
		}
		return (scale9MaxX - scale9MinX) / unscaledWidth;
	}

	public function getScaleY():Float
	{
		if (scale9MaxY == null || unscaledMaxY == null)
		{
			return 1.0;
		}
		var unscaledHeight = unscaledMaxY - unscaledMinY;
		if (unscaledHeight == 0.0)
		{
			return 1.0;
		}
		return (scale9MaxY - scale9MinY) / unscaledHeight;
	}

	public function clear():Void
	{
		unscaledMinX = null;
		unscaledMaxX = null;
		unscaledMinY = null;
		unscaledMaxY = null;
		scale9MinX = null;
		scale9MaxX = null;
		scale9MinY = null;
		scale9MaxY = null;
	}

	public function applyUnscaledX(value:Float):Void
	{
		if (unscaledMinX == null || unscaledMinX > value)
		{
			unscaledMinX = value;
		}
		if (unscaledMaxX == null || unscaledMaxX < value)
		{
			unscaledMaxX = value;
		}
	}

	public function applyUnscaledY(value:Float):Void
	{
		if (unscaledMinY == null || unscaledMinY > value)
		{
			unscaledMinY = value;
		}
		if (unscaledMaxY == null || unscaledMaxY < value)
		{
			unscaledMaxY = value;
		}
	}

	public function applyScaledX(value:Float):Void
	{
		if (scale9MinX == null || scale9MinX > value)
		{
			scale9MinX = value;
		}
		if (scale9MaxX == null || scale9MaxX < value)
		{
			scale9MaxX = value;
		}
	}

	public function applyScaledY(value:Float):Void
	{
		if (scale9MinY == null || scale9MinY > value)
		{
			scale9MinY = value;
		}
		if (scale9MaxY == null || scale9MaxY < value)
		{
			scale9MaxY = value;
		}
	}
}
#end

#if (js && html5)
private typedef ExtendedBitmapFill =
{
	image:Image,
	version:Int,
	left:Float,
	top:Float,
	right:Float,
	bottom:Float,
	size:Int,
	pattern:CanvasPattern
}
#end
