package openfl.display3D;

#if !flash
#if !openfljs
#if cs
import openfl.utils._internal.NullUtils;
#end

/**
	Defines the values to use for how `Context3D.setFillMode()` draws triangles.
**/
@SuppressWarnings("checkstyle:FieldDocComment") #if (haxe_ver >= 4.0) enum #else @:enum #end abstract Context3DFillMode(Null<Int>)
{
	/**
		Triangles are filled.
	**/
	public var SOLID = 0;

	/**
		Only the edges of triangles are drawn, as lines.
	**/
	public var WIREFRAME = 1;

	@:from private static function fromString(value:String):Context3DFillMode
	{
		return switch (value)
		{
			case "solid": SOLID;
			case "wireframe": WIREFRAME;
			default: null;
		}
	}

	@:to private function toString():String
	{
		return switch (cast this : Context3DFillMode)
		{
			case Context3DFillMode.SOLID: "solid";
			case Context3DFillMode.WIREFRAME: "wireframe";
			default: null;
		}
	}

	#if cs
	@:noCompletion @:op(A == B) private static function equals(a:Context3DFillMode, b:Context3DFillMode):Bool
	{
		return NullUtils.intEquals(cast a, cast b);
	}
	#end

	#if cs
	@:noCompletion @:op(A != B) private static function notEquals(a:Context3DFillMode, b:Context3DFillMode):Bool
	{
		return !equals(a, b);
	}
	#end
}
#else
@SuppressWarnings("checkstyle:FieldDocComment") #if (haxe_ver >= 4.0) enum #else @:enum #end abstract Context3DFillMode(String) from String to String
{
	public var SOLID = "solid";
	public var WIREFRAME = "wireframe";
}
#end
#else
typedef Context3DFillMode = flash.display3D.Context3DFillMode;
#end
