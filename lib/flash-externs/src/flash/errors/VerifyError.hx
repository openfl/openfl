package flash.errors;

#if flash
@:native("VerifyError") extern class VerifyError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef VerifyError = openfl.errors.VerifyError;
#end
