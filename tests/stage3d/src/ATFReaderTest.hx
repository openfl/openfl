package;

#if !flash
import openfl.display3D._internal.ATFReader;
import openfl.errors.IllegalOperationError;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
#end
import utest.Assert;
import utest.Test;

class ATFReaderTest extends Test
{
	#if !flash
	// A file of version 0, with a block of one byte more for each level in the first of the three formats
	private function getFile(log2Width:Int, log2Height:Int, levels:Int):ByteArray
	{
		var blocks = new ByteArray();
		for (level in 0...levels)
		{
			writeUInt24(blocks, level + 1);
			for (i in 0...level + 1) blocks.writeByte(level);
			writeUInt24(blocks, 0);
			writeUInt24(blocks, 0);
		}

		var file = new ByteArray();
		file.writeUTFBytes("ATF");
		writeUInt24(file, 4 + blocks.length);
		file.writeByte(3); // compressed blocks alone, without alpha
		file.writeByte(log2Width);
		file.writeByte(log2Height);
		file.writeByte(levels);
		file.writeBytes(blocks);
		return file;
	}

	private function writeUInt24(bytes:ByteArray, value:Int):Void
	{
		bytes.writeByte(value >> 16);
		bytes.writeByte(value >> 8);
		bytes.writeByte(value);
	}

	private function read(log2Width:Int, log2Height:Int, levels:Int):Array<String>
	{
		var result = [];
		var reader = new ATFReader(getFile(log2Width, log2Height, levels), 0);
		Assert.isFalse(reader.readHeader(1 << log2Width, 1 << log2Height, false));
		reader.readTextures(function(side, level, gpuFormat, width, height, blockLength, bytes)
		{
			result.push('$level: ${width}x$height, $blockLength of ${bytes.get(0)}');
		});
		return result;
	}

	public function test_levels()
	{
		Assert.same(["0: 4x4, 1 of 0", "1: 2x2, 2 of 1", "2: 1x1, 3 of 2"], read(2, 2, 3));
	}

	public function test_levelsOfATextureThatIsNotSquare()
	{
		Assert.same(["0: 8x2, 1 of 0", "1: 4x1, 2 of 1", "2: 2x1, 3 of 2", "3: 1x1, 4 of 3"], read(3, 1, 4));
		Assert.same(["0: 2x8, 1 of 0", "1: 1x4, 2 of 1", "2: 1x2, 3 of 2", "3: 1x1, 4 of 3"], read(1, 3, 4));
	}

	// A file of version 2 with one block, which has 4 bytes and says that it has this many
	private function readBlock(length:UInt):Int
	{
		var file = new ByteArray();
		file.endian = Endian.BIG_ENDIAN;
		file.writeUTFBytes("ATF");
		for (byte in [0, 0, 1, 0xFF, 2, 0, 0, 0, 24, 3, 2, 2, 1]) file.writeByte(byte);
		file.writeUnsignedInt(length);
		for (i in 0...4) file.writeByte(i);
		for (i in 0...8) file.writeByte(0);

		var result = -1;
		var reader = new ATFReader(file, 0);
		reader.readHeader(4, 4, false);
		reader.readTextures(function(side, level, gpuFormat, width, height, blockLength, bytes) if (gpuFormat == 0) result = bytes.length);
		return result;
	}

	public function test_blockLengthBehindTheEnd()
	{
		Assert.equals(4, readBlock(4));

		// 12 bytes come after the length
		Assert.raises(function() readBlock(13), IllegalOperationError);
		Assert.raises(function() readBlock(0x7FFFFFFF), IllegalOperationError);
		Assert.raises(function() readBlock(0x80000000), IllegalOperationError);
		// with the position these are small numbers again
		Assert.raises(function() readBlock(0xFFFFFFEC), IllegalOperationError);
		Assert.raises(function() readBlock(0xFFFFFFFF), IllegalOperationError);
	}
	#else
	@Ignored
	public function test_levels() {}
	#end
}
