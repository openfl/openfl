package;

import openfl.errors.Error;
import openfl.Lib;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives.
**/
class LibTest extends Test
{
	private function assertUnescaped(expected:Array<Int>, value:String):Void
	{
		var result = Lib.unescapeMultiByte(value);
		var bytes = new ByteArray();
		bytes.writeUTFBytes(result);
		var expectedBytes = new ByteArray();
		for (code in expected)
		{
			// as UTF-8, so that it is the same on targets with other strings
			if (code < 0x80)
			{
				expectedBytes.writeByte(code);
			}
			else if (code < 0x800)
			{
				expectedBytes.writeByte(0xC0 | code >> 6);
				expectedBytes.writeByte(0x80 | (code & 0x3F));
			}
			else if (code < 0x10000)
			{
				expectedBytes.writeByte(0xE0 | code >> 12);
				expectedBytes.writeByte(0x80 | (code >> 6 & 0x3F));
				expectedBytes.writeByte(0x80 | (code & 0x3F));
			}
			else
			{
				expectedBytes.writeByte(0xF0 | code >> 18);
				expectedBytes.writeByte(0x80 | (code >> 12 & 0x3F));
				expectedBytes.writeByte(0x80 | (code >> 6 & 0x3F));
				expectedBytes.writeByte(0x80 | (code & 0x3F));
			}
		}
		Assert.equals(hex(expectedBytes), hex(bytes), value + ": " + hex(bytes));
	}

	private function hex(bytes:ByteArray):String
	{
		var result = "";
		for (i in 0...bytes.length)
		{
			result += StringTools.hex(bytes[i], 2);
		}
		return result;
	}

	public function test_escapeMultiByte()
	{
		Assert.equals("", Lib.escapeMultiByte(""));
		Assert.equals("azAZ09", Lib.escapeMultiByte("azAZ09"));
		Assert.equals("%60%7B%40%5B%2F%3A", Lib.escapeMultiByte("`{@[/:"));
		Assert.equals("a%20b", Lib.escapeMultiByte("a b"));
		Assert.equals("%2541", Lib.escapeMultiByte("%41"));
		Assert.equals("%2D%5F%2E%21%7E%2A%27%28%29%23%24%2C%3B%5D%7D%7C%5C%5E%22%3C%3E", Lib.escapeMultiByte("-_.!~*'()#$,;]}|\\^\"<>"));
		Assert.equals("%0A%0D%09", Lib.escapeMultiByte("\n\r\t"));
		Assert.equals("%C3%A9", Lib.escapeMultiByte("é"));
		Assert.equals("%E2%82%AC", Lib.escapeMultiByte("€"));
		Assert.equals("%F0%9F%98%80", Lib.escapeMultiByte("😀"));
		Assert.equals("null", Lib.escapeMultiByte(null));
	}

	public function test_escapeMultiByte_zero()
	{
		Assert.equals("a", Lib.escapeMultiByte("a" + String.fromCharCode(0) + "b"));
	}

	public function test_unescapeMultiByte()
	{
		Assert.equals("", Lib.unescapeMultiByte(""));
		Assert.equals("abc", Lib.unescapeMultiByte("abc"));
		Assert.equals("a b", Lib.unescapeMultiByte("a%20b"));
		Assert.equals("a+b", Lib.unescapeMultiByte("a+b"));
		Assert.equals("é", Lib.unescapeMultiByte("%C3%A9"));
		Assert.equals("é", Lib.unescapeMultiByte("%c3%a9"));
		Assert.equals("é", Lib.unescapeMultiByte("é"));
		Assert.equals("éé", Lib.unescapeMultiByte("%C3%A9é"));
		// what starts no character, though as many bytes follow as after F0
		#if !flash
		// Flash Player gives two halves of a character above the last one there is
		Assert.equals("\u00F5\u0080\u0080\u0080", Lib.unescapeMultiByte("%F5%80%80%80"));
		#end
		Assert.equals("\u0080\u0080\u0080\u0080", Lib.unescapeMultiByte("%80%80%80%80"));
		Assert.equals("€", Lib.unescapeMultiByte("%E2%82%AC"));
		Assert.equals("😀", Lib.unescapeMultiByte("%F0%9F%98%80"));
		Assert.equals("A1", Lib.unescapeMultiByte("%411"));
		Assert.equals("null", Lib.unescapeMultiByte(null));
	}

	public function test_unescapeMultiByte_not_hexadecimal()
	{
		Assert.equals("z", Lib.unescapeMultiByte("%zz"));
		Assert.equals("zabc", Lib.unescapeMultiByte("%zzabc"));
		Assert.equals("abc", Lib.unescapeMultiByte("%4xabc"));
		Assert.equals("ab", Lib.unescapeMultiByte("a%4gb"));
		Assert.equals("ab", Lib.unescapeMultiByte("a%4Gb"));
		Assert.equals("ab", Lib.unescapeMultiByte("a%4@b"));
		Assert.equals("ab", Lib.unescapeMultiByte("a%4`b"));
		Assert.equals("ab", Lib.unescapeMultiByte("a%4/b"));
		Assert.equals("ab", Lib.unescapeMultiByte("a%4:b"));
		Assert.equals("1A", Lib.unescapeMultiByte("%g1%41"));
		Assert.equals("41", Lib.unescapeMultiByte("%%41"));
		Assert.equals("1x", Lib.unescapeMultiByte("%-1x"));
		Assert.equals("20AC", Lib.unescapeMultiByte("%u20AC"));
		Assert.equals("O", Lib.unescapeMultiByte("%4F"));
		Assert.equals("O", Lib.unescapeMultiByte("%4f"));
		Assert.equals("J", Lib.unescapeMultiByte("%4a"));
		Assert.equals("J", Lib.unescapeMultiByte("%4A"));
		Assert.equals("I", Lib.unescapeMultiByte("%49"));
		Assert.equals("@", Lib.unescapeMultiByte("%40"));
	}

