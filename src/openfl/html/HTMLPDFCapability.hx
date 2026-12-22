package openfl.html;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	The HTMLPDFCapability class defines the values of the
	`HTMLLoader.pdfCapability` property.

	@see `openfl.html.HTMLLoader.pdfCapability`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class HTMLPDFCapability
{
	/**
		A PDF reader is installed, but it cannot be used.
	**/
	public static inline var ERROR_CANNOT_LOAD_READER:Int = 3204;

	/**
		No PDF reader is installed that an HTMLLoader object can use.
	**/
	public static inline var ERROR_INSTALLED_READER_NOT_FOUND:Int = 3201;

	/**
		The PDF reader that is installed is too old.
	**/
	public static inline var ERROR_INSTALLED_READER_TOO_OLD:Int = 3202;

	/**
		A PDF reader that is new enough is installed, but the one that opens PDF
		files is older.
	**/
	public static inline var ERROR_PREFERRED_READER_TOO_OLD:Int = 3203;

	/**
		An HTMLLoader object can show PDF files.
	**/
	public static inline var STATUS_OK:Int = 0;

	@:noCompletion private function new() {}
}
#else
#if air
typedef HTMLPDFCapability = flash.html.HTMLPDFCapability;
#end
#end
