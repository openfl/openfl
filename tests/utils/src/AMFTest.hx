import openfl.errors.Error;
import openfl.net.IDynamicPropertyOutput;
import openfl.net.IDynamicPropertyWriter;
import openfl.net.ObjectEncoding;
import openfl.utils.ByteArray;
import openfl.utils.Dictionary;
import openfl.utils.Endian;
import openfl.utils.IDataInput;
import openfl.utils.IDataOutput;
import openfl.utils.IExternalizable;
import openfl.utils.Object;
import openfl.Lib;
import openfl.Vector;
import utest.Assert;
import utest.Test;

/**
	What `ByteArray.writeObject()` and `readObject()` do with AMF0 and AMF3. The
	bytes are the ones that AIR 32 writes for the same values, and what is
	expected to be read of them is what AIR 32 reads.
**/
class AMFTest extends Test
{
	public function setup():Void
	{
		Lib.registerClassAlias("al.One", AMFOne);
		Lib.registerClassAlias("al.Two", AMFTwo);
		Lib.registerClassAlias("al.Ext", AMFExternal);
		Lib.registerClassAlias("al.Err", AMFError);
		Lib.registerClassAlias("al.Many", AMFMany);
		Lib.registerClassAlias("al.Dyn", AMFDynamic);
		AMFExternal.reads = null;
		AMFExternal.writes = null;
	}

	public function teardown():Void
	{
		ObjectEncoding.dynamicPropertyWriter = null;
	}

	private static function toHex(bytes:ByteArray):String
	{
		var hex = new StringBuf();
		for (i in 0...(bytes.length : Int))
		{
			hex.add(StringTools.hex(bytes[i], 2).toLowerCase());
		}
		return hex.toString();
	}

	private static function fromHex(hex:String):ByteArray
	{
		var bytes = new ByteArray();
		bytes.endian = BIG_ENDIAN;
		for (i in 0...Std.int(hex.length / 2))
		{
			bytes.writeByte(Std.parseInt("0x" + hex.substr(i * 2, 2)));
		}
		bytes.position = 0;
		return bytes;
	}

	private static function write(encoding:ObjectEncoding, value:Dynamic):String
	{
		var bytes = new ByteArray();
		bytes.objectEncoding = encoding;
		bytes.writeObject(value);
		return toHex(bytes);
	}

	private static function read(encoding:ObjectEncoding, hex:String, ?pos:haxe.PosInfos):Dynamic
	{
		var bytes = fromHex(hex);
		bytes.objectEncoding = encoding;
		var value:Dynamic = bytes.readObject();
		Assert.equals(0, (bytes.bytesAvailable : Int), "bytes left", pos);
		return value;
	}

	private static function checkWrites(amf0:String, amf3:String, value:Dynamic, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(amf0, write(AMF0, value), null, pos);
		Assert.equals(amf3, write(AMF3, value), null, pos);
	}

	private static function errorID(run:Void->Void, ?pos:haxe.PosInfos):Int
	{
		try
		{
			run();
		}
		catch (e:Dynamic)
		{
			if ((e is Error)) return (e : Error).errorID;
			Assert.fail("not an Error: " + Std.string(e), pos);
			return -1;
		}
		return 0;
	}

	/**
		The bytes of a Vector of numbers. A Vector does not know what it is one
		of when OpenFL is used from JavaScript, and is written as one of objects.
	**/
	private static function vectorOf(numbers:String, objects:String):String
	{
		return #if (openfljs && js) objects #else numbers #end;
	}

	/**
		The NaN of ActionScript 3.0: AIR writes the bits of a NaN as they are,
		and Haxe's has others.
	**/
	private static function nan():Float
	{
		return read(AMF3, "057fffffffe0000000");
	}

	private static function readError(encoding:ObjectEncoding, hex:String, ?pos:haxe.PosInfos):Int
	{
		return errorID(function() read(encoding, hex, pos), pos);
	}

	public function test_write_simple()
	{
		checkWrites("05", "01", null);
		checkWrites("0101", "03", true);
		checkWrites("0100", "02", false);
		checkWrites("06", "00", function() {});
	}

	public function test_write_numbers()
	{
		checkWrites("000000000000000000", "0400", 0);
		checkWrites("00405fc00000000000", "047f", 127);
		checkWrites("004060000000000000", "048100", 128);
		checkWrites("0040cfff8000000000", "04ff7f", 16383);
		checkWrites("0040d0000000000000", "04818000", 16384);
		checkWrites("00413fffff00000000", "04ffff7f", 2097151);
		checkWrites("004140000000000000", "0480c08000", 2097152);
		checkWrites("0041affffffe000000", "04bfffffff", 268435455);
		checkWrites("0041b0000000000000", "0541b0000000000000", 268435456);
		checkWrites("00bff0000000000000", "04ffffffff", -1);
		checkWrites("00c1b0000000000000", "04c0808000", -268435456);
		checkWrites("00c1b0000001000000", "05c1b0000001000000", -268435457);
		checkWrites("0041dfffffffc00000", "0541dfffffffc00000", 2147483647);
		checkWrites("00c1e0000000000000", "05c1e0000000000000", -2147483648);
		checkWrites("003ff8000000000000", "053ff8000000000000", 1.5);
		checkWrites("007fffffffe0000000", "057fffffffe0000000", nan());
		checkWrites("007ff0000000000000", "057ff0000000000000", Math.POSITIVE_INFINITY);
		checkWrites("004202a05f20000000", "054202a05f20000000", 10000000000.0);
		// a whole number is an integer, whatever type it has
		checkWrites("004014000000000000", "0405", 5.0);
		// HashLink takes a -0.0 that is written here for 0.0
		checkWrites("008000000000000000", "058000000000000000", 1 / Math.NEGATIVE_INFINITY);
	}

	public function test_write_strings()
	{
		checkWrites("020000", "0601", "");
		checkWrites("020003616263", "0607616263", "abc");
		checkWrites("020009c3a9e282acf09f9880", "0613c3a9e282acf09f9880", "é€😀");
		checkWrites("08000000060001300200036162630001310200036162630001320200000001330200000001340200016200013502000162000009",
			"090d0106076162630600060106010603620602", ["abc", "abc", "", "", "b", "b"]);
	}

	public function test_write_long_string()
	{
		var text = StringTools.rpad("", "a", 65535);
		var hex = write(AMF0, text);
		Assert.equals("02ffff61", hex.substr(0, 8));
		Assert.equals(65538 * 2, hex.length);

		// a string of more bytes has a length of 32 bits, also when it has fewer characters
		hex = write(AMF0, text + "a");
		Assert.equals("0c0001000061", hex.substr(0, 12));
		Assert.equals(65541 * 2, hex.length);
		hex = write(AMF0, text.substr(1) + "é");
		Assert.equals("0c0001000061", hex.substr(0, 12));

		Assert.equals("068880016161", write(AMF3, text + "a").substr(0, 12));
		Assert.isTrue(read(AMF0, write(AMF0, text + "a")) == text + "a");
		Assert.isTrue(read(AMF3, write(AMF3, text + "a")) == text + "a");
	}

	public function test_write_objects()
	{
		checkWrites("03000009", "0a0b0101", {});
		checkWrites("03000161003ff0000000000000000009", "0a0b010361040101", {a: 1});
		checkWrites("03000009", "0a0b0101", {f: function() {}});
		checkWrites("03000161030001610300016102000161000009000009000009", "0a0b0103610a01000a01000600010101", {a: {a: {a: "a"}}});

		var one = {a: 1};
		checkWrites("080000000200013003000161003ff0000000000000000009000131070001000009", "0905010a0b0103610401010a02", [one, one]);

		var cycle:Dynamic = {};
		cycle.me = cycle;
		checkWrites("0300026d65070000000009", "0a0b01056d650a0001", cycle);
	}

	public function test_write_object_empty_name()
	{
		var object:Dynamic = {};
		Reflect.setField(object, "", 1);
		checkWrites("030000003ff0000000000000000009", "0a0b0101", object);
	}

	public function test_write_arrays()
	{
		checkWrites("0800000000000009", "090101", []);
		checkWrites("0800000003000130003ff0000000000000000131004000000000000000000132004008000000000000000009", "090701040104020403", [1, 2, 3]);

		var one = [1];
		checkWrites("08000000020001300800000001000130003ff0000000000000000009000131070001000009", "09050109030104010902", [one, one]);

		var cycle:Array<Dynamic> = [];
		cycle.push(cycle);
		checkWrites("0800000001000130070000000009", "0903010900", cycle);
	}

	public function test_write_array_with_function()
	{
		// a function is left out, and what comes after it is written by its index
		var values:Array<Dynamic> = [1, function() {}, 3];
		checkWrites("0800000003000130003ff0000000000000000132004008000000000000000009", "090303320403010401", values);
		checkWrites("0800000001000009", "090101", ([function() {}] : Array<Dynamic>));
	}

	public function test_write_dates()
	{
		var date = Date.fromTime(5000);
		Assert.equals("080140b3880000000000", write(AMF3, date));
		// the time zone at the end is the machine's
		Assert.equals("0b40b3880000000000", write(AMF0, date).substr(0, 18));
		Assert.equals(22, write(AMF0, date).length);
		#if haxe4
		Assert.equals(StringTools.hex(date.getTimezoneOffset() & 0xFFFF, 4).toLowerCase(), write(AMF0, date).substr(18));
		#end
		Assert.equals("090501080140b38800000000000802", write(AMF3, [date, date]));
	}

	public function test_write_byteArray()
	{
		var empty = new ByteArray();
		empty.objectEncoding = AMF3;
		empty.endian = BIG_ENDIAN;
		checkWrites("030008706f736974696f6e0000000000000000000009736861726561626c65010000066c656e677468000000000000000000000e6f626a656374456e636f64696e670040080000000000000006656e6469616e020009626967456e6469616e000009",
			"0c01", empty);

		var bytes = fromHex("010203");
		bytes.objectEncoding = AMF3;
		bytes.position = 1;
		checkWrites("030008706f736974696f6e003ff00000000000000009736861726561626c65010000066c656e677468004008000000000000000e6f626a656374456e636f64696e670040080000000000000006656e6469616e020009626967456e6469616e000009",
			"0c07010203", bytes);
		Assert.equals("0905010c070102030c02", write(AMF3, [bytes, bytes]));
		Assert.equals(1, (bytes.position : Int));
	}

