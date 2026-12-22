package openfl.net;

#if !flash
/**
	The NetStreamPlayTransitions class holds the values for the `transition`
	property of a NetStreamPlayOptions object, which tell a server how to go
	from one stream to another.

	Only a server for streams, such as Flash Media Server, makes such a
	transition. OpenFL does not connect to one, and has the values for the
	programs that name them.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract NetStreamPlayTransitions(String) from String to String
{
	/**
		Adds the stream to the end of the playlist, and starts to play it.
	**/
	public var APPEND = "append";

	/**
		Adds the stream to the end of the playlist, but does not play it until
		there is a transition with `RESUME`.
	**/
	public var APPEND_AND_WAIT = "appendAndWait";

	/**
		Forgets the playlist and plays the stream.
	**/
	public var RESET = "reset";

	/**
		Asks for data from a new connection, from where the old one ended.
	**/
	public var RESUME = "resume";

	/**
		Plays the streams of the playlist to their end, and nothing after that.
	**/
	public var STOP = "stop";

	/**
		Puts the stream in the place of another one in the playlist, which does
		not have the same content.
	**/
	public var SWAP = "swap";

	/**
		Goes to a stream with the same content and another bit rate.
	**/
	public var SWITCH = "switch";
}
#else
typedef NetStreamPlayTransitions = flash.net.NetStreamPlayTransitions;
#end
