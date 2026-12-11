package flash.errors;

#if flash
@:native("TypeError") extern class TypeError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef TypeError = openfl.errors.TypeError;
#end
