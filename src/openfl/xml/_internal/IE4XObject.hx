package openfl.xml._internal;

#if !flash
/**
	What `openfl.Lib.delete()` needs of an XML or XMLList value. Lib refers to
	this interface so that the XML classes are only compiled into a project
	that uses them.
**/
@:noCompletion
interface IE4XObject
{
	/**
		The `delete` operator: section 11.4.1. `name` is a property name, or
		the index of an item for a list.
	**/
	public function deleteProperty(name:Dynamic):Bool;
}
#end
