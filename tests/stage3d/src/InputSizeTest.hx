package;

import openfl.display3D.Context3D;
import openfl.display3D.Context3DProgramType;
import openfl.display3D._internal.Context3DState;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import openfl.utils._internal.Float32Array;
#if lime_cffi
import openfl.display3D.Context3DTextureFormat;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
#end
import utest.Assert;
import utest.Test;

/**
	How many bytes a texture and the constants of a program need, and what happens with less: a program that went on in 9.6
	still does, while AIR 32 has an error for it.
**/
@:access(openfl.display3D.Context3D)
class InputSizeTest extends Test
{
	#if lime_cffi
	private var stub:Context3DStub;
	private var context:Context3D;

	public function setup():Void
	{
		stub = new Context3DStub();
		context = stub.context;
	}

	public function teardown():Void
	{
		stub.end();
	}

	private function getBytes(length:Int):ByteArray
	{
		var bytes = new ByteArray();
		for (i in 0...length) bytes.writeByte(1);
		return bytes;
	}

	// How many bytes OpenGL gets, and how many of them come from the ByteArray, which has to have them all
	private function getUpload(upload:Void->Void):Array<Int>
	{
		stub.gl.calls = [];
		stub.gl.lastPixels = null;
		upload();

		if (stub.gl.named("texImage2D").length == 0) return null;
		var pixels = stub.gl.lastPixels;
		var given = 0;
		for (i in 0...pixels.length)
		{
			if (pixels.get(i) == 1) given++;
			else if (pixels.get(i) != 0) Assert.fail("byte " + i + " comes from nowhere");
		}
		return [pixels.length, given];
	}

	// The size is enough. With less, 9.6 went on and drew what there is
	private function checkSize(size:Int, upload:ByteArray->Int->Void):Void
	{
		Assert.same([size, size], getUpload(function() upload(getBytes(size), 0)));
		Assert.same([size, size], getUpload(function() upload(getBytes(size + 3), 3)));

		Assert.same([size, size - 1], getUpload(function() upload(getBytes(size - 1), 0)));
		Assert.same([size, size - 1], getUpload(function() upload(getBytes(size), 1)));
		Assert.same([size, size >> 1], getUpload(function() upload(getBytes(size >> 1), 0)));
		Assert.same([size, 0], getUpload(function() upload(getBytes(size), size)));
		Assert.same([size, 0], getUpload(function() upload(getBytes(0), 0)));

		// there is nothing behind the end
		Assert.isNull(getUpload(function() upload(getBytes(size), size + 10)));

		Assert.raises(function() upload(null, 0), TypeError);
	}

	public function test_texture()
	{
		var texture = context.createTexture(8, 4, BGRA, false);
		checkSize(8 * 4 * 4, function(bytes, offset) texture.uploadFromByteArray(bytes, offset));
		checkSize(4 * 2 * 4, function(bytes, offset) texture.uploadFromByteArray(bytes, offset, 1));
		checkSize(2 * 1 * 4, function(bytes, offset) texture.uploadFromByteArray(bytes, offset, 2));
		checkSize(1 * 1 * 4, function(bytes, offset) texture.uploadFromByteArray(bytes, offset, 3));

		// there is no such level
		Assert.isNull(getUpload(function() texture.uploadFromByteArray(getBytes(4), 0, 4)));
	}

	// OpenFL takes 4 bytes for each pixel in these too, but a program with the 2 that Flash asks for has to go on
	public function test_packedFormats()
	{
		for (format in [Context3DTextureFormat.BGRA_PACKED, Context3DTextureFormat.BGR_PACKED])
		{
			var texture = context.createTexture(8, 4, format, false);
			checkSize(8 * 4 * 4, function(bytes, offset) texture.uploadFromByteArray(bytes, offset));
			Assert.same([8 * 4 * 4, 8 * 4 * 2], getUpload(function() texture.uploadFromByteArray(getBytes(8 * 4 * 2), 0)));

			var rectangle = context.createRectangleTexture(5, 3, format, false);
			Assert.same([5 * 3 * 4, 5 * 3 * 2], getUpload(function() rectangle.uploadFromByteArray(getBytes(5 * 3 * 2), 0)));

			var cube = context.createCubeTexture(8, format, false);
			Assert.same([8 * 8 * 4, 8 * 8 * 2], getUpload(function() cube.uploadFromByteArray(getBytes(8 * 8 * 2), 0, 1)));
		}
	}

	private function errorID(call:Void->Void):Int
	{
		try
		{
			call();
		}
		catch (e:RangeError)
		{
			return e.errorID;
		}
		return 0;
	}

	// This one is new in 9.7, and has the errors of AIR 32 from the start
	public function test_async()
	{
		for (format in [Context3DTextureFormat.BGRA, Context3DTextureFormat.BGRA_PACKED, Context3DTextureFormat.BGR_PACKED])
		{
			var size = 8 * 4 * (format == Context3DTextureFormat.BGRA ? 4 : 2);
			var texture = context.createTexture(8, 4, format, false);
			var rectangle = context.createRectangleTexture(8, 4, format, false);

			for (upload in [
				function(bytes, offset) texture.uploadFromByteArrayAsync(bytes, offset),
				function(bytes, offset) rectangle.uploadFromByteArrayAsync(bytes, offset)
			])
			{
				Assert.equals(0, errorID(function() upload(getBytes(size), 0)));
				Assert.equals(0, errorID(function() upload(getBytes(size + 3), 3)));
				Assert.equals(3669, errorID(function() upload(getBytes(size - 1), 0)));
				Assert.equals(3669, errorID(function() upload(getBytes(size), 1)));
				Assert.raises(function() upload(null, 0), TypeError);
			}
		}
	}

