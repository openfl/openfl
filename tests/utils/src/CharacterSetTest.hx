package;

import haxe.crypto.Crc32;
import haxe.io.BytesBuffer;
import openfl.errors.EOFError;
import openfl.errors.Error;
import openfl.utils.ByteArray;
#if (!flash && sys)
import openfl.utils._internal.CharacterSet;
#end
#if (sys || air)
import openfl.filesystem.File;
#end
import utest.Assert;
import utest.Test;

/**
	readMultiByte() and writeMultiByte(). The expected values are what AIR 32 gives on Windows.
**/
class CharacterSetTest extends Test
{
	// The checksums of what the bytes from 0x80 on are, and of how the characters below U+3400 and from U+F700 on are written
	private static var singleByteSets:Map<String, Array<Int>> = [
		"us-ascii" => [0x133a77eb, 0x8a23b681],
		"iso-8859-1" => [0xc037731f, 0xed11bc37],
		"iso-8859-2" => [0x58fee800, 0xbcac757f],
		"iso-8859-3" => [0x196332ca, 0x31113dd7],
		"iso-8859-4" => [0x9bce3e22, 0x95c93942],
		"iso-8859-5" => [0x18f14326, 0x9554df25],
		"iso-8859-6" => [0x272a88a6, 0xe1b0c6b5],
		"iso-8859-7" => [0x84ae8831, 0x6ed51dc0],
		"iso-8859-8" => [0x862db054, 0xe8064c7a],
		"iso-8859-9" => [0x6e55c71, 0xab88a07b],
		"iso-8859-13" => [0x3bb89c7f, 0xd398e292],
		"iso-8859-15" => [0x280f8b83, 0xb3e06b21],
		"windows-1250" => [0xe07bfbf8, 0x1677ea33],
		"windows-1251" => [0xf5aa6e92, 0x9e9c35e2],
		"windows-1252" => [0xe96d90e2, 0xc4a0c74d],
		"windows-1253" => [0xcc7aba20, 0x5c1f40a6],
		"windows-1254" => [0xe0605d0e, 0xea816b73],
		"windows-1255" => [0x590f60fe, 0x693dd8ae],
		"windows-1256" => [0xf9652559, 0xaf08bdbc],
		"windows-1257" => [0x8e102cf6, 0xaccd12cf],
		"windows-1258" => [0x43b1d93e, 0x5a5c80be],
		"windows-874" => [0xe8d2fadd, 0x90a7c352],
		"koi8-r" => [0xda393814, 0x1a7925af],
		"koi8-u" => [0x92e78d7b, 0xea9b3eb9],
		"ibm437" => [0xabe14dd4, 0x2cb97bb7],
		"dos-720" => [0x10c34865, 0x54ba6fc5],
		"ibm737" => [0x1404ba77, 0x884267c],
		"ibm775" => [0xad3332bf, 0x71ae607b],
		"ibm850" => [0xf290efc9, 0x9377ab63],
		"ibm852" => [0x8cb7fe95, 0x3905533b],
		"ibm855" => [0xaf9d1254, 0x47646ba5],
		"ibm857" => [0xe4348007, 0xa901b5c5],
		"ibm00858" => [0xd7514d85, 0x80568564],
		"ibm860" => [0xae2e1b92, 0x4ac9cad7],
		"ibm861" => [0xc60099a7, 0x421ac39a],
		"dos-862" => [0xc3bfc64c, 0xcfdeae27],
		"ibm863" => [0xbfac72d8, 0x61ef7602],
		"ibm865" => [0x49a05bb0, 0xbf5347c8],
		"ibm866" => [0x63341560, 0x8a01e0be],
		"ibm869" => [0xd50ab813, 0x533c3043],
		"macintosh" => [0xe8a0da24, 0x275402e1],
		"x-mac-greek" => [0xa81463c5, 0x6e4614f],
		"x-mac-cyrillic" => [0x3af0f8bc, 0xe324457],
		"x-mac-ce" => [0x6bf4b324, 0x1273bdb8],
		"x-mac-icelandic" => [0xfe8a0b34, 0x515864ec],
		"x-mac-turkish" => [0x4c95b9af, 0x50f1d9b9]
	];

