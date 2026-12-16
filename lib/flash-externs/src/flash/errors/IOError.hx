package flash.errors;

#if flash
extern class IOError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef IOError = openfl.errors.IOError;
#end
