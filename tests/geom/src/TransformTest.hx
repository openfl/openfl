package;

import openfl.display.Sprite;
import openfl.geom.Matrix;
import openfl.geom.Transform;
import utest.Assert;
import utest.Test;

class TransformTest extends Test
{
	public function test_colorTransform()
	{
		// TODO: Confirm functionality

		var transform = new Sprite().transform;
		var exists = transform.colorTransform;

		Assert.notNull(exists);
	}

	public function test_concatenatedColorTransform()
	{
		// TODO: Confirm functionality

		var transform = new Sprite().transform;
		var exists = transform.concatenatedColorTransform;

		Assert.notNull(exists);
	}

	public function test_concatenatedMatrix()
	{
		// TODO: Confirm functionality

		var transform = new Sprite().transform;
		var exists = transform.concatenatedMatrix;

		Assert.notNull(exists);
	}

	public function test_matrix()
	{
		// TODO: Confirm functionality

		var transform = new Sprite().transform;
		var exists = transform.matrix;

		Assert.notNull(exists);
	}

	public function test_pixelBounds()
	{
		// TODO: Confirm functionality

		var transform = new Sprite().transform;
		var exists = transform.pixelBounds;

		Assert.notNull(exists);
	}

	public function test_new_()
	{
		// TODO: Confirm functionality

		var transform = new Sprite().transform;
		Assert.notNull(transform);
	}

	/**
		The rotation is the angle of the x axis. The scales are the lengths of the axes, and a matrix that mirrors gives
		`scaleY` the minus sign, or `scaleX` when the object isn't turned.
	**/
	public function test_matrix_properties()
	{
		assertProperties([1, 0, 0, 1], 1, 1, 0);
		assertProperties([-1, 0, 0, 1], -1, 1, 0);
		assertProperties([1, 0, 0, -1], 1, -1, 0);
		assertProperties([-1, 0, 0, -1], 1, 1, 180);
		assertProperties([-2, 0, 0, -0.5], 2, 0.5, 180);
		assertProperties([0, 1, -1, 0], 1, 1, 90);
		assertProperties([0, -1, 1, 0], 1, 1, -90);
		assertProperties([0, 1, 1, 0], 1, -1, 90);

		// Skewed
		assertProperties([2, 0, 4, 3], 2, 5, 0);
		assertProperties([3, 4, 0, 2], 5, 2, 53.13);
		assertProperties([3, 4, -3, 4], 5, 5, 53.13);

		// Mirrored and turned or skewed
		assertProperties([-3, 4, 4, 3], 5, -5, 126.87);
		assertProperties([3, -4, 3, -5], 5, -5.831, -53.13);
		assertProperties([3, -4, 3, -3], 5, 4.243, -53.13);
		assertProperties([-1, 0, 4, 3], 1, -5, 180);
		assertProperties([-3, -4, -4, 3], 5, -5, -126.87);

		// The axes in one line, or without a length
		assertProperties([1, 1, 1, 1], 1.414, 1.414, 45);
		assertProperties([0, 0, 0, 1], 0, 1, 0);
		assertProperties([1, 0, 0, 0], 1, 0, 0);
		assertProperties([-1, 0, 0, 0], 1, 0, 180);
		assertProperties([3, 4, 0, 0], 5, 0, 53.13);
		assertProperties([0, 0, 0, 0], 0, 0, 0);
	}

	/**
		Each property changes its own part of the matrix, and the angle between the axes stays.
	**/
	public function test_matrix_setProperties()
	{
		function rotate(value:Float):Sprite->Void return function(sprite) sprite.rotation = value;
		function scaleX(value:Float):Sprite->Void return function(sprite) sprite.scaleX = value;
		function scaleY(value:Float):Sprite->Void return function(sprite) sprite.scaleY = value;

		assertChanged([3, 4, 0, 5], rotate(0), [5, 0, 4, 3]);
		assertChanged([3, 4, 0, 5], rotate(90), [0, 5, -3, 4]);
		assertChanged([2, 0, 4, 3], rotate(0), [2, 0, 4, 3]);
		assertChanged([2, 0, 4, 3], rotate(90), [0, 2, -3, 4]);
		assertChanged([-3, 4, 4, 3], rotate(0), [5, 0, 0, -5]);
		assertChanged([-1, 0, 4, 3], rotate(0), [1, 0, -4, -3]);
		assertChanged([-1, 0, 0, -1], rotate(0), [1, 0, 0, 1]);
		assertChanged([0, 1, 1, 0], rotate(0), [1, 0, 0, -1]);
		assertChanged([-1, 0, 0, 1], rotate(90), [0, -1, -1, 0]);

		assertChanged([3, 4, 0, 5], scaleX(10), [6, 8, 0, 5]);
		assertChanged([3, 4, 0, 5], scaleX(-10), [-6, -8, 0, 5]);
		assertChanged([2, 0, 4, 3], scaleX(1), [1, 0, 4, 3]);
		assertChanged([-3, 4, 4, 3], scaleX(10), [-6, 8, 4, 3]);
		assertChanged([-1, 0, 0, -1], scaleX(2), [-2, 0, 0, -1]);

		assertChanged([3, 4, 0, 5], scaleY(10), [3, 4, 0, 10]);
		assertChanged([2, 0, 4, 3], scaleY(10), [2, 0, 8, 6]);
		assertChanged([2, 0, 4, 3], scaleY(-10), [2, 0, -8, -6]);
		assertChanged([-3, 4, 4, 3], scaleY(5), [-3, 4, -4, -3]);
		assertChanged([1, 0, 0, -1], scaleY(1), [1, 0, 0, 1]);
		assertChanged([-1, 0, 0, -1], scaleY(2), [-1, 0, 0, -2]);

		// An axis that has no length gets one
		assertChanged([0, 0, 0, 1], scaleX(1), [1, 0, 0, 1]);
		assertChanged([1, 0, 0, 0], scaleY(1), [1, 0, 0, 1]);
		assertChanged([0, 1, 0, 0], scaleY(1), [0, 1, -1, 0]);
		assertChanged([0, 0, 0, 0], scaleX(1), [1, 0, 0, 0]);
	}

