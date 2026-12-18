package flash.errors;

#if flash
@:native("DefinitionError") extern class DefinitionError extends Error
{
	public function new(message:String = "", id:Int = 0);
}
#else
typedef DefinitionError = openfl.errors.DefinitionError;
#end
