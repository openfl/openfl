package openfl.errors;

#if !flash
/**
	The ScriptTimeoutError exception is thrown when the script timeout interval
	is reached, 15 seconds by default.

	In Flash Player and AIR, only the first ScriptTimeoutError of a script
	can be caught: a second one goes straight to the uncaught error handler.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class ScriptTimeoutError extends Error
{
	/**
		Creates a new ScriptTimeoutError object.

		@param message A string associated with the error object.
		@param id      A reference number to associate with the specific error message.
	**/
	public function new(message:String = "", id:Int = 0)
	{
		super(message, id);

		name = "ScriptTimeoutError";
	}
}
#else
typedef ScriptTimeoutError = flash.errors.ScriptTimeoutError;
#end
