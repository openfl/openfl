package openfl.html;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	An HTMLHistoryItem object describes a page in the history of an HTMLLoader
	object.

	@see `openfl.html.HTMLLoader.getHistoryAt()`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class HTMLHistoryItem
{
	/**
		Whether the page was asked for with a POST request.
	**/
	public var isPost(default, null):Bool;

	/**
		The URL that was asked for, before the server sent the request to
		another one.
	**/
	public var originalUrl(default, null):String;

	/**
		The title of the page.
	**/
	public var title(default, null):String;

	/**
		The URL of the page.
	**/
	public var url(default, null):String;

	/**
		Creates an HTMLHistoryItem object. An application gets them from
		`HTMLLoader.getHistoryAt()`, and need not create any.

		@param url         The URL of the page.
		@param originalUrl The URL that was asked for.
		@param isPost      Whether it was asked for with a POST request.
		@param title       The title of the page.
	**/
	public function new(url:String, originalUrl:String, isPost:Bool, title:String)
	{
		this.url = url;
		this.originalUrl = originalUrl;
		this.isPost = isPost;
		this.title = title;
	}
}
#else
#if air
typedef HTMLHistoryItem = flash.html.HTMLHistoryItem;
#end
#end