	// The checksums of what each two bytes from 0x8000 on are, and of how every character is written
	private static var doubleByteSets:Map<String, Array<Int>> = [
		"shift_jis" => [0x2da6faab, 0x3f4c8feb],
		"gb2312" => [0x5d66906b, 0x1f8767df],
		"ks_c_5601-1987" => [0xc1404919, 0x8026b787],
		"big5" => [0x9918800f, 0xc98c1f6f]
	];

	// Each set, and the other names that it has
	private static var names:Array<String> = [
		"unicode csunicode iso-10646-ucs-2 utf-16 utf-16le",
		"unicodefffe utf-16be",
		"utf-8 unicode-1-1-utf-8 unicode-2-0-utf-8 x-unicode-2-0-utf-8",
		"us-ascii ansi_x3.4-1968 ansi_x3.4-1986 ascii cp367 csascii ibm367 iso-ir-6 iso646-us iso_646.irv:1991 us",
		"iso-8859-1 cp819 csisolatin1 ibm819 iso-ir-100 iso8859-1 iso_8859-1 iso_8859-1:1987 l1 latin1",
		"iso-8859-2 csisolatin2 iso-ir-101 iso8859-2 iso_8859-2 iso_8859-2:1987 l2 latin2",
		"iso-8859-3 csisolatin3 iso-ir-109 iso_8859-3 iso_8859-3:1988 l3 latin3",
		"iso-8859-4 csisolatin4 iso-ir-110 iso_8859-4 iso_8859-4:1988 l4 latin4",
		"iso-8859-5 csisolatincyrillic cyrillic iso-ir-144 iso_8859-5 iso_8859-5:1988",
		"iso-8859-6 arabic asmo-708 csisolatinarabic ecma-114 iso-ir-127 iso_8859-6 iso_8859-6:1987",
		"iso-8859-7 csisolatingreek ecma-118 elot_928 greek greek8 iso-ir-126 iso_8859-7 iso_8859-7:1987",
		"iso-8859-8 csiso88598i csisolatinhebrew hebrew iso-8859-8-i iso-ir-138 iso_8859-8 iso_8859-8:1988 logical visual",
		"iso-8859-9 csisolatin5 iso-ir-148 iso_8859-9 iso_8859-9:1989 l5 latin5",
		"iso-8859-15 iso_8859-15 l9",
		"windows-1250 x-cp1250",
		"windows-1251 x-cp1251",
		"windows-1252 x-ansi",
		"windows-1256 cp1256",
		"windows-874 dos-874 iso-8859-11 tis-620",
		"koi8-r cskoi8r koi koi8",
		"koi8-u koi8-ru",
		"ibm437 437 cp437",
		"ibm850 cp850",
		"ibm852 cp852",
		"ibm866 866 cp866 csibm866",
		"macintosh csmacintosh mac",
		"shift_jis csshiftjis cswindows31j ms_kanji shift-jis windows-31j x-ms-cp932 x-sjis",
		"gb2312 chinese cn-gb cp936 csgb2312 csiso58gb231280 gb_2312-80 gbk iso-ir-58",
		"ks_c_5601-1987 csksc56011987 iso-ir-149 korean ks_c_5601 ks_c_5601-1989 ksc5601 ksc_5601",
		"big5 big5-hkscs cn-big5 csbig5 x-x-big5",
		"euc-jp cseucpkdfmtjapanese extended_unix_code_packed_format_for_japanese x-euc x-euc-jp",
		"euc-kr cseuckr"
	];

	public function test_write():Void
	{
		// a, e with an acute accent and the euro sign
		var text = textOf([0x61, 0xE9, 0x20AC]);
		Assert.equals("61 65 3f", write(text, "us-ascii"));
		Assert.equals("61 e9 3f", write(text, "iso-8859-1"));
		Assert.equals("61 e9 80", write(text, "windows-1252"));
		Assert.equals("61 e9 a4", write(text, "iso-8859-15"));
		Assert.equals("61 c3 a9 e2 82 ac", write(text, "utf-8"));
		Assert.equals("61 c3 a9 e2 82 ac", write(text, "UTF-8"));
		Assert.equals("61 00 e9 00 ac 20", write(text, "unicode"));
		Assert.equals("00 61 00 e9 20 ac", write(text, "unicodeFFFE"));
		Assert.equals("61 65 3f", write(text, "shift_jis"));

		// hiragana, a wide A, a syllable of Korean and a character of Chinese
		text = textOf([0x3042, 0xFF21, 0xAC00, 0x4F60]);
		Assert.equals("3f 41 3f 3f", write(text, "us-ascii"));
		Assert.equals("3f 41 3f 3f", write(text, "windows-1252"));
		Assert.equals("82 a0 82 60 3f 3f", write(text, "shift_jis"));
		Assert.equals("a4 a2 a3 c1 3f c4 e3", write(text, "gb2312"));
		#if !js
		Assert.equals("3f a2 cf 3f a7 41", write(text, "big5"));
		#end
		Assert.equals("aa a2 a3 c1 b0 a1 3f", write(text, "euc-kr"));
		Assert.equals("a4 a2 b0 a1 3f", write(textOf([0x3042, 0x4E9C, 0xAC00]), "euc-jp"));
		Assert.equals("e3 81 82 ef bc a1 ea b0 80 e4 bd a0", write(text, "utf-8"));
	}