	/**
		A scale of 0 and any number of turns leave the angle between the axes as it was, and a new matrix brings its own.
	**/
	public function test_matrix_keepsSkew()
	{
		assertChanged([3, 4, 0, 5], function(sprite)
		{
			sprite.scaleX = 0;
			sprite.scaleY = 0;
			sprite.rotation = 0;
			sprite.scaleX = 5;
			sprite.scaleY = 5;
		}, [5, 0, 4, 3]);
		assertChanged([3, 4, 0, 5], function(sprite)
		{
			for (i in 0...1000) sprite.rotation += 7;
			sprite.rotation = 0;
		}, [5, 0, 4, 3]);
		assertChanged([3, 4, 0, 5], function(sprite)
		{
			sprite.transform.matrix = new Matrix(1, 0, 0, 1);
			sprite.rotation = 90;
		}, [0, 1, -1, 0]);
		assertChanged([3, 4, 0, 5], function(sprite)
		{
			sprite.z = 1;
			sprite.transform.matrix3D = null;
			sprite.transform.matrix = new Matrix(3, 4, 0, 5);
			sprite.rotation = 0;
		}, [5, 0, 4, 3]);
	}

	/**
		What the components of Flash do when they are made: they put their rotation aside, and set it again.
	**/
	public function test_matrix_rotationPutAside()
	{
		function putAside(sprite:Sprite):Void
		{
			var rotation = sprite.rotation;
			sprite.rotation = 0;
			sprite.scaleX = 1;
			sprite.scaleY = 1;
			sprite.rotation = rotation;
		}
		assertChanged([-1, 0, 0, -1], putAside, [-1, 0, 0, -1]);
		assertChanged([0, 1, -1, 0], putAside, [0, 1, -1, 0]);
		assertChanged([0, 1, 1, 0], putAside, [0, 1, -1, 0]);
		assertChanged([-3, 0.03, -0.03, -3], putAside, [-1, 0.01, -0.01, -1]);
	}

	/**
		A matrix that comes from the properties gives them back, or others that make the same matrix.
	**/
	public function test_matrix_setAgain()
	{
		function assertAgain(scaleX:Float, scaleY:Float, rotation:Float, newScaleX:Float, newScaleY:Float, newRotation:Float,
				?position:haxe.PosInfos):Void
		{
			var sprite = new Sprite();
			sprite.scaleX = scaleX;
			sprite.scaleY = scaleY;
			sprite.rotation = rotation;
			var matrix = sprite.transform.matrix;
			sprite.transform.matrix = new Matrix();
			sprite.transform.matrix = matrix;
			assertNear([newScaleX, newScaleY, newRotation], [sprite.scaleX, sprite.scaleY, sprite.rotation], position);
			assertMatrix([matrix.a, matrix.b, matrix.c, matrix.d], sprite, position);
		}
		assertAgain(1, 1, 30, 1, 1, 30);
		assertAgain(1, 1, 180, 1, 1, 180);
		assertAgain(1, 1, -180, 1, 1, 180);
		assertAgain(1, -1, 30, 1, -1, 30);
		assertAgain(-1, 1, 30, 1, -1, -150);
		assertAgain(-1, -1, 30, 1, 1, -150);
		assertAgain(1, -1, 180, -1, 1, 0);
		assertAgain(-1, 1, 180, 1, -1, 0);
		assertAgain(-1, 1, 0, -1, 1, 0);
	}

	private function assertProperties(matrix:Array<Float>, scaleX:Float, scaleY:Float, rotation:Float, ?position:haxe.PosInfos):Void
	{
		var sprite = new Sprite();
		sprite.transform.matrix = new Matrix(matrix[0], matrix[1], matrix[2], matrix[3]);
		assertNear([scaleX, scaleY, rotation], [sprite.scaleX, sprite.scaleY, sprite.rotation], position);
	}

	private function assertChanged(matrix:Array<Float>, change:Sprite->Void, expected:Array<Float>, ?position:haxe.PosInfos):Void
	{
		var sprite = new Sprite();
		sprite.transform.matrix = new Matrix(matrix[0], matrix[1], matrix[2], matrix[3]);
		change(sprite);
		assertMatrix(expected, sprite, position);
	}

	private function assertMatrix(expected:Array<Float>, sprite:Sprite, position:haxe.PosInfos):Void
	{
		var matrix = sprite.transform.matrix;
		assertNear(expected, [matrix.a, matrix.b, matrix.c, matrix.d], position);
	}

	private function assertNear(expected:Array<Float>, actual:Array<Float>, position:haxe.PosInfos):Void
	{
		// Flash takes its sines from a table, so its matrices are up to 0.5 % off
		var tolerance = #if flash 0.05 #else 0.001 #end;
		var isNear = true;
		for (i in 0...expected.length)
		{
			if (!(Math.abs(expected[i] - actual[i]) <= tolerance)) isNear = false;
		}
		Assert.isTrue(isNear, "expected " + expected + " but it is " + actual, position);
	}
}
