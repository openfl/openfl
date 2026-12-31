package;

import openfl.errors.TypeError;
import openfl.errors.Error;
import haxe.io.Bytes;
import openfl.net.ObjectEncoding;
import openfl.net.SharedObject;
import openfl.utils.ByteArray;
import openfl.utils.IDataInput;
import openfl.utils.IDataOutput;
import openfl.utils.IExternalizable;
#if !flash
import openfl.utils._internal.AMFSharedObject;
#end
#if sys
import sys.io.File;
import sys.FileSystem;
#end
import utest.Assert;
import utest.Test;

class SharedObjectTest extends Test
{
	// Bytes.ofHex(), which came with Haxe 4
	private static function bytesOf(hex:String):Bytes
	{
		var bytes = Bytes.alloc(hex.length >> 1);
		for (i in 0...bytes.length)
		{
			bytes.set(i, Std.parseInt("0x" + hex.substr(i * 2, 2)));
		}
		return bytes;
	}

	#if (!flash && sys)
	private var folder:openfl.filesystem.File;

	/**
		Every test has a new folder for its files, so that none of them is
		among the data of a user, or left by a run that was stopped.
	**/
	@:access(openfl.net.SharedObject)
	@:access(lime.system.System)
	public function setup()
	{
		SharedObject.__sharedObjects = null;
		folder = openfl.filesystem.File.createTempDirectory();
		folder.createDirectory();
		lime.system.System.__applicationStorageDirectory = folder.nativePath + "/";
	}

	public function teardown()
	{
		folder.deleteDirectory(true);
	}
	#end

	public function test_data()
	{
		// TODO: Confirm functionality

		var sharedObject = SharedObject.getLocal("test");
		var exists = sharedObject.data;

		Assert.notNull(exists);
	}

	public function test_size()
	{
		// TODO: Confirm functionality

		var sharedObject = SharedObject.getLocal("test");
		var exists = sharedObject.size;

		Assert.notNull(exists);
	}

	public function test_new_()
	{
		// TODO: Confirm functionality

		var sharedObject = SharedObject.getLocal("test");
		Assert.notNull(sharedObject);
	}

	public function test_clear()
	{
		// TODO: Confirm functionality

		var sharedObject = SharedObject.getLocal("test");
		var exists = sharedObject.clear;

		Assert.notNull(exists);
	}

	public function test_flush()
	{
		// TODO: Confirm functionality

		var sharedObject = SharedObject.getLocal("test");
		var exists = sharedObject.flush;

		Assert.notNull(exists);
	}

	public function test_setProperty()
	{
		// TODO: Confirm functionality

		var sharedObject = SharedObject.getLocal("test");
		var exists = sharedObject.setProperty;

		Assert.notNull(exists);
	}

	public function test_getLocal()
	{
		// TODO: Confirm functionality

		var exists = SharedObject.getLocal;

		Assert.notNull(exists);
	}

	#if flash
	@Ignored
	#end
	public function test_getLocal_names()
	{
		for (name in ["nm/a%b", "nm/a=b", "nm/a.b", "nm/a!b", "/nm/a"])
		{
			Assert.equals(0, errorOfName(name), name);
		}
		for (character in [" ", "~", "&", "\\", ";", ":", "\"", "'", ",", "<", ">", "?", "#"])
		{
			Assert.equals(2134, errorOfName("a" + character + "b"), character);
		}
		Assert.equals(2134, errorOfName(""));
		Assert.equals(2007, errorOfName(null));
	}

	private function errorOfName(name:String):Int
	{
		try
		{
			var sharedObject = SharedObject.getLocal(name);
			sharedObject.data.a = 1;
			sharedObject.flush();
			#if !flash
			@:privateAccess SharedObject.__sharedObjects = null;
			sharedObject = SharedObject.getLocal(name);
			Assert.equals(1, sharedObject.data.a);
			#end
			sharedObject.clear();
		}
		catch (error:Error)
		{
			return error.errorID;
		}
		return 0;
	}

	#if !flash
	public function test_getLocalDefaultPath()
	{
		// what was saved without a path is read with the path it was saved under
		var path = #if (js && html5) js.Browser.window.location.pathname #else "" #end;
		var sharedObject = SharedObject.getLocal("test");
		sharedObject.data.score = 5;
		sharedObject.flush();
		Assert.isTrue(SharedObject.getLocal("test", path) == sharedObject);

		@:privateAccess SharedObject.__sharedObjects = null;
		Assert.equals(5, SharedObject.getLocal("test", path).data.score);
		SharedObject.getLocal("test", path).clear();
	}
	#end

