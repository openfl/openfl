package flash.errors;

#if flash
@:native("RangeError") extern class RangeError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef RangeError = openfl.errors.RangeError;
#end
