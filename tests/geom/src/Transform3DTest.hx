package;

import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.errors.Error;
import openfl.errors.TypeError;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Matrix3D;
import openfl.geom.PerspectiveProjection;
import openfl.geom.Point;
import openfl.geom.Transform;
import openfl.geom.Vector3D;
import openfl.Lib;
import openfl.Vector;
import utest.Assert;
import utest.Async;
import utest.Test;

// The expected values are Flash Player's output in Ruffle's geom_transform, perspective_projection,
// perspective_projection_basic and perspective_projection_center tests, unless a comment says otherwise.
class Transform3DTest extends Test
{
	public function test_newObject()
	{
		var sprite = new Sprite();

		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);
		Assert.isNull(sprite.transform.perspectiveProjection);
	}

	public function test_readsReturnCopies()
	{
		var transform = new Sprite().transform;

		transform.matrix = new Matrix();
		Assert.isFalse(transform.matrix == transform.matrix);

		transform.perspectiveProjection = new PerspectiveProjection();
		Assert.isFalse(transform.perspectiveProjection == transform.perspectiveProjection);

		Assert.isFalse(transform.colorTransform == transform.colorTransform);
	}

	public function test_matrix()
	{
		var sprite = new Sprite();

		var matrix = new Matrix();
		matrix.identity();
		sprite.transform.matrix = matrix;
		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);

		// The matrix is copied when set
		matrix.setTo(2, 3, 4, 5, 6, 7);
		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);

		sprite.transform.matrix = matrix;
		assertMatrix(2, 3, 4, 5, 6, 7, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);
	}

	public function test_matrix_null()
	{
		var sprite = new Sprite();
		sprite.transform.matrix = new Matrix(2, 3, 4, 5, 6, 7);

		// Setting null keeps the matrix and makes the object 3D
		sprite.transform.matrix = null;
		Assert.isNull(sprite.transform.matrix);
		Assert.notNull(sprite.transform.matrix3D);
		assertRawData([2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 0, 1], sprite.transform.matrix3D);

		// Setting matrix3D to null resets the transform
		sprite.transform.matrix3D = null;
		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);

		sprite.x = 30;
		sprite.y = 50;
		assertMatrix(1, 0, 0, 1, 30, 50, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);
	}

	public function test_matrix3D()
	{
		var sprite = new Sprite();

		var matrix3D = new Matrix3D();
		matrix3D.identity();
		sprite.transform.matrix3D = matrix3D;
		Assert.isNull(sprite.transform.matrix);
		Assert.notNull(sprite.transform.matrix3D);
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1], sprite.transform.matrix3D);

		matrix3D.copyFrom(new Matrix3D(Vector.ofArray([2.0, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1])));
		Assert.isNull(sprite.transform.matrix);
		Assert.notNull(sprite.transform.matrix3D);
		assertRawData([2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1], matrix3D);

		// A skewed matrix is kept as it is
		sprite.transform.matrix3D = matrix3D;
		Assert.isNull(sprite.transform.matrix);
		assertRawData([2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1], sprite.transform.matrix3D);

		// Setting matrix to null changes nothing on a 3D object
		sprite.transform.matrix = null;
		Assert.isNull(sprite.transform.matrix);
		assertRawData([2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1], sprite.transform.matrix3D);

		// x and y write the translation and keep the rest
		sprite.x = 30;
		sprite.y = 50;
		Assert.isNull(sprite.transform.matrix);
		assertRawData([2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 30, 50, 8, 1], sprite.transform.matrix3D);

		// Setting matrix3D to null resets the whole transform, x and y included
		sprite.transform.matrix3D = null;
		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);
	}

	public function test_matrix3D_linked()
	{
		// From the FIXME notes of Ruffle's geom_transform test, which say what Flash does: the getter
		// returns the same object, and a Matrix3D that was set stays linked to the display object
		var sprite = new Sprite();
		var matrix3D = new Matrix3D();
		sprite.transform.matrix3D = matrix3D;

		Assert.isTrue(sprite.transform.matrix3D == sprite.transform.matrix3D);

		matrix3D.copyFrom(new Matrix3D(Vector.ofArray([2.0, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1])));
		assertRawData([2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1], sprite.transform.matrix3D);

		sprite.x = 30;
		sprite.y = 50;
		assertRawData([2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 30, 50, 8, 1], matrix3D);
	}

	public function test_copyTransform2D()
	{
		var sprite1 = new Sprite();
		var sprite2 = new Sprite();

		sprite1.transform.matrix = new Matrix(1, 2, 3, 4, 5, 6);
		sprite2.transform = sprite1.transform;

		assertMatrix(1, 2, 3, 4, 5, 6, sprite1.transform.matrix);
		Assert.isNull(sprite1.transform.matrix3D);
		assertMatrix(1, 2, 3, 4, 5, 6, sprite2.transform.matrix);
		Assert.isNull(sprite2.transform.matrix3D);
	}

	public function test_copyTransform3D()
	{
		var sprite1 = new Sprite();
		var sprite2 = new Sprite();

		var matrix3D = new Matrix3D();
		matrix3D.appendRotation(1, Vector3D.Z_AXIS);
		matrix3D.appendScale(2, 3, 1);
		matrix3D.appendTranslation(5, 6, 0);
		sprite1.transform.matrix3D = matrix3D;
		sprite2.transform = sprite1.transform;

		var expected:Array<Float> = [
			1.9996954202651978, 0.05235721915960312, 0, 0,
			-0.03490481153130531, 2.9995431900024414, 0, 0,
			0, 0, 1, 0,
			5, 6, 0, 1
		];

		Assert.isNull(sprite1.transform.matrix);
		assertRawData(expected, sprite1.transform.matrix3D);
		Assert.isNull(sprite2.transform.matrix);
		assertRawData(expected, sprite2.transform.matrix3D);
	}

	public function test_perspectiveProjection()
	{
		var sprite = new Sprite();
		Assert.isNull(sprite.transform.perspectiveProjection);

		sprite.transform.perspectiveProjection = new PerspectiveProjection();
		Assert.notNull(sprite.transform.perspectiveProjection);
		Assert.equals(0.0, sprite.z);
		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);

		sprite.transform.perspectiveProjection = null;
		Assert.isNull(sprite.transform.perspectiveProjection);
		Assert.equals(0.0, sprite.z);
		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);
	}

	@:timeout(5000)
	public function test_perspectiveProjection_copiedWhenSet(async:Async)
	{
		whenLoaded(async, function()
		{
			var sprite = new Sprite();
			var projection = new PerspectiveProjection();

			sprite.transform.perspectiveProjection = projection;

			// The display object's projection measures its focal length against the width of the content
			var attached = sprite.transform.perspectiveProjection;
			Assert.equals(55.0, attached.fieldOfView);
			assertFloat32(focalLength(55, contentWidth()), attached.focalLength);
			assertPoint(250, 250, attached.projectionCenter);

			projection.fieldOfView = 100;
			assertFloat32(209.77491760253906, projection.focalLength);
			Assert.equals(55.0, sprite.transform.perspectiveProjection.fieldOfView);

			sprite.transform.perspectiveProjection.fieldOfView = 150;
			assertDouble(150, sprite.transform.perspectiveProjection.fieldOfView);
			assertFloat32(focalLength(150, contentWidth()), sprite.transform.perspectiveProjection.focalLength);
			Assert.equals(100.0, projection.fieldOfView);

			// Removing the display object's projection leaves the one it was copied from alone
			sprite.transform.perspectiveProjection = null;
			Assert.isNull(sprite.transform.perspectiveProjection);
			Assert.equals(100.0, projection.fieldOfView);
		});
	}


	@:timeout(5000)
	public function test_perspectiveProjection_linkedWhenRead(async:Async)
	{
		whenLoaded(async, function()
		{
			var sprite = new Sprite();
			sprite.transform.perspectiveProjection = new PerspectiveProjection();

			sprite.transform.perspectiveProjection.fieldOfView = 100;
			assertDouble(100, sprite.transform.perspectiveProjection.fieldOfView);
			assertFloat32(focalLength(100, contentWidth()), sprite.transform.perspectiveProjection.focalLength);

			sprite.transform.perspectiveProjection.focalLength = 10000;
			assertDouble(fieldOfView(10000, contentWidth()), sprite.transform.perspectiveProjection.fieldOfView);
			Assert.equals(10000.0, sprite.transform.perspectiveProjection.focalLength);

			sprite.transform.perspectiveProjection.projectionCenter = new Point(10, 10);
			assertPoint(10, 10, sprite.transform.perspectiveProjection.projectionCenter);

			var projection1 = sprite.transform.perspectiveProjection;
			var projection2 = sprite.transform.perspectiveProjection;
			projection1.fieldOfView = 100;
			assertDouble(100, projection2.fieldOfView);
			assertDouble(100, sprite.transform.perspectiveProjection.fieldOfView);

			projection2.projectionCenter = new Point(20, 30);
			assertPoint(20, 30, projection1.projectionCenter);
			assertPoint(20, 30, sprite.transform.perspectiveProjection.projectionCenter);
		});
	}


	public function test_perspectiveProjection_center()
	{
		var sprite = new Sprite();
		sprite.transform.perspectiveProjection = new PerspectiveProjection();
		var projection = sprite.transform.perspectiveProjection;

		var input = new Point(10, 20);
		projection.projectionCenter = input;
		input.x = 100;
		input.y = 200;
		assertPoint(10, 20, projection.projectionCenter);

		var first = projection.projectionCenter;
		Assert.isFalse(first == projection.projectionCenter);
		first.x = 300;
		assertPoint(10, 20, projection.projectionCenter);

		// Setting the center of the projection that was assigned does not reach the display object
		var original = new PerspectiveProjection();
		input = new Point(11, 22);
		original.projectionCenter = input;
		sprite.transform.perspectiveProjection = original;
		input.x = 111;
		assertPoint(11, 22, original.projectionCenter);
		assertPoint(11, 22, sprite.transform.perspectiveProjection.projectionCenter);

		original.projectionCenter = new Point(33, 44);
		assertPoint(33, 44, original.projectionCenter);
		assertPoint(11, 22, sprite.transform.perspectiveProjection.projectionCenter);
	}

	public function test_getRelativeMatrix3D()
	{
		// AIR 32 gives these: the transforms combined, without projection
		var root = Lib.current;
		var parent = new Sprite();
		var child = new Sprite();
		root.addChild(parent);
		parent.addChild(child);

		parent.x = 10;
		parent.z = 100;
		child.y = 20;
		child.z = 5;

		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 10, 20, 105, 1], child.transform.getRelativeMatrix3D(root));
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 20, 5, 1], child.transform.getRelativeMatrix3D(parent));
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, -20, -5, 1], parent.transform.getRelativeMatrix3D(child));
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1], parent.transform.getRelativeMatrix3D(parent));

		// In 2D objects, and against one
		var flat = new Sprite();
		root.addChild(flat);
		flat.x = 50;
		flat.y = 60;
		flat.rotation = 90;
		flat.scaleX = 2;
		var turned = new Sprite();
		flat.addChild(turned);
		turned.x = 7;
		turned.z = 30;
		turned.rotationY = 30;
		assertRawDataNear([0, 1.7320507764816284, -0.5, 0, -1, 0, 0, 0, 0, 1, 0.8660253882408142, 0, 50, 74, 30, 1],
			turned.transform.getRelativeMatrix3D(root));
		assertRawDataNear([0.8660253882408142, 0, -0.5, 0, 0, 1, 0, 0, 0.5, 0, 0.8660253882408142, 0, 7, 0, 30, 1],
			turned.transform.getRelativeMatrix3D(flat));
		assertRawDataNear([0, -1, 0, 0, 0.5, 0, 0, 0, 0, 0, 1, 0, -30, 40, 100, 1], parent.transform.getRelativeMatrix3D(flat));

		// A skew, and its inverse
		var skewed = new Sprite();
		root.addChild(skewed);
		skewed.transform.matrix3D = new Matrix3D(Vector.ofArray([2.0, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1]));
		assertRawData([2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1], skewed.transform.getRelativeMatrix3D(root));
		assertRawDataNear([-2.5, 1.5, 0, 0, 2, -1, 0, 0, 0, 0, 1, 0, -24, 13, 92, 1], parent.transform.getRelativeMatrix3D(skewed));

		root.removeChild(parent);
		root.removeChild(flat);
		root.removeChild(skewed);

		#if !flash
		// Off the display list, or against an object there, OpenFL combines them in the same way. AIR scales
		// such a matrix by 0.2 or 5.
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 10, 20, 105, 1], child.transform.getRelativeMatrix3D(new Sprite()));
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 20, 5, 1], child.transform.getRelativeMatrix3D(parent));
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, -20, -5, 1], parent.transform.getRelativeMatrix3D(child));
		#end
	}

	public function test_getRelativeMatrix3D_null()
	{
		// AIR 32 gives these: an object not in 3D itself has none, whatever is above it
		var root = Lib.current;
		var parent = new Sprite();
		var child = new Sprite();
		root.addChild(parent);
		parent.addChild(child);
		parent.rotation = 90;
		parent.x = 10;
		child.x = 5;
		Assert.isNull(child.transform.getRelativeMatrix3D(parent));
		Assert.isNull(child.transform.getRelativeMatrix3D(root));
		Assert.isNull(child.transform.getRelativeMatrix3D(child));

		parent.z = 10;
		Assert.isNull(child.transform.getRelativeMatrix3D(parent));
		Assert.isNull(child.transform.getRelativeMatrix3D(root));

		assertNullError("relativeTo", function() child.transform.getRelativeMatrix3D(null));
		assertNullError("relativeTo", function() parent.transform.getRelativeMatrix3D(null));
		root.removeChild(parent);
	}


	public function test_matrix_oneValueAtATime()
	{
		// A matrix that differs from the current one in a single value is taken
		var sprite = new Sprite();
		sprite.transform.matrix = new Matrix(2, 0, 0, 1, 0, 0);
		assertMatrix(2, 0, 0, 1, 0, 0, sprite.transform.matrix);
		sprite.transform.matrix = new Matrix(2, 0.5, 0, 1, 0, 0);
		assertMatrix(2, 0.5, 0, 1, 0, 0, sprite.transform.matrix);
		sprite.transform.matrix = new Matrix(2, 0.5, 0.25, 1, 0, 0);
		assertMatrix(2, 0.5, 0.25, 1, 0, 0, sprite.transform.matrix);
		sprite.transform.matrix = new Matrix(2, 0.5, 0.25, 3, 0, 0);
		assertMatrix(2, 0.5, 0.25, 3, 0, 0, sprite.transform.matrix);
		sprite.transform.matrix = new Matrix(2, 0.5, 0.25, 3, 7, 0);
		assertMatrix(2, 0.5, 0.25, 3, 7, 0, sprite.transform.matrix);
		sprite.transform.matrix = new Matrix(2, 0.5, 0.25, 3, 7, 9);
		assertMatrix(2, 0.5, 0.25, 3, 7, 9, sprite.transform.matrix);
	}

	public function test_matrix_thenScale()
	{
		// The scale setters keep the rotation that a matrix gave
		var sprite = new Sprite();
		sprite.transform.matrix = new Matrix(0, 1, -1, 0, 0, 0);
		sprite.scaleX = 2;
		var matrix = sprite.transform.matrix;
		Assert.floatEquals(0, matrix.a, 1e-12);
		Assert.floatEquals(2, matrix.b, 1e-12);
		Assert.floatEquals(-1, matrix.c, 1e-12);
		Assert.floatEquals(0, matrix.d, 1e-12);
	}

	public function test_matrix_sameMatrix()
	{
		// Setting the matrix the object has changes nothing, not even the rotation it reads back
		var sprite = new Sprite();
		sprite.rotation = 180;
		sprite.transform.matrix = sprite.transform.matrix;
		Assert.equals(180.0, sprite.rotation);
	}

	public function test_concatenatedMatrix()
	{
		// AIR 32 gives these: a 3D object has none, and a 2D one inside it has the transforms below that object
		var root = Lib.current;
		var container = new Sprite();
		root.addChild(container);
		container.x = 5;
		container.z = 0;
		Assert.isNull(container.transform.concatenatedMatrix);

		var child = new Sprite();
		container.addChild(child);
		child.transform.matrix = new Matrix(0, 2, -1, 0, 3, 4);
		assertMatrix(0, 2, -1, 0, 3, 4, child.transform.concatenatedMatrix);

		var inner = new Sprite();
		child.addChild(inner);
		inner.x = 5;
		inner.y = 6;
		assertMatrix(0, 2, -1, 0, -3, 14, inner.transform.concatenatedMatrix);

		// Back in 2D, its own is in it again
		container.transform.matrix = new Matrix(1, 0, 0, 1, 100, 50);
		#if flash
		// Within a pixel or so, where the content was drawn in AIR
		Assert.floatEquals(97, inner.transform.concatenatedMatrix.tx, 3);
		#else
		assertMatrix(0, 2, -1, 0, 97, 64, inner.transform.concatenatedMatrix);
		#end
		root.removeChild(container);
	}

	public function test_concatenatedMatrix_buttonState()
	{
		// A state of a SimpleButton has no parent, but AIR 32 counts the button's transform in
		var state = new Sprite();
		state.graphics.beginFill(0xFF0000);
		state.graphics.drawRect(0, 0, 20, 20);
		state.x = 3;
		var button = new SimpleButton(state, state, state, state);
		button.x = 10;
		button.y = 20;
		button.scaleX = 2;
		Lib.current.addChild(button);
		Assert.isNull(state.parent);
		var expected = button.transform.concatenatedMatrix;
		var matrix = state.transform.concatenatedMatrix;
		Assert.floatEquals(expected.a, matrix.a, 1e-6);
		Assert.floatEquals(expected.d, matrix.d, 1e-6);
		// AIR rounds the place
		Assert.floatEquals(expected.tx + 3 * expected.a, matrix.tx, 0.5);
		Assert.floatEquals(expected.ty, matrix.ty, 0.5);
		Lib.current.removeChild(button);
	}

	#if !flash
	public function test_contentSize()
	{
		// The root's projection is measured against the size of the content, which AIR has from the SWF file:
		// its center is the middle, as AIR 32 gives for 800 x 600 and 550 x 400
		var root = Lib.current;
		var projection = root.transform.perspectiveProjection;
		root.transform.perspectiveProjection = null;

		@:privateAccess
		{
			var loaderInfo = root.__loaderInfo;

			for (size in [[550, 400], [800, 600], [1, 1]])
			{
				root.__loaderInfo = openfl.display.LoaderInfo.create(null);
				root.__loaderInfo.width = size[0];
				root.__loaderInfo.height = size[1];
				assertPoint(size[0] / 2, size[1] / 2, root.transform.perspectiveProjection.projectionCenter);
				assertFloat32(focalLength(55, size[0]), root.transform.perspectiveProjection.focalLength);
				root.transform.perspectiveProjection = null;
			}

			// With no window there is no size: 500 x 500, as for a projection of no object
			for (size in [[-1, -1], [0, 400], [550, 0]])
			{
				root.__loaderInfo.width = size[0];
				root.__loaderInfo.height = size[1];
				assertPoint(250, 250, root.transform.perspectiveProjection.projectionCenter);
				assertFloat32(focalLength(55, 500), root.transform.perspectiveProjection.focalLength);
				root.transform.perspectiveProjection = null;
			}

			root.__loaderInfo = loaderInfo;
		}
	}
	#end

	public function test_withoutDisplayObject()
	{
		#if flash
		// AIR 32 gives this
		assertNullError("displayObject", function() new Transform(null));
		#else
		// OpenFL makes one, as it always has, and a display object can be given it
		var transform = new Transform(null);
		var other = new Transform(null);
		transform.matrix = new Matrix(1, 0, 0, 1, 5, 6);
		transform.colorTransform = new ColorTransform(0.5);
		Assert.equals(5.0, transform.matrix.tx);
		Assert.isNull(transform.matrix3D);
		Assert.equals(0.0, other.matrix.tx);
		Assert.equals(1.0, other.colorTransform.redMultiplier);

		var sprite = new Sprite();
		sprite.transform = transform;
		Assert.equals(5.0, sprite.x);
		Assert.equals(6.0, sprite.y);
		Assert.equals(0.5, sprite.transform.colorTransform.redMultiplier);
		#end
	}

	@:timeout(5000)
	public function test_perspectiveProjection_removed(async:Async)
	{
		whenLoaded(async, function()
		{
			// AIR 32 gives these: a projection read before the display object's was removed keeps the values
			// it had then, or wrote last, and changes made through it stay its own
			var sprite = new Sprite();
			var given = new PerspectiveProjection();
			given.fieldOfView = 100;
			given.projectionCenter = new Point(3, 4);
			sprite.transform.perspectiveProjection = given;
			var projection = sprite.transform.perspectiveProjection;
			var other = sprite.transform.perspectiveProjection;
			other.fieldOfView = 60;
			other.projectionCenter = new Point(5, 6);
			assertDouble(60, projection.fieldOfView);
			assertPoint(5, 6, projection.projectionCenter);
			sprite.transform.perspectiveProjection = null;

			assertDouble(100, projection.fieldOfView);
			assertFloat32(focalLength(100, contentWidth()), projection.focalLength);
			assertPoint(3, 4, projection.projectionCenter);
			assertDouble(60, other.fieldOfView);
			assertPoint(5, 6, other.projectionCenter);

			projection.fieldOfView = 70;
			assertDouble(70, projection.fieldOfView);
			projection.focalLength = 400;
			assertDouble(fieldOfView(400, contentWidth()), projection.fieldOfView);
			projection.projectionCenter = new Point(1, 2);
			assertPoint(1, 2, projection.projectionCenter);
			assertDouble(60, other.fieldOfView);
			Assert.isNull(sprite.transform.perspectiveProjection);

			// It is linked again to the next one
			given = new PerspectiveProjection();
			given.fieldOfView = 20;
			sprite.transform.perspectiveProjection = given;
			assertDouble(20, projection.fieldOfView);
			assertPoint(250, 250, projection.projectionCenter);
			projection.fieldOfView = 80;
			assertDouble(80, sprite.transform.perspectiveProjection.fieldOfView);
			assertDouble(80, other.fieldOfView);
			sprite.transform.perspectiveProjection.fieldOfView = 90;
			sprite.transform.perspectiveProjection = null;
			assertDouble(80, projection.fieldOfView);
			assertPoint(250, 250, projection.projectionCenter);

			// So is the root's, whose default is there without being set
			var root = Lib.current;
			root.transform.perspectiveProjection = null;
			var center = root.transform.perspectiveProjection.projectionCenter;
			projection = root.transform.perspectiveProjection;
			projection.fieldOfView = 100;
			projection.projectionCenter = new Point(3, 4);
			root.transform.perspectiveProjection = null;
			assertDouble(100, projection.fieldOfView);
			assertPoint(3, 4, projection.projectionCenter);
			Assert.equals(55.0, root.transform.perspectiveProjection.fieldOfView);

			// Asking for the root's gives it its default, which the view then reads too
			assertDouble(55, projection.fieldOfView);
			assertPoint(center.x, center.y, projection.projectionCenter);
			projection.fieldOfView = 70;
			assertDouble(70, root.transform.perspectiveProjection.fieldOfView);
			assertPoint(center.x, center.y, projection.projectionCenter);
			root.transform.perspectiveProjection = null;
		});
	}

	// Of the SWF file, not of the window, as AIR 32 measures it, or 500 with no window
	private static function contentWidth():Float
	{
		var loaderInfo = Lib.current.stage != null ? Lib.current.loaderInfo : null;
		return loaderInfo != null && loaderInfo.width > 0 && loaderInfo.height > 0 ? loaderInfo.width : 500;
	}

	// AIR tells the content's size once it has loaded the file, a frame later
	private static function whenLoaded(async:Async, check:Void->Void):Void
	{
		#if flash
		var onEnterFrame:openfl.events.Event->Void = null;
		onEnterFrame = function(_)
		{
			Lib.current.removeEventListener(openfl.events.Event.ENTER_FRAME, onEnterFrame);

			try
			{
				check();
			}
			catch (e:Error)
			{
				Assert.fail(Std.string(e));
			}

			async.done();
		}
		Lib.current.addEventListener(openfl.events.Event.ENTER_FRAME, onEnterFrame);
		#else
		check();
		async.done();
		#end
	}

	private static function focalLength(fieldOfView:Float, width:Float):Float
	{
		return (width / 2) / Math.tan(fieldOfView * Math.PI / 360);
	}

	private static function fieldOfView(focalLength:Float, width:Float):Float
	{
		return 2 * Math.atan((width / 2) / focalLength) * 180 / Math.PI;
	}

	private static function assertNullError(parameter:String, f:Void->Void, ?pos:haxe.PosInfos):Void
	{
		var error:Error = null;

		try
		{
			f();
		}
		catch (e:TypeError)
		{
			error = e;
		}

		Assert.notNull(error, parameter, pos);
		if (error == null) return;
		Assert.equals(2007, error.errorID, null, pos);
		Assert.equals("Error #2007: Parameter " + parameter + " must be non-null.", error.message, null, pos);
	}

	// Matrices combined, or made from angles, with the rounding of 32-bit floats in them
	private static function assertRawDataNear(expected:Array<Float>, matrix3D:Matrix3D, ?pos:haxe.PosInfos):Void
	{
		Assert.notNull(matrix3D, null, pos);
		if (matrix3D == null) return;

		for (i in 0...16)
		{
			Assert.floatEquals(expected[i], matrix3D.rawData[i], 1e-6 * Math.max(1, Math.abs(expected[i])), "rawData[" + i + "]", pos);
		}
	}

	private static function assertFloat32(expected:Float, actual:Float, ?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(expected, actual, Math.abs(expected) * 1.2e-7, null, pos);
	}

	private static function assertDouble(expected:Float, actual:Float, ?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(expected, actual, Math.abs(expected) * 1e-13, null, pos);
	}

	private static function assertMatrix(a:Float, b:Float, c:Float, d:Float, tx:Float, ty:Float, matrix:Matrix, ?pos:haxe.PosInfos):Void
	{
		Assert.notNull(matrix, null, pos);
		if (matrix == null) return;
		Assert.equals(a, matrix.a, "a", pos);
		Assert.equals(b, matrix.b, "b", pos);
		Assert.equals(c, matrix.c, "c", pos);
		Assert.equals(d, matrix.d, "d", pos);
		Assert.equals(tx, matrix.tx, "tx", pos);
		Assert.equals(ty, matrix.ty, "ty", pos);
	}

	private static function assertPoint(x:Float, y:Float, point:Point, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(x, point.x, null, pos);
		Assert.equals(y, point.y, null, pos);
	}

	// Flash keeps Matrix3D values as 32-bit floats, so they are compared within a 32-bit step
	private static function assertRawData(expected:Array<Float>, matrix3D:Matrix3D, ?pos:haxe.PosInfos):Void
	{
		Assert.notNull(matrix3D, null, pos);
		if (matrix3D == null) return;
		var rawData = matrix3D.rawData;
		Assert.equals(16, rawData.length, null, pos);
		for (i in 0...16)
		{
			Assert.floatEquals(expected[i], rawData[i], Math.abs(expected[i]) * 1.2e-7 + 1e-12, "rawData[" + i + "]", pos);
		}
	}
}
