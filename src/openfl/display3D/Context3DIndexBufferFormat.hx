package openfl.display3D;

#if !flash
#if !openfljs
#if cs
import openfl.utils._internal.NullUtils;
#end

/**
	Defines the values to use for specifying the size of the indices in an index buffer.

	Flash Player and AIR have 16-bit indices only, so this class is not available on the
	Flash target.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract Context3DIndexBufferFormat(Null<Int>)
{
	/**
		Each index is a 16-bit unsigned integer, up to 65535. This is the default.
	**/
	public var UINT16 = 0;

	/**
		Each index is a 32-bit unsigned integer, so that triangles can use more than 65536
		vertices. Such a buffer takes twice the memory.

		WebGL 1 and OpenGL ES 2 only have it as an extension. Where that is missing,
		`createIndexBuffer()` throws an error.
	**/
	public var UINT32 = 1;

	@:from private static function fromString(value:String):Context3DIndexBufferFormat
	{
		return switch (value)
		{
			case "uint16": UINT16;
			case "uint32": UINT32;
			default: null;
		}
	}

	@:to private function toString():String
	{
		return switch (cast this : Context3DIndexBufferFormat)
		{
			case Context3DIndexBufferFormat.UINT16: "uint16";
			case Context3DIndexBufferFormat.UINT32: "uint32";
			default: null;
		}
	}

	#if cs
	@:op(A == B) private static function equals(a:Context3DIndexBufferFormat, b:Context3DIndexBufferFormat):Bool
	{
		return NullUtils.intEquals(cast a, cast b);
	}

	@:op(A != B) private static inline function notEquals(a:Context3DIndexBufferFormat, b:Context3DIndexBufferFormat):Bool
	{
		return !equals(a, b);
	}
	#end
}
#else
@SuppressWarnings("checkstyle:FieldDocComment") #if (haxe_ver >= 4.0) enum #else @:enum #end abstract Context3DIndexBufferFormat(String) from String to String
{
	public var UINT16 = "uint16";
	public var UINT32 = "uint32";
}
#end
#end
