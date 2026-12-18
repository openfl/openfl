package flash.errors;

#if flash
@:native("SecurityError") extern class SecurityError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef SecurityError = openfl.errors.SecurityError;
#end
