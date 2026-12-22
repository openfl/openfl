package openfl.html;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	The HTMLSWFCapability class defines the values of the
	`HTMLLoader.swfCapability` property.

	@see `openfl.html.HTMLLoader.swfCapability`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class HTMLSWFCapability
{
	/**
		No Flash Player is installed that a page can use.
	**/
	public static inline var ERROR_INSTALLED_PLAYER_NOT_FOUND:Int = 3221;

	/**
		The Flash Player that is installed is too old.
	**/
	public static inline var ERROR_INSTALLED_PLAYER_TOO_OLD:Int = 3222;

	/**
		A page in an HTMLLoader object can show SWF files.
	**/
	public static inline var STATUS_OK:Int = 0;

	@:noCompletion private function new() {}
}
#else
#if air
typedef HTMLSWFCapability = flash.html.HTMLSWFCapability;
#end
#end
