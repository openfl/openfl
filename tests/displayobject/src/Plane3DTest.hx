package;

#if !flash
import openfl.display._internal.Plane3D;
import openfl.display.DisplayObject;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.geom.Matrix;
import openfl.geom.Matrix3D;
import openfl.geom.PerspectiveProjection;
import openfl.geom.Point;
import openfl.geom.Vector3D;
#end
import utest.Assert;
import utest.Test;

// The triangles the Cairo and Canvas renderers draw a 3D object's image with, against the projection
// computed here from the object's matrix: x' = cx + (x - cx) fl / (fl + z), for a scene with its own
// projection (focal length 500, center (250, 250)), then the 2D transforms below it
class Plane3DTest extends Test
{
	#if !flash
	public function test_facingPlane()
	{
		// Parallel to the screen, the projection is affine: one cell, two triangles, corners exact
		var shape = plane(100, 50);
		shape.z = 100;
		Assert.equals(2, build(shape, null, null, 100, 100));
		checkCorners(shape, null, null);

		var corners = [for (corner in [[0, 0], [100, 100]]) project(shape, null, null, corner[0], corner[1])];
		Assert.floatEquals(corners[0].x, Plane3D.bounds[0], 1e-9);
		Assert.floatEquals(corners[0].y, Plane3D.bounds[1], 1e-9);
		Assert.floatEquals(corners[1].x, Plane3D.bounds[2], 1e-9);
		Assert.floatEquals(corners[1].y, Plane3D.bounds[3], 1e-9);
	}

	public function test_turnedPlane()
	{
		// Turned, the image is split into n x n cells, each two triangles: enough that the affine map of
		// each triangle stays within a quarter of a pixel of the projection, as few as the error between
		// its corners allows
		var shape = plane(100, 100);
		shape.rotationY = 60;
		Assert.equals(2 * 16 * 16, build(shape, null, null, 200, 200));
		checkCorners(shape, null, null);
		checkAccuracy(shape, null, null);

		shape = plane(60, 80);
		shape.z = 40;
		shape.rotationX = 25;
		shape.rotationY = -35;
		shape.rotationZ = 10;
		Assert.equals(2 * 7 * 7, build(shape, null, null, 160, 120));
		checkCorners(shape, null, null);
		checkAccuracy(shape, null, null);

		// Turned about x only, where the error is between points one above the other
		shape = plane(250, 80);
		shape.z = 20;
		shape.rotationX = 50;
		Assert.equals(2 * 7 * 7, build(shape, null, null, 150, 150));
		checkCorners(shape, null, null);
		checkAccuracy(shape, null, null);

		shape = plane(250, 100);
		shape.z = 100;
		shape.rotationX = -40;
		Assert.equals(2 * 7 * 7, build(shape, null, null, 150, 150));

		// At most 32 cells along a side
		shape = plane(100, 100);
		shape.rotationY = -80;
		Assert.equals(2 * 32 * 32, build(shape, null, null, 2000, 100));
		checkCorners(shape, null, null);
	}

