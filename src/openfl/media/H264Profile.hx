package openfl.media;

#if !flash
#if !openfljs
/**
	The H264Profile class is an enumeration of the profiles of H.264 video that
	`H264VideoStreamSettings.setProfileLevel()` takes. A profile limits the
	coding tools the video uses.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract H264Profile(Null<Int>)
{
	/**
		The baseline profile, which costs the least to encode and decode.
	**/
	public var BASELINE = 0;

	/**
		The main profile, which gives a better picture at the same bandwidth.
	**/
	public var MAIN = 1;

	@:from private static function fromString(value:String):H264Profile
	{
		return switch (value)
		{
			case "baseline": BASELINE;
			case "main": MAIN;
			default: null;
		}
	}

	@:to private function toString():String
	{
		return switch (cast this : H264Profile)
		{
			case H264Profile.BASELINE: "baseline";
			case H264Profile.MAIN: "main";
			default: null;
		}
	}
}
#else
@SuppressWarnings("checkstyle:FieldDocComment") #if (haxe_ver >= 4.0) enum #else @:enum #end abstract H264Profile(String) from String to String
{
	public var BASELINE = "baseline";
	public var MAIN = "main";
}
#end
#else
typedef H264Profile = flash.media.H264Profile;
#end
