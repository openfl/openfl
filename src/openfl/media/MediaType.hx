package openfl.media;

#if (!flash && (!flash_doc_gen || air_doc_gen))
#if !openfljs
/**
	The MediaType class is an enumeration of the kinds of media that CameraUI
	records and MediaPromise holds.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract MediaType(Null<Int>)
{
	/**
		A still picture.
	**/
	public var IMAGE = 0;

	/**
		A video.
	**/
	public var VIDEO = 1;

	@:from private static function fromString(value:String):MediaType
	{
		return switch (value)
		{
			case "image": IMAGE;
			case "video": VIDEO;
			default: null;
		}
	}

	@:to private function toString():String
	{
		return switch (cast this : MediaType)
		{
			case MediaType.IMAGE: "image";
			case MediaType.VIDEO: "video";
			default: null;
		}
	}
}
#else
@SuppressWarnings("checkstyle:FieldDocComment") #if (haxe_ver >= 4.0) enum #else @:enum #end abstract MediaType(String) from String to String
{
	public var IMAGE = "image";
	public var VIDEO = "video";
}
#end
#else
#if air
typedef MediaType = flash.media.MediaType;
#end
#end
