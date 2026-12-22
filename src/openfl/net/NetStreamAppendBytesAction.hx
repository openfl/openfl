package openfl.net;

#if !flash
/**
	The NetStreamAppendBytesAction class holds the values for the
	`appendBytesAction()` method of a NetStream object, which tell it how the
	bytes that come next follow those before.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract NetStreamAppendBytesAction(String) from String to String
{
	/**
		The media ends with the bytes that were given.
	**/
	public var END_SEQUENCE = "endSequence";

	/**
		The bytes that come next are those of another file, from its header
		on, and the time starts again from 0.
	**/
	public var RESET_BEGIN = "resetBegin";

	/**
		The bytes that come next are from another place in the file, from the
		start of a tag on, as after a seek.
	**/
	public var RESET_SEEK = "resetSeek";
}
#else
typedef NetStreamAppendBytesAction = flash.net.NetStreamAppendBytesAction;
#end