	public function test_read():Void
	{
		Assert.equals("61 69", read([0x61, 0xE9], "us-ascii"));
		Assert.equals("61 e9 80", read([0x61, 0xE9, 0x80], "iso-8859-1"));
		Assert.equals("61 e9 20ac", read([0x61, 0xE9, 0x80], "windows-1252"));
		Assert.equals("61 20ac", read([0x61, 0, 0xAC, 0x20], "unicode"));
		Assert.equals("61 20ac", read([0, 0x61, 0x20, 0xAC], "unicodeFFFE"));
		Assert.equals("3042", read([0x82, 0xA0], "shift_jis"));
		Assert.equals("4f60 20ac", read([0xC4, 0xE3, 0x80], "gb2312"));
		Assert.equals("4f60", read([0xA7, 0x41], "big5"));
		Assert.equals("ac00", read([0xB0, 0xA1], "euc-kr"));
		Assert.equals("ac02", read([0x81, 0x41], "ks_c_5601-1987"));
		Assert.equals("3042 ff71", read([0xA4, 0xA2, 0x8E, 0xB1], "euc-jp"));
	}

	public function test_surrogates():Void
	{
		var face = textOf([0xD83D, 0xDE00]);
		Assert.equals("f0 9f 98 80", write(face, "utf-8"));
		Assert.equals("3d d8 00 de", write(face, "unicode"));
		Assert.equals("d8 3d de 00", write(face, "unicodeFFFE"));
		Assert.equals("3f 3f", write(face, "windows-1252"));
		Assert.equals("3f 3f", write(face, "shift_jis"));
		// the first and the last character that are pairs
		Assert.equals("00 d8 00 dc", write(textOf([0xD800, 0xDC00]), "unicode"));
		Assert.equals("ff db ff df", write(textOf([0xDBFF, 0xDFFF]), "unicode"));
		Assert.equals("3f 3f", write(textOf([0xD800, 0xDC00]), "windows-1252"));
		Assert.equals("3f", write(textOf([0xFFFF]), "windows-1252"));

		Assert.equals("d83d de00", read([0xF0, 0x9F, 0x98, 0x80], "utf-8"));
		Assert.equals("d83d de00", read([0x3D, 0xD8, 0, 0xDE], "unicode"));
		Assert.equals("d83d de00 61", read([0xD8, 0x3D, 0xDE, 0, 0, 0x61], "unicodeFFFE"));
		Assert.equals("dbff dfff", read([0xFF, 0xDB, 0xFF, 0xDF], "unicode"));
		Assert.equals("d800 dc00", read([0, 0xD8, 0, 0xDC], "unicode"));
		// where strings are not UTF-16, a pair has to become one character
		Assert.equals(face, bytesOf([0x3D, 0xD8, 0, 0xDE]).readMultiByte(4, "unicode"));
		Assert.equals(face, bytesOf([0xD8, 0x3D, 0xDE, 0]).readMultiByte(4, "unicodeFFFE"));
		Assert.equals(textOf([0xD800, 0xDC00]), bytesOf([0, 0xD8, 0, 0xDC]).readMultiByte(4, "unicode"));
		Assert.equals(textOf([0xDBFF, 0xDFFF]), bytesOf([0xFF, 0xDB, 0xFF, 0xDF]).readMultiByte(4, "unicode"));

		// half of a pair
		#if !hl
		Assert.equals("ef bf bd 61", write(textOf([0xD83D, 0x61]), "utf-8"));
		Assert.equals("ef bf bd", write(textOf([0xDFFF]), "utf-8"));
		Assert.equals("ef bf bd", write(textOf([0xD800]), "utf-8"));
		Assert.equals("3d d8 61 00", write(textOf([0xD83D, 0x61]), "unicode"));
		Assert.equals("3f 61", write(textOf([0xD83D, 0x61]), "windows-1252"));
		Assert.equals("d83d", read([0x3D, 0xD8], "unicode"));
		Assert.equals("d83d 61", read([0x3D, 0xD8, 0x61, 0], "unicode"));
		Assert.equals("dbff e000", read([0xFF, 0xDB, 0, 0xE0], "unicode"));
		Assert.equals("de00", read([0, 0xDE], "unicode"));
		Assert.equals("dc00 dc00", read([0, 0xDC, 0, 0xDC], "unicode"));
		Assert.equals(textOf([0xDC00, 0x61]), bytesOf([0, 0xDC, 0x61, 0]).readMultiByte(4, "unicode"));
		// textOf() makes no pair of these either
		Assert.equals(textOf([0xDC00, 0xDC00]), bytesOf([0, 0xDC, 0, 0xDC]).readMultiByte(4, "unicode"));
		Assert.equals(textOf([0x61, 0xDC00]), bytesOf([0x61, 0, 0, 0xDC]).readMultiByte(4, "unicode"));
		Assert.equals("d83d", hexOf(unitsOf(bytesOf([0x3D, 0xD8, 0, 0xDE]).readMultiByte(2, "unicode"))));
		#end
		Assert.equals("ee 80 80", write(textOf([0xE000]), "utf-8"));
	}