	public function test_objectEncoding()
	{
		var before = SharedObject.defaultObjectEncoding;
		SharedObject.defaultObjectEncoding = AMF0;
		var sharedObject = SharedObject.getLocal("encoding");
		SharedObject.defaultObjectEncoding = before;
		Assert.equals(0, (sharedObject.objectEncoding : Int));
		sharedObject.objectEncoding = AMF3;
		Assert.equals(3, (sharedObject.objectEncoding : Int));
	}

	public function test_size_AMF()
	{
		// the sizes are those of the files that AIR 32 writes
		for (encoding in [ObjectEncoding.AMF3, ObjectEncoding.AMF0])
		{
			var isAMF3 = encoding == AMF3;
			var shared = {q: 1};
			var sharedObject = SharedObject.getLocal(isAMF3 ? "so3" : "so0");
			sharedObject.clear();
			sharedObject.objectEncoding = encoding;
			Assert.equals(0, (sharedObject.size : Int));

			sharedObject.data.a = 1;
			Assert.equals(isAMF3 ? 30 : 38, (sharedObject.size : Int));

			// what a value refers to may be in another one
			Reflect.deleteField(sharedObject.data, "a");
			sharedObject.data.o = ([shared, shared, "o", "o"] : Array<Dynamic>);
			Assert.equals(isAMF3 ? 45 : 76, (sharedObject.size : Int));
			sharedObject.data.p = shared;
			sharedObject.data.t = "o";
			Assert.equals(isAMF3 ? 55 : 91, (sharedObject.size : Int));

			// a function is left out
			sharedObject.data.f = function() {};
			Assert.equals(isAMF3 ? 55 : 91, (sharedObject.size : Int));
			sharedObject.clear();
			Assert.equals(0, (sharedObject.size : Int));
			sharedObject.data.f = function() {};
			Assert.equals(0, (sharedObject.size : Int));
			// so there is nothing to be written
			Assert.isTrue(sharedObject.flush() == FLUSHED);
			sharedObject.clear();
		}
	}

	// Older versions of Haxe leave out the reading of a property whose value nobody takes
	private static function read(value:Dynamic):Void {}

	public function test_flush_AMF()
	{
		var sharedObject = SharedObject.getLocal("flush-amf");
		sharedObject.objectEncoding = AMF3;
		sharedObject.clear();
		Assert.isTrue(sharedObject.flush() == FLUSHED);
		sharedObject.data.a = 1;
		Assert.isTrue(sharedObject.flush() == FLUSHED);
		sharedObject.data.a = new SharedObjectExternal();
		#if flash
		Assert.raises(function() sharedObject.flush());
		Assert.raises(function() read(sharedObject.size));
		#else
		// OpenFL has never thrown an error
		Assert.isTrue(sharedObject.flush() == FLUSHED);
		Assert.isTrue((sharedObject.size : Int) > 0);
		#end
		sharedObject.clear();
	}

	#if !flash
	public function test_byteArray()
	{
		for (encoding in [ObjectEncoding.HXSF, ObjectEncoding.AMF3])
		{
			var sharedObject = reopen("so4");
			sharedObject.clear();
			sharedObject.objectEncoding = encoding;
			var bytes = new ByteArray();
			for (i in 0...300) bytes.writeByte(i);
			bytes.endian = LITTLE_ENDIAN;
			sharedObject.data.bytes = bytes;
			sharedObject.data.after = 1;
			Assert.isTrue(sharedObject.flush() == FLUSHED);
			Assert.isTrue((sharedObject.size : Int) < 1000);

			var data = reopen("so4").data;
			var copy:ByteArray = data.bytes;
			Assert.equals(1, data.after);
			Assert.equals(300, (copy.length : Int));
			Assert.equals(0, (copy.position : Int));
			copy.position = 254;
			Assert.equals(254, copy.readUnsignedByte());
			Assert.equals(255, copy.readUnsignedByte());
			Assert.equals(0, copy.readUnsignedByte());
			// and it can grow as any other
			copy.position = 300;
			copy.writeInt(0x01020304);
			copy.position = 300;
			Assert.equals(0x01020304, copy.readInt());
			reopen("so4").clear();
		}
	}

