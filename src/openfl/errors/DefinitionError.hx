package openfl.errors;

#if !flash
/**
	The DefinitionError class represents an error that occurs when user code
	attempts to define an identifier that is already defined. This error
	commonly occurs when a class, interface or function is defined a second
	time.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class DefinitionError extends Error
{
	/**
		Creates a new DefinitionError object.

		@param	message	A string associated with the error object.
		@param	id	A reference number to associate with the specific error message.
	**/
	public function new(message:String = "", id:Int = 0)
	{
		super(message, id);

		name = "DefinitionError";
	}
}
#else
typedef DefinitionError = flash.errors.DefinitionError;
#end
