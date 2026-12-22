package;

import openfl.errors.Error;
import openfl.errors.MemoryError;
import openfl.errors.RangeError;
import openfl.system.ApplicationDomain;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import utest.Assert;
import utest.Test;
#if target.threaded
import sys.thread.Lock;
import sys.thread.Thread;
#end

/**
	What ByteArray has for programs with several workers or threads. Expected
	values are what Adobe AIR 32 gives.
**/
class ByteArrayAtomicTest extends Test
{
	public function testAtomicCompareAndSwapIntAt():Void
	{
		var byteArray = new ByteArray(11);
		byteArray.position = 2;

		// Little endian, whatever the byte order of the ByteArray is
		for (endian in [Endian.BIG_ENDIAN, Endian.LITTLE_ENDIAN])
		{
			byteArray.endian = endian;
			Assert.equals(0, byteArray.atomicCompareAndSwapIntAt(4, 0, 0x01020304));

			for (i in 0...11)
			{
				Assert.equals(i >= 4 && i < 8 ? 8 - i : 0, byteArray[i]);
			}

			Assert.equals(0x01020304, byteArray.atomicCompareAndSwapIntAt(4, 0, 5));
			Assert.equals(4, byteArray[4]);
			Assert.equals(0x01020304, byteArray.atomicCompareAndSwapIntAt(4, 0x01020304, -2));
			Assert.equals(0xFE, byteArray[4]);
			Assert.equals(0xFF, byteArray[7]);
			Assert.equals(-2, byteArray.atomicCompareAndSwapIntAt(4, -2, 0x80000000));
			Assert.equals(0x80, byteArray[7]);
			Assert.isTrue(byteArray.atomicCompareAndSwapIntAt(4, 0x80000000, 0) < 0);
			Assert.equals(0, byteArray[7]);
		}

		Assert.equals(0, byteArray.atomicCompareAndSwapIntAt(0, 0, 1));
		Assert.equals(1, byteArray[0]);
		Assert.equals(2, byteArray.position);
		Assert.equals(11, byteArray.length);
	}

	public function testAtomicCompareAndSwapIntAtInvalidIndex():Void
	{
		// The last index with four bytes is 7, but that and 5 are not multiples of 4, and 8 has only three bytes
		assertInvalidIndex(11, [-2147483648, -4, -1, 1, 2, 3, 5, 6, 7, 8, 9, 12, 2147483647]);
		assertInvalidIndex(3, [0]);
		assertInvalidIndex(0, [-4, 0]);
		Assert.equals(0, new ByteArray(4).atomicCompareAndSwapIntAt(0, 0, 1));
	}

	private function assertInvalidIndex(length:Int, indices:Array<Int>):Void
	{
		var byteArray = new ByteArray(length);

		for (index in indices)
		{
			try
			{
				byteArray.atomicCompareAndSwapIntAt(index, 0, 1);
				Assert.fail("no error at " + index);
			}
			catch (e:RangeError)
			{
				Assert.equals("Error #1506: The specified range is invalid.", (e : Error).message);
				Assert.equals(1506, e.errorID);
			}
		}

		Assert.equals(length, byteArray.length);
	}

	public function testAtomicCompareAndSwapLength():Void
	{
		var byteArray = new ByteArray();
		byteArray.writeUTFBytes("abcdefgh");
		byteArray.position = 6;

		Assert.equals(8, byteArray.atomicCompareAndSwapLength(5, 2));
		Assert.equals(8, byteArray.atomicCompareAndSwapLength(-1, 2));
		Assert.equals(8, byteArray.length);

		Assert.equals(8, byteArray.atomicCompareAndSwapLength(8, 8));
		Assert.equals(8, byteArray.length);
		Assert.equals(6, byteArray.position);

		Assert.equals(8, byteArray.atomicCompareAndSwapLength(8, 3));
		Assert.equals("abc", byteArray.toString());
		Assert.equals(3, byteArray.position);

		Assert.equals(3, byteArray.atomicCompareAndSwapLength(3, 20));
		Assert.equals(20, byteArray.length);
		Assert.equals(0, byteArray[19]);
		Assert.equals(3, byteArray.position);

		Assert.equals(20, byteArray.atomicCompareAndSwapLength(20, 0));
		Assert.equals(0, byteArray.length);
		Assert.equals(0, byteArray.position);
	}