	public function test_utf8_lengths():Void
	{
		Assert.equals("7f c2 80 df bf e0 a0 80 ef bf bf f0 90 80 80 f4 8f bf bf",
			write(textOf([0x7F, 0x80, 0x7FF, 0x800, 0xFFFF, 0xD800, 0xDC00, 0xDBFF, 0xDFFF]), "utf-8"));
		Assert.equals("7f 80 7ff 800 ffff d800 dc00 dbff dfff",
			read([0x7F, 0xC2, 0x80, 0xDF, 0xBF, 0xE0, 0xA0, 0x80, 0xEF, 0xBF, 0xBF, 0xF0, 0x90, 0x80, 0x80, 0xF4, 0x8F, 0xBF, 0xBF], "utf-8"));
	}

	public function test_utf8_damaged():Void
	{
		var texts = [
			"80" => "fffd", "c3" => "fffd", "c341" => "fffd 41", "c080" => "fffd fffd", "c1bf" => "fffd fffd", "e282" => "fffd", "e28241" => "fffd 41",
			"e09fbf" => "fffd fffd", "e08080" => "fffd fffd", "eda080" => "fffd fffd", "edbfbf" => "fffd fffd", "eda041" => "fffd 41",
			"f09f98" => "fffd", "f09f9841" => "fffd 41", "f08fbfbf" => "fffd fffd fffd", "f4908080" => "fffd fffd fffd",
			"f5808080" => "fffd fffd fffd fffd", "ff" => "fffd", "fe" => "fffd", "f0c3a9" => "fffd e9", "e2c3a9" => "fffd e9", "e282c3a9" => "fffd e9",
			"f09fc3a9" => "fffd e9", "f8808080" => "fffd fffd fffd fffd", "c3c3a9" => "fffd e9", "edb880" => "fffd fffd",
			"eda0bdedb880" => "fffd fffd fffd fffd", "f49080" => "fffd fffd", "ed" => "fffd", "eda0" => "fffd", "f4" => "fffd", "f490" => "fffd",
			"f090" => "fffd", "e0" => "fffd", "e080" => "fffd", "f080" => "fffd", "808080" => "fffd fffd fffd", "ed9fbf" => "d7ff", "ee8080" => "e000",
			"e0a080" => "800", "f0908080" => "d800 dc00", "f48fbfbf" => "dbff dfff", "c280" => "80", "dfbf" => "7ff"
		];
		for (hex in texts.keys())
		{
			var bytes:Array<Int> = [for (i in 0...hex.length >> 1) Std.parseInt("0x" + hex.substr(i * 2, 2))];
			Assert.equals(texts[hex], read(bytes, "utf-8"), hex);
			// good characters stay as they are before and after
			var around = [0xC3, 0xA9, 0xE2, 0x82, 0xAC, 0xF0, 0x9F, 0x98, 0x80];
			Assert.equals("e9 20ac d83d de00 " + texts[hex] + " e9 20ac d83d de00", read(around.concat(bytes).concat(around), "utf-8"), hex);
		}
	}

