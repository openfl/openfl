package flash.errors;

#if flash
@:native("SyntaxError") extern class SyntaxError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef SyntaxError = openfl.errors.SyntaxError;
#end
