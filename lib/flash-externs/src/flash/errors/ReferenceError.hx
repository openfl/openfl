package flash.errors;

#if flash
@:native("ReferenceError") extern class ReferenceError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef ReferenceError = openfl.errors.ReferenceError;
#end
