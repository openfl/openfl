package flash.media;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract H264Level(String) from String to String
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
#else
typedef H264Level = openfl.media.H264Level;
#end
