package flash.media;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract H264Profile(String) from String to String
{
	public var BASELINE = "baseline";
	public var MAIN = "main";
}
#else
typedef H264Profile = openfl.media.H264Profile;
#end