	public function test_write_vectors()
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		checkWrites("0300056669786564010000066c656e677468004008000000000000000130003ff000000000000000013100c000000000000000000132004008000000000000000009",
			vectorOf("0d070000000001fffffffe00000003", "10070001040104fffffffe0403"), Vector.ofArray([1, -2, 3]));
		var fixed = Vector.ofArray([0, 0]);
		fixed.fixed = true;
		checkWrites("0300056669786564010100066c656e677468004000000000000000000130000000000000000000000131000000000000000000000009",
			vectorOf("0d05010000000000000000", "1005010104000400"), fixed);
		checkWrites("0300056669786564010000066c656e677468004008000000000000000130003ff0000000000000000131004004000000000000000132007fffffffe0000000000009",
			vectorOf("0f07003ff000000000000040040000000000007fffffffe0000000", "100700010401054004000000000000057fffffffe0000000"), Vector.ofArray([1, 2.5, nan()]));
		checkWrites("0300056669786564010000066c656e677468004008000000000000000130020001610001310500013202000161000009", "10070001060361010600",
			Vector.ofArray(["a", null, "a"]));
		checkWrites("0300056669786564010000066c656e67746800400000000000000000013001010001310100000009", "100500010302", Vector.ofArray([true, false]));
		checkWrites("0300056669786564010000066c656e677468000000000000000000000009", "10010001", new Vector<String>());