	public function test_byteOrderMark():Void
	{
		// it is a character as any other
		Assert.equals("feff 61", read([0xEF, 0xBB, 0xBF, 0x61], "utf-8"));
		Assert.equals("feff 61", read([0xFF, 0xFE, 0x61, 0], "unicode"));
		Assert.equals("fffe 6100", read([0xFE, 0xFF, 0, 0x61], "unicode"));
		Assert.equals("feff 61", read([0xFE, 0xFF, 0, 0x61], "unicodeFFFE"));
		Assert.equals("ef bb bf 61", write(textOf([0xFEFF, 0x61]), "utf-8"));
		Assert.equals("ff fe 61 00", write(textOf([0xFEFF, 0x61]), "unicode"));
		Assert.equals("3f 61", write(textOf([0xFEFF, 0x61]), "windows-1252"));
	}

	public function test_zero():Void
	{
		for (name in ["us-ascii", "iso-8859-1", "windows-1252", "utf-8", "shift_jis", "gb2312", "nope"])
		{
			// the text ends there, and the bytes after it are read all the same
			var bytes = bytesOf([0x61, 0, 0x62]);
			Assert.equals("61", hexOf(unitsOf(bytes.readMultiByte(3, name))), name);
			Assert.equals(3, bytes.position, name);
			Assert.equals("", read([0, 0x62], name), name);
			Assert.equals("61", write(textOf([0x61, 0, 0x62]), name), name);
		}
		// the first bit is not looked at in US-ASCII
		Assert.equals("61", read([0x61, 0x80, 0x62], "us-ascii"));
		Assert.equals("61 fffd", read([0x61, 0xFF, 0, 0x62], "utf-8"));
		Assert.equals("61", read([0x61, 0, 0, 0, 0x62, 0], "unicode"));
		Assert.equals("100 1", read([0, 1, 1, 0], "unicode"));
		Assert.equals("61 00", write(textOf([0x61, 0, 0x62]), "unicode"));
		Assert.equals("00 61", write(textOf([0x61, 0, 0x62]), "unicodeFFFE"));
	}

	public function test_empty():Void
	{
		for (name in ["us-ascii", "windows-1252", "utf-8", "unicode", "shift_jis", "nope"])
		{
			Assert.equals("", write("", name), name);
			var bytes = bytesOf([0x61]);
			Assert.equals("", bytes.readMultiByte(0, name), name);
			Assert.equals(0, bytes.position, name);
		}
	}

	public function test_oddLength():Void
	{
		// a last byte that is half a character is not read
		for (name in ["unicode", "unicodeFFFE"])
		{
			var bytes = bytesOf([0x61, 0x61, 0x61]);
			Assert.equals("6161", hexOf(unitsOf(bytes.readMultiByte(3, name))), name);
			Assert.equals(2, bytes.position, name);
			Assert.equals("", bytes.readMultiByte(1, name), name);
			Assert.equals(2, bytes.position, name);
		}
		for (name in ["utf-8", "windows-1252"])
		{
			var bytes = bytesOf([0x61, 0x61, 0x61]);
			Assert.equals("aaa", bytes.readMultiByte(3, name), name);
			Assert.equals(3, bytes.position, name);
		}
	}

	public function test_position():Void
	{
		var bytes = bytesOf([1, 2, 3, 4]);
		bytes.position = 1;
		bytes.writeMultiByte(textOf([0xE9]), "unicode");
		Assert.equals(3, bytes.position);
		Assert.equals("1 e9 0 4", hexOf([for (i in 0...bytes.length) bytes[i]]));

		bytes = bytesOf([0x61, 0xE9, 0xE8, 0x62]);
		bytes.position = 1;
		Assert.equals("e9 e8", hexOf(unitsOf(bytes.readMultiByte(2, "iso-8859-1"))));
		Assert.equals(3, bytes.position);
	}

