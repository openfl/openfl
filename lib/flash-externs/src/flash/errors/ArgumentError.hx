package flash.errors;

#if flash
@:native("ArgumentError") extern class ArgumentError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef ArgumentError = openfl.errors.ArgumentError;
#end
