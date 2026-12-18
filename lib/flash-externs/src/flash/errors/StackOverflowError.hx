package flash.errors;

#if flash
extern class StackOverflowError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef StackOverflowError = openfl.errors.StackOverflowError;
#end
