package;

#if lime_cffi
import openfl.display3D.Context3D;
import openfl.display3D.Context3DProgramType;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
#end
import utest.Assert;
import utest.Test;

/**
	How many bytes a texture and the constants of a program need. The errors are those of AIR 32.
**/
#if lime_cffi
@:access(openfl.display3D.Context3D)
#end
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
		bytes.length = length;
		return bytes;
	}

	private function errorID(call:Void->Void):Int
	{
		stub.gl.calls = [];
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

	// The size is enough, one byte less isn't, and neither is the same from the second byte on
	private function checkSize(size:Int, upload:ByteArray->Int->Void):Void
	{
		Assert.equals(0, errorID(function() upload(getBytes(size), 0)));
		Assert.equals(1, stub.gl.named("texImage2D").length);
		Assert.equals(0, errorID(function() upload(getBytes(size + 3), 3)));
		Assert.equals(1, stub.gl.named("texImage2D").length);

		Assert.equals(3669, errorID(function() upload(getBytes(size - 1), 0)));
		Assert.equals(3669, errorID(function() upload(getBytes(size), 1)));
		Assert.equals(3669, errorID(function() upload(getBytes(size), size + 10)));
		Assert.equals(0, stub.gl.named("texImage2D").length);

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
		Assert.equals(0, errorID(function() texture.uploadFromByteArray(getBytes(4), 0, 4)));
		Assert.equals(0, stub.gl.named("texImage2D").length);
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

	private function setConstants(numRegisters:Int, bytes:ByteArray, offset:Int):Array<Float>
	{
		for (i in 0...32) context.__vertexConstants[i] = 0;
		context.setProgramConstantsFromByteArray(Context3DProgramType.VERTEX, 1, numRegisters, bytes, offset);
		return [for (i in 0...6) context.__vertexConstants[i * 4]];
	}

	public function test_constants()
	{
		// also before a program is set
		for (program in [null, stub.upload(context.createProgram(), "mov oc, fc0")])
		{
			context.setProgram(program);
			Assert.same([0.0, 1, 5, 0, 0, 0], setConstants(2, getFloats(8), 0));
			Assert.same([0.0, 5, 0, 0, 0, 0], setConstants(1, getFloats(8), 16));
			Assert.same([0.0, 0, 0, 0, 0, 0], setConstants(0, getFloats(8), 0));

			Assert.equals(3669, errorID(function() setConstants(3, getFloats(8), 0)));
			Assert.equals(3669, errorID(function() setConstants(2, getFloats(8), 4)));
			Assert.equals(3669, errorID(function() setConstants(1, getFloats(8), 32)));
		}
	}

	// AIR has an error for it, but OpenFL takes -1 for all registers that the bytes have
	public function test_constantsWithoutCount()
	{
		context.setProgram(stub.upload(context.createProgram(), "mov oc, fc0"));
		Assert.same([0.0, 1, 5, 9, 13, 0], setConstants(-1, getFloats(16), 0));
		Assert.same([0.0, 5, 9, 13, 0, 0], setConstants(-1, getFloats(16), 16));
		Assert.same([0.0, 1, 0, 0, 0, 0], setConstants(-1, getFloats(7), 0));
		Assert.same([0.0, 0, 0, 0, 0, 0], setConstants(-1, getFloats(4), 16));
	}
	#else
	@Ignored
	public function test_size() {}
	#end
}
