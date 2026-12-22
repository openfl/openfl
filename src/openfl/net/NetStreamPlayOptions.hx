package openfl.net;

#if !flash
import openfl.events.EventDispatcher;

/**
	The NetStreamPlayOptions class holds what the `play2()` method of a
	NetStream object is told: the stream to play, and how to go to it from the
	one that plays.

	Only a server for streams, such as Flash Media Server, does so. OpenFL does
	not connect to one, and has the class for the programs that name it.

	@see `openfl.net.NetStreamPlayTransitions`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class NetStreamPlayOptions extends EventDispatcher
{
	/**
		For how many seconds to play. With -1, the default, a stream plays to
		its end. With 0, only its first frame is shown.
	**/
	public var len:Float = -1;

	/**
		The time in seconds at which the switch to another stream takes place.
		With -1, the default, it takes place as soon as it can.
	**/
	public var offset:Float = -1;

	/**
		The name of the stream to go away from, or `null`.
	**/
	public var oldStreamName:String = null;

	/**
		The time in seconds from which to play. With -2, the default, a live
		stream of that name plays, or else a recorded one. With -1, only a live
		stream does.
	**/
	public var start:Float = -2;

	/**
		The name of the stream to play.
	**/
	public var streamName:String = null;

	/**
		How to go to the stream: a value of the NetStreamPlayTransitions class.
	**/
	public var transition:String = null;

	/**
		Creates a NetStreamPlayOptions object.
	**/
	public function new()
	{
		super();
	}
}
#else
typedef NetStreamPlayOptions = flash.net.NetStreamPlayOptions;
#end
