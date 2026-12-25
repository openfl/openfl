package;

#if (!flash && sys)
import haxe.io.BytesOutput;
import openfl.desktop.NativeProcess;
import openfl.errors.Error;
import openfl.errors.RangeError;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Test;

class NativeProcessTest extends Test
{
	public function test_standardInput_writeMultiByte():Void
	{
		var process = new NativeProcess();
		Assert.raises(function() process.standardInput.writeMultiByte("a", "us-ascii"), Error);

		// what a program that runs would get
		var output = new BytesOutput();
		@:privateAccess process.__standardInput.output = output;
		process.standardInput.writeMultiByte("aé", "windows-1252");
		process.standardInput.writeMultiByte("", "windows-1252");
		process.standardInput.writeMultiByte("é", "utf-8");
		process.standardInput.writeMultiByte("é", "unicode");
		Assert.equals("61e9c3a9e900", output.getBytes().toHex());
	}

	// StringTools.rpad() takes a second and more for strings as long as these in C++
	private function repeat(text:String, times:Int):String
	{
		return [for (i in 0...times) text].join("");
	}

	// the bytes that these tests expect are those that a program gets from AIR 32

	public function test_standardInput_writeBoolean():Void
	{
		var process = new NativeProcess();
		Assert.raises(function() process.standardInput.writeBoolean(false), Error);

		var output = new BytesOutput();
		@:privateAccess process.__standardInput.output = output;
		process.standardInput.writeBoolean(false);
		process.standardInput.writeBoolean(true);
		Assert.equals("0001", output.getBytes().toHex());
	}

	public function test_standardInput_writeShort():Void
	{
		var process = new NativeProcess();
		Assert.raises(function() process.standardInput.writeShort(1), Error);

		var output = new BytesOutput();
		@:privateAccess process.__standardInput.output = output;
		process.standardInput.endian = BIG_ENDIAN;
		// only the low 16 bits count
		for (value in [1, 40000, -40000, 70000, -1])
		{
			process.standardInput.writeShort(value);
		}
		process.standardInput.endian = LITTLE_ENDIAN;
		process.standardInput.writeShort(40000);
		Assert.equals("0001" + "9c40" + "63c0" + "1170" + "ffff" + "409c", output.getBytes().toHex());
	}

	public function test_standardInput_writeBytes():Void
	{
		var bytes = new ByteArray();
		for (value in 1...5)
		{
			bytes.writeByte(value);
		}

		var process = new NativeProcess();
		Assert.raises(function() process.standardInput.writeBytes(bytes), Error);

		// a length of 0 is everything from the offset on
		for (expected in [
			{offset: 0, length: 0, hex: "01020304"},
			{offset: 1, length: 0, hex: "020304"},
			{offset: 4, length: 0, hex: ""},
			{offset: 1, length: 2, hex: "0203"}
		])
		{
			var output = new BytesOutput();
			@:privateAccess process.__standardInput.output = output;
			process.standardInput.writeBytes(bytes, expected.offset, expected.length);
			Assert.equals(expected.hex, output.getBytes().toHex());
		}

		var output = new BytesOutput();
		@:privateAccess process.__standardInput.output = output;
		process.standardInput.writeBytes(bytes);
		process.standardInput.writeBytes(new ByteArray());
		Assert.equals("01020304", output.getBytes().toHex());
	}

	public function test_standardInput_writeUTF():Void
	{
		var process = new NativeProcess();
		Assert.raises(function() process.standardInput.writeUTF("a"), Error);

		var output = new BytesOutput();
		@:privateAccess process.__standardInput.output = output;
		process.standardInput.endian = BIG_ENDIAN;
		process.standardInput.writeUTF("a\u00e9b");
		process.standardInput.writeUTF("");
		process.standardInput.endian = LITTLE_ENDIAN;
		process.standardInput.writeUTF("a\u00e9b");
		Assert.equals("000461c3a962" + "0000" + "040061c3a962", output.getBytes().toHex());
	}

	public function test_standardInput_writeUTF_longStrings():Void
	{
		var process = new NativeProcess();
		var output = new BytesOutput();
		@:privateAccess process.__standardInput.output = output;
		process.standardInput.endian = BIG_ENDIAN;
		// 65536 bytes are too many, and nothing of them is written
		Assert.raises(function() process.standardInput.writeUTF(repeat("a", 65536)), RangeError);
		Assert.raises(function() process.standardInput.writeUTF(repeat("\u00e9", 32768)), RangeError);
		process.standardInput.writeUTF(repeat("a", 40000));
		var bytes = output.getBytes();
		Assert.equals(40002, bytes.length);
		Assert.equals("9c4061", bytes.sub(0, 3).toHex());
	}

	public function test_standardInput_writeObject_json():Void
	{
		var process = new NativeProcess();
		var output = new BytesOutput();
		@:privateAccess process.__standardInput.output = output;
		process.standardInput.endian = BIG_ENDIAN;
		process.standardInput.objectEncoding = JSON;
		process.standardInput.writeObject("a\u00e9b");
		// the quotes are JSON's
		Assert.equals("0006" + "2261c3a96222", output.getBytes().toHex());
	}
}
#end
