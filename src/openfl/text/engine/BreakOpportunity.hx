package openfl.text.engine;

#if !flash
/**
	The BreakOpportunity class is an enumeration of constant values for the
	`breakOpportunity` property of the ElementFormat class. The property says where a line
	may end inside text with that format.

	@see `openfl.text.engine.ElementFormat.breakOpportunity`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract BreakOpportunity(String) from String to String
{
	/**
		Every character is a mandatory place to break a line, so each one gets a line of its
		own.
	**/
	public var ALL = "all";

	/**
		A line can end after any character, so words are not kept together.
	**/
	public var ANY = "any";

	/**
		A line can end where the properties of the Unicode characters allow it, such as
		between words and after hyphens. This is the default.
	**/
	public var AUTO = "auto";

	/**
		A line can end nowhere inside the text.
	**/
	public var NONE = "none";
}
#else
typedef BreakOpportunity = flash.text.engine.BreakOpportunity;
#end
