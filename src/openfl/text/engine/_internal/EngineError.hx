package openfl.text.engine._internal;

#if !flash
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.IllegalOperationError;
import openfl.errors.RangeError;
import openfl.errors.TypeError;

/**
	The errors that the classes of this package have in common, as AIR 32 gives them.
**/
@:noCompletion
@:dox(hide)
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class EngineError
{
	/**
		For a value that is none of the constants of its class.
	**/
	public static function constant(name:String, value:Null<String>):Error
	{
		if (value == null) return missing(name);
		return new ArgumentError("Error #2008: Parameter " + name + " must be one of the accepted values.", 2008);
	}

	public static function index():Error
	{
		return new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
	}

	public static function invalid():Error
	{
		return new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
	}

	public static function locked(className:String, id:Int):Error
	{
		return new IllegalOperationError("Error #" + id + ": The " + className + " object is locked and cannot be modified.", id);
	}

	public static function missing(name:String):Error
	{
		return new TypeError("Error #2007: Parameter " + name + " must be non-null.", 2007);
	}

	public static function noInstance(className:String):Error
	{
		return new ArgumentError("Error #2012: " + className + " class cannot be instantiated.", 2012);
	}
}
#end
