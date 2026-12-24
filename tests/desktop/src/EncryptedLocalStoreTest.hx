package;

import openfl.data.EncryptedLocalStore;
import openfl.errors.ArgumentError;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Test;
#if !flash
import openfl.errors.IllegalOperationError;
#if (lime >= "8.4.0")
import lime.app.Application;
import lime.system.System;
import openfl.errors.IOError;
import sys.FileSystem;
#end
#end

/**
	With names of the test's own, for an application of the test's own. What is expected is what AIR 32 does.
**/
#if (!flash && lime >= "8.4.0")
@:access(lime.app.Application)
@:access(lime.system.System)
#end
class EncryptedLocalStoreTest extends Test
{
	private static inline var NAME:String = "openfl.test.item";
	private static inline var OTHER_NAME:String = "openfl.test.Item";

	private var isUsable:Bool;

	#if (!flash && lime >= "8.4.0")
	private var application:Application;
	private var ownApplication:Application;
	private var ownDirectory:String;
	private var storageDirectory:String;

	public function setup():Void
	{
		application = Application.current;
		storageDirectory = System.__applicationStorageDirectory;

		// Lime keeps the items by the package name, and where Windows keeps files, in the application's directory
		ownApplication = Type.createEmptyInstance(Application);
		ownApplication.meta = ["packageName" => "org.openfl.test.encryptedlocalstore", "company" => "OpenFLTest", "file" => "EncryptedLocalStoreTest"];
		Application.current = ownApplication;
		var directory = Sys.getEnv("TEMP");
		if (directory == null) directory = "/tmp";
		ownDirectory = directory + "/openfl-encrypted-local-store-" + Std.random(0x3FFFFFFF) + "/";
		System.__applicationStorageDirectory = ownDirectory;
		FileSystem.createDirectory(ownDirectory);
		// Lime has a directory for the items on Windows only where that is the target, so not on Neko
		isUsable = EncryptedLocalStore.isSupported #if !windows && Sys.systemName() != "Windows" #end;
	}

	public function teardown():Void
	{
		// Whatever a test left there, only the items and the directory that are the test's own are deleted
		if (isUsable)
		{
			ownApplication.meta.set("packageName", "org.openfl.test.encryptedlocalstore");
			Application.current = ownApplication;
			System.__applicationStorageDirectory = ownDirectory;
			EncryptedLocalStore.reset();
		}

		if (ownDirectory != null && FileSystem.exists(ownDirectory))
		{
			var items = ownDirectory + "SecureStorage";
			if (FileSystem.exists(items))
			{
				for (file in FileSystem.readDirectory(items)) FileSystem.deleteFile(items + "/" + file);
				FileSystem.deleteDirectory(items);
			}
			FileSystem.deleteDirectory(ownDirectory);
		}

		isUsable = false;
		ownDirectory = null;
		System.__applicationStorageDirectory = storageDirectory;
		Application.current = application;
	}
	#else
	public function setup():Void
	{
		isUsable = EncryptedLocalStore.isSupported;
	}

	public function teardown():Void
	{
		if (!isUsable) return;
		EncryptedLocalStore.removeItem(NAME);
		EncryptedLocalStore.removeItem(OTHER_NAME);
	}
	#end

	private function isUnsupported():Bool
	{
		if (!isUsable) Assert.pass();
		return !isUsable;
	}

	private function bytes(text:String):ByteArray
	{
		var data = new ByteArray();
		data.writeUTFBytes(text);
		return data;
	}

	private function text(name:String):String
	{
		var data = EncryptedLocalStore.getItem(name);
		if (data == null) return null;
		Assert.equals(0, data.position);
		return data.readUTFBytes(data.length);
	}

	private function checkError(run:Void->Void, errorID:Int, message:String, ?pos:haxe.PosInfos):Void
	{
		try
		{
			run();
			Assert.fail("no error", pos);
		}
		catch (e:ArgumentError)
		{
			Assert.equals(errorID, e.errorID, null, pos);
			Assert.equals(message, e.message, null, pos);
		}
	}

	public function test_isSupported():Void
	{
		#if (flash || ((lime >= "8.4.0") && (windows || mac)))
		Assert.isTrue(EncryptedLocalStore.isSupported);
		#elseif (lime < "8.4.0")
		Assert.isFalse(EncryptedLocalStore.isSupported);
		#else
		// A keyring may be missing
		Assert.pass();
		#end
	}

