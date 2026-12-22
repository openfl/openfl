package openfl.accessibility;

#if !flash
/**
	The ISearchableText interface can be implemented by objects that contain
	text which may be searchable on the web.
**/
interface ISearchableText
{
	/**
		Gets the text of the object that is to be found by a search.
	**/
	public var searchText(get, never):String;
}
#else
typedef ISearchableText = flash.accessibility.ISearchableText;
#end
