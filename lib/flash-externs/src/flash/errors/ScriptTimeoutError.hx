package flash.errors;

#if flash
extern class ScriptTimeoutError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef ScriptTimeoutError = openfl.errors.ScriptTimeoutError;
#end