	public function test_errors():Void
	{
		for (name in ["windows-1252", "utf-8", "unicode", "nope"])
		{
			var bytes = bytesOf([0x61, 0x62]);
			Assert.raises(function() bytes.readMultiByte(3, name), EOFError);
			Assert.equals(2030, errorID(function() bytes.readMultiByte(3, name)), name);
			Assert.equals(0, bytes.position, name);
		}

		var bytes = bytesOf([0x61]);
		#if flash
		Assert.equals(2007, errorID(function() bytes.writeMultiByte(null, "windows-1252")));
		Assert.equals(2007, errorID(function() bytes.readMultiByte(1, null)));
		Assert.equals(2007, errorID(function() bytes.writeMultiByte("a", null)));
		#end
		Assert.equals(1, bytes.length);
		Assert.equals(0, bytes.position);
	}

	#if !flash
	public function test_noName():Void
	{
		// Flash throws an error for null. OpenFL takes it for UTF-8, as it always has
		var bytes = new ByteArray();
		bytes.writeMultiByte(textOf([0x61, 0xE9]), null);
		Assert.equals("61 c3 a9", hexOf([for (i in 0...bytes.length) bytes[i]]));
		bytes.position = 0;
		Assert.equals("61 e9", hexOf(unitsOf(bytes.readMultiByte(3, null))));
		Assert.equals(3, bytes.position);

		// and nothing is written of a text that is null
		bytes.position = 1;
		bytes.writeMultiByte(null, "windows-1252");
		bytes.writeMultiByte(null, null);
		Assert.equals(3, bytes.length);
		Assert.equals(1, bytes.position);
	}
	#end

	public function test_halfCharacters():Void
	{
		Assert.equals("61 30fb", read([0x61, 0x82], "shift_jis"));
		Assert.equals("30fb 61", read([0x82, 0x20, 0x61], "shift_jis"));
		Assert.equals("30fb", read([0x82, 0, 0x61], "shift_jis"));
		Assert.equals("30fb 61", read([0x85, 0x40, 0x61], "shift_jis"));
		Assert.equals("30fb 61", read([0xA4, 0xFF, 0x61], "euc-jp"));
		for (name in ["gb2312", "big5", "ks_c_5601-1987", "euc-kr"])
		{
			Assert.equals("61 3f", read([0x61, 0xB0], name), name);
			Assert.equals("3f 61", read([0xB0, 0x20, 0x61], name), name);
			Assert.equals("3f", read([0xB0, 0, 0x61], name), name);
			Assert.equals("3f 61", read([0xB0, 0xFF, 0x61], name), name);
		}
	}

	public function test_lengthInsideCharacter():Void
	{
		// what comes after the length is left alone
		var cases = ["shift_jis" => [0x61, 0x82, 0xA0], "gb2312" => [0x61, 0xB0, 0xA1], "utf-8" => [0x61, 0xC3, 0xA9]];
		for (name in cases.keys())
		{
			var bytes = bytesOf(cases.get(name));
			var expected = name == "shift_jis" ? "61 30fb" : name == "utf-8" ? "61 fffd" : "61 3f";
			Assert.equals(expected, hexOf(unitsOf(bytes.readMultiByte(2, name))), name);
			Assert.equals(2, bytes.position, name);
		}
	}

	public function test_names():Void
	{
		var text = textOf([0x61, 0xE9, 0x20AC, 0x3042, 0x4F60, 0xAC00, 0x416, 0x5D0]);
		for (line in names)
		{
			var all = line.split(" ");
			var written = write(text, all[0]);
			for (name in all)
			{
				Assert.equals(written, write(text, name), name);
				Assert.equals(written, write(text, name.toUpperCase()), name);
				for (value in [[0xE9, 0xA1], [0xA4, 0xD0]])
				{
					Assert.equals(read(value, all[0]), read(value, name), name);
				}
			}
		}
		#if !flash
		// AIR does not know this one, but there are programs that use it
		Assert.equals("61 c3 a9", write(textOf([0x61, 0xE9]), "utf8"));
		Assert.equals("e9", read([0xC3, 0xA9], "utf8"));
		#end
	}

	public function test_unknownName():Void
	{
		// the character set of the system
		var text = textOf([0x61, 0xE9, 0x20AC, 0x416]);
		var system = #if (sys || air) File.systemCharset #else "utf-8" #end;
		for (name in ["nope", "", "iso-8859-01"])
		{
			Assert.equals(write(text, system), write(text, name), name);
			Assert.equals(read([0x61, 0xC3, 0xA9], system), read([0x61, 0xC3, 0xA9], name), name);
		}
	}

