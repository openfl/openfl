package;

import haxe.Constraints.Function;
import openfl.errors.RangeError;
import openfl.geom.Matrix3D;
import openfl.geom.Orientation3D;
import openfl.geom.Vector3D;
import openfl.Vector;
import utest.Assert;
import utest.Test;

// With openfl_vector_range_errors, which this group defines, a Vector throws the RangeErrors Flash Player and AIR
// throw: every case and message here is what AIR 32 gives for the same operation. Each case runs on Vectors of
// Int, Float, Bool, Function and String, as OpenFL keeps each kind in a class of its own; the cases are generic
// functions, so that each kind is tested through its own type.
class VectorRangeErrorTest extends Test
{
	private static var f1:Function = function() {};
	private static var f2:Function = function() {};

	public function test_get()
	{
		getCases(1, 2);
		getCases(1.5, 2.5);
		getCases(true, false);
		getCases(f1, f2);
		getCases("a", "b");
	}

	public function test_set()
	{
		setCases(1, 2);
		setCases(1.5, 2.5);
		setCases(true, false);
		setCases(f1, f2);
		setCases("a", "b");
	}

	public function test_fixedIndex()
	{
		fixedIndexCases(1, 2);
		fixedIndexCases(1.5, 2.5);
		fixedIndexCases(true, false);
		fixedIndexCases(f1, f2);
		fixedIndexCases("a", "b");
	}

	public function test_fixedLength()
	{
		fixedLengthCases(1, 2);
		fixedLengthCases(1.5, 2.5);
		fixedLengthCases(true, false);
		fixedLengthCases(f1, f2);
		fixedLengthCases("a", "b");
	}

	public function test_fixedSplice()
	{
		fixedSpliceCases(1, 2);
		fixedSpliceCases(1.5, 2.5);
		fixedSpliceCases(true, false);
		fixedSpliceCases(f1, f2);
		fixedSpliceCases("a", "b");
	}

	public function test_removeAt()
	{
		removeAtCases(1, 2);
		removeAtCases(1.5, 2.5);
		removeAtCases(true, false);
		removeAtCases(f1, f2);
		removeAtCases("a", "b");
	}

	public function test_insertAt()
	{
		insertAtCases(1, 2);
		insertAtCases(1.5, 2.5);
		insertAtCases(true, false);
		insertAtCases(f1, f2);
		insertAtCases("a", "b");
	}

	public function test_growable()
	{
		growableCases(1, 2);
		growableCases(1.5, 2.5);
		growableCases(true, false);
		growableCases(f1, f2);
		growableCases("a", "b");
	}

	public function test_emptyPopAndShift()
	{
		// pop() and shift() of an empty Vector that is not fixed throw nothing
		var ints = new Vector<Int>();
		ints.pop();
		ints.shift();
		var objects = new Vector<String>();
		Assert.isNull(objects.pop());
		Assert.isNull(objects.shift());
		Assert.equals(0, objects.length);
	}

	#if !flash
	public function test_decomposeToOutput()
	{
		// OpenFL's own code reads no Vector past its end: decomposeToOutput() fills an output Vector that is
		// empty or short
		var matrix = new Matrix3D();
		matrix.appendTranslation(1, 2, 3);
		var output = matrix.decomposeToOutput(Orientation3D.EULER_ANGLES, new Vector<Vector3D>());
		Assert.equals(3, output.length);
		Assert.equals(1.0, output[0].x);

		var short = new Vector<Vector3D>();
		short.push(new Vector3D(9, 9, 9));
		output = matrix.decomposeToOutput(Orientation3D.EULER_ANGLES, short);
		Assert.equals(3, output.length);
		Assert.equals(3.0, output[0].z);
	}
	#end

	public function test_errorClass()
	{
		var v = new Vector<Int>(1);
		try
		{
			// returned to a variable, as Flash's compiler leaves out a read nobody uses
			var value = v[1];
			Assert.fail("no error, but " + value);
		}
		catch (e:RangeError)
		{
			Assert.equals("RangeError", e.name);
			Assert.equals("RangeError: Error #1125: The index 1 is out of range 1.", Std.string(e));
		}
	}

	@:generic private static function getCases<T>(a:T, b:T):Void
	{
		var v = Vector.ofArray([a, b, a]);
		Assert.equals(a, v[2]);
		assertIndexError(3, 3, function():Dynamic return v[3]);
		assertIndexError(4, 3, function():Dynamic return v[4]);
		assertIndexError(-1, 3, function():Dynamic return v[-1]);

		var empty = Vector.ofArray(([] : Array<T>));
		assertIndexError(0, 0, function():Dynamic return empty[0]);
	}

	@:generic private static function setCases<T>(a:T, b:T):Void
	{
		var v = Vector.ofArray([a, a, a]);
		v[2] = b;
		Assert.equals(b, v[2]);

		// written at its length, a Vector that is not fixed grows by one
		v[3] = b;
		Assert.equals(4, v.length);
		Assert.equals(b, v[3]);

		assertIndexError(5, 4, function():Dynamic return v[5] = a);
		assertIndexError(-1, 4, function():Dynamic return v[-1] = a);
		Assert.equals(4, v.length);
	}