	public function test_nearPlane()
	{
		// A plane that passes the near plane, focalLength / 20 in front of the eye (w = 0.05), is cut
		// there: every corner is in front, the triangles cover the part in front exactly, and some lie
		// on the cut. A floor turned -80 about x reaches it at v = 475 / sin(80).
		var shape = plane(200, 172);
		shape.rotationX = -80;
		var count = build(shape, null, null, 100, 600);
		Assert.isTrue(count > 0);
		checkCorners(shape, null, null);

		var area = 0.0;
		var onCut = 0;
		var minW = Math.POSITIVE_INFINITY;
		var triangles = Plane3D.triangles;

		for (i in 0...count)
		{
			var j = i * 12;
			area += Math.abs((triangles[j + 4] - triangles[j]) * (triangles[j + 9] - triangles[j + 1])
				- (triangles[j + 8] - triangles[j]) * (triangles[j + 5] - triangles[j + 1])) / 2;

			for (k in 0...3)
			{
				var w = getW(shape, null, triangles[j + k * 4], triangles[j + k * 4 + 1]);
				minW = Math.min(minW, w);
				if (Math.abs(w - 0.05) < 1e-9) onCut++;
			}
		}

		Assert.isTrue(minW >= 0.05 - 1e-9, "w " + minW);
		// The object's matrix is made from sines and cosines in 32-bit floats, as AIR 32's is
		Assert.floatEquals(100 * 475 / Math.sin(80 * Math.PI / 180), area, 0.01);
		Assert.isTrue(onCut > 0);

		// Turned about y, the cut runs across the image the other way: w = 0.4 - u sin(80) / 500 is 0.05
		// at u = 175 / sin(80)
		shape = plane(20, 20);
		shape.rotationY = 80;
		shape.z = -300;
		count = build(shape, null, null, 300, 100);
		checkCorners(shape, null, null);
		area = 0.0;

		for (i in 0...count)
		{
			var j = i * 12;
			area += Math.abs((triangles[j + 4] - triangles[j]) * (triangles[j + 9] - triangles[j + 1])
				- (triangles[j + 8] - triangles[j]) * (triangles[j + 5] - triangles[j + 1])) / 2;
		}

		Assert.floatEquals(100 * 175 / Math.sin(80 * Math.PI / 180), area, 0.01);

		// Only one corner in front, each in turn: a triangle of it is drawn, and the cells the cut runs
		// through are cut in every way
		for (corner in ([[0, 0, 30, -30, -470], [100, 0, -30, -30, -520], [100, 100, -30, 30, -563.3], [0, 100, 30, 30, -513.3]] : Array<Array<Float>>))
		{
			shape = plane(0, 0);
			shape.rotationY = corner[2];
			shape.rotationX = corner[3];
			shape.z = corner[4];
			count = build(shape, null, null, 100, 100);
			Assert.isTrue(count > 0);
			checkCorners(shape, null, null);
			var u = corner[0], v = corner[1];
			var w = getW(shape, null, u, v);
			var slopeU = (getW(shape, null, 100 - u, v) - w) / 100;
			var slopeV = (getW(shape, null, u, 100 - v) - w) / 100;
			Assert.isTrue(w > 0.05 && w + 100 * slopeU < 0.05 && w + 100 * slopeV < 0.05, "corner " + u + ", " + v + " w " + w);
			area = 0.0;

			for (i in 0...count)
			{
				var j = i * 12;
				area += Math.abs((triangles[j + 4] - triangles[j]) * (triangles[j + 9] - triangles[j + 1])
					- (triangles[j + 8] - triangles[j]) * (triangles[j + 5] - triangles[j + 1])) / 2;
			}

			Assert.floatEquals((w - 0.05) * (w - 0.05) / (2 * slopeU * slopeV), area, 1e-6);
		}

		// Wholly in front of the eye's near plane, nothing is drawn
		shape = plane(100, 100);
		shape.z = -480;
		Assert.equals(0, build(shape, null, null, 100, 100));
	}

	public function test_emptyImage()
	{
		var shape = plane(100, 100);
		shape.rotationY = 30;
		Assert.isTrue(build(shape, null, null, 100, 100) > 0);
		Assert.equals(0, build(shape, null, null, 0, 100));
		Assert.equals(Math.POSITIVE_INFINITY, Plane3D.bounds[0]);
		Assert.equals(Math.NEGATIVE_INFINITY, Plane3D.bounds[3]);
		Assert.equals(0, build(shape, null, null, 100, 0));
		Assert.equals(0, build(shape, null, null, -1, 100));
	}

