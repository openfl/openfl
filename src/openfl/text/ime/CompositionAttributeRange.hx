package openfl.text.ime;

#if !flash
/**
	The CompositionAttributeRange class describes a clause of the text that a
	user composes with an input method editor (IME), so that a client can draw
	it as it stands: text as typed, text that was converted, and the clause that
	is being changed.

	@see `openfl.text.ime.IIMEClient.updateComposition()`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class CompositionAttributeRange
{
	/**
		Whether the IME has converted the clause, which waits for the user to
		accept it. Outside of Flash Player and AIR, the system does not tell, and
		it is `false`.
	**/
	public var converted:Bool;

	/**
		The end of the clause, counted from the start of the composition.
	**/
	public var relativeEnd:Int;

	/**
		The start of the clause, counted from the start of the composition.
	**/
	public var relativeStart:Int;

	/**
		Whether the clause is the one that is being changed.
	**/
	public var selected:Bool;

	/**
		Creates a CompositionAttributeRange object.

		@param relativeStart The start of the clause, counted from the start of
							 the composition.
		@param relativeEnd   The end of the clause, counted from the start of
							 the composition.
		@param selected      Whether the clause is the one that is being changed.
		@param converted     Whether the IME has converted the clause.
	**/
	public function new(relativeStart:Int, relativeEnd:Int, selected:Bool, converted:Bool)
	{
		this.relativeStart = relativeStart;
		this.relativeEnd = relativeEnd;
		this.selected = selected;
		this.converted = converted;
	}
}
#else
typedef CompositionAttributeRange = flash.text.ime.CompositionAttributeRange;
#end