	public function test_items():Void
	{
		if (isUnsupported()) return;
		Assert.isNull(EncryptedLocalStore.getItem(NAME));
		EncryptedLocalStore.setItem(NAME, bytes("abc"));
		Assert.equals("abc", text(NAME));
		Assert.isNull(EncryptedLocalStore.getItem(OTHER_NAME));

		EncryptedLocalStore.setItem(NAME, bytes("de"), true);
		EncryptedLocalStore.setItem(OTHER_NAME, bytes("K"));
		Assert.equals("de", text(NAME));
		Assert.equals("K", text(OTHER_NAME));

		EncryptedLocalStore.removeItem(NAME);
		Assert.isNull(EncryptedLocalStore.getItem(NAME));
		Assert.equals("K", text(OTHER_NAME));
		EncryptedLocalStore.removeItem(NAME);
		Assert.isNull(EncryptedLocalStore.getItem(NAME));
	}

	public function test_bytes():Void
	{
		if (isUnsupported()) return;
		var data = new ByteArray();
		for (i in 0...256) data.writeByte(i);
		data.position = 3;
		EncryptedLocalStore.setItem(NAME, data);
		// All of it, whatever the position is
		Assert.equals(3, data.position);

		var kept = EncryptedLocalStore.getItem(NAME);
		Assert.equals(256, kept.length);
		var isSame = true;
		for (i in 0...256)
		{
			var byte:Int = kept.readUnsignedByte();
			if (byte != i) isSame = false;
		}
		Assert.isTrue(isSame);
		Assert.notEquals(kept, EncryptedLocalStore.getItem(NAME));
	}

	public function test_emptyItem():Void
	{
		if (isUnsupported()) return;
		EncryptedLocalStore.setItem(NAME, bytes("abc"));
		EncryptedLocalStore.setItem(NAME, new ByteArray());
		Assert.isNull(EncryptedLocalStore.getItem(NAME));
	}

	public function test_nameWithAZero():Void
	{
		if (isUnsupported()) return;
		EncryptedLocalStore.setItem(NAME + "\x00rest", bytes("z"));
		Assert.equals("z", text(NAME));
		Assert.equals("z", text(NAME + "\x00other"));
	}

	public function test_errors():Void
	{
		if (isUnsupported()) return;
		var data = bytes("a");
		var isNull = "Error #2007: Parameter name must be non-null.";
		checkError(function() EncryptedLocalStore.setItem(null, data), 2007, isNull);
		checkError(function() EncryptedLocalStore.getItem(null), 2007, isNull);
		checkError(function() EncryptedLocalStore.removeItem(null), 2007, isNull);
		var isEmpty = "Error #2085: Parameter name must be non-empty string.";
		checkError(function() EncryptedLocalStore.setItem("", data), 2085, isEmpty);
		checkError(function() EncryptedLocalStore.getItem(""), 2085, isEmpty);
		checkError(function() EncryptedLocalStore.removeItem(""), 2085, isEmpty);

		EncryptedLocalStore.setItem(NAME, data);
		checkError(function() EncryptedLocalStore.setItem(NAME, null), 2007, "Error #2007: Parameter data must be non-null.");
		Assert.equals("a", text(NAME));
	}

	#if (!flash && lime >= "8.4.0")
	public function test_reset():Void
	{
		// In AIR this would empty the store of the application the test runs in
		if (isUnsupported()) return;
		EncryptedLocalStore.setItem(NAME, bytes("a"));
		EncryptedLocalStore.setItem(OTHER_NAME, bytes("b"));
		EncryptedLocalStore.reset();
		Assert.isNull(EncryptedLocalStore.getItem(NAME));
		Assert.isNull(EncryptedLocalStore.getItem(OTHER_NAME));
	}

	public function test_failure():Void
	{
		// Without a package name Lime keeps nothing. An item that is lost must not go unnoticed
		if (isUnsupported()) return;
		Application.current.meta.remove("packageName");
		for (run in [
			function() EncryptedLocalStore.setItem(NAME, bytes("a")),
			function() EncryptedLocalStore.setItem(NAME, new ByteArray()),
			function() EncryptedLocalStore.removeItem(NAME),
			function() EncryptedLocalStore.reset()
		])
		{
			try
			{
				run();
				Assert.fail("no error");
			}
			catch (e:IOError)
			{
				Assert.equals(2038, e.errorID);
				Assert.equals("Error #2038: File I/O Error.", e.message);
			}
		}
	}
	#end

	#if (!flash && lime < "8.4.0")
	public function test_unsupported():Void
	{
		for (run in [
			function() EncryptedLocalStore.setItem(NAME, bytes("a")),
			function() EncryptedLocalStore.getItem(NAME),
			function() EncryptedLocalStore.removeItem(NAME),
			function() EncryptedLocalStore.reset()
		])
		{
			try
			{
				run();
				Assert.fail("no error");
			}
			catch (e:IllegalOperationError)
			{
				Assert.equals(2014, e.errorID);
			}
		}
	}
	#end
}
