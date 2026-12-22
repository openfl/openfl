package openfl.printing;

#if !flash
/**
	The PrintUIOptions class holds what the `start2()` method of a PrintJob object
	asks of the Print dialog box.

	_OpenFL target support:_ When not targeting AIR, no dialog box can be asked for
	any of it. The browser's own dialog box is shown as it is.

	@see `openfl.printing.PrintJob.start2()`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class PrintUIOptions
{
	/**
		Whether the part of the dialog box for a range of pages is disabled.

		@default false
	**/
	public var disablePageRange:Bool = false;

	/**
		The highest page number that the user may enter, or 0 for no limit.

		@default 0
	**/
	public var maxPage:UInt = 0;

	/**
		The lowest page number that the user may enter, or 0 for no limit.

		@default 0
	**/
	public var minPage:UInt = 0;

	/**
		Creates a new PrintUIOptions object. Pass it to the `start2()` method of a
		PrintJob object.
	**/
	public function new() {}
}
#else
#if air
typedef PrintUIOptions = flash.printing.PrintUIOptions;
#end
#end
