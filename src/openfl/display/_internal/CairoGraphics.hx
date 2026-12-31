package openfl.display._internal;

#if !flash
import openfl.display._internal.DrawCommandBuffer;
import openfl.display._internal.DrawCommandReader;
import openfl.display.BitmapData;
import openfl.display.CairoRenderer;
import openfl.display.GradientType;
import openfl.display.Graphics;
import openfl.display.InterpolationMethod;
import openfl.display.SpreadMethod;
import openfl.display.TriangleCulling;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.Vector;
#if lime
import lime.graphics.cairo.Cairo;
import lime.graphics.cairo.CairoExtend;
import lime.graphics.cairo.CairoFilter;
import lime.graphics.cairo.CairoImageSurface;
import lime.graphics.cairo.CairoPattern;
import lime.math.Matrix3;
import lime.math.Vector2;
#end

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.DisplayObject)
@:access(openfl.display.BitmapData)
@:access(openfl.display.Graphics)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Point)
@:access(openfl.geom.Rectangle)
@SuppressWarnings("checkstyle:FieldDocComment")
class CairoGraphics
{
	#if lime_cairo
	private static var SIN45:Float = 0.70710678118654752440084436210485;
	private static var TAN22:Float = 0.4142135623730950488016887242097;
	private static var KAPPA = 0.5522848;
	private static var allowSmoothing:Bool;
	private static var bitmapRepeat:Bool;
	private static var bounds:Rectangle;
	private static var cairo:Cairo;
	private static var renderOrHitTestReader:DrawCommandReader = new DrawCommandReader(null);
	private static var playCommandsReader:DrawCommandReader = new DrawCommandReader(null);
	private static var fillCommands:DrawCommandBuffer = new DrawCommandBuffer();
	private static var fillPattern:CairoPattern;
	private static var bitmapFill:BitmapData;
	private static var bitmapFillMatrix:Matrix;
	private static var bitmapFillMatrixCopy:Matrix = new Matrix();
	private static var fillScale9Bounds:Scale9GridBounds;
	private static var graphics:Graphics;
	private static var hasFill:Bool;
	private static var joinedFills:Int = 0;
	private static var hasStroke:Bool;
	private static var hitTestBitmap:BitmapData;
	private static var hitTestCairo:Cairo;
	private static var hitTesting:Bool;
	private static var hitTestX:Float;
	private static var hitTestY:Float;
	// whether a part of the stroke that is finished, and no longer in the path, was hit
	private static var hitTestStroke:Bool;
	private static var inversePendingMatrix:Matrix;
	private static var pendingMatrix:Matrix;
	private static var strokeCommands:DrawCommandBuffer = new DrawCommandBuffer();
	private static var strokePattern:CairoPattern;
	private static var bitmapStroke:BitmapData;
	private static var bitmapStrokeMatrix:Matrix;
	// whether the matrix of what a line is drawn with is for the shape's own space, and not for one that starts where the bounds do
	private static var strokeFromOrigin:Bool;
	// whether a line is drawn in a space that is stretched, which the line itself is not
	private static var strokeStretched:Bool;
	// where the part of the path that is not closed yet began, and how many lines and curves it has
	private static var openPathX:Float;
	private static var openPathY:Float;
	private static var openPathLength:Int;
	private static var bitmapStrokeMatrixCopy:Matrix = new Matrix();
	private static var strokeScale9Bounds:Scale9GridBounds;
	private static var tempMatrix3 = new Matrix3();
	private static var worldAlpha:Float;

	private static function startOpenPath(x:Float, y:Float):Void
	{
		openPathX = x;
		openPathY = y;
		openPathLength = 0;
	}

	// A line that ends where it began has a corner there like its others, and not two ends
	private static function joinOpenPath(x:Float, y:Float):Void
	{
		if (openPathLength > 1 && x == openPathX && y == openPathY)
		{
			cairo.closePath();
		}
	}

	private static function closePath(strokeBefore:Bool = false):Void
	{
		if (strokePattern == null)
		{
			return;
		}

		if (!strokeBefore)
		{
			cairo.closePath();
		}

		if (!hitTesting)
		{
			var scale9Grid:Rectangle = graphics.__owner.__scale9Grid;
			#if (openfl_legacy_scale9grid && !cairo)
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

				matrix.invert();
				strokePattern.matrix = matrix.__toMatrix3();
				Matrix.__pool.release(matrix);
			}
		}

		if (!hitTesting)
		{
			drawStroke();
		}
		else if (cairo.inStroke(hitTestX, hitTestY))
		{
			hitTestStroke = true;
		}

		if (strokeBefore)
		{
			cairo.closePath();
		}

