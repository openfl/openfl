package openfl.errors;

#if !flash
/**
	A SyntaxError exception is thrown when a parsing error occurs, for one of
	the following reasons:

	- The RegExp class parses an invalid regular expression.
	- The XML or XMLDocument class parses invalid XML.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SyntaxError extends Error
{
	/**
		Creates a new SyntaxError object.

		@param	message	A string associated with the error object.
		@param	id	A reference number to associate with the specific error message.
	**/
	public function new(message:String = "", id:Int = 0)
	{
		super(message, id);

		name = "SyntaxError";
	}
}
#else
typedef SyntaxError = flash.errors.SyntaxError;
#end
