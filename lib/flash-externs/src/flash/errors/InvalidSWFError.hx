package flash.errors;

#if flash
extern class InvalidSWFError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef InvalidSWFError = openfl.errors.InvalidSWFError;
#end
