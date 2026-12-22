package flash.net;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract NetStreamPlayTransitions(String) from String to String
{
	public var APPEND = "append";
	public var APPEND_AND_WAIT = "appendAndWait";
	public var RESET = "reset";
	public var RESUME = "resume";
	public var STOP = "stop";
	public var SWAP = "swap";
	public var SWITCH = "switch";
}
#else
typedef NetStreamPlayTransitions = openfl.net.NetStreamPlayTransitions;
#end