	public function test_rectangleTexture()
	{
		var texture = context.createRectangleTexture(5, 3, BGRA, false);
		checkSize(5 * 3 * 4, function(bytes, offset) texture.uploadFromByteArray(bytes, offset));
	}

	public function test_cubeTexture()
	{
		var texture = context.createCubeTexture(8, BGRA, false);
		checkSize(8 * 8 * 4, function(bytes, offset) texture.uploadFromByteArray(bytes, offset, 1));
		checkSize(4 * 4 * 4, function(bytes, offset) texture.uploadFromByteArray(bytes, offset, 1, 1));
	}

	private function getFloats(count:Int):ByteArray
	{
		var bytes = new ByteArray();
		bytes.endian = Endian.LITTLE_ENDIAN;
		for (i in 0...count) bytes.writeFloat(i + 1);
		return bytes;
	}

	private function setConstants(numRegisters:Int, bytes:ByteArray, offset:Int, firstRegister:Int = 1):Array<Float>
	{
		for (i in 0...context.__vertexConstants.length) context.__vertexConstants[i] = 0;
		context.setProgramConstantsFromByteArray(Context3DProgramType.VERTEX, firstRegister, numRegisters, bytes, offset);
		return [for (i in 0...24) context.__vertexConstants[i]];
	}

	// The first registers with these numbers, and 0 in the others
	private function getExpected(first:Int, numbers:Iterable<Float>):Array<Float>
	{
		var expected = [for (i in 0...24) 0.0];
		for (number in numbers) expected[first++] = number;
		return expected;
	}

	private function countTo(start:Int, end:Int):Array<Float>
	{
		return [for (i in start...end + 1) i];
	}

	public function test_constants()
	{
		// also before a program is set
		for (program in [null, stub.upload(context.createProgram(), "mov oc, fc0")])
		{
			context.setProgram(program);
			Assert.same(getExpected(4, countTo(1, 8)), setConstants(2, getFloats(8), 0));
			Assert.same(getExpected(4, countTo(5, 8)), setConstants(1, getFloats(8), 16));
			Assert.same(getExpected(4, countTo(1, 4)), setConstants(1, getFloats(8), 0));
			Assert.same(getExpected(0, []), setConstants(0, getFloats(8), 0));

			// 9.6 went on with too few bytes, and set what there is
			Assert.same(getExpected(4, countTo(1, 8)), setConstants(3, getFloats(8), 0));
			Assert.same(getExpected(4, countTo(2, 8)), setConstants(2, getFloats(8), 4));
			Assert.same(getExpected(4, countTo(1, 7)), setConstants(2, getFloats(7), 0));
			Assert.same(getExpected(0, []), setConstants(1, getFloats(8), 32));
			Assert.same(getExpected(0, []), setConstants(1, getFloats(8), 100));

			// a part of a number at the end
			for (length in [30, 33])
			{
				var bytes = getFloats(9);
				bytes.length = length;
				Assert.same(getExpected(4, countTo(1, length >> 2)), setConstants(2, bytes, 0));
			}
		}
	}

	public function test_constantsOfNothing()
	{
		// 9.6 did nothing before a program is set
		Assert.same(getExpected(0, []), setConstants(1, null, 0));
	}

	// AIR has an error for it, but OpenFL takes -1 for all registers that the bytes have
	public function test_constantsWithoutCount()
	{
		context.setProgram(stub.upload(context.createProgram(), "mov oc, fc0"));
		Assert.same(getExpected(4, countTo(1, 16)), setConstants(-1, getFloats(16), 0));
		Assert.same(getExpected(4, countTo(5, 16)), setConstants(-1, getFloats(16), 16));
		Assert.same(getExpected(4, countTo(1, 7)), setConstants(-1, getFloats(7), 0));
		Assert.same(getExpected(4, countTo(1, 3)), setConstants(-1, getFloats(3), 0));
		Assert.same(getExpected(0, []), setConstants(-1, getFloats(4), 16));
		Assert.same(getExpected(0, []), setConstants(-1, getFloats(4), 100));
	}

	// There are 256 registers for the vertex program and 200 for the fragment program
	public function test_constantsBehindTheLastRegister()
	{
		var constants = context.__vertexConstants;
		// something of ours behind the end, in place of what the memory holds there
		var longer = new Float32Array(256 * 4 + 40);
		context.__vertexConstants = new Float32Array(longer.buffer, 0, 256 * 4);

		for (numRegisters in [-1, 10])
		{
			setConstants(numRegisters, getFloats(40), 0, 254);
			Assert.same([0.0, 1, 5, 0, 0], [for (i in 253...258) longer[i * 4]]);
			setConstants(numRegisters, getFloats(40), 0, 256);
			Assert.same([0.0, 0, 0, 0, 0], [for (i in 253...258) longer[i * 4]]);
		}

		context.__vertexConstants = constants;
	}
	#elseif !flash
	// The buffer behind a ByteArray is longer than what was written, and its length isn't always that of whole numbers
	public function test_constants()
	{
		// there is no OpenGL, and without a program nothing is sent
		var context:Context3D = Type.createEmptyInstance(Context3D);
		context.__state = new Context3DState();

		for (length in 1...40)
		{
			var bytes = new ByteArray();
			bytes.endian = Endian.LITTLE_ENDIAN;
			for (i in 0...length) bytes.writeFloat(i + 1);

			for (numRegisters in [-1, 10])
			{
				context.__vertexConstants = new Float32Array(4 * 256);
				context.setProgramConstantsFromByteArray(Context3DProgramType.VERTEX, 0, numRegisters, bytes, 0);
				Assert.same([for (i in 0...44) i < length ? i + 1.0 : 0.0], [for (i in 0...44) context.__vertexConstants[i]]);
			}
		}
	}
	#else
	@Ignored
	public function test_constants() {}
	#end
}