		var ints = Vector.ofArray([1]);
		Assert.equals(vectorOf("0905010d0300000000010d02", "0905011003000104011002"), write(AMF3, [ints, ints]));
		Assert.equals(vectorOf("100300010d030000000001", "10030001100300010401"), write(AMF3, Vector.ofArray([ints])));
	}

	public function test_write_dictionaries()
	{
		checkWrites("03000009", "110100", new Dictionary<String, Int>());

		var strings = new Dictionary<String, Int>();
		strings["k"] = 1;
		checkWrites("0300016b003ff0000000000000000009", "11030006036b0401", strings);

		// a number is written as the name that it is in ActionScript
		var ints = new Dictionary<Int, String>();
		ints[5] = "x";
		checkWrites("0300013502000178000009", "110300060335060378", ints);
		ints = new Dictionary<Int, String>();
		ints[-5] = "x";
		checkWrites("0300022d3502000178000009", "11030006052d35060378", ints);
		var floats = new Dictionary<Float, String>();
		floats[1.5] = "x";
		checkWrites("030003312e3502000178000009", "1103000607312e35060378", floats);

		// ActionScript has more digits of it than most targets of Haxe
		floats = new Dictionary<Float, String>();
		floats[0.1 + 0.2] = "x";
		checkWrites("0300" + "13302e3330303030303030303030303030303034" + "02000178000009", "11030006" + "27302e3330303030303030303030303030303034" + "060378", floats);
		var bools = new Dictionary<Object, Int>();
		bools[true] = 1;
		checkWrites("03000474727565003ff0000000000000000009", "11030006097472756504" + "01", bools);

		var key = {a: 1};
		var objects = new Dictionary<{}, Dynamic>();
		objects[key] = key;
		checkWrites("03000f5b6f626a656374204f626a6563745d03000161003ff0000000000000000009000009", "1103000a0b0103610401010a02", objects);

		Assert.equals("090501110100" + "1102", write(AMF3, ([strings = new Dictionary<String, Int>(), strings] : Array<Dynamic>)));
	}

	public function test_write_dictionary_names()
	{
		// what String() gives for the key
		checkName("1,2", [1, 2]);
		checkName("[class AMFOne]", AMFOne);
		checkName("[object AMFOne]", new AMFOne());
		checkName("named", new AMFNamed());
	}

	#if !flash
	public function test_write_what_flash_does_not_have()
	{
		Assert.equals("0c0361", write(AMF3, haxe.io.Bytes.ofString("a")));
		Assert.equals("0c01", write(AMF3, haxe.io.Bytes.ofString("")));
		Assert.equals(2004, errorID(function() write(AMF3, haxe.ds.Option.None)));
		// an Enum itself is an object without properties
		for (type in ([haxe.ds.Option, AMFEnum] : Array<Dynamic>))
		{
			checkWrites("03000009", "0a0b0101", type);
		}
		#if js
		// an object of a class that is not Haxe's
		var set = new js.lib.Set<Int>();
		Reflect.setField(set, "a", 1);
		checkWrites("03000161003ff0000000000000000009", "0a0b010361040101", set);
		#end
		var enums = new Dictionary<haxe.ds.Option<Int>, Int>();
		enums[haxe.ds.Option.None] = 1;
		Assert.equals("0300044e6f6e65003ff0000000000000000009", write(AMF0, enums));
		#if cpp // elsewhere such a Dictionary takes no key
		var bools = new Dictionary<Bool, Int>();
		bools[true] = 1;
		checkWrites("03000474727565003ff0000000000000000009", "11030006097472756504" + "01", bools);
		#end
		// the bits that AIR writes for its own NaN
		checkWrites("007fffffffe0000000", "057fffffffe0000000", Math.NaN);
	}

	public function test_write_rtti()
	{
		// `@:rtti` tells what is public, where a name with _ is private otherwise
		Assert.equals("0a1301" + "0f5f7075626c6963" + "0401", write(AMF3, new AMFRtti()));
	}

	public function test_read_numbers_kinds()
	{
		// a whole number is an int in ActionScript
		var ints = [0, 5, -5, 268435456, 2147483647];
		#if !js // where Haxe's typeof() takes the lowest Int for a Float
		ints.push(-2147483647 - 1);
		#end
		for (value in ints)
		{
			Assert.equals("TInt", Std.string(Type.typeof(read(AMF0, write(AMF0, value)))), Std.string(value));
		}
		for (value in [1.5, 2147483648.0, -2147483649.0, 1e21])
		{
			Assert.equals("TFloat", Std.string(Type.typeof(read(AMF0, write(AMF0, value)))), Std.string(value));
		}
	}
	#end

	#if !(neko || hl) // where a Date holds no NaN
	public function test_write_invalid_date()
	{
		var date = Date.fromTime(Math.NaN);
		Assert.equals("0b7fffffffe00000000000", write(AMF0, date));
		Assert.equals("08017fffffffe0000000", write(AMF3, date));
	}
	#end

	public function test_write_namespace()
	{
		Assert.equals("0d", write(AMF0, new openfl.utils.Namespace("a")));
		#if flash
		Assert.equals(2004, errorID(function() write(AMF3, new openfl.utils.Namespace("a"))));
		#else
		// OpenFL writes null, as it always has
		Assert.equals("01", write(AMF3, new openfl.utils.Namespace("a")));
		Assert.equals("0905010104" + "01", write(AMF3, ([new openfl.utils.Namespace("a"), 1] : Array<Dynamic>)));
		#end
	}

	#if !flash
	public function test_write_haxe_objects()
	{
		// OpenFL wrote these as null in AMF3, whatever was in them. What cannot be written in one is null now
		var list = new List<Dynamic>();
		list.add(1);
		list.add(haxe.ds.Option.None);
		var buffer = new StringBuf();
		buffer.add("a");

		var vector = new Vector<#if (haxe_ver >= 4.2) Dynamic #else Object #end>();
		vector.push(haxe.ds.Option.None);

		var enums = new haxe.ds.EnumValueMap<haxe.ds.Option<Int>, Dynamic>();
		enums.set(haxe.ds.Option.Some(1), haxe.ds.Option.None);

		for (value in ([list, ~/a/g, buffer, vector, enums] : Array<Dynamic>))
		{
			Assert.equals(0, errorID(function() write(AMF3, value)));
			var object:Dynamic = read(AMF3, write(AMF3, {a: value, b: 1}));
			Assert.equals(1, object.b);
			// and what is not within it is an error as before
			Assert.equals(2004, errorID(function() write(AMF3, ([value, haxe.ds.Option.None] : Array<Dynamic>))));
		}

		Assert.equals("1003000101", write(AMF3, vector));

		// It wrote what is in an object without a class, and in a map of one of these three kinds, so a value
		// that cannot be written was an error there
		var names = new haxe.ds.StringMap<Dynamic>();
		names.set("a", haxe.ds.Option.None);
		var numbers = new haxe.ds.IntMap<Dynamic>();
		numbers.set(1, haxe.ds.Option.None);

		for (value in ([{a: haxe.ds.Option.None}, names, numbers] : Array<Dynamic>))
		{
			Assert.equals(2004, errorID(function() write(AMF3, value)));
		}

		// On Neko everything in a map with objects as its keys was null
		var objects = new haxe.ds.ObjectMap<{}, Dynamic>();
		objects.set({}, haxe.ds.Option.None);
		#if neko
		Assert.equals("1103000a0b010101", write(AMF3, objects));
		#else
		Assert.equals(2004, errorID(function() write(AMF3, objects)));
		#end

		// A member whose getter fails is null too
		var broken:Dynamic = read(AMF3, write(AMF3, new AMFBroken()));
		Assert.equals(1, broken.a);
		Assert.isNull(broken.x);
		Assert.isTrue(Reflect.hasField(broken, "x"));
	}

	public function test_write_external_without_alias_held()
	{
		// Flash throws an error for one, and OpenFL wrote it so that reading it was the error. It wrote null for
		// each of these as a whole, which can be read, so the object is null in them
		var external = new AMFExternalNameless();
		var vector = new Vector<#if (haxe_ver >= 4.2) Dynamic #else Object #end>();
		vector.push(external);
		var holder = new AMFHolder();
		holder.held = external;
		var enums = new haxe.ds.EnumValueMap<haxe.ds.Option<Int>, Dynamic>();
		enums.set(haxe.ds.Option.None, external);
		AMFExternal.writes = function(_, output:IDataOutput) output.writeObject(external);
		AMFExternal.reads = function(self, input:IDataInput) self.value = input.readObject();

		for (value in ([vector, holder, enums, new AMFExternal(), {a: [vector]}] : Array<Dynamic>))
		{
			var hex = write(AMF3, ([value, 5] : Array<Dynamic>));
			Assert.equals(-1, hex.indexOf(toHex(ByteArray.fromBytes(haxe.io.Bytes.ofString("Nameless")))), hex);
			Assert.equals(5, (read(AMF3, hex) : Array<Dynamic>)[1]);
		}

		Assert.equals("1003000101", write(AMF3, vector));
		Assert.isNull((read(AMF3, write(AMF3, new AMFExternal())) : AMFExternal).value);
		var hex = write(AMF3, ([vector, external] : Array<Dynamic>));
		Assert.equals("0905011003000101" + "0a07" + "27" + toHex(ByteArray.fromBytes(haxe.io.Bytes.ofString("AMFExternalNameless"))), hex);
	}
	#end

	public function test_read_negative_zero()
	{
		var zero:Float = read(AMF0, "008000000000000000");
		Assert.isTrue(1 / zero < 0);
		zero = read(AMF0, "000000000000000000");
		Assert.isTrue(1 / zero > 0);
	}

	public function test_read_error()
	{
		var error:AMFError = read(AMF3, "0a230d616c2e457272" + "09636f6465" + "0f6d657373616765" + "0405" + "0603" + "61");
		Assert.isTrue((error is AMFError));
		Assert.equals(5, error.code);
		Assert.equals("a", error.message);
	}

	public function test_write_members_of_every_kind()
	{
		// a variable that holds a function is undefined, and a method is no member; hxcpp tells no difference
		var hex = write(AMF3, new AMFMany());
		for (member in ["0378", "0b6c6f6e6778", #if !cpp "0366", #end "0f6d657373616765"])
		{
			Assert.isTrue(hex.indexOf(member) != -1, member + " in " + hex);
		}
		#if !flash
		// Haxe makes what is private public in Flash Player
		#if cpp
		Assert.equals("0a330f616c2e4d616e79" + "0b6c6f6e6778" + "0f6d657373616765" + "0378" + "0402" + "0403" + "0401", hex);
		#else
		Assert.equals("0a430f616c2e4d616e79" + "0366" + "0b6c6f6e6778" + "0f6d657373616765" + "0378" + "00" + "0402" + "0403" + "0401", hex);
		#end
		#end
	}

	public function test_read_members_of_every_kind()
	{
		var many:AMFMany = read(AMF3, "0a330f616c2e4d616e79" + "0b6c6f6e6778" + "0f6d657373616765" + "0378" + "0405" + "0406" + "0407");
		Assert.equals(5, many.longx);
		Assert.equals(6, many.message);
		Assert.equals(7, many.x);

		// what cannot be set is left alone
		var two:AMFTwo = read(AMF3, "0a130d616c2e54776f" + "0372" + "0405");
		Assert.equals(9, two.r);
		#if (!flash && !cpp) // where the property is always listed
		Assert.equals(-1, Reflect.fields(two).indexOf("r"));
		#end
	}

	#if !(flash || cpp || hl) // where an object has no other fields than those of its class
	public function test_dynamic_class()
	{
		// what a dynamic class of ActionScript gives, which Haxe cannot make in Flash Player
		var object:AMFDynamic = new AMFDynamic();
		Reflect.setField(object, "extra", 5);
		checkWrites("100006616c2e44796e000161003ff000000000000000056578747261004014000000000000000009",
			"0a1b0d616c2e44796e" + "0361" + "0401" + "0b6578747261" + "0405" + "01", object);
		object = read(AMF3, "0a1b0d616c2e44796e" + "0361" + "0402" + "0b6578747261" + "0406" + "01");
		Assert.isTrue((object is AMFDynamic));
		Assert.equals(2, object.a);
		Assert.equals(6, Reflect.field(object, "extra"));
	}
	#end

	private static function checkName(name:String, key:Dynamic, ?pos:haxe.PosInfos):Void
	{
		var dictionary = new Dictionary<Object, Int>();
		dictionary[key] = 1;
		var bytes = new ByteArray();
		bytes.endian = BIG_ENDIAN;
		bytes.writeUTF(name);
		Assert.equals("03" + toHex(bytes) + "003ff0000000000000" + "000009", write(AMF0, dictionary), null, pos);
	}

	public function test_write_references()
	{
		var bytes = new ByteArray();
		var values:Array<Dynamic> = [bytes, Date.fromTime(0), new Dictionary<String, Int>(), Vector.ofArray([1]), {}, [], new AMFOne()];
		for (value in values)
		{
			// the array is the first object, and this the second
			var twice = write(AMF0, ([value, value] : Array<Dynamic>));
			Assert.isTrue(StringTools.endsWith(twice, "000131070001000009"), twice);
			twice = write(AMF3, ([value, value] : Array<Dynamic>));
			Assert.isTrue(StringTools.endsWith(twice, "02"), twice);
		}
	}

	public function test_write_references_amf0_last()
	{
		// a reference has 16 bits, and the array is the first object
		var array:Array<Dynamic> = [];
		var last:Dynamic = null;
		for (i in 0...0xFFFF)
		{
			last = {};
			array.push(last);
		}
		array.push(last);
		Assert.equals("07ffff000009", writeEnd(array, 6));
		#if !flash
		// Flash Player goes on at 0, so that it refers to another object
		array.pop();
		array.push(last = {});
		array.push(last);
		Assert.equals("03000009000009", writeEnd(array, 7));
		#end
	}

	private static function writeEnd(value:Dynamic, length:Int):String
	{
		var bytes = new ByteArray();
		bytes.objectEncoding = AMF0;
		bytes.writeObject(value);
		var end = new ByteArray();
		end.writeBytes(bytes, (bytes.length : Int) - length);
		return toHex(end);
	}

	public function test_write_typed()
	{
		var one = new AMFOne();
		checkWrites("100006616c2e4f6e6500017a004010000000000000000009", "0a130d616c2e4f6e65037a0404", one);
		checkWrites("0800000002000130100006616c2e4f6e6500017a004010000000000000000009000131070001000009", "0905010a130d616c2e4f6e65037a04040a02", [one, one]);

		// the second one refers to the class and the names of the first
		var other = new AMFOne();
		other.z = 5;
		Assert.equals("0905010a130d616c2e4f6e65037a04040a010405", write(AMF3, [one, other]));
	}

	public function test_write_typed_without_alias()
	{
		checkWrites("0300016e003ff0000000000000000009", "0a1301036e0401", new AMFPlain());
		Assert.equals("0905010a1301036e04010a010401", write(AMF3, [new AMFPlain(), new AMFPlain()]));
	}

	public function test_write_typed_members()
	{
		// AIR writes the members in an order of its own
		var bytes = write(AMF3, new AMFTwo());
		// a private variable of Haxe's is a public one to AIR, though not of Haxe 3's
		Assert.equals(#if (flash && haxe4) "0a330d616c2e54776f" #else "0a230d616c2e54776f" #end, bytes.substr(0, 18));
		Assert.isTrue(bytes.indexOf("0376") != -1);
		#if (!flash || haxe4)
		Assert.isTrue(bytes.indexOf("0370") != -1);
		#end
		Assert.equals(-1, bytes.indexOf("0372")); // read-only
		#if !flash
		Assert.equals(-1, bytes.indexOf("5f")); // private
		#end

		var read:AMFTwo = read(AMF3, bytes);
		Assert.equals(3, read.v);
		Assert.equals(4, read.p);
	}

	public function test_write_class()
	{
		// a class is written as an object with its static variables
		var hex = write(AMF3, AMFStatic);
		Assert.equals("0a1b010973746174040c01", hex);
		Assert.equals("03000473746174004028000000000000000009", write(AMF0, AMFStatic));
	}

	public function test_write_error()
	{
		var object:Dynamic = read(AMF3, write(AMF3, new Error("m", 5)));
		Assert.equals("m", object.message);
		Assert.equals("Error", object.name);
		Assert.isFalse(Reflect.hasField(object, "errorID"));
	}

	public function test_write_external()
	{
		AMFExternal.writes = function(_, output:IDataOutput)
		{
			output.writeInt(5);
			output.writeUTF("hi");
			output.writeObject("hi");
			output.writeObject({a: "hi"});
		};
		var external = new AMFExternal();
		checkWrites("100006616c2e457874000009", "0a070d616c2e4578740000000500026869060568690a0b010361060201", external);
		// the strings and the traits of the first one are known to the second
		checkWrites("0800000002000130100006616c2e457874000009000131100006616c2e457874000009000009",
			"0905010a070d616c2e4578740000000500026869060568690a0b0103610602010a01000000050002686906020a0504060201", [external, new AMFExternal()]);
		Assert.equals("0905010a070d616c2e4578740000000500026869060568690a0b0103610602010a02", write(AMF3, [external, external]));
	}

	public function test_write_external_without_alias()
	{
		Assert.equals(2004, errorID(function() write(AMF0, new AMFExternalPlain())));

		var bytes = new ByteArray();
		bytes.objectEncoding = AMF3;
		var values:Array<Dynamic> = [1, new AMFExternalPlain()];
		#if flash
		Assert.equals(2004, errorID(function() write(AMF3, new AMFExternalPlain())));

		// what was written before the error stays
		Assert.equals(2004, errorID(function() bytes.writeObject(values)));
		Assert.equals("09050104010a", toHex(bytes));
		Assert.equals(6, (bytes.position : Int));
		#else
		// OpenFL writes the name of the class instead, as it always has
		bytes.writeObject(values);
		var name = "21414d4645787465726e616c506c61696e";
		Assert.equals("0905010401" + "0a07" + name, toHex(bytes));
		#end

		bytes = new ByteArray();
		bytes.objectEncoding = AMF0;
		Assert.equals(2004, errorID(function() bytes.writeObject(values)));
		Assert.equals("0800000002000130003ff000000000000000013103", toHex(bytes));

		#if !flash
		// which can be read once it is an alias too
		Assert.equals(2173, readError(AMF3, "0a07" + name));
		Lib.registerClassAlias("AMFExternalPlain", AMFExternalPlain);
		var plain:Array<Dynamic> = read(AMF3, "0905010401" + "0a07" + name);
		Assert.equals(1, plain[0]);
		Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (plain[1], AMFExternalPlain));
		#end
	}

	public function test_output_values()
	{
		AMFExternal.writes = function(_, output:IDataOutput)
		{
			output.writeBoolean(true);
			output.writeByte(-1);
			output.writeShort(-2);
			output.writeInt(-3);
			output.writeUnsignedInt(-16);
			output.writeFloat(2.5);
			output.writeDouble(1);
			output.writeUTF("é");
			output.writeUTFBytes("é");
			output.writeMultiByte("é", "utf-8");
		};
		Assert.equals("0a070d616c2e45787401fffffefffffffdfffffff0402000003ff00000000000000002c3a9c3a9c3a9", write(AMF3, new AMFExternal()));
	}

	public function test_output_writeBytes()
	{
		var bytes = fromHex("010203");
		AMFExternal.writes = function(_, output:IDataOutput)
		{
			output.writeBytes(bytes);
			output.writeBytes(bytes, 1);
			output.writeBytes(bytes, 1, 1);
			output.writeBytes(bytes, 0, 3);
			output.writeBytes(bytes, 3);
			output.writeBytes(bytes, 3, 0);
			output.writeBytes(new ByteArray());
		};
		Assert.equals("0a070d616c2e457874010203020302010203", write(AMF3, new AMFExternal()));

		var ids = [];
		AMFExternal.writes = function(_, output:IDataOutput)
		{
			ids.push(errorID(function() output.writeBytes(bytes, 4)));
			ids.push(errorID(function() output.writeBytes(bytes, -1)));
			ids.push(errorID(function() output.writeBytes(bytes, 0, -1)));
			ids.push(errorID(function() output.writeBytes(bytes, 1, -1)));
			ids.push(errorID(function() output.writeBytes(bytes, -1, 1)));
			#if !neko
			ids.push(errorID(function() output.writeBytes(bytes, 3, 1)));
			ids.push(errorID(function() output.writeBytes(bytes, 0, 4)));
			#end
			#if flash
			ids.push(errorID(function() output.writeBytes(new ByteArray(), 1)));
			ids.push(errorID(function() output.writeBytes(null)));
			#end
		};
		Assert.equals("0a070d616c2e457874", write(AMF3, new AMFExternal()));
		Assert.equals("2006,2006,2006,2006,2006" #if !neko + ",2006,2006" #end #if flash + ",2006,2007" #end, ids.join(","));
	}

	#if !flash
	public function test_output_writeBytes_openfl()
	{
		// Flash throws an error for each of these
		var bytes = fromHex("01020304");
		AMFExternal.writes = function(_, output:IDataOutput)
		{
			output.writeByte(0xAA);
			output.writeBytes(null);
			output.writeBytes(null, 1);
			output.writeBytes(null, 0, 1);
			output.writeBytes(new ByteArray(), 1);
			output.writeBytes(new ByteArray(), 0, 1);
			output.writeByte(0xBB);
			#if neko
			// a byte array has room for more than it holds
			output.writeBytes(bytes, 2, 3);
			#end
			output.writeByte(0xCC);
		};
		Assert.equals("0a070d616c2e457874aabb" #if neko + "030400" #end + "cc", write(AMF3, new AMFExternal()));
	}

	public function test_output_null()
	{
		// Flash throws an error for each of these
		AMFExternal.writes = function(_, output:IDataOutput)
		{
			output.writeByte(0xAA);
			output.writeUTF(null);
			output.writeByte(0xBB);
			output.writeUTFBytes(null);
			output.writeMultiByte(null, "utf-8");
			output.writeMultiByte(null, null);
			output.writeMultiByte("é", null);
			output.writeByte(0xCC);
			output.endian = LITTLE_ENDIAN;
			output.endian = null;
			output.writeShort(1);
			output.writeObject(haxe.ds.Option.None);
			output.writeObject("a");
		};
		Assert.equals("0a070d616c2e457874aa0000bbc3a9cc000101060361", write(AMF3, new AMFExternal()));
	}
	#end

	public function test_output_errors()
	{
		var ids = [];
		AMFExternal.writes = function(_, output:IDataOutput)
		{
			ids.push(errorID(function() output.writeUTF(StringTools.rpad("", "a", 65536))));
			#if flash
			ids.push(errorID(function() output.writeUTF(null)));
			ids.push(errorID(function() output.writeUTFBytes(null)));
			ids.push(errorID(function() output.writeMultiByte(null, "utf-8")));
			ids.push(errorID(function() output.endian = null));
			#end
		};
		Assert.equals("0a070d616c2e457874", write(AMF3, new AMFExternal()));
		Assert.equals("2006" #if flash + ",2007,2007,2007,2007" #end, ids.join(","));

		AMFExternal.writes = function(_, output:IDataOutput)
		{
			output.writeUTF(StringTools.rpad("", "a", 65535));
		};
		Assert.equals((9 + 2 + 65535) * 2, write(AMF3, new AMFExternal()).length);
	}

	public function test_output_endian()
	{
		var endians:Array<Endian> = [];
		AMFExternal.writes = function(_, output:IDataOutput)
		{
			endians.push(output.endian);
			output.endian = LITTLE_ENDIAN;
			endians.push(output.endian);
			output.writeInt(5);
		};

		// it stays for the rest, and is the one that the numbers of AMF are written in
		var values:Array<Dynamic> = [
			1.5,
			new AMFExternal(),
			1.5,
			Date.fromTime(1000),
			Vector.ofArray([1]),
			nan(),
			new AMFExternal()
		];
		var hex = write(AMF3, values);
		Assert.equals("090f01053ff80000000000000a070d616c2e4578740500000005000000000000f83f08010000000000408f40" + vectorOf("0d030001000000", "100300010401")
			+ "05000000e0ffffff7f0a0105000000", hex);
		Assert.isTrue(endians[0] == BIG_ENDIAN);
		Assert.isTrue(endians[1] == LITTLE_ENDIAN);
		Assert.isTrue(endians[2] == LITTLE_ENDIAN);
		Assert.equals(4, endians.length);
	}

	public function test_output_encoding()
	{
		var before:Int = -1, after:Int = -1;
		AMFExternal.writes = function(_, output:IDataOutput)
		{
			before = output.objectEncoding;
			output.objectEncoding = AMF0;
			after = output.objectEncoding;
			output.writeObject("a");
		};
		Assert.equals("0a070d616c2e457874060361", write(AMF3, new AMFExternal()));
		Assert.equals(3, before);
		Assert.equals(0, after);
	}

	public function test_output_after()
	{
		var kept:IDataOutput = null;
		AMFExternal.writes = function(_, output:IDataOutput)
		{
			kept = output;
		};
		var bytes = write(AMF3, new AMFExternal());
		#if flash
		Assert.equals(2007, errorID(function() kept.writeByte(1)));
		Assert.equals(2007, errorID(function() kept.writeObject(1)));
		#else
		Assert.isTrue(kept.endian == BIG_ENDIAN);
		kept.writeByte(1);
		kept.writeObject(1);
		kept.endian = LITTLE_ENDIAN;
		Assert.isTrue(kept.endian == LITTLE_ENDIAN);

		// and nothing of it comes into another value
		AMFExternal.writes = function(_, output:IDataOutput)
		{
			output.writeByte(1);
			kept.writeByte(2);
			output.writeShort(3);
		};
		Assert.equals(bytes + "010003", write(AMF3, new AMFExternal()));
		#end
	}

	public function test_output_self()
	{
		// an object that writes itself is a reference to the one being written
		AMFExternal.writes = function(self, output:IDataOutput)
		{
			output.writeObject(self);
		};
		Assert.equals("0a070d616c2e4578740a00", write(AMF3, new AMFExternal()));
	}

	public function test_output_error_of_program()
	{
		AMFExternal.writes = function(_, _)
		{
			throw new Error("mine", 77);
		};
		var bytes = new ByteArray();
		bytes.objectEncoding = AMF3;
		bytes.endian = LITTLE_ENDIAN;
		Assert.equals(77, errorID(function() bytes.writeObject(new AMFExternal())));
		Assert.equals("0a070d616c2e457874", toHex(bytes));
		Assert.isTrue(bytes.endian == LITTLE_ENDIAN);
	}

	public function test_endian_of_bytes()
	{
		for (endian in [Endian.LITTLE_ENDIAN, Endian.BIG_ENDIAN])
		{
			var bytes = new ByteArray();
			bytes.objectEncoding = AMF3;
			bytes.endian = endian;
			bytes.writeObject(1.5);
			Assert.equals("053ff8000000000000", toHex(bytes));
			Assert.isTrue(bytes.endian == endian);
			bytes.position = 0;
			Assert.equals(1.5, bytes.readObject());
			Assert.isTrue(bytes.endian == endian);
		}
	}

	public function test_write_in_the_middle()
	{
		// a value is written over what is there, and read from where the position is
		var bytes = fromHex("0101010101010101");
		bytes.objectEncoding = AMF3;
		bytes.position = 2;
		bytes.writeObject("abc");
		Assert.equals("0101076162630101".substr(0, 4) + "0607616263" + "01", toHex(bytes));
		Assert.equals(7, (bytes.position : Int));
		bytes.position = 2;
		Assert.equals("abc", bytes.readObject());
		Assert.equals(7, (bytes.position : Int));

		// the tables start anew with each value
		bytes = new ByteArray();
		bytes.objectEncoding = AMF3;
		bytes.writeObject("abc");
		bytes.writeObject("abc");
		Assert.equals("06076162630607616263", toHex(bytes));
	}

	#if (!flash || haxe4) // AIR does not take a class of Haxe 3 for an IDynamicPropertyWriter
	public function test_dynamicPropertyWriter()
	{
		var calls = 0;
		ObjectEncoding.dynamicPropertyWriter = new AMFPropertyWriter(function(object, output)
		{
			calls++;
			output.writeDynamicProperty("extra", "e");
			output.writeDynamicProperty("", 1);
			output.writeDynamicProperty("b", function() {});
		});
		checkWrites("03000565787472610200016500000" + "03ff0000000000000000162" + "06000009", "0a0b010b657874726106036501040103620001", {a: 1});
		Assert.equals(2, calls);

		// a class that is not dynamic has none, nor has an array in AMF3
		checkWrites("100006616c2e4f6e6500017a004010000000000000000009", "0a130d616c2e4f6e65037a0404", new AMFOne());
		Assert.equals("0903010401", write(AMF3, [1]));
		var dictionary = new Dictionary<String, Int>();
		dictionary["z"] = 1;
		Assert.equals("11030006037a0401", write(AMF3, dictionary));
		Assert.equals(2, calls);

		// nor has one that writes itself
		AMFExternal.writes = null;
		checkWrites("100006616c2e457874000009", "0a070d616c2e457874", new AMFExternal());
		Assert.equals(2, calls);

		// but they have in AMF0
		Assert.equals("08000000010005657874726102000165000000" + "3ff0000000000000000162" + "06000009", write(AMF0, [1]));
		Assert.equals("030005657874726102000165000000" + "3ff0000000000000000162" + "06000009", write(AMF0, dictionary));
		Assert.equals(4, calls);
	}

	public function test_dynamicPropertyWriter_errors()
	{
		var kept:IDynamicPropertyOutput = null;
		var id = 0;
		ObjectEncoding.dynamicPropertyWriter = new AMFPropertyWriter(function(object, output)
		{
			id = errorID(function() output.writeDynamicProperty(null, 1));
			output.writeDynamicProperty("b", 1);
			kept = output;
		});
		Assert.equals("0a0b010362040101", write(AMF3, {a: 1}));
		Assert.equals(2007, id);
		// it does nothing afterwards, without an error
		kept.writeDynamicProperty("c", 1);

		ObjectEncoding.dynamicPropertyWriter = new AMFPropertyWriter(function(_, _)
		{
			throw new Error("mine", 78);
		});
		Assert.equals(78, errorID(function() write(AMF3, {})));
	}
	#end

	public function test_read_simple()
	{
		Assert.isNull(read(AMF3, "00"));
		Assert.isNull(read(AMF3, "01"));
		Assert.isFalse(read(AMF3, "02"));
		Assert.isTrue(read(AMF3, "03"));
		Assert.isNull(read(AMF0, "05"));
		Assert.isNull(read(AMF0, "06"));
		Assert.isFalse(read(AMF0, "0100"));
		Assert.isTrue(read(AMF0, "0101"));
		Assert.isTrue(read(AMF0, "0102"));
	}

	public function test_read_numbers()
	{
		var numbers:Array<Float> = [
			0, 1, 127, 128, 16383, 16384, 2097151, 2097152, 268435455, 268435456, -1, -268435456, -268435457, 2147483647, -2147483648, 1.5, 10000000000.0,
			4294967295.0
		];
		for (number in numbers)
		{
			Assert.equals(number, read(AMF3, write(AMF3, number)));
			Assert.equals(number, read(AMF0, write(AMF0, number)));
		}
		Assert.isTrue(Math.isNaN(read(AMF3, "057fffffffe0000000")));
		Assert.isTrue(Math.isNaN(read(AMF0, "007fffffffe0000000")));

		// a whole number is an Int
		Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (read(AMF3, "054014000000000000"), Int));
		Assert.equals(5, read(AMF3, "054014000000000000"));
		Assert.isTrue(1 / (read(AMF3, "058000000000000000") : Float) < 0);
	}

	public function test_read_strings()
	{
		Assert.equals("", read(AMF3, "0601"));
		Assert.equals("abc", read(AMF3, "0607616263"));
		Assert.equals("é€😀", read(AMF3, "0613c3a9e282acf09f9880"));
		Assert.equals("abc", read(AMF0, "020003616263"));
		Assert.equals("abc", read(AMF0, "0c00000003616263"));

		var strings:Array<String> = read(AMF3, "090d0106076162630600060106010603620602");
		Assert.equals("abc,abc,,,b,b", strings.join(","));
	}

	public function test_read_string_with_zero()
	{
		// Flash keeps what follows a zero byte in AMF3, and ends an AMF0 string there. OpenFL does so in JavaScript
		// and HashLink, and keeps it on its other targets
		// HashLink does not keep what follows a zero in a string of the source
		var whole = "a" + String.fromCharCode(0) + "b";
		Assert.equals(whole, read(AMF3, "0607610062"));
		var object:Dynamic = read(AMF3, "0a0b0107610062040501");
		Assert.equals(5, Reflect.field(object, whole));

		var bytes = fromHex("020003610062");
		bytes.objectEncoding = AMF0;
		Assert.equals(#if (flash || js || hl) "a" #else whole #end, bytes.readObject());
		Assert.equals(6, (bytes.position : Int));
	}

	public function test_read_objects()
	{
		var object:Dynamic = read(AMF3, "0a0b010361040101");
		Assert.equals(1, object.a);
		Assert.equals("a", Reflect.fields(object).join(","));
		object = read(AMF0, "03000161003ff0000000000000000009");
		Assert.equals(1, object.a);
		// sealed members of a class that has no alias
		object = read(AMF3, "0a130103780401");
		Assert.equals(1, object.x);

		object = read(AMF0, "030000003ff0000000000000000009");
		Assert.equals(1, Reflect.field(object, ""));
	}

	public function test_read_references()
	{
		for (value in ([read(AMF3, "0905010a0b0103610401010a02"), read(AMF0, "080000000200013003000161003ff0000000000000000009000131070001000009")] : Array<Dynamic>))
		{
			Assert.equals(1, value[0].a);
			Assert.isTrue(value[0] == value[1]);
		}
		for (value in ([read(AMF3, "0a0b01056d650a0001"), read(AMF0, "0300026d65070000000009")] : Array<Dynamic>))
		{
			Assert.isTrue(value.me == value);
		}
		var array:Array<Dynamic> = read(AMF3, "0903010900");
		Assert.isTrue(array[0] == array);
		array = read(AMF0, "0800000001000130070000000009");
		Assert.isTrue(array[0] == array);

		array = read(AMF3, "090501080140b38800000000000802");
		Assert.equals(5000.0, (array[0] : Date).getTime());
		Assert.isTrue(array[0] == array[1]);
		array = read(AMF3, "0905010c03010c02");
		Assert.isTrue(array[0] == array[1]);
		array = read(AMF3, "0905010d0300000000010d02");
		Assert.isTrue(array[0] == array[1]);
		array = read(AMF3, "0905011101001102");
		Assert.isTrue(array[0] == array[1]);

		// an AMF0 reference counts every object, and a date is one
		array = read(AMF0, "0800000002" + "0001300b40b38800000000000000" + "000131070001" + "000009");
		Assert.equals(5000.0, (array[1] : Date).getTime());
		array = read(AMF0, "0a00000002" + "03000009" + "070001");
		Assert.isTrue(array[0] == array[1]);
	}

	public function test_read_bad_references()
	{
		Assert.equals(2006, readError(AMF3, "0a01"));
		Assert.equals(2006, readError(AMF0, "070000"));

		for (hex in ["0600", "0a00", "0900", "0d00", "0f00", "1000", "1100", "0c00", "0800"])
		{
			#if flash
			Assert.equals(2006, readError(AMF3, hex), hex);
			#else
			// OpenFL reads null, as it always has
			Assert.isNull(read(AMF3, hex), hex);
			#end
		}

		#if !flash
		var array:Array<Dynamic> = read(AMF3, "0905010600060361");
		Assert.isNull(array[0]);
		Assert.equals("a", array[1]);
		// where it is the name of an element, it ends the names
		Assert.equals("1,2", (read(AMF3, "09050004010402") : Array<Dynamic>).join(","));
		Assert.equals("1,2", (read(AMF3, "0905036106010204010402") : Array<Dynamic>).join(","));
		Assert.equals("", (read(AMF3, "090100") : Array<Dynamic>).join(","));
		// where it is the name of a member, that is "null"
		var object:Dynamic = read(AMF3, "0a0b0100040101");
		Assert.equals("null", Reflect.fields(object).join(","));
		Assert.equals(1, Reflect.field(object, "null"));
		object = read(AMF3, "0a130100040" + "5");
		Assert.equals(5, Reflect.field(object, "null"));
		// and of a class, that is none
		object = read(AMF3, "0a130003610405");
		Assert.equals(5, object.a);
		#end

		// each value has tables of its own
		var bytes = fromHex("06076162630600");
		bytes.objectEncoding = AMF3;
		Assert.equals("abc", bytes.readObject());
		#if flash
		Assert.equals(2006, errorID(function() bytes.readObject()));
		#else
		Assert.isNull(bytes.readObject());
		#end
		Assert.equals(7, (bytes.position : Int));
	}

	public function test_read_arrays()
	{
		var array:Array<Dynamic> = read(AMF3, "090701040104020403");
		Assert.equals("1,2,3", array.join(","));
		// the elements after a hole have their index
		array = read(AMF3, "090303330404010401");
		Assert.equals(4, array.length);
		Assert.equals(1, array[0]);
		Assert.isNull(array[1]);
		Assert.equals(4, array[3]);

		array = read(AMF0, "0800000003000130003ff0000000000000000131004000000000000000000132004008000000000000000009");
		Assert.equals("1,2,3", array.join(","));
		// the length is the higher one of the number that is written and what the names need
		array = read(AMF0, "0800000000" + "0001350101" + "000009");
		Assert.equals(6, array.length);
		Assert.isTrue(array[5]);
		array = read(AMF0, "0800000009" + "0001300101" + "000009");
		Assert.equals(9, array.length);
		array = read(AMF0, "0a00000002010102000161");
		Assert.equals(2, array.length);
		Assert.isTrue(array[0]);
		Assert.equals("a", array[1]);
	}

	public function test_read_array_with_names()
	{
		// an Array has them in ActionScript, and an array of names is an object here
		Assert.equals("v", Reflect.field(read(AMF3, "0901036b06037601"), "k"));
		Assert.isTrue(Reflect.field(read(AMF0, "0800000000" + "0003666f6f0101" + "000009"), "foo"));

		var array:Array<Dynamic> = read(AMF3, "0905036b0603760104010402");
		Assert.equals(2, array.length);
		Assert.equals(1, array[0]);
		Assert.equals(2, array[1]);
		array = read(AMF0, "0800000000" + "0001300101" + "0003666f6f0101" + "000009");
		Assert.equals(1, array.length);
	}

	public function test_read_byteArray()
	{
		var bytes:ByteArray = cast read(AMF3, "0c07010203");
		Assert.equals(3, (bytes.length : Int));
		Assert.equals(0, (bytes.position : Int));
		Assert.equals("010203", toHex(bytes));
		Assert.isTrue(bytes.endian == BIG_ENDIAN);

		bytes = cast read(AMF3, "0c01");
		Assert.equals(0, (bytes.length : Int));
		// an empty one does not take what comes after it
		var array:Array<Dynamic> = read(AMF3, "0905010c010405");
		Assert.equals(0, ((cast array[0] : ByteArray).length : Int));
		Assert.equals(5, array[1]);
	}

	public function test_read_vectors()
	{
		var ints:Vector<Int> = read(AMF3, "0d070000000001fffffffe00000003");
		Assert.equals("1,-2,3", [for (i in ints) i].join(","));
		Assert.isFalse(ints.fixed);
		ints = read(AMF3, "0d05010000000000000000");
		Assert.equals(2, (ints.length : Int));
		Assert.isTrue(ints.fixed);

		var floats:Vector<Float> = read(AMF3, "0f05003ff00000000000004004000000000000");
		Assert.equals(1.0, floats[0]);
		Assert.equals(2.5, floats[1]);
		Assert.equals(2, (floats.length : Int));

		var ones:Vector<AMFOne> = read(AMF3, "1005000d616c2e4f6e650a1300037a0405" + "01");
		Assert.equals(5, ones[0].z);
		Assert.isNull(ones[1]);
		#if flash
		Assert.equals(1034, readError(AMF3, "1003000d616c2e4f6e650405"));
		Assert.equals(1034, readError(AMF3, "1003000d616c2e4f6e650a0b0101"));
		#else
		// a Vector of OpenFL holds any object
		var others:Vector<Dynamic> = read(AMF3, "1005000d616c2e4f6e6504050a0b0103610401" + "01");
		Assert.equals(2, (others.length : Int));
		Assert.equals(5, others[0]);
		Assert.equals(1, others[1].a);
		#end
	}

	public function test_read_vector_elements()
	{
		var names:Vector<{}> = read(AMF3, "10070001060361010600");
		Assert.equals(3, (names.length : Int));
		Assert.equals("a", names[0]);
		Assert.isNull(names[1]);
		Assert.equals("a", names[2]);
		names = read(AMF3, "10010101");
		Assert.equals(0, (names.length : Int));
		Assert.isTrue(names.fixed);
	}

	public function test_read_vector_of_bools()
	{
		var value:Dynamic = read(AMF3, "100500010302");
		#if flash
		var bools:Vector<Object> = value;
		#else
		// it has a class of its own
		var bools:Vector<Bool> = value;
		#end
		Assert.equals(2, (bools.length : Int));
		Assert.equals(true, bools[0]);
		Assert.equals(false, bools[1]);

		var mixed:Vector<Object> = read(AMF3, "1005000103060361");
		Assert.equals(true, mixed[0]);
		Assert.equals("a", mixed[1]);
		var none:Vector<Object> = read(AMF3, "10010001");
		Assert.equals(0, (none.length : Int));
		var objects:Vector<Object> = read(AMF3, "100500010101");
		Assert.isNull(objects[0]);

		#if (!flash && !openfljs)
		// a Vector of another class would be null when it is cast on hxcpp
		Assert.equals(Type.getClass(new Vector<Bool>()), Type.getClass(value));
		for (vector in [mixed, none, objects])
		{
			Assert.equals(Type.getClass(new Vector<Object>()), Type.getClass((vector : Dynamic)));
		}
		#end
	}

	public function test_read_array_length_amf0()
	{
		var array:Array<Dynamic> = read(AMF0, "08000fffff000009");
		Assert.equals(0xFFFFF, array.length);
		array = read(AMF0, "0800000000" + "000731303438353735" + "0101" + "000009");
		Assert.equals(0x100000, array.length);
		Assert.equals(true, array[0xFFFFF]);
	}

	public function test_read_dictionary_in_itself()
	{
		var dictionary:Dictionary<String, Dynamic> = read(AMF3, "11030006036b1100");
		Assert.isTrue(dictionary["k"] == dictionary);

		var ints:Dictionary<Int, Dynamic> = read(AMF3, "1105000603351100" + "0603360401");
		Assert.isTrue(ints[5] == ints);
		Assert.equals(1, ints[6]);

		var objects:Dictionary<{}, Dynamic> = read(AMF3, "1103000a0b01011100");
		for (key in objects)
		{
			Assert.isTrue(objects[key] == objects);
		}

		// it is known as one of Strings only after the value
		dictionary = read(AMF3, "1107000603350401" + "06036b1100" + "0603360402");
		Assert.isTrue(dictionary["k"] == dictionary);
		#if (!flash && !openfljs) // a whole number is an int there, also as a key
		Assert.equals(1, dictionary["5"]);
		Assert.equals(2, dictionary["6"]);
		#end
	}

	public function test_read_dictionary_of_any_keys()
	{
		var strings:Dictionary<Object, Int> = read(AMF3, "11030006036b0401");
		Assert.equals(1, strings["k"]);
		var names:Dictionary<Dynamic, Int> = read(AMF3, "11030006036b0401");
		Assert.equals(1, names["k"]);
		var ints:Dictionary<Object, String> = read(AMF3, "110300060335060378");
		Assert.equals("x", ints[5]);

		// what only starts with a number is none
		names = read(AMF3, "1103000605" + "3561" + "0401");
		Assert.equals(1, names["5a"]);
		Assert.isFalse(names.exists("5"));

		var mixed:Dictionary<Object, Int> = read(AMF3, "11050006036b0401" + "0a0b01010402");
		var count = 0;
		for (key in mixed)
		{
			count += mixed[key];
		}
		Assert.equals(3, count);
		Assert.equals(1, mixed["k"]);
		#if (haxe4 && !flash && !openfljs)
		var map:haxe.Constraints.IMap<Dynamic, Dynamic> = cast mixed;
		var copied = map.copy();
		copied.set("n", 1);
		Assert.equals(3, [for (key in copied.keys()) key].length);
		Assert.equals(1, copied.get("k"));
		Assert.isFalse(map.exists("n"));
		copied.clear();
		Assert.isFalse(copied.keys().hasNext());
		Assert.isTrue(map.exists("k"));
		#end
		mixed["m"] = 5;
		Assert.isTrue(mixed.exists("m"));
		Assert.isTrue(mixed.remove("k"));
		Assert.isFalse(mixed.exists("k"));
		Assert.equals(5, mixed["m"]);

		mixed = read(AMF3, "11050006" + "03350401" + "0a0b01010402");
		count = 0;
		for (key in mixed)
		{
			count += mixed[key];
		}
		Assert.equals(3, count);
		Assert.equals(1, mixed[5]);

		// and those that were not read
		var other = new Dictionary<Object, Int>();
		other["k"] = 2;
		strings = other;
		Assert.equals(2, strings["k"]);
	}

	public function test_read_dictionaries()
	{
		var strings:Dictionary<String, Int> = read(AMF3, "11030006036b0401");
		Assert.equals(1, strings["k"]);
		// a whole number in a string is the number as a key
		var ints:Dictionary<Int, String> = read(AMF3, "110300060335060378");
		Assert.equals("x", ints[5]);

		var objects:Dictionary<{}, Dynamic> = read(AMF3, "1103000a0b0103610401010a02");
		var count = 0;
		for (key in objects)
		{
			count++;
			Assert.equals(1, Reflect.field(key, "a"));
			Assert.isTrue(objects[key] == key);
		}
		Assert.equals(1, count);

		// only strings and objects are keys on the wire
		#if flash
		Assert.equals(2004, readError(AMF3, "11030004050401"));
		Assert.equals(2004, readError(AMF3, "110300030401"));
		Assert.equals(2004, readError(AMF3, "110300010401"));
		Assert.equals(2004, readError(AMF3, "110300000401"));
		Assert.equals(2004, readError(AMF3, "1103000540140000000000000401"));
		#else
		// OpenFL takes others as well
		assertEntry("5", 1, read(AMF3, "11030004050401"));
		assertEntry("true", 1, read(AMF3, "110300030401"));
		assertEntry("null", 1, read(AMF3, "110300010401"));
		assertEntry("null", 1, read(AMF3, "110300000401"));
		assertEntry("5", 1, read(AMF3, "1103000540140000000000000401"));
		assertEntry("null", 1, read(AMF3, "110300060004" + "01"));
		#end
	}

	#if !flash
	private static function assertEntry(key:String, value:Dynamic, map:Dynamic, ?pos:haxe.PosInfos):Void
	{
		var entries:haxe.Constraints.IMap<Dynamic, Dynamic> = map;
		var keys = [for (key in entries.keys()) key];
		Assert.equals(1, keys.length, null, pos);
		Assert.equals(key, Std.string(keys[0]), null, pos);
		Assert.equals(value, entries.get(keys[0]), null, pos);
	}
	#end

	public function test_read_typed()
	{
		var one:AMFOne = read(AMF3, "0a130d616c2e4f6e65037a0405");
		Assert.equals(5, one.z);
		Assert.isTrue((one is AMFOne));
		one = read(AMF0, "100006616c2e4f6e6500017a004014000000000000000009");
		Assert.equals(5, one.z);

		var ones:Array<AMFOne> = read(AMF3, "0905010a130d616c2e4f6e65037a04040a010405");
		Assert.equals(4, ones[0].z);
		Assert.equals(5, ones[1].z);

		// an alias that is not known makes an object
		var object:Dynamic = read(AMF3, "0a130d616c2e4e6f6e037a0405");
		Assert.equals(5, object.z);
		object = read(AMF0, "100006616c2e4e6f6e00017a004014000000000000000009");
		Assert.equals(5, object.z);
	}

	public function test_read_typed_members()
	{
		// what an object does not take is left out: r is read-only, and method is one
		var two:AMFTwo = read(AMF3, "0a530d616c2e54776f0376" + "0370" + "0372" + "0d6d6574686f64" + "055f70" + "0405" + "0406" + "0407" + "0408" + "0406");
		Assert.equals(5, two.v);
		Assert.equals(6, two.p);
		Assert.equals(9, two.r);
		Assert.equals(6, two.method());
	}

	public function test_read_setter_that_throws()
	{
		Lib.registerClassAlias("al.Throws", AMFThrows);
		var values:Array<Dynamic> = read(AMF3, "090501" + "0a1313616c2e5468726f7773" + "0378" + "0405" + "0406");
		Assert.isTrue((values[0] is AMFThrows));
		Assert.equals(6, values[1]);
	}

	public function test_read_external()
	{
		var available = [];
		AMFExternal.reads = function(self, input:IDataInput)
		{
			available.push((input.bytesAvailable : Int));
			self.value = input.readInt() + input.readUTF() + input.readObject();
			available.push((input.bytesAvailable : Int));
			var object:Dynamic = input.readObject();
			self.value += object.a;
		};
		var external:AMFExternal = read(AMF3, "0a070d616c2e4578740000000500026869060568690a0b010361060201");
		Assert.equals("5hihihi", external.value);
		Assert.equals("20,8", available.join(","));

		var values:Array<AMFExternal> = read(AMF3,
			"0905010a070d616c2e4578740000000500026869060568690a0b0103610602010a01000000050002686906020a0504060201");
		Assert.equals("5hihihi", values[0].value);
		Assert.equals("5hihihi", values[1].value);

		// AMF0 creates the object, and does not call it
		AMFExternal.reads = function(self, _) self.value = "called";
		external = read(AMF0, "100006616c2e457874000009");
		Assert.isTrue((external is AMFExternal));
		Assert.isNull(external.value);
	}

	public function test_read_external_as_members()
	{
		var external:AMFExternal = read(AMF3, "0a130d616c2e4578740b76616c75650405");
		Assert.equals(5, external.value);
	}

	public function test_read_external_with_member_count()
	{
		// nothing writes such traits with names, but Flash Player reads them
		var next = -1;
		AMFExternal.reads = function(external, input) next = input.readByte();
		#if flash
		var external:AMFExternal = read(AMF3, "0a170d616c2e457874036103");
		Assert.isTrue((external is AMFExternal));
		Assert.equals(3, next);
		read(AMF3, "0a0f0d616c2e45787405");
		Assert.equals(5, next);
		#else
		// OpenFL reads none, as it always has, and as the description of AMF3 says
		var external:AMFExternal = read(AMF3, "0a170d616c2e45787403");
		Assert.isTrue((external is AMFExternal));
		Assert.equals(3, next);
		read(AMF3, "0a0f0d616c2e45787405");
		Assert.equals(5, next);
		#end
	}

	public function test_read_external_not_known()
	{
		Assert.equals(2173, readError(AMF3, "0a070b616c2e4e6f00000000"));
		#if flash
		Assert.equals(2173, readError(AMF3, "0a070d616c2e4f6e6500000000"));
		#else
		// OpenFL reads null for a class that is known, as it always has, and what follows is another value
		Assert.isNull(read(AMF3, "0a070d616c2e4f6e65"));
		Assert.isNull(read(AMF3, "0a0701"));
		#end
		try
		{
			read(AMF3, "0a070b616c2e4e6f00000000");
		}
		catch (e:Error)
		{
			Assert.isTrue(e.message.indexOf("The class al.No does not implement flash.utils.IExternalizable but is aliased to an externalizable class.") != -1);
		}
	}

	public function test_input_values()
	{
		var values:Array<Dynamic> = [];
		AMFExternal.reads = function(_, input:IDataInput)
		{
			values.push(input.readBoolean());
			values.push(input.readByte());
			values.push(input.readShort());
			values.push(input.readInt());
			values.push(input.readUnsignedByte());
			values.push(input.readUnsignedShort());
			values.push(input.readUnsignedInt());
			values.push(input.readFloat());
			values.push(input.readDouble());
			values.push(input.readUTF());
			values.push(input.readUTFBytes(2));
			values.push(input.readMultiByte(2, "utf-8"));
			var bytes = new ByteArray();
			input.readBytes(bytes, 1, 2);
			values.push(toHex(bytes));
			// with a length of 0 it reads the rest
			input.readBytes(bytes);
			values.push(toHex(bytes));
		};
		read(AMF3, "0a070d616c2e457874" + "01fffffefffffffd" + "fffffe0000000a" + "40200000" + "3fe0000000000000" + "0002c3a9" + "c3a9" + "c3a9" + "0102" + "030405");
		Assert.equals("true,-1,-2,-3,255,65534,10,2.5,0.5,é,é,é,000102,030405", values.join(","));
	}

	public function test_input_errors()
	{
		var ids = [];
		AMFExternal.reads = function(_, input:IDataInput)
		{
			ids.push(errorID(function() input.readInt()));
			ids.push(errorID(function() input.readBytes(null)));
			#if flash
			ids.push(errorID(function() input.endian = null));
			#end
			ids.push(errorID(function() input.readUTFBytes(3)));
			ids.push((input.bytesAvailable : Int));
			input.readShort();
			ids.push(errorID(function() input.readObject()));
		};
		read(AMF3, "0a070d616c2e4578740001");
		Assert.equals("2030,2007," #if flash + "2007," #end + "2030,2,2030", ids.join(","));
	}

	#if !flash
	public function test_input_null()
	{
		// Flash throws an error for each of these
		AMFExternal.reads = function(self, input:IDataInput)
		{
			input.endian = null;
			self.value = [Std.string(input.endian == BIG_ENDIAN), Std.string(input.readShort()), input.readMultiByte(2, null), Std.string(input.readObject())].join(",");
		};
		// the object is a reference to one that there is not
		Assert.equals("true,1,é,null", (read(AMF3, "0a070d616c2e4578740001c3a90a08") : AMFExternal).value);
	}
	#end

	public function test_input_endian()
	{
		var endians:Array<Endian> = [];
		AMFExternal.reads = function(self, input:IDataInput)
		{
			endians.push(input.endian);
			input.endian = LITTLE_ENDIAN;
			endians.push(input.endian);
			self.value = input.readInt();
		};
		var values:Array<Dynamic> = read(AMF3, "090901053ff80000000000000a070d616c2e4578740500000005000000000000f83f08010000000000408f40");
		Assert.equals(1.5, values[0]);
		Assert.equals(5, values[1].value);
		Assert.equals(1.5, values[2]);
		Assert.equals(1000.0, (values[3] : Date).getTime());
		Assert.isTrue(endians[0] == BIG_ENDIAN);
		Assert.isTrue(endians[1] == LITTLE_ENDIAN);
	}

	public function test_input_encoding()
	{
		var before:Int = -1, after:Int = -1;
		AMFExternal.reads = function(self, input:IDataInput)
		{
			before = input.objectEncoding;
			input.objectEncoding = AMF0;
			after = input.objectEncoding;
			self.value = input.readObject();
		};
		Assert.equals("a", (read(AMF3, "0a070d616c2e457874060361") : AMFExternal).value);
		Assert.equals(3, before);
		Assert.equals(0, after);
	}

	public function test_input_after()
	{
		var kept:IDataInput = null;
		AMFExternal.reads = function(self, input:IDataInput)
		{
			self.value = input.readObject();
			kept = input;
		};
		var external:AMFExternal = read(AMF3, "0a070d616c2e4578740a00");
		Assert.isTrue(external.value == external);
		#if flash
		Assert.equals(2007, errorID(function() kept.readByte()));
		Assert.equals(2007, errorID(function() kept.readObject()));
		#else
		Assert.equals(0, kept.bytesAvailable);
		Assert.equals(2030, errorID(function() kept.readByte()));

		// what comes after the object is read, and is there for the byte array too
		var bytes = fromHex("0a070d616c2e4578740a00" + "0001060361");
		bytes.objectEncoding = AMF3;
		bytes.endian = LITTLE_ENDIAN;
		bytes.readObject();
		Assert.isTrue(kept.endian == BIG_ENDIAN);
		Assert.equals(1, kept.readShort());
		Assert.equals("a", kept.readObject());
		Assert.equals(5, bytes.bytesAvailable);
		Assert.equals(256, bytes.readShort());

		// It has a byte order of its own
		bytes.position = 0;
		bytes.readObject();
		kept.endian = LITTLE_ENDIAN;
		Assert.isTrue(kept.endian == LITTLE_ENDIAN);
		Assert.equals(256, kept.readShort());
		bytes.endian = BIG_ENDIAN;
		Assert.isTrue(kept.endian == LITTLE_ENDIAN);
		#end
	}

	public function test_input_error_of_program()
	{
		AMFExternal.reads = function(_, _)
		{
			throw new Error("mine", 79);
		};
		var bytes = fromHex("0a070d616c2e45787401");
		bytes.objectEncoding = AMF3;
		bytes.endian = LITTLE_ENDIAN;
		Assert.equals(79, errorID(function() bytes.readObject()));
		Assert.equals(9, (bytes.position : Int));
		Assert.isTrue(bytes.endian == LITTLE_ENDIAN);
	}

	public function test_read_truncated()
	{
		for (hex in [
			"", "04", "048080", "050000", "0607616", "0a0b0103", "0a130d616c2e4f6e65037a", "0901", "0905010401", "0801", "0c07010", "0d07000000", "0d05",
			"0f0500", "100500", "1103000603", "0b0761"
		])
		{
			var even = hex.length % 2 == 0 ? hex : hex.substr(0, hex.length - 1);
			Assert.equals(2030, readError(AMF3, even), "AMF3 " + even);
		}
		for (hex in [
			"", "00", "01", "0200", "02000361", "03", "03000161", "0300016105", "0800", "080000000100013005", "0a0000000201", "0b00000000000000", "0c000000",
			"0c0000000361", "0700", "100006", "0f00000003"
		])
		{
			Assert.equals(2030, readError(AMF0, hex), "AMF0 " + hex);
		}
	}

	#if !flash // AIR takes the memory for each of these and hangs
	public function test_read_too_long()
	{
		// a few bytes that say they have millions of elements
		for (hex in ["0dffffffff00", "0fffffffff00", "10ffffffff0001", "09ffffffff01", "11ffffffff00", "0cffffffff", "0bffffffff", "07ffffffff"])
		{
			Assert.equals(2030, readError(AMF3, hex), hex);
		}
		// OpenFL reads an Array without elements for a length below 0, as it always has
		Assert.equals(0, read(AMF0, "0affffffff").length);
		for (hex in ["0a7fffffff", "0c7fffffff", "0cffffffff"])
		{
			Assert.equals(2030, readError(AMF0, hex), hex);
		}

		// an index that would take the memory of all those before it
		var array:Array<Dynamic> = read(AMF3, "0901133939393939393939390401" + "033104020" + "1");
		Assert.equals(2, array.length);
		array = read(AMF0, "087fffffff" + "0001300101" + "000009");
		Assert.equals(1, array.length);
	}
	#end

	public function test_read_bad_markers()
	{
		Assert.equals(2006, readError(AMF3, "20"));
		Assert.equals(2006, readError(AMF3, "ff"));
		for (hex in ["04", "09", "0d", "0e", "11", "12", "20", "ff"])
		{
			Assert.isNull(read(AMF0, hex), hex);
		}
	}

	public function test_read_date()
	{
		Assert.equals(1000000000000.0, (read(AMF3, "0801426d1a94a2000000") : Date).getTime());
		// the time zone changes nothing
		Assert.equals(1000000000000.0, (read(AMF0, "0b426d1a94a200000000f0") : Date).getTime());
		Assert.equals(1000000000000.0, (read(AMF0, "0b426d1a94a20000000000") : Date).getTime());
	}

	public function test_deep()
	{
		// AIR takes 10000, and the stack of a Windows program built with hxcpp 2000
		var value:Array<Dynamic> = [];
		for (i in 0...1500)
		{
			value = [value];
		}
		var read:Array<Dynamic> = read(AMF3, write(AMF3, value));
		var depth = 0;
		while (read.length > 0)
		{
			read = read[0];
			depth++;
		}
		Assert.equals(1500, depth);
	}

	public function test_deep_amf0()
	{
		// strict arrays in each other, and objects in each other
		for (kind in [["0a00000001", "0a00000000", ""], ["03000161", "03000009", "000009"]])
		{
			function nested(depth:Int):String
			{
				var parts = [for (i in 1...depth) kind[0]];
				parts.push(kind[1]);
				for (i in 1...depth) parts.push(kind[2]);
				return parts.join("");
			}

			var value:Dynamic = read(AMF0, nested(1500));
			var depth = 0;
			while (value != null)
			{
				value = (value is Array) ? value[0] : value.a;
				depth++;
			}
			Assert.equals(1500, depth);

			#if !flash
			// too much for the stack of some targets, and an error on all
			Assert.equals(1023, readError(AMF0, nested(1501)));
			Assert.equals(1023, readError(AMF0, nested(60000)));
			#end
		}

		// what lies side by side does not count
		var array:Array<Dynamic> = read(AMF0, "0a00000800" + [for (i in 0...2048) "0a00000000"].join(""));
		Assert.equals(2048, array.length);
		array = read(AMF0, "0a00000800" + [for (i in 0...2048) "03000009"].join(""));
		Assert.equals(2048, array.length);
	}

	#if !flash
	public function test_read_array_lengths_amf0()
	{
		// each may be long, but not all together, as 8 bytes would take megabytes each time
		var array:Array<Dynamic> = read(AMF0, "0a00000003" + "08000ffffe000009" + "0800000001000009" + "0800000001000009");
		Assert.equals(0xFFFFE, array[0].length);
		Assert.equals(1, array[1].length);
		Assert.equals(0, array[2].length);

		// those before an element of a high number count too
		var last = "0800000000" + "000731303438353735" + "0101" + "000009";
		array = read(AMF0, "0a00000002" + last + last);
		Assert.equals(0x100000, array[0].length);
		Assert.equals(0, array[1].length);

		// those that are in the data do not
		array = read(AMF0, "0a00000002" + "08000fffff000009" + "0800000002" + "0001300101" + "0001310101" + "000009");
		Assert.equals(2, array[1].length);
	}
	#end

	public function test_alias()
	{
		Lib.registerClassAlias("P1", AMFPlain);
		Assert.equals("0a13055031036e0401", write(AMF3, new AMFPlain()));
		Assert.isTrue(Lib.getClassByAlias("P1") == AMFPlain);

		// the last alias is written, and both are read
		Lib.registerClassAlias("P2", AMFPlain);
		Assert.equals("0a13055032036e0401", write(AMF3, new AMFPlain()));
		Assert.isTrue(Lib.getClassByAlias("P1") == AMFPlain);
		Assert.isTrue((read(AMF3, "0a13055031036e0401") is AMFPlain));

		// an alias that another class takes is no longer this one's
		Lib.registerClassAlias("P2", AMFOther);
		Assert.isTrue(Lib.getClassByAlias("P2") == AMFOther);
		Assert.equals("0a1301036e0401", write(AMF3, new AMFPlain()));

		// nor has this one any then, whichever was its last
		Lib.registerClassAlias("P3", AMFPlain);
		Lib.registerClassAlias("P1", AMFOther);
		Assert.equals("0a1301036e0401", write(AMF3, new AMFPlain()));
		Assert.isTrue(Lib.getClassByAlias("P3") == AMFPlain);

		// the same one again changes nothing
		Lib.registerClassAlias("P3", AMFPlain);
		Lib.registerClassAlias("P3", AMFPlain);
		Assert.equals("0a13055033036e0401", write(AMF3, new AMFPlain()));
		Lib.registerClassAlias("P3", AMFOther);
	}

	public function test_alias_errors()
	{
		Assert.equals(2007, errorID(function() Lib.registerClassAlias(null, AMFOne)));
		Assert.equals(2007, errorID(function() Lib.registerClassAlias("n", null)));
		#if flash
		Assert.equals(2085, errorID(function() Lib.registerClassAlias("", AMFOne)));
		#else
		// OpenFL throws no error, as it never has
		var alias = Lib.getClassByAlias("al.One");
		Assert.equals(0, errorID(function() Lib.registerClassAlias("", AMFPlain)));
		Assert.equals(alias, Lib.getClassByAlias("al.One"));
		#end
		Assert.equals(1014, errorID(function() Lib.getClassByAlias("nope")));
		Assert.equals(2007, errorID(function() Lib.getClassByAlias(null)));
	}
}

class AMFOne
{
	public var z:Int = 4;

	public function new() {}
}

class AMFNamed
{
	public function new() {}

	@:keep public function toString():String
	{
		return "named";
	}
}

class AMFPlain
{
	public var n:Int = 1;

	public function new() {}
}

class AMFHolder
{
	public var held:Dynamic;

	public function new() {}
}

class AMFOther
{
	public function new() {}
}

class AMFStatic
{
	public static var stat:Int = 12;
	#if !flash // where Haxe makes it public
	private static var _hidden:Int = 13;
	#end

	public static function method():Int
	{
		return stat;
	}
}

class AMFError extends Error
{
	public var code:Int = 0;
}

enum AMFEnum
{
	With(value:Int);
}

class AMFMany
{
	public var f:Void->Void;
	public var longx:Int = 2;
	public var message:Int = 3;
	public var x:Int = 1;

	#if !flash
	private var _hidden(get, set):Int;

	@:isVar public var once(get, null):Int = 4;

	public var toSet(never, set):Int;
	#end

	public function new()
	{
		f = method;
	}

	public function method():Void {}

	#if !flash
	private function get__hidden():Int
	{
		return 1;
	}

	private function set__hidden(value:Int):Int
	{
		return value;
	}

	private function get_once():Int
	{
		return once;
	}

	private function set_toSet(value:Int):Int
	{
		return x = value;
	}
	#end
}

class AMFDynamic
{
	public var a:Int = 1;

	public function new() {}
}

#if !flash
@:rtti
class AMFRtti
{
	public var _public:Int = 1;

	private var hidden:Int = 2;

	public function new() {}
}
#end

#if !flash
class AMFBroken
{
	public var a:Int = 1;
	public var x(get, set):Dynamic;

	public function new() {}

	private function get_x():Dynamic
	{
		throw "not now";
	}

	private function set_x(value:Dynamic):Dynamic
	{
		return value;
	}
}
#end

class AMFThrows
{
	#if (flash && haxe_ver >= 4.0) @:flash.property #end
	public var x(get, set):Int;

	public function new() {}

	private function get_x():Int
	{
		return 1;
	}

	private function set_x(value:Int):Int
	{
		throw new Error("set x");
	}
}

#if (!flash || haxe4)
class AMFPropertyWriter implements IDynamicPropertyWriter
{
	private var write:Dynamic->IDynamicPropertyOutput->Void;

	public function new(write:Dynamic->IDynamicPropertyOutput->Void)
	{
		this.write = write;
	}

	public function writeDynamicProperties(object:Dynamic, output:IDynamicPropertyOutput):Void
	{
		write(object, output);
	}
}
#end

class AMFExternalPlain implements IExternalizable
{
	public function new() {}

	public function readExternal(input:IDataInput):Void {}

	public function writeExternal(output:IDataOutput):Void {}
}

class AMFExternalNameless implements IExternalizable
{
	public function new() {}

	public function readExternal(input:IDataInput):Void {}

	public function writeExternal(output:IDataOutput):Void {}
}

class AMFTwo
{
	public var v:Int = 3;
	#if (flash && haxe_ver >= 4.0) @:flash.property #end
	public var p(get, set):Int;
	#if (flash && haxe_ver >= 4.0) @:flash.property #end
	public var r(get, never):Int;

	private var _p:Int = 4;

	public function new() {}

	public function method():Int
	{
		return _p;
	}

	private function get_p():Int
	{
		return _p;
	}

	private function set_p(value:Int):Int
	{
		return _p = value;
	}

	private function get_r():Int
	{
		return 9;
	}
}

class AMFExternal implements IExternalizable
{
	public static var reads:AMFExternal->IDataInput->Void;
	public static var writes:AMFExternal->IDataOutput->Void;

	public var value:Dynamic;

	public function new() {}

	public function readExternal(input:IDataInput):Void
	{
		if (reads != null) reads(this, input);
	}

	public function writeExternal(output:IDataOutput):Void
	{
		if (writes != null) writes(this, output);
	}
}