		cairo.newPath();
	}

	private static function drawStroke():Void
	{
		// What is under a line stays under it
		joinedFills = 0;

		if (strokeFromOrigin)
		{
			cairo.translate(-bounds.x, -bounds.y);
			cairo.source = strokePattern;
			cairo.translate(bounds.x, bounds.y);
		}
		else
		{
			cairo.source = strokePattern;
		}

		if (strokeStretched)
		{
			// The path and the source keep the space they were set in
			var matrix = cairo.matrix;
			if (graphics.__strokePen == null) cairo.identityMatrix();
			else cairo.matrix = graphics.__strokePen.__toMatrix3();
			cairo.strokePreserve();
			cairo.matrix = matrix;
		}
		else
		{
			cairo.strokePreserve();
		}
	}

	private static function setLineWidth(thickness:Float, scaleMode:LineScaleMode):Float
	{
		strokeStretched = false;

		if (hitTesting)
		{
			return cairo.lineWidth = (thickness > 0 ? thickness : 1);
		}

		var scaleX = graphics.__renderTransform.a;
		var scaleY = graphics.__renderTransform.d;
		var width = graphics.__getLineWidth(thickness, scaleMode, scaleX, scaleY);
		var wholeWidth = StrokeSnapping.getWholeWidth(width);
		if (wholeWidth > 0) width = wholeWidth;

		strokeStretched = Math.abs(scaleX - scaleY) > 0.0001 || graphics.__strokePen != null;
		cairo.lineWidth = strokeStretched ? width : width / scaleX;
		return width;
	}

	// A DrawCommandReader gives the matrices of all commands in one object, which the next command changes
	private static function copyMatrix(matrix:Matrix, copy:Matrix):Matrix
	{
		if (matrix == null) return null;
		copy.copyFrom(matrix);
		return copy;
	}

	private static function createImagePattern(bitmapFill:BitmapData, bitmapRepeat:Bool, smooth:Bool):CairoPattern
	{
		var pattern = CairoPattern.createForSurface(bitmapFill.getSurface());
		pattern.filter = (smooth && allowSmoothing) ? CairoFilter.GOOD : CairoFilter.NEAREST;

		if (bitmapRepeat)
		{
			pattern.extend = CairoExtend.REPEAT;
		}
		else
		{
			// when flash doesn't repeat the image, it extends the pixels on the
			// edges to fill the remaining space, which is equivalent to the
			// CairoExtend.PAD option.
			pattern.extend = CairoExtend.PAD;
		}

		return pattern;
	}

	private static function createGradientPattern(type:GradientType, colors:Array<Int>, alphas:Array<Float>, ratios:Array<Int>, matrix:Matrix,
			spreadMethod:SpreadMethod, interpolationMethod:InterpolationMethod, focalPointRatio:Float):CairoPattern
	{
		var pattern:CairoPattern = null,
			point:Point = null,
			point2:Point = null,
			releaseMatrix = false,
			inverse:Matrix = null;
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
				#if (openfl_legacy_scale9grid && !cairo)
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

				// As in Flash, the gradient is drawn in its own space, where it is a circle: the pattern's matrix takes a
				// point of the shape back to that space, so a matrix scaled more on one axis gives an ellipse. With a
				// scale9Grid, the matrix is the one that maps the centre and the two radii where they are drawn.
				inverse = Matrix.__pool.get();
				inverse.setTo((point2.x - point.x) / 819.2, (point2.y - point.y) / 819.2, (point3.x - point.x) / 819.2, (point3.y - point.y) / 819.2,
					point.x, point.y);
				Point.__pool.release(point3);

				if (inverse.a * inverse.d - inverse.b * inverse.c != 0)
				{
					inverse.invert();
					pattern = CairoPattern.createRadial(focalPointRatio * 819.2, 0.0, 0.0, 0.0, 0.0, 819.2);
				}
				else
				{
					// a degenerate matrix: the last colour all around. Versions of Cairo draw a circle of (almost) no size
					// differently, so none is made.
					Matrix.__pool.release(inverse);
					Point.__pool.release(point);
					Point.__pool.release(point2);
					if (releaseMatrix) Matrix.__pool.release(matrix);

					// the gradient ends with the first stop at ratio 255
					var last = 0;
					while (last < stops.colors.length - 1 && stops.ratios[last] < 0xFF)
					{
						last++;
					}
					return CairoPattern.createRGBA(((stops.colors[last] & 0xFF0000) >>> 16) / 0xFF, ((stops.colors[last] & 0x00FF00) >>> 8) / 0xFF,
						(stops.colors[last] & 0x0000FF) / 0xFF, stops.alphas[last]);
				}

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
				#if (openfl_legacy_scale9grid && !cairo)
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

				point.x += bounds.x;
				point2.x += bounds.x;
				point.y += bounds.y;
				point2.y += bounds.y;

				pattern = CairoPattern.createLinear(point.x, point.y, point2.x, point2.y);
		}

		var rgb:Int, alpha:Float, r:Float, g:Float, b:Float, ratio:Float;
		var ended = false;

		for (i in 0...stops.colors.length)
		{
			rgb = stops.colors[i];
			alpha = stops.alphas[i];
			r = ((rgb & 0xFF0000) >>> 16) / 0xFF;
			g = ((rgb & 0x00FF00) >>> 8) / 0xFF;
			b = (rgb & 0x0000FF) / 0xFF;

			ratio = stops.ratios[i] / 0xFF;

			// In Flash, a gradient ends with the first stop at ratio 255: the ones after it never show,
			// while Cairo would pad with the last one
			if (ratio == 1)
			{
				if (ended) continue;
				ended = true;
			}

			pattern.addColorStopRGBA(ratio, r, g, b, alpha);
		}

		pattern.extend = switch (spreadMethod)
		{
			case REPEAT: CairoExtend.REPEAT;
			case REFLECT: CairoExtend.REFLECT;
			default: CairoExtend.PAD;
		}

		if (point != null) Point.__pool.release(point);
		if (point2 != null) Point.__pool.release(point2);
		if (releaseMatrix) Matrix.__pool.release(matrix);

		var mat = pattern.matrix;

		if (inverse != null)
		{
			mat.a = inverse.a;
			mat.b = inverse.b;
			mat.c = inverse.c;
			mat.d = inverse.d;
			mat.tx = inverse.tx;
			mat.ty = inverse.ty;
			Matrix.__pool.release(inverse);
		}
		else
		{
			mat.tx = bounds.x;
			mat.ty = bounds.y;
		}

		pattern.matrix = mat;

		return pattern;
	}

	/**
		Draws a rectangle that starts and stops at the top-left corner.
	**/
	private static function drawRect(x:Float, y:Float, width:Float, height:Float, ?scale9Grid:Rectangle, ?bounds:Rectangle, ?scaleX:Float, ?scaleY:Float):Void
	{
		if (scale9Grid != null)
		{
			var scaledLeft = toScale9Position(x, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledTop = toScale9Position(y, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);
			var scaledRight = toScale9Position(x + width, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width, scaleX);
			var scaledBottom = toScale9Position(y + height, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height, scaleY);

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
				cairo.rectangle(scaledLeft, scaledTop, scaledWidth, scaledHeight);
			}
		}
		else if (width != 0.0 || height != 0.0)
		{
			// flash doesn't draw the rectangle if both the width
			// and height are zero
			cairo.rectangle(x, y, width, height);
		}
	}

	/**
		Draws a rounded rectangle that starts and stops at the bottom-right
		corner, just above the ellipse height.
	**/
	private static function drawRoundRect(x:Float, y:Float, width:Float, height:Float, ellipseWidth:Float, ellipseHeight:Null<Float>, ?scale9Grid:Rectangle,
			?bounds:Rectangle, ?scaleX:Float, ?scaleY:Float):Void
	{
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

			cairo.moveTo(scaledXe, scaledYeMinusEh);
			quadraticCurveTo(scaledXe, scaledYePlusCy2, scaledXePlusCx1, scaledYePlusCy1);
			quadraticCurveTo(scaledXePlusCx2, scaledYe, scaledXeMinusEw, scaledYe);
			cairo.lineTo(scaledXPlusEw, scaledYe);
			quadraticCurveTo(scaledXMinusCx2, scaledYe, scaledXMinusCx1, scaledYePlusCy1);
			quadraticCurveTo(scaledX, scaledYePlusCy2, scaledX, scaledYeMinusEh);
			cairo.lineTo(scaledX, scaledYPlusEh);
			quadraticCurveTo(scaledX, scaledYMinusCy2, scaledXMinusCx1, scaledYMinusCy1);
			quadraticCurveTo(scaledXMinusCx2, scaledY, scaledXPlusEw, scaledY);
			cairo.lineTo(scaledXeMinusEw, scaledY);
			quadraticCurveTo(scaledXePlusCx2, scaledY, scaledXePlusCx1, scaledYMinusCy1);
			quadraticCurveTo(scaledXe, scaledYMinusCy2, scaledXe, scaledYPlusEh);
			cairo.lineTo(scaledXe, scaledYeMinusEh);
		}
		else
		{
			cairo.moveTo(xe, ye - ellipseHeight);
			quadraticCurveTo(xe, ye + cy2, xe + cx1, ye + cy1);
			quadraticCurveTo(xe + cx2, ye, xe - ellipseWidth, ye);
			cairo.lineTo(x + ellipseWidth, ye);
			quadraticCurveTo(x - cx2, ye, x - cx1, ye + cy1);
			quadraticCurveTo(x, ye + cy2, x, ye - ellipseHeight);
			cairo.lineTo(x, y + ellipseHeight);
			quadraticCurveTo(x, y - cy2, x - cx1, y - cy1);
			quadraticCurveTo(x - cx2, y, x + ellipseWidth, y);
			cairo.lineTo(xe - ellipseWidth, y);
			quadraticCurveTo(xe + cx2, y, xe + cx1, y - cy1);
			quadraticCurveTo(xe, y - cy2, xe, y + ellipseHeight);
			cairo.lineTo(xe, ye - ellipseHeight);
		}
	}

	/**
		Draws an ellipse that starts and stops at the right-most point, centered
		vertically.
	**/
	private static function drawEllipse(x:Float, y:Float, width:Float, height:Float, ?scale9Grid:Rectangle, ?bounds:Rectangle, ?scaleX:Float,
			?scaleY:Float):Void
	{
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
			cairo.moveTo(scaledXe, scaledYm);
			cairo.curveTo(scaledXe, scaledYmPlusOy, scaledXmPlusOx, scaledYe, scaledXm, scaledYe);
			cairo.curveTo(scaledXmMinuxOx, scaledYe, scaledX, scaledYmPlusOy, scaledX, scaledYm);
			cairo.curveTo(scaledX, scaledYmMinuxOy, scaledXmMinuxOx, scaledY, scaledXm, scaledY);
			cairo.curveTo(scaledXmPlusOx, scaledY, scaledXe, scaledYmMinuxOy, scaledXe, scaledYm);
		}
		else
		{
			cairo.moveTo(xe, ym);
			cairo.curveTo(xe, ym + oy, xm + ox, ye, xm, ye);
			cairo.curveTo(xm - ox, ye, x, ym + oy, x, ym);
			cairo.curveTo(x, ym - oy, xm - ox, y, xm, y);
			cairo.curveTo(xm + ox, y, xe, ym - oy, xe, ym);
		}
	}

	/**
		Draws a circle that starts and stops at the right-most point, centered
		vertically.
	**/
	private static function drawCircle(x:Float, y:Float, radius:Float, ?scale9Grid:Rectangle, ?bounds:Rectangle, ?scaleX:Float, ?scaleY:Float):Void
	{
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
			cairo.moveTo(scaledXe, scaledYm);
			cairo.curveTo(scaledXe, scaledYmPlusOy, scaledXmPlusOx, scaledYe, scaledXm, scaledYe);
			cairo.curveTo(scaledXmMinuxOx, scaledYe, scaledX, scaledYmPlusOy, scaledX, scaledYm);
			cairo.curveTo(scaledX, scaledYmMinuxOy, scaledXmMinuxOx, scaledY, scaledXm, scaledY);
			cairo.curveTo(scaledXmPlusOx, scaledY, scaledXe, scaledYmMinuxOy, scaledXe, scaledYm);
		}
		else
		{
			cairo.moveTo(x + radius, y);
			cairo.arc(x, y, radius, 0, Math.PI * 2);
		}
	}

	private static function endFill():Void
	{
		cairo.newPath();
		playCommands(fillCommands, false);
	}

	private static function endStroke():Void
	{
		cairo.newPath();
		if (!hitTesting) StrokeSnapping.apply(strokeCommands, graphics, hasFill);
		playCommands(strokeCommands, true);
		cairo.closePath();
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
	#end

	public static function hitTest(graphics:Graphics, x:Float, y:Float):Bool
	{
		#if lime_cairo
		CairoGraphics.graphics = graphics;
		bounds = graphics.__bounds;

		if (graphics.__commands.length == 0 || bounds == null || bounds.width == 0 || bounds.height == 0)
		{
			CairoGraphics.graphics = null;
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
			#if (openfl_legacy_scale9grid && !cairo)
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

			// use a shared 1x1 Cairo instance for hit testing to avoid
			// allocating extra surfaces on graphics that don't need them (such
			// as those that are rendered on the GL path instead).
			// cairo uses the vectors for hit testing, so a tiny 1x1 surface
			// does not negatively affect accuracy.
			if (hitTestCairo == null)
			{
				hitTestBitmap = new BitmapData(1, 1, true, 0);
				hitTestCairo = new Cairo(hitTestBitmap.getSurface());
			}

			cairo = hitTestCairo;
			cairo.identityMatrix();

			hitTestX = x;
			hitTestY = y;
			hitTestStroke = false;

			fillCommands.clear();
			strokeCommands.clear();

			hasFill = false;
			hasStroke = false;

			fillPattern = null;
			strokePattern = null;

			cairo.newPath();
			cairo.fillRule = EVEN_ODD;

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

						if (hitTestStroke || (hasStroke && cairo.inStroke(x, y)))
						{
							data.destroy();
							CairoGraphics.graphics = null;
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

						if (hasFill && cairo.inFill(x, y))
						{
							data.destroy();
							CairoGraphics.graphics = null;
							return true;
						}

						endStroke();

						if (hitTestStroke || (hasStroke && cairo.inStroke(x, y)))
						{
							data.destroy();
							CairoGraphics.graphics = null;
							return true;
						}

						hasFill = false;
						bitmapFill = null;
						bitmapFillMatrix = null;

					case BEGIN_BITMAP_FILL, BEGIN_FILL, BEGIN_GRADIENT_FILL, BEGIN_SHADER_FILL:
						isFilling = true;
						isColorFill = type == BEGIN_FILL;
						endFill();

						if (hasFill && cairo.inFill(x, y))
						{
							data.destroy();
							CairoGraphics.graphics = null;
							return true;
						}

						endStroke();

						if (hitTestStroke || (hasStroke && cairo.inStroke(x, y)))
						{
							data.destroy();
							CairoGraphics.graphics = null;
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
							CairoGraphics.graphics = null;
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

			if (hasFill && cairo.inFill(x, y))
			{
				hitTest = true;
			}

			if (strokeCommands.length > 0)
			{
				endStroke();
			}

			if (hitTestStroke || (hasStroke && cairo.inStroke(x, y)))
			{
				hitTest = true;
			}

			data.destroy();

			fillCommands.clear();
			strokeCommands.clear();

			CairoGraphics.graphics = null;
			return hitTest;
		}
		#end

		return false;
	}

	#if lime_cairo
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

	private static function playCommands(commands:DrawCommandBuffer, stroke:Bool = false):Void
	{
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

		cairo.fillRule = EVEN_ODD;
		cairo.antialias = SUBPIXEL;

		var hasPath:Bool = false;

		var scale9Grid:Rectangle = graphics.__owner.__scale9Grid;
		#if (openfl_legacy_scale9grid && !cairo)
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

		var r:Float;
		var g:Float;
		var b:Float;

		for (type in commands.types)
		{
			switch (type)
			{
				case CUBIC_CURVE_TO:
					var c = data.readCubicCurveTo();
					if (!hasPath && !setStart)
					{
						cairo.moveTo(-offsetX, -offsetY);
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

						cairo.curveTo(scaledControlX1, scaledControlY1, scaledControlX2, scaledControlY2, scaledAnchorX, scaledAnchorY);
					}
					else
					{
						cairo.curveTo(c.controlX1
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
						cairo.moveTo(-offsetX, -offsetY);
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

						quadraticCurveTo(scaledControlX, scaledControlY, scaledAnchorX, scaledAnchorY);
					}
					else
					{
						quadraticCurveTo(c.controlX - offsetX, c.controlY - offsetY, c.anchorX - offsetX, c.anchorY - offsetY);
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
						cairo.moveTo(-offsetX, -offsetY);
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
							cairo.lineTo(scaledX, scaledY);
						}
					}
					else
					{
						if (positionX != c.x || positionY != c.y)
						{
							// flash doesn't draw the line if the previous
							// position is equal to the new position
							cairo.lineTo(c.x - offsetX, c.y - offsetY);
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

						cairo.moveTo(scaledX, scaledY);
					}
					else
					{
						cairo.moveTo(c.x - offsetX, c.y - offsetY);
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

						cairo.moveTo(scaledX, scaledY);
					}
					else
					{
						cairo.moveTo(moveX - offsetX, moveY - offsetY);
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
						cairo.moveTo(scaledX, scaledY);
					}
					else
					{
						cairo.moveTo(positionX - offsetX, positionY - offsetY);
					}

					if (c.thickness == null)
					{
						hasStroke = false;
					}
					else
					{
						hasStroke = true;

						var lineWidth = setLineWidth(c.thickness, c.scaleMode);

						if (c.joints == null)
						{
							cairo.lineJoin = ROUND;
						}
						else
						{
							cairo.lineJoin = switch (c.joints)
							{
								case MITER: MITER;
								case BEVEL: BEVEL;
								default: ROUND;
							}
						}

						cairo.lineCap = switch (c.caps)
						{
							case NONE: BUTT;
							case SQUARE: SQUARE;
							// a line of one pixel has no round ends in Flash
							default: !hitTesting && lineWidth <= graphics.__pixelRatio ? BUTT : ROUND;
						}

						cairo.miterLimit = c.miterLimit;

						r = ((c.color & 0xFF0000) >>> 16) / 0xFF;
						g = ((c.color & 0x00FF00) >>> 8) / 0xFF;
						b = (c.color & 0x0000FF) / 0xFF;

						if (c.alpha == 1)
						{
							strokePattern = CairoPattern.createRGB(r, g, b);
						}
						else
						{
							strokePattern = CairoPattern.createRGBA(r, g, b, c.alpha);
						}
					}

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
						cairo.moveTo(scaledX, scaledY);
					}
					else
					{
						cairo.moveTo(positionX - offsetX, positionY - offsetY);
					}

					strokePattern = createGradientPattern(c.type, c.colors, c.alphas, c.ratios, c.matrix, c.spreadMethod, c.interpolationMethod,
						c.focalPointRatio);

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
						cairo.moveTo(scaledX, scaledY);
					}
					else
					{
						cairo.moveTo(positionX - offsetX, positionY - offsetY);
					}

					if (c.bitmap.readable || (!hitTesting && c.bitmap.getSurface() != null))
					{
						strokePattern = createImagePattern(c.bitmap, c.repeat, c.smooth);
						strokeFromOrigin = !hasScale9Grid;
						bitmapStroke = c.bitmap;
						bitmapStrokeMatrix = copyMatrix(c.matrix, bitmapStrokeMatrixCopy);
					}
					else
					{
						// if it's hardware-only BitmapData, fall back to
						// drawing solid black because we have no software
						// pixels to work with
						strokePattern = CairoPattern.createRGB(0, 0, 0);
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
						cairo.moveTo(scaledX, scaledY);
					}
					else
					{
						cairo.moveTo(positionX - offsetX, positionY - offsetY);
					}

					var shaderStroke = new ShaderStroke(graphics, c.shader, c.matrix);

					if (shaderStroke.bitmapData != null)
					{
						strokePattern = createImagePattern(shaderStroke.bitmapData, shaderStroke.repeat, shaderStroke.smooth);
						var strokeMatrix = shaderStroke.matrix;
						strokeMatrix.invert();
						strokePattern.matrix = strokeMatrix.__toMatrix3();
						strokeFromOrigin = false;
						bitmapStroke = null;
						bitmapStrokeMatrix = null;
					}

				case BEGIN_BITMAP_FILL:
					var c = data.readBeginBitmapFill();

					// a bitmap that is not readable may still give a surface to draw it from,
					// which a hit test has no use for
					if (c.bitmap.readable || (!hitTesting && c.bitmap.getSurface() != null))
					{
						fillPattern = createImagePattern(c.bitmap, c.repeat, c.smooth);
						bitmapFill = c.bitmap;
						bitmapFillMatrix = copyMatrix(c.matrix, bitmapFillMatrixCopy);
					}
					else
					{
						// if it's hardware-only BitmapData, fall back to
						// drawing solid black because we have no software
						// pixels to work with
						fillPattern = CairoPattern.createRGB(0, 0, 0);
						bitmapFill = null;
						bitmapFillMatrix = null;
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

				case BEGIN_FILL:
					var c = data.readBeginFill();
					if (c.alpha < 0.005)
					{
						hasFill = false;
					}
					else
					{
						fillPattern = CairoPattern.createRGBA(((c.color & 0xFF0000) >>> 16) / 0xFF, ((c.color & 0x00FF00) >>> 8) / 0xFF,
							(c.color & 0x0000FF) / 0xFF, c.alpha);
						hasFill = true;
					}

					bitmapFill = null;
					bitmapFillMatrix = null;

					if (fillScale9Bounds != null)
					{
						fillScale9Bounds.clear();
					}

				case BEGIN_GRADIENT_FILL:
					var c = data.readBeginGradientFill();

					fillPattern = createGradientPattern(c.type, c.colors, c.alphas, c.ratios, c.matrix, c.spreadMethod, c.interpolationMethod,
						c.focalPointRatio);

					hasFill = true;
					bitmapFill = null;
					bitmapFillMatrix = null;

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
							fillPattern = createImagePattern(bitmapFill, shaderBuffer.inputWrap[0] != CLAMP, shaderBuffer.inputFilter[0] != NEAREST);
						}
						else
						{
							// if it's hardware-only BitmapData, fall back to
							// drawing solid black because we have no software
							// pixels to work with
							fillPattern = CairoPattern.createRGB(0, 0, 0);
						}
						hasFill = true;

						bitmapFillMatrix = copyMatrix(c.matrix, bitmapFillMatrixCopy);
						bitmapRepeat = false;
					}

					if (fillScale9Bounds != null)
					{
						fillScale9Bounds.clear();
					}

				case DRAW_QUADS:
					var cacheExtend = fillPattern.extend;
					fillPattern.extend = CairoExtend.NONE;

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

					var sourceRect = (bitmapFill != null) ? bitmapFill.rect : null;
					tempMatrix3.identity();

					var transform = graphics.__renderTransform;
					// var roundPixels = renderer.__roundPixels;
					var alpha = CairoGraphics.worldAlpha;

					var ri:Int;
					var ti:Int;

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

						cairo.matrix = tileTransform.__toMatrix3();

						tempMatrix3.tx = tileRect.x;
						tempMatrix3.ty = tileRect.y;
						fillPattern.matrix = tempMatrix3;
						cairo.source = fillPattern;

						if (tileRect != sourceRect)
						{
							cairo.save();

							cairo.newPath();
							cairo.rectangle(0, 0, tileRect.width, tileRect.height);
							cairo.clip();
						}

						if (!hitTesting)
						{
							if (alpha == 1)
							{
								cairo.paint();
							}
							else
							{
								cairo.paintWithAlpha(alpha);
							}
						}

						if (tileRect != sourceRect)
						{
							cairo.restore();
						}
					}

					Rectangle.__pool.release(tileRect);
					Matrix.__pool.release(tileTransform);

					cairo.matrix = graphics.__renderTransform.__toMatrix3();
					fillPattern.extend = cacheExtend;

				case DRAW_TRIANGLES:
					var c = data.readDrawTriangles();
					var v = c.vertices;
					var ind = c.indices;
					var uvt = c.uvtData;
					var colorFill = bitmapFill == null;

					if (!hasFill || (colorFill && uvt != null))
					{
						continue;
					}

					var width = 0;
					var height = 0;
					var currentMatrix = graphics.__renderTransform.__toMatrix3();

					if (!colorFill && uvt != null)
					{
						var skipT = c.uvtData.length != v.length;
						var normalizedUVT = normalizeUVT(uvt, skipT);
						var maxUVT = normalizedUVT.max;
						uvt = normalizedUVT.uvt;

						if (maxUVT > 1)
						{
							width = Std.int(bounds.width);
							height = Std.int(bounds.height);
						}
						else
						{
							width = bitmapFill.width;
							height = bitmapFill.height;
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

					cairo.antialias = NONE;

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
							cairo.newPath();
							cairo.moveTo(x1, y1);
							cairo.lineTo(x2, y2);
							cairo.lineTo(x3, y3);
							cairo.closePath();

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
									cairo.scale(scaleX, scaleY);
									inverseScaleX = 1.0 / scaleX;
									inverseScaleY = 1.0 / scaleY;

									var remX = fillScale9Bounds.unscaledMinX % bitmapFill.width;
									var remY = fillScale9Bounds.unscaledMinY % bitmapFill.height;

									var adjustedRemX = (fillScale9Bounds.scale9MinX % (bitmapFill.width * scaleX)) / scaleX;
									var adjustedRemY = (fillScale9Bounds.scale9MinY % (bitmapFill.height * scaleY)) / scaleY;

									var translateX = adjustedRemX - remX;
									var translateY = adjustedRemY - remY;
									cairo.translate(translateX, translateY);
									inverseTranslateX = -translateX;
									inverseTranslateY = -translateY;
								}
							}

							cairo.source = fillPattern;
							if (!hitTesting) cairo.fillPreserve();

							if (!hitTesting && hasScale9Grid && fillScale9Bounds != null && bitmapFill != null)
							{
								cairo.translate(inverseTranslateX, inverseTranslateY);
								cairo.scale(inverseScaleX, inverseScaleY);
							}

							i += 3;
							continue;
						}

						cairo.matrix = graphics.__renderTransform.__toMatrix3();
						// cairo.identityMatrix();
						// cairo.resetClip();

						uvx1 = uvt[iax] * width;
						uvx2 = uvt[ibx] * width;
						uvx3 = uvt[icx] * width;
						uvy1 = uvt[iay] * height;
						uvy2 = uvt[iby] * height;
						uvy3 = uvt[icy] * height;

						denom = uvx1 * (uvy3 - uvy2) - uvx2 * uvy3 + uvx3 * uvy2 + (uvx2 - uvx3) * uvy1;

						if (denom == 0)
						{
							i += 3;
							continue;
						}

						cairo.newPath();
						cairo.moveTo(x1, y1);
						cairo.lineTo(x2, y2);
						cairo.lineTo(x3, y3);
						cairo.closePath();
						// cairo.clip ();

						x1 *= currentMatrix.a;
						x2 *= currentMatrix.a;
						x3 *= currentMatrix.a;
						y1 *= currentMatrix.d;
						y2 *= currentMatrix.d;
						y3 *= currentMatrix.d;

						t1 = -(uvy1 * (x3 - x2) - uvy2 * x3 + uvy3 * x2 + (uvy2 - uvy3) * x1) / denom;
						t2 = (uvy2 * y3 + uvy1 * (y2 - y3) - uvy3 * y2 + (uvy3 - uvy2) * y1) / denom;
						t3 = (uvx1 * (x3 - x2) - uvx2 * x3 + uvx3 * x2 + (uvx2 - uvx3) * x1) / denom;
						t4 = -(uvx2 * y3 + uvx1 * (y2 - y3) - uvx3 * y2 + (uvx3 - uvx2) * y1) / denom;
						dx = (uvx1 * (uvy3 * x2 - uvy2 * x3) + uvy1 * (uvx2 * x3 - uvx3 * x2) + (uvx3 * uvy2 - uvx2 * uvy3) * x1) / denom;
						dy = (uvx1 * (uvy3 * y2 - uvy2 * y3) + uvy1 * (uvx2 * y3 - uvx3 * y2) + (uvx3 * uvy2 - uvx2 * uvy3) * y1) / denom;

						tempMatrix3.setTo(t1, t2, t3, t4, dx, dy);
						cairo.matrix = tempMatrix3;
						cairo.source = fillPattern;
						if (!hitTesting) cairo.fill();

						i += 3;
					}

					cairo.matrix = graphics.__renderTransform.__toMatrix3();

				case DRAW_RECT:
					var c = data.readDrawRect();
					if (stroke) joinOpenPath(positionX, positionY);
					hasPath = true;
					drawRect(c.x - offsetX, c.y - offsetY, c.width, c.height, scale9Grid, bounds, graphics.__owner.scaleX, graphics.__owner.scaleY);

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
					data.readWindingEvenOdd();
					cairo.fillRule = EVEN_ODD;

				case WINDING_NON_ZERO:
					data.readWindingNonZero();
					cairo.fillRule = WINDING;

				default:
					data.skip(type);
			}
		}

		data.destroy();

		if (hasPath)
		{
			if (stroke && hasStroke)
			{
				if (hasFill && (positionX != startX || positionY != startY))
				{
					cairo.lineTo(startX - offsetX, startY - offsetY);
					openPathLength++;
					joinOpenPath(startX, startY);
				}
				else
				{
					joinOpenPath(positionX, positionY);
				}

				if (!hitTesting && (bitmapStrokeMatrix != null || (hasScale9Grid && strokeScale9Bounds != null && bitmapStroke != null)))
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

					matrix.invert();
					strokePattern.matrix = matrix.__toMatrix3();
					Matrix.__pool.release(matrix);
				}

				if (!hitTesting) drawStroke();
			}

			if (!stroke && hasFill)
			{
				cairo.translate(-bounds.x, -bounds.y);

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
						cairo.scale(scaleX, scaleY);
						inverseScaleX = 1.0 / scaleX;
						inverseScaleY = 1.0 / scaleY;

						// the scale9 bounds start at the bounds of the graphics, and the bitmap at 0, 0
						var remX = (fillScale9Bounds.unscaledMinX + bounds.x) % bitmapFill.width;
						var remY = (fillScale9Bounds.unscaledMinY + bounds.y) % bitmapFill.height;

						var adjustedRemX = ((fillScale9Bounds.scale9MinX + bounds.x) % (bitmapFill.width * scaleX)) / scaleX;
						var adjustedRemY = ((fillScale9Bounds.scale9MinY + bounds.y) % (bitmapFill.height * scaleY)) / scaleY;

						var translateX = adjustedRemX - remX;
						var translateY = adjustedRemY - remY;
						cairo.translate(translateX, translateY);
						inverseTranslateX = -translateX;
						inverseTranslateY = -translateY;
					}
				}

				if (bitmapFillMatrix != null)
				{
					var matrix = Matrix.__pool.get();
					matrix.copyFrom(bitmapFillMatrix);
					matrix.invert();

					if (pendingMatrix != null)
					{
						matrix.concat(pendingMatrix);
					}

					fillPattern.matrix = matrix.__toMatrix3();

					Matrix.__pool.release(matrix);
				}

				cairo.source = fillPattern;

				if (pendingMatrix != null)
				{
					cairo.transform(pendingMatrix.__toMatrix3());
					if (!hitTesting) fillPath();
					cairo.transform(inversePendingMatrix.__toMatrix3());
				}
				else
				{
					if (!hitTesting) fillPath();
				}

				if (!hitTesting && hasScale9Grid && fillScale9Bounds != null && bitmapFill != null)
				{
					cairo.translate(inverseTranslateX, inverseTranslateY);
					cairo.scale(inverseScaleX, inverseScaleY);
				}

				cairo.translate(bounds.x, bounds.y);
				cairo.closePath();
			}
		}

		commands.clear();
		// we may need to restore these positions if playCommands() gets called
		// again for the same buffer.
		commands.moveToInternal(positionX, positionY, startX, startY);
	}

	private static function fillPath():Void
	{
		// Fills that do not overlap share the pixels between them
		var joined = joinedFills > 0;
		if (joined)
		{
			joinedFills--;
			cairo.setOperator(ADD);
		}

		cairo.fillPreserve();

		if (joined) cairo.setOperator(OVER);
	}

	private static function quadraticCurveTo(cx:Float, cy:Float, x:Float, y:Float):Void
	{
		var current:Vector2 = null;

		if (!cairo.hasCurrentPoint)
		{
			cairo.moveTo(cx, cy);
			current = new Vector2(cx, cy);
		}
		else
		{
			current = cairo.currentPoint;
		}

		var cx1 = current.x + ((2 / 3) * (cx - current.x));
		var cy1 = current.y + ((2 / 3) * (cy - current.y));
		var cx2 = x + ((2 / 3) * (cx - x));
		var cy2 = y + ((2 / 3) * (cy - y));

		cairo.curveTo(cx1, cy1, cx2, cy2, x, y);
	}
	#end

	public static function render(graphics:Graphics, renderer:CairoRenderer):Void
	{
		#if lime_cairo
		CairoGraphics.graphics = graphics;
		CairoGraphics.allowSmoothing = renderer.__allowSmoothing;
		CairoGraphics.worldAlpha = renderer.__getAlpha(graphics.__owner.__worldAlpha);

		#if (openfl_disable_hdpi || openfl_disable_hdpi_graphics)
		var pixelRatio = 1;
		#else
		var pixelRatio = renderer.__pixelRatio;
		#end

		graphics.__update(renderer.__worldTransform, pixelRatio, renderer.__inDraw);

		if (!graphics.__softwareDirty || graphics.__managed)
		{
			CairoGraphics.graphics = null;
			return;
		}

		var scale9Grid:Rectangle = graphics.__owner.__scale9Grid;
		#if (openfl_legacy_scale9grid && !cairo)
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

		bounds = graphics.__renderBounds;

		var width = graphics.__width;
		var height = graphics.__height;

		if (!graphics.__visible || graphics.__commands.length == 0 || bounds == null || width < 1 || height < 1)
		{
			graphics.__cairo = null;
			graphics.__disposeBitmap();
		}
		else
		{
			hitTesting = false;
			var needsUpscaling = false;

			if (graphics.__cairo != null)
			{
				var surface:CairoImageSurface = cast graphics.__cairo.target;

				if (width > surface.width || height > surface.height)
				{
					graphics.__cairo = null;
					needsUpscaling = true;
				}
			}

			if (graphics.__cairo == null || graphics.__bitmap == null)
			{
				var bitmapWidth = needsUpscaling ? Std.int(width * 1.25) : width;
				var bitmapHeight = needsUpscaling ? Std.int(height * 1.25) : height;

				if (Graphics.maxTextureWidth != null && bitmapWidth > Graphics.maxTextureWidth)
				{
					bitmapWidth = Graphics.maxTextureWidth;
				}

				if (Graphics.maxTextureHeight != null && bitmapHeight > Graphics.maxTextureHeight)
				{
					bitmapHeight = Graphics.maxTextureHeight;
				}

				var bitmap = new BitmapData(bitmapWidth, bitmapHeight, true, 0);
				var surface = bitmap.getSurface();
				graphics.__cairo = new Cairo(surface);
				graphics.__disposeBitmap();
				graphics.__bitmap = bitmap;
			}

			cairo = graphics.__cairo;

			renderer.__setBlendModeCairo(cairo, NORMAL);
			renderer.applyMatrix(graphics.__renderTransform, cairo);

			cairo.setOperator(CLEAR);
			cairo.paint();
			cairo.setOperator(OVER);

			var commands = GraphicsTint.getCommands(graphics);
			if (graphics.__tint != null) worldAlpha = 1;
			joinedFills = graphics.__joinedFills;

			fillCommands.clear();
			strokeCommands.clear();

			hasFill = false;
			hasStroke = false;

			fillPattern = null;
			strokePattern = null;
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
						bitmapFillMatrix = null;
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
						c.drawing.renderCairo(cairo, -bounds.x, -bounds.y);

					case OVERRIDE_BLEND_MODE:
						var c = data.readOverrideBlendMode();
						renderer.__setBlendModeCairo(cairo, c.blendMode);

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

			graphics.__bitmap.image.dirty = true;
			graphics.__bitmap.image.version++;
		}

		fillCommands.clear();
		strokeCommands.clear();

		graphics.__softwareDirty = false;
		graphics.__dirty = false;
		CairoGraphics.graphics = null;
		#end
	}

	public static function renderMask(graphics:Graphics, renderer:CairoRenderer):Void
	{
		#if lime_cairo
		if (graphics.__commands.length != 0)
		{
			cairo = renderer.cairo;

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
						cairo.curveTo(c.controlX1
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
						quadraticCurveTo(c.controlX - offsetX, c.controlY - offsetY, c.anchorX - offsetX, c.anchorY - offsetY);
						positionX = c.anchorX;
						positionY = c.anchorY;

					case DRAW_CIRCLE:
						var c = data.readDrawCircle();
						cairo.arc(c.x - offsetX, c.y - offsetY, c.radius, 0, Math.PI * 2);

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
						cairo.lineTo(c.x - offsetX, c.y - offsetY);
						positionX = c.x;
						positionY = c.y;

					case MOVE_TO:
						var c = data.readMoveTo();
						cairo.moveTo(c.x - offsetX, c.y - offsetY);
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
