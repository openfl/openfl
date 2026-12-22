package openfl.media;

#if !flash
#if !openfljs
/**
	The H264Level class is an enumeration of the levels of H.264 video that
	`H264VideoStreamSettings.setProfileLevel()` takes. A level limits the size,
	the frame rate and the bandwidth of the video.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract H264Level(Null<Int>)
{
	/**
		H.264 level 1.
	**/
	public var LEVEL_1 = 0;

	/**
		H.264 level 1.1.
	**/
	public var LEVEL_1_1 = 1;

	/**
		H.264 level 1.2.
	**/
	public var LEVEL_1_2 = 2;

	/**
		H.264 level 1.3.
	**/
	public var LEVEL_1_3 = 3;

	/**
		H.264 level 1b.
	**/
	public var LEVEL_1B = 4;

	/**
		H.264 level 2.
	**/
	public var LEVEL_2 = 5;

	/**
		H.264 level 2.1.
	**/
	public var LEVEL_2_1 = 6;

	/**
		H.264 level 2.2.
	**/
	public var LEVEL_2_2 = 7;

	/**
		H.264 level 3.
	**/
	public var LEVEL_3 = 8;

	/**
		H.264 level 3.1.
	**/
	public var LEVEL_3_1 = 9;

	/**
		H.264 level 3.2.
	**/
	public var LEVEL_3_2 = 10;

	/**
		H.264 level 4.
	**/
	public var LEVEL_4 = 11;

	/**
		H.264 level 4.1.
	**/
	public var LEVEL_4_1 = 12;

	/**
		H.264 level 4.2.
	**/
	public var LEVEL_4_2 = 13;

	/**
		H.264 level 5.
	**/
	public var LEVEL_5 = 14;

	/**
		H.264 level 5.1.
	**/
	public var LEVEL_5_1 = 15;

	@:from private static function fromString(value:String):H264Level
	{
		return switch (value)
		{
			case "1": LEVEL_1;
			case "1.1": LEVEL_1_1;
			case "1.2": LEVEL_1_2;
			case "1.3": LEVEL_1_3;
			case "1b": LEVEL_1B;
			case "2": LEVEL_2;
			case "2.1": LEVEL_2_1;
			case "2.2": LEVEL_2_2;
			case "3": LEVEL_3;
			case "3.1": LEVEL_3_1;
			case "3.2": LEVEL_3_2;
			case "4": LEVEL_4;
			case "4.1": LEVEL_4_1;
			case "4.2": LEVEL_4_2;
			case "5": LEVEL_5;
			case "5.1": LEVEL_5_1;
			default: null;
		}
	}

	@:to private function toString():String
	{
		return switch (cast this : H264Level)
		{
			case H264Level.LEVEL_1: "1";
			case H264Level.LEVEL_1_1: "1.1";
			case H264Level.LEVEL_1_2: "1.2";
			case H264Level.LEVEL_1_3: "1.3";
			case H264Level.LEVEL_1B: "1b";
			case H264Level.LEVEL_2: "2";
			case H264Level.LEVEL_2_1: "2.1";
			case H264Level.LEVEL_2_2: "2.2";
			case H264Level.LEVEL_3: "3";
			case H264Level.LEVEL_3_1: "3.1";
			case H264Level.LEVEL_3_2: "3.2";
			case H264Level.LEVEL_4: "4";
			case H264Level.LEVEL_4_1: "4.1";
			case H264Level.LEVEL_4_2: "4.2";
			case H264Level.LEVEL_5: "5";
			case H264Level.LEVEL_5_1: "5.1";
			default: null;
		}
	}
}
#else
@SuppressWarnings("checkstyle:FieldDocComment") #if (haxe_ver >= 4.0) enum #else @:enum #end abstract H264Level(String) from String to String
{
	public var LEVEL_1 = "1";
	public var LEVEL_1_1 = "1.1";
	public var LEVEL_1_2 = "1.2";
	public var LEVEL_1_3 = "1.3";
	public var LEVEL_1B = "1b";
	public var LEVEL_2 = "2";
	public var LEVEL_2_1 = "2.1";
	public var LEVEL_2_2 = "2.2";
	public var LEVEL_3 = "3";
	public var LEVEL_3_1 = "3.1";
	public var LEVEL_3_2 = "3.2";
	public var LEVEL_4 = "4";
	public var LEVEL_4_1 = "4.1";
	public var LEVEL_4_2 = "4.2";
	public var LEVEL_5 = "5";
	public var LEVEL_5_1 = "5.1";
}
#end
#else
typedef H264Level = flash.media.H264Level;
#end