	#if (!flash && sys)
	@:access(openfl.utils._internal.CharacterSet)
	public function test_systemName():Void
	{
		var systemName = CharacterSet.getSystemName();
		Assert.equals(systemName, File.systemCharset);

		CharacterSet.__systemName = "iso-8859-5";
		Assert.equals("iso-8859-5", File.systemCharset);
		Assert.equals("61 b6", write(textOf([0x61, 0x416]), "nope"));
		Assert.equals("416", read([0xB6], "nope"));

		// one that OpenFL does not know
		CharacterSet.__systemName = "windows-1361";
		Assert.equals("d0 96", write(textOf([0x416]), "nope"));
		Assert.equals("416", read([0xD0, 0x96], "nope"));
		CharacterSet.__systemName = systemName;

		Assert.equals("shift_jis", CharacterSet.__getCodePageName("932"));
		Assert.equals("gb2312", CharacterSet.__getCodePageName("936"));
		Assert.equals("ks_c_5601-1987", CharacterSet.__getCodePageName("949"));
		Assert.equals("big5", CharacterSet.__getCodePageName("950"));
		Assert.equals("utf-8", CharacterSet.__getCodePageName("65001"));
		Assert.equals("windows-1251", CharacterSet.__getCodePageName("1251"));
	}
	#end

	#if (js && html5)
	public function test_namesOfTheBrowser():Void
	{
		Assert.equals("10ffff", read([0xE3, 0x32, 0x9A, 0x35], "gb18030").split("dbff dfff").join("10ffff"));
		Assert.equals("104", read([0xA1], "iso-8859-10"));
		Assert.equals("104", read([0xA1, 0, 0xA1], "iso-8859-10"));
		Assert.equals("fffd", read([0xFF], "gb18030"));
	}
	#end

	public function test_singleByteSets():Void
	{
		// 0x80 is a zero in US-ASCII, which ends the text
		var bytes = [for (i in 0x81...0x100) i].concat([0x80]);
		var text = textOf([for (i in 1...0x10000) if (i < 0x3400 || i >= 0xF700) i]);
		for (name in singleByteSets.keys())
		{
			Assert.equals(singleByteSets[name][0], readChecksum(bytes, name), name);
			Assert.equals(singleByteSets[name][1], writeChecksum(text, name), name);
		}
	}

	// In a browser the characters are those that it knows, which differ a little from those of Windows
	#if !js
	public function test_doubleByteSets():Void
	{
		var bytes = pairsOf([for (i in 0x80...0x100) i], [for (i in 0x20...0x100) i]);
		var text = textOf([for (i in 1...0x10000) if (i < 0xD800 || i >= 0xE000) i]);
		for (name in doubleByteSets.keys())
		{
			Assert.equals(doubleByteSets[name][0], readChecksum(bytes, name), name);
			Assert.equals(doubleByteSets[name][1], writeChecksum(text, name), name);
		}
	}

	public function test_eucJP():Void
	{
		// AIR also has the characters of JIS X 0212 here, but at places of its own
		Assert.equals(0x758e2bc3, readChecksum([for (i in 0x81...0xF5) i], "euc-jp"));

		var bytes = pairsOf([0x8E].concat([for (i in 0xA1...0xF5) i]), [for (i in 0xA1...0xFF) i]);
		Assert.equals(0xef6869a3, readChecksum(bytes, "euc-jp"));
		Assert.equals(0x18b7ce65, writeChecksum(bytesOf(bytes).readMultiByte(bytes.length, "euc-jp"), "euc-jp"));
	}

