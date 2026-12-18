package flash.errors;

#if flash
@:native("ReferenceError") extern class ReferenceError extends Error
{
	public function new(message:String = "");
}
#else
typedef ReferenceError = openfl.errors.ReferenceError;
#end
