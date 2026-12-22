package flash.errors;

#if flash
@:native("UninitializedError") extern class UninitializedError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef UninitializedError = openfl.errors.UninitializedError;
#end