	public function testAtomicCompareAndSwapLengthNegative():Void
	{
		var byteArray = new ByteArray(4);
		Assert.equals(4, byteArray.atomicCompareAndSwapLength(5, -2));

		try
		{
			byteArray.atomicCompareAndSwapLength(4, -1);
			Assert.fail();
		}
		catch (e:MemoryError)
		{
			Assert.equals("Error #1000: The system is out of memory.", (e : Error).message);
			Assert.equals(1000, e.errorID);
		}

		Assert.equals(4, byteArray.length);
	}

	public function testAtomicCompareAndSwapLengthDomainMemory():Void
	{
		var byteArray = new ByteArray(2048);
		var domain = ApplicationDomain.currentDomain;
		domain.domainMemory = byteArray;

		// Even if the length is not the one expected
		for (expected in [2048, 2047])
		{
			try
			{
				byteArray.atomicCompareAndSwapLength(expected, 1023);
				Assert.fail();
			}
			catch (e:RangeError)
			{
				Assert.fail();
			}
			catch (e:Error)
			{
				Assert.equals("Error #1506: The specified range is invalid.", e.message);
				Assert.equals(1506, e.errorID);
			}
		}

		Assert.equals(2048, byteArray.atomicCompareAndSwapLength(2048, 1024));
		Assert.equals(1024, byteArray.length);
		domain.domainMemory = null;
		Assert.equals(1024, byteArray.atomicCompareAndSwapLength(1024, 1023));
		Assert.equals(1023, byteArray.length);
	}

	#if target.threaded
	public function testAtomicWithThreads():Void
	{
		var counter = new ByteArray(8);
		var stack = new ByteArray();
		var done = new Lock();

		for (i in 0...4)
		{
			Thread.create(function()
			{
				for (j in 0...2000)
				{
					var value = 0;

					while (true)
					{
						var found = counter.atomicCompareAndSwapIntAt(4, value, value + 1);
						if (found == value) break;
						value = found;
					}

					while (true)
					{
						var found = stack.atomicCompareAndSwapLength(value, value + 1);
						if (found == value) break;
						value = found;
					}
				}

				done.release();
			});
		}

		for (i in 0...4)
		{
			Assert.isTrue(done.wait(20));
		}

		Assert.equals(8000, counter.atomicCompareAndSwapIntAt(4, -1, 0));
		Assert.equals(8000, stack.length);
	}
	#end

	public function testShareable():Void
	{
		var byteArray = new ByteArray();
		Assert.isFalse(byteArray.shareable);
		byteArray.shareable = false;
		Assert.isFalse(byteArray.shareable);
		byteArray.shareable = true;
		Assert.isTrue(byteArray.shareable);

		// It stays so
		byteArray.shareable = false;
		Assert.isTrue(byteArray.shareable);
		byteArray.writeUTFBytes("abc");
		byteArray.clear();
		Assert.isTrue(byteArray.shareable);

		// A copy of it is not
		byteArray.writeUTFBytes("abcd");
		var copy = new ByteArray();
		copy.writeBytes(byteArray);
		Assert.isFalse(copy.shareable);

		// It works as any other
		Assert.equals(0x64636261, byteArray.atomicCompareAndSwapIntAt(0, 0x64636261, 0x65));
		Assert.equals(0x65, byteArray[0]);
		Assert.equals(4, byteArray.atomicCompareAndSwapLength(4, 1));
		Assert.equals("e", byteArray.toString());
	}
}
