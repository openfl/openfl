package openfl.utils._internal;

import haxe.io.Bytes;
#if (lime_cffi && !macro && (lime >= "8.4.0"))
import lime._internal.backend.native.NativeCFFI;
#end
#if sys
import sys.io.File;
#end

/**
	Random bytes that nobody can guess, from the source that the system or the
	browser has for keys.
**/
#if (lime_cffi && !macro && (lime >= "8.4.0"))
@:access(lime._internal.backend.native.NativeCFFI)
#end
@:noCompletion class SecureRandom
{
	/**
		Returns `length` random bytes, or `null` where there is no such source.
	**/
	public static function getBytes(length:Int):Bytes
	{
		#if js
		var source:Dynamic = #if haxe4 js.Syntax.code #else untyped __js__ #end ("typeof crypto != 'undefined' ? crypto : null");
		if (source == null) return null;

		var bytes = Bytes.alloc(length);
		source.getRandomValues(new #if haxe4 js.lib.Uint8Array #else js.html.Uint8Array #end (bytes.getData()));
		return bytes;
		#elseif (lime_cffi && !macro && (lime >= "8.4.0"))
		var bytes = Bytes.alloc(length);
		return NativeCFFI.lime_system_get_secure_random_bytes(bytes, 0, length) ? bytes : null;
		#elseif sys
		// Windows has no file for it, and this fails
		try
		{
			var input = File.read("/dev/urandom");
			var bytes = input.read(length);
			input.close();
			return bytes;
		}
		catch (e:Dynamic)
		{
			return null;
		}
		#else
		return null;
		#end
	}
}
