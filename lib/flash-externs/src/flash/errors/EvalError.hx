package flash.errors;

#if flash
@:native("EvalError") extern class EvalError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef EvalError = openfl.errors.EvalError;
#end
