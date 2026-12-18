package openfl.errors;

#if !flash
/**
	The EvalError class represents an error that occurs when user code calls the
	`eval()` function or attempts to use the `new` operator with the
	Function object. Neither is supported in ActionScript 3.0.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class EvalError extends Error
{
	/**
		Creates a new EvalError object.

		@param	message	A string associated with the error object.
		@param	id	A reference number to associate with the specific error message.
	**/
	public function new(message:String = "", id:Int = 0)
	{
		super(message, id);

		name = "EvalError";
	}
}
#else
typedef EvalError = flash.errors.EvalError;
#end
