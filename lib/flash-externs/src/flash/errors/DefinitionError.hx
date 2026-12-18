package flash.errors;

#if flash
@:native("DefinitionError") extern class DefinitionError extends Error
{
	public function new(message:String = "");
}
#else
typedef DefinitionError = openfl.errors.DefinitionError;
#end