	public function test_flush_what_AMF_cannot_hold()
	{
		for (encoding in [ObjectEncoding.AMF3, ObjectEncoding.AMF0])
		{
			var sharedObject = reopen("so4");
			sharedObject.clear();
			sharedObject.objectEncoding = encoding;
			sharedObject.data.a = haxe.ds.Option.Some("é");
			sharedObject.data.b = 1;
			Assert.isTrue(sharedObject.flush() == FLUSHED);
			Assert.isTrue((sharedObject.size : Int) > 0);

			var data = reopen("so4").data;
			Assert.isTrue(Type.enumEq(haxe.ds.Option.Some("é"), data.a));
			Assert.equals(1, data.b);
			reopen("so4").clear();
		}
	}

	private static function toHex(bytes:Bytes):String
	{
		return bytes.toHex();
	}

	/**
		A shared object as another run of the program would get it.
	**/
	@:access(openfl.net.SharedObject)
	private static function reopen(name:String):SharedObject
	{
		SharedObject.__sharedObjects = null;
		return SharedObject.getLocal(name);
	}

	#if sys
	@:access(openfl.net.SharedObject)
	private static function pathOf(name:String):String
	{
		return SharedObject.__getPath("", name);
	}

	public function test_file_AMF()
	{
		for (encoding in [ObjectEncoding.AMF3, ObjectEncoding.AMF0])
		{
			var sharedObject = reopen("so3");
			sharedObject.clear();
			sharedObject.objectEncoding = encoding;
			sharedObject.data.a = 1;
			Assert.isTrue(sharedObject.flush() == FLUSHED);
			Assert.equals(encoding == AMF3 ? "00bf000000185443534f0004000000000003736f33000000030361040100" : "00bf000000205443534f0004000000000003736f3300000000000161003ff000000000000000",
				toHex(File.getBytes(pathOf("so3"))));
			sharedObject.clear();
			Assert.isFalse(FileSystem.exists(pathOf("so3")));
		}
	}

	public function test_file_without_data()
	{
		for (encoding in [ObjectEncoding.AMF3, ObjectEncoding.HXSF])
		{
			var sharedObject = reopen("gone");
			sharedObject.objectEncoding = encoding;
			sharedObject.data.a = 1;
			sharedObject.flush();
			Assert.isTrue(FileSystem.exists(pathOf("gone")));
			Reflect.deleteField(sharedObject.data, "a");
			Assert.isTrue(sharedObject.flush() == FLUSHED);
			Assert.isFalse(FileSystem.exists(pathOf("gone")));
		}
	}

	public function test_file_damaged()
	{
		var hex = "00bf000000175443534f0004000000000003736f330000000303610401";
		var sharedObject = reopen("so3");
		sharedObject.clear();
		sharedObject.data.a = 1;
		sharedObject.flush();
		File.saveBytes(pathOf("so3"), bytesOf(hex));
		// Flash throws an error, and OpenFL has never thrown one
		Assert.notNull(reopen("so3").data);
		Assert.equals(0, Reflect.fields(reopen("so3").data).length);

		// what is no shared object of this name counts as none
		File.saveBytes(pathOf("so3"), bytesOf(hex + "00"));
		Assert.notNull(reopen("so3").data);
		Assert.equals(0, Reflect.fields(reopen("so3").data).length);
		File.saveBytes(pathOf("so3"), bytesOf("00"));
		Assert.equals(0, Reflect.fields(reopen("so3").data).length);
		reopen("so3").clear();
	}

	private static var UNREADABLE:Array<String> = [
		// an object of a class that is not there any more, a file that was cut off, and one with a letter that is wrong
		Bytes.ofString("oy4:herocy4:Heroy4:namey3:Joegg").toHex(), Bytes.ofString("oy1:ai1").toHex(), Bytes.ofString("oy1:a?1g").toHex(),
		// no shared object
		Bytes.ofString("n").toHex(), Bytes.ofString("i5").toHex(), Bytes.ofString("hello").toHex(),
		// in AMF: cut off, of another name, and with nothing but zeros
		"00bf000000175443534f0004000000000003736f330000000303610401", "00bf000000185443534f0004000000000003736f34000000030361040100", "0000000000000000", "00"
	];

	private function __getNames():String
	{
		var names = FileSystem.readDirectory(folder.nativePath);
		names.sort(Reflect.compare);
		return names.join(" ");
	}

