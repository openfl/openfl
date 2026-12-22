package openfl.globalization._internal;

#if !flash
/**
	What a Collator object has been told to pass over.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class CollationRules
{
	public var ignoreCase:Bool = false;
	public var ignoreCharacterWidth:Bool = false;
	public var ignoreDiacritics:Bool = false;
	public var ignoreKanaType:Bool = false;
	public var ignoreSymbols:Bool = false;
	public var numericComparison:Bool = false;

	public function new() {}
}
#end
