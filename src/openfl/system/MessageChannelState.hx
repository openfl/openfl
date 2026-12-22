package openfl.system;

#if !flash
/**
	The MessageChannelState class provides values for the `state` property of a
	MessageChannel object.

	@see `openfl.system.MessageChannel.state`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract MessageChannelState(String) from String to String
{
	/**
		The channel is closed. Messages can be neither sent nor received.
	**/
	public var CLOSED = "closed";

	/**
		The channel has been told to close, but holds messages that have not
		been received yet. They can be received, but no more can be sent.
	**/
	public var CLOSING = "closing";

	/**
		The channel is open. Messages can be sent and received.
	**/
	public var OPEN = "open";
}
#else
typedef MessageChannelState = flash.system.MessageChannelState;
#end
