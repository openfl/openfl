package openfl.system;

#if !flash
import haxe.Timer;
import openfl.errors.IOError;
import openfl.errors.ScriptTimeoutError;
import openfl.events.Event;
import openfl.events.EventDispatcher;

/**
	A MessageChannel object takes messages from one worker to another. They are
	received in the order in which they were sent.

	`Worker.createMessageChannel()` creates one. The worker it was called for
	sends messages with `send()`. The receiver listens for `channelMessage`
	events, or looks at `messageAvailable`, and gets each message with
	`receive()`.

	```haxe
	var channel = Worker.current.createMessageChannel(Worker.current);
	channel.addEventListener(Event.CHANNEL_MESSAGE, function(event)
	{
		trace("got " + channel.receive());
	});
	channel.send("hello");
	```

	_OpenFL target support:_ On targets other than Flash and AIR there is only
	one worker (see `openfl.system.Worker`), so a channel can only take messages
	from it to itself. The methods of this class are for the main thread only.

	@event channelMessage Dispatched once for each message sent, a moment after
						  `send()`. The message may have been received by then.
	@event channelState   Dispatched a moment after the `state` of the channel
						  has changed.

	@see `openfl.system.Worker.createMessageChannel()`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.system.Worker)
@:final class MessageChannel extends EventDispatcher
{
	// The events of all channels that are still to be dispatched, in order
	@:noCompletion private static var __events:List<MessageChannelEvent> = new List();
	@:noCompletion private static var __eventsTimer:Timer;

	/**
		Whether there is a message that `receive()` would return.
	**/
	public var messageAvailable(get, never):Bool;

	/**
		Whether the channel is open, closing or closed. The value is one of
		those that MessageChannelState provides.
	**/
	public var state(default, null):MessageChannelState;

	@:noCompletion private var __hasStateEvent:Bool;
	// Each gives one message
	@:noCompletion private var __messages:List<Void->Dynamic>;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperty(MessageChannel.prototype, "messageAvailable", {
			get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_messageAvailable (); }")
		});
	}
	#end

	@:noCompletion private function new()
	{
		super();

		state = MessageChannelState.OPEN;
		__hasStateEvent = false;
		__messages = new List();
	}

	/**
		Closes this channel. No more messages can be sent. Those that were sent
		before can still be received, and the `state` is
		`MessageChannelState.CLOSING` until all of them have been. If there are
		none, the channel is closed at once.
	**/
	public function close():Void
	{
		if (state == MessageChannelState.OPEN)
		{
			__setState(messageAvailable ? MessageChannelState.CLOSING : MessageChannelState.CLOSED);
		}
	}

	/**
		Gets the message that was sent first of those that have not been
		received yet.

		@param blockUntilReceived Whether to wait for a message if there is
								  none. With `false`, the method then returns
								  `null`.
		@return The message, or `null` if there is none.
		@throws IOError            The channel is closed.
		@throws ScriptTimeoutError There is no message, and
								   `blockUntilReceived` is `true`. On a channel
								   that takes messages from the current worker to
								   itself, none could be sent in the meantime.
								   Adobe AIR waits forever.
	**/
	public function receive(blockUntilReceived:Bool = false):Dynamic
	{
		if (state == MessageChannelState.CLOSED) __throwClosed();

		if (!messageAvailable)
		{
			if (blockUntilReceived) __throwTimeout();

			return null;
		}

		var getMessage = __messages.pop();

		if (state == MessageChannelState.CLOSING && !messageAvailable)
		{
			__setState(MessageChannelState.CLOSED);
		}

		return getMessage();
	}

	/**
		Sends a message. The receiver gets a copy of it, or the object itself if
		it is one that `Worker.setSharedProperty()` does not copy.

		@param arg        The message.
		@param queueLimit How many messages the channel may hold with this one.
						  If it holds that many already, the method waits until
						  some have been received. With -1, or any other negative
						  number, there is no limit.
		@throws IOError            The channel is closing or closed.
		@throws ScriptTimeoutError The channel holds `queueLimit` messages
								   already. On a channel that takes messages from
								   the current worker to itself, none could be
								   received in the meantime. Adobe AIR waits
								   forever.
	**/
	public function send(arg:Dynamic, queueLimit:Int = -1):Void
	{
		if (state != MessageChannelState.OPEN) __throwClosed();

		if (queueLimit >= 0 && __messages.length >= queueLimit) __throwTimeout();

		__messages.add(Worker.__share(arg));
		__addEvent(Event.CHANNEL_MESSAGE);
	}

	@:noCompletion private function __addEvent(type:String):Void
	{
		__events.add({channel: this, type: type});

		if (__eventsTimer == null)
		{
			__eventsTimer = Timer.delay(__dispatchEvents, 1);
		}
	}

	@:noCompletion private static function __dispatchEvents():Void
	{
		// Those after an event whose listener throws come with this one
		__eventsTimer = Timer.delay(__dispatchEvents, 1);

		// Not those that a listener adds: one that always answers would never let the program go on
		for (i in 0...__events.length)
		{
			var event = __events.pop();

			if (event.type == Event.CHANNEL_STATE) event.channel.__hasStateEvent = false;

			event.channel.dispatchEvent(new Event(event.type));
		}

		if (__events.length == 0)
		{
			__eventsTimer.stop();
			__eventsTimer = null;
		}
	}

	@:noCompletion private function __setState(value:MessageChannelState):Void
	{
		state = value;

		// As in AIR, one event tells of all changes since the last one
		if (!__hasStateEvent)
		{
			__hasStateEvent = true;
			__addEvent(Event.CHANNEL_STATE);
		}
	}

	@:noCompletion private static function __throwClosed():Void
	{
		throw new IOError("Error #3738: MessageChannel is closed.", 3738);
	}

	// Waiting would never end, and Flash Player ends such a script with this error
	@:noCompletion private static function __throwTimeout():Void
	{
		throw new ScriptTimeoutError("Error #1502: A script has executed for longer than the default timeout period of 15 seconds.", 1502);
	}

	// Get & Set Methods
	@:noCompletion private function get_messageAvailable():Bool
	{
		return __messages.length > 0;
	}
}

private typedef MessageChannelEvent =
{
	channel:MessageChannel,
	type:String
}
#else
typedef MessageChannel = flash.system.MessageChannel;
#end