	@:access(openfl.net.SharedObject)
	public function test_unreadable_file_stays()
	{
		for (hex in UNREADABLE)
		{
			File.saveBytes(pathOf("so3"), bytesOf(hex));
			var sharedObject = reopen("so3");
			Assert.notNull(sharedObject.data);
			Assert.equals(0, Reflect.fields(sharedObject.data).length);
			Assert.equals(0, (sharedObject.size : Int));
			// neither the program nor its end takes the file away
			Assert.isTrue(sharedObject.flush() == FLUSHED);
			SharedObject.application_onExit(0);
			Assert.equals("so3.sol", __getNames());
			Assert.equals(hex, toHex(File.getBytes(pathOf("so3"))));
			// but who asks for it does
			sharedObject.clear();
			Assert.equals("", __getNames());
			Assert.isTrue(sharedObject.flush() == FLUSHED);
			Assert.equals("", __getNames());
		}
	}

	public function test_unreadable_file_is_kept_when_another_is_written()
	{
		for (encoding in [ObjectEncoding.HXSF, ObjectEncoding.AMF3])
		{
			for (i in 0...UNREADABLE.length)
			{
				File.saveBytes(pathOf("so3"), bytesOf(UNREADABLE[i]));
				var sharedObject = reopen("so3");
				sharedObject.objectEncoding = encoding;
				sharedObject.data.a = i;
				Assert.isTrue(sharedObject.flush() == FLUSHED);
				Assert.equals("so3.sol so3.sol.unreadable", __getNames());
				Assert.equals(UNREADABLE[i], toHex(File.getBytes(pathOf("so3") + ".unreadable")));
				Assert.equals(i, reopen("so3").data.a);

				// only the first time, and the file is like any other from then on
				sharedObject = reopen("so3");
				sharedObject.data.a = "b";
				Assert.isTrue(sharedObject.flush() == FLUSHED);
				Assert.equals("so3.sol so3.sol.unreadable", __getNames());
				Reflect.deleteField(sharedObject.data, "a");
				Assert.isTrue(sharedObject.flush() == FLUSHED);
				Assert.equals("so3.sol.unreadable", __getNames());
				FileSystem.deleteFile(pathOf("so3") + ".unreadable");
			}
		}
	}

	public function test_unreadable_files_do_not_replace_each_other()
	{
		for (i in 0...3)
		{
			File.saveBytes(pathOf("so3"), bytesOf(UNREADABLE[i]));
			var sharedObject = reopen("so3");
			sharedObject.data.a = 1;
			Assert.isTrue(sharedObject.flush() == FLUSHED);
		}
		Assert.equals("so3.sol so3.sol.unreadable so3.sol.unreadable2 so3.sol.unreadable3", __getNames());
		for (i in 0...3)
		{
			Assert.equals(UNREADABLE[i], toHex(File.getBytes(pathOf("so3") + ".unreadable" + (i == 0 ? "" : Std.string(i + 1)))));
		}
	}

	public function test_readable_file_without_data_is_deleted()
	{
		File.saveBytes(pathOf("so3"), Bytes.ofString("og"));
		Assert.isTrue(reopen("so3").flush() == FLUSHED);
		Assert.equals("", __getNames());
	}

	/**
		What another program is writing is empty at first. There is nothing in
		it to keep, but it is not for this one to delete.
	**/
	public function test_empty_file_stays()
	{
		File.saveBytes(pathOf("so3"), Bytes.alloc(0));
		var sharedObject = reopen("so3");
		Assert.isTrue(sharedObject.flush() == FLUSHED);
		Assert.equals("so3.sol", __getNames());
		sharedObject.data.a = 1;
		Assert.isTrue(sharedObject.flush() == FLUSHED);
		Assert.equals("so3.sol", __getNames());
		Assert.equals(1, reopen("so3").data.a);
	}

	private function __put(name:String, bytes:Bytes):Void
	{
		var path = folder.nativePath + "/" + name;
		if (FileSystem.exists(path)) FileSystem.deleteFile(path);
		if (bytes != null) File.saveBytes(path, bytes);
	}

