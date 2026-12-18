package flash.errors;

#if flash
extern class MemoryError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef MemoryError = openfl.errors.MemoryError;
#end