	public function test_transforms()
	{
		// The image's own transform, the 2D transform of the space the projection works in, and the
		// renderer's world transform
		var scene = new Sprite();
		scene.x = 30;
		scene.y = 20;
		scene.scaleX = 1.5;
		scene.rotation = 10;
		projectScene(scene);
		var shape = new Shape();
		scene.addChild(shape);
		shape.x = 80;
		shape.y = 60;
		shape.rotationY = 40;
		shape.rotationX = -20;

		var image = new Matrix(0.5, 0.1, -0.2, 0.75, 7, -3);
		var world = new Matrix(2, 0, 0, 2, 5, 9);
		var count = build(shape, image, world, 120, 90);
		Assert.isTrue(count > 2);
		checkCorners(shape, image, world);
		checkAccuracy(shape, image, world);
	}

	public function test_projectiveMatrix()
	{
		// A matrix3D with a w row of its own
		var shape = plane(0, 0);
		var matrix = new Matrix3D();
		matrix.rawData = new openfl.Vector<Float>(16, true, [1.1, 0.2, 0.3, 0.0004, -0.1, 0.9, -0.2, -0.0003, 0, 0, 1, 0, 120, 90, 40, 1.2]);
		shape.transform.matrix3D = matrix;
		var count = build(shape, null, null, 150, 100);
		Assert.isTrue(count > 0);
		checkCorners(shape, null, null);
		checkAccuracy(shape, null, null);

		// with the image's own transform
		var image = new Matrix(0.9, 0.2, -0.1, 1.1, 5, 7);
		count = build(shape, image, null, 150, 100);
		Assert.isTrue(count > 0);
		checkCorners(shape, image, null);
		checkAccuracy(shape, image, null);
	}

	public function test_matrix3D()
	{
		// The matrix a renderer that projects itself is given takes (u, v, 0, 1) to where build() puts
		// the pixel, times w
		var shape = plane(70, 40);
		shape.rotationY = 50;
		shape.rotationX = 20;
		shape.z = 30;
		var image = new Matrix(0.5, 0, 0, 0.5, 10, 20);
		var world = new Matrix(1, 0, 0, 1, 3, 4);
		@:privateAccess shape.__getRenderTransform();
		var out = [for (i in 0...16) 9.0];
		Plane3D.getMatrix3D(shape, image, world, out);

		for (corner in [[0, 0], [100, 0], [30, 70]])
		{
			var u = corner[0], v = corner[1];
			var w = out[3] * u + out[7] * v + out[15];
			var expected = project(shape, image, world, u, v);
			Assert.floatEquals(expected.x, (out[0] * u + out[4] * v + out[12]) / w, 1e-9);
			Assert.floatEquals(expected.y, (out[1] * u + out[5] * v + out[13]) / w, 1e-9);
			Assert.floatEquals(0, out[2] * u + out[6] * v + out[14], 0);
		}

		Assert.equals(0.0, out[8]);
		Assert.equals(0.0, out[9]);
		Assert.equals(1.0, out[10]);
		Assert.equals(0.0, out[11]);
	}

	// A shape in a scene with its own projection, off the display list
	private static function plane(x:Float, y:Float):Shape
	{
		var scene = new Sprite();
		projectScene(scene);
		var shape = new Shape();
		scene.addChild(shape);
		shape.x = x;
		shape.y = y;
		return shape;
	}

	private static function projectScene(scene:Sprite):Void
	{
		scene.transform.perspectiveProjection = new PerspectiveProjection();
		scene.transform.perspectiveProjection.focalLength = 500;
		scene.transform.perspectiveProjection.projectionCenter = new Point(250, 250);
	}

	@:access(openfl.display.DisplayObject)
	private static function build(shape:DisplayObject, image:Matrix, world:Matrix, width:Float, height:Float):Int
	{
		shape.__getRenderTransform();
		return Plane3D.build(shape, image != null ? image : new Matrix(), world, width, height);
	}