	/**
		What a program that was stopped while it saved leaves on the disk: the
		data from before, or the new data, but never none.
	**/
	public function test_flush_that_was_stopped()
	{
		for (encoding in [ObjectEncoding.HXSF, ObjectEncoding.AMF3])
		{
			var files:Array<Bytes> = [];
			for (value in ["old", "new"])
			{
				var sharedObject = reopen("so3");
				sharedObject.objectEncoding = encoding;
				sharedObject.data.a = value;
				sharedObject.flush();
				Assert.equals("so3.sol", __getNames());
				files.push(File.getBytes(pathOf("so3")));
			}
			var before = files[0];
			var after = files[1];
			for (length in [0, 1, after.length >> 1, after.length - 1])
			{
				var cut = after.sub(0, length);
				var states:Array<Array<Dynamic>> = [
					// file, its copy, and what is read
					[before, cut, "old"], [before, after, "old"], [cut, after, "new"], [null, after, "new"], [after, after, "new"], [after, null, "new"],
					[null, cut, null]
				];
				for (state in states)
				{
					for (action in ["flush", "change", "delete", "clear"])
					{
						__put("so3.sol", state[0]);
						__put("so3.sol.saving", state[1]);
						var sharedObject = reopen("so3");
						Assert.equals(state[2], sharedObject.data.a);
						var expected:Dynamic = state[2];
						switch (action)
						{
							case "change":
								sharedObject.data.a = expected = "newer";
							case "delete":
								Reflect.deleteField(sharedObject.data, "a");
								expected = null;
							case "clear":
								sharedObject.clear();
								expected = null;
							default:
						}
						Assert.isTrue(sharedObject.flush() == FLUSHED);
						Assert.equals(expected == null ? "" : "so3.sol", __getNames());
						Assert.equals(expected, reopen("so3").data.a);
					}
				}
			}
		}
	}

	public function test_flush_that_fails()
	{
		var sharedObject = reopen("so3");
		sharedObject.data.a = "old";
		sharedObject.flush();
		// no new file can be made, as on a disk that is full
		FileSystem.createDirectory(pathOf("so3") + ".saving");
		sharedObject.data.a = "new";
		Assert.isTrue(sharedObject.flush() == PENDING);
		Assert.equals("old", reopen("so3").data.a);

		// it works again as soon as one can
		FileSystem.deleteDirectory(pathOf("so3") + ".saving");
		Assert.isTrue(sharedObject.flush() == FLUSHED);
		Assert.equals("so3.sol", __getNames());
		Assert.equals("new", reopen("so3").data.a);

		// the file itself cannot be written, but its copy can
		FileSystem.deleteFile(pathOf("so3"));
		FileSystem.createDirectory(pathOf("so3"));
		sharedObject.data.a = "newer";
		Assert.isTrue(sharedObject.flush() == PENDING);
		Assert.equals("newer", reopen("so3").data.a);
		FileSystem.deleteDirectory(pathOf("so3"));
		Assert.isTrue(sharedObject.flush() == FLUSHED);
		Assert.equals("so3.sol", __getNames());
		Assert.equals("newer", reopen("so3").data.a);
	}

	@:access(openfl.net.SharedObject)
	public function test_exit_saves_the_others()
	{
		var names = ["so1", "so2", "so3", "so4", "so5"];
		for (bad in names)
		{
			SharedObject.__sharedObjects = null;
			for (name in names)
			{
				SharedObject.getLocal(name).data.a = 1;
			}
			// what Haxe's format cannot hold
			SharedObject.getLocal(bad).data.f = function() {};
			Assert.raises(function() SharedObject.application_onExit(0));
			for (name in names)
			{
				Assert.equals(name != bad, FileSystem.exists(pathOf(name)));
				if (name != bad) FileSystem.deleteFile(pathOf(name));
			}
		}
	}
	#end

	public function test_reopen()
	{
		for (encoding in [ObjectEncoding.AMF3, ObjectEncoding.AMF0, ObjectEncoding.HXSF])
		{
			var shared = {q: 1};
			var sharedObject = reopen("nm/sub");
			sharedObject.clear();
			sharedObject.objectEncoding = encoding;
			sharedObject.data.o = [shared, shared];
			sharedObject.data.p = shared;
			sharedObject.data.text = "é";
			Assert.isTrue(sharedObject.flush() == FLUSHED);

			var data = reopen("nm/sub").data;
			Assert.isFalse(data == sharedObject.data);
			Assert.equals("é", data.text);
			Assert.equals(1, data.p.q);
			// Haxe's serializer keeps no references
			Assert.equals(encoding != HXSF, data.o[0] == data.o[1]);
			Assert.equals(encoding != HXSF, data.o[1] == data.p);
			Assert.equals((ObjectEncoding.HXSF : Int), (reopen("nm/sub").objectEncoding : Int));
			reopen("nm/sub").clear();
			Assert.equals(0, Reflect.fields(reopen("nm/sub").data).length);
		}
	}

	/**
		What `getLocal()` reads of a file, and null for one that is no shared object.
	**/
	private static function decode(encoding:Int, body:String, header:String = "5443534f000400000000"):Dynamic
	{
		var hex = header + "0003736f33" + "000000" + StringTools.hex(encoding, 2) + body;
		return AMFSharedObject.decode("so3", ByteArray.fromBytes(bytesOf("00bf" + StringTools.hex(hex.length >> 1, 8) + hex)));
	}

