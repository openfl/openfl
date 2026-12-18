package openfl.errors;

#if !flash
/**
	The VerifyError class represents an error that occurs when a malformed or
	corrupted SWF file is encountered.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class VerifyError extends Error
{
	/**
		Creates a new VerifyError object.

		@param	message	A string associated with the error object.
		@param	id	A reference number to associate with the specific error message.
	**/
	public function new(message:String = "", id:Int = 0)
	{
		super(message, id);

		name = "VerifyError";
	}
}
#else
typedef VerifyError = flash.errors.VerifyError;
#end
