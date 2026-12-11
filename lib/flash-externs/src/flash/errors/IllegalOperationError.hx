package flash.errors;

#if flash
extern class IllegalOperationError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef IllegalOperationError = openfl.errors.IllegalOperationError;
#end
