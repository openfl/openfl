package openfl.media;

#if !flash
#if !openfljs
/**
	The SoundCodec class is an enumeration of the values of the
	`Microphone.codec` property.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract SoundCodec(Null<Int>)
{
	/**
		The Nellymoser codec, the default.
	**/
	public var NELLYMOSER = 0;

	/**
		The G.711 A-law codec.
	**/
	public var PCMA = 1;

	/**
		The G.711 u-law codec.
	**/
	public var PCMU = 2;

	/**
		The Speex codec.
	**/
	public var SPEEX = 3;

	@:from private static function fromString(value:String):SoundCodec
	{
		return switch (value)
		{
			case "NellyMoser": NELLYMOSER;
			case "pcma": PCMA;
			case "pcmu": PCMU;
			case "Speex": SPEEX;
			default: null;
		}
	}

	@:to private function toString():String
	{
		return switch (cast this : SoundCodec)
		{
			case SoundCodec.NELLYMOSER: "NellyMoser";
			case SoundCodec.PCMA: "pcma";
			case SoundCodec.PCMU: "pcmu";
			case SoundCodec.SPEEX: "Speex";
			default: null;
		}
	}
}
#else
@SuppressWarnings("checkstyle:FieldDocComment") #if (haxe_ver >= 4.0) enum #else @:enum #end abstract SoundCodec(String) from String to String
{
	public var NELLYMOSER = "NellyMoser";
	public var PCMA = "pcma";
	public var PCMU = "pcmu";
	public var SPEEX = "Speex";
}
#end
#else
typedef SoundCodec = flash.media.SoundCodec;
#end
