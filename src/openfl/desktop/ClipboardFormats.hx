package openfl.desktop;

#if !flash
/**
	The ClipboardFormats class defines constants for the names of the standard
	data formats used with the Clipboard class. Flash Player 10 only supports
	TEXT_FORMAT, RICH_TEXT_FORMAT, and HTML_FORMAT.

	An application names the formats of its own with other strings, which begin
	with neither "air:" nor "flash:".
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract ClipboardFormats(String) from String to String
{
	/**
		Image data, a BitmapData object (AIR only).

		_OpenFL target support:_ Other applications share this format on
		Windows, macOS, Linux and HTML5, with Lime 8.4 or newer. Elsewhere it
		stays within the application.
	**/
	public var BITMAP_FORMAT = "air:bitmap";

	/**
		An array of files, as File objects (AIR only).

		_OpenFL target support:_ Other applications share this format on
		Windows, macOS and Linux, with Lime 8.4 or newer. Targets without the
		File class, such as HTML5, do not support it.
	**/
	public var FILE_LIST_FORMAT = "air:file list";

	/**
		A list of files that do not exist yet, as objects that implement
		IFilePromise (AIR only).

		_OpenFL target support:_ Not supported, except when targeting AIR.
		`Clipboard.supportsFilePromise` tells.
	**/
	public var FILE_PROMISE_LIST_FORMAT = "air:file promise list";

	/**
		HTML data.

		_OpenFL target support:_ Other applications share this format on
		Windows, macOS, Linux and HTML5, with Lime 8.4 or newer. Elsewhere it
		stays within the application.
	**/
	public var HTML_FORMAT = "air:html";

	/**
		Rich Text Format data.

		_OpenFL target support:_ Other applications share this format on
		Windows, macOS and Linux, with Lime 8.4 or newer. Elsewhere it stays
		within the application.
	**/
	public var RICH_TEXT_FORMAT = "air:rtf";

	/**
		String data.
	**/
	public var TEXT_FORMAT = "air:text";

	/**
		A URL string (AIR only).

		_OpenFL target support:_ Other applications share this format on
		Windows, macOS and Linux, with Lime 8.4 or newer. Elsewhere it stays
		within the application.
	**/
	public var URL_FORMAT = "air:url";
}
#else
typedef ClipboardFormats = flash.desktop.ClipboardFormats;
#end
