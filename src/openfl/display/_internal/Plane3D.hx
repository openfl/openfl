package openfl.display._internal;

#if !flash
import openfl.display.DisplayObject;
import openfl.geom.Matrix;
import openfl.geom.Point;

/**
	The triangles that draw an image as a plane in 3D for a renderer that only has affine transforms
	(Cairo and Canvas), as Flash draws a 3D object: its content flat, then projected.

	`build()` takes the image's pixel (u, v) to the space of a display object drawn in 3D, then through its
	3D transform, its projection and the 2D transforms below it, which together are a projective map of
	the plane. Each triangle is drawn with the affine map of its three corners, which is exact at the
	corners, so the image is split into a grid fine enough that it stays within a quarter of a pixel of
	the projective map elsewhere. The part nearer than the near plane (focalLength / 20 in front of the
	eye, where Flash stops drawing) is cut off first.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.DisplayObject)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Point)
@SuppressWarnings("checkstyle:FieldDocComment")
class Plane3D
{
	// The most cells along each side of the image
	private static inline var MAX_CELLS:Int = 32;
	// How far, in pixels, the drawing may move from the projective map
	private static inline var TOLERANCE:Float = 0.25;

	/**
		After `build()`, the corners of each triangle: u, v (the image's pixel) and x, y (where it is
		drawn) for each of the three.
	**/
	public static var triangles:Array<Float> = [];

	/**
		After `build()`, the box of what is drawn: left, top, right, bottom.
	**/
	public static var bounds:Array<Float> = [0, 0, 0, 0];

	// The projective map: x, y and w of a pixel are rows · (u, v, 1); near is above 0 in front of the
	// near plane
	private static var rowX:Array<Float> = [0, 0, 0];
	private static var rowY:Array<Float> = [0, 0, 0];
	private static var rowW:Array<Float> = [0, 0, 0];
	private static var rowNear:Array<Float> = [0, 0, 0];

	private static var polygon:Array<Float> = [];
	private static var clipped:Array<Float> = [];
	private static var grid:Array<Float> = [];
	private static var numTriangles:Int;

	/**
		Builds the triangles that draw a `width` x `height` image as a plane: `transform` takes its pixels
		to the space of `object`, which is drawn in 3D (`__renderTransform3D` is set), and `worldTransform`,
		when not null, is the renderer's. Returns how many triangles there are, 0 when nothing of the
		image is in front of the near plane.
	**/
	public static function build(object:DisplayObject, transform:Matrix, worldTransform:Matrix, width:Float, height:Float):Int
	{
		numTriangles = 0;
		bounds[0] = bounds[1] = Math.POSITIVE_INFINITY;
		bounds[2] = bounds[3] = Math.NEGATIVE_INFINITY;

		if (width <= 0 || height <= 0) return 0;

		setRows(object, transform, worldTransform);

		// The image's outline, cut at the near plane
		polygon.resize(0);
		polygon.push(0);
		polygon.push(0);
		polygon.push(width);
		polygon.push(0);
		polygon.push(width);
		polygon.push(height);
		polygon.push(0);
		polygon.push(height);
		clipNear(polygon, clipped);

		var count = clipped.length >> 1;
		if (count < 3) return 0;

		var cells = getCells(clipped, count);

		// The points of the grid: u, v, near, then x and y where near is not below 0
		var side = cells + 1;
		grid.resize(side * side * 5);
		var i = 0;

		for (row in 0...side)
		{
			var v = height * row / cells;

			for (column in 0...side)
			{
				var u = width * column / cells;
				var near = rowNear[0] * u + rowNear[1] * v + rowNear[2];
				grid[i] = u;
				grid[i + 1] = v;
				grid[i + 2] = near;

				if (near >= 0)
				{
					var w = rowW[0] * u + rowW[1] * v + rowW[2];
					grid[i + 3] = (rowX[0] * u + rowX[1] * v + rowX[2]) / w;
					grid[i + 4] = (rowY[0] * u + rowY[1] * v + rowY[2]) / w;
				}

				i += 5;
			}
		}

		for (row in 0...cells)
		{
			for (column in 0...cells)
			{
				var a = (row * side + column) * 5;
				var b = a + 5;
				var c = b + side * 5;
				var d = a + side * 5;

				if (grid[a + 2] >= 0 && grid[b + 2] >= 0 && grid[c + 2] >= 0 && grid[d + 2] >= 0)
				{
					addGridTriangle(a, b, c);
					addGridTriangle(a, c, d);
				}
				else
				{
					// A cell the near plane cuts: its part in front, as a fan of triangles
					polygon.resize(0);
					for (corner in [a, b, c, d])
					{
						polygon.push(grid[corner]);
						polygon.push(grid[corner + 1]);
					}
					clipNear(polygon, clipped);

					var corners = clipped.length >> 1;
					for (j in 2...corners)
					{
						addTriangle(clipped[0], clipped[1], clipped[j * 2 - 2], clipped[j * 2 - 1], clipped[j * 2], clipped[j * 2 + 1]);
					}
				}
			}
		}

		return numTriangles;
	}

	/**
		The projective map that `build()` approximates, as a 4 x 4 matrix (column by column, as CSS's
		`matrix3d()` takes it) that takes (u, v, 0, 1) to (x w, y w, 0, w), for a renderer that projects
		itself, as the browser does for the DOM renderer.
	**/
	public static function getMatrix3D(object:DisplayObject, transform:Matrix, worldTransform:Matrix, out:Array<Float>):Void
	{
		setRows(object, transform, worldTransform);

		for (column in 0...3)
		{
			// The image's u, v and 1 go to the matrix's x, y and translation columns
			var i = column == 2 ? 12 : column * 4;
			out[i] = rowX[column];
			out[i + 1] = rowY[column];
			out[i + 2] = 0;
			out[i + 3] = rowW[column];
		}

		out[8] = 0;
		out[9] = 0;
		out[10] = 1;
		out[11] = 0;
	}

	// The polygon (u, v pairs) cut where near is below 0, into `out`
	private static function clipNear(points:Array<Float>, out:Array<Float>):Void
	{
		out.resize(0);
		var count = points.length >> 1;

		for (i in 0...count)
		{
			var j = (i + 1) % count;
			var u0 = points[i * 2], v0 = points[i * 2 + 1];
			var u1 = points[j * 2], v1 = points[j * 2 + 1];
			var near0 = rowNear[0] * u0 + rowNear[1] * v0 + rowNear[2];
			var near1 = rowNear[0] * u1 + rowNear[1] * v1 + rowNear[2];

			if (near0 >= 0)
			{
				out.push(u0);
				out.push(v0);
			}

			if ((near0 >= 0) != (near1 >= 0))
			{
				var t = near0 / (near0 - near1);
				out.push(u0 + (u1 - u0) * t);
				out.push(v0 + (v1 - v0) * t);
			}
		}
	}

	// How many cells along each side keep the drawing within TOLERANCE of the projective map. Between two
	// points drawn at w0 and w1, the middle is drawn |w1 - w0| / (2 (w0 + w1)) of their distance away from
	// where the affine map puts it; split into n, near the nearer end, that error is at most about
	// r (1 + r) / 2 / n² of it, r being w1 / w0.
	private static function getCells(points:Array<Float>, count:Int):Int
	{
		var error = 0.0;
		var minW = Math.POSITIVE_INFINITY, maxW = 0.0;

		for (i in 0...count)
		{
			var w = getW(points[i * 2], points[i * 2 + 1]);
			if (w < minW) minW = w;
			if (w > maxW) maxW = w;

			for (j in (i + 1)...count)
			{
				var u0 = points[i * 2], v0 = points[i * 2 + 1];
				var u1 = points[j * 2], v1 = points[j * 2 + 1];
				var w0 = getW(u0, v0), w1 = getW(u1, v1);
				var dx = getX(u1, v1) / w1 - getX(u0, v0) / w0;
				var dy = getY(u1, v1) / w1 - getY(u0, v0) / w0;
				var e = Math.sqrt(dx * dx + dy * dy) * Math.abs(w1 - w0) / (2 * (w0 + w1));
				if (e > error) error = e;
			}
		}

		var ratio = maxW / minW;
		var cells = Math.ceil(Math.sqrt(error * ratio * (1 + ratio) / 2 / TOLERANCE));
		return cells < 1 ? 1 : (cells > MAX_CELLS ? MAX_CELLS : cells);
	}

	private static inline function getW(u:Float, v:Float):Float
	{
		return rowW[0] * u + rowW[1] * v + rowW[2];
	}

	private static inline function getX(u:Float, v:Float):Float
	{
		return rowX[0] * u + rowX[1] * v + rowX[2];
	}

	private static inline function getY(u:Float, v:Float):Float
	{
		return rowY[0] * u + rowY[1] * v + rowY[2];
	}

	private static function addGridTriangle(a:Int, b:Int, c:Int):Void
	{
		var i = numTriangles * 12;
		for (corner in [a, b, c])
		{
			triangles[i] = grid[corner];
			triangles[i + 1] = grid[corner + 1];
			triangles[i + 2] = grid[corner + 3];
			triangles[i + 3] = grid[corner + 4];
			addBounds(grid[corner + 3], grid[corner + 4]);
			i += 4;
		}
		numTriangles++;
	}

	private static function addTriangle(u0:Float, v0:Float, u1:Float, v1:Float, u2:Float, v2:Float):Void
	{
		var i = numTriangles * 12;
		setCorner(i, u0, v0);
		setCorner(i + 4, u1, v1);
		setCorner(i + 8, u2, v2);
		numTriangles++;
	}

	private static inline function setCorner(i:Int, u:Float, v:Float):Void
	{
		var w = getW(u, v);
		var x = getX(u, v) / w;
		var y = getY(u, v) / w;
		triangles[i] = u;
		triangles[i + 1] = v;
		triangles[i + 2] = x;
		triangles[i + 3] = y;
		addBounds(x, y);
	}

	private static inline function addBounds(x:Float, y:Float):Void
	{
		if (x < bounds[0]) bounds[0] = x;
		if (y < bounds[1]) bounds[1] = y;
		if (x > bounds[2]) bounds[2] = x;
		if (y > bounds[3]) bounds[3] = y;
	}

	// The rows of the projective map, as OpenGLRenderer.__getMatrix3D() builds its matrix: the pixel goes
	// into the object's space, through its 3D transform up to the space of its projection, is projected,
	// X = x + cx z / fl, Y = y + cy z / fl, W = w + z / fl, then that space's 2D transform and the
	// renderer's apply. The near plane, fl / 20 in front of the eye, is where W is 0.05 w.
	private static function setRows(object:DisplayObject, transform:Matrix, worldTransform:Matrix):Void
	{
		var center = Point.__pool.get();
		var focalLength = DisplayObject.__getProjectionValues(object.__renderProjection, center);
		var centerX = center.x / focalLength;
		var centerY = center.y / focalLength;
		Point.__pool.release(center);

		var matrix = Matrix.__pool.get();
		var base = object.__renderProjectionBase;

		if (base != null)
		{
			matrix.copyFrom(base.__renderTransform);
		}

		if (worldTransform != null)
		{
			matrix.concat(worldTransform);
		}

		var rawData = object.__renderTransform3D.rawData;
		var a = transform.a, b = transform.b, c = transform.c, d = transform.d, tx = transform.tx, ty = transform.ty;
		var invFocalLength = 1 / focalLength;

		for (column in 0...3)
		{
			// The column of the 3D transform times the image's 2D transform
			var x, y, z, w;

			switch (column)
			{
				case 0:
					x = a * rawData[0] + b * rawData[4];
					y = a * rawData[1] + b * rawData[5];
					z = a * rawData[2] + b * rawData[6];
					w = a * rawData[3] + b * rawData[7];
				case 1:
					x = c * rawData[0] + d * rawData[4];
					y = c * rawData[1] + d * rawData[5];
					z = c * rawData[2] + d * rawData[6];
					w = c * rawData[3] + d * rawData[7];
				default:
					x = tx * rawData[0] + ty * rawData[4] + rawData[12];
					y = tx * rawData[1] + ty * rawData[5] + rawData[13];
					z = tx * rawData[2] + ty * rawData[6] + rawData[14];
					w = tx * rawData[3] + ty * rawData[7] + rawData[15];
			}

			var projectedX = x + centerX * z;
			var projectedY = y + centerY * z;
			var projectedW = w + invFocalLength * z;

			rowX[column] = matrix.a * projectedX + matrix.c * projectedY + matrix.tx * projectedW;
			rowY[column] = matrix.b * projectedX + matrix.d * projectedY + matrix.ty * projectedW;
			rowW[column] = projectedW;
			rowNear[column] = projectedW - 0.05 * w;
		}

		Matrix.__pool.release(matrix);
	}
}
#end
