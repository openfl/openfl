package openfl.data;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
import haxe.io.Bytes;
import openfl.errors.ArgumentError;
import openfl.errors.IOError;
import openfl.errors.IllegalOperationError;
import openfl.utils.ByteArray;
#if (lime >= "8.4.0")
import lime.system.SecureStorage;
#end

/**
	The EncryptedLocalStore class keeps items for the application, encrypted, from
	one run to the next. Use it for small secrets, such as a password or the token
	of a session. An item is a ByteArray object, found by its name, and only the
	application that set it, run by the same user, can get it.

	_OpenFL target support:_ Except when targeting AIR, this needs Lime 8.4.0 or
	later. The items belong to the package name of the application. They are kept
	in files that Windows encrypts for the user, in the Keychain of macOS and iOS,
	in the keyring of a Linux desktop, and with a key of the Android Keystore.
	Check `isSupported` first: on Linux there may be no keyring.

	With `stronglyBound`, AIR gave an item only to the same files of the
	application. OpenFL leaves this out, as AIR itself has it off by default.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class EncryptedLocalStore
{
	/**
		Whether items can be kept on this system.
	**/
	public static var isSupported(get, never):Bool;

	@:noCompletion private function new() {}

	/**
		Gives the item with the specified name.

		@param name The name of the item.
		@return A new ByteArray object with its position at 0, or `null` when there is
				no such item.
		@throws ArgumentError `name` is `null` (#2007) or empty (#2085).
		@throws IllegalOperationError Items cannot be kept on this system (#2014).
	**/
	public static function getItem(name:String):ByteArray
	{
		name = __checkName(name);

		#if (lime >= "8.4.0")
		var bytes = SecureStorage.get(name);
		return bytes != null ? ByteArray.fromBytes(bytes) : null;
		#else
		return null;
		#end
	}

	/**
		Removes the item with the specified name. Without such an item, nothing
		happens.

		@param name The name of the item.
		@throws ArgumentError `name` is `null` (#2007) or empty (#2085).
		@throws IllegalOperationError Items cannot be kept on this system (#2014).
		@throws IOError The system did not remove the item (#2038).
	**/
	public static function removeItem(name:String):Void
	{
		name = __checkName(name);

		#if (lime >= "8.4.0")
		if (!SecureStorage.remove(name)) __throwIOError();
		#end
	}

	/**
		Removes all items of the application.

		@throws IllegalOperationError Items cannot be kept on this system (#2014).
		@throws IOError The system did not remove the items (#2038).
	**/
	public static function reset():Void
	{
		__checkSupport();

		#if (lime >= "8.4.0")
		if (!SecureStorage.clear()) __throwIOError();
		#end
	}

	/**
		Keeps an item under the specified name, in place of one it had before.

		@param name          The name of the item.
		@param data          The bytes to keep: all of them, whatever the position is.
							 An empty ByteArray object keeps no item.
		@param stronglyBound Not used.
		@throws ArgumentError `name` or `data` is `null` (#2007), or `name` is empty
							  (#2085).
		@throws IllegalOperationError Items cannot be kept on this system (#2014).
		@throws IOError The system did not keep the item (#2038).
	**/
	public static function setItem(name:String, data:ByteArray, stronglyBound:Bool = false):Void
	{
		name = __checkName(name);
		if (data == null) throw new ArgumentError("Error #2007: Parameter data must be non-null.", 2007);

		#if (lime >= "8.4.0")
		var length:Int = data.length;

		if (length == 0)
		{
			if (!SecureStorage.remove(name)) __throwIOError();
			return;
		}

		// A ByteArray object can have more room than bytes
		var bytes = Bytes.alloc(length);
		bytes.blit(0, data, 0, length);
		if (!SecureStorage.set(name, bytes)) __throwIOError();
		#end
	}

	@:noCompletion private static function __checkName(name:String):String
	{
		if (name == null) throw new ArgumentError("Error #2007: Parameter name must be non-null.", 2007);

		// As in AIR, a name ends at a zero character
		var end = name.indexOf("\x00");
		if (end != -1) name = name.substring(0, end);
		if (name == "") throw new ArgumentError("Error #2085: Parameter name must be non-empty string.", 2085);

		__checkSupport();
		return name;
	}

	@:noCompletion private static function __checkSupport():Void
	{
		if (!isSupported) throw new IllegalOperationError("Error #2014: Feature is not available at this time.", 2014);
	}

	@:noCompletion private static function __throwIOError():Void
	{
		throw new IOError("Error #2038: File I/O Error.", 2038);
	}

	// Get & Set Methods
	@:noCompletion private static function get_isSupported():Bool
	{
		#if (lime >= "8.4.0")
		return SecureStorage.isSupported;
		#else
		return false;
		#end
	}
}
#else
#if air
typedef EncryptedLocalStore = flash.data.EncryptedLocalStore;
#end
#end
