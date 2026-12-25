package openfl.text.engine;

#if !flash
/**
	The TextLineValidity class is an enumeration of constant values for the `validity`
	property of the TextLine class.

	@see `openfl.text.engine.TextLine.validity`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract TextLineValidity(String) from String to String
{
	/**
		The line no longer fits the text block, since its content or its settings have
		changed.
	**/
	public var INVALID = "invalid";

	/**
		The line follows one that was created again after a change, and may no longer fit
		it. It becomes valid when the next line that is created proves to be the same.
	**/
	public var POSSIBLY_INVALID = "possiblyInvalid";

	/**
		The line no longer belongs to a text block and does not change any more.
	**/
	public var STATIC = "static";

	/**
		The line fits the text block.
	**/
	public var VALID = "valid";
}
#else
typedef TextLineValidity = flash.text.engine.TextLineValidity;
#end