	public function test_unescapeMultiByte_at_end()
	{
		Assert.equals("", Lib.unescapeMultiByte("%"));
		Assert.equals("", Lib.unescapeMultiByte("%4"));
		Assert.equals("a", Lib.unescapeMultiByte("a%"));
		Assert.equals("a", Lib.unescapeMultiByte("a%4"));
		Assert.equals("A", Lib.unescapeMultiByte("%41%4"));
	}

	public function test_unescapeMultiByte_zero()
	{
		Assert.equals("ab", Lib.unescapeMultiByte("a%00b"));
		// It ends the escapes that are together
		Assert.equals("a", Lib.unescapeMultiByte("a%00%41"));
		Assert.equals("AcC", Lib.unescapeMultiByte("%41%00%42c%43"));
		Assert.equals("ab", Lib.unescapeMultiByte("a%00%00%41b"));
		Assert.equals("a", Lib.unescapeMultiByte("a" + String.fromCharCode(0) + "b"));
	}

	public function test_unescapeMultiByte_invalid()
	{
		assertUnescaped([0x7F], "%7F");
		assertUnescaped([0x80], "%80");
		assertUnescaped([0xE9], "%E9");
		assertUnescaped([0xC3], "%C3");
		assertUnescaped([0xC3, 0x41], "%C3%41");
		assertUnescaped([0xC3, 0xE9], "%C3é");
		assertUnescaped([0xFF, 0xFE], "%FF%FE");
		assertUnescaped([0xFF, 0xE9], "%FF%C3%A9");
		assertUnescaped([0xE2, 0x82], "%E2%82");
		assertUnescaped([0xF0, 0x9F, 0x98, 0x61], "%F0%9F%98a");
		assertUnescaped([0xC2, 0xC2], "%C2%C2");
	}

	public function test_unescapeMultiByte_boundaries()
	{
		// a character in more bytes than it needs is none
		assertUnescaped([0xC0, 0xAF], "%C0%AF");
		assertUnescaped([0xC1, 0x81], "%C1%81");
		assertUnescaped([0x80], "%C2%80");
		assertUnescaped([0x7FF], "%DF%BF");
		assertUnescaped([0xE0, 0x80, 0xAF], "%E0%80%AF");
		assertUnescaped([0xE0, 0x9F, 0xBF], "%E0%9F%BF");
		assertUnescaped([0x800], "%E0%A0%80");
		assertUnescaped([0xFFFF], "%EF%BF%BF");
		assertUnescaped([0xF0, 0x80, 0x80, 0xAF], "%F0%80%80%AF");
		assertUnescaped([0xF0, 0x8F, 0xBF, 0xBF], "%F0%8F%BF%BF");
		assertUnescaped([0x10000], "%F0%90%80%80");
		assertUnescaped([0x10FFFF], "%F4%8F%BF%BF");
	}

	#if (sys && (lime < "8.4.0"))
	public function test_generateRandomBytes_withoutSource()
	{
		// Windows has no other source than Lime's
		if (Sys.systemName() != "Windows")
		{
			Assert.pass();
			return;
		}
		var id = 0;
		try
		{
			Lib.generateRandomBytes(1);
		}
		catch (e:Error)
		{
			id = e.errorID;
		}
		Assert.equals(2014, id);
	}
	#end

	private function hasRandomSource():Bool
	{
		#if (sys && (lime < "8.4.0"))
		return Sys.systemName() != "Windows";
		#else
		return true;
		#end
	}

	public function test_generateRandomBytes()
	{
		if (!hasRandomSource())
		{
			Assert.pass();
			return;
		}

		var bytes = Lib.generateRandomBytes(16);
		Assert.equals(16, (bytes.length : Int));
		Assert.equals(0, (bytes.position : Int));
		Assert.equals(1, (Lib.generateRandomBytes(1).length : Int));
		Assert.notEquals(hex(bytes), hex(Lib.generateRandomBytes(16)));
	}

	public function test_generateRandomBytes_values()
	{
		if (!hasRandomSource())
		{
			Assert.pass();
			return;
		}

		var bytes = Lib.generateRandomBytes(1024);
		Assert.equals(1024, (bytes.length : Int));

		// 1024 random bytes have some 251 different values, and never as few
		// as 200, up to the last one
		var seen = new Map<Int, Bool>();
		var last = 0;
		for (i in 0...1024)
		{
			seen.set(bytes[i], true);
			if (i >= 1000) last |= bytes[i];
		}
		var count = 0;
		for (value in seen.keys())
		{
			count++;
		}
		Assert.isTrue(count > 200);
		Assert.equals(0xFF, last);
	}

	public function test_generateRandomBytes_errors()
	{
		var id = 0;
		try
		{
			Lib.generateRandomBytes(1025);
		}
		catch (e:Error)
		{
			id = e.errorID;
		}
		Assert.equals(2004, id);
		Assert.isNull(Lib.generateRandomBytes(0));
	}
}
