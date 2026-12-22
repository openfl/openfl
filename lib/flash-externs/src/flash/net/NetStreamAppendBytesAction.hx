package flash.net;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract NetStreamAppendBytesAction(String) from String to String
{
	public var END_SEQUENCE = "endSequence";
	public var RESET_BEGIN = "resetBegin";
	public var RESET_SEEK = "resetSeek";
}
#else
typedef NetStreamAppendBytesAction = openfl.net.NetStreamAppendBytesAction;
#end
