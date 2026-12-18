package openfl.errors;

#if !flash
/**
	The MemoryError exception is thrown when a memory allocation request fails.

	On a desktop machine, memory allocation failures are rare unless an
	allocation request is extremely large, such as a request for more bytes
	than a 32-bit program can address.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class MemoryError extends Error
{
	/**
		Creates a new MemoryError object.

		@param message A string associated with the error object.
		@param id      A reference number to associate with the specific error message.
	**/
	public function new(message:String = "", id:Int = 0)
	{
		super(message, id);

		name = "MemoryError";
	}
}
#else
typedef MemoryError = flash.errors.MemoryError;
#end
