package openfl.errors;

#if !flash
/**
	A StackOverflowError exception is thrown when the stack available to the
	script is exhausted.

	A stack holds information about each method call made in a script, such
	as local variables and the place to return to. Infinite recursion, a
	function that calls itself without end, is the usual cause.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class StackOverflowError extends Error
{
	/**
		Creates a new StackOverflowError object.

		@param message A string associated with the error object.
		@param id      A reference number to associate with the specific error message.
	**/
	public function new(message:String = "", id:Int = 0)
	{
		super(message, id);

		name = "StackOverflowError";
	}
}
#else
typedef StackOverflowError = flash.errors.StackOverflowError;
#end
