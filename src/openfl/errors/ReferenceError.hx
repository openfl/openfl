package openfl.errors;

#if !flash
/**
	A ReferenceError exception is thrown when a reference to an undefined
	property is attempted on a sealed (nondynamic) object. References to
	undefined variables also throw a ReferenceError, to point out potential
	bugs in application code.

	A property that is not defined can be read from an instance of a dynamic
	class without throwing a ReferenceError.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class ReferenceError extends Error
{
	/**
		Creates a new ReferenceError object.

		@param	message	A string associated with the error object.
		@param	id	A reference number to associate with the specific error message.
	**/
	public function new(message:String = "", id:Int = 0)
	{
		super(message, id);

		name = "ReferenceError";
	}
}
#else
typedef ReferenceError = flash.errors.ReferenceError;
#end