	// The homogeneous point of the image's pixel (u, v) in the shape's parent's space, before the projection
	private static function getPoint(shape:DisplayObject, image:Matrix, u:Float, v:Float):Array<Float>
	{
		var x = u, y = v;

		if (image != null)
		{
			x = image.a * u + image.c * v + image.tx;
			y = image.b * u + image.d * v + image.ty;
		}

		var raw = shape.transform.matrix3D.rawData;
		return [
			raw[0] * x + raw[4] * y + raw[12],
			raw[1] * x + raw[5] * y + raw[13],
			raw[2] * x + raw[6] * y + raw[14],
			raw[3] * x + raw[7] * y + raw[15]
		];
	}

	private static function getW(shape:DisplayObject, image:Matrix, u:Float, v:Float):Float
	{
		var p = getPoint(shape, image, u, v);
		return (p[3] + p[2] / 500) / p[3];
	}

	// Where the pixel is drawn: projected in the scene's space, then the scene's 2D transform and the world's
	private static function project(shape:DisplayObject, image:Matrix, world:Matrix, u:Float, v:Float):Point
	{
		var p = getPoint(shape, image, u, v);
		var w = p[3] + p[2] / 500;
		var point = new Point((p[0] + 250 * p[2] / 500) / w, (p[1] + 250 * p[2] / 500) / w);
		var scene = shape.parent;
		var transform = new Matrix(scene.scaleX * Math.cos(scene.rotation * Math.PI / 180), scene.scaleX * Math.sin(scene.rotation * Math.PI / 180),
			-scene.scaleY * Math.sin(scene.rotation * Math.PI / 180), scene.scaleY * Math.cos(scene.rotation * Math.PI / 180), scene.x, scene.y);
		if (world != null) transform.concat(world);
		return transform.transformPoint(point);
	}

	// Each triangle's corners are where the projection puts their pixels
	private static function checkCorners(shape:DisplayObject, image:Matrix, world:Matrix):Void
	{
		var triangles = Plane3D.triangles;

		for (i in 0...countOf())
		{
			for (k in 0...3)
			{
				var j = i * 12 + k * 4;
				var expected = project(shape, image, world, triangles[j], triangles[j + 1]);
				if (Math.abs(expected.x - triangles[j + 2]) > 1e-6 || Math.abs(expected.y - triangles[j + 3]) > 1e-6)
				{
					Assert.fail("corner (" + triangles[j] + ", " + triangles[j + 1] + ") at (" + triangles[j + 2] + ", " + triangles[j + 3] + ") for "
						+ expected);
					return;
				}

				if (triangles[j + 2] < Plane3D.bounds[0] - 1e-9 || triangles[j + 2] > Plane3D.bounds[2] + 1e-9
					|| triangles[j + 3] < Plane3D.bounds[1] - 1e-9 || triangles[j + 3] > Plane3D.bounds[3] + 1e-9)
				{
					Assert.fail("corner outside the bounds");
					return;
				}
			}
		}

		Assert.pass();
	}

	// Inside each triangle, its affine map stays within a quarter of a pixel of the projection: at the middle
	// of each edge and at the center
	private static function checkAccuracy(shape:DisplayObject, image:Matrix, world:Matrix):Void
	{
		var triangles = Plane3D.triangles;
		var worst = 0.0;

		for (i in 0...countOf())
		{
			var j = i * 12;

			for (weights in [[0.5, 0.5, 0], [0, 0.5, 0.5], [0.5, 0, 0.5], [1 / 3, 1 / 3, 1 / 3]])
			{
				var u = 0.0, v = 0.0, x = 0.0, y = 0.0;

				for (k in 0...3)
				{
					u += weights[k] * triangles[j + k * 4];
					v += weights[k] * triangles[j + k * 4 + 1];
					x += weights[k] * triangles[j + k * 4 + 2];
					y += weights[k] * triangles[j + k * 4 + 3];
				}

				var expected = project(shape, image, world, u, v);
				worst = Math.max(worst, Point.distance(expected, new Point(x, y)));
			}
		}

		Assert.isTrue(worst <= 0.25, "worst " + worst);
	}

	@:access(openfl.display._internal.Plane3D)
	private static function countOf():Int
	{
		return Plane3D.numTriangles;
	}
	#end
}
