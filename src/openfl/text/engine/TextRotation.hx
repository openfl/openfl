package openfl.text.engine;

#if !flash
/**
	The TextRotation class is an enumeration of constant values for a rotation. They are
	used by the `textRotation` property of the ElementFormat and ContentElement classes and
	the `lineRotation` property of the TextBlock class.

	@see `openfl.text.engine.ElementFormat.textRotation`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract TextRotation(String) from String to String
{
	/**
		Turns full width and wide characters by 90 degrees counterclockwise, as vertical
		text needs it. The turn depends on the properties of the Unicode characters. Only
		`ElementFormat.textRotation` accepts this value.
	**/
	public var AUTO = "auto";

	/**
		No rotation.
	**/
	public var ROTATE_0 = "rotate0";

	/**
		A rotation of 180 degrees.
	**/
	public var ROTATE_180 = "rotate180";

	/**
		A rotation of 270 degrees clockwise.
	**/
	public var ROTATE_270 = "rotate270";

	/**
		A rotation of 90 degrees clockwise.
	**/
	public var ROTATE_90 = "rotate90";
}
#else
typedef TextRotation = flash.text.engine.TextRotation;
#end