	@:generic private static function fixedIndexCases<T>(a:T, b:T):Void
	{
		var v = Vector.ofArray([a, a, a]);
		v.fixed = true;
		v[2] = b;
		Assert.equals(b, v[2]);
		assertIndexError(3, 3, function():Dynamic return v[3] = b);
		assertIndexError(3, 3, function():Dynamic return v[3]);
		Assert.equals(3, v.length);

		var empty = Vector.ofArray(([] : Array<T>));
		empty.fixed = true;
		assertIndexError(0, 0, function():Dynamic return empty[0]);
		assertIndexError(0, 0, function():Dynamic return empty[0] = a);
	}

	@:generic private static function fixedLengthCases<T>(a:T, b:T):Void
	{
		var v = Vector.ofArray([a, b, a]);
		v.fixed = true;
		assertFixedError(function():Dynamic return v.push(a));
		assertFixedError(function():Dynamic return v.pop());
		assertFixedError(function():Dynamic return v.shift());
		assertFixedError(function():Dynamic
		{
			v.unshift(a);
			return null;
		});
		#if (!flash || flash19)
		// Flash has these two from SWF version 30 on, and before that OpenFL makes them of splice()
		assertFixedError(function():Dynamic
		{
			v.insertAt(0, a);
			return null;
		});
		assertFixedError(function():Dynamic return v.removeAt(0));
		#end
		assertFixedError(function():Dynamic return v.length = 5);
		// even to the length it has
		assertFixedError(function():Dynamic return v.length = 3);
		Assert.equals(3, v.length);
		Assert.equals(b, v[1]);

		var empty = Vector.ofArray(([] : Array<T>));
		empty.fixed = true;
		assertFixedError(function():Dynamic return empty.pop());

		v.fixed = false;
		Assert.equals(4, v.push(a));
	}

	@:generic private static function growableCases<T>(a:T, b:T):Void
	{
		// a Vector that is not fixed changes its length freely, with the define set as without it
		var v = Vector.ofArray([a, b]);
		Assert.equals(b, v.pop());
		Assert.equals(1, v.length);
		v.unshift(b);
		Assert.equals(2, v.length);
		Assert.equals(b, v.shift());
		Assert.equals(a, v[0]);
		v.length = 3;
		Assert.equals(3, v.length);
		v.length = 1;
		Assert.equals(1, v.length);
		Assert.equals(a, v[0]);
	}

	@:generic private static function fixedSpliceCases<T>(a:T, b:T):Void
	{
		// AIR's splice() changes the length of a fixed Vector without an error
		var v = Vector.ofArray([a, b, a]);
		v.fixed = true;
		v.splice(0, 1);
		Assert.equals(2, v.length);
		Assert.equals(b, v[0]);

		#if (!flash && haxe_ver >= 4.2)
		// with new elements too, also where they make it longer
		var removed = v.splice(0, 1, a);
		Assert.equals(1, removed.length);
		Assert.equals(b, removed[0]);
		Assert.equals(2, v.length);
		Assert.equals(a, v[0]);
		v.splice(0, 0, b);
		Assert.equals(3, v.length);
		Assert.equals(b, v[0]);
		v.splice(3, 0, b, a);
		Assert.equals(5, v.length);
		Assert.equals(b, v[3]);
		Assert.equals(a, v[4]);
		Assert.isTrue(v.fixed);
		assertFixedError(function():Dynamic return v.push(a));
		#end
	}

	@:generic private static function removeAtCases<T>(a:T, b:T):Void
	{
		var v = Vector.ofArray([a, a, b]);
		#if (!flash || flash19)
		assertIndexError(3, 3, function():Dynamic return v.removeAt(3));
		#end
		Assert.equals(3, v.length);

		// a negative index counts from the end
		Assert.equals(b, v.removeAt(-1));
		Assert.equals(2, v.length);
		Assert.equals(a, v.removeAt(1));
		Assert.equals(1, v.length);

		#if (!flash || flash19)
		var empty = Vector.ofArray(([] : Array<T>));
		assertIndexError(0, 0, function():Dynamic return empty.removeAt(0));
		#end
	}

	@:generic private static function insertAtCases<T>(a:T, b:T):Void
	{
		// insertAt() takes any index: past the end it appends, and a negative one counts from the end
		var v = Vector.ofArray([a]);
		v.insertAt(4, b);
		Assert.equals(2, v.length);
		Assert.equals(b, v[1]);
		v.insertAt(-1, a);
		Assert.equals(3, v.length);
		Assert.equals(a, v[1]);
		Assert.equals(b, v[2]);
	}

	private static function assertIndexError(index:Int, length:Int, f:Void->Dynamic, ?pos:haxe.PosInfos):Void
	{
		assertRangeError(1125, "Error #1125: The index " + index + " is out of range " + length + ".", f, pos);
	}

	private static function assertFixedError(f:Void->Dynamic, ?pos:haxe.PosInfos):Void
	{
		assertRangeError(1126, "Error #1126: Cannot change the length of a fixed Vector.", f, pos);
	}

	private static function assertRangeError(id:Int, message:String, f:Void->Dynamic, pos:haxe.PosInfos):Void
	{
		try
		{
			f();
		}
		catch (e:RangeError)
		{
			Assert.equals(id, e.errorID, pos);
			Assert.equals(message, e.message, pos);
			return;
		}

		Assert.fail("no RangeError #" + id, pos);
	}
}
