package openfl.net;

#if !flash
import openfl.events.EventDispatcher;
import openfl.events.NetMonitorEvent;
import openfl.Vector;
#if cpp
import cpp.vm.WeakRef;
#end

/**
	The NetMonitor class knows the NetStream objects of an application. Use it
	to follow the videos of a whole application from one place, such as to
	count what they load or to write down their events, without a change to the
	code that plays them.

	`listStreams()` gives the NetStream objects there are, those that were
	created before the NetMonitor object included. A NetMonitor object
	dispatches a `netStreamCreate` event for each new one.

	A NetMonitor object does not keep a NetStream object in memory, and nothing
	keeps a NetMonitor object in memory for its events alone, so hold on to it
	for as long as you want them.

	_OpenFL target support:_ Neko and HashLink, and browsers without `WeakRef`,
	cannot tell which objects are still in use. There an application that uses
	this class keeps all of its NetStream and NetMonitor objects in memory.

	@event netStreamCreate Dispatched when a NetStream object is created.

	@see `openfl.events.NetMonitorEvent`
	@see `openfl.net.NetStream`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.net.NetStream)
class NetMonitor extends EventDispatcher
{
	// They have no value here, as streams may be created before the values of static variables are set
	@:noCompletion private static var __monitors:WeakList<NetMonitor>;
	@:noCompletion private static var __streams:WeakList<NetStream>;

	@:noCompletion private static function __init__():Void
	{
		// Only a program that has this class in it keeps a list of its streams
		NetStream.__onCreate = __addStream;
	}

	/**
		Creates a NetMonitor object.
	**/
	public function new()
	{
		super();

		if (__monitors == null) __monitors = new WeakList();
		__monitors.add(this);
	}

	/**
		Gives the NetStream objects of the application, in no particular order.
		One that was closed or disposed of is among them until it is out of
		memory.

		@return A new Vector object, which is yours to change.
	**/
	public function listStreams():Vector<NetStream>
	{
		return __streams != null ? Vector.ofArray(__streams.getItems()) : new Vector<NetStream>();
	}

	@:noCompletion private static function __addStream(stream:NetStream):Void
	{
		if (__streams == null) __streams = new WeakList();
		__streams.add(stream);

		if (__monitors == null) return;

		for (monitor in __monitors.getItems())
		{
			monitor.dispatchEvent(new NetMonitorEvent(NetMonitorEvent.NET_STREAM_CREATE, false, false, stream));
		}
	}
}

/**
	A list that does not keep its items in memory, where the target can do so.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
private class WeakList<T>
{
	private var __references:Array<Dynamic> = [];
	#if (js && html5)
	private var __isWeak:Bool = Reflect.hasField(js.Lib.global, "WeakRef");
	#end

	public function new() {}

	public function add(item:T):Void
	{
		// It drops what is out of memory, so that the list stays short
		getItems();
		__references.push(__createReference(item));
	}

	public function getItems():Array<T>
	{
		var items = [];
		var references = [];
		for (reference in __references)
		{
			var item = __getItem(reference);
			if (item == null) continue;

			items.push(item);
			references.push(reference);
		}
		__references = references;
		return items;
	}

	private function __createReference(item:T):Dynamic
	{
		#if cpp
		return new WeakRef<T>(item);
		#elseif (js && html5)
		if (!__isWeak) return item;
		return untyped #if haxe4 js.Syntax.code #else __js__ #end ("new WeakRef({0})", item);
		#else
		return item;
		#end
	}

	private function __getItem(reference:Dynamic):T
	{
		#if cpp
		return (cast reference : WeakRef<T>).get();
		#elseif (js && html5)
		return __isWeak ? reference.deref() : reference;
		#else
		return reference;
		#end
	}
}
#else
typedef NetMonitor = flash.net.NetMonitor;
#end