	public function test_eucKR():Void
	{
		// AIR ends the text at the byte C9, and takes B4 D3 for another character than it is
		var bytes = [for (i in 0xA1...0x100) if (i != 0xC9) i];
		Assert.equals(0xf7de9ec4, readChecksum([for (i in 0x81...0xA1) i].concat(bytes), "euc-kr"));

		var before = [for (i in bytes) if (i < 0xB4) i];
		var after = [for (i in bytes) if (i > 0xB4) i];
		bytes = pairsOf(before, bytes).concat(pairsOf([0xB4], [for (i in bytes) if (i != 0xD3) i])).concat(pairsOf(after, bytes));
		Assert.equals(0xbf8bf763, readChecksum(bytes, "euc-kr"));

		var text = textOf([for (i in 1...0x10000) if ((i < 0xD800 || i >= 0xE000) && i != 0xB2D2 && i != 0xB2D6) i]);
		Assert.equals(0xedf3de3b, writeChecksum(text, "euc-kr"));

		#if !flash
		Assert.equals("b2d2", read([0xB4, 0xD3], "euc-kr"));
		Assert.equals("3f 61", read([0xC9, 0xA1, 0x61], "euc-kr"));
		#end
	}
	#else
	public function test_doubleByteSets():Void
	{
		// characters that have several places, and some that only Windows writes as others
		Assert.equals("81 e0 81 e6 fa 5c 81 ca", write(textOf([0x2252, 0x2235, 0x7E8A, 0xFFE2]), "shift_jis"));
		Assert.equals("f9 f9 a4 51 a4 ca", write(textOf([0x2550, 0x5341, 0x5345]), "big5"));
		Assert.equals("7e8a", read([0xED, 0x40], "shift_jis"));
		Assert.equals("5341", read([0xA2, 0xCC], "big5"));
	}
	#end

	private static function bytesOf(values:Array<Int>):ByteArray
	{
		var bytes = new ByteArray();
		for (value in values)
		{
			bytes.writeByte(value);
		}
		bytes.position = 0;
		return bytes;
	}

	private static function errorID(run:Void->Void):Int
	{
		try
		{
			run();
		}
		catch (e:Error)
		{
			return e.errorID;
		}
		return 0;
	}

	private static function hexOf(values:Array<Int>, digits:Int = 0):String
	{
		return [for (value in values) StringTools.hex(value, digits).toLowerCase()].join(" ");
	}

	// Each two bytes with a line feed after them, which keeps them apart
	private static function pairsOf(firsts:Array<Int>, seconds:Array<Int>):Array<Int>
	{
		var values = [];
		for (first in firsts)
		{
			for (second in seconds)
			{
				values.push(first);
				values.push(second);
				values.push(0x0A);
			}
		}
		return values;
	}

	private static function read(values:Array<Int>, charSet:String):String
	{
		return hexOf(unitsOf(bytesOf(values).readMultiByte(values.length, charSet)));
	}

	private static function readChecksum(values:Array<Int>, charSet:String):Int
	{
		var output = new BytesBuffer();
		for (unit in unitsOf(bytesOf(values).readMultiByte(values.length, charSet)))
		{
			output.addByte(unit >> 8);
			output.addByte(unit & 0xFF);
		}
		return Crc32.make(output.getBytes());
	}

	private static function writeChecksum(text:String, charSet:String):Int
	{
		var bytes = new ByteArray();
		bytes.writeMultiByte(text, charSet);
		return Crc32.make(bytes);
	}

	private static function write(text:String, charSet:String):String
	{
		var bytes = new ByteArray();
		bytes.writeMultiByte(text, charSet);
		return hexOf([for (i in 0...bytes.length) bytes[i]], 2);
	}

	// A text of UTF-16 code units. Strings are UTF-8 on Neko, and those of HashLink take a pair as one character.
	private static function textOf(units:Array<Int>):String
	{
		#if (neko || hl)
		var result = #if neko new haxe.Utf8() #else new StringBuf() #end;
		var i = 0;
		while (i < units.length)
		{
			var code = units[i++];
			if (code >= 0xD800 && code < 0xDC00 && i < units.length && units[i] >= 0xDC00 && units[i] < 0xE000)
			{
				code = 0x10000 + ((code - 0xD800) << 10) + (units[i++] - 0xDC00);
			}
			result.addChar(code);
		}
		return result.toString();
		#else
		var result = new StringBuf();
		for (unit in units)
		{
			result.addChar(unit);
		}
		return result.toString();
		#end
	}

	private static function unitsOf(text:String):Array<Int>
	{
		#if neko
		var result = [];
		haxe.Utf8.iter(text, function(code)
		{
			if (code < 0x10000)
			{
				result.push(code);
			}
			else
			{
				result.push(0xD800 + ((code - 0x10000) >> 10));
				result.push(0xDC00 + ((code - 0x10000) & 0x3FF));
			}
		});
		return result;
		#else
		return [for (i in 0...text.length) text.charCodeAt(i)];
		#end
	}
}
