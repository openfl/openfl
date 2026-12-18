package flash.errors;

#if flash
@:native("URIError") extern class URIError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef URIError = openfl.errors.URIError;
#end
