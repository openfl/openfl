package openfl.errors;

#if !flash
/**
	The UninitializedError class is the class of an error that the first
	drafts of ActionScript 3.0 had for a variable that is read before it has a
	value. Neither the Flash runtimes nor OpenFL throw it.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class UninitializedError extends Error
{
	/**
		Creates a new UninitializedError object.

		@param	message	A string associated with the error object.
		@param	id	A reference number to associate with the specific error message.
	**/
	public function new(message:String = "", id:Int = 0)
	{
		super(message, id);

		name = "UninitializedError";
	}
}
#else
typedef UninitializedError = flash.errors.UninitializedError;
#end
