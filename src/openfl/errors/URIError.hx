package openfl.errors;

#if !flash
/**
	A URIError exception is thrown when one of the global URI handling functions
	is used in a way that is incompatible with its definition. This exception is
	thrown when an invalid URI is specified to a function that expects a valid
	URI, such as the `encodeURI()` function.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class URIError extends Error
{
	/**
		Creates a new URIError object.

		@param	message	A string associated with the error object.
		@param	id	A reference number to associate with the specific error message.
	**/
	public function new(message:String = "", id:Int = 0)
	{
		super(message, id);

		name = "URIError";
	}
}
#else
typedef URIError = flash.errors.URIError;
#end
