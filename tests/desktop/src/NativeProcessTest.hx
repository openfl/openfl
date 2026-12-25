package;

#if (!flash && sys)
import haxe.io.BytesOutput;
import openfl.desktop.NativeProcess;
import openfl.errors.Error;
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
}
#end
