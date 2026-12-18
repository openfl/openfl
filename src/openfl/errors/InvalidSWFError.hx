package openfl.errors;

#if !flash
/**
	The Flash runtimes throw this exception when they encounter a corrupted SWF
	file.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class InvalidSWFError extends Error
{
	/**
		Creates a new InvalidSWFError object.

		@param message A string associated with the error object.
		@param id      A reference number to associate with the specific error message.
	**/
	public function new(message:String = "", id:Int = 0)
	{
		super(message, id);

		name = "InvalidSWFError";
	}
}
#else
typedef InvalidSWFError = flash.errors.InvalidSWFError;
#end