	public function test_decode()
	{
		Assert.equals(1, decode(3, "0361040100").a);
		Assert.equals(1, decode(0, "000161003ff000000000000000").a);
		var data = decode(3, "037406036f00020909010a0b0103710401010a02060206020003700a0200");
		Assert.equals("o", data.t);
		Assert.isTrue(data.o[0] == data.p);
		data = decode(0,
			"0001740200016f0000016f080000000400013003000171003ff00000000000000000090001310700010001320200016f0001330200016f0000090000017007000100");
		Assert.equals("o", data.t);
		Assert.isTrue(data.o[0] == data.p);

		// the byte after a value may be another
		Assert.equals(2, decode(3, "03610401050362040200").b);
		// so may be the three before the encoding
		data = AMFSharedObject.decode("so3", ByteArray.fromBytes(bytesOf("00bf000000185443534f0004000000000003736f33010203030361040100")));
		Assert.equals(1, data.a);
	}

	public function test_decode_other_files()
	{
		Assert.isNull(decode(3, "0361040100", "5443535f000400000000"));
		Assert.isNull(decode(3, "0361040100", "5443534f000500000000"));
		Assert.isNull(decode(3, "0361040100", "5443534f000400000001"));
		Assert.isNull(AMFSharedObject.decode("other", ByteArray.fromBytes(bytesOf("00bf000000185443534f0004000000000003736f33000000030361040100"))));
		// a length that is one too many, one too few, and another first byte
		Assert.isNull(AMFSharedObject.decode("so3", ByteArray.fromBytes(bytesOf("00bf000000195443534f0004000000000003736f33000000030361040100"))));
		Assert.isNull(AMFSharedObject.decode("so3", ByteArray.fromBytes(bytesOf("00bf000000175443534f0004000000000003736f33000000030361040100"))));
		Assert.isNull(AMFSharedObject.decode("so3", ByteArray.fromBytes(bytesOf("01bf000000185443534f0004000000000003736f33000000030361040100"))));
		Assert.isNull(AMFSharedObject.decode("so3", ByteArray.fromBytes(bytesOf("00"))));
	}

	public function test_decode_cut()
	{
		for (body in ["03610401", "036104010003620504", "0361040100076364"])
		{
			Assert.raises(function() decode(3, body), openfl.errors.EOFError);
		}
	}
	#end

	#if !flash
	#if sys
	public function test_file_empty()
	{
		var sharedObject = reopen("so3");
		sharedObject.data.a = 1;
		sharedObject.flush();
		// neither an empty file nor another text is an error
		for (hex in ["", "6162"])
		{
			File.saveBytes(pathOf("so3"), bytesOf(hex));
			Assert.notNull(reopen("so3").data);
			Assert.equals(0, Reflect.fields(reopen("so3").data).length);
		}
		reopen("so3").clear();
	}
	#end

	public function test_size_of_what_cannot_be_written()
	{
		var sharedObject = SharedObject.getLocal("so4");
		sharedObject.objectEncoding = HXSF;
		sharedObject.data.f = function() {};
		Assert.equals(0, (sharedObject.size : Int));
	}
	#end

	public function test_preventBackup()
	{
		Assert.isFalse(SharedObject.preventBackup);
		// an assignment has the value that was assigned, whatever the property makes of it
		Assert.isTrue(SharedObject.preventBackup = true);
		Assert.isFalse(SharedObject.preventBackup);
	}

	public function test_of_domain()
	{
		// AIR 32 has the two methods, but not what they do
		var calls:Array<String->Int> = [SharedObject.deleteAll, SharedObject.getDiskUsage];
		for (call in calls)
		{
			for (url in ["", "localhost", "http://www.example.com/"])
			{
				var id = 0;
				try
				{
					call(url);
				}
				catch (e:Error)
				{
					id = e.errorID;
				}
				Assert.equals(2014, id);
			}
			Assert.raises(function() call(null), TypeError);
		}
	}

	public function test_getLocal_name_error()
	{
		var id = 0;
		try
		{
			SharedObject.getLocal("a b");
		}
		catch (e:Error)
		{
			id = e.errorID;
		}
		Assert.equals(2134, id);
	}
}

class SharedObjectExternal implements IExternalizable
{
	public function new() {}

	public function readExternal(input:IDataInput):Void {}

	public function writeExternal(output:IDataOutput):Void {}
}
